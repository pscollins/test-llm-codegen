OUT_DIR ?= ../.toolchain/bin
CC_X86 ?= clang
CC_RISCV ?= riscv64-linux-gnu-gcc

CFLAGS_COMMON := -O2 -Wall -Wextra -std=c11
LDFLAGS_COMMON := -ldl -lm

GEMM_REF := ../benchmarks/gemm/ref.c

.PHONY: all x86_64 riscv64 clean

all: x86_64 riscv64

x86_64: $(OUT_DIR)/kernel_runner_x86_64

riscv64:
	@if command -v $(CC_RISCV) >/dev/null 2>&1; then \
		$(MAKE) $(OUT_DIR)/kernel_runner_riscv64 OUT_DIR=$(OUT_DIR) CC_RISCV=$(CC_RISCV); \
	else \
		echo "[harness] Skipping kernel_runner_riscv64 ($(CC_RISCV) not found on PATH)"; \
	fi

$(OUT_DIR)/kernel_runner_x86_64: kernel_runner.c abi_trampoline.h abi_trampoline_x86_64.S $(GEMM_REF)
	@mkdir -p $(OUT_DIR)
	$(CC_X86) $(CFLAGS_COMMON) -Dkernel_gemm=ref_kernel_gemm \
		kernel_runner.c abi_trampoline_x86_64.S $(GEMM_REF) \
		-o $@ $(LDFLAGS_COMMON)

$(OUT_DIR)/kernel_runner_riscv64: kernel_runner.c abi_trampoline.h abi_trampoline_riscv64.S $(GEMM_REF)
	@mkdir -p $(OUT_DIR)
	$(CC_RISCV) $(CFLAGS_COMMON) -Dkernel_gemm=ref_kernel_gemm \
		kernel_runner.c abi_trampoline_riscv64.S $(GEMM_REF) \
		-o $@ $(LDFLAGS_COMMON)

clean:
	rm -f $(OUT_DIR)/kernel_runner_x86_64 $(OUT_DIR)/kernel_runner_riscv64
