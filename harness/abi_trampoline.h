#ifndef TLC_ABI_TRAMPOLINE_H
#define TLC_ABI_TRAMPOLINE_H

#include <stdint.h>

typedef struct {
    void *fn;
    uint64_t gpr[6];
    double fpr[4];
} abi_call_args_t;

typedef struct {
    uint32_t clobber_mask;
    uint32_t sp_corrupted;
} abi_check_result_t;

/*
 * Invokes args->fn with up to 6 integer/pointer arguments and 4 double arguments
 * while filling all callee-saved registers with sentinel canaries and checking
 * register + stack pointer preservation on return.
 */
void abi_invoke_checked(const abi_call_args_t *args, abi_check_result_t *res);

/* Returns human-readable register name for bit index in clobber_mask, or NULL. */
const char *abi_reg_name(int bit_index);
int abi_reg_count(void);

#endif /* TLC_ABI_TRAMPOLINE_H */
