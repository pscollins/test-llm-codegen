"""Zero-bloat multi-provider LLM client (agy CLI --sandbox, Anthropic, OpenAI/local, Gemini, and offline Mock)."""

from __future__ import annotations

import json
import os
import shutil
import subprocess
import tempfile
import time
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

    def prepare_run(self, sandbox_dir: Path) -> None:
        """Optional per-trajectory lifecycle hook (e.g., reset conversation and bind isolated sandbox cwd)."""
        (void_dir := sandbox_dir)
        del void_dir

    def chat(
        self,
        system_prompt: str,
        messages: list[dict[str, Any]],
        tools: list[dict[str, Any]],
        temperature: float = 0.2,
    ) -> LLMResponse:
        raise NotImplementedError


class AgyCLIClient(BaseLLMClient):
    """
    Headless sandboxed Antigravity CLI (`agy`) provider.

    Model spec format:
      - `agy:<model-slug>`          (e.g., `agy:gemini-4-neon-high`, `agy:gemini-helium-high`)
      - `agy:<model-slug>@<effort>` (e.g., `agy:gemini-4-neon-high@high`)
      - `agy:default`               (uses the user's configured default agy model)

    Isolation & determinism:
      - Runs inside a dedicated per-run `sandbox_dir` (`run_dir/agy_sandbox/`) outside the repo harness/sim/tests
      - Enables `--sandbox` (OS-level Linux namespace isolation: no network, hidden host processes, isolated FS)
      - Enforces `--output-format json --json-schema <schema.json>` for exact structured submissions
      - Resumes `--conversation <id>` across steps 2..T so only concise per-step feedback is sent
    """

    def __init__(
        self,
        model: str,
        effort: str | None = None,
        sandbox: bool = True,
        print_timeout: str = "5m",
        mode: str | None = None,
        agy_bin: str | None = None,
        sandbox_dir: Path | None = None,
        max_retries: int = 3,
        retry_delay_s: float = 15.0,
    ) -> None:
        spec = f"agy:{model}" + (f"@{effort}" if effort else "")
        super().__init__(spec)
        self.model = None if model in ("", "default") else model
        self.effort = effort
        self.sandbox = sandbox
        self.print_timeout = print_timeout
        self.mode = mode
        self.agy_bin = agy_bin or shutil.which("agy") or "agy"
        self.sandbox_dir = sandbox_dir
        self.max_retries = max(0, int(max_retries))
        self.retry_delay_s = max(0.0, float(retry_delay_s))
        self.conversation_id: str | None = None
        self._call_counter = 0

    @staticmethod
    def _is_transient_error(err_text: str) -> bool:
        low = err_text.lower()
        markers = (
            "network issue",
            "try again",
            "temporarily unavailable",
            "unavailable",
            "connection reset",
            "connection refused",
            "broken pipe",
            "timed out",
            "timeout",
            "rate limit",
            "overloaded",
            " 429",
            " 502",
            " 503",
            " 504",
            "http 429",
            "http 502",
            "http 503",
            "http 504",
        )
        return any(m in low for m in markers)

    def prepare_run(self, sandbox_dir: Path) -> None:
        sandbox_dir.mkdir(parents=True, exist_ok=True)
        self.sandbox_dir = sandbox_dir
        self.conversation_id = None
        self._call_counter = 0

    @staticmethod
    def _build_json_schema(tools: list[dict[str, Any]]) -> dict[str, Any]:
        names = [t["name"] for t in tools]
        if names == ["submit_asm"]:
            return {
                "type": "object",
                "properties": {
                    "rationale": {"type": "string"},
                    "asm": {"type": "string"},
                },
                "required": ["rationale", "asm"],
            }

        # llvm_opt frontend (interactive or strict_pass_only)
        submit_tool = next((t for t in tools if t["name"] == "submit_llvm"), None)
        allow_ir = bool(submit_tool and "ir" in submit_tool.get("parameters", {}).get("properties", {}))
        props: dict[str, Any] = {
            "action": {"type": "string", "enum": [n for n in names if n in ("run_opt", "submit_llvm")]},
            "rationale": {"type": "string"},
            "passes": {"type": "string"},
            "opt_flags": {"type": "array", "items": {"type": "string"}},
            "llc_flags": {"type": "array", "items": {"type": "string"}},
        }
        if allow_ir:
            props["ir"] = {"type": "string"}
        return {
            "type": "object",
            "properties": props,
            "required": ["action", "passes"],
        }

    def chat(
        self,
        system_prompt: str,
        messages: list[dict[str, Any]],
        tools: list[dict[str, Any]],
        temperature: float = 0.2,
    ) -> LLMResponse:
        del temperature  # controlled via agy --model / --effort
        self._call_counter += 1

        # Turn 1 sends full system + initial white-box prompt; Turns 2..T resume --conversation with latest feedback
        if self.conversation_id is None:
            user_msg = messages[-1]["content"] if messages else ""
            prompt = (
                f"{system_prompt}\n\n"
                "IMPORTANT: Return ONLY a valid JSON object matching the enforced --json-schema.\n"
                "Do NOT modify repository files or try to inspect external harness paths.\n\n"
                f"{user_msg}"
            )
        else:
            prompt = (
                f"{messages[-1]['content']}\n\n"
                "Return ONLY a valid JSON object matching the enforced --json-schema for your next action."
            )

        schema = self._build_json_schema(tools)
        cwd = self.sandbox_dir or Path(tempfile.mkdtemp(prefix="tlc_agy_sandbox_"))
        cwd.mkdir(parents=True, exist_ok=True)
        schema_path = cwd / ".tlc_output_schema.json"
        schema_path.write_text(json.dumps(schema, indent=2), encoding="utf-8")

        cmd = [
            self.agy_bin,
            "-p", prompt,
            "--output-format", "json",
            "--json-schema", str(schema_path),
            "--print-timeout", self.print_timeout,
        ]
        if self.sandbox:
            cmd.append("--sandbox")
        if self.model:
            cmd.extend(["--model", self.model])
        if self.effort:
            cmd.extend(["--effort", self.effort])
        if self.mode:
            cmd.extend(["--mode", self.mode])
        if self.conversation_id:
            cmd.extend(["--conversation", self.conversation_id])

        envelope: dict[str, Any] = {}
        last_err: RuntimeError | None = None
        for attempt in range(self.max_retries + 1):
            proc = subprocess.run(
                cmd,
                cwd=str(cwd),
                capture_output=True,
                text=True,
                check=False,
            )
            stdout = proc.stdout.strip()
            if not stdout:
                err_msg = f"agy CLI failed (rc={proc.returncode}): {proc.stderr.strip() or 'empty stdout'}"
                last_err = RuntimeError(err_msg)
                if attempt < self.max_retries and self._is_transient_error(err_msg):
                    time.sleep(self.retry_delay_s * (2 ** attempt))
                    continue
                raise last_err

            try:
                envelope = json.loads(stdout)
            except json.JSONDecodeError:
                try:
                    envelope = json.loads(stdout.splitlines()[-1])
                except json.JSONDecodeError as exc:
                    err_msg = (
                        f"Failed to parse agy JSON output (rc={proc.returncode}): "
                        f"{stdout[:400]}\nstderr: {proc.stderr[:400]}"
                    )
                    last_err = RuntimeError(err_msg)
                    if attempt < self.max_retries and self._is_transient_error(err_msg):
                        time.sleep(self.retry_delay_s * (2 ** attempt))
                        continue
                    raise last_err from exc

            status = envelope.get("status", "")
            if proc.returncode != 0 or (status and status != "SUCCESS"):
                err_detail = str(envelope.get("error") or proc.stderr.strip())
                err_msg = f"agy CLI returned status={status!r} rc={proc.returncode}: {err_detail}"
                last_err = RuntimeError(err_msg)
                if attempt < self.max_retries and self._is_transient_error(err_detail):
                    time.sleep(self.retry_delay_s * (2 ** attempt))
                    continue
                raise last_err

            last_err = None
            break

        if last_err is not None:
            raise last_err

        conv_id = envelope.get("conversation_id")
        if conv_id:
            self.conversation_id = str(conv_id)

        structured = envelope.get("structured_output")
        if structured is None and envelope.get("response"):
            try:
                structured = json.loads(envelope["response"])
            except json.JSONDecodeError:
                structured = None

        tool_calls: list[ToolCall] = []
        if isinstance(structured, dict):
            tool_names = [t["name"] for t in tools]
            if tool_names == ["submit_asm"] and "asm" in structured:
                tool_calls.append(
                    ToolCall(
                        id=f"agy_{self._call_counter}",
                        name="submit_asm",
                        arguments={
                            "rationale": structured.get("rationale", ""),
                            "asm": structured["asm"],
                        },
                    )
                )
            elif "action" in structured:
                action = str(structured["action"])
                args = {k: v for k, v in structured.items() if k != "action" and v is not None}
                tool_calls.append(ToolCall(id=f"agy_{self._call_counter}", name=action, arguments=args))

        usage = envelope.get("usage") or {}
        return LLMResponse(
            text=str(envelope.get("response", "")),
            tool_calls=tool_calls,
            input_tokens=int(usage.get("input_tokens", 0)),
            output_tokens=int(usage.get("output_tokens", 0)),
            raw=envelope,
        )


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


def create_llm_client(
    model_spec: str,
    root: Path | None = None,
    *,
    agy_sandbox: bool = True,
    agy_timeout: str = "5m",
    agy_mode: str | None = None,
    agy_bin: str | None = None,
) -> BaseLLMClient:
    """Create a provider client from '<provider>:<model>' (agy, anthropic, openai, local, gemini)."""
    load_dotenv(root=root)
    if ":" not in model_spec:
        raise ValueError(f"model_spec must be '<provider>:<model>', got '{model_spec}'")
    provider, model = model_spec.split(":", 1)
    if provider == "agy":
        effort: str | None = None
        if "@" in model:
            model, effort = model.split("@", 1)
        return AgyCLIClient(
            model=model,
            effort=effort,
            sandbox=agy_sandbox,
            print_timeout=agy_timeout,
            mode=agy_mode,
            agy_bin=agy_bin,
        )
    if provider == "anthropic":
        return AnthropicClient(model=model)
    if provider == "openai":
        return OpenAICompatClient(model=model, prefix="openai")
    if provider == "local":
        base = os.environ.get("OPENAI_BASE_URL", "http://localhost:8000/v1")
        return OpenAICompatClient(model=model, base_url=base, prefix="local")
    if provider == "gemini":
        return GeminiClient(model=model)
    raise ValueError(f"Unsupported LLM provider '{provider}'. Supported: agy, anthropic, openai, local, gemini.")
