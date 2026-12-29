/*
 * RISC-V LP64D ABI canary trampoline (fuzz-pass only) + PC-validated ROI wrappers.
 *
 * Verifies preservation of:
 *   - sp
 *   - callee-saved registers: s0..s11 (bits 0..11), fs0..fs11 (bits 12..23)
 *   - 32 bytes of caller-frame stack canaries right above callee sp
 *   - floating-point rounding mode frm (flags_or_fp_bad bit 0)
 */

.section .bss
.balign 8
rv_saved_sp:
    .quad 0
rv_saved_res:
    .quad 0
rv_saved_frm:
    .quad 0

.section .rodata
.balign 8
rv_canaries:
    .quad 0x2233445566778800  /* s0 */
    .quad 0x2233445566778801  /* s1 */
    .quad 0x2233445566778802  /* s2 */
    .quad 0x2233445566778803  /* s3 */
    .quad 0x2233445566778804  /* s4 */
    .quad 0x2233445566778805  /* s5 */
    .quad 0x2233445566778806  /* s6 */
    .quad 0x2233445566778807  /* s7 */
    .quad 0x2233445566778808  /* s8 */
    .quad 0x2233445566778809  /* s9 */
    .quad 0x223344556677880a  /* s10 */
    .quad 0x223344556677880b  /* s11 */
    .quad 0x3ff123456789ab00  /* fs0 */
    .quad 0x3ff123456789ab01  /* fs1 */
    .quad 0x3ff123456789ab02  /* fs2 */
    .quad 0x3ff123456789ab03  /* fs3 */
    .quad 0x3ff123456789ab04  /* fs4 */
    .quad 0x3ff123456789ab05  /* fs5 */
    .quad 0x3ff123456789ab06  /* fs6 */
    .quad 0x3ff123456789ab07  /* fs7 */
    .quad 0x3ff123456789ab08  /* fs8 */
    .quad 0x3ff123456789ab09  /* fs9 */
    .quad 0x3ff123456789ab0a  /* fs10 */
    .quad 0x3ff123456789ab0b  /* fs11 */
    .quad 0x5a5a5a5a5a5a5a01  /* stack canary 0 */
    .quad 0x5a5a5a5a5a5a5a02  /* stack canary 1 */
    .quad 0x5a5a5a5a5a5a5a03  /* stack canary 2 */
    .quad 0x5a5a5a5a5a5a5a04  /* stack canary 3 */

.section .text

/* Exported PC-validated ROI sentinel functions for libperfsim.so */
.globl __tlc_roi_enter
.type __tlc_roi_enter, @function
__tlc_roi_enter:
    slti zero, zero, 0x701
    ret
.size __tlc_roi_enter, .-__tlc_roi_enter

.globl __tlc_roi_exit
.type __tlc_roi_exit, @function
__tlc_roi_exit:
    slti zero, zero, 0x702
    ret
.size __tlc_roi_exit, .-__tlc_roi_exit

.globl __tlc_warmup_enter
.type __tlc_warmup_enter, @function
__tlc_warmup_enter:
    slti zero, zero, 0x703
    ret
.size __tlc_warmup_enter, .-__tlc_warmup_enter

.globl __tlc_warmup_exit
.type __tlc_warmup_exit, @function
__tlc_warmup_exit:
    slti zero, zero, 0x704
    ret
.size __tlc_warmup_exit, .-__tlc_warmup_exit

.globl abi_invoke_checked
.type abi_invoke_checked, @function
abi_invoke_checked:
    /* 32B stack canaries (0..24) + 25*8=200B saved regs (32..231) -> 240B (16B aligned) */
    addi sp, sp, -240
    sd ra, 32(sp)
    sd s0, 40(sp)
    sd s1, 48(sp)
    sd s2, 56(sp)
    sd s3, 64(sp)
    sd s4, 72(sp)
    sd s5, 80(sp)
    sd s6, 88(sp)
    sd s7, 96(sp)
    sd s8, 104(sp)
    sd s9, 112(sp)
    sd s10, 120(sp)
    sd s11, 128(sp)
    fsd fs0, 136(sp)
    fsd fs1, 144(sp)
    fsd fs2, 152(sp)
    fsd fs3, 160(sp)
    fsd fs4, 168(sp)
    fsd fs5, 176(sp)
    fsd fs6, 184(sp)
    fsd fs7, 192(sp)
    fsd fs8, 200(sp)
    fsd fs9, 208(sp)
    fsd fs10, 216(sp)
    fsd fs11, 224(sp)

    la t0, rv_saved_sp
    sd sp, 0(t0)
    la t0, rv_saved_res
    sd a1, 0(t0)
    frrm t1
    la t0, rv_saved_frm
    sd t1, 0(t0)

    /* Load caller-frame stack canaries and callee-saved register canaries */
    la t3, rv_canaries
    ld t4, 192(t3)
    sd t4, 0(sp)
    ld t4, 200(t3)
    sd t4, 8(sp)
    ld t4, 208(t3)
    sd t4, 16(sp)
    ld t4, 216(t3)
    sd t4, 24(sp)

    ld s0, 0(t3)
    ld s1, 8(t3)
    ld s2, 16(t3)
    ld s3, 24(t3)
    ld s4, 32(t3)
    ld s5, 40(t3)
    ld s6, 48(t3)
    ld s7, 56(t3)
    ld s8, 64(t3)
    ld s9, 72(t3)
    ld s10, 80(t3)
    ld s11, 88(t3)
    fld fs0, 96(t3)
    fld fs1, 104(t3)
    fld fs2, 112(t3)
    fld fs3, 120(t3)
    fld fs4, 128(t3)
    fld fs5, 136(t3)
    fld fs6, 144(t3)
    fld fs7, 152(t3)
    fld fs8, 160(t3)
    fld fs9, 168(t3)
    fld fs10, 176(t3)
    fld fs11, 184(t3)

    /* Load fn and call arguments */
    mv t1, a0
    ld t0, 0(t1)
    fld fa0, 56(t1)
    fld fa1, 64(t1)
    fld fa2, 72(t1)
    fld fa3, 80(t1)
    ld a0, 8(t1)
    ld a1, 16(t1)
    ld a2, 24(t1)
    ld a3, 32(t1)
    ld a4, 40(t1)
    ld a5, 48(t1)

    jalr ra, t0, 0

    /* Check & recover sp */
    li t1, 0                    /* clobber_mask */
    li t2, 0                    /* sp_corrupted */
    li a6, 0                    /* stack_canary_bad */
    li a7, 0                    /* flags_or_fp_bad */

    la t0, rv_saved_sp
    ld t4, 0(t0)
    beq sp, t4, .Lrv_sp_ok
    li t2, 1
    mv sp, t4
.Lrv_sp_ok:

    /* Check frm preservation */
    la t0, rv_saved_frm
    ld t4, 0(t0)
    frrm t5
    beq t4, t5, .Lrv_frm_ok
    li a7, 1
    fsrm t4
.Lrv_frm_ok:

    /* Check caller-frame stack canaries */
    la t3, rv_canaries
    ld t4, 192(t3)
    ld t5, 0(sp)
    bne t4, t5, .Lrv_stack_bad
    ld t4, 200(t3)
    ld t5, 8(sp)
    bne t4, t5, .Lrv_stack_bad
    ld t4, 208(t3)
    ld t5, 16(sp)
    bne t4, t5, .Lrv_stack_bad
    ld t4, 216(t3)
    ld t5, 24(sp)
    beq t4, t5, .Lrv_stack_ok
.Lrv_stack_bad:
    li a6, 1
.Lrv_stack_ok:

    .macro CHECK_GPR reg, off, bit
    ld t4, \off(t3)
    beq \reg, t4, 1f
    li t5, 1
    slli t5, t5, \bit
    or t1, t1, t5
1:
    .endm

    .macro CHECK_FPR reg, off, bit
    ld t4, \off(t3)
    fmv.x.d t6, \reg
    beq t6, t4, 1f
    li t5, 1
    slli t5, t5, \bit
    or t1, t1, t5
1:
    .endm

    CHECK_GPR s0,   0,  0
    CHECK_GPR s1,   8,  1
    CHECK_GPR s2,  16,  2
    CHECK_GPR s3,  24,  3
    CHECK_GPR s4,  32,  4
    CHECK_GPR s5,  40,  5
    CHECK_GPR s6,  48,  6
    CHECK_GPR s7,  56,  7
    CHECK_GPR s8,  64,  8
    CHECK_GPR s9,  72,  9
    CHECK_GPR s10, 80, 10
    CHECK_GPR s11, 88, 11

    CHECK_FPR fs0,  96, 12
    CHECK_FPR fs1, 104, 13
    CHECK_FPR fs2, 112, 14
    CHECK_FPR fs3, 120, 15
    CHECK_FPR fs4, 128, 16
    CHECK_FPR fs5, 136, 17
    CHECK_FPR fs6, 144, 18
    CHECK_FPR fs7, 152, 19
    CHECK_FPR fs8, 160, 20
    CHECK_FPR fs9, 168, 21
    CHECK_FPR fs10, 176, 22
    CHECK_FPR fs11, 184, 23

    la t0, rv_saved_res
    ld t6, 0(t0)
    sw t1, 0(t6)
    sw t2, 4(t6)
    sw a6, 8(t6)
    sw a7, 12(t6)

    /* Restore caller registers */
    ld ra, 32(sp)
    ld s0, 40(sp)
    ld s1, 48(sp)
    ld s2, 56(sp)
    ld s3, 64(sp)
    ld s4, 72(sp)
    ld s5, 80(sp)
    ld s6, 88(sp)
    ld s7, 96(sp)
    ld s8, 104(sp)
    ld s9, 112(sp)
    ld s10, 120(sp)
    ld s11, 128(sp)
    fld fs0, 136(sp)
    fld fs1, 144(sp)
    fld fs2, 152(sp)
    fld fs3, 160(sp)
    fld fs4, 168(sp)
    fld fs5, 176(sp)
    fld fs6, 184(sp)
    fld fs7, 192(sp)
    fld fs8, 200(sp)
    fld fs9, 208(sp)
    fld fs10, 216(sp)
    fld fs11, 224(sp)
    addi sp, sp, 240
    ret
.size abi_invoke_checked, .-abi_invoke_checked

.section .note.GNU-stack,"",@progbits
