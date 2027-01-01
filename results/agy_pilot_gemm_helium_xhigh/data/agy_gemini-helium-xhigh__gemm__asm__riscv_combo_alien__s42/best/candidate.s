.macro m_c21 off0, off1, off2, adv, inca
    fld f20, \off0(a0)
    fld f21, \off0(a1)
    fld f22, \off0(a2)
    fld f23, \off0(a3)
    fld f24, \off1(a0)
    fld f25, \off1(a1)
    fld f26, \off1(a2)
    fld f27, \off1(a3)

    fld f28, 0(t0)
    fld f29, 0(t1)
    fmul.d f30, f20, f28
    fmul.d f31, f21, f28
    fmadd.d f30, f24, f29, f30
    fmadd.d f31, f25, f29, f31
    fadd.d f0, f0, f30
    fadd.d f5, f5, f31
    fmul.d f30, f22, f28
    fmul.d f31, f23, f28
    fmadd.d f30, f26, f29, f30
    fmadd.d f31, f27, f29, f31
    fadd.d f10, f10, f30
    fadd.d f15, f15, f31

    fld f28, 8(t0)
    fld f29, 8(t1)
    fmul.d f30, f20, f28
    fmul.d f31, f21, f28
    fmadd.d f30, f24, f29, f30
    fmadd.d f31, f25, f29, f31
    fadd.d f1, f1, f30
    fadd.d f6, f6, f31
    fmul.d f30, f22, f28
    fmul.d f31, f23, f28
    fmadd.d f30, f26, f29, f30
    fmadd.d f31, f27, f29, f31
    fadd.d f11, f11, f30
    fadd.d f16, f16, f31

    fld f28, 16(t0)
    fld f29, 16(t1)
    fmul.d f30, f20, f28
    fmul.d f31, f21, f28
    fmadd.d f30, f24, f29, f30
    fmadd.d f31, f25, f29, f31
    fadd.d f2, f2, f30
    fadd.d f7, f7, f31
    fmul.d f30, f22, f28
    fmul.d f31, f23, f28
    fmadd.d f30, f26, f29, f30
    fmadd.d f31, f27, f29, f31
    fadd.d f12, f12, f30
    fadd.d f17, f17, f31

    fld f28, 24(t0)
    fld f29, 24(t1)
    fmul.d f30, f20, f28
    fmul.d f31, f21, f28
    fmadd.d f30, f24, f29, f30
    fmadd.d f31, f25, f29, f31
    fadd.d f3, f3, f30
    fadd.d f8, f8, f31
    fmul.d f30, f22, f28
    fmul.d f31, f23, f28
    fmadd.d f30, f26, f29, f30
    fmadd.d f31, f27, f29, f31
    fadd.d f13, f13, f30
    fadd.d f18, f18, f31

    fld f28, 32(t0)
    fld f29, 32(t1)
    .if \adv
    add t0, t0, s9
    add t1, t1, s9
    .endif
    fmul.d f30, f20, f28
    fmul.d f31, f21, f28
    fmadd.d f30, f24, f29, f30
    fmadd.d f31, f25, f29, f31
    fadd.d f4, f4, f30
    fadd.d f9, f9, f31
    fmul.d f30, f22, f28
    fmul.d f31, f23, f28
    fmadd.d f30, f26, f29, f30
    fmadd.d f31, f27, f29, f31
    fadd.d f14, f14, f30
    fadd.d f19, f19, f31

    fld f20, \off2(a0)
    fld f21, \off2(a1)
    fld f22, \off2(a2)
    fld f23, \off2(a3)
    .if \inca
    addi a0, a0, \inca
    addi a1, a1, \inca
    addi a2, a2, \inca
    addi a3, a3, \inca
    .endif
    fld f24, 0(t2)
    fld f25, 8(t2)
    fld f26, 16(t2)
    fld f27, 24(t2)
    fld f28, 32(t2)
    .if \adv
    add t2, t2, s9
    .endif
    fmadd.d f0, f20, f24, f0
    fmadd.d f5, f21, f24, f5
    fmadd.d f10, f22, f24, f10
    fmadd.d f15, f23, f24, f15
    fmadd.d f1, f20, f25, f1
    fmadd.d f6, f21, f25, f6
    fmadd.d f11, f22, f25, f11
    fmadd.d f16, f23, f25, f16
    fmadd.d f2, f20, f26, f2
    fmadd.d f7, f21, f26, f7
    fmadd.d f12, f22, f26, f12
    fmadd.d f17, f23, f26, f17
    fmadd.d f3, f20, f27, f3
    fmadd.d f8, f21, f27, f8
    fmadd.d f13, f22, f27, f13
    fmadd.d f18, f23, f27, f18
    fmadd.d f4, f20, f28, f4
    fmadd.d f9, f21, f28, f9
    fmadd.d f14, f22, f28, f14
    fmadd.d f19, f23, f28, f19
.endm

.macro m_r3_c21 off0, off1, off2, adv, inca
    fld f20, \off0(a0)
    fld f21, \off0(a1)
    fld f22, \off0(a2)
    fld f23, \off0(a3)
    fld f24, \off1(a0)
    fld f25, \off1(a1)
    fld f26, \off1(a2)
    fld f27, \off1(a3)

    fld f28, 0(t0)
    fld f29, 0(t1)
    fmul.d f30, f20, f28
    fmul.d f31, f21, f28
    fmadd.d f30, f24, f29, f30
    fmadd.d f31, f25, f29, f31
    fadd.d f0, f0, f30
    fadd.d f3, f3, f31
    fmul.d f30, f22, f28
    fmul.d f31, f23, f28
    fmadd.d f30, f26, f29, f30
    fmadd.d f31, f27, f29, f31
    fadd.d f6, f6, f30
    fadd.d f9, f9, f31

    fld f28, 8(t0)
    fld f29, 8(t1)
    fmul.d f30, f20, f28
    fmul.d f31, f21, f28
    fmadd.d f30, f24, f29, f30
    fmadd.d f31, f25, f29, f31
    fadd.d f1, f1, f30
    fadd.d f4, f4, f31
    fmul.d f30, f22, f28
    fmul.d f31, f23, f28
    fmadd.d f30, f26, f29, f30
    fmadd.d f31, f27, f29, f31
    fadd.d f7, f7, f30
    fadd.d f10, f10, f31

    fld f28, 16(t0)
    fld f29, 16(t1)
    .if \adv
    add t0, t0, s9
    add t1, t1, s9
    .endif
    fmul.d f30, f20, f28
    fmul.d f31, f21, f28
    fmadd.d f30, f24, f29, f30
    fmadd.d f31, f25, f29, f31
    fadd.d f2, f2, f30
    fadd.d f5, f5, f31
    fmul.d f30, f22, f28
    fmul.d f31, f23, f28
    fmadd.d f30, f26, f29, f30
    fmadd.d f31, f27, f29, f31
    fadd.d f8, f8, f30
    fadd.d f11, f11, f31

    fld f20, \off2(a0)
    fld f21, \off2(a1)
    fld f22, \off2(a2)
    fld f23, \off2(a3)
    .if \inca
    addi a0, a0, \inca
    addi a1, a1, \inca
    addi a2, a2, \inca
    addi a3, a3, \inca
    .endif
    fld f24, 0(t2)
    fld f25, 8(t2)
    fld f26, 16(t2)
    .if \adv
    add t2, t2, s9
    .endif
    fmadd.d f0, f20, f24, f0
    fmadd.d f3, f21, f24, f3
    fmadd.d f6, f22, f24, f6
    fmadd.d f9, f23, f24, f9
    fmadd.d f1, f20, f25, f1
    fmadd.d f4, f21, f25, f4
    fmadd.d f7, f22, f25, f7
    fmadd.d f10, f23, f25, f10
    fmadd.d f2, f20, f26, f2
    fmadd.d f5, f21, f26, f5
    fmadd.d f8, f22, f26, f8
    fmadd.d f11, f23, f26, f11
.endm

    .text
    .align 2
    .globl kernel_gemm
    .type kernel_gemm, @function
kernel_gemm:
    blez a0, .Lret_fast
    blez a1, .Lret_fast
    blez a2, .Lscale_only

    addi sp, sp, -256
    sd s0, 0(sp)
    sd s1, 8(sp)
    sd s2, 16(sp)
    sd s3, 24(sp)
    sd s4, 32(sp)
    sd s5, 40(sp)
    sd s6, 48(sp)
    sd s7, 56(sp)
    sd s8, 64(sp)
    sd s9, 72(sp)
    sd s10, 80(sp)
    sd s11, 88(sp)
    fsd fs0, 96(sp)
    fsd fs1, 104(sp)
    fsd fs2, 112(sp)
    fsd fs3, 120(sp)
    fsd fs4, 128(sp)
    fsd fs5, 136(sp)
    fsd fs6, 144(sp)
    fsd fs7, 152(sp)
    fsd fs8, 160(sp)
    fsd fs9, 168(sp)
    fsd fs10, 176(sp)
    fsd fs11, 184(sp)
    sd a0, 208(sp)
    sd a1, 216(sp)

    addi t0, x0, 8
    addi t1, x0, 4
    addi t2, x0, 5
    addi t3, x0, 2
    addi t4, x0, 3

    mv s0, a3
    mv s1, a4
    mv s2, a5
    mv s3, a2

    div s11, a0, t1
    div a6, a1, t2
    mul t5, a6, t2
    sub a7, a1, t5
    sd t5, 224(sp)
    sd a6, 232(sp)
    sd a7, 240(sp)
    mul t5, s11, t1
    sd t5, 248(sp)

    mul s4, s3, t0
    mul s7, a1, t0
    mul t6, t0, t2

    mul a7, s4, t1
    mul s8, s7, t3
    mul s9, s7, t4
    mul s10, s7, t1

    fmv.x.d s5, fa0
    fmv.x.d s6, fa1

    bnez s11, 1f
    j .Lrem_setup
1:
    bnez a6, 1f
    j .Lrem_setup
1:
    mv t4, x0
.Ldiag_loop:
    mv t5, x0
.Ljj_loop:
    add a4, s4, s4
    add a0, t5, t4
    mul a3, t5, t6
    rem a0, a0, s11
    add a1, a4, s4
    mul a2, a0, s10
    mul a0, a0, a7
    add t0, s2, a3
    add a5, s0, a2
    add a0, s1, a0
.Ljj_body:
    add a5, a5, a3
    add a2, a0, a4
    add a3, a0, a1
    add a1, a0, s4
    add t1, t0, s7
    add t2, t0, s8
    addi t5, t5, 1

    addi a4, s3, -48
    bgez a4, 1f
    j .Lmain_k_lt48
1:
    fld f20, 0(a0)
    fld f21, 0(a1)
    fld f22, 0(a2)
    fld f23, 0(a3)
    fld f24, 8(a0)
    fld f25, 8(a1)
    fld f26, 8(a2)
    fld f27, 8(a3)

    fld f28, 0(t0)
    fld f29, 0(t1)
    fmul.d f0, f20, f28
    fmul.d f5, f21, f28
    fmadd.d f0, f24, f29, f0
    fmadd.d f5, f25, f29, f5
    fmul.d f10, f22, f28
    fmul.d f15, f23, f28
    fmadd.d f10, f26, f29, f10
    fmadd.d f15, f27, f29, f15

    fld f28, 8(t0)
    fld f29, 8(t1)
    fmul.d f1, f20, f28
    fmul.d f6, f21, f28
    fmadd.d f1, f24, f29, f1
    fmadd.d f6, f25, f29, f6
    fmul.d f11, f22, f28
    fmul.d f16, f23, f28
    fmadd.d f11, f26, f29, f11
    fmadd.d f16, f27, f29, f16

    fld f28, 16(t0)
    fld f29, 16(t1)
    fmul.d f2, f20, f28
    fmul.d f7, f21, f28
    fmadd.d f2, f24, f29, f2
    fmadd.d f7, f25, f29, f7
    fmul.d f12, f22, f28
    fmul.d f17, f23, f28
    fmadd.d f12, f26, f29, f12
    fmadd.d f17, f27, f29, f17

    fld f28, 24(t0)
    fld f29, 24(t1)
    fmul.d f3, f20, f28
    fmul.d f8, f21, f28
    fmadd.d f3, f24, f29, f3
    fmadd.d f8, f25, f29, f8
    fmul.d f13, f22, f28
    fmul.d f18, f23, f28
    fmadd.d f13, f26, f29, f13
    fmadd.d f18, f27, f29, f18

    fld f28, 32(t0)
    fld f29, 32(t1)
    add t0, t0, s9
    add t1, t1, s9
    fmul.d f4, f20, f28
    fmul.d f9, f21, f28
    fmadd.d f4, f24, f29, f4
    fmadd.d f9, f25, f29, f9
    fmul.d f14, f22, f28
    fmul.d f19, f23, f28
    fmadd.d f14, f26, f29, f14
    fmadd.d f19, f27, f29, f19

    fld f20, 16(a0)
    fld f21, 16(a1)
    fld f22, 16(a2)
    fld f23, 16(a3)
    fld f24, 0(t2)
    fld f25, 8(t2)
    fld f26, 16(t2)
    fld f27, 24(t2)
    fld f28, 32(t2)
    add t2, t2, s9
    fmadd.d f0, f20, f24, f0
    fmadd.d f5, f21, f24, f5
    fmadd.d f10, f22, f24, f10
    fmadd.d f15, f23, f24, f15
    fmadd.d f1, f20, f25, f1
    fmadd.d f6, f21, f25, f6
    fmadd.d f11, f22, f25, f11
    fmadd.d f16, f23, f25, f16
    fmadd.d f2, f20, f26, f2
    fmadd.d f7, f21, f26, f7
    fmadd.d f12, f22, f26, f12
    fmadd.d f17, f23, f26, f17
    fmadd.d f3, f20, f27, f3
    fmadd.d f8, f21, f27, f8
    fmadd.d f13, f22, f27, f13
    fmadd.d f18, f23, f27, f18
    fmadd.d f4, f20, f28, f4
    fmadd.d f9, f21, f28, f9
    fmadd.d f14, f22, f28, f14
    fmadd.d f19, f23, f28, f19

    m_c21 24, 32, 40, 1, 0
    m_c21 48, 56, 64, 1, 0
    m_c21 72, 80, 88, 1, 0
    m_c21 96, 104, 112, 1, 0
    m_c21 120, 128, 136, 1, 0
    m_c21 144, 152, 160, 1, 0
    m_c21 168, 176, 184, 1, 0
    m_c21 192, 200, 208, 1, 0
    m_c21 216, 224, 232, 1, 0
    m_c21 240, 248, 256, 1, 0
    m_c21 264, 272, 280, 1, 0
    m_c21 288, 296, 304, 1, 0
    m_c21 312, 320, 328, 1, 0
    m_c21 336, 344, 352, 1, 0
    m_c21 360, 368, 376, 0, 0

    bnez a4, 1f
    j .Lmain_store
1:
    addi a0, a0, 384
    addi a1, a1, 384
    addi a2, a2, 384
    addi a3, a3, 384
    add t0, t0, s9
    add t1, t1, s9
    add t2, t2, s9
    j .Lmain_k12_enter

.Lmain_k_lt48:
    addi a4, s3, -12
    bgez a4, 1f
    j .Lmain_k_small
1:
    fld f20, 0(a0)
    fld f21, 0(a1)
    fld f22, 0(a2)
    fld f23, 0(a3)
    fld f24, 8(a0)
    fld f25, 8(a1)
    fld f26, 8(a2)
    fld f27, 8(a3)

    fld f28, 0(t0)
    fld f29, 0(t1)
    fmul.d f0, f20, f28
    fmul.d f5, f21, f28
    fmadd.d f0, f24, f29, f0
    fmadd.d f5, f25, f29, f5
    fmul.d f10, f22, f28
    fmul.d f15, f23, f28
    fmadd.d f10, f26, f29, f10
    fmadd.d f15, f27, f29, f15

    fld f28, 8(t0)
    fld f29, 8(t1)
    fmul.d f1, f20, f28
    fmul.d f6, f21, f28
    fmadd.d f1, f24, f29, f1
    fmadd.d f6, f25, f29, f6
    fmul.d f11, f22, f28
    fmul.d f16, f23, f28
    fmadd.d f11, f26, f29, f11
    fmadd.d f16, f27, f29, f16

    fld f28, 16(t0)
    fld f29, 16(t1)
    fmul.d f2, f20, f28
    fmul.d f7, f21, f28
    fmadd.d f2, f24, f29, f2
    fmadd.d f7, f25, f29, f7
    fmul.d f12, f22, f28
    fmul.d f17, f23, f28
    fmadd.d f12, f26, f29, f12
    fmadd.d f17, f27, f29, f17

    fld f28, 24(t0)
    fld f29, 24(t1)
    fmul.d f3, f20, f28
    fmul.d f8, f21, f28
    fmadd.d f3, f24, f29, f3
    fmadd.d f8, f25, f29, f8
    fmul.d f13, f22, f28
    fmul.d f18, f23, f28
    fmadd.d f13, f26, f29, f13
    fmadd.d f18, f27, f29, f18

    fld f28, 32(t0)
    fld f29, 32(t1)
    add t0, t0, s9
    add t1, t1, s9
    fmul.d f4, f20, f28
    fmul.d f9, f21, f28
    fmadd.d f4, f24, f29, f4
    fmadd.d f9, f25, f29, f9
    fmul.d f14, f22, f28
    fmul.d f19, f23, f28
    fmadd.d f14, f26, f29, f14
    fmadd.d f19, f27, f29, f19

    fld f20, 16(a0)
    fld f21, 16(a1)
    fld f22, 16(a2)
    fld f23, 16(a3)
    fld f24, 0(t2)
    fld f25, 8(t2)
    fld f26, 16(t2)
    fld f27, 24(t2)
    fld f28, 32(t2)
    add t2, t2, s9
    fmadd.d f0, f20, f24, f0
    fmadd.d f5, f21, f24, f5
    fmadd.d f10, f22, f24, f10
    fmadd.d f15, f23, f24, f15
    fmadd.d f1, f20, f25, f1
    fmadd.d f6, f21, f25, f6
    fmadd.d f11, f22, f25, f11
    fmadd.d f16, f23, f25, f16
    fmadd.d f2, f20, f26, f2
    fmadd.d f7, f21, f26, f7
    fmadd.d f12, f22, f26, f12
    fmadd.d f17, f23, f26, f17
    fmadd.d f3, f20, f27, f3
    fmadd.d f8, f21, f27, f8
    fmadd.d f13, f22, f27, f13
    fmadd.d f18, f23, f27, f18
    fmadd.d f4, f20, f28, f4
    fmadd.d f9, f21, f28, f9
    fmadd.d f14, f22, f28, f14
    fmadd.d f19, f23, f28, f19

    m_c21 24, 32, 40, 1, 0
    m_c21 48, 56, 64, 1, 0
    m_c21 72, 80, 88, 1, 96
    addi a4, s3, -12

.Lmain_k12_enter:
    addi a4, a4, -12
    bltz a4, .Lmain_k12_done

.Lmain_k12:
    addi a4, a4, -12
    m_c21 0, 8, 16, 1, 0
    m_c21 24, 32, 40, 1, 0
    m_c21 48, 56, 64, 1, 0
    m_c21 72, 80, 88, 1, 96
    bgez a4, .Lmain_k12

.Lmain_k12_done:
    addi a4, a4, 12
    beqz a4, .Lmain_store

    addi a4, a4, -3
    bltz a4, .Lmain_k3_done
.Lmain_k3:
    addi a4, a4, -3
    m_c21 0, 8, 16, 1, 24
    bgez a4, .Lmain_k3
.Lmain_k3_done:
    addi a4, a4, 3
    beqz a4, .Lmain_store
    j .Lmain_ktail

.Lmain_k_small:
    fld f20, 0(a0)
    fld f21, 0(a1)
    fld f22, 0(a2)
    fld f23, 0(a3)
    addi a0, a0, 8
    addi a1, a1, 8
    addi a2, a2, 8
    addi a3, a3, 8
    fld f28, 0(t0)
    fld f29, 8(t0)
    fmul.d f0, f20, f28
    fmul.d f5, f21, f28
    fmul.d f10, f22, f28
    fmul.d f15, f23, f28
    fld f28, 16(t0)
    fmul.d f1, f20, f29
    fmul.d f6, f21, f29
    fmul.d f11, f22, f29
    fmul.d f16, f23, f29
    fld f29, 24(t0)
    fmul.d f2, f20, f28
    fmul.d f7, f21, f28
    fmul.d f12, f22, f28
    fmul.d f17, f23, f28
    fld f28, 32(t0)
    add t0, t0, s7
    fmul.d f3, f20, f29
    fmul.d f8, f21, f29
    fmul.d f13, f22, f29
    fmul.d f18, f23, f29
    fmul.d f4, f20, f28
    fmul.d f9, f21, f28
    fmul.d f14, f22, f28
    fmul.d f19, f23, f28
    addi a4, s3, -1
    beqz a4, .Lmain_store

.Lmain_ktail:
    fld f20, 0(a0)
    fld f21, 0(a1)
    fld f22, 0(a2)
    fld f23, 0(a3)
    addi a0, a0, 8
    addi a1, a1, 8
    addi a2, a2, 8
    addi a3, a3, 8
    fld f28, 0(t0)
    fld f29, 8(t0)
    fmul.d f30, f20, f28
    fmul.d f31, f21, f28
    fadd.d f0, f0, f30
    fadd.d f5, f5, f31
    fmul.d f30, f22, f28
    fmul.d f31, f23, f28
    fadd.d f10, f10, f30
    fadd.d f15, f15, f31
    fld f28, 16(t0)
    fmul.d f30, f20, f29
    fmul.d f31, f21, f29
    fadd.d f1, f1, f30
    fadd.d f6, f6, f31
    fmul.d f30, f22, f29
    fmul.d f31, f23, f29
    fadd.d f11, f11, f30
    fadd.d f16, f16, f31
    fld f29, 24(t0)
    fmul.d f30, f20, f28
    fmul.d f31, f21, f28
    fadd.d f2, f2, f30
    fadd.d f7, f7, f31
    fmul.d f30, f22, f28
    fmul.d f31, f23, f28
    fadd.d f12, f12, f30
    fadd.d f17, f17, f31
    fld f28, 32(t0)
    add t0, t0, s7
    fmul.d f30, f20, f29
    fmul.d f31, f21, f29
    fadd.d f3, f3, f30
    fadd.d f8, f8, f31
    fmul.d f30, f22, f29
    fmul.d f31, f23, f29
    fadd.d f13, f13, f30
    fadd.d f18, f18, f31
    fmul.d f30, f20, f28
    fmul.d f31, f21, f28
    fadd.d f4, f4, f30
    fadd.d f9, f9, f31
    fmul.d f30, f22, f28
    fmul.d f31, f23, f28
    fadd.d f14, f14, f30
    fadd.d f19, f19, f31
    addi a4, a4, -1
    bnez a4, .Lmain_ktail

.Lmain_store:
    fmv.d.x f20, s5
    fmv.d.x f21, s6
    add a0, t5, t4
    mul a3, t5, t6
    add a4, s4, s4
    add t3, a5, s7
    add t1, a5, s8
    add t2, a5, s9
    add t0, s2, a3

    fld f22, 0(a5)
    fld f23, 8(a5)
    fld f24, 16(a5)
    fld f25, 24(a5)
    fld f26, 32(a5)
    fmul.d f0, f0, f20
    fmul.d f1, f1, f20
    fmul.d f2, f2, f20
    fmul.d f3, f3, f20
    fmul.d f4, f4, f20
    fmul.d f22, f22, f21
    fmul.d f23, f23, f21
    fmul.d f24, f24, f21
    fmul.d f25, f25, f21
    fmul.d f26, f26, f21
    fadd.d f22, f22, f0
    fadd.d f23, f23, f1
    fadd.d f24, f24, f2
    fadd.d f25, f25, f3
    fadd.d f26, f26, f4
    fsd f22, 0(a5)
    fsd f23, 8(a5)
    fsd f24, 16(a5)
    fsd f25, 24(a5)
    fsd f26, 32(a5)

    rem a0, a0, s11
    add a1, a4, s4
    mul a2, a0, s10
    mul a0, a0, a7
    add a5, s0, a2
    add a0, s1, a0

    fld f22, 0(t3)
    fld f23, 8(t3)
    fld f24, 16(t3)
    fld f25, 24(t3)
    fld f26, 32(t3)
    fld f27, 0(t1)
    fld f28, 8(t1)
    fld f29, 16(t1)
    fld f30, 24(t1)
    fld f31, 32(t1)
    fmul.d f5, f5, f20
    fmul.d f6, f6, f20
    fmul.d f7, f7, f20
    fmul.d f8, f8, f20
    fmul.d f9, f9, f20
    fmul.d f10, f10, f20
    fmul.d f11, f11, f20
    fmul.d f12, f12, f20
    fmul.d f13, f13, f20
    fmul.d f14, f14, f20
    fmul.d f22, f22, f21
    fmul.d f23, f23, f21
    fmul.d f24, f24, f21
    fmul.d f25, f25, f21
    fmul.d f26, f26, f21
    fmul.d f27, f27, f21
    fmul.d f28, f28, f21
    fmul.d f29, f29, f21
    fmul.d f30, f30, f21
    fmul.d f31, f31, f21
    fadd.d f22, f22, f5
    fadd.d f23, f23, f6
    fadd.d f24, f24, f7
    fadd.d f25, f25, f8
    fadd.d f26, f26, f9
    fadd.d f27, f27, f10
    fadd.d f28, f28, f11
    fadd.d f29, f29, f12
    fadd.d f30, f30, f13
    fadd.d f31, f31, f14
    fsd f22, 0(t3)
    fsd f23, 8(t3)
    fsd f24, 16(t3)
    fsd f25, 24(t3)
    fsd f26, 32(t3)
    fsd f27, 0(t1)
    fsd f28, 8(t1)
    fsd f29, 16(t1)
    fsd f30, 24(t1)
    fsd f31, 32(t1)

    fld f22, 0(t2)
    fld f23, 8(t2)
    fld f24, 16(t2)
    fld f25, 24(t2)
    fld f26, 32(t2)
    fmul.d f15, f15, f20
    fmul.d f16, f16, f20
    fmul.d f17, f17, f20
    fmul.d f18, f18, f20
    fmul.d f19, f19, f20
    fmul.d f22, f22, f21
    fmul.d f23, f23, f21
    fmul.d f24, f24, f21
    fmul.d f25, f25, f21
    fmul.d f26, f26, f21
    fadd.d f22, f22, f15
    fadd.d f23, f23, f16
    fadd.d f24, f24, f17
    fadd.d f25, f25, f18
    fadd.d f26, f26, f19
    fsd f22, 0(t2)
    fsd f23, 8(t2)
    fsd f24, 16(t2)
    fsd f25, 24(t2)
    fsd f26, 32(t2)

    bge t5, a6, 1f
    j .Ljj_body
1:

    ld t0, 240(sp)
    ld a3, 224(sp)
    add a4, s4, s4
    addi t3, x0, 8
    addi t0, t0, -3
    bgez t0, 1f
    j .Ldiag_next
1:
    add a1, a4, s4
    mul a2, t4, s10
    mul a0, t4, a7
    mul a3, a3, t3
    add t0, s2, a3
    add a5, s0, a2
    add a5, a5, a3
    add a0, s1, a0
    add a2, a0, a4
    add a3, a0, a1
    add a1, a0, s4
    add t1, t0, s7
    add t2, t0, s8

    addi a4, s3, -48
    bgez a4, 1f
    j .Lr3_k_lt48
1:
    fld f20, 0(a0)
    fld f21, 0(a1)
    fld f22, 0(a2)
    fld f23, 0(a3)
    fld f24, 8(a0)
    fld f25, 8(a1)
    fld f26, 8(a2)
    fld f27, 8(a3)

    fld f28, 0(t0)
    fld f29, 0(t1)
    fmul.d f0, f20, f28
    fmul.d f3, f21, f28
    fmadd.d f0, f24, f29, f0
    fmadd.d f3, f25, f29, f3
    fmul.d f6, f22, f28
    fmul.d f9, f23, f28
    fmadd.d f6, f26, f29, f6
    fmadd.d f9, f27, f29, f9

    fld f28, 8(t0)
    fld f29, 8(t1)
    fmul.d f1, f20, f28
    fmul.d f4, f21, f28
    fmadd.d f1, f24, f29, f1
    fmadd.d f4, f25, f29, f4
    fmul.d f7, f22, f28
    fmul.d f10, f23, f28
    fmadd.d f7, f26, f29, f7
    fmadd.d f10, f27, f29, f10

    fld f28, 16(t0)
    fld f29, 16(t1)
    add t0, t0, s9
    add t1, t1, s9
    fmul.d f2, f20, f28
    fmul.d f5, f21, f28
    fmadd.d f2, f24, f29, f2
    fmadd.d f5, f25, f29, f5
    fmul.d f8, f22, f28
    fmul.d f11, f23, f28
    fmadd.d f8, f26, f29, f8
    fmadd.d f11, f27, f29, f11

    fld f20, 16(a0)
    fld f21, 16(a1)
    fld f22, 16(a2)
    fld f23, 16(a3)
    fld f24, 0(t2)
    fld f25, 8(t2)
    fld f26, 16(t2)
    add t2, t2, s9
    fmadd.d f0, f20, f24, f0
    fmadd.d f3, f21, f24, f3
    fmadd.d f6, f22, f24, f6
    fmadd.d f9, f23, f24, f9
    fmadd.d f1, f20, f25, f1
    fmadd.d f4, f21, f25, f4
    fmadd.d f7, f22, f25, f7
    fmadd.d f10, f23, f25, f10
    fmadd.d f2, f20, f26, f2
    fmadd.d f5, f21, f26, f5
    fmadd.d f8, f22, f26, f8
    fmadd.d f11, f23, f26, f11

    m_r3_c21 24, 32, 40, 1, 0
    m_r3_c21 48, 56, 64, 1, 0
    m_r3_c21 72, 80, 88, 1, 0
    m_r3_c21 96, 104, 112, 1, 0
    m_r3_c21 120, 128, 136, 1, 0
    m_r3_c21 144, 152, 160, 1, 0
    m_r3_c21 168, 176, 184, 1, 0
    m_r3_c21 192, 200, 208, 1, 0
    m_r3_c21 216, 224, 232, 1, 0
    m_r3_c21 240, 248, 256, 1, 0
    m_r3_c21 264, 272, 280, 1, 0
    m_r3_c21 288, 296, 304, 1, 0
    m_r3_c21 312, 320, 328, 1, 0
    m_r3_c21 336, 344, 352, 1, 0
    m_r3_c21 360, 368, 376, 0, 0

    bnez a4, 1f
    j .Lr3_store
1:
    addi a0, a0, 384
    addi a1, a1, 384
    addi a2, a2, 384
    addi a3, a3, 384
    add t0, t0, s9
    add t1, t1, s9
    add t2, t2, s9
    j .Lr3_k6_enter

.Lr3_k_lt48:
    addi a4, s3, -6
    bgez a4, 1f
    j .Lr3_k_small
1:
    fld f20, 0(a0)
    fld f21, 0(a1)
    fld f22, 0(a2)
    fld f23, 0(a3)
    fld f24, 8(a0)
    fld f25, 8(a1)
    fld f26, 8(a2)
    fld f27, 8(a3)

    fld f28, 0(t0)
    fld f29, 0(t1)
    fmul.d f0, f20, f28
    fmul.d f3, f21, f28
    fmadd.d f0, f24, f29, f0
    fmadd.d f3, f25, f29, f3
    fmul.d f6, f22, f28
    fmul.d f9, f23, f28
    fmadd.d f6, f26, f29, f6
    fmadd.d f9, f27, f29, f9

    fld f28, 8(t0)
    fld f29, 8(t1)
    fmul.d f1, f20, f28
    fmul.d f4, f21, f28
    fmadd.d f1, f24, f29, f1
    fmadd.d f4, f25, f29, f4
    fmul.d f7, f22, f28
    fmul.d f10, f23, f28
    fmadd.d f7, f26, f29, f7
    fmadd.d f10, f27, f29, f10

    fld f28, 16(t0)
    fld f29, 16(t1)
    add t0, t0, s9
    add t1, t1, s9
    fmul.d f2, f20, f28
    fmul.d f5, f21, f28
    fmadd.d f2, f24, f29, f2
    fmadd.d f5, f25, f29, f5
    fmul.d f8, f22, f28
    fmul.d f11, f23, f28
    fmadd.d f8, f26, f29, f8
    fmadd.d f11, f27, f29, f11

    fld f20, 16(a0)
    fld f21, 16(a1)
    fld f22, 16(a2)
    fld f23, 16(a3)
    fld f24, 0(t2)
    fld f25, 8(t2)
    fld f26, 16(t2)
    add t2, t2, s9
    fmadd.d f0, f20, f24, f0
    fmadd.d f3, f21, f24, f3
    fmadd.d f6, f22, f24, f6
    fmadd.d f9, f23, f24, f9
    fmadd.d f1, f20, f25, f1
    fmadd.d f4, f21, f25, f4
    fmadd.d f7, f22, f25, f7
    fmadd.d f10, f23, f25, f10
    fmadd.d f2, f20, f26, f2
    fmadd.d f5, f21, f26, f5
    fmadd.d f8, f22, f26, f8
    fmadd.d f11, f23, f26, f11

    m_r3_c21 24, 32, 40, 1, 48
    addi a4, s3, -6

.Lr3_k6_enter:
    addi a4, a4, -6
    bltz a4, .Lr3_k6_done

.Lr3_k6:
    addi a4, a4, -6
    m_r3_c21 0, 8, 16, 1, 0
    m_r3_c21 24, 32, 40, 1, 48
    bgez a4, .Lr3_k6

.Lr3_k6_done:
    addi a4, a4, 6
    beqz a4, .Lr3_store

    addi a4, a4, -3
    bltz a4, .Lr3_k3_done
.Lr3_k3:
    addi a4, a4, -3
    m_r3_c21 0, 8, 16, 1, 24
    bgez a4, .Lr3_k3
.Lr3_k3_done:
    addi a4, a4, 3
    beqz a4, .Lr3_store
    j .Lr3_ktail

.Lr3_k_small:
    fld f20, 0(a0)
    fld f21, 0(a1)
    fld f22, 0(a2)
    fld f23, 0(a3)
    addi a0, a0, 8
    addi a1, a1, 8
    addi a2, a2, 8
    addi a3, a3, 8
    fld f28, 0(t0)
    fld f29, 8(t0)
    fld f24, 16(t0)
    add t0, t0, s7
    fmul.d f0, f20, f28
    fmul.d f3, f21, f28
    fmul.d f6, f22, f28
    fmul.d f9, f23, f28
    fmul.d f1, f20, f29
    fmul.d f4, f21, f29
    fmul.d f7, f22, f29
    fmul.d f10, f23, f29
    fmul.d f2, f20, f24
    fmul.d f5, f21, f24
    fmul.d f8, f22, f24
    fmul.d f11, f23, f24
    addi a4, s3, -1
    beqz a4, .Lr3_store

.Lr3_ktail:
    fld f20, 0(a0)
    fld f21, 0(a1)
    fld f22, 0(a2)
    fld f23, 0(a3)
    addi a0, a0, 8
    addi a1, a1, 8
    addi a2, a2, 8
    addi a3, a3, 8
    fld f28, 0(t0)
    fld f29, 8(t0)
    fld f24, 16(t0)
    add t0, t0, s7
    fmul.d f30, f20, f28
    fmul.d f31, f21, f28
    fadd.d f0, f0, f30
    fadd.d f3, f3, f31
    fmul.d f30, f22, f28
    fmul.d f31, f23, f28
    fadd.d f6, f6, f30
    fadd.d f9, f9, f31
    fmul.d f30, f20, f29
    fmul.d f31, f21, f29
    fadd.d f1, f1, f30
    fadd.d f4, f4, f31
    fmul.d f30, f22, f29
    fmul.d f31, f23, f29
    fadd.d f7, f7, f30
    fadd.d f10, f10, f31
    fmul.d f30, f20, f24
    fmul.d f31, f21, f24
    fadd.d f2, f2, f30
    fadd.d f5, f5, f31
    fmul.d f30, f22, f24
    fmul.d f31, f23, f24
    fadd.d f8, f8, f30
    fadd.d f11, f11, f31
    addi a4, a4, -1
    bnez a4, .Lr3_ktail

.Lr3_store:
    fmv.d.x f20, s5
    fmv.d.x f21, s6
    addi t4, t4, 1
    add t0, a5, s7
    add t1, a5, s8
    add t2, a5, s9

    fld f22, 0(a5)
    fld f23, 8(a5)
    fld f24, 16(a5)
    fmul.d f0, f0, f20
    fmul.d f1, f1, f20
    fmul.d f2, f2, f20
    fmul.d f22, f22, f21
    fmul.d f23, f23, f21
    fmul.d f24, f24, f21
    fadd.d f22, f22, f0
    fadd.d f23, f23, f1
    fadd.d f24, f24, f2
    fsd f22, 0(a5)
    fsd f23, 8(a5)
    fsd f24, 16(a5)

    fld f22, 0(t0)
    fld f23, 8(t0)
    fld f24, 16(t0)
    fld f25, 0(t1)
    fld f26, 8(t1)
    fld f27, 16(t1)
    fld f28, 0(t2)
    fld f29, 8(t2)
    fld f30, 16(t2)
    fmul.d f3, f3, f20
    fmul.d f4, f4, f20
    fmul.d f5, f5, f20
    fmul.d f6, f6, f20
    fmul.d f7, f7, f20
    fmul.d f8, f8, f20
    fmul.d f9, f9, f20
    fmul.d f10, f10, f20
    fmul.d f11, f11, f20
    fmul.d f22, f22, f21
    fmul.d f23, f23, f21
    fmul.d f24, f24, f21
    fmul.d f25, f25, f21
    fmul.d f26, f26, f21
    fmul.d f27, f27, f21
    fmul.d f28, f28, f21
    fmul.d f29, f29, f21
    fmul.d f30, f30, f21
    fadd.d f22, f22, f3
    fadd.d f23, f23, f4
    fadd.d f24, f24, f5
    fadd.d f25, f25, f6
    fadd.d f26, f26, f7
    fadd.d f27, f27, f8
    fadd.d f28, f28, f9
    fadd.d f29, f29, f10
    fadd.d f30, f30, f11
    fsd f22, 0(t0)
    fsd f23, 8(t0)
    fsd f24, 16(t0)
    fsd f25, 0(t1)
    fsd f26, 8(t1)
    fsd f27, 16(t1)
    fsd f28, 0(t2)
    fsd f29, 8(t2)
    fsd f30, 16(t2)

    bge t4, s11, 1f
    j .Ldiag_loop
1:
    j .Lrem_setup

.Ldiag_next:
    addi t4, t4, 1
    bge t4, s11, 1f
    j .Ldiag_loop
1:

.Lrem_setup:
    fmv.d.x f24, s5
    fmv.d.x f25, s6
    add s5, s4, s4
    add s6, s5, s4
    beqz s11, .Lbot_setup
    ld t6, 216(sp)
    ld t5, 224(sp)
    ld t0, 232(sp)
    ld t1, 240(sp)
    beqz t0, 1f
    addi t2, t1, -3
    bltz t2, 1f
    addi t5, t5, 3
1:
    bge t5, t6, .Lbot_setup
    addi a6, x0, 8

.Lright_j_loop:
    mv t4, x0
.Lright_ii_loop:
    mul a1, t4, a7
    mul a2, t4, s10
    mul a3, t5, a6
    add t0, s2, a3
    add a5, s0, a2
    add a5, a5, a3
    add a0, s1, a1
    add a1, a0, s4
    add a2, a0, s5
    add a3, a0, s6
    add t1, t0, s7
    add t2, t0, s8
    add t3, t0, s9

    addi a4, s3, -4
    bltz a4, .Lright_k_small

    fld f4, 0(a0)
    fld f5, 0(a1)
    fld f6, 0(a2)
    fld f7, 0(a3)
    fld f8, 0(t0)
    add t0, t0, s10
    fmul.d f0, f4, f8
    fmul.d f1, f5, f8
    fmul.d f2, f6, f8
    fmul.d f3, f7, f8

    fld f4, 8(a0)
    fld f5, 8(a1)
    fld f6, 8(a2)
    fld f7, 8(a3)
    fld f8, 0(t1)
    add t1, t1, s10
    fmul.d f9, f4, f8
    fmul.d f10, f5, f8
    fmul.d f11, f6, f8
    fmul.d f12, f7, f8
    fadd.d f0, f0, f9
    fadd.d f1, f1, f10
    fadd.d f2, f2, f11
    fadd.d f3, f3, f12

    fld f4, 16(a0)
    fld f5, 16(a1)
    fld f6, 16(a2)
    fld f7, 16(a3)
    fld f8, 0(t2)
    add t2, t2, s10
    fmul.d f9, f4, f8
    fmul.d f10, f5, f8
    fmul.d f11, f6, f8
    fmul.d f12, f7, f8
    fadd.d f0, f0, f9
    fadd.d f1, f1, f10
    fadd.d f2, f2, f11
    fadd.d f3, f3, f12

    fld f4, 24(a0)
    fld f5, 24(a1)
    fld f6, 24(a2)
    fld f7, 24(a3)
    addi a0, a0, 32
    addi a1, a1, 32
    addi a2, a2, 32
    addi a3, a3, 32
    fld f8, 0(t3)
    add t3, t3, s10
    fmul.d f9, f4, f8
    fmul.d f10, f5, f8
    fmul.d f11, f6, f8
    fmul.d f12, f7, f8
    fadd.d f0, f0, f9
    fadd.d f1, f1, f10
    fadd.d f2, f2, f11
    fadd.d f3, f3, f12

    addi a4, s3, -8
    bltz a4, .Lright_k4_done

.Lright_k4:
    addi a4, a4, -4

    fld f4, 0(a0)
    fld f5, 0(a1)
    fld f6, 0(a2)
    fld f7, 0(a3)
    fld f8, 0(t0)
    add t0, t0, s10
    fmul.d f9, f4, f8
    fmul.d f10, f5, f8
    fmul.d f11, f6, f8
    fmul.d f12, f7, f8
    fadd.d f0, f0, f9
    fadd.d f1, f1, f10
    fadd.d f2, f2, f11
    fadd.d f3, f3, f12

    fld f4, 8(a0)
    fld f5, 8(a1)
    fld f6, 8(a2)
    fld f7, 8(a3)
    fld f8, 0(t1)
    add t1, t1, s10
    fmul.d f9, f4, f8
    fmul.d f10, f5, f8
    fmul.d f11, f6, f8
    fmul.d f12, f7, f8
    fadd.d f0, f0, f9
    fadd.d f1, f1, f10
    fadd.d f2, f2, f11
    fadd.d f3, f3, f12

    fld f4, 16(a0)
    fld f5, 16(a1)
    fld f6, 16(a2)
    fld f7, 16(a3)
    fld f8, 0(t2)
    add t2, t2, s10
    fmul.d f9, f4, f8
    fmul.d f10, f5, f8
    fmul.d f11, f6, f8
    fmul.d f12, f7, f8
    fadd.d f0, f0, f9
    fadd.d f1, f1, f10
    fadd.d f2, f2, f11
    fadd.d f3, f3, f12

    fld f4, 24(a0)
    fld f5, 24(a1)
    fld f6, 24(a2)
    fld f7, 24(a3)
    addi a0, a0, 32
    addi a1, a1, 32
    addi a2, a2, 32
    addi a3, a3, 32
    fld f8, 0(t3)
    add t3, t3, s10
    fmul.d f9, f4, f8
    fmul.d f10, f5, f8
    fmul.d f11, f6, f8
    fmul.d f12, f7, f8
    fadd.d f0, f0, f9
    fadd.d f1, f1, f10
    fadd.d f2, f2, f11
    fadd.d f3, f3, f12

    bgez a4, .Lright_k4

.Lright_k4_done:
    addi a4, a4, 4
    beqz a4, .Lright_store
    j .Lright_ktail

.Lright_k_small:
    fld f4, 0(a0)
    fld f5, 0(a1)
    fld f6, 0(a2)
    fld f7, 0(a3)
    addi a0, a0, 8
    addi a1, a1, 8
    addi a2, a2, 8
    addi a3, a3, 8
    fld f8, 0(t0)
    add t0, t0, s7
    fmul.d f0, f4, f8
    fmul.d f1, f5, f8
    fmul.d f2, f6, f8
    fmul.d f3, f7, f8
    addi a4, s3, -1
    beqz a4, .Lright_store

.Lright_ktail:
    fld f4, 0(a0)
    fld f5, 0(a1)
    fld f6, 0(a2)
    fld f7, 0(a3)
    addi a0, a0, 8
    addi a1, a1, 8
    addi a2, a2, 8
    addi a3, a3, 8
    fld f8, 0(t0)
    add t0, t0, s7
    fmul.d f9, f4, f8
    fmul.d f10, f5, f8
    fmul.d f11, f6, f8
    fmul.d f12, f7, f8
    fadd.d f0, f0, f9
    fadd.d f1, f1, f10
    fadd.d f2, f2, f11
    fadd.d f3, f3, f12
    addi a4, a4, -1
    bnez a4, .Lright_ktail

.Lright_store:
    add t0, a5, s7
    add t1, a5, s8
    add t2, a5, s9
    fld f4, 0(a5)
    fld f5, 0(t0)
    fld f6, 0(t1)
    fld f7, 0(t2)
    fmul.d f0, f0, f24
    fmul.d f1, f1, f24
    fmul.d f2, f2, f24
    fmul.d f3, f3, f24
    fmul.d f4, f4, f25
    fmul.d f5, f5, f25
    fmul.d f6, f6, f25
    fmul.d f7, f7, f25
    fadd.d f4, f4, f0
    fadd.d f5, f5, f1
    fadd.d f6, f6, f2
    fadd.d f7, f7, f3
    fsd f4, 0(a5)
    fsd f5, 0(t0)
    fsd f6, 0(t1)
    fsd f7, 0(t2)

    addi t4, t4, 1
    blt t4, s11, .Lright_ii_loop
    addi t5, t5, 1
    blt t5, t6, .Lright_j_loop

.Lbot_setup:
    ld t4, 248(sp)
    ld t6, 208(sp)
    ld s11, 232(sp)
    bge t4, t6, .Lepilogue
    beqz s11, .Lcor_setup
    addi a6, x0, 40

.Lbot_i_loop:
    mv t5, x0
.Lbot_jj_loop:
    mul a1, t4, s4
    mul a2, t4, s7
    mul a3, t5, a6
    add a0, s1, a1
    add t0, s2, a3
    add a5, s0, a2
    add a5, a5, a3
    add t1, t0, s7
    add t2, t0, s8
    add t3, t0, s9

    addi a4, s3, -4
    bltz a4, .Lbot_k_small

    fld f6, 0(a0)
    fld f7, 0(t0)
    fld f8, 8(t0)
    fld f9, 16(t0)
    fld f10, 24(t0)
    fld f11, 32(t0)
    add t0, t0, s10
    fmul.d f0, f6, f7
    fmul.d f1, f6, f8
    fmul.d f2, f6, f9
    fmul.d f3, f6, f10
    fmul.d f4, f6, f11

    fld f6, 8(a0)
    fld f7, 0(t1)
    fld f8, 8(t1)
    fld f9, 16(t1)
    fld f10, 24(t1)
    fld f11, 32(t1)
    add t1, t1, s10
    fmul.d f13, f6, f7
    fmul.d f14, f6, f8
    fmul.d f15, f6, f9
    fmul.d f16, f6, f10
    fmul.d f17, f6, f11
    fadd.d f0, f0, f13
    fadd.d f1, f1, f14
    fadd.d f2, f2, f15
    fadd.d f3, f3, f16
    fadd.d f4, f4, f17

    fld f6, 16(a0)
    fld f7, 0(t2)
    fld f8, 8(t2)
    fld f9, 16(t2)
    fld f10, 24(t2)
    fld f11, 32(t2)
    add t2, t2, s10
    fmul.d f13, f6, f7
    fmul.d f14, f6, f8
    fmul.d f15, f6, f9
    fmul.d f16, f6, f10
    fmul.d f17, f6, f11
    fadd.d f0, f0, f13
    fadd.d f1, f1, f14
    fadd.d f2, f2, f15
    fadd.d f3, f3, f16
    fadd.d f4, f4, f17

    fld f6, 24(a0)
    addi a0, a0, 32
    fld f7, 0(t3)
    fld f8, 8(t3)
    fld f9, 16(t3)
    fld f10, 24(t3)
    fld f11, 32(t3)
    add t3, t3, s10
    fmul.d f13, f6, f7
    fmul.d f14, f6, f8
    fmul.d f15, f6, f9
    fmul.d f16, f6, f10
    fmul.d f17, f6, f11
    fadd.d f0, f0, f13
    fadd.d f1, f1, f14
    fadd.d f2, f2, f15
    fadd.d f3, f3, f16
    fadd.d f4, f4, f17

    addi a4, s3, -8
    bltz a4, .Lbot_k4_done

.Lbot_k4:
    addi a4, a4, -4

    fld f6, 0(a0)
    fld f7, 0(t0)
    fld f8, 8(t0)
    fld f9, 16(t0)
    fld f10, 24(t0)
    fld f11, 32(t0)
    add t0, t0, s10
    fmul.d f13, f6, f7
    fmul.d f14, f6, f8
    fmul.d f15, f6, f9
    fmul.d f16, f6, f10
    fmul.d f17, f6, f11
    fadd.d f0, f0, f13
    fadd.d f1, f1, f14
    fadd.d f2, f2, f15
    fadd.d f3, f3, f16
    fadd.d f4, f4, f17

    fld f6, 8(a0)
    fld f7, 0(t1)
    fld f8, 8(t1)
    fld f9, 16(t1)
    fld f10, 24(t1)
    fld f11, 32(t1)
    add t1, t1, s10
    fmul.d f13, f6, f7
    fmul.d f14, f6, f8
    fmul.d f15, f6, f9
    fmul.d f16, f6, f10
    fmul.d f17, f6, f11
    fadd.d f0, f0, f13
    fadd.d f1, f1, f14
    fadd.d f2, f2, f15
    fadd.d f3, f3, f16
    fadd.d f4, f4, f17

    fld f6, 16(a0)
    fld f7, 0(t2)
    fld f8, 8(t2)
    fld f9, 16(t2)
    fld f10, 24(t2)
    fld f11, 32(t2)
    add t2, t2, s10
    fmul.d f13, f6, f7
    fmul.d f14, f6, f8
    fmul.d f15, f6, f9
    fmul.d f16, f6, f10
    fmul.d f17, f6, f11
    fadd.d f0, f0, f13
    fadd.d f1, f1, f14
    fadd.d f2, f2, f15
    fadd.d f3, f3, f16
    fadd.d f4, f4, f17

    fld f6, 24(a0)
    addi a0, a0, 32
    fld f7, 0(t3)
    fld f8, 8(t3)
    fld f9, 16(t3)
    fld f10, 24(t3)
    fld f11, 32(t3)
    add t3, t3, s10
    fmul.d f13, f6, f7
    fmul.d f14, f6, f8
    fmul.d f15, f6, f9
    fmul.d f16, f6, f10
    fmul.d f17, f6, f11
    fadd.d f0, f0, f13
    fadd.d f1, f1, f14
    fadd.d f2, f2, f15
    fadd.d f3, f3, f16
    fadd.d f4, f4, f17

    bgez a4, .Lbot_k4

.Lbot_k4_done:
    addi a4, a4, 4
    beqz a4, .Lbot_store
    j .Lbot_ktail

.Lbot_k_small:
    fld f6, 0(a0)
    addi a0, a0, 8
    fld f7, 0(t0)
    fld f8, 8(t0)
    fld f9, 16(t0)
    fld f10, 24(t0)
    fld f11, 32(t0)
    add t0, t0, s7
    fmul.d f0, f6, f7
    fmul.d f1, f6, f8
    fmul.d f2, f6, f9
    fmul.d f3, f6, f10
    fmul.d f4, f6, f11
    addi a4, s3, -1
    beqz a4, .Lbot_store

.Lbot_ktail:
    fld f6, 0(a0)
    addi a0, a0, 8
    fld f7, 0(t0)
    fld f8, 8(t0)
    fld f9, 16(t0)
    fld f10, 24(t0)
    fld f11, 32(t0)
    add t0, t0, s7
    fmul.d f13, f6, f7
    fmul.d f14, f6, f8
    fmul.d f15, f6, f9
    fmul.d f16, f6, f10
    fmul.d f17, f6, f11
    fadd.d f0, f0, f13
    fadd.d f1, f1, f14
    fadd.d f2, f2, f15
    fadd.d f3, f3, f16
    fadd.d f4, f4, f17
    addi a4, a4, -1
    bnez a4, .Lbot_ktail

.Lbot_store:
    fld f6, 0(a5)
    fld f7, 8(a5)
    fld f8, 16(a5)
    fld f9, 24(a5)
    fld f10, 32(a5)
    fmul.d f0, f0, f24
    fmul.d f1, f1, f24
    fmul.d f2, f2, f24
    fmul.d f3, f3, f24
    fmul.d f4, f4, f24
    fmul.d f6, f6, f25
    fmul.d f7, f7, f25
    fmul.d f8, f8, f25
    fmul.d f9, f9, f25
    fmul.d f10, f10, f25
    fadd.d f6, f6, f0
    fadd.d f7, f7, f1
    fadd.d f8, f8, f2
    fadd.d f9, f9, f3
    fadd.d f10, f10, f4
    fsd f6, 0(a5)
    fsd f7, 8(a5)
    fsd f8, 16(a5)
    fsd f9, 24(a5)
    fsd f10, 32(a5)

    addi t5, t5, 1
    blt t5, s11, .Lbot_jj_loop
    addi t4, t4, 1
    blt t4, t6, .Lbot_i_loop

.Lcor_setup:
    ld t4, 248(sp)
    ld t6, 208(sp)
    ld s11, 216(sp)
    ld a7, 224(sp)
    bge t4, t6, .Lepilogue
    bge a7, s11, .Lepilogue
    addi a6, x0, 8

.Lcor_i_loop:
    mv t5, a7
.Lcor_j_loop:
    mul a1, t4, s4
    mul a2, t4, s7
    mul a3, t5, a6
    add a0, s1, a1
    add t0, s2, a3
    add a5, s0, a2
    add a5, a5, a3
    add t1, t0, s7
    add t2, t0, s8
    add t3, t0, s9

    addi a4, s3, -4
    bltz a4, .Lcor_k_small

    fld f1, 0(a0)
    fld f2, 0(t0)
    add t0, t0, s10
    fmul.d f0, f1, f2

    fld f1, 8(a0)
    fld f2, 0(t1)
    add t1, t1, s10
    fmul.d f3, f1, f2
    fadd.d f0, f0, f3

    fld f1, 16(a0)
    fld f2, 0(t2)
    add t2, t2, s10
    fmul.d f3, f1, f2
    fadd.d f0, f0, f3

    fld f1, 24(a0)
    addi a0, a0, 32
    fld f2, 0(t3)
    add t3, t3, s10
    fmul.d f3, f1, f2
    fadd.d f0, f0, f3

    addi a4, s3, -8
    bltz a4, .Lcor_k4_done

.Lcor_k4:
    addi a4, a4, -4

    fld f1, 0(a0)
    fld f2, 0(t0)
    add t0, t0, s10
    fmul.d f3, f1, f2
    fadd.d f0, f0, f3

    fld f1, 8(a0)
    fld f2, 0(t1)
    add t1, t1, s10
    fmul.d f3, f1, f2
    fadd.d f0, f0, f3

    fld f1, 16(a0)
    fld f2, 0(t2)
    add t2, t2, s10
    fmul.d f3, f1, f2
    fadd.d f0, f0, f3

    fld f1, 24(a0)
    addi a0, a0, 32
    fld f2, 0(t3)
    add t3, t3, s10
    fmul.d f3, f1, f2
    fadd.d f0, f0, f3

    bgez a4, .Lcor_k4

.Lcor_k4_done:
    addi a4, a4, 4
    beqz a4, .Lcor_store
    j .Lcor_ktail

.Lcor_k_small:
    fld f1, 0(a0)
    addi a0, a0, 8
    fld f2, 0(t0)
    add t0, t0, s7
    fmul.d f0, f1, f2
    addi a4, s3, -1
    beqz a4, .Lcor_store

.Lcor_ktail:
    fld f1, 0(a0)
    addi a0, a0, 8
    fld f2, 0(t0)
    add t0, t0, s7
    fmul.d f3, f1, f2
    fadd.d f0, f0, f3
    addi a4, a4, -1
    bnez a4, .Lcor_ktail

.Lcor_store:
    fld f1, 0(a5)
    fmul.d f0, f0, f24
    fmul.d f1, f1, f25
    fadd.d f1, f1, f0
    fsd f1, 0(a5)

    addi t5, t5, 1
    blt t5, s11, .Lcor_j_loop
    addi t4, t4, 1
    blt t4, t6, .Lcor_i_loop

.Lepilogue:
    ld s0, 0(sp)
    ld s1, 8(sp)
    ld s2, 16(sp)
    ld s3, 24(sp)
    ld s4, 32(sp)
    ld s5, 40(sp)
    ld s6, 48(sp)
    ld s7, 56(sp)
    ld s8, 64(sp)
    ld s9, 72(sp)
    ld s10, 80(sp)
    ld s11, 88(sp)
    fld fs0, 96(sp)
    fld fs1, 104(sp)
    fld fs2, 112(sp)
    fld fs3, 120(sp)
    fld fs4, 128(sp)
    fld fs5, 136(sp)
    fld fs6, 144(sp)
    fld fs7, 152(sp)
    fld fs8, 160(sp)
    fld fs9, 168(sp)
    fld fs10, 176(sp)
    fld fs11, 184(sp)
    addi sp, sp, 256
.Lret_fast:
    ret

.Lscale_only:
    mul t0, a0, a1
    addi t0, t0, -4
    bltz t0, .Lscale_tail_init
.Lscale_4:
    fld ft0, 0(a3)
    fld ft1, 8(a3)
    fld ft2, 16(a3)
    fld ft3, 24(a3)
    fmul.d ft0, ft0, fa1
    fmul.d ft1, ft1, fa1
    fmul.d ft2, ft2, fa1
    fmul.d ft3, ft3, fa1
    fsd ft0, 0(a3)
    fsd ft1, 8(a3)
    fsd ft2, 16(a3)
    fsd ft3, 24(a3)
    addi a3, a3, 32
    addi t0, t0, -4
    bgez t0, .Lscale_4
.Lscale_tail_init:
    addi t0, t0, 4
    beqz t0, .Lret_fast
.Lscale_1:
    fld ft0, 0(a3)
    fmul.d ft0, ft0, fa1
    fsd ft0, 0(a3)
    addi a3, a3, 8
    addi t0, t0, -1
    bnez t0, .Lscale_1
    ret
    .size kernel_gemm, .-kernel_gemm
.section .note.GNU-stack,"",@progbits
