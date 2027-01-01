.text
    .globl kernel_gemm
    .type kernel_gemm, @function
    .p2align 4

.macro KSTEP_4X6 first, offa
    fld     f24, \offa(a0)
    fld     f25, \offa(a1)
    fld     f26, \offa(a2)
    fld     f27, \offa(a3)
    fld     f28, 0(a4)
    fld     f29, 8(a4)
.if \first
    fmul.d  f0,  f24, f28
    fmul.d  f6,  f25, f28
    fmul.d  f12, f26, f28
    fmul.d  f18, f27, f28
    fld     f28, 16(a4)
    fmul.d  f1,  f24, f29
    fmul.d  f7,  f25, f29
    fmul.d  f13, f26, f29
    fmul.d  f19, f27, f29
    fld     f29, 24(a4)
    fmul.d  f2,  f24, f28
    fmul.d  f8,  f25, f28
    fmul.d  f14, f26, f28
    fmul.d  f20, f27, f28
    fld     f28, 32(a4)
    fmul.d  f3,  f24, f29
    fmul.d  f9,  f25, f29
    fmul.d  f15, f26, f29
    fmul.d  f21, f27, f29
    fld     f29, 40(a4)
    add     a4, a4, s4
    fmul.d  f4,  f24, f28
    fmul.d  f10, f25, f28
    fmul.d  f16, f26, f28
    fmul.d  f22, f27, f28
    fmul.d  f5,  f24, f29
    fmul.d  f11, f25, f29
    fmul.d  f17, f26, f29
    fmul.d  f23, f27, f29
.else
    fmadd.d f0,  f24, f28, f0
    fmadd.d f6,  f25, f28, f6
    fmadd.d f12, f26, f28, f12
    fmadd.d f18, f27, f28, f18
    fld     f28, 16(a4)
    fmadd.d f1,  f24, f29, f1
    fmadd.d f7,  f25, f29, f7
    fmadd.d f13, f26, f29, f13
    fmadd.d f19, f27, f29, f19
    fld     f29, 24(a4)
    fmadd.d f2,  f24, f28, f2
    fmadd.d f8,  f25, f28, f8
    fmadd.d f14, f26, f28, f14
    fmadd.d f20, f27, f28, f20
    fld     f28, 32(a4)
    fmadd.d f3,  f24, f29, f3
    fmadd.d f9,  f25, f29, f9
    fmadd.d f15, f26, f29, f15
    fmadd.d f21, f27, f29, f21
    fld     f29, 40(a4)
    add     a4, a4, s4
    fmadd.d f4,  f24, f28, f4
    fmadd.d f10, f25, f28, f10
    fmadd.d f16, f26, f28, f16
    fmadd.d f22, f27, f28, f22
    fmadd.d f5,  f24, f29, f5
    fmadd.d f11, f25, f29, f11
    fmadd.d f17, f26, f29, f17
    fmadd.d f23, f27, f29, f23
.endif
.endm

.macro FWSTEP kk, first, pa_mode, r0, r1, r2, r3, base_a, pb_mode, rb, base_b, skip_pb=0, st_base=-1
.if \pa_mode
    fld     f24, (\base_a+\kk*8)(\r0)
    fld     f25, (\base_a+192+\kk*8)(\r0)
    fld     f26, (\base_a+384+\kk*8)(\r0)
    fld     f27, (\base_a+576+\kk*8)(\r0)
.else
    fld     f24, (\base_a+\kk*8)(\r0)
    fld     f25, (\base_a+\kk*8)(\r1)
    fld     f26, (\base_a+\kk*8)(\r2)
    fld     f27, (\base_a+\kk*8)(\r3)
.endif
.if \pb_mode
    fld     f28, (\base_b+\kk*48+0)(\rb)
    fld     f29, (\base_b+\kk*48+8)(\rb)
.else
    fld     f28, 0(\rb)
    fld     f29, 8(\rb)
.endif
.if \first
    fmul.d  f0,  f24, f28
    fmul.d  f6,  f25, f28
    fmul.d  f12, f26, f28
    fmul.d  f18, f27, f28
.if \pb_mode
    fld     f28, (\base_b+\kk*48+16)(\rb)
.else
    fld     f28, 16(\rb)
.endif
    fmul.d  f1,  f24, f29
    fmul.d  f7,  f25, f29
    fmul.d  f13, f26, f29
    fmul.d  f19, f27, f29
.if \pb_mode
    fld     f29, (\base_b+\kk*48+24)(\rb)
.else
    fld     f29, 24(\rb)
.endif
    fmul.d  f2,  f24, f28
    fmul.d  f8,  f25, f28
    fmul.d  f14, f26, f28
    fmul.d  f20, f27, f28
.if \pb_mode
    fld     f28, (\base_b+\kk*48+32)(\rb)
.else
    fld     f28, 32(\rb)
.endif
    fmul.d  f3,  f24, f29
    fmul.d  f9,  f25, f29
    fmul.d  f15, f26, f29
    fmul.d  f21, f27, f29
.if \pb_mode
    fld     f29, (\base_b+\kk*48+40)(\rb)
.else
    fld     f29, 40(\rb)
.if !\skip_pb
    add     \rb, \rb, s4
.endif
.endif
    fmul.d  f4,  f24, f28
    fmul.d  f10, f25, f28
    fmul.d  f16, f26, f28
    fmul.d  f22, f27, f28
    fmul.d  f5,  f24, f29
    fmul.d  f11, f25, f29
    fmul.d  f17, f26, f29
    fmul.d  f23, f27, f29
.else
.if \st_base >= 0
    fsd     f0,  (\st_base+0)(sp)
.endif
    fmadd.d f0,  f24, f28, f0
.if \st_base >= 0
    fsd     f6,  (\st_base+48)(sp)
.endif
    fmadd.d f6,  f25, f28, f6
.if \st_base >= 0
    fsd     f12, (\st_base+96)(sp)
.endif
    fmadd.d f12, f26, f28, f12
.if \st_base >= 0
    fsd     f18, (\st_base+144)(sp)
.endif
    fmadd.d f18, f27, f28, f18
.if \pb_mode
    fld     f28, (\base_b+\kk*48+16)(\rb)
.else
    fld     f28, 16(\rb)
.endif
.if \st_base >= 0
    fsd     f1,  (\st_base+8)(sp)
.endif
    fmadd.d f1,  f24, f29, f1
.if \st_base >= 0
    fsd     f7,  (\st_base+56)(sp)
.endif
    fmadd.d f7,  f25, f29, f7
.if \st_base >= 0
    fsd     f13, (\st_base+104)(sp)
.endif
    fmadd.d f13, f26, f29, f13
.if \st_base >= 0
    fsd     f19, (\st_base+152)(sp)
.endif
    fmadd.d f19, f27, f29, f19
.if \pb_mode
    fld     f29, (\base_b+\kk*48+24)(\rb)
.else
    fld     f29, 24(\rb)
.endif
.if \st_base >= 0
    fsd     f2,  (\st_base+16)(sp)
.endif
    fmadd.d f2,  f24, f28, f2
.if \st_base >= 0
    fsd     f8,  (\st_base+64)(sp)
.endif
    fmadd.d f8,  f25, f28, f8
.if \st_base >= 0
    fsd     f14, (\st_base+112)(sp)
.endif
    fmadd.d f14, f26, f28, f14
.if \st_base >= 0
    fsd     f20, (\st_base+160)(sp)
.endif
    fmadd.d f20, f27, f28, f20
.if \pb_mode
    fld     f28, (\base_b+\kk*48+32)(\rb)
.else
    fld     f28, 32(\rb)
.endif
.if \st_base >= 0
    fsd     f3,  (\st_base+24)(sp)
.endif
    fmadd.d f3,  f24, f29, f3
.if \st_base >= 0
    fsd     f9,  (\st_base+72)(sp)
.endif
    fmadd.d f9,  f25, f29, f9
.if \st_base >= 0
    fsd     f15, (\st_base+120)(sp)
.endif
    fmadd.d f15, f26, f29, f15
.if \st_base >= 0
    fsd     f21, (\st_base+168)(sp)
.endif
    fmadd.d f21, f27, f29, f21
.if \pb_mode
    fld     f29, (\base_b+\kk*48+40)(\rb)
.else
    fld     f29, 40(\rb)
.if !\skip_pb
    add     \rb, \rb, s4
.endif
.endif
.if \st_base >= 0
    fsd     f4,  (\st_base+32)(sp)
.endif
    fmadd.d f4,  f24, f28, f4
.if \st_base >= 0
    fsd     f10, (\st_base+80)(sp)
.endif
    fmadd.d f10, f25, f28, f10
.if \st_base >= 0
    fsd     f16, (\st_base+128)(sp)
.endif
    fmadd.d f16, f26, f28, f16
.if \st_base >= 0
    fsd     f22, (\st_base+176)(sp)
.endif
    fmadd.d f22, f27, f28, f22
.if \st_base >= 0
    fsd     f5,  (\st_base+40)(sp)
.endif
    fmadd.d f5,  f24, f29, f5
.if \st_base >= 0
    fsd     f11, (\st_base+88)(sp)
.endif
    fmadd.d f11, f25, f29, f11
.if \st_base >= 0
    fsd     f17, (\st_base+136)(sp)
.endif
    fmadd.d f17, f26, f29, f17
.if \st_base >= 0
    fsd     f23, (\st_base+184)(sp)
.endif
    fmadd.d f23, f27, f29, f23
.endif
.endm

.macro RUN_FW first_zero, pa_mode, r0, r1, r2, r3, base_a, pb_mode, rb, base_b, st_base=-1
    FWSTEP  0, \first_zero, \pa_mode, \r0, \r1, \r2, \r3, \base_a, \pb_mode, \rb, \base_b, 0, \st_base
    .irp kk, 1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22
    FWSTEP  \kk, 0, \pa_mode, \r0, \r1, \r2, \r3, \base_a, \pb_mode, \rb, \base_b, 0, -1
    .endr
    FWSTEP  23, 0, \pa_mode, \r0, \r1, \r2, \r3, \base_a, \pb_mode, \rb, \base_b, 1, -1
.endm

.macro LOAD_TMP base
    .irp k, 0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23
    fld     f\k, (\base+\k*8)(sp)
    .endr
.endm

.macro EPI_QUAD c0, c1, c2, c3, offc
    fld     f24, (\offc+0)(\c0)
    fld     f25, (\offc+8)(\c0)
    fld     f26, (\offc+16)(\c0)
    fld     f27, (\offc+24)(\c0)
    fld     f28, (\offc+32)(\c0)
    fld     f29, (\offc+40)(\c0)
    fmul.d  f24, f24, f31
    fmul.d  f25, f25, f31
    fmul.d  f26, f26, f31
    fmul.d  f27, f27, f31
    fmul.d  f28, f28, f31
    fmul.d  f29, f29, f31
    fmadd.d f0,  f30, f0, f24
    fmadd.d f1,  f30, f1, f25
    fmadd.d f2,  f30, f2, f26
    fmadd.d f3,  f30, f3, f27
    fmadd.d f4,  f30, f4, f28
    fmadd.d f5,  f30, f5, f29

    fld     f24, (\offc+0)(\c1)
    fsd     f0,  (\offc+0)(\c0)
    fld     f25, (\offc+8)(\c1)
    fsd     f1,  (\offc+8)(\c0)
    fld     f26, (\offc+16)(\c1)
    fsd     f2,  (\offc+16)(\c0)
    fld     f27, (\offc+24)(\c1)
    fsd     f3,  (\offc+24)(\c0)
    fld     f28, (\offc+32)(\c1)
    fsd     f4,  (\offc+32)(\c0)
    fld     f29, (\offc+40)(\c1)
    fsd     f5,  (\offc+40)(\c0)
    fmul.d  f24, f24, f31
    fmul.d  f25, f25, f31
    fmul.d  f26, f26, f31
    fmul.d  f27, f27, f31
    fmul.d  f28, f28, f31
    fmul.d  f29, f29, f31
    fmadd.d f6,  f30, f6, f24
    fmadd.d f7,  f30, f7, f25
    fmadd.d f8,  f30, f8, f26
    fmadd.d f9,  f30, f9, f27
    fmadd.d f10, f30, f10, f28
    fmadd.d f11, f30, f11, f29

    fld     f24, (\offc+0)(\c2)
    fsd     f6,  (\offc+0)(\c1)
    fld     f25, (\offc+8)(\c2)
    fsd     f7,  (\offc+8)(\c1)
    fld     f26, (\offc+16)(\c2)
    fsd     f8,  (\offc+16)(\c1)
    fld     f27, (\offc+24)(\c2)
    fsd     f9,  (\offc+24)(\c1)
    fld     f28, (\offc+32)(\c2)
    fsd     f10, (\offc+32)(\c1)
    fld     f29, (\offc+40)(\c2)
    fsd     f11, (\offc+40)(\c1)
    fmul.d  f24, f24, f31
    fmul.d  f25, f25, f31
    fmul.d  f26, f26, f31
    fmul.d  f27, f27, f31
    fmul.d  f28, f28, f31
    fmul.d  f29, f29, f31
    fmadd.d f12, f30, f12, f24
    fmadd.d f13, f30, f13, f25
    fmadd.d f14, f30, f14, f26
    fmadd.d f15, f30, f15, f27
    fmadd.d f16, f30, f16, f28
    fmadd.d f17, f30, f17, f29

    fld     f24, (\offc+0)(\c3)
    fsd     f12, (\offc+0)(\c2)
    fld     f25, (\offc+8)(\c3)
    fsd     f13, (\offc+8)(\c2)
    fld     f26, (\offc+16)(\c3)
    fsd     f14, (\offc+16)(\c2)
    fld     f27, (\offc+24)(\c3)
    fsd     f15, (\offc+24)(\c2)
    fld     f28, (\offc+32)(\c3)
    fsd     f16, (\offc+32)(\c2)
    fld     f29, (\offc+40)(\c3)
    fsd     f17, (\offc+40)(\c2)
    fmul.d  f24, f24, f31
    fmul.d  f25, f25, f31
    fmul.d  f26, f26, f31
    fmul.d  f27, f27, f31
    fmul.d  f28, f28, f31
    fmul.d  f29, f29, f31
    fmadd.d f18, f30, f18, f24
    fmadd.d f19, f30, f19, f25
    fmadd.d f20, f30, f20, f26
    fmadd.d f21, f30, f21, f27
    fmadd.d f22, f30, f22, f28
    fmadd.d f23, f30, f23, f29
    fsd     f18, (\offc+0)(\c3)
    fsd     f19, (\offc+8)(\c3)
    fsd     f20, (\offc+16)(\c3)
    fsd     f21, (\offc+24)(\c3)
    fsd     f22, (\offc+32)(\c3)
    fsd     f23, (\offc+40)(\c3)
.endm

# Fused M5 epilogue row (zero T_U6 store/reload, early T_U2[0..2] update!):
#   1) C22[row,0..2] := beta*C22[row,0..2] + alpha*(T_U3[row,0..2] + r0..r2)
#   2) r0..r2 += T_U2[row,0..2] (frees latency before M3 k=0 col 0..2!)
#   3) C22[row,3..5] := beta*C22[row,3..5] + alpha*(T_U3[row,3..5] + r3..r5)
#   4) r3..r5 += T_U2[row,3..5]
.macro M5_FUSED_ROW offu2, offu3, ptrc, offc, r0, r1, r2, r3, r4, r5
    fld     f24, (\offu3+0)(sp)
    fld     f25, (\offu3+8)(sp)
    fld     f26, (\offu3+16)(sp)
    fld     f27, (\offc+0)(\ptrc)
    fld     f28, (\offc+8)(\ptrc)
    fld     f29, (\offc+16)(\ptrc)
    fadd.d  f24, f24, \r0
    fadd.d  f25, f25, \r1
    fadd.d  f26, f26, \r2
    fmul.d  f27, f27, f31
    fmul.d  f28, f28, f31
    fmul.d  f29, f29, f31
    fmadd.d f24, f30, f24, f27
    fmadd.d f25, f30, f25, f28
    fmadd.d f26, f30, f26, f29
    fld     f27, (\offu2+0)(sp)
    fld     f28, (\offu2+8)(sp)
    fld     f29, (\offu2+16)(sp)
    fsd     f24, (\offc+0)(\ptrc)
    fadd.d  \r0, \r0, f27
    fsd     f25, (\offc+8)(\ptrc)
    fadd.d  \r1, \r1, f28
    fsd     f26, (\offc+16)(\ptrc)
    fadd.d  \r2, \r2, f29

    fld     f24, (\offu3+24)(sp)
    fld     f25, (\offu3+32)(sp)
    fld     f26, (\offu3+40)(sp)
    fld     f27, (\offc+24)(\ptrc)
    fld     f28, (\offc+32)(\ptrc)
    fld     f29, (\offc+40)(\ptrc)
    fadd.d  f24, f24, \r3
    fadd.d  f25, f25, \r4
    fadd.d  f26, f26, \r5
    fmul.d  f27, f27, f31
    fmul.d  f28, f28, f31
    fmul.d  f29, f29, f31
    fmadd.d f24, f30, f24, f27
    fmadd.d f25, f30, f25, f28
    fmadd.d f26, f30, f26, f29
    fld     f27, (\offu2+24)(sp)
    fld     f28, (\offu2+32)(sp)
    fld     f29, (\offu2+40)(sp)
    fsd     f24, (\offc+24)(\ptrc)
    fadd.d  \r3, \r3, f27
    fsd     f25, (\offc+32)(\ptrc)
    fadd.d  \r4, \r4, f28
    fsd     f26, (\offc+40)(\ptrc)
    fadd.d  \r5, \r5, f29
.endm

.macro S_ROW_6 ra1, ra2, off, ds
    fld     f0,  (\off+0)(\ra1)
    fld     f1,  (\off+192)(\ra1)
    fld     f2,  (\off+0)(\ra2)
    fld     f3,  (\off+192)(\ra2)
    fadd.d  f4,  f2, f3
    fsub.d  f5,  f4, f0
    fsub.d  f6,  f0, f2
    fsub.d  f7,  f1, f5
    fsd     f4,  (-1536+\ds)(s8)
    fsd     f5,  (-768+\ds)(s8)
    fsd     f6,  (\ds)(s8)
    fsd     f7,  (768+\ds)(s8)
    fld     f8,  (\off+8)(\ra1)
    fld     f9,  (\off+200)(\ra1)
    fld     f10, (\off+8)(\ra2)
    fld     f11, (\off+200)(\ra2)
    fadd.d  f12, f10, f11
    fsub.d  f13, f12, f8
    fsub.d  f14, f8, f10
    fsub.d  f15, f9, f13
    fsd     f12, (-1528+\ds)(s8)
    fsd     f13, (-760+\ds)(s8)
    fsd     f14, (8+\ds)(s8)
    fsd     f15, (776+\ds)(s8)
    fld     f16, (\off+16)(\ra1)
    fld     f17, (\off+208)(\ra1)
    fld     f18, (\off+16)(\ra2)
    fld     f19, (\off+208)(\ra2)
    fadd.d  f20, f18, f19
    fsub.d  f21, f20, f16
    fsub.d  f22, f16, f18
    fsub.d  f23, f17, f21
    fsd     f20, (-1520+\ds)(s8)
    fsd     f21, (-752+\ds)(s8)
    fsd     f22, (16+\ds)(s8)
    fsd     f23, (784+\ds)(s8)
    fld     f0,  (\off+24)(\ra1)
    fld     f1,  (\off+216)(\ra1)
    fld     f2,  (\off+24)(\ra2)
    fld     f3,  (\off+216)(\ra2)
    fadd.d  f4,  f2, f3
    fsub.d  f5,  f4, f0
    fsub.d  f6,  f0, f2
    fsub.d  f7,  f1, f5
    fsd     f4,  (-1512+\ds)(s8)
    fsd     f5,  (-744+\ds)(s8)
    fsd     f6,  (24+\ds)(s8)
    fsd     f7,  (792+\ds)(s8)
    fld     f8,  (\off+32)(\ra1)
    fld     f9,  (\off+224)(\ra1)
    fld     f10, (\off+32)(\ra2)
    fld     f11, (\off+224)(\ra2)
    fadd.d  f12, f10, f11
    fsub.d  f13, f12, f8
    fsub.d  f14, f8, f10
    fsub.d  f15, f9, f13
    fsd     f12, (-1504+\ds)(s8)
    fsd     f13, (-736+\ds)(s8)
    fsd     f14, (32+\ds)(s8)
    fsd     f15, (800+\ds)(s8)
    fld     f16, (\off+40)(\ra1)
    fld     f17, (\off+232)(\ra1)
    fld     f18, (\off+40)(\ra2)
    fld     f19, (\off+232)(\ra2)
    fadd.d  f20, f18, f19
    fsub.d  f21, f20, f16
    fsub.d  f22, f16, f18
    fsub.d  f23, f17, f21
    fsd     f20, (-1496+\ds)(s8)
    fsd     f21, (-728+\ds)(s8)
    fsd     f22, (40+\ds)(s8)
    fsd     f23, (808+\ds)(s8)
.endm

.macro T_ROW_I_JP src_off, dst_off, p0, p1
    fld     f0,  (\src_off+0)(a0)
    fld     f1,  (\src_off+192)(a0)
    fld     f2,  (\src_off+0)(a1)
    fld     f3,  (\src_off+192)(a1)
    fsub.d  f4,  f1, f0
    fsub.d  f5,  f3, f4
    fsub.d  f6,  f3, f1
    fsub.d  f7,  f2, f5
    fsd     f4,  (-1152+\dst_off)(\p0)
    fsd     f5,  (\dst_off)(\p0)
    fsd     f6,  (-1152+\dst_off)(\p1)
    fsd     f7,  (\dst_off)(\p1)
    fld     f8,  (\src_off+8)(a0)
    fld     f9,  (\src_off+200)(a0)
    fld     f10, (\src_off+8)(a1)
    fld     f11, (\src_off+200)(a1)
    fsub.d  f12, f9, f8
    fsub.d  f13, f11, f12
    fsub.d  f14, f11, f9
    fsub.d  f15, f10, f13
    fsd     f12, (-1144+\dst_off)(\p0)
    fsd     f13, (8+\dst_off)(\p0)
    fsd     f14, (-1144+\dst_off)(\p1)
    fsd     f15, (8+\dst_off)(\p1)
    fld     f16, (\src_off+16)(a0)
    fld     f17, (\src_off+208)(a0)
    fld     f18, (\src_off+16)(a1)
    fld     f19, (\src_off+208)(a1)
    fsub.d  f20, f17, f16
    fsub.d  f21, f19, f20
    fsub.d  f22, f19, f17
    fsub.d  f23, f18, f21
    fsd     f20, (-1136+\dst_off)(\p0)
    fsd     f21, (16+\dst_off)(\p0)
    fsd     f22, (-1136+\dst_off)(\p1)
    fsd     f23, (16+\dst_off)(\p1)
    fld     f0,  (\src_off+24)(a0)
    fld     f1,  (\src_off+216)(a0)
    fld     f2,  (\src_off+24)(a1)
    fld     f3,  (\src_off+216)(a1)
    fsub.d  f4,  f1, f0
    fsub.d  f5,  f3, f4
    fsub.d  f6,  f3, f1
    fsub.d  f7,  f2, f5
    fsd     f4,  (-1128+\dst_off)(\p0)
    fsd     f5,  (24+\dst_off)(\p0)
    fsd     f6,  (-1128+\dst_off)(\p1)
    fsd     f7,  (24+\dst_off)(\p1)
    fld     f8,  (\src_off+32)(a0)
    fld     f9,  (\src_off+224)(a0)
    fld     f10, (\src_off+32)(a1)
    fld     f11, (\src_off+224)(a1)
    fsub.d  f12, f9, f8
    fsub.d  f13, f11, f12
    fsub.d  f14, f11, f9
    fsub.d  f15, f10, f13
    fsd     f12, (-1120+\dst_off)(\p0)
    fsd     f13, (32+\dst_off)(\p0)
    fsd     f14, (-1120+\dst_off)(\p1)
    fsd     f15, (32+\dst_off)(\p1)
    fld     f16, (\src_off+40)(a0)
    fld     f17, (\src_off+232)(a0)
    fld     f18, (\src_off+40)(a1)
    fld     f19, (\src_off+232)(a1)
    fsub.d  f20, f17, f16
    fsub.d  f21, f19, f20
    fsub.d  f22, f19, f17
    fsub.d  f23, f18, f21
    fsd     f20, (-1112+\dst_off)(\p0)
    fsd     f21, (40+\dst_off)(\p0)
    fsd     f22, (-1112+\dst_off)(\p1)
    fsd     f23, (40+\dst_off)(\p1)
.endm

# Step 10: kk-outer jp-inner T_panel (-144 IntAlu) + fully unrolled 6-panel Winograd <2,2,2> (zero loop branches; 3 total branches in kernel_gemm!)
#   - Optimal 8-unit accumulator-reuse order: M1->M6->M7->M4->M5->M3->M2
#   - T_M1/T_U2/T_U3 stores interleaved into k=0 of M6/M7/M4 (zero 24-store bursts!)
#   - EPI_QUAD stores interleaved with next row's loads (zero 6-store bursts!)
#   - M5_FUSED_ROW updates r0..r2 right after C22[0..2] to hide latency into M3 k=0
#   - Next panel pointers computed directly via add a0,a3,s3 and add a6,s7,s4 (no slli!)
.macro TILE_IJ j
    # 1) M1 = A11 * B11 (first=1 -> f = M1)
    .if \j == 0
    mv      a4, t2
    .else
    addi    a4, t2, (\j*48)
    .endif
    RUN_FW  1, 0, a0, a1, a2, a3, 0, 0, a4, 0, -1

    # 2) M6 = S2 * T2 (interleave T_M1 stores into k=0 before fmadd overwrites f0..f23 -> f = U2)
    RUN_FW  0, 1, s8, s8, s8, s8, -768, 1, t0, 0, 0

    # 3) M7 = S3 * T3 (interleave T_U2 stores into k=0 -> f = U3)
    RUN_FW  0, 1, s8, s8, s8, s8, 0, 1, t1, -1152, 192

    # 4) M4 = A22 * T4_neg (interleave T_U3 stores into k=0 -> f = C21)
    RUN_FW  0, 0, t5, s6, s9, s10, 192, 1, t1, 0, 384
    EPI_QUAD t4, t6, a7, a5, (\j*48)

    # 5) M5 = S1 * T1 (first=1 -> f = M5); emit C22=U3+M5 and update f=U2+M5=U6
    RUN_FW  1, 1, s8, s8, s8, s8, -1536, 1, t0, -1152, -1
    M5_FUSED_ROW (192+0),   (384+0),   t4, (192+\j*48), f0,  f1,  f2,  f3,  f4,  f5
    M5_FUSED_ROW (192+48),  (384+48),  t6, (192+\j*48), f6,  f7,  f8,  f9,  f10, f11
    M5_FUSED_ROW (192+96),  (384+96),  a7, (192+\j*48), f12, f13, f14, f15, f16, f17
    M5_FUSED_ROW (192+144), (384+144), a5, (192+\j*48), f18, f19, f20, f21, f22, f23

    # 6) M3 = S4 * B22 (first=0 directly on f = U6 -> f = C12)
    addi    a4, t3, (192+\j*48)
    RUN_FW  0, 1, s8, s8, s8, s8, 768, 0, a4, 0, -1
    EPI_QUAD a6, s2, s5, s7, (192+\j*48)

    # 7) M2 = A12 * B21 (LOAD T_M1 -> first=0 -> f = C11)
    LOAD_TMP 0
    .if \j == 0
    mv      a4, t3
    .else
    addi    a4, t3, (\j*48)
    .endif
    RUN_FW  0, 0, a0, a1, a2, a3, 192, 0, a4, 0, -1
    EPI_QUAD a6, s2, s5, s7, (\j*48)
.endm

.macro FUSED_I_PANEL_S9 rev, last=0
    add     a1, a0, s3
    add     a2, a1, s3
    add     a3, a2, s3
    add     t5, a0, s11
    add     s6, a1, s11
    add     s9, a2, s11
    add     s10, a3, s11

    S_ROW_6 a0, t5,  0,   0
    S_ROW_6 a0, t5,  48,  48
    S_ROW_6 a0, t5,  96,  96
    S_ROW_6 a0, t5,  144, 144
    S_ROW_6 a1, s6,  0,   192
    S_ROW_6 a1, s6,  48,  240
    S_ROW_6 a1, s6,  96,  288
    S_ROW_6 a1, s6,  144, 336
    S_ROW_6 a2, s9,  0,   384
    S_ROW_6 a2, s9,  48,  432
    S_ROW_6 a2, s9,  96,  480
    S_ROW_6 a2, s9,  144, 528
    S_ROW_6 a3, s10, 0,   576
    S_ROW_6 a3, s10, 48,  624
    S_ROW_6 a3, s10, 96,  672
    S_ROW_6 a3, s10, 144, 720

    add     s2, a6, s4
    add     s5, s2, s4
    add     s7, s5, s4
    add     t4, a6, s1
    add     t6, s2, s1
    add     a7, s5, s1
    add     a5, s7, s1

.if \rev
    TILE_IJ 3
    sub     t0, t0, s0
    sub     t1, t1, s0
    TILE_IJ 2
    sub     t0, t0, s0
    sub     t1, t1, s0
    TILE_IJ 1
    sub     t0, t0, s0
    sub     t1, t1, s0
    TILE_IJ 0
.else
    TILE_IJ 0
    add     t0, t0, s0
    add     t1, t1, s0
    TILE_IJ 1
    add     t0, t0, s0
    add     t1, t1, s0
    TILE_IJ 2
    add     t0, t0, s0
    add     t1, t1, s0
    TILE_IJ 3
.endif

.if !\last
    add     a0, a3, s3
    add     a6, s7, s4
.endif
.endm

.macro KSTEP_4X4 first, offa
    fld     f24, \offa(a0)
    fld     f25, \offa(a1)
    fld     f26, \offa(a2)
    fld     f27, \offa(a3)
    fld     f28, 0(a4)
    fld     f29, 8(a4)
.if \first
    fmul.d  f0,  f24, f28
    fmul.d  f4,  f25, f28
    fmul.d  f8,  f26, f28
    fmul.d  f12, f27, f28
    fld     f28, 16(a4)
    fmul.d  f1,  f24, f29
    fmul.d  f5,  f25, f29
    fmul.d  f9,  f26, f29
    fmul.d  f13, f27, f29
    fld     f29, 24(a4)
    add     a4, a4, s4
    fmul.d  f2,  f24, f28
    fmul.d  f6,  f25, f28
    fmul.d  f10, f26, f28
    fmul.d  f14, f27, f28
    fmul.d  f3,  f24, f29
    fmul.d  f7,  f25, f29
    fmul.d  f11, f26, f29
    fmul.d  f15, f27, f29
.else
    fmadd.d f0,  f24, f28, f0
    fmadd.d f4,  f25, f28, f4
    fmadd.d f8,  f26, f28, f8
    fmadd.d f12, f27, f28, f12
    fld     f28, 16(a4)
    fmadd.d f1,  f24, f29, f1
    fmadd.d f5,  f25, f29, f5
    fmadd.d f9,  f26, f29, f9
    fmadd.d f13, f27, f29, f13
    fld     f29, 24(a4)
    add     a4, a4, s4
    fmadd.d f2,  f24, f28, f2
    fmadd.d f6,  f25, f28, f6
    fmadd.d f10, f26, f28, f10
    fmadd.d f14, f27, f28, f14
    fmadd.d f3,  f24, f29, f3
    fmadd.d f7,  f25, f29, f7
    fmadd.d f11, f26, f29, f11
    fmadd.d f15, f27, f29, f15
.endif
.endm

.macro KSTEP_1X6 first, offa
    fld     f24, \offa(a0)
    fld     f28, 0(a4)
    fld     f29, 8(a4)
.if \first
    fmul.d  f0, f24, f28
    fld     f28, 16(a4)
    fmul.d  f1, f24, f29
    fld     f29, 24(a4)
    fmul.d  f2, f24, f28
    fld     f28, 32(a4)
    fmul.d  f3, f24, f29
    fld     f29, 40(a4)
    add     a4, a4, s4
    fmul.d  f4, f24, f28
    fmul.d  f5, f24, f29
.else
    fmadd.d f0, f24, f28, f0
    fld     f28, 16(a4)
    fmadd.d f1, f24, f29, f1
    fld     f29, 24(a4)
    fmadd.d f2, f24, f28, f2
    fld     f28, 32(a4)
    fmadd.d f3, f24, f29, f3
    fld     f29, 40(a4)
    add     a4, a4, s4
    fmadd.d f4, f24, f28, f4
    fmadd.d f5, f24, f29, f5
.endif
.endm

kernel_gemm:
    sext.w  a0, a0
    sext.w  a1, a1
    sext.w  a2, a2
    addi    t0, a0, -48
    addi    t1, a1, -48
    addi    t2, a2, -48
    or      t3, t0, t1
    or      t3, t3, t2
    bltz    t3, .Lsmall_or_zero

    addi    sp, sp, -208
    sd      s0, 0(sp)
    sd      s1, 8(sp)
    sd      s2, 16(sp)
    sd      s3, 24(sp)
    sd      s4, 32(sp)
    sd      s5, 40(sp)
    sd      s6, 48(sp)
    sd      s7, 56(sp)
    sd      s8, 64(sp)
    sd      s9, 72(sp)
    sd      s10, 80(sp)
    sd      s11, 88(sp)
    sd      ra, 96(sp)
    fsd     fs0, 112(sp)
    fsd     fs1, 120(sp)
    fsd     fs2, 128(sp)
    fsd     fs3, 136(sp)
    fsd     fs4, 144(sp)
    fsd     fs5, 152(sp)
    fsd     fs6, 160(sp)
    fsd     fs7, 168(sp)
    fsd     fs8, 176(sp)
    fsd     fs9, 184(sp)
    fsd     fs10, 192(sp)
    fsd     fs11, 200(sp)

    fmv.d   f30, fa0
    fmv.d   f31, fa1
    slli    s3, a2, 3
    slli    s4, a1, 3

    # Workspace = 22,080B + 64B saved outer args/tail_flag = 22,144B (1,384 * 16, 16B aligned)
    li      t0, 22144
    sub     sp, sp, t0
    li      t1, 22080
    add     t1, sp, t1
    sd      a0, 0(t1)
    sd      a1, 8(t1)
    sd      a2, 16(t1)
    sd      a3, 24(t1)
    sd      a4, 32(t1)
    sd      a5, 40(t1)
    sd      t3, 48(t1)

    li      s8, 2112
    add     s8, sp, s8          # s8 = sp + 2112 (S1..S4 center)
    slli    t0, s3, 4
    slli    t1, s3, 3
    add     s11, t0, t1         # 24 * strideA
    slli    t0, s4, 4
    slli    t1, s4, 3
    add     s1, t0, t1          # 24 * strideB
    li      s0, 4608
    mv      a6, a3              # C11 panel row 0

    # kk-outer, jp-inner interleaved T1..T4_neg packed 6-wide across 8 ptrs:
    #   (t4,t5)=T[0], (t6,s2)=T[1], (s5,s7)=T[2], (t0,t1)=T[3]
    # Walks B11/B21 rows ONCE (saves 138 B-stride adds + 6 addi + 2 resets = -144 ops!)
    # Leaves t0=T12[3], t1=T34[3] directly ready for panel 0 (rev=1)!
    li      t4, 4800
    add     t4, sp, t4
    addi    t5, t4, 1152
    addi    t5, t5, 1152
    add     t6, t4, s0
    add     s2, t5, s0
    add     s5, t6, s0
    add     s7, s2, s0
    add     t0, s5, s0
    add     t1, s7, s0
    mv      t2, a5              # B11 base
    add     t3, t2, s1          # B21 base
    mv      a0, t2
    mv      a1, t3
    .irp kk, 0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23
    T_ROW_I_JP 0,   (\kk*48), t4, t5
    T_ROW_I_JP 48,  (\kk*48), t6, s2
    T_ROW_I_JP 96,  (\kk*48), s5, s7
    T_ROW_I_JP 144, (\kk*48), t0, t1
    .if \kk < 23
    add     a0, a0, s4
    add     a1, a1, s4
    .endif
    .endr

    # Fully unrolled 6 boustrophedon i-panels (ZERO loop branches!)
    mv      a0, a4
    FUSED_I_PANEL_S9 1, 0
    FUSED_I_PANEL_S9 0, 0
    FUSED_I_PANEL_S9 1, 0
    FUSED_I_PANEL_S9 0, 0
    FUSED_I_PANEL_S9 1, 0
    FUSED_I_PANEL_S9 0, 1

    li      t1, 22080
    add     t1, sp, t1
    ld      s0, 0(t1)
    ld      s1, 8(t1)
    ld      s2, 16(t1)
    ld      s6, 24(t1)
    ld      s5, 32(t1)
    ld      s7, 40(t1)
    ld      t3, 48(t1)
    li      t0, 22144
    add     sp, sp, t0
    bnez    t3, .Lw_slab_tails

.Lepilogue:
    ld      s0, 0(sp)
    ld      s1, 8(sp)
    ld      s2, 16(sp)
    ld      s3, 24(sp)
    ld      s4, 32(sp)
    ld      s5, 40(sp)
    ld      s6, 48(sp)
    ld      s7, 56(sp)
    ld      s8, 64(sp)
    ld      s9, 72(sp)
    ld      s10, 80(sp)
    ld      s11, 88(sp)
    ld      ra, 96(sp)
    fld     fs0, 112(sp)
    fld     fs1, 120(sp)
    fld     fs2, 128(sp)
    fld     fs3, 136(sp)
    fld     fs4, 144(sp)
    fld     fs5, 152(sp)
    fld     fs6, 160(sp)
    fld     fs7, 168(sp)
    fld     fs8, 176(sp)
    fld     fs9, 184(sp)
    fld     fs10, 192(sp)
    fld     fs11, 200(sp)
    addi    sp, sp, 208
    ret

.Lsmall_or_zero:
    blez    a0, .Lret_early
    blez    a1, .Lret_early
    blez    a2, .Lnk_zero
    addi    sp, sp, -208
    sd      s0, 0(sp)
    sd      s1, 8(sp)
    sd      s2, 16(sp)
    sd      s3, 24(sp)
    sd      s4, 32(sp)
    sd      s5, 40(sp)
    sd      s6, 48(sp)
    sd      s7, 56(sp)
    sd      s8, 64(sp)
    sd      s9, 72(sp)
    sd      s10, 80(sp)
    sd      s11, 88(sp)
    sd      ra, 96(sp)
    fsd     fs0, 112(sp)
    fsd     fs1, 120(sp)
    fsd     fs2, 128(sp)
    fsd     fs3, 136(sp)
    fsd     fs4, 144(sp)
    fsd     fs5, 152(sp)
    fsd     fs6, 160(sp)
    fsd     fs7, 168(sp)
    fsd     fs8, 176(sp)
    fsd     fs9, 184(sp)
    fsd     fs10, 192(sp)
    fsd     fs11, 200(sp)
    fmv.d   f30, fa0
    fmv.d   f31, fa1
    slli    s3, a2, 3
    slli    s4, a1, 3
    jal     ra, .Ldirect_body
    j       .Lepilogue

.Lw_slab_tails:
    addi    sp, sp, -64
    sd      s0, 0(sp)
    sd      s1, 8(sp)
    sd      s2, 16(sp)
    sd      s5, 24(sp)
    sd      s6, 32(sp)
    sd      s7, 40(sp)
    fsd     f31, 48(sp)

    li      t0, 48
    ble     s2, t0, .Lw_tail_nj
    li      t1, 1
    fcvt.d.w f31, t1
    li      a0, 48
    li      a1, 48
    addi    a2, s2, -48
    mv      a3, s6
    addi    a4, s5, 384
    slli    t2, s4, 5
    slli    t3, s4, 4
    add     t2, t2, t3
    add     a5, s7, t2
    jal     ra, .Ldirect_body
    ld      s0, 0(sp)
    ld      s1, 8(sp)
    ld      s2, 16(sp)
    ld      s5, 24(sp)
    ld      s6, 32(sp)
    ld      s7, 40(sp)
    fld     f31, 48(sp)

.Lw_tail_nj:
    li      t0, 48
    ble     s1, t0, .Lw_tail_ni
    li      a0, 48
    addi    a1, s1, -48
    mv      a2, s2
    addi    a3, s6, 384
    mv      a4, s5
    addi    a5, s7, 384
    jal     ra, .Ldirect_body
    ld      s0, 0(sp)
    ld      s1, 8(sp)
    ld      s2, 16(sp)
    ld      s5, 24(sp)
    ld      s6, 32(sp)
    ld      s7, 40(sp)
    fld     f31, 48(sp)

.Lw_tail_ni:
    li      t0, 48
    ble     s0, t0, .Lw_tail_done
    addi    a0, s0, -48
    mv      a1, s1
    mv      a2, s2
    slli    t2, s4, 5
    slli    t3, s4, 4
    add     t2, t2, t3
    add     a3, s6, t2
    slli    t2, s3, 5
    slli    t3, s3, 4
    add     t2, t2, t3
    add     a4, s5, t2
    mv      a5, s7
    jal     ra, .Ldirect_body

.Lw_tail_done:
    addi    sp, sp, 64
    j       .Lepilogue

.Ldirect_body:
    mv      s0, a0
    mv      s1, a1
    mv      s2, a2
    mv      s6, a3
    mv      s5, a4
    mv      s7, a5
    slli    s8, s3, 2
    slli    s9, s4, 2
    li      t0, 4
    blt     s0, t0, .Li_tail_check

.Lsnk_i4_loop:
    mv      s10, s1
    mv      s11, s7
    mv      a6, s6
    mv      t4, s5
    add     t5, t4, s3
    add     t6, t5, s3
    add     a5, t6, s3
    li      t0, 6
    blt     s10, t0, .Li4_j_tail

.Li4_snk_j6_loop:
    mv      a0, t4
    mv      a1, t5
    mv      a2, t6
    mv      a3, a5
    mv      a4, s11
    li      t0, 24
    blt     s2, t0, .L4x6_small_k
    KSTEP_4X6 1, 0
    .irp off, 8,16,24,32,40,48,56,64,72,80,88,96,104,112,120,128,136,144,152,160,168,176,184
    KSTEP_4X6 0, \off
    .endr
    addi    a7, s2, -24
    beqz    a7, .L4x6_snk_epi
    addi    a0, a0, 192
    addi    a1, a1, 192
    addi    a2, a2, 192
    addi    a3, a3, 192
    li      t0, 24
    blt     a7, t0, .L4x6_k8_check
.L4x6_k24_loop:
    .irp off, 0,8,16,24,32,40,48,56,64,72,80,88,96,104,112,120,128,136,144,152,160,168,176,184
    KSTEP_4X6 0, \off
    .endr
    addi    a0, a0, 192
    addi    a1, a1, 192
    addi    a2, a2, 192
    addi    a3, a3, 192
    addi    a7, a7, -24
    bge     a7, t0, .L4x6_k24_loop
    beqz    a7, .L4x6_snk_epi
.L4x6_k8_check:
    li      t0, 8
    blt     a7, t0, .L4x6_k4_check
.L4x6_k8_loop:
    .irp off, 0,8,16,24,32,40,48,56
    KSTEP_4X6 0, \off
    .endr
    addi    a0, a0, 64
    addi    a1, a1, 64
    addi    a2, a2, 64
    addi    a3, a3, 64
    addi    a7, a7, -8
    bge     a7, t0, .L4x6_k8_loop
    beqz    a7, .L4x6_snk_epi
.L4x6_k4_check:
    li      t0, 4
    blt     a7, t0, .L4x6_k1_loop
    .irp off, 0,8,16,24
    KSTEP_4X6 0, \off
    .endr
    addi    a0, a0, 32
    addi    a1, a1, 32
    addi    a2, a2, 32
    addi    a3, a3, 32
    addi    a7, a7, -4
    beqz    a7, .L4x6_snk_epi
.L4x6_k1_loop:
    KSTEP_4X6 0, 0
    addi    a0, a0, 8
    addi    a1, a1, 8
    addi    a2, a2, 8
    addi    a3, a3, 8
    addi    a7, a7, -1
    bnez    a7, .L4x6_k1_loop
.L4x6_snk_epi:
    add     t1, a6, s4
    add     t2, t1, s4
    add     t3, t2, s4
    EPI_QUAD a6, t1, t2, t3, 0
    addi    s11, s11, 48
    addi    a6, a6, 48
    addi    s10, s10, -6
    li      t0, 6
    bge     s10, t0, .Li4_snk_j6_loop
    j       .Li4_j_tail

.L4x6_small_k:
    KSTEP_4X6 1, 0
    addi    a0, a0, 8
    addi    a1, a1, 8
    addi    a2, a2, 8
    addi    a3, a3, 8
    addi    a7, s2, -1
    bnez    a7, .L4x6_k1_loop
    j       .L4x6_snk_epi

.Li4_j_tail:
    beqz    s10, .Li4_snk_next
    li      t0, 4
    blt     s10, t0, .Li4_j2_check
    mv      a0, t4
    mv      a1, t5
    mv      a2, t6
    mv      a3, a5
    mv      a4, s11
    KSTEP_4X4 1, 0
    addi    a0, a0, 8
    addi    a1, a1, 8
    addi    a2, a2, 8
    addi    a3, a3, 8
    addi    a7, s2, -1
    beqz    a7, .L4x4_epilogue
    li      t0, 4
    blt     a7, t0, .L4x4_k1_loop
.L4x4_k4_loop:
    .irp off, 0,8,16,24
    KSTEP_4X4 0, \off
    .endr
    addi    a0, a0, 32
    addi    a1, a1, 32
    addi    a2, a2, 32
    addi    a3, a3, 32
    addi    a7, a7, -4
    bge     a7, t0, .L4x4_k4_loop
    beqz    a7, .L4x4_epilogue
.L4x4_k1_loop:
    KSTEP_4X4 0, 0
    addi    a0, a0, 8
    addi    a1, a1, 8
    addi    a2, a2, 8
    addi    a3, a3, 8
    addi    a7, a7, -1
    bnez    a7, .L4x4_k1_loop
.L4x4_epilogue:
    add     t1, a6, s4
    add     t2, t1, s4
    add     t3, t2, s4
    mv      t0, a6
    .irp r, 0,1,2,3
    fld     f24, 0(t\r)
    fld     f25, 8(t\r)
    fld     f26, 16(t\r)
    fld     f27, 24(t\r)
    fmul.d  f24, f24, f31
    fmul.d  f25, f25, f31
    fmul.d  f26, f26, f31
    fmul.d  f27, f27, f31
    .if \r == 0
    fmadd.d f0,  f30, f0, f24
    fmadd.d f1,  f30, f1, f25
    fmadd.d f2,  f30, f2, f26
    fmadd.d f3,  f30, f3, f27
    fsd     f0,  0(t0)
    fsd     f1,  8(t0)
    fsd     f2,  16(t0)
    fsd     f3,  24(t0)
    .elseif \r == 1
    fmadd.d f4,  f30, f4, f24
    fmadd.d f5,  f30, f5, f25
    fmadd.d f6,  f30, f6, f26
    fmadd.d f7,  f30, f7, f27
    fsd     f4,  0(t1)
    fsd     f5,  8(t1)
    fsd     f6,  16(t1)
    fsd     f7,  24(t1)
    .elseif \r == 2
    fmadd.d f8,  f30, f8, f24
    fmadd.d f9,  f30, f9, f25
    fmadd.d f10, f30, f10, f26
    fmadd.d f11, f30, f11, f27
    fsd     f8,  0(t2)
    fsd     f9,  8(t2)
    fsd     f10, 16(t2)
    fsd     f11, 24(t2)
    .else
    fmadd.d f12, f30, f12, f24
    fmadd.d f13, f30, f13, f25
    fmadd.d f14, f30, f14, f26
    fmadd.d f15, f30, f15, f27
    fsd     f12, 0(t3)
    fsd     f13, 8(t3)
    fsd     f14, 16(t3)
    fsd     f15, 24(t3)
    .endif
    .endr
    addi    s11, s11, 32
    addi    a6, a6, 32
    addi    s10, s10, -4
    beqz    s10, .Li4_snk_next

.Li4_j2_check:
    li      t0, 2
    blt     s10, t0, .Li4_j1
    mv      a0, t4
    mv      a1, t5
    mv      a2, t6
    mv      a3, a5
    mv      a4, s11
    addi    a7, s2, -1
    fld     f24, 0(a0)
    fld     f25, 0(a1)
    fld     f26, 0(a2)
    fld     f27, 0(a3)
    addi    a0, a0, 8
    addi    a1, a1, 8
    addi    a2, a2, 8
    addi    a3, a3, 8
    fld     f28, 0(a4)
    fld     f29, 8(a4)
    add     a4, a4, s4
    fmul.d  f0, f24, f28
    fmul.d  f2, f25, f28
    fmul.d  f4, f26, f28
    fmul.d  f6, f27, f28
    fmul.d  f1, f24, f29
    fmul.d  f3, f25, f29
    fmul.d  f5, f26, f29
    fmul.d  f7, f27, f29
    beqz    a7, .L4x2_epilogue
.L4x2_k_loop:
    fld     f24, 0(a0)
    fld     f25, 0(a1)
    fld     f26, 0(a2)
    fld     f27, 0(a3)
    addi    a0, a0, 8
    addi    a1, a1, 8
    addi    a2, a2, 8
    addi    a3, a3, 8
    fld     f28, 0(a4)
    fld     f29, 8(a4)
    add     a4, a4, s4
    fmadd.d f0, f24, f28, f0
    fmadd.d f2, f25, f28, f2
    fmadd.d f4, f26, f28, f4
    fmadd.d f6, f27, f28, f6
    fmadd.d f1, f24, f29, f1
    fmadd.d f3, f25, f29, f3
    fmadd.d f5, f26, f29, f5
    fmadd.d f7, f27, f29, f7
    addi    a7, a7, -1
    bnez    a7, .L4x2_k_loop
.L4x2_epilogue:
    add     t1, a6, s4
    add     t2, t1, s4
    add     t3, t2, s4
    fld     f24, 0(a6)
    fld     f25, 8(a6)
    fld     f26, 0(t1)
    fld     f27, 8(t1)
    fmul.d  f24, f24, f31
    fmul.d  f25, f25, f31
    fmul.d  f26, f26, f31
    fmul.d  f27, f27, f31
    fmadd.d f0, f30, f0, f24
    fmadd.d f1, f30, f1, f25
    fmadd.d f2, f30, f2, f26
    fmadd.d f3, f30, f3, f27
    fsd     f0, 0(a6)
    fsd     f1, 8(a6)
    fsd     f2, 0(t1)
    fsd     f3, 8(t1)
    fld     f24, 0(t2)
    fld     f25, 8(t2)
    fld     f26, 0(t3)
    fld     f27, 8(t3)
    fmul.d  f24, f24, f31
    fmul.d  f25, f25, f31
    fmul.d  f26, f26, f31
    fmul.d  f27, f27, f31
    fmadd.d f4, f30, f4, f24
    fmadd.d f5, f30, f5, f25
    fmadd.d f6, f30, f6, f26
    fmadd.d f7, f30, f7, f27
    fsd     f4, 0(t2)
    fsd     f5, 8(t2)
    fsd     f6, 0(t3)
    fsd     f7, 8(t3)
    addi    s11, s11, 16
    addi    a6, a6, 16
    addi    s10, s10, -2
    beqz    s10, .Li4_snk_next

.Li4_j1:
    mv      a0, t4
    mv      a1, t5
    mv      a2, t6
    mv      a3, a5
    mv      a4, s11
    addi    a7, s2, -1
    fld     f24, 0(a0)
    fld     f25, 0(a1)
    fld     f26, 0(a2)
    fld     f27, 0(a3)
    addi    a0, a0, 8
    addi    a1, a1, 8
    addi    a2, a2, 8
    addi    a3, a3, 8
    fld     f28, 0(a4)
    add     a4, a4, s4
    fmul.d  f0, f24, f28
    fmul.d  f1, f25, f28
    fmul.d  f2, f26, f28
    fmul.d  f3, f27, f28
    beqz    a7, .L4x1_epilogue
.L4x1_k_loop:
    fld     f24, 0(a0)
    fld     f25, 0(a1)
    fld     f26, 0(a2)
    fld     f27, 0(a3)
    addi    a0, a0, 8
    addi    a1, a1, 8
    addi    a2, a2, 8
    addi    a3, a3, 8
    fld     f28, 0(a4)
    add     a4, a4, s4
    fmadd.d f0, f24, f28, f0
    fmadd.d f1, f25, f28, f1
    fmadd.d f2, f26, f28, f2
    fmadd.d f3, f27, f28, f3
    addi    a7, a7, -1
    bnez    a7, .L4x1_k_loop
.L4x1_epilogue:
    add     t1, a6, s4
    add     t2, t1, s4
    add     t3, t2, s4
    fld     f24, 0(a6)
    fld     f25, 0(t1)
    fld     f26, 0(t2)
    fld     f27, 0(t3)
    fmul.d  f24, f24, f31
    fmul.d  f25, f25, f31
    fmul.d  f26, f26, f31
    fmul.d  f27, f27, f31
    fmadd.d f0, f30, f0, f24
    fmadd.d f1, f30, f1, f25
    fmadd.d f2, f30, f2, f26
    fmadd.d f3, f30, f3, f27
    fsd     f0, 0(a6)
    fsd     f1, 0(t1)
    fsd     f2, 0(t2)
    fsd     f3, 0(t3)

.Li4_snk_next:
    add     s5, s5, s8
    add     s6, s6, s9
    addi    s0, s0, -4
    li      t0, 4
    bge     s0, t0, .Lsnk_i4_loop

.Li_tail_check:
    beqz    s0, .Ldirect_ret
.Li1_loop:
    mv      s10, s1
    mv      s11, s7
    mv      a6, s6
    li      t0, 6
    blt     s10, t0, .Li1_j1_check
.Li1_j6_loop:
    mv      a0, s5
    mv      a4, s11
    KSTEP_1X6 1, 0
    addi    a0, a0, 8
    addi    a7, s2, -1
    beqz    a7, .L1x6_epilogue
    li      t0, 4
    blt     a7, t0, .L1x6_k1_loop
.L1x6_k4_loop:
    .irp off, 0,8,16,24
    KSTEP_1X6 0, \off
    .endr
    addi    a0, a0, 32
    addi    a7, a7, -4
    bge     a7, t0, .L1x6_k4_loop
    beqz    a7, .L1x6_epilogue
.L1x6_k1_loop:
    KSTEP_1X6 0, 0
    addi    a0, a0, 8
    addi    a7, a7, -1
    bnez    a7, .L1x6_k1_loop
.L1x6_epilogue:
    fld     f24, 0(a6)
    fld     f25, 8(a6)
    fld     f26, 16(a6)
    fld     f27, 24(a6)
    fld     f28, 32(a6)
    fld     f29, 40(a6)
    fmul.d  f24, f24, f31
    fmul.d  f25, f25, f31
    fmul.d  f26, f26, f31
    fmul.d  f27, f27, f31
    fmul.d  f28, f28, f31
    fmul.d  f29, f29, f31
    fmadd.d f0, f30, f0, f24
    fmadd.d f1, f30, f1, f25
    fmadd.d f2, f30, f2, f26
    fmadd.d f3, f30, f3, f27
    fmadd.d f4, f30, f4, f28
    fmadd.d f5, f30, f5, f29
    fsd     f0, 0(a6)
    fsd     f1, 8(a6)
    fsd     f2, 16(a6)
    fsd     f3, 24(a6)
    fsd     f4, 32(a6)
    fsd     f5, 40(a6)
    addi    s11, s11, 48
    addi    a6, a6, 48
    addi    s10, s10, -6
    li      t0, 6
    bge     s10, t0, .Li1_j6_loop

.Li1_j1_check:
    beqz    s10, .Li1_next
.Li1_j1_loop:
    mv      a0, s5
    mv      a4, s11
    addi    a7, s2, -1
    fld     f24, 0(a0)
    addi    a0, a0, 8
    fld     f28, 0(a4)
    add     a4, a4, s4
    fmul.d  f0, f24, f28
    beqz    a7, .L1x1_epilogue
.L1x1_k_loop:
    fld     f24, 0(a0)
    addi    a0, a0, 8
    fld     f28, 0(a4)
    add     a4, a4, s4
    fmadd.d f0, f24, f28, f0
    addi    a7, a7, -1
    bnez    a7, .L1x1_k_loop
.L1x1_epilogue:
    fld     f24, 0(a6)
    fmul.d  f24, f24, f31
    fmadd.d f0, f30, f0, f24
    fsd     f0, 0(a6)
    addi    s11, s11, 8
    addi    a6, a6, 8
    addi    s10, s10, -1
    bnez    s10, .Li1_j1_loop
.Li1_next:
    add     s5, s5, s3
    add     s6, s6, s4
    addi    s0, s0, -1
    bnez    s0, .Li1_loop
.Ldirect_ret:
    ret

.Lnk_zero:
    mul     t0, a0, a1
.Lnk_zero_loop:
    fld     ft0, 0(a3)
    fmul.d  ft0, ft0, fa1
    fsd     ft0, 0(a3)
    addi    a3, a3, 8
    addi    t0, t0, -1
    bnez    t0, .Lnk_zero_loop
.Lret_early:
    ret
    .size kernel_gemm, .-kernel_gemm
.section .note.GNU-stack,"",@progbits
