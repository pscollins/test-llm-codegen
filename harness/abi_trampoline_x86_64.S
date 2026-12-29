/*
 * System V AMD64 ABI canary trampoline.
 *
 * Tests preservation of rsp and callee-saved GPRs:
 *   bit 0: rbx
 *   bit 1: rbp
 *   bit 2: r12
 *   bit 3: r13
 *   bit 4: r14
 *   bit 5: r15
 */

.section .bss
.balign 8
saved_rsp:
    .quad 0
saved_res:
    .quad 0

.section .text
.globl abi_invoke_checked
.type abi_invoke_checked, @function
abi_invoke_checked:
    /* Save caller callee-saved registers (6 * 8 = 48 bytes) */
    pushq %rbx
    pushq %rbp
    pushq %r12
    pushq %r13
    pushq %r14
    pushq %r15
    /* Entry rsp % 16 == 8; after 48 + 8 = 56 bytes, rsp % 16 == 0 before call */
    subq $8, %rsp

    movq %rsp, saved_rsp(%rip)
    movq %rsi, saved_res(%rip)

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

    /* Load sentinel canaries into callee-saved registers */
    movabsq $0x1122334455667701, %rbx
    movabsq $0x1122334455667702, %rbp
    movabsq $0x1122334455667703, %r12
    movabsq $0x1122334455667704, %r13
    movabsq $0x1122334455667705, %r14
    movabsq $0x1122334455667706, %r15

    callq *%r10

    xorl %ecx, %ecx             /* clobber_mask = 0 */
    xorl %edx, %edx             /* sp_corrupted = 0 */

    movq saved_rsp(%rip), %rax
    cmpq %rax, %rsp
    je .Lsp_ok
    movl $1, %edx
    movq %rax, %rsp             /* recover stack safely */
.Lsp_ok:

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

    addq $8, %rsp
    popq %r15
    popq %r14
    popq %r13
    popq %r12
    popq %rbp
    popq %rbx
    retq
.size abi_invoke_checked, .-abi_invoke_checked

.section .note.GNU-stack,"",@progbits
