.text
	.p2align 4
	.globl kernel_gemm
	.type kernel_gemm, @function

/*
 * void kernel_gemm(
 *     int ni,                     // %edi
 *     int nj,                     // %esi
 *     int nk,                     // %edx
 *     double alpha,               // %xmm0
 *     double beta,                // %xmm1
 *     double * restrict C,        // %rcx
 *     const double * restrict A,  // %r8
 *     const double * restrict B   // %r9
 * );
 *
 * Step 9: Clean optimization of our Step 5 champion (3x64, KC=64, B_pack=32 KiB,
 * 156,024 cycles, 10,751 L1D misses).
 * Step 8 regressed to 170,297 cycles / 14,963 L1D misses because prefetcht0
 * on C (7x per tile) and A (+128B past KC=64) polluted/evicted B_pack from L1D,
 * and k=0 peeling broke 64 % 8 == 0 causing 7 u1 tail iterations per tile.
 * Step 9 removes all prefetcht0 and keeps exact k=64 -> 8 iterations of u8
 * (0 tail iterations), plus:
 *   - 2x-unrolled pack64_2 using 16 ZMMs (2x L2 read MLP)
 *   - 4x-unrolled 2x64 remainder tail
 *   - hoisted kc==0 vs kc>0 branch out of the ic loop
 *   - exact Step 5 broadcast/FMA scheduling with compact EVEX disp8*64
 */

.equ KC,          128
.equ BPACK_BYTES, 32768   /* 64 * 64 * 8 == 128 * 32 * 8 */

.equ L_ALPHA,    -48
.equ L_BETA,     -56
.equ L_NI,       -64
.equ L_NJ,       -72
.equ L_NK,       -80
.equ L_C,        -88
.equ L_A,        -96
.equ L_B,        -104
.equ L_STR_C,    -112
.equ L_STR_A,    -120
.equ L_JC,       -128
.equ L_KC,       -136
.equ L_STR_3A,   -144
.equ L_JREM,     -152
.equ L_JC_START, -160

.macro K64_M3_STEP boff, aoff, pboff, load_b0
.if \load_b0
	vmovapd	(\boff+0)(%rsi), %zmm0
	vmovapd	(\boff+64)(%rsi), %zmm1
	vmovapd	(\boff+128)(%rsi), %zmm2
	vmovapd	(\boff+192)(%rsi), %zmm3
.endif
	vbroadcastsd	\aoff(%r8), %zmm5
	vbroadcastsd	\aoff(%r9), %zmm6
	vbroadcastsd	\aoff(%r10), %zmm7
	vfmadd231pd	%zmm0, %zmm5, %zmm8
	vfmadd231pd	%zmm0, %zmm6, %zmm16
	vfmadd231pd	%zmm0, %zmm7, %zmm24
	vmovapd	(\boff+256)(%rsi), %zmm0
	vfmadd231pd	%zmm1, %zmm5, %zmm9
	vfmadd231pd	%zmm1, %zmm6, %zmm17
	vfmadd231pd	%zmm1, %zmm7, %zmm25
	vmovapd	(\boff+320)(%rsi), %zmm1
	vfmadd231pd	%zmm2, %zmm5, %zmm10
	vfmadd231pd	%zmm2, %zmm6, %zmm18
	vfmadd231pd	%zmm2, %zmm7, %zmm26
	vmovapd	(\boff+384)(%rsi), %zmm2
	vfmadd231pd	%zmm3, %zmm5, %zmm11
	vfmadd231pd	%zmm3, %zmm6, %zmm19
	vfmadd231pd	%zmm3, %zmm7, %zmm27
	vmovapd	(\boff+448)(%rsi), %zmm3
	vfmadd231pd	%zmm0, %zmm5, %zmm12
	vfmadd231pd	%zmm0, %zmm6, %zmm20
	vfmadd231pd	%zmm0, %zmm7, %zmm28
.if \pboff >= 0
	vmovapd	(\pboff+0)(%rsi), %zmm0
.endif
	vfmadd231pd	%zmm1, %zmm5, %zmm13
	vfmadd231pd	%zmm1, %zmm6, %zmm21
	vfmadd231pd	%zmm1, %zmm7, %zmm29
.if \pboff >= 0
	vmovapd	(\pboff+64)(%rsi), %zmm1
.endif
	vfmadd231pd	%zmm2, %zmm5, %zmm14
	vfmadd231pd	%zmm2, %zmm6, %zmm22
	vfmadd231pd	%zmm2, %zmm7, %zmm30
.if \pboff >= 0
	vmovapd	(\pboff+128)(%rsi), %zmm2
.endif
	vfmadd231pd	%zmm3, %zmm5, %zmm15
	vfmadd231pd	%zmm3, %zmm6, %zmm23
	vfmadd231pd	%zmm3, %zmm7, %zmm31
.if \pboff >= 0
	vmovapd	(\pboff+192)(%rsi), %zmm3
.endif
.endm

.macro EPI64_ROW a0, a1, a2, a3, a4, a5, a6, a7, with_beta
	vmovupd	  0(%rdi), %zmm0
	vmovupd	 64(%rdi), %zmm1
	vmovupd	128(%rdi), %zmm2
	vmovupd	192(%rdi), %zmm3
.if \with_beta
	vmulpd	%zmm5, %zmm0, %zmm0
	vmulpd	%zmm5, %zmm1, %zmm1
	vmulpd	%zmm5, %zmm2, %zmm2
	vmulpd	%zmm5, %zmm3, %zmm3
.endif
	vfmadd231pd	%zmm4, \a0, %zmm0
	vfmadd231pd	%zmm4, \a1, %zmm1
	vfmadd231pd	%zmm4, \a2, %zmm2
	vfmadd231pd	%zmm4, \a3, %zmm3
	vmovupd	%zmm0,   0(%rdi)
	vmovupd	%zmm1,  64(%rdi)
	vmovupd	%zmm2, 128(%rdi)
	vmovupd	%zmm3, 192(%rdi)
	vmovupd	256(%rdi), %zmm0
	vmovupd	320(%rdi), %zmm1
	vmovupd	384(%rdi), %zmm2
	vmovupd	448(%rdi), %zmm3
.if \with_beta
	vmulpd	%zmm5, %zmm0, %zmm0
	vmulpd	%zmm5, %zmm1, %zmm1
	vmulpd	%zmm5, %zmm2, %zmm2
	vmulpd	%zmm5, %zmm3, %zmm3
.endif
	vfmadd231pd	%zmm4, \a4, %zmm0
	vfmadd231pd	%zmm4, \a5, %zmm1
	vfmadd231pd	%zmm4, \a6, %zmm2
	vfmadd231pd	%zmm4, \a7, %zmm3
	vmovupd	%zmm0, 256(%rdi)
	vmovupd	%zmm1, 320(%rdi)
	vmovupd	%zmm2, 384(%rdi)
	vmovupd	%zmm3, 448(%rdi)
	addq	%rbx, %rdi
.endm

.macro K64_M2_STEP boff, aoff
	vmovapd	(\boff+0)(%rsi), %zmm0
	vmovapd	(\boff+64)(%rsi), %zmm1
	vmovapd	(\boff+128)(%rsi), %zmm2
	vmovapd	(\boff+192)(%rsi), %zmm3
	vbroadcastsd	\aoff(%r8), %zmm5
	vbroadcastsd	\aoff(%r9), %zmm6
	vfmadd231pd	%zmm0, %zmm5, %zmm8
	vfmadd231pd	%zmm0, %zmm6, %zmm16
	vmovapd	(\boff+256)(%rsi), %zmm0
	vfmadd231pd	%zmm1, %zmm5, %zmm9
	vfmadd231pd	%zmm1, %zmm6, %zmm17
	vmovapd	(\boff+320)(%rsi), %zmm1
	vfmadd231pd	%zmm2, %zmm5, %zmm10
	vfmadd231pd	%zmm2, %zmm6, %zmm18
	vmovapd	(\boff+384)(%rsi), %zmm2
	vfmadd231pd	%zmm3, %zmm5, %zmm11
	vfmadd231pd	%zmm3, %zmm6, %zmm19
	vmovapd	(\boff+448)(%rsi), %zmm3
	vfmadd231pd	%zmm0, %zmm5, %zmm12
	vfmadd231pd	%zmm0, %zmm6, %zmm20
	vfmadd231pd	%zmm1, %zmm5, %zmm13
	vfmadd231pd	%zmm1, %zmm6, %zmm21
	vfmadd231pd	%zmm2, %zmm5, %zmm14
	vfmadd231pd	%zmm2, %zmm6, %zmm22
	vfmadd231pd	%zmm3, %zmm5, %zmm15
	vfmadd231pd	%zmm3, %zmm6, %zmm23
.endm

.macro ZERO_24
	vxorpd	%zmm8,  %zmm8,  %zmm8
	vxorpd	%zmm9,  %zmm9,  %zmm9
	vxorpd	%zmm10, %zmm10, %zmm10
	vxorpd	%zmm11, %zmm11, %zmm11
	vxorpd	%zmm12, %zmm12, %zmm12
	vxorpd	%zmm13, %zmm13, %zmm13
	vxorpd	%zmm14, %zmm14, %zmm14
	vxorpd	%zmm15, %zmm15, %zmm15
	vxorpd	%zmm16, %zmm16, %zmm16
	vxorpd	%zmm17, %zmm17, %zmm17
	vxorpd	%zmm18, %zmm18, %zmm18
	vxorpd	%zmm19, %zmm19, %zmm19
	vxorpd	%zmm20, %zmm20, %zmm20
	vxorpd	%zmm21, %zmm21, %zmm21
	vxorpd	%zmm22, %zmm22, %zmm22
	vxorpd	%zmm23, %zmm23, %zmm23
	vxorpd	%zmm24, %zmm24, %zmm24
	vxorpd	%zmm25, %zmm25, %zmm25
	vxorpd	%zmm26, %zmm26, %zmm26
	vxorpd	%zmm27, %zmm27, %zmm27
	vxorpd	%zmm28, %zmm28, %zmm28
	vxorpd	%zmm29, %zmm29, %zmm29
	vxorpd	%zmm30, %zmm30, %zmm30
	vxorpd	%zmm31, %zmm31, %zmm31
.endm

.macro K32_M6_STEP boff, aoff
	vmovapd	(\boff+0)(%rsi), %zmm0
	vmovapd	(\boff+64)(%rsi), %zmm1
	vmovapd	(\boff+128)(%rsi), %zmm2
	vmovapd	(\boff+192)(%rsi), %zmm3
	vbroadcastsd	\aoff(%r8), %zmm4
	vfmadd231pd	%zmm0, %zmm4, %zmm8
	vfmadd231pd	%zmm1, %zmm4, %zmm9
	vbroadcastsd	\aoff(%r9), %zmm5
	vfmadd231pd	%zmm2, %zmm4, %zmm10
	vfmadd231pd	%zmm3, %zmm4, %zmm11
	vfmadd231pd	%zmm0, %zmm5, %zmm12
	vfmadd231pd	%zmm1, %zmm5, %zmm13
	vbroadcastsd	\aoff(%r10), %zmm6
	vfmadd231pd	%zmm2, %zmm5, %zmm14
	vfmadd231pd	%zmm3, %zmm5, %zmm15
	vfmadd231pd	%zmm0, %zmm6, %zmm16
	vfmadd231pd	%zmm1, %zmm6, %zmm17
	vbroadcastsd	\aoff(%r11), %zmm7
	vfmadd231pd	%zmm2, %zmm6, %zmm18
	vfmadd231pd	%zmm3, %zmm6, %zmm19
	vfmadd231pd	%zmm0, %zmm7, %zmm20
	vfmadd231pd	%zmm1, %zmm7, %zmm21
	vbroadcastsd	\aoff(%rax), %zmm4
	vfmadd231pd	%zmm2, %zmm7, %zmm22
	vfmadd231pd	%zmm3, %zmm7, %zmm23
	vfmadd231pd	%zmm0, %zmm4, %zmm24
	vfmadd231pd	%zmm1, %zmm4, %zmm25
	vbroadcastsd	\aoff(%rdx), %zmm5
	vfmadd231pd	%zmm2, %zmm4, %zmm26
	vfmadd231pd	%zmm3, %zmm4, %zmm27
	vfmadd231pd	%zmm0, %zmm5, %zmm28
	vfmadd231pd	%zmm1, %zmm5, %zmm29
	vfmadd231pd	%zmm2, %zmm5, %zmm30
	vfmadd231pd	%zmm3, %zmm5, %zmm31
.endm

.macro EPI32_ROW a0, a1, a2, a3, with_beta
	vmovupd	  0(%rdi), %zmm0
	vmovupd	 64(%rdi), %zmm1
	vmovupd	128(%rdi), %zmm2
	vmovupd	192(%rdi), %zmm3
.if \with_beta
	vmulpd	%zmm5, %zmm0, %zmm0
	vmulpd	%zmm5, %zmm1, %zmm1
	vmulpd	%zmm5, %zmm2, %zmm2
	vmulpd	%zmm5, %zmm3, %zmm3
.endif
	vfmadd231pd	%zmm4, \a0, %zmm0
	vfmadd231pd	%zmm4, \a1, %zmm1
	vfmadd231pd	%zmm4, \a2, %zmm2
	vfmadd231pd	%zmm4, \a3, %zmm3
	vmovupd	%zmm0,   0(%rdi)
	vmovupd	%zmm1,  64(%rdi)
	vmovupd	%zmm2, 128(%rdi)
	vmovupd	%zmm3, 192(%rdi)
	addq	%rbx, %rdi
.endm

kernel_gemm:
	testl	%edi, %edi
	jle	.Lret_fast
	testl	%esi, %esi
	jle	.Lret_fast

	movslq	%edi, %rdi
	movslq	%esi, %rsi
	movslq	%edx, %rdx
	testq	%rdx, %rdx
	jle	.Lscale_c_only

	pushq	%rbp
	movq	%rsp, %rbp
	pushq	%rbx
	pushq	%r12
	pushq	%r13
	pushq	%r14
	pushq	%r15
	subq	$192, %rsp
	andq	$-64, %rsp
	subq	$BPACK_BYTES, %rsp

	vmovsd	%xmm0, L_ALPHA(%rbp)
	vmovsd	%xmm1, L_BETA(%rbp)
	movq	%rdi, L_NI(%rbp)
	movq	%rsi, L_NJ(%rbp)
	movq	%rdx, L_NK(%rbp)
	movq	%rcx, L_C(%rbp)
	movq	%r8,  L_A(%rbp)
	movq	%r9,  L_B(%rbp)

	leaq	(,%rsi,8), %rbx		/* stride_C = stride_B = nj * 8 */
	leaq	(,%rdx,8), %r12		/* stride_A = nk * 8 */
	movq	%rbx, L_STR_C(%rbp)
	movq	%r12, L_STR_A(%rbp)
	leaq	(%r12,%r12,2), %rax
	movq	%rax, L_STR_3A(%rbp)

	movq	%rsi, %rax
	andq	$-64, %rax
	movq	%rax, L_JC_START(%rbp)
	testq	%rax, %rax
	jz	.Lskip_p64

	xorq	%rax, %rax
	movq	%rax, L_KC(%rbp)

.p2align 4
.Lp64_kc_loop:
	movq	L_NK(%rbp), %r14
	subq	L_KC(%rbp), %r14
	cmpq	$64, %r14
	jle	1f
	movq	$64, %r14
1:
	xorq	%rax, %rax
	movq	%rax, L_JC(%rbp)

.p2align 4
.Lp64_jc_loop:
	/* 2x-unrolled pack of B[kc..kc+k_len, jc..jc+64] -> B_pack (%rsp, 512B/row) */
	movq	L_KC(%rbp), %rax
	imulq	%rbx, %rax
	movq	L_JC(%rbp), %rcx
	leaq	(%rax,%rcx,8), %rax
	addq	L_B(%rbp), %rax
	movq	%rsp, %rsi
	movq	%r14, %rcx
	shrq	$1, %rcx
	jz	.Lpack64_tail1

.p2align 4
.Lpack64_2:
	vmovupd	  0(%rax), %zmm0
	vmovupd	 64(%rax), %zmm1
	vmovupd	128(%rax), %zmm2
	vmovupd	192(%rax), %zmm3
	vmovupd	256(%rax), %zmm4
	vmovupd	320(%rax), %zmm5
	vmovupd	384(%rax), %zmm6
	vmovupd	448(%rax), %zmm7
	addq	%rbx, %rax
	vmovupd	  0(%rax), %zmm8
	vmovupd	 64(%rax), %zmm9
	vmovupd	128(%rax), %zmm10
	vmovupd	192(%rax), %zmm11
	vmovupd	256(%rax), %zmm12
	vmovupd	320(%rax), %zmm13
	vmovupd	384(%rax), %zmm14
	vmovupd	448(%rax), %zmm15
	addq	%rbx, %rax
	vmovapd	%zmm0,   0(%rsi)
	vmovapd	%zmm1,  64(%rsi)
	vmovapd	%zmm2, 128(%rsi)
	vmovapd	%zmm3, 192(%rsi)
	vmovapd	%zmm4, 256(%rsi)
	vmovapd	%zmm5, 320(%rsi)
	vmovapd	%zmm6, 384(%rsi)
	vmovapd	%zmm7, 448(%rsi)
	vmovapd	%zmm8, 512(%rsi)
	vmovapd	%zmm9, 576(%rsi)
	vmovapd	%zmm10, 640(%rsi)
	vmovapd	%zmm11, 704(%rsi)
	vmovapd	%zmm12, 768(%rsi)
	vmovapd	%zmm13, 832(%rsi)
	vmovapd	%zmm14, 896(%rsi)
	vmovapd	%zmm15, 960(%rsi)
	addq	$1024, %rsi
	decq	%rcx
	jnz	.Lpack64_2

.Lpack64_tail1:
	testq	$1, %r14
	jz	.Lpack64_done
	vmovupd	  0(%rax), %zmm0
	vmovupd	 64(%rax), %zmm1
	vmovupd	128(%rax), %zmm2
	vmovupd	192(%rax), %zmm3
	vmovupd	256(%rax), %zmm4
	vmovupd	320(%rax), %zmm5
	vmovupd	384(%rax), %zmm6
	vmovupd	448(%rax), %zmm7
	vmovapd	%zmm0,   0(%rsi)
	vmovapd	%zmm1,  64(%rsi)
	vmovapd	%zmm2, 128(%rsi)
	vmovapd	%zmm3, 192(%rsi)
	vmovapd	%zmm4, 256(%rsi)
	vmovapd	%zmm5, 320(%rsi)
	vmovapd	%zmm6, 384(%rsi)
	vmovapd	%zmm7, 448(%rsi)
.Lpack64_done:

	movq	L_JC(%rbp), %rax
	movq	L_C(%rbp), %rdi
	leaq	(%rdi,%rax,8), %rdi
	movq	L_KC(%rbp), %rax
	movq	L_A(%rbp), %r15
	leaq	(%r15,%rax,8), %r15
	movq	L_NI(%rbp), %r13
	cmpq	$3, %r13
	jl	.Lic64_check2

	/* Hoist kc==0 vs kc>0 out of the 3x64 ic loop */
	cmpq	$0, L_KC(%rbp)
	jne	.Lic64_m3_add

.p2align 4
.Lic64_m3_beta:
	ZERO_24
	movq	%r15, %r8
	leaq	(%r8,%r12), %r9
	leaq	(%r9,%r12), %r10
	movq	%rsp, %rsi
	movq	%r14, %rcx
	shrq	$3, %rcx
	jz	.Lk64_m3b_tail

.p2align 6
.Lk64_m3b_u8:
	K64_M3_STEP    0,  0,  512, 1
	K64_M3_STEP  512,  8, 1024, 0
	K64_M3_STEP 1024, 16, 1536, 0
	K64_M3_STEP 1536, 24, 2048, 0
	K64_M3_STEP 2048, 32, 2560, 0
	K64_M3_STEP 2560, 40, 3072, 0
	K64_M3_STEP 3072, 48, 3584, 0
	K64_M3_STEP 3584, 56,   -1, 0
	addq	$64, %r8
	addq	$64, %r9
	addq	$64, %r10
	addq	$4096, %rsi
	decq	%rcx
	jnz	.Lk64_m3b_u8

.Lk64_m3b_tail:
	movq	%r14, %rcx
	andl	$7, %ecx
	jz	.Lk64_m3b_epi
.p2align 4
.Lk64_m3b_u1:
	K64_M3_STEP 0, 0, -1, 1
	addq	$8, %r8
	addq	$8, %r9
	addq	$8, %r10
	addq	$512, %rsi
	decl	%ecx
	jnz	.Lk64_m3b_u1

.Lk64_m3b_epi:
	vbroadcastsd	L_ALPHA(%rbp), %zmm4
	vbroadcastsd	L_BETA(%rbp), %zmm5
	EPI64_ROW %zmm8,  %zmm9,  %zmm10, %zmm11, %zmm12, %zmm13, %zmm14, %zmm15, 1
	EPI64_ROW %zmm16, %zmm17, %zmm18, %zmm19, %zmm20, %zmm21, %zmm22, %zmm23, 1
	EPI64_ROW %zmm24, %zmm25, %zmm26, %zmm27, %zmm28, %zmm29, %zmm30, %zmm31, 1
	addq	L_STR_3A(%rbp), %r15
	subq	$3, %r13
	cmpq	$3, %r13
	jge	.Lic64_m3_beta
	jmp	.Lic64_check2

.p2align 4
.Lic64_m3_add:
	ZERO_24
	movq	%r15, %r8
	leaq	(%r8,%r12), %r9
	leaq	(%r9,%r12), %r10
	movq	%rsp, %rsi
	movq	%r14, %rcx
	shrq	$3, %rcx
	jz	.Lk64_m3a_tail

.p2align 6
.Lk64_m3a_u8:
	K64_M3_STEP    0,  0,  512, 1
	K64_M3_STEP  512,  8, 1024, 0
	K64_M3_STEP 1024, 16, 1536, 0
	K64_M3_STEP 1536, 24, 2048, 0
	K64_M3_STEP 2048, 32, 2560, 0
	K64_M3_STEP 2560, 40, 3072, 0
	K64_M3_STEP 3072, 48, 3584, 0
	K64_M3_STEP 3584, 56,   -1, 0
	addq	$64, %r8
	addq	$64, %r9
	addq	$64, %r10
	addq	$4096, %rsi
	decq	%rcx
	jnz	.Lk64_m3a_u8

.Lk64_m3a_tail:
	movq	%r14, %rcx
	andl	$7, %ecx
	jz	.Lk64_m3a_epi
.p2align 4
.Lk64_m3a_u1:
	K64_M3_STEP 0, 0, -1, 1
	addq	$8, %r8
	addq	$8, %r9
	addq	$8, %r10
	addq	$512, %rsi
	decl	%ecx
	jnz	.Lk64_m3a_u1

.Lk64_m3a_epi:
	vbroadcastsd	L_ALPHA(%rbp), %zmm4
	EPI64_ROW %zmm8,  %zmm9,  %zmm10, %zmm11, %zmm12, %zmm13, %zmm14, %zmm15, 0
	EPI64_ROW %zmm16, %zmm17, %zmm18, %zmm19, %zmm20, %zmm21, %zmm22, %zmm23, 0
	EPI64_ROW %zmm24, %zmm25, %zmm26, %zmm27, %zmm28, %zmm29, %zmm30, %zmm31, 0
	addq	L_STR_3A(%rbp), %r15
	subq	$3, %r13
	cmpq	$3, %r13
	jge	.Lic64_m3_add

.Lic64_check2:
	cmpq	$2, %r13
	jl	.Lic64_check1

	/* 2 x 64 micro-kernel (unrolled 4x) */
	vxorpd	%zmm8,  %zmm8,  %zmm8
	vxorpd	%zmm9,  %zmm9,  %zmm9
	vxorpd	%zmm10, %zmm10, %zmm10
	vxorpd	%zmm11, %zmm11, %zmm11
	vxorpd	%zmm12, %zmm12, %zmm12
	vxorpd	%zmm13, %zmm13, %zmm13
	vxorpd	%zmm14, %zmm14, %zmm14
	vxorpd	%zmm15, %zmm15, %zmm15
	vxorpd	%zmm16, %zmm16, %zmm16
	vxorpd	%zmm17, %zmm17, %zmm17
	vxorpd	%zmm18, %zmm18, %zmm18
	vxorpd	%zmm19, %zmm19, %zmm19
	vxorpd	%zmm20, %zmm20, %zmm20
	vxorpd	%zmm21, %zmm21, %zmm21
	vxorpd	%zmm22, %zmm22, %zmm22
	vxorpd	%zmm23, %zmm23, %zmm23

	movq	%r15, %r8
	leaq	(%r8,%r12), %r9
	movq	%rsp, %rsi
	movq	%r14, %rcx
	shrq	$2, %rcx
	jz	.Lk64_m2_tail
.p2align 4
.Lk64_m2_u4:
	K64_M2_STEP    0,  0
	K64_M2_STEP  512,  8
	K64_M2_STEP 1024, 16
	K64_M2_STEP 1536, 24
	addq	$32, %r8
	addq	$32, %r9
	addq	$2048, %rsi
	decq	%rcx
	jnz	.Lk64_m2_u4
.Lk64_m2_tail:
	movq	%r14, %rcx
	andl	$3, %ecx
	jz	.Lk64_m2_epi
.Lk64_m2_u1:
	K64_M2_STEP 0, 0
	addq	$8, %r8
	addq	$8, %r9
	addq	$512, %rsi
	decl	%ecx
	jnz	.Lk64_m2_u1
.Lk64_m2_epi:
	vbroadcastsd	L_ALPHA(%rbp), %zmm4
	cmpq	$0, L_KC(%rbp)
	jne	1f
	vbroadcastsd	L_BETA(%rbp), %zmm5
	EPI64_ROW %zmm8,  %zmm9,  %zmm10, %zmm11, %zmm12, %zmm13, %zmm14, %zmm15, 1
	EPI64_ROW %zmm16, %zmm17, %zmm18, %zmm19, %zmm20, %zmm21, %zmm22, %zmm23, 1
	jmp	2f
1:
	EPI64_ROW %zmm8,  %zmm9,  %zmm10, %zmm11, %zmm12, %zmm13, %zmm14, %zmm15, 0
	EPI64_ROW %zmm16, %zmm17, %zmm18, %zmm19, %zmm20, %zmm21, %zmm22, %zmm23, 0
2:
	leaq	(%r15,%r12,2), %r15
	subq	$2, %r13

.Lic64_check1:
	testq	%r13, %r13
	jz	.Lp64_jc_next

	/* 1 x 64 micro-kernel */
	vxorpd	%zmm8,  %zmm8,  %zmm8
	vxorpd	%zmm9,  %zmm9,  %zmm9
	vxorpd	%zmm10, %zmm10, %zmm10
	vxorpd	%zmm11, %zmm11, %zmm11
	vxorpd	%zmm12, %zmm12, %zmm12
	vxorpd	%zmm13, %zmm13, %zmm13
	vxorpd	%zmm14, %zmm14, %zmm14
	vxorpd	%zmm15, %zmm15, %zmm15
	movq	%r15, %r8
	movq	%rsp, %rsi
	movq	%r14, %rcx
.Lk64_m1_u1:
	vmovapd	  0(%rsi), %zmm0
	vmovapd	 64(%rsi), %zmm1
	vmovapd	128(%rsi), %zmm2
	vmovapd	192(%rsi), %zmm3
	vbroadcastsd	0(%r8), %zmm5
	vfmadd231pd	%zmm0, %zmm5, %zmm8
	vfmadd231pd	%zmm1, %zmm5, %zmm9
	vfmadd231pd	%zmm2, %zmm5, %zmm10
	vfmadd231pd	%zmm3, %zmm5, %zmm11
	vmovapd	256(%rsi), %zmm0
	vmovapd	320(%rsi), %zmm1
	vmovapd	384(%rsi), %zmm2
	vmovapd	448(%rsi), %zmm3
	vfmadd231pd	%zmm0, %zmm5, %zmm12
	vfmadd231pd	%zmm1, %zmm5, %zmm13
	vfmadd231pd	%zmm2, %zmm5, %zmm14
	vfmadd231pd	%zmm3, %zmm5, %zmm15
	addq	$8, %r8
	addq	$512, %rsi
	decq	%rcx
	jnz	.Lk64_m1_u1
	vbroadcastsd	L_ALPHA(%rbp), %zmm4
	cmpq	$0, L_KC(%rbp)
	jne	1f
	vbroadcastsd	L_BETA(%rbp), %zmm5
	EPI64_ROW %zmm8, %zmm9, %zmm10, %zmm11, %zmm12, %zmm13, %zmm14, %zmm15, 1
	jmp	.Lp64_jc_next
1:
	EPI64_ROW %zmm8, %zmm9, %zmm10, %zmm11, %zmm12, %zmm13, %zmm14, %zmm15, 0

.Lp64_jc_next:
	addq	$64, L_JC(%rbp)
	movq	L_JC(%rbp), %rax
	cmpq	L_JC_START(%rbp), %rax
	jl	.Lp64_jc_loop

	addq	$64, L_KC(%rbp)
	movq	L_KC(%rbp), %rax
	cmpq	L_NK(%rbp), %rax
	jl	.Lp64_kc_loop

	movq	L_JC_START(%rbp), %rax
	cmpq	L_NJ(%rbp), %rax
	jge	.Lall_done

.Lskip_p64:
	/* Fallback: Packed-B 6x32 (KC=128) + masked tails for [L_JC_START, nj) */
	xorq	%rax, %rax
	movq	%rax, L_KC(%rbp)

.p2align 4
.Lkc_loop:
	movq	L_NK(%rbp), %r14
	subq	L_KC(%rbp), %r14
	cmpq	$KC, %r14
	jle	1f
	movq	$KC, %r14
1:
	movq	L_JC_START(%rbp), %rax
	movq	%rax, L_JC(%rbp)

.p2align 4
.Ljc_loop:
	movq	L_NJ(%rbp), %rax
	subq	L_JC(%rbp), %rax
	movq	%rax, L_JREM(%rbp)
	cmpq	$32, %rax
	jl	.Ljc_tail

	movq	L_KC(%rbp), %rax
	imulq	%rbx, %rax
	movq	L_JC(%rbp), %rcx
	leaq	(%rax,%rcx,8), %rax
	addq	L_B(%rbp), %rax
	movq	%rsp, %rsi
	movq	%r14, %rcx
.Lpack32:
	vmovupd	  0(%rax), %zmm0
	vmovupd	 64(%rax), %zmm1
	vmovupd	128(%rax), %zmm2
	vmovupd	192(%rax), %zmm3
	addq	%rbx, %rax
	vmovapd	%zmm0,   0(%rsi)
	vmovapd	%zmm1,  64(%rsi)
	vmovapd	%zmm2, 128(%rsi)
	vmovapd	%zmm3, 192(%rsi)
	addq	$256, %rsi
	decq	%rcx
	jnz	.Lpack32

	movq	L_JC(%rbp), %rax
	movq	L_C(%rbp), %rdi
	leaq	(%rdi,%rax,8), %rdi
	movq	L_KC(%rbp), %rax
	movq	L_A(%rbp), %r15
	leaq	(%r15,%rax,8), %r15
	movq	L_NI(%rbp), %r13
	cmpq	$6, %r13
	jl	.Lic32_check2

.p2align 4
.Lic32_m6:
	ZERO_24
	movq	%r15, %r8
	leaq	(%r8,%r12), %r9
	leaq	(%r9,%r12), %r10
	leaq	(%r10,%r12), %r11
	leaq	(%r11,%r12), %rax
	leaq	(%rax,%r12), %rdx
	movq	%rsp, %rsi
	movq	%r14, %rcx
	shrq	$2, %rcx
	jz	.Lk32_m6_tail
.p2align 4
.Lk32_m6_u4:
	K32_M6_STEP   0,  0
	K32_M6_STEP 256,  8
	K32_M6_STEP 512, 16
	K32_M6_STEP 768, 24
	addq	$32, %r8
	addq	$32, %r9
	addq	$32, %r10
	addq	$32, %r11
	addq	$32, %rax
	addq	$32, %rdx
	addq	$1024, %rsi
	decq	%rcx
	jnz	.Lk32_m6_u4
.Lk32_m6_tail:
	movq	%r14, %rcx
	andl	$3, %ecx
	jz	.Lk32_m6_epi
.Lk32_m6_u1:
	K32_M6_STEP 0, 0
	addq	$8, %r8
	addq	$8, %r9
	addq	$8, %r10
	addq	$8, %r11
	addq	$8, %rax
	addq	$8, %rdx
	addq	$256, %rsi
	decl	%ecx
	jnz	.Lk32_m6_u1
.Lk32_m6_epi:
	vbroadcastsd	L_ALPHA(%rbp), %zmm4
	cmpq	$0, L_KC(%rbp)
	jne	1f
	vbroadcastsd	L_BETA(%rbp), %zmm5
	EPI32_ROW %zmm8,  %zmm9,  %zmm10, %zmm11, 1
	EPI32_ROW %zmm12, %zmm13, %zmm14, %zmm15, 1
	EPI32_ROW %zmm16, %zmm17, %zmm18, %zmm19, 1
	EPI32_ROW %zmm20, %zmm21, %zmm22, %zmm23, 1
	EPI32_ROW %zmm24, %zmm25, %zmm26, %zmm27, 1
	EPI32_ROW %zmm28, %zmm29, %zmm30, %zmm31, 1
	jmp	2f
1:
	EPI32_ROW %zmm8,  %zmm9,  %zmm10, %zmm11, 0
	EPI32_ROW %zmm12, %zmm13, %zmm14, %zmm15, 0
	EPI32_ROW %zmm16, %zmm17, %zmm18, %zmm19, 0
	EPI32_ROW %zmm20, %zmm21, %zmm22, %zmm23, 0
	EPI32_ROW %zmm24, %zmm25, %zmm26, %zmm27, 0
	EPI32_ROW %zmm28, %zmm29, %zmm30, %zmm31, 0
2:
	addq	L_STR_3A(%rbp), %r15
	addq	L_STR_3A(%rbp), %r15
	subq	$6, %r13
	cmpq	$6, %r13
	jge	.Lic32_m6

.Lic32_check2:
	testq	%r13, %r13
	jz	.Ljc_next_32
.Lic32_m1:
	vxorpd	%zmm8,  %zmm8,  %zmm8
	vxorpd	%zmm9,  %zmm9,  %zmm9
	vxorpd	%zmm10, %zmm10, %zmm10
	vxorpd	%zmm11, %zmm11, %zmm11
	movq	%r15, %r8
	movq	%rsp, %rsi
	movq	%r14, %rcx
.Lk32_m1_u1:
	vmovapd	  0(%rsi), %zmm0
	vmovapd	 64(%rsi), %zmm1
	vmovapd	128(%rsi), %zmm2
	vmovapd	192(%rsi), %zmm3
	vbroadcastsd	0(%r8), %zmm4
	vfmadd231pd	%zmm0, %zmm4, %zmm8
	vfmadd231pd	%zmm1, %zmm4, %zmm9
	vfmadd231pd	%zmm2, %zmm4, %zmm10
	vfmadd231pd	%zmm3, %zmm4, %zmm11
	addq	$8, %r8
	addq	$256, %rsi
	decq	%rcx
	jnz	.Lk32_m1_u1
	vbroadcastsd	L_ALPHA(%rbp), %zmm4
	cmpq	$0, L_KC(%rbp)
	jne	1f
	vbroadcastsd	L_BETA(%rbp), %zmm5
	EPI32_ROW %zmm8, %zmm9, %zmm10, %zmm11, 1
	jmp	2f
1:
	EPI32_ROW %zmm8, %zmm9, %zmm10, %zmm11, 0
2:
	addq	%r12, %r15
	decq	%r13
	jnz	.Lic32_m1

.Ljc_next_32:
	addq	$32, L_JC(%rbp)
	movq	L_JC(%rbp), %rax
	cmpq	L_NJ(%rbp), %rax
	jl	.Ljc_loop
	jmp	.Lkc_next

.Ljc_tail:
	movl	L_JREM(%rbp), %ecx
	movl	$1, %eax
	shll	%cl, %eax
	decl	%eax
	kmovb	%eax, %k1
	shrl	$8, %eax
	kmovb	%eax, %k2
	shrl	$8, %eax
	kmovb	%eax, %k3
	shrl	$8, %eax
	kmovb	%eax, %k4

	movq	L_KC(%rbp), %rax
	imulq	%rbx, %rax
	movq	L_JC(%rbp), %rcx
	leaq	(%rax,%rcx,8), %rax
	addq	L_B(%rbp), %rax
	movq	%rsp, %rsi
	movq	L_JREM(%rbp), %rdx
	cmpq	$16, %rdx
	jg	.Ltail_32
	cmpq	$8, %rdx
	jg	.Ltail_16
	jmp	.Ltail_8

.Ltail_32:
	movq	%r14, %rcx
.Lpack32m:
	vmovupd	  0(%rax), %zmm0{%k1}{z}
	vmovupd	 64(%rax), %zmm1{%k2}{z}
	vmovupd	128(%rax), %zmm2{%k3}{z}
	vmovupd	192(%rax), %zmm3{%k4}{z}
	vmovapd	%zmm0,   0(%rsi)
	vmovapd	%zmm1,  64(%rsi)
	vmovapd	%zmm2, 128(%rsi)
	vmovapd	%zmm3, 192(%rsi)
	addq	%rbx, %rax
	addq	$256, %rsi
	decq	%rcx
	jnz	.Lpack32m
	movq	L_JC(%rbp), %rax
	movq	L_C(%rbp), %rdi
	leaq	(%rdi,%rax,8), %rdi
	movq	L_KC(%rbp), %rax
	movq	L_A(%rbp), %r15
	leaq	(%r15,%rax,8), %r15
	movq	L_NI(%rbp), %r13
.Lic32m:
	vxorpd	%zmm8,  %zmm8,  %zmm8
	vxorpd	%zmm9,  %zmm9,  %zmm9
	vxorpd	%zmm10, %zmm10, %zmm10
	vxorpd	%zmm11, %zmm11, %zmm11
	movq	%r15, %r8
	movq	%rsp, %rsi
	movq	%r14, %rcx
.Lk32m:
	vmovapd	  0(%rsi), %zmm0
	vmovapd	 64(%rsi), %zmm1
	vmovapd	128(%rsi), %zmm2
	vmovapd	192(%rsi), %zmm3
	vbroadcastsd	0(%r8), %zmm4
	vfmadd231pd	%zmm0, %zmm4, %zmm8
	vfmadd231pd	%zmm1, %zmm4, %zmm9
	vfmadd231pd	%zmm2, %zmm4, %zmm10
	vfmadd231pd	%zmm3, %zmm4, %zmm11
	addq	$8, %r8
	addq	$256, %rsi
	decq	%rcx
	jnz	.Lk32m
	vbroadcastsd	L_ALPHA(%rbp), %zmm4
	vmovupd	  0(%rdi), %zmm0{%k1}{z}
	vmovupd	 64(%rdi), %zmm1{%k2}{z}
	vmovupd	128(%rdi), %zmm2{%k3}{z}
	vmovupd	192(%rdi), %zmm3{%k4}{z}
	cmpq	$0, L_KC(%rbp)
	jne	1f
	vbroadcastsd	L_BETA(%rbp), %zmm5
	vmulpd	%zmm5, %zmm0, %zmm0
	vmulpd	%zmm5, %zmm1, %zmm1
	vmulpd	%zmm5, %zmm2, %zmm2
	vmulpd	%zmm5, %zmm3, %zmm3
1:	vfmadd231pd	%zmm4, %zmm8,  %zmm0
	vfmadd231pd	%zmm4, %zmm9,  %zmm1
	vfmadd231pd	%zmm4, %zmm10, %zmm2
	vfmadd231pd	%zmm4, %zmm11, %zmm3
	vmovupd	%zmm0,   0(%rdi){%k1}
	vmovupd	%zmm1,  64(%rdi){%k2}
	vmovupd	%zmm2, 128(%rdi){%k3}
	vmovupd	%zmm3, 192(%rdi){%k4}
	addq	%rbx, %rdi
	addq	%r12, %r15
	decq	%r13
	jnz	.Lic32m
	jmp	.Lkc_next

.Ltail_16:
	movq	%r14, %rcx
.Lpack16m:
	vmovupd	 0(%rax), %zmm0{%k1}{z}
	vmovupd	64(%rax), %zmm1{%k2}{z}
	vmovapd	%zmm0,  0(%rsi)
	vmovapd	%zmm1, 64(%rsi)
	addq	%rbx, %rax
	addq	$128, %rsi
	decq	%rcx
	jnz	.Lpack16m
	movq	L_JC(%rbp), %rax
	movq	L_C(%rbp), %rdi
	leaq	(%rdi,%rax,8), %rdi
	movq	L_KC(%rbp), %rax
	movq	L_A(%rbp), %r15
	leaq	(%r15,%rax,8), %r15
	movq	L_NI(%rbp), %r13
.Lic16m:
	vxorpd	%zmm8, %zmm8, %zmm8
	vxorpd	%zmm9, %zmm9, %zmm9
	movq	%r15, %r8
	movq	%rsp, %rsi
	movq	%r14, %rcx
.Lk16m:
	vmovapd	 0(%rsi), %zmm0
	vmovapd	64(%rsi), %zmm1
	vbroadcastsd	0(%r8), %zmm4
	vfmadd231pd	%zmm0, %zmm4, %zmm8
	vfmadd231pd	%zmm1, %zmm4, %zmm9
	addq	$8, %r8
	addq	$128, %rsi
	decq	%rcx
	jnz	.Lk16m
	vbroadcastsd	L_ALPHA(%rbp), %zmm4
	vmovupd	 0(%rdi), %zmm0{%k1}{z}
	vmovupd	64(%rdi), %zmm1{%k2}{z}
	cmpq	$0, L_KC(%rbp)
	jne	1f
	vbroadcastsd	L_BETA(%rbp), %zmm5
	vmulpd	%zmm5, %zmm0, %zmm0
	vmulpd	%zmm5, %zmm1, %zmm1
1:	vfmadd231pd	%zmm4, %zmm8, %zmm0
	vfmadd231pd	%zmm4, %zmm9, %zmm1
	vmovupd	%zmm0,  0(%rdi){%k1}
	vmovupd	%zmm1, 64(%rdi){%k2}
	addq	%rbx, %rdi
	addq	%r12, %r15
	decq	%r13
	jnz	.Lic16m
	jmp	.Lkc_next

.Ltail_8:
	movq	%r14, %rcx
.Lpack8m:
	vmovupd	0(%rax), %zmm0{%k1}{z}
	vmovapd	%zmm0, 0(%rsi)
	addq	%rbx, %rax
	addq	$64, %rsi
	decq	%rcx
	jnz	.Lpack8m
	movq	L_JC(%rbp), %rax
	movq	L_C(%rbp), %rdi
	leaq	(%rdi,%rax,8), %rdi
	movq	L_KC(%rbp), %rax
	movq	L_A(%rbp), %r15
	leaq	(%r15,%rax,8), %r15
	movq	L_NI(%rbp), %r13
.Lic8m:
	vxorpd	%zmm8, %zmm8, %zmm8
	movq	%r15, %r8
	movq	%rsp, %rsi
	movq	%r14, %rcx
.Lk8m:
	vmovapd	0(%rsi), %zmm0
	vbroadcastsd	0(%r8), %zmm4
	vfmadd231pd	%zmm0, %zmm4, %zmm8
	addq	$8, %r8
	addq	$64, %rsi
	decq	%rcx
	jnz	.Lk8m
	vbroadcastsd	L_ALPHA(%rbp), %zmm4
	vmovupd	0(%rdi), %zmm0{%k1}{z}
	cmpq	$0, L_KC(%rbp)
	jne	1f
	vbroadcastsd	L_BETA(%rbp), %zmm5
	vmulpd	%zmm5, %zmm0, %zmm0
1:	vfmadd231pd	%zmm4, %zmm8, %zmm0
	vmovupd	%zmm0, 0(%rdi){%k1}
	addq	%rbx, %rdi
	addq	%r12, %r15
	decq	%r13
	jnz	.Lic8m

.Lkc_next:
	addq	$KC, L_KC(%rbp)
	movq	L_KC(%rbp), %rax
	cmpq	L_NK(%rbp), %rax
	jl	.Lkc_loop

.Lall_done:
	vzeroupper
	leaq	-40(%rbp), %rsp
	popq	%r15
	popq	%r14
	popq	%r13
	popq	%r12
	popq	%rbx
	popq	%rbp
	ret

.p2align 4
.Lscale_c_only:
	movq	%rcx, %r10
	vbroadcastsd	%xmm1, %zmm1
	movq	%rsi, %r8
	shrq	$3, %r8
	leaq	(,%rsi,8), %r9
	movl	%esi, %ecx
	andl	$7, %ecx
	movl	$1, %eax
	shll	%cl, %eax
	decl	%eax
	kmovb	%eax, %k1
	testl	%ecx, %ecx
	setnz	%al
	movzbl	%al, %r11d
.p2align 4
.Lsc_row:
	movq	%r10, %rdx
	movq	%r8, %rcx
	testq	%rcx, %rcx
	jz	.Lsc_tail
.Lsc_vec:
	vmovupd	(%rdx), %zmm0
	vmulpd	%zmm1, %zmm0, %zmm0
	vmovupd	%zmm0, (%rdx)
	addq	$64, %rdx
	decq	%rcx
	jnz	.Lsc_vec
.Lsc_tail:
	testl	%r11d, %r11d
	jz	.Lsc_next
	vmovupd	(%rdx), %zmm0{%k1}{z}
	vmulpd	%zmm1, %zmm0, %zmm0
	vmovupd	%zmm0, (%rdx){%k1}
.Lsc_next:
	addq	%r9, %r10
	decq	%rdi
	jnz	.Lsc_row
	vzeroupper
.Lret_fast:
	ret
	.size kernel_gemm, .-kernel_gemm
	.section .note.GNU-stack,"",@progbits
