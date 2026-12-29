OUT_DIR ?= ../.toolchain/bin
CC_X86 ?= clang
CC_RISCV ?= riscv64-linux-gnu-gcc

CFLAGS_COMMON := -O2 -Wall -Wextra -std=c11
LDFLAGS_COMMON := -ldl -Wl,--no-as-needed -lm -Wl,--as-needed

REF_SRCS := \
	../benchmarks/gemm/ref.c \
	../benchmarks/2mm/ref.c \
	../benchmarks/trmm/ref.c \
	../benchmarks/cholesky/ref.c \
	../benchmarks/atax/ref.c \
	../benchmarks/bicg/ref.c \
	../benchmarks/mvt/ref.c \
	../benchmarks/jacobi-2d/ref.c \
	../benchmarks/seidel-2d/ref.c \
	../benchmarks/fdtd-2d/ref.c \
	../benchmarks/chacha20_stream/ref.c \
	../benchmarks/crc32_buf/ref.c \
	../benchmarks/floyd_warshall/ref.c \
	../benchmarks/binary_search_batch/ref.c

REF_DEFS := \
	-Dkernel_gemm=ref_kernel_gemm \
	-Dkernel_2mm=ref_kernel_2mm \
	-Dkernel_trmm=ref_kernel_trmm \
	-Dkernel_cholesky=ref_kernel_cholesky \
	-Dkernel_atax=ref_kernel_atax \
	-Dkernel_bicg=ref_kernel_bicg \
	-Dkernel_mvt=ref_kernel_mvt \
	-Dkernel_jacobi_2d=ref_kernel_jacobi_2d \
	-Dkernel_seidel_2d=ref_kernel_seidel_2d \
	-Dkernel_fdtd_2d=ref_kernel_fdtd_2d \
	-Dkernel_chacha20_stream=ref_kernel_chacha20_stream \
	-Dkernel_crc32_buf=ref_kernel_crc32_buf \
	-Dkernel_floyd_warshall=ref_kernel_floyd_warshall \
	-Dkernel_binary_search_batch=ref_kernel_binary_search_batch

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

# Notice: kernel_runner NEVER links any ref.c — golden answers stay strictly out-of-process!
$(OUT_DIR)/kernel_runner_x86_64: kernel_runner.c abi_trampoline.h gemm_cases.h all_kernels.h abi_trampoline_x86_64.S
	@mkdir -p $(OUT_DIR)
	$(CC_X86) $(CFLAGS_COMMON) -rdynamic \
		kernel_runner.c abi_trampoline_x86_64.S \
		-o $@ $(LDFLAGS_COMMON)

$(OUT_DIR)/kernel_runner_riscv64: kernel_runner.c abi_trampoline.h gemm_cases.h all_kernels.h abi_trampoline_riscv64.S
	@mkdir -p $(OUT_DIR)
	$(CC_RISCV) $(CFLAGS_COMMON) -no-pie -rdynamic \
		kernel_runner.c abi_trampoline_riscv64.S \
		-o $@ $(LDFLAGS_COMMON)

$(OUT_DIR)/ref_oracle_x86_64: ref_oracle.c gemm_cases.h all_kernels.h $(REF_SRCS)
	@mkdir -p $(OUT_DIR)
	$(CC_X86) $(CFLAGS_COMMON) $(REF_DEFS) \
		ref_oracle.c $(REF_SRCS) \
		-o $@ -lm

clean:
	rm -f $(OUT_DIR)/kernel_runner_x86_64 $(OUT_DIR)/kernel_runner_riscv64 $(OUT_DIR)/ref_oracle_x86_64
