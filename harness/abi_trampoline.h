#ifndef TLC_ABI_TRAMPOLINE_H
#define TLC_ABI_TRAMPOLINE_H

#include <stdint.h>

typedef struct {
    void *fn;
    uint64_t gpr[6];
    double fpr[4];
} abi_call_args_t;

typedef struct {
    uint32_t clobber_mask;      /* bit i set if callee-saved reg i was clobbered */
    uint32_t sp_corrupted;      /* 1 if rsp/sp changed across call */
    uint32_t stack_canary_bad;  /* 1 if caller-frame stack canary was clobbered */
    uint32_t flags_or_fp_bad;   /* x86_64: bit0=DF!=0, bit1=MXCSR ctrl changed; riscv64: bit0=frm changed */
} abi_check_result_t;

void abi_invoke_checked(const abi_call_args_t *args, abi_check_result_t *res);

const char *abi_reg_name(int bit_index);
int abi_reg_count(void);

#endif /* TLC_ABI_TRAMPOLINE_H */
