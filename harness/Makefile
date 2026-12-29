OUT_DIR ?= ../.toolchain/bin
CC_X86 ?= clang
CC_RISCV ?= riscv64-linux-gnu-gcc

CFLAGS_COMMON := -O2 -Wall -Wextra -std=c11
LDFLAGS_COMMON := -ldl -lm

GEMM_REF := ../benchmarks/gemm/ref.c

.PHONY: all x86_64 riscv64 oracle clean

all: x86_64 oracle riscv64

x86_64: $(OUT_DIR)/kernel_runner_x86_64

oracle: $(OUT_DIR)/ref_oracle_x86_64

riscv64:
	@if command -v $(CC_RISCV) >/dev/null 2>&1; then \
		$(MAKE) $(OUT_DIR)/kernel_runner_riscv64 OUT_DIR=$(OUT_DIR) CC_RISCV=$(CC_RISCV); \
	else \
		echo "[harness] Skipping kernel_runner_riscv64 ($(CC_RISCV) not found on PATH)"; \
	fi

# Notice: kernel_runner NEVER links ref.c — expected answers stay strictly out-of-process!
$(OUT_DIR)/kernel_runner_x86_64: kernel_runner.c abi_trampoline.h gemm_cases.h abi_trampoline_x86_64.S
	@mkdir -p $(OUT_DIR)
	$(CC_X86) $(CFLAGS_COMMON) \
		kernel_runner.c abi_trampoline_x86_64.S \
		-o $@ $(LDFLAGS_COMMON)

$(OUT_DIR)/kernel_runner_riscv64: kernel_runner.c abi_trampoline.h gemm_cases.h abi_trampoline_riscv64.S
	@mkdir -p $(OUT_DIR)
	$(CC_RISCV) $(CFLAGS_COMMON) -no-pie -rdynamic \
		kernel_runner.c abi_trampoline_riscv64.S \
		-o $@ $(LDFLAGS_COMMON)

$(OUT_DIR)/ref_oracle_x86_64: ref_oracle.c gemm_cases.h $(GEMM_REF)
	@mkdir -p $(OUT_DIR)
	$(CC_X86) $(CFLAGS_COMMON) -Dkernel_gemm=ref_kernel_gemm \
		ref_oracle.c $(GEMM_REF) \
		-o $@ -lm

clean:
	rm -f $(OUT_DIR)/kernel_runner_x86_64 $(OUT_DIR)/kernel_runner_riscv64 $(OUT_DIR)/ref_oracle_x86_64
