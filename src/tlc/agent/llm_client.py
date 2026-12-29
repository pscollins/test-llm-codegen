"""Zero-bloat multi-provider LLM client (.env + Anthropic, OpenAI/local, Gemini, and offline Mock)."""

from __future__ import annotations

import json
import os
import urllib.error
import urllib.request
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any


@dataclass
class ToolCall:
    id: str
    name: str
    arguments: dict[str, Any]


@dataclass
class LLMResponse:
    text: str = ""
    tool_calls: list[ToolCall] = field(default_factory=list)
    input_tokens: int = 0
    output_tokens: int = 0
    raw: dict[str, Any] = field(default_factory=dict)


def load_dotenv(root: Path | None = None) -> None:
    """Load key=value pairs from repo .env into os.environ (without overwriting existing vars)."""
    candidates = [Path(".env")]
    if root is not None:
        candidates.insert(0, root / ".env")
    for p in candidates:
        if not p.is_file():
            continue
        for line in p.read_text(encoding="utf-8").splitlines():
            s = line.strip()
            if not s or s.startswith("#") or "=" not in s:
                continue
            k, v = s.split("=", 1)
            k = k.strip()
            v = v.strip().strip('"').strip("'")
            if k and k not in os.environ:
                os.environ[k] = v
        break


def _http_post_json(url: str, headers: dict[str, str], body: dict[str, Any], timeout_s: float = 120.0) -> dict[str, Any]:
    data = json.dumps(body).encode("utf-8")
    req = urllib.request.Request(url, data=data, headers={"Content-Type": "application/json", **headers}, method="POST")
    try:
        with urllib.request.urlopen(req, timeout=timeout_s) as resp:
            return json.loads(resp.read().decode("utf-8"))
    except urllib.error.HTTPError as exc:
        err_body = exc.read().decode("utf-8", errors="replace")
        raise RuntimeError(f"LLM API HTTP {exc.code} from {url}: {err_body[:600]}") from exc


class BaseLLMClient:
    def __init__(self, model_spec: str) -> None:
        self.model_spec = model_spec

    def chat(
        self,
        system_prompt: str,
        messages: list[dict[str, Any]],
        tools: list[dict[str, Any]],
        temperature: float = 0.2,
    ) -> LLMResponse:
        raise NotImplementedError


class AnthropicClient(BaseLLMClient):
    def __init__(self, model: str, api_key: str | None = None) -> None:
        super().__init__(f"anthropic:{model}")
        self.model = model
        self.api_key = api_key or os.environ.get("ANTHROPIC_API_KEY", "")
        if not self.api_key:
            raise RuntimeError("ANTHROPIC_API_KEY is not set.")

    def chat(self, system_prompt: str, messages: list[dict[str, Any]], tools: list[dict[str, Any]], temperature: float = 0.2) -> LLMResponse:
        anth_tools = [
            {"name": t["name"], "description": t["description"], "input_schema": t["parameters"]}
            for t in tools
        ]
        anth_msgs: list[dict[str, Any]] = []
        for m in messages:
            role = m["role"]
            if role == "user":
                anth_msgs.append({"role": "user", "content": m["content"]})
            elif role == "assistant":
                blocks: list[dict[str, Any]] = []
                if m.get("content"):
                    blocks.append({"type": "text", "text": m["content"]})
                for tc in m.get("tool_calls", []):
                    blocks.append({"type": "tool_use", "id": tc["id"], "name": tc["name"], "input": tc["arguments"]})
                anth_msgs.append({"role": "assistant", "content": blocks})
            elif role == "tool":
                anth_msgs.append({
                    "role": "user",
                    "content": [{"type": "tool_result", "tool_use_id": m["tool_call_id"], "content": m["content"]}],
                })

        resp = _http_post_json(
            "https://api.anthropic.com/v1/messages",
            headers={"x-api-key": self.api_key, "anthropic-version": "2023-06-01"},
            body={
                "model": self.model,
                "max_tokens": 8192,
                "temperature": temperature,
                "system": system_prompt,
                "tools": anth_tools,
                "messages": anth_msgs,
            },
        )
        texts: list[str] = []
        tcalls: list[ToolCall] = []
        for block in resp.get("content", []):
            if block.get("type") == "text":
                texts.append(block.get("text", ""))
            elif block.get("type") == "tool_use":
                tcalls.append(ToolCall(id=block["id"], name=block["name"], arguments=block.get("input", {})))
        usage = resp.get("usage", {})
        return LLMResponse(
            text="\n".join(texts),
            tool_calls=tcalls,
            input_tokens=int(usage.get("input_tokens", 0)),
            output_tokens=int(usage.get("output_tokens", 0)),
            raw=resp,
        )


class OpenAICompatClient(BaseLLMClient):
    def __init__(self, model: str, base_url: str | None = None, api_key: str | None = None, prefix: str = "openai") -> None:
        super().__init__(f"{prefix}:{model}")
        self.model = model
        self.base_url = (base_url or os.environ.get("OPENAI_BASE_URL") or "https://api.openai.com/v1").rstrip("/")
        self.api_key = api_key or os.environ.get("OPENAI_API_KEY", "")
        if prefix == "openai" and not self.api_key:
            raise RuntimeError("OPENAI_API_KEY is not set.")

    def chat(self, system_prompt: str, messages: list[dict[str, Any]], tools: list[dict[str, Any]], temperature: float = 0.2) -> LLMResponse:
        oai_tools = [
            {"type": "function", "function": {"name": t["name"], "description": t["description"], "parameters": t["parameters"]}}
            for t in tools
        ]
        oai_msgs: list[dict[str, Any]] = [{"role": "system", "content": system_prompt}]
        for m in messages:
            role = m["role"]
            if role == "user":
                oai_msgs.append({"role": "user", "content": m["content"]})
            elif role == "assistant":
                msg_obj: dict[str, Any] = {"role": "assistant", "content": m.get("content") or ""}
                if m.get("tool_calls"):
                    msg_obj["tool_calls"] = [
                        {
                            "id": tc["id"],
                            "type": "function",
                            "function": {"name": tc["name"], "arguments": json.dumps(tc["arguments"])},
                        }
                        for tc in m["tool_calls"]
                    ]
                oai_msgs.append(msg_obj)
            elif role == "tool":
                oai_msgs.append({"role": "tool", "tool_call_id": m["tool_call_id"], "content": m["content"]})

        headers = {"Authorization": f"Bearer {self.api_key}"} if self.api_key else {}
        resp = _http_post_json(
            f"{self.base_url}/chat/completions",
            headers=headers,
            body={
                "model": self.model,
                "temperature": temperature,
                "messages": oai_msgs,
                "tools": oai_tools,
            },
        )
        msg = resp["choices"][0]["message"]
        tcalls: list[ToolCall] = []
        for tc in msg.get("tool_calls") or []:
            raw_args = tc["function"].get("arguments", "{}")
            parsed = json.loads(raw_args) if isinstance(raw_args, str) else raw_args
            tcalls.append(ToolCall(id=tc["id"], name=tc["function"]["name"], arguments=parsed))
        usage = resp.get("usage", {})
        return LLMResponse(
            text=msg.get("content") or "",
            tool_calls=tcalls,
            input_tokens=int(usage.get("prompt_tokens", 0)),
            output_tokens=int(usage.get("completion_tokens", 0)),
            raw=resp,
        )


class GeminiClient(BaseLLMClient):
    def __init__(self, model: str, api_key: str | None = None) -> None:
        super().__init__(f"gemini:{model}")
        self.model = model
        self.api_key = api_key or os.environ.get("GEMINI_API_KEY", "")
        if not self.api_key:
            raise RuntimeError("GEMINI_API_KEY is not set.")

    def chat(self, system_prompt: str, messages: list[dict[str, Any]], tools: list[dict[str, Any]], temperature: float = 0.2) -> LLMResponse:
        contents: list[dict[str, Any]] = []
        for m in messages:
            role = m["role"]
            if role == "user":
                contents.append({"role": "user", "parts": [{"text": m["content"]}]})
            elif role == "assistant":
                parts: list[dict[str, Any]] = []
                if m.get("content"):
                    parts.append({"text": m["content"]})
                for tc in m.get("tool_calls", []):
                    parts.append({"functionCall": {"name": tc["name"], "args": tc["arguments"]}})
                contents.append({"role": "model", "parts": parts})
            elif role == "tool":
                contents.append({
                    "role": "user",
                    "parts": [{"functionResponse": {"name": m.get("name", "tool"), "response": {"output": m["content"]}}}],
                })

        url = f"https://generativelanguage.googleapis.com/v1beta/models/{self.model}:generateContent?key={self.api_key}"
        resp = _http_post_json(
            url,
            headers={},
            body={
                "systemInstruction": {"parts": [{"text": system_prompt}]},
                "contents": contents,
                "tools": [{"functionDeclarations": tools}],
                "generationConfig": {"temperature": temperature},
            },
        )
        cand = resp["candidates"][0]["content"]
        texts: list[str] = []
        tcalls: list[ToolCall] = []
        for idx, part in enumerate(cand.get("parts", [])):
            if "text" in part:
                texts.append(part["text"])
            elif "functionCall" in part:
                fc = part["functionCall"]
                tcalls.append(ToolCall(id=f"gem_{idx}", name=fc["name"], arguments=fc.get("args", {})))
        usage = resp.get("usageMetadata", {})
        return LLMResponse(
            text="\n".join(texts),
            tool_calls=tcalls,
            input_tokens=int(usage.get("promptTokenCount", 0)),
            output_tokens=int(usage.get("candidatesTokenCount", 0)),
            raw=resp,
        )


class ScriptedMockClient(BaseLLMClient):
    """Deterministic scripted LLM client for offline integration testing (zero API calls)."""

    def __init__(self, responses: list[LLMResponse], name: str = "scripted") -> None:
        super().__init__(f"mock:{name}")
        self._responses = list(responses)
        self._idx = 0
        self.recorded_calls: list[dict[str, Any]] = []

    def chat(self, system_prompt: str, messages: list[dict[str, Any]], tools: list[dict[str, Any]], temperature: float = 0.2) -> LLMResponse:
        self.recorded_calls.append({"system": system_prompt, "messages": list(messages), "tools": tools})
        if self._idx >= len(self._responses):
            return self._responses[-1]
        out = self._responses[self._idx]
        self._idx += 1
        return out


def create_llm_client(model_spec: str, root: Path | None = None) -> BaseLLMClient:
    """Create a provider client from '<provider>:<model>' (e.g., anthropic:claude-sonnet-4-5, openai:gpt-4.1, local:qwen, gemini:gemini-2.5-pro)."""
    load_dotenv(root=root)
    if ":" not in model_spec:
        raise ValueError(f"model_spec must be '<provider>:<model>', got '{model_spec}'")
    provider, model = model_spec.split(":", 1)
    if provider == "anthropic":
        return AnthropicClient(model=model)
    if provider == "openai":
        return OpenAICompatClient(model=model, prefix="openai")
    if provider == "local":
        base = os.environ.get("OPENAI_BASE_URL", "http://localhost:8000/v1")
        return OpenAICompatClient(model=model, base_url=base, prefix="local")
    if provider == "gemini":
        return GeminiClient(model=model)
    raise ValueError(f"Unsupported LLM provider '{provider}'. Supported: anthropic, openai, local, gemini.")
