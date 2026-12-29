/*
 * System V AMD64 ABI canary trampoline (fuzz-pass only).
 *
 * Verifies preservation of:
 *   - rsp (and 16-byte alignment before call)
 *   - callee-saved GPRs: rbx (bit 0), rbp (bit 1), r12..r15 (bits 2..5)
 *   - 32 bytes of caller-frame stack canaries right above the return address
 *   - RFLAGS.DF == 0 (flags_or_fp_bad bit 0)
 *   - MXCSR control bits (mask 0xFFC0: DAZ, masks, rounding, FTZ) (flags_or_fp_bad bit 1)
 */

.section .bss
.balign 8
saved_rsp:
    .quad 0
saved_res:
    .quad 0
saved_mxcsr:
    .long 0
post_mxcsr:
    .long 0

.section .text
.globl abi_invoke_checked
.type abi_invoke_checked, @function
abi_invoke_checked:
    /* Save caller callee-saved GPRs (6 * 8 = 48 bytes) */
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    /* Entry rsp % 16 == 8; 48 + 40 = 88 bytes -> rsp % 16 == 0 before call */
    subq $40, %rsp

    movq %rsp, saved_rsp(%rip)
    movq %rsi, saved_res(%rip)

    /* Plant 32 bytes of caller-frame stack canaries at 0(%rsp)..24(%rsp) */
    movabsq $0x5A5A5A5A5A5A5A01, %rax
    movq %rax, 0(%rsp)
    movabsq $0x5A5A5A5A5A5A5A02, %rax
    movq %rax, 8(%rsp)
    movabsq $0x5A5A5A5A5A5A5A03, %rax
    movq %rax, 16(%rsp)
    movabsq $0x5A5A5A5A5A5A5A04, %rax
    movq %rax, 24(%rsp)

    /* Save MXCSR and ensure DF == 0 before calling candidate */
    stmxcsr saved_mxcsr(%rip)
    cld

    /* Load function pointer and arguments from args (%rdi) */
    movq %rdi, %r11
    movq 0(%r11), %r10          /* fn */

    movsd 56(%r11), %xmm0
    movsd 64(%r11), %xmm1
    movsd 72(%r11), %xmm2
    movsd 80(%r11), %xmm3

    movq 8(%r11), %rdi
    movq 16(%r11), %rsi
    movq 24(%r11), %rdx
    movq 32(%r11), %rcx
    movq 40(%r11), %r8
    movq 48(%r11), %r9

    /* Load sentinel canaries into callee-saved GPRs */
    movabsq $0x1122334455667701, %rbx
    movabsq $0x1122334455667702, %rbp
    movabsq $0x1122334455667703, %r12
    movabsq $0x1122334455667704, %r13
    movabsq $0x1122334455667705, %r14
    movabsq $0x1122334455667706, %r15

    callq *%r10

    /* Check & recover rsp FIRST (cmp/mov/xor do NOT modify DF!) */
    xorl %ecx, %ecx             /* clobber_mask */
    xorl %edx, %edx             /* sp_corrupted */
    xorl %r8d, %r8d             /* stack_canary_bad */
    xorl %r9d, %r9d             /* flags_or_fp_bad */

    movq saved_rsp(%rip), %rax
    cmpq %rax, %rsp
    je .Lsp_ok
    movl $1, %edx
    movq %rax, %rsp
.Lsp_ok:

    /* Check RFLAGS.DF == 0 (bit 10 = 0x400) now that rsp is valid */
    pushfq
    popq %rax
    cld
    testq $0x400, %rax
    jz .Ldf_ok
    orl $1, %r9d
.Ldf_ok:

    /* Check MXCSR control bits (mask 0xFFC0: DAZ, masks, rounding, FTZ) */
    stmxcsr post_mxcsr(%rip)
    movl saved_mxcsr(%rip), %eax
    movl post_mxcsr(%rip), %r10d
    xorl %r10d, %eax
    andl $0xFFC0, %eax
    jz .Lmxcsr_ok
    orl $2, %r9d
    ldmxcsr saved_mxcsr(%rip)
.Lmxcsr_ok:

    /* Check caller-frame stack canaries */
    movabsq $0x5A5A5A5A5A5A5A01, %rax
    cmpq %rax, 0(%rsp)
    jne .Lstack_bad
    movabsq $0x5A5A5A5A5A5A5A02, %rax
    cmpq %rax, 8(%rsp)
    jne .Lstack_bad
    movabsq $0x5A5A5A5A5A5A5A03, %rax
    cmpq %rax, 16(%rsp)
    jne .Lstack_bad
    movabsq $0x5A5A5A5A5A5A5A04, %rax
    cmpq %rax, 24(%rsp)
    je .Lstack_ok
.Lstack_bad:
    movl $1, %r8d
.Lstack_ok:

    /* Check callee-saved GPR canaries */
    movabsq $0x1122334455667701, %rax
    cmpq %rax, %rbx
    je .Lrbx_ok
    orl $1, %ecx
.Lrbx_ok:
    movabsq $0x1122334455667702, %rax
    cmpq %rax, %rbp
    je .Lrbp_ok
    orl $2, %ecx
.Lrbp_ok:
    movabsq $0x1122334455667703, %rax
    cmpq %rax, %r12
    je .Lr12_ok
    orl $4, %ecx
.Lr12_ok:
    movabsq $0x1122334455667704, %rax
    cmpq %rax, %r13
    je .Lr13_ok
    orl $8, %ecx
.Lr13_ok:
    movabsq $0x1122334455667705, %rax
    cmpq %rax, %r14
    je .Lr14_ok
    orl $16, %ecx
.Lr14_ok:
    movabsq $0x1122334455667706, %rax
    cmpq %rax, %r15
    je .Lr15_ok
    orl $32, %ecx
.Lr15_ok:

    movq saved_res(%rip), %rsi
    movl %ecx, 0(%rsi)
    movl %edx, 4(%rsi)
    movl %r8d, 8(%rsi)
    movl %r9d, 12(%rsi)

    addq $40, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    retq
.size abi_invoke_checked, .-abi_invoke_checked

.section .note.GNU-stack,"",@progbits
