; ModuleID = '<stdin>'
source_filename = "kernel_gemm_step10.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

%struct.gemm_ctx = type { ptr, i64, ptr, i64, ptr, i64, double, double, i64 }

; Function Attrs: mustprogress nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare <8 x double> @llvm.fma.v8f64(<8 x double>, <8 x double>, <8 x double>) #0

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: read)
declare <8 x double> @llvm.masked.load.v8f64.p0(ptr nocapture, i32 immarg, <8 x i1>, <8 x double>) #1

; Function Attrs: mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: write)
declare void @llvm.masked.store.v8f64.p0(<8 x double>, ptr nocapture, i32 immarg, <8 x i1>) #2

; Function Attrs: noinline nounwind uwtable
define internal fastcc void @micro_4x32(ptr noundef %ctx) unnamed_addr #3 {
entry:
  %ctx_i = ptrtoint ptr %ctx to i64
  tail call void asm sideeffect "movq 16($0), %rax\0A\09movq 24($0), %r11\0A\09leaq (%rax,%r11), %rcx\0A\09leaq (%rcx,%r11), %rdx\0A\09leaq (%rdx,%r11), %rsi\0A\09movq 32($0), %r10\0A\09movq 40($0), %r11\0A\09vxorpd %zmm16, %zmm16, %zmm16\0A\09vxorpd %zmm17, %zmm17, %zmm17\0A\09vxorpd %zmm18, %zmm18, %zmm18\0A\09vxorpd %zmm19, %zmm19, %zmm19\0A\09vxorpd %zmm20, %zmm20, %zmm20\0A\09vxorpd %zmm21, %zmm21, %zmm21\0A\09vxorpd %zmm22, %zmm22, %zmm22\0A\09vxorpd %zmm23, %zmm23, %zmm23\0A\09vxorpd %zmm24, %zmm24, %zmm24\0A\09vxorpd %zmm25, %zmm25, %zmm25\0A\09vxorpd %zmm26, %zmm26, %zmm26\0A\09vxorpd %zmm27, %zmm27, %zmm27\0A\09vxorpd %zmm28, %zmm28, %zmm28\0A\09vxorpd %zmm29, %zmm29, %zmm29\0A\09vxorpd %zmm30, %zmm30, %zmm30\0A\09vxorpd %zmm31, %zmm31, %zmm31\0A\09shrq $$3, %r11\0A\09jz 2f\0A\09.p2align 6\0A1:\0A\09vmovapd 0(%r10), %zmm0\0A\09vmovapd 64(%r10), %zmm1\0A\09vmovapd 128(%r10), %zmm2\0A\09vmovapd 192(%r10), %zmm3\0A\09vbroadcastsd 0(%rax), %zmm8\0A\09vbroadcastsd 0(%rcx), %zmm9\0A\09vbroadcastsd 0(%rdx), %zmm10\0A\09vbroadcastsd 0(%rsi), %zmm11\0A\09vfmadd231pd %zmm8, %zmm0, %zmm16\0A\09vfmadd231pd %zmm8, %zmm1, %zmm17\0A\09vfmadd231pd %zmm8, %zmm2, %zmm18\0A\09vfmadd231pd %zmm8, %zmm3, %zmm19\0A\09vfmadd231pd %zmm9, %zmm0, %zmm20\0A\09vfmadd231pd %zmm9, %zmm1, %zmm21\0A\09vfmadd231pd %zmm9, %zmm2, %zmm22\0A\09vfmadd231pd %zmm9, %zmm3, %zmm23\0A\09vmovapd 256(%r10), %zmm4\0A\09vmovapd 320(%r10), %zmm5\0A\09vmovapd 384(%r10), %zmm6\0A\09vmovapd 448(%r10), %zmm7\0A\09vfmadd231pd %zmm10, %zmm0, %zmm24\0A\09vfmadd231pd %zmm10, %zmm1, %zmm25\0A\09vfmadd231pd %zmm10, %zmm2, %zmm26\0A\09vfmadd231pd %zmm10, %zmm3, %zmm27\0A\09vfmadd231pd %zmm11, %zmm0, %zmm28\0A\09vfmadd231pd %zmm11, %zmm1, %zmm29\0A\09vfmadd231pd %zmm11, %zmm2, %zmm30\0A\09vfmadd231pd %zmm11, %zmm3, %zmm31\0A\09vbroadcastsd 8(%rax), %zmm12\0A\09vbroadcastsd 8(%rcx), %zmm13\0A\09vbroadcastsd 8(%rdx), %zmm14\0A\09vbroadcastsd 8(%rsi), %zmm15\0A\09vfmadd231pd %zmm12, %zmm4, %zmm16\0A\09vfmadd231pd %zmm12, %zmm5, %zmm17\0A\09vfmadd231pd %zmm12, %zmm6, %zmm18\0A\09vfmadd231pd %zmm12, %zmm7, %zmm19\0A\09vfmadd231pd %zmm13, %zmm4, %zmm20\0A\09vfmadd231pd %zmm13, %zmm5, %zmm21\0A\09vfmadd231pd %zmm13, %zmm6, %zmm22\0A\09vfmadd231pd %zmm13, %zmm7, %zmm23\0A\09vmovapd 512(%r10), %zmm0\0A\09vmovapd 576(%r10), %zmm1\0A\09vmovapd 640(%r10), %zmm2\0A\09vmovapd 704(%r10), %zmm3\0A\09vfmadd231pd %zmm14, %zmm4, %zmm24\0A\09vfmadd231pd %zmm14, %zmm5, %zmm25\0A\09vfmadd231pd %zmm14, %zmm6, %zmm26\0A\09vfmadd231pd %zmm14, %zmm7, %zmm27\0A\09vfmadd231pd %zmm15, %zmm4, %zmm28\0A\09vfmadd231pd %zmm15, %zmm5, %zmm29\0A\09vfmadd231pd %zmm15, %zmm6, %zmm30\0A\09vfmadd231pd %zmm15, %zmm7, %zmm31\0A\09vbroadcastsd 16(%rax), %zmm8\0A\09vbroadcastsd 16(%rcx), %zmm9\0A\09vbroadcastsd 16(%rdx), %zmm10\0A\09vbroadcastsd 16(%rsi), %zmm11\0A\09vfmadd231pd %zmm8, %zmm0, %zmm16\0A\09vfmadd231pd %zmm8, %zmm1, %zmm17\0A\09vfmadd231pd %zmm8, %zmm2, %zmm18\0A\09vfmadd231pd %zmm8, %zmm3, %zmm19\0A\09vfmadd231pd %zmm9, %zmm0, %zmm20\0A\09vfmadd231pd %zmm9, %zmm1, %zmm21\0A\09vfmadd231pd %zmm9, %zmm2, %zmm22\0A\09vfmadd231pd %zmm9, %zmm3, %zmm23\0A\09vmovapd 768(%r10), %zmm4\0A\09vmovapd 832(%r10), %zmm5\0A\09vmovapd 896(%r10), %zmm6\0A\09vmovapd 960(%r10), %zmm7\0A\09vfmadd231pd %zmm10, %zmm0, %zmm24\0A\09vfmadd231pd %zmm10, %zmm1, %zmm25\0A\09vfmadd231pd %zmm10, %zmm2, %zmm26\0A\09vfmadd231pd %zmm10, %zmm3, %zmm27\0A\09vfmadd231pd %zmm11, %zmm0, %zmm28\0A\09vfmadd231pd %zmm11, %zmm1, %zmm29\0A\09vfmadd231pd %zmm11, %zmm2, %zmm30\0A\09vfmadd231pd %zmm11, %zmm3, %zmm31\0A\09vbroadcastsd 24(%rax), %zmm12\0A\09vbroadcastsd 24(%rcx), %zmm13\0A\09vbroadcastsd 24(%rdx), %zmm14\0A\09vbroadcastsd 24(%rsi), %zmm15\0A\09vfmadd231pd %zmm12, %zmm4, %zmm16\0A\09vfmadd231pd %zmm12, %zmm5, %zmm17\0A\09vfmadd231pd %zmm12, %zmm6, %zmm18\0A\09vfmadd231pd %zmm12, %zmm7, %zmm19\0A\09vfmadd231pd %zmm13, %zmm4, %zmm20\0A\09vfmadd231pd %zmm13, %zmm5, %zmm21\0A\09vfmadd231pd %zmm13, %zmm6, %zmm22\0A\09vfmadd231pd %zmm13, %zmm7, %zmm23\0A\09vmovapd 1024(%r10), %zmm0\0A\09vmovapd 1088(%r10), %zmm1\0A\09vmovapd 1152(%r10), %zmm2\0A\09vmovapd 1216(%r10), %zmm3\0A\09vfmadd231pd %zmm14, %zmm4, %zmm24\0A\09vfmadd231pd %zmm14, %zmm5, %zmm25\0A\09vfmadd231pd %zmm14, %zmm6, %zmm26\0A\09vfmadd231pd %zmm14, %zmm7, %zmm27\0A\09vfmadd231pd %zmm15, %zmm4, %zmm28\0A\09vfmadd231pd %zmm15, %zmm5, %zmm29\0A\09vfmadd231pd %zmm15, %zmm6, %zmm30\0A\09vfmadd231pd %zmm15, %zmm7, %zmm31\0A\09vbroadcastsd 32(%rax), %zmm8\0A\09vbroadcastsd 32(%rcx), %zmm9\0A\09vbroadcastsd 32(%rdx), %zmm10\0A\09vbroadcastsd 32(%rsi), %zmm11\0A\09vfmadd231pd %zmm8, %zmm0, %zmm16\0A\09vfmadd231pd %zmm8, %zmm1, %zmm17\0A\09vfmadd231pd %zmm8, %zmm2, %zmm18\0A\09vfmadd231pd %zmm8, %zmm3, %zmm19\0A\09vfmadd231pd %zmm9, %zmm0, %zmm20\0A\09vfmadd231pd %zmm9, %zmm1, %zmm21\0A\09vfmadd231pd %zmm9, %zmm2, %zmm22\0A\09vfmadd231pd %zmm9, %zmm3, %zmm23\0A\09vmovapd 1280(%r10), %zmm4\0A\09vmovapd 1344(%r10), %zmm5\0A\09vmovapd 1408(%r10), %zmm6\0A\09vmovapd 1472(%r10), %zmm7\0A\09vfmadd231pd %zmm10, %zmm0, %zmm24\0A\09vfmadd231pd %zmm10, %zmm1, %zmm25\0A\09vfmadd231pd %zmm10, %zmm2, %zmm26\0A\09vfmadd231pd %zmm10, %zmm3, %zmm27\0A\09vfmadd231pd %zmm11, %zmm0, %zmm28\0A\09vfmadd231pd %zmm11, %zmm1, %zmm29\0A\09vfmadd231pd %zmm11, %zmm2, %zmm30\0A\09vfmadd231pd %zmm11, %zmm3, %zmm31\0A\09vbroadcastsd 40(%rax), %zmm12\0A\09vbroadcastsd 40(%rcx), %zmm13\0A\09vbroadcastsd 40(%rdx), %zmm14\0A\09vbroadcastsd 40(%rsi), %zmm15\0A\09vfmadd231pd %zmm12, %zmm4, %zmm16\0A\09vfmadd231pd %zmm12, %zmm5, %zmm17\0A\09vfmadd231pd %zmm12, %zmm6, %zmm18\0A\09vfmadd231pd %zmm12, %zmm7, %zmm19\0A\09vfmadd231pd %zmm13, %zmm4, %zmm20\0A\09vfmadd231pd %zmm13, %zmm5, %zmm21\0A\09vfmadd231pd %zmm13, %zmm6, %zmm22\0A\09vfmadd231pd %zmm13, %zmm7, %zmm23\0A\09vmovapd 1536(%r10), %zmm0\0A\09vmovapd 1600(%r10), %zmm1\0A\09vmovapd 1664(%r10), %zmm2\0A\09vmovapd 1728(%r10), %zmm3\0A\09vfmadd231pd %zmm14, %zmm4, %zmm24\0A\09vfmadd231pd %zmm14, %zmm5, %zmm25\0A\09vfmadd231pd %zmm14, %zmm6, %zmm26\0A\09vfmadd231pd %zmm14, %zmm7, %zmm27\0A\09vfmadd231pd %zmm15, %zmm4, %zmm28\0A\09vfmadd231pd %zmm15, %zmm5, %zmm29\0A\09vfmadd231pd %zmm15, %zmm6, %zmm30\0A\09vfmadd231pd %zmm15, %zmm7, %zmm31\0A\09vbroadcastsd 48(%rax), %zmm8\0A\09vbroadcastsd 48(%rcx), %zmm9\0A\09vbroadcastsd 48(%rdx), %zmm10\0A\09vbroadcastsd 48(%rsi), %zmm11\0A\09vfmadd231pd %zmm8, %zmm0, %zmm16\0A\09vfmadd231pd %zmm8, %zmm1, %zmm17\0A\09vfmadd231pd %zmm8, %zmm2, %zmm18\0A\09vfmadd231pd %zmm8, %zmm3, %zmm19\0A\09vfmadd231pd %zmm9, %zmm0, %zmm20\0A\09vfmadd231pd %zmm9, %zmm1, %zmm21\0A\09vfmadd231pd %zmm9, %zmm2, %zmm22\0A\09vfmadd231pd %zmm9, %zmm3, %zmm23\0A\09vmovapd 1792(%r10), %zmm4\0A\09vmovapd 1856(%r10), %zmm5\0A\09vmovapd 1920(%r10), %zmm6\0A\09vmovapd 1984(%r10), %zmm7\0A\09vfmadd231pd %zmm10, %zmm0, %zmm24\0A\09vfmadd231pd %zmm10, %zmm1, %zmm25\0A\09vfmadd231pd %zmm10, %zmm2, %zmm26\0A\09vfmadd231pd %zmm10, %zmm3, %zmm27\0A\09vfmadd231pd %zmm11, %zmm0, %zmm28\0A\09vfmadd231pd %zmm11, %zmm1, %zmm29\0A\09vfmadd231pd %zmm11, %zmm2, %zmm30\0A\09vfmadd231pd %zmm11, %zmm3, %zmm31\0A\09vbroadcastsd 56(%rax), %zmm12\0A\09vbroadcastsd 56(%rcx), %zmm13\0A\09vbroadcastsd 56(%rdx), %zmm14\0A\09vbroadcastsd 56(%rsi), %zmm15\0A\09vfmadd231pd %zmm12, %zmm4, %zmm16\0A\09vfmadd231pd %zmm12, %zmm5, %zmm17\0A\09vfmadd231pd %zmm12, %zmm6, %zmm18\0A\09vfmadd231pd %zmm12, %zmm7, %zmm19\0A\09vfmadd231pd %zmm13, %zmm4, %zmm20\0A\09vfmadd231pd %zmm13, %zmm5, %zmm21\0A\09vfmadd231pd %zmm13, %zmm6, %zmm22\0A\09vfmadd231pd %zmm13, %zmm7, %zmm23\0A\09vfmadd231pd %zmm14, %zmm4, %zmm24\0A\09vfmadd231pd %zmm14, %zmm5, %zmm25\0A\09vfmadd231pd %zmm14, %zmm6, %zmm26\0A\09vfmadd231pd %zmm14, %zmm7, %zmm27\0A\09vfmadd231pd %zmm15, %zmm4, %zmm28\0A\09vfmadd231pd %zmm15, %zmm5, %zmm29\0A\09vfmadd231pd %zmm15, %zmm6, %zmm30\0A\09vfmadd231pd %zmm15, %zmm7, %zmm31\0A\09addq $$64, %rax\0A\09addq $$64, %rcx\0A\09addq $$64, %rdx\0A\09addq $$64, %rsi\0A\09addq $$2048, %r10\0A\09decq %r11\0A\09jnz 1b\0A2:\0A\09movq 40($0), %r11\0A\09andq $$7, %r11\0A\09jz 4f\0A\09.p2align 4\0A3:\0A\09vmovapd 0(%r10), %zmm0\0A\09vmovapd 64(%r10), %zmm1\0A\09vmovapd 128(%r10), %zmm2\0A\09vmovapd 192(%r10), %zmm3\0A\09vbroadcastsd 0(%rax), %zmm8\0A\09vbroadcastsd 0(%rcx), %zmm9\0A\09vbroadcastsd 0(%rdx), %zmm10\0A\09vbroadcastsd 0(%rsi), %zmm11\0A\09vfmadd231pd %zmm8, %zmm0, %zmm16\0A\09vfmadd231pd %zmm8, %zmm1, %zmm17\0A\09vfmadd231pd %zmm8, %zmm2, %zmm18\0A\09vfmadd231pd %zmm8, %zmm3, %zmm19\0A\09vfmadd231pd %zmm9, %zmm0, %zmm20\0A\09vfmadd231pd %zmm9, %zmm1, %zmm21\0A\09vfmadd231pd %zmm9, %zmm2, %zmm22\0A\09vfmadd231pd %zmm9, %zmm3, %zmm23\0A\09vfmadd231pd %zmm10, %zmm0, %zmm24\0A\09vfmadd231pd %zmm10, %zmm1, %zmm25\0A\09vfmadd231pd %zmm10, %zmm2, %zmm26\0A\09vfmadd231pd %zmm10, %zmm3, %zmm27\0A\09vfmadd231pd %zmm11, %zmm0, %zmm28\0A\09vfmadd231pd %zmm11, %zmm1, %zmm29\0A\09vfmadd231pd %zmm11, %zmm2, %zmm30\0A\09vfmadd231pd %zmm11, %zmm3, %zmm31\0A\09addq $$8, %rax\0A\09addq $$8, %rcx\0A\09addq $$8, %rdx\0A\09addq $$8, %rsi\0A\09addq $$256, %r10\0A\09decq %r11\0A\09jnz 3b\0A4:\0A\09movq 0($0), %rax\0A\09movq 8($0), %r11\0A\09vbroadcastsd 48($0), %zmm4\0A\09movq 64($0), %r10\0A\09testq %r10, %r10\0A\09jz 5f\0A\09cmpq $$1, %r10\0A\09je 6f\0A\09vbroadcastsd 56($0), %zmm5\0A\09vmovupd 0(%rax), %zmm0\0A\09vmovupd 64(%rax), %zmm1\0A\09vmovupd 128(%rax), %zmm2\0A\09vmovupd 192(%rax), %zmm3\0A\09vmulpd %zmm5, %zmm0, %zmm0\0A\09vmulpd %zmm5, %zmm1, %zmm1\0A\09vmulpd %zmm5, %zmm2, %zmm2\0A\09vmulpd %zmm5, %zmm3, %zmm3\0A\09vfmadd231pd %zmm4, %zmm16, %zmm0\0A\09vfmadd231pd %zmm4, %zmm17, %zmm1\0A\09vfmadd231pd %zmm4, %zmm18, %zmm2\0A\09vfmadd231pd %zmm4, %zmm19, %zmm3\0A\09vmovupd %zmm0, 0(%rax)\0A\09vmovupd %zmm1, 64(%rax)\0A\09vmovupd %zmm2, 128(%rax)\0A\09vmovupd %zmm3, 192(%rax)\0A\09addq %r11, %rax\0A\09vmovupd 0(%rax), %zmm0\0A\09vmovupd 64(%rax), %zmm1\0A\09vmovupd 128(%rax), %zmm2\0A\09vmovupd 192(%rax), %zmm3\0A\09vmulpd %zmm5, %zmm0, %zmm0\0A\09vmulpd %zmm5, %zmm1, %zmm1\0A\09vmulpd %zmm5, %zmm2, %zmm2\0A\09vmulpd %zmm5, %zmm3, %zmm3\0A\09vfmadd231pd %zmm4, %zmm20, %zmm0\0A\09vfmadd231pd %zmm4, %zmm21, %zmm1\0A\09vfmadd231pd %zmm4, %zmm22, %zmm2\0A\09vfmadd231pd %zmm4, %zmm23, %zmm3\0A\09vmovupd %zmm0, 0(%rax)\0A\09vmovupd %zmm1, 64(%rax)\0A\09vmovupd %zmm2, 128(%rax)\0A\09vmovupd %zmm3, 192(%rax)\0A\09addq %r11, %rax\0A\09vmovupd 0(%rax), %zmm0\0A\09vmovupd 64(%rax), %zmm1\0A\09vmovupd 128(%rax), %zmm2\0A\09vmovupd 192(%rax), %zmm3\0A\09vmulpd %zmm5, %zmm0, %zmm0\0A\09vmulpd %zmm5, %zmm1, %zmm1\0A\09vmulpd %zmm5, %zmm2, %zmm2\0A\09vmulpd %zmm5, %zmm3, %zmm3\0A\09vfmadd231pd %zmm4, %zmm24, %zmm0\0A\09vfmadd231pd %zmm4, %zmm25, %zmm1\0A\09vfmadd231pd %zmm4, %zmm26, %zmm2\0A\09vfmadd231pd %zmm4, %zmm27, %zmm3\0A\09vmovupd %zmm0, 0(%rax)\0A\09vmovupd %zmm1, 64(%rax)\0A\09vmovupd %zmm2, 128(%rax)\0A\09vmovupd %zmm3, 192(%rax)\0A\09addq %r11, %rax\0A\09vmovupd 0(%rax), %zmm0\0A\09vmovupd 64(%rax), %zmm1\0A\09vmovupd 128(%rax), %zmm2\0A\09vmovupd 192(%rax), %zmm3\0A\09vmulpd %zmm5, %zmm0, %zmm0\0A\09vmulpd %zmm5, %zmm1, %zmm1\0A\09vmulpd %zmm5, %zmm2, %zmm2\0A\09vmulpd %zmm5, %zmm3, %zmm3\0A\09vfmadd231pd %zmm4, %zmm28, %zmm0\0A\09vfmadd231pd %zmm4, %zmm29, %zmm1\0A\09vfmadd231pd %zmm4, %zmm30, %zmm2\0A\09vfmadd231pd %zmm4, %zmm31, %zmm3\0A\09vmovupd %zmm0, 0(%rax)\0A\09vmovupd %zmm1, 64(%rax)\0A\09vmovupd %zmm2, 128(%rax)\0A\09vmovupd %zmm3, 192(%rax)\0A\09jmp 7f\0A5:\0A\09vmulpd %zmm4, %zmm16, %zmm0\0A\09vmulpd %zmm4, %zmm17, %zmm1\0A\09vmulpd %zmm4, %zmm18, %zmm2\0A\09vmulpd %zmm4, %zmm19, %zmm3\0A\09vmovupd %zmm0, 0(%rax)\0A\09vmovupd %zmm1, 64(%rax)\0A\09vmovupd %zmm2, 128(%rax)\0A\09vmovupd %zmm3, 192(%rax)\0A\09addq %r11, %rax\0A\09vmulpd %zmm4, %zmm20, %zmm0\0A\09vmulpd %zmm4, %zmm21, %zmm1\0A\09vmulpd %zmm4, %zmm22, %zmm2\0A\09vmulpd %zmm4, %zmm23, %zmm3\0A\09vmovupd %zmm0, 0(%rax)\0A\09vmovupd %zmm1, 64(%rax)\0A\09vmovupd %zmm2, 128(%rax)\0A\09vmovupd %zmm3, 192(%rax)\0A\09addq %r11, %rax\0A\09vmulpd %zmm4, %zmm24, %zmm0\0A\09vmulpd %zmm4, %zmm25, %zmm1\0A\09vmulpd %zmm4, %zmm26, %zmm2\0A\09vmulpd %zmm4, %zmm27, %zmm3\0A\09vmovupd %zmm0, 0(%rax)\0A\09vmovupd %zmm1, 64(%rax)\0A\09vmovupd %zmm2, 128(%rax)\0A\09vmovupd %zmm3, 192(%rax)\0A\09addq %r11, %rax\0A\09vmulpd %zmm4, %zmm28, %zmm0\0A\09vmulpd %zmm4, %zmm29, %zmm1\0A\09vmulpd %zmm4, %zmm30, %zmm2\0A\09vmulpd %zmm4, %zmm31, %zmm3\0A\09vmovupd %zmm0, 0(%rax)\0A\09vmovupd %zmm1, 64(%rax)\0A\09vmovupd %zmm2, 128(%rax)\0A\09vmovupd %zmm3, 192(%rax)\0A\09jmp 7f\0A6:\0A\09vmovupd 0(%rax), %zmm0\0A\09vmovupd 64(%rax), %zmm1\0A\09vmovupd 128(%rax), %zmm2\0A\09vmovupd 192(%rax), %zmm3\0A\09vfmadd231pd %zmm4, %zmm16, %zmm0\0A\09vfmadd231pd %zmm4, %zmm17, %zmm1\0A\09vfmadd231pd %zmm4, %zmm18, %zmm2\0A\09vfmadd231pd %zmm4, %zmm19, %zmm3\0A\09vmovupd %zmm0, 0(%rax)\0A\09vmovupd %zmm1, 64(%rax)\0A\09vmovupd %zmm2, 128(%rax)\0A\09vmovupd %zmm3, 192(%rax)\0A\09addq %r11, %rax\0A\09vmovupd 0(%rax), %zmm0\0A\09vmovupd 64(%rax), %zmm1\0A\09vmovupd 128(%rax), %zmm2\0A\09vmovupd 192(%rax), %zmm3\0A\09vfmadd231pd %zmm4, %zmm20, %zmm0\0A\09vfmadd231pd %zmm4, %zmm21, %zmm1\0A\09vfmadd231pd %zmm4, %zmm22, %zmm2\0A\09vfmadd231pd %zmm4, %zmm23, %zmm3\0A\09vmovupd %zmm0, 0(%rax)\0A\09vmovupd %zmm1, 64(%rax)\0A\09vmovupd %zmm2, 128(%rax)\0A\09vmovupd %zmm3, 192(%rax)\0A\09addq %r11, %rax\0A\09vmovupd 0(%rax), %zmm0\0A\09vmovupd 64(%rax), %zmm1\0A\09vmovupd 128(%rax), %zmm2\0A\09vmovupd 192(%rax), %zmm3\0A\09vfmadd231pd %zmm4, %zmm24, %zmm0\0A\09vfmadd231pd %zmm4, %zmm25, %zmm1\0A\09vfmadd231pd %zmm4, %zmm26, %zmm2\0A\09vfmadd231pd %zmm4, %zmm27, %zmm3\0A\09vmovupd %zmm0, 0(%rax)\0A\09vmovupd %zmm1, 64(%rax)\0A\09vmovupd %zmm2, 128(%rax)\0A\09vmovupd %zmm3, 192(%rax)\0A\09addq %r11, %rax\0A\09vmovupd 0(%rax), %zmm0\0A\09vmovupd 64(%rax), %zmm1\0A\09vmovupd 128(%rax), %zmm2\0A\09vmovupd 192(%rax), %zmm3\0A\09vfmadd231pd %zmm4, %zmm28, %zmm0\0A\09vfmadd231pd %zmm4, %zmm29, %zmm1\0A\09vfmadd231pd %zmm4, %zmm30, %zmm2\0A\09vfmadd231pd %zmm4, %zmm31, %zmm3\0A\09vmovupd %zmm0, 0(%rax)\0A\09vmovupd %zmm1, 64(%rax)\0A\09vmovupd %zmm2, 128(%rax)\0A\09vmovupd %zmm3, 192(%rax)\0A7:", "r,~{rax},~{rcx},~{rdx},~{rsi},~{r8},~{r9},~{r10},~{r11},~{zmm0},~{zmm1},~{zmm2},~{zmm3},~{zmm4},~{zmm5},~{zmm6},~{zmm7},~{zmm8},~{zmm9},~{zmm10},~{zmm11},~{zmm12},~{zmm13},~{zmm14},~{zmm15},~{zmm16},~{zmm17},~{zmm18},~{zmm19},~{zmm20},~{zmm21},~{zmm22},~{zmm23},~{zmm24},~{zmm25},~{zmm26},~{zmm27},~{zmm28},~{zmm29},~{zmm30},~{zmm31},~{dirflag},~{fpsr},~{flags},~{memory}"(i64 %ctx_i) #4
  ret void
}

; Function Attrs: nounwind uwtable
define void @kernel_gemm(i32 noundef %ni, i32 noundef %nj, i32 noundef %nk, double noundef %alpha, double noundef %beta, ptr noalias noundef %C, ptr noalias noundef readonly %A, ptr noalias nocapture noundef readonly %B) local_unnamed_addr #4 {
entry:
  %pack_buf = alloca [4608 x double], align 64
  %tmp_c = alloca [128 x double], align 64
  %ctx = alloca %struct.gemm_ctx, align 8
  %bad_i = icmp slt i32 %ni, 1
  %bad_j = icmp slt i32 %nj, 1
  %bad_ij = or i1 %bad_i, %bad_j
  br i1 %bad_ij, label %ret, label %check_params

check_params:                                     ; preds = %entry
  %ni64 = zext nneg i32 %ni to i64
  %nj64 = zext nneg i32 %nj to i64
  %b_is_0 = fcmp oeq double %beta, 0.000000e+00
  %b_is_1 = fcmp oeq double %beta, 1.000000e+00
  %bm_tmp = select i1 %b_is_1, i64 1, i64 2
  %beta_mode = select i1 %b_is_0, i64 0, i64 %bm_tmp
  %bad_k = icmp slt i32 %nk, 1
  %a_is_0 = fcmp oeq double %alpha, 0.000000e+00
  %skip_ab = or i1 %bad_k, %a_is_0
  br i1 %skip_ab, label %only_beta, label %main_prep

only_beta:                                        ; preds = %check_params
  br i1 %b_is_1, label %ret, label %only_beta_work

only_beta_work:                                   ; preds = %only_beta
  %total = mul nuw nsw i64 %nj64, %ni64
  %bi = insertelement <8 x double> poison, double %beta, i64 0
  %bv = shufflevector <8 x double> %bi, <8 x double> poison, <8 x i32> zeroinitializer
  %do_vec.not992 = icmp ult i64 %total, 8
  br i1 %do_vec.not992, label %ob_tail_chk, label %ob_body.lr.ph

ob_body.lr.ph:                                    ; preds = %only_beta_work
  br i1 %b_is_0, label %ob_body.us, label %ob_body

ob_body.us:                                       ; preds = %ob_body.lr.ph, %ob_body.us
  %idx_p8994.us = phi i64 [ %idx_p8.us, %ob_body.us ], [ 8, %ob_body.lr.ph ]
  %idx993.us = phi i64 [ %idx_p8994.us, %ob_body.us ], [ 0, %ob_body.lr.ph ]
  %op.us = getelementptr inbounds double, ptr %C, i64 %idx993.us
  store <8 x double> zeroinitializer, ptr %op.us, align 8
  %idx_p8.us = add i64 %idx_p8994.us, 8
  %do_vec.not.us = icmp sgt i64 %idx_p8.us, %total
  br i1 %do_vec.not.us, label %ob_tail_chk, label %ob_body.us

ob_body:                                          ; preds = %ob_body.lr.ph, %ob_body
  %idx_p8994 = phi i64 [ %idx_p8, %ob_body ], [ 8, %ob_body.lr.ph ]
  %idx993 = phi i64 [ %idx_p8994, %ob_body ], [ 0, %ob_body.lr.ph ]
  %op = getelementptr inbounds double, ptr %C, i64 %idx993
  %ov = load <8 x double>, ptr %op, align 8
  %om = fmul <8 x double> %bv, %ov
  store <8 x double> %om, ptr %op, align 8
  %idx_p8 = add i64 %idx_p8994, 8
  %do_vec.not = icmp sgt i64 %idx_p8, %total
  br i1 %do_vec.not, label %ob_tail_chk, label %ob_body

ob_tail_chk:                                      ; preds = %ob_body, %ob_body.us, %only_beta_work
  %idx.lcssa = phi i64 [ 0, %only_beta_work ], [ %idx_p8994.us, %ob_body.us ], [ %idx_p8994, %ob_body ]
  %orem64 = sub i64 %total, %idx.lcssa
  %do_ot = icmp sgt i64 %orem64, 0
  br i1 %do_ot, label %ob_tail, label %ret

ob_tail:                                          ; preds = %ob_tail_chk
  %orem = trunc i64 %orem64 to i32
  %ins.i19 = insertelement <8 x i32> poison, i32 %orem, i64 0
  %splat.i20 = shufflevector <8 x i32> %ins.i19, <8 x i32> poison, <8 x i32> zeroinitializer
  %m.i21 = icmp sgt <8 x i32> %splat.i20, <i32 0, i32 1, i32 2, i32 3, i32 4, i32 5, i32 6, i32 7>
  %otp = getelementptr inbounds double, ptr %C, i64 %idx.lcssa
  br i1 %b_is_0, label %ret.sink.split, label %ot_m

ot_m:                                             ; preds = %ob_tail
  %otv = tail call <8 x double> @llvm.masked.load.v8f64.p0(ptr %otp, i32 8, <8 x i1> %m.i21, <8 x double> zeroinitializer)
  %otm = fmul <8 x double> %bv, %otv
  br label %ret.sink.split

main_prep:                                        ; preds = %check_params
  %nk64 = zext nneg i32 %nk to i64
  %sc_bytes = shl nuw nsw i64 %nj64, 3
  %sa_bytes = shl nuw nsw i64 %nk64, 3
  %ctx_sc = getelementptr inbounds %struct.gemm_ctx, ptr %ctx, i64 0, i32 1
  %ctx_a = getelementptr inbounds %struct.gemm_ctx, ptr %ctx, i64 0, i32 2
  %ctx_sa = getelementptr inbounds %struct.gemm_ctx, ptr %ctx, i64 0, i32 3
  %ctx_b = getelementptr inbounds %struct.gemm_ctx, ptr %ctx, i64 0, i32 4
  %ctx_k = getelementptr inbounds %struct.gemm_ctx, ptr %ctx, i64 0, i32 5
  %ctx_al = getelementptr inbounds %struct.gemm_ctx, ptr %ctx, i64 0, i32 6
  %ctx_be = getelementptr inbounds %struct.gemm_ctx, ptr %ctx, i64 0, i32 7
  %ctx_bm = getelementptr inbounds %struct.gemm_ctx, ptr %ctx, i64 0, i32 8
  store i64 %sa_bytes, ptr %ctx_sa, align 8
  store ptr %pack_buf, ptr %ctx_b, align 8
  %do_sg6.not859 = icmp ult i32 %ni, 6
  %ai.i65.i585 = insertelement <8 x double> poison, double %alpha, i64 0
  %av.i66.i586 = shufflevector <8 x double> %ai.i65.i585, <8 x double> poison, <8 x i32> zeroinitializer
  %bi.i72.i592 = insertelement <8 x double> poison, double %beta, i64 0
  %bv.i73.i593 = shufflevector <8 x double> %bi.i72.i592, <8 x double> poison, <8 x i32> zeroinitializer
  %do_tg4.not905 = icmp ult i32 %ni, 4
  %t1.i.us950 = getelementptr inbounds double, ptr %tmp_c, i64 8
  %t2.i.us951 = getelementptr inbounds double, ptr %tmp_c, i64 16
  %t3.i.us952 = getelementptr inbounds double, ptr %tmp_c, i64 24
  %trow.i.us949.1 = getelementptr inbounds double, ptr %tmp_c, i64 32
  %t1.i.us950.1 = getelementptr inbounds double, ptr %tmp_c, i64 40
  %t2.i.us951.1 = getelementptr inbounds double, ptr %tmp_c, i64 48
  %t3.i.us952.1 = getelementptr inbounds double, ptr %tmp_c, i64 56
  %coff.i.us946.2 = shl nuw nsw i64 %nj64, 1
  %trow.i.us949.2 = getelementptr inbounds double, ptr %tmp_c, i64 64
  %t1.i.us950.2 = getelementptr inbounds double, ptr %tmp_c, i64 72
  %t2.i.us951.2 = getelementptr inbounds double, ptr %tmp_c, i64 80
  %t3.i.us952.2 = getelementptr inbounds double, ptr %tmp_c, i64 88
  %coff.i.us946.3 = mul nuw nsw i64 %nj64, 3
  %trow.i.us949.3 = getelementptr inbounds double, ptr %tmp_c, i64 96
  %t1.i.us950.3 = getelementptr inbounds double, ptr %tmp_c, i64 104
  %t2.i.us951.3 = getelementptr inbounds double, ptr %tmp_c, i64 112
  %t3.i.us952.3 = getelementptr inbounds double, ptr %tmp_c, i64 120
  %t1.i.us888.us.us = getelementptr inbounds double, ptr %tmp_c, i64 8
  %t2.i.us889.us.us = getelementptr inbounds double, ptr %tmp_c, i64 16
  %t3.i.us890.us.us = getelementptr inbounds double, ptr %tmp_c, i64 24
  %trow.i.us887.us.us.1 = getelementptr inbounds double, ptr %tmp_c, i64 32
  %t1.i.us888.us.us.1 = getelementptr inbounds double, ptr %tmp_c, i64 40
  %t2.i.us889.us.us.1 = getelementptr inbounds double, ptr %tmp_c, i64 48
  %t3.i.us890.us.us.1 = getelementptr inbounds double, ptr %tmp_c, i64 56
  %coff.i.us884.us.us.2 = shl nuw nsw i64 %nj64, 1
  %trow.i.us887.us.us.2 = getelementptr inbounds double, ptr %tmp_c, i64 64
  %t1.i.us888.us.us.2 = getelementptr inbounds double, ptr %tmp_c, i64 72
  %t2.i.us889.us.us.2 = getelementptr inbounds double, ptr %tmp_c, i64 80
  %t3.i.us890.us.us.2 = getelementptr inbounds double, ptr %tmp_c, i64 88
  %coff.i.us884.us.us.3 = mul nuw nsw i64 %nj64, 3
  %trow.i.us887.us.us.3 = getelementptr inbounds double, ptr %tmp_c, i64 96
  %t1.i.us888.us.us.3 = getelementptr inbounds double, ptr %tmp_c, i64 104
  %t2.i.us889.us.us.3 = getelementptr inbounds double, ptr %tmp_c, i64 112
  %t3.i.us890.us.us.3 = getelementptr inbounds double, ptr %tmp_c, i64 120
  %t1.i.us.us.us = getelementptr inbounds double, ptr %tmp_c, i64 8
  %t2.i.us.us.us = getelementptr inbounds double, ptr %tmp_c, i64 16
  %t3.i.us.us.us = getelementptr inbounds double, ptr %tmp_c, i64 24
  %trow.i.us.us.us.1 = getelementptr inbounds double, ptr %tmp_c, i64 32
  %t1.i.us.us.us.1 = getelementptr inbounds double, ptr %tmp_c, i64 40
  %t2.i.us.us.us.1 = getelementptr inbounds double, ptr %tmp_c, i64 48
  %t3.i.us.us.us.1 = getelementptr inbounds double, ptr %tmp_c, i64 56
  %coff.i.us.us.us.2 = shl nuw nsw i64 %nj64, 1
  %trow.i.us.us.us.2 = getelementptr inbounds double, ptr %tmp_c, i64 64
  %t1.i.us.us.us.2 = getelementptr inbounds double, ptr %tmp_c, i64 72
  %t2.i.us.us.us.2 = getelementptr inbounds double, ptr %tmp_c, i64 80
  %t3.i.us.us.us.2 = getelementptr inbounds double, ptr %tmp_c, i64 88
  %coff.i.us.us.us.3 = mul nuw nsw i64 %nj64, 3
  %trow.i.us.us.us.3 = getelementptr inbounds double, ptr %tmp_c, i64 96
  %t1.i.us.us.us.3 = getelementptr inbounds double, ptr %tmp_c, i64 104
  %t2.i.us.us.us.3 = getelementptr inbounds double, ptr %tmp_c, i64 112
  %t3.i.us.us.us.3 = getelementptr inbounds double, ptr %tmp_c, i64 120
  br label %jc_loop

jc_loop:                                          ; preds = %jc_latch, %main_prep
  %jc = phi i64 [ 0, %main_prep ], [ %jc_next, %jc_latch ]
  %jrem64 = sub nsw i64 %nj64, %jc
  %is_full_j = icmp sgt i64 %jrem64, 31
  %jr_raw = trunc i64 %jrem64 to i32
  %jr = select i1 %is_full_j, i32 32, i32 %jr_raw
  %invariant.gep932 = getelementptr double, ptr %B, i64 %jc
  %invariant.gep934 = getelementptr double, ptr %C, i64 %jc
  %is_gt8 = icmp sgt i32 %jr_raw, 8
  %ins.i7.i = insertelement <8 x i32> poison, i32 %jr_raw, i64 0
  %splat.i8.i = shufflevector <8 x i32> %ins.i7.i, <8 x i32> poison, <8 x i32> zeroinitializer
  %m.i9.i = icmp sgt <8 x i32> %splat.i8.i, <i32 0, i32 1, i32 2, i32 3, i32 4, i32 5, i32 6, i32 7>
  %ins.i = insertelement <8 x i32> poison, i32 %jr, i64 0
  %splat.i = shufflevector <8 x i32> %ins.i, <8 x i32> poison, <8 x i32> zeroinitializer
  %m.i = icmp sgt <8 x i32> %splat.i, <i32 0, i32 1, i32 2, i32 3, i32 4, i32 5, i32 6, i32 7>
  %j8.i37 = add nsw i32 %jr_raw, -8
  %ins.i4.i38 = insertelement <8 x i32> poison, i32 %j8.i37, i64 0
  %splat.i5.i39 = shufflevector <8 x i32> %ins.i4.i38, <8 x i32> poison, <8 x i32> zeroinitializer
  %m.i6.i40 = icmp sgt <8 x i32> %splat.i5.i39, <i32 0, i32 1, i32 2, i32 3, i32 4, i32 5, i32 6, i32 7>
  %mj8 = add nsw i32 %jr, -8
  %ins.i1 = insertelement <8 x i32> poison, i32 %mj8, i64 0
  %splat.i2 = shufflevector <8 x i32> %ins.i1, <8 x i32> poison, <8 x i32> zeroinitializer
  %m.i3 = icmp sgt <8 x i32> %splat.i2, <i32 0, i32 1, i32 2, i32 3, i32 4, i32 5, i32 6, i32 7>
  %j16.i68 = add nsw i32 %jr_raw, -16
  %ins.i1.i69 = insertelement <8 x i32> poison, i32 %j16.i68, i64 0
  %splat.i2.i70 = shufflevector <8 x i32> %ins.i1.i69, <8 x i32> poison, <8 x i32> zeroinitializer
  %m.i3.i71 = icmp sgt <8 x i32> %splat.i2.i70, <i32 0, i32 1, i32 2, i32 3, i32 4, i32 5, i32 6, i32 7>
  %j24.i72 = add nsw i32 %jr_raw, -24
  %ins.i.i73 = insertelement <8 x i32> poison, i32 %j24.i72, i64 0
  %splat.i.i74 = shufflevector <8 x i32> %ins.i.i73, <8 x i32> poison, <8 x i32> zeroinitializer
  %m.i.i75 = icmp sgt <8 x i32> %splat.i.i74, <i32 0, i32 1, i32 2, i32 3, i32 4, i32 5, i32 6, i32 7>
  %tj16 = add nsw i32 %jr, -16
  %ins.i10 = insertelement <8 x i32> poison, i32 %tj16, i64 0
  %splat.i11 = shufflevector <8 x i32> %ins.i10, <8 x i32> poison, <8 x i32> zeroinitializer
  %m.i12 = icmp sgt <8 x i32> %splat.i11, <i32 0, i32 1, i32 2, i32 3, i32 4, i32 5, i32 6, i32 7>
  %tj24 = add nsw i32 %jr, -24
  %ins.i7 = insertelement <8 x i32> poison, i32 %tj24, i64 0
  %splat.i8 = shufflevector <8 x i32> %ins.i7, <8 x i32> poison, <8 x i32> zeroinitializer
  %m.i9 = icmp sgt <8 x i32> %splat.i8, <i32 0, i32 1, i32 2, i32 3, i32 4, i32 5, i32 6, i32 7>
  br i1 %is_full_j, label %kc_loop.us, label %jc_loop.split

kc_loop.us:                                       ; preds = %jc_loop, %kc_latch.us
  %indvars.iv1034 = phi i64 [ %indvars.iv.next1035, %kc_latch.us ], [ %nk64, %jc_loop ]
  %kc.us = phi i64 [ %kc_next.us, %kc_latch.us ], [ 0, %jc_loop ]
  %smin1112 = call i64 @llvm.smin.i64(i64 %indvars.iv1034, i64 144)
  %smax1113 = call i64 @llvm.smax.i64(i64 %smin1112, i64 1)
  %smin1105 = call i64 @llvm.smin.i64(i64 %indvars.iv1034, i64 144)
  %smax1106 = call i64 @llvm.smax.i64(i64 %smin1105, i64 1)
  %smin1042 = call i64 @llvm.smin.i64(i64 %indvars.iv1034, i64 144)
  %smax1043 = call i64 @llvm.smax.i64(i64 %smin1042, i64 1)
  %krem64.us = sub nsw i64 %nk64, %kc.us
  %klen.us = call i64 @llvm.smin.i64(i64 %krem64.us, i64 144)
  %is_kc0.us = icmp eq i64 %kc.us, 0
  %cur_bm.us = select i1 %is_kc0.us, i64 %beta_mode, i64 1
  %b_row_off.us = mul nuw i64 %kc.us, %nj64
  %gep933.us = getelementptr double, ptr %invariant.gep932, i64 %b_row_off.us
  %ok.i.us = icmp sgt i64 %krem64.us, 0
  br i1 %ok.i.us, label %loop.i.us.preheader, label %pack_b_32.exit.us

loop.i.us.preheader:                              ; preds = %kc_loop.us
  %xtraiter1107 = and i64 %smax1106, 1
  %0 = icmp slt i64 %indvars.iv1034, 2
  br i1 %0, label %pack_b_32.exit.us.loopexit.unr-lcssa, label %loop.i.us.preheader.new

loop.i.us.preheader.new:                          ; preds = %loop.i.us.preheader
  %unroll_iter1110 = and i64 %smax1106, 254
  br label %loop.i.us

loop.i.us:                                        ; preds = %loop.i.us, %loop.i.us.preheader.new
  %k.i.us = phi i64 [ 0, %loop.i.us.preheader.new ], [ %kn.i.us.1, %loop.i.us ]
  %niter1111 = phi i64 [ 0, %loop.i.us.preheader.new ], [ %niter1111.next.1, %loop.i.us ]
  %soff.i.us = mul nuw nsw i64 %k.i.us, %nj64
  %srow.i.us = getelementptr inbounds double, ptr %gep933.us, i64 %soff.i.us
  %s1.i.us = getelementptr inbounds double, ptr %srow.i.us, i64 8
  %s2.i.us = getelementptr inbounds double, ptr %srow.i.us, i64 16
  %s3.i.us = getelementptr inbounds double, ptr %srow.i.us, i64 24
  %v0.i.us = load <8 x double>, ptr %srow.i.us, align 8
  %v1.i.us = load <8 x double>, ptr %s1.i.us, align 8
  %v2.i.us = load <8 x double>, ptr %s2.i.us, align 8
  %v3.i.us = load <8 x double>, ptr %s3.i.us, align 8
  %doff.i.us = shl i64 %k.i.us, 5
  %drow.i.us = getelementptr inbounds double, ptr %pack_buf, i64 %doff.i.us
  %d1.i.us = getelementptr inbounds double, ptr %drow.i.us, i64 8
  %d2.i.us = getelementptr inbounds double, ptr %drow.i.us, i64 16
  %d3.i.us = getelementptr inbounds double, ptr %drow.i.us, i64 24
  store <8 x double> %v0.i.us, ptr %drow.i.us, align 64
  store <8 x double> %v1.i.us, ptr %d1.i.us, align 64
  store <8 x double> %v2.i.us, ptr %d2.i.us, align 64
  store <8 x double> %v3.i.us, ptr %d3.i.us, align 64
  %kn.i.us = or disjoint i64 %k.i.us, 1
  %soff.i.us.1 = mul nuw nsw i64 %kn.i.us, %nj64
  %srow.i.us.1 = getelementptr inbounds double, ptr %gep933.us, i64 %soff.i.us.1
  %s1.i.us.1 = getelementptr inbounds double, ptr %srow.i.us.1, i64 8
  %s2.i.us.1 = getelementptr inbounds double, ptr %srow.i.us.1, i64 16
  %s3.i.us.1 = getelementptr inbounds double, ptr %srow.i.us.1, i64 24
  %v0.i.us.1 = load <8 x double>, ptr %srow.i.us.1, align 8
  %v1.i.us.1 = load <8 x double>, ptr %s1.i.us.1, align 8
  %v2.i.us.1 = load <8 x double>, ptr %s2.i.us.1, align 8
  %v3.i.us.1 = load <8 x double>, ptr %s3.i.us.1, align 8
  %doff.i.us.1 = shl i64 %kn.i.us, 5
  %drow.i.us.1 = getelementptr inbounds double, ptr %pack_buf, i64 %doff.i.us.1
  %d1.i.us.1 = getelementptr inbounds double, ptr %drow.i.us.1, i64 8
  %d2.i.us.1 = getelementptr inbounds double, ptr %drow.i.us.1, i64 16
  %d3.i.us.1 = getelementptr inbounds double, ptr %drow.i.us.1, i64 24
  store <8 x double> %v0.i.us.1, ptr %drow.i.us.1, align 64
  store <8 x double> %v1.i.us.1, ptr %d1.i.us.1, align 64
  store <8 x double> %v2.i.us.1, ptr %d2.i.us.1, align 64
  store <8 x double> %v3.i.us.1, ptr %d3.i.us.1, align 64
  %kn.i.us.1 = add nuw nsw i64 %k.i.us, 2
  %niter1111.next.1 = add i64 %niter1111, 2
  %niter1111.ncmp.1 = icmp eq i64 %niter1111.next.1, %unroll_iter1110
  br i1 %niter1111.ncmp.1, label %pack_b_32.exit.us.loopexit.unr-lcssa, label %loop.i.us

pack_b_32.exit.us.loopexit.unr-lcssa:             ; preds = %loop.i.us, %loop.i.us.preheader
  %k.i.us.unr = phi i64 [ 0, %loop.i.us.preheader ], [ %kn.i.us.1, %loop.i.us ]
  %lcmp.mod1109.not = icmp eq i64 %xtraiter1107, 0
  br i1 %lcmp.mod1109.not, label %pack_b_32.exit.us, label %loop.i.us.epil

loop.i.us.epil:                                   ; preds = %pack_b_32.exit.us.loopexit.unr-lcssa
  %soff.i.us.epil = mul nuw nsw i64 %k.i.us.unr, %nj64
  %srow.i.us.epil = getelementptr inbounds double, ptr %gep933.us, i64 %soff.i.us.epil
  %s1.i.us.epil = getelementptr inbounds double, ptr %srow.i.us.epil, i64 8
  %s2.i.us.epil = getelementptr inbounds double, ptr %srow.i.us.epil, i64 16
  %s3.i.us.epil = getelementptr inbounds double, ptr %srow.i.us.epil, i64 24
  %v0.i.us.epil = load <8 x double>, ptr %srow.i.us.epil, align 8
  %v1.i.us.epil = load <8 x double>, ptr %s1.i.us.epil, align 8
  %v2.i.us.epil = load <8 x double>, ptr %s2.i.us.epil, align 8
  %v3.i.us.epil = load <8 x double>, ptr %s3.i.us.epil, align 8
  %doff.i.us.epil = shl i64 %k.i.us.unr, 5
  %drow.i.us.epil = getelementptr inbounds double, ptr %pack_buf, i64 %doff.i.us.epil
  %d1.i.us.epil = getelementptr inbounds double, ptr %drow.i.us.epil, i64 8
  %d2.i.us.epil = getelementptr inbounds double, ptr %drow.i.us.epil, i64 16
  %d3.i.us.epil = getelementptr inbounds double, ptr %drow.i.us.epil, i64 24
  store <8 x double> %v0.i.us.epil, ptr %drow.i.us.epil, align 64
  store <8 x double> %v1.i.us.epil, ptr %d1.i.us.epil, align 64
  store <8 x double> %v2.i.us.epil, ptr %d2.i.us.epil, align 64
  store <8 x double> %v3.i.us.epil, ptr %d3.i.us.epil, align 64
  br label %pack_b_32.exit.us

pack_b_32.exit.us:                                ; preds = %loop.i.us.epil, %pack_b_32.exit.us.loopexit.unr-lcssa, %kc_loop.us
  store i64 %sc_bytes, ptr %ctx_sc, align 8
  store i64 %klen.us, ptr %ctx_k, align 8
  store double %alpha, ptr %ctx_al, align 8
  store double %beta, ptr %ctx_be, align 8
  store i64 %cur_bm.us, ptr %ctx_bm, align 8
  %invariant.gep917.us = getelementptr double, ptr %A, i64 %kc.us
  br i1 %do_tg4.not905, label %f2_check.preheader.us, label %f4_body.us

f4_body.us:                                       ; preds = %pack_b_32.exit.us, %f4_body.us
  %fi4_p4921.us = phi i64 [ %fi4_p4.us, %f4_body.us ], [ 4, %pack_b_32.exit.us ]
  %fi4920.us = phi i64 [ %fi4_p4921.us, %f4_body.us ], [ 0, %pack_b_32.exit.us ]
  %fr_c0.us = mul nuw i64 %fi4920.us, %nj64
  %gep916.us = getelementptr double, ptr %invariant.gep934, i64 %fr_c0.us
  %fr_a0.us = mul nuw i64 %fi4920.us, %nk64
  %gep918.us = getelementptr double, ptr %invariant.gep917.us, i64 %fr_a0.us
  store ptr %gep916.us, ptr %ctx, align 8
  store ptr %gep918.us, ptr %ctx_a, align 8
  call fastcc void @micro_4x32(ptr nonnull %ctx)
  %fi4_p4.us = add nuw nsw i64 %fi4_p4921.us, 4
  %do_f4.not.us = icmp ugt i64 %fi4_p4.us, %ni64
  br i1 %do_f4.not.us, label %f2_check.preheader.us, label %f4_body.us

f2_body.us:                                       ; preds = %f2_body.lr.ph.us, %micro_2x32.exit.us
  %fi2_p2930.us = phi i64 [ %fi2_p2927.us, %f2_body.lr.ph.us ], [ %fi2_p2.us, %micro_2x32.exit.us ]
  %fi2929.us = phi i64 [ %fi4.lcssa.us, %f2_body.lr.ph.us ], [ %fi2_p2930.us, %micro_2x32.exit.us ]
  %f2_c0.us = mul i64 %fi2929.us, %nj64
  %gep924.us = getelementptr double, ptr %invariant.gep934, i64 %f2_c0.us
  %f2_a0.us = mul i64 %fi2929.us, %nk64
  %gep926.us = getelementptr double, ptr %invariant.gep917.us, i64 %f2_a0.us
  %a1.i.us = getelementptr inbounds double, ptr %gep926.us, i64 %nk64
  br i1 %ok.i.us, label %loop.i87.us, label %store.i.us

loop.i87.us:                                      ; preds = %f2_body.us, %loop.i87.us
  %k.i88.us = phi i64 [ %kn.i89.us, %loop.i87.us ], [ 0, %f2_body.us ]
  %r00.i.us = phi <8 x double> [ %n00.i.us, %loop.i87.us ], [ zeroinitializer, %f2_body.us ]
  %r01.i.us = phi <8 x double> [ %n01.i.us, %loop.i87.us ], [ zeroinitializer, %f2_body.us ]
  %r02.i.us = phi <8 x double> [ %n02.i.us, %loop.i87.us ], [ zeroinitializer, %f2_body.us ]
  %r03.i.us = phi <8 x double> [ %n03.i.us, %loop.i87.us ], [ zeroinitializer, %f2_body.us ]
  %r10.i.us = phi <8 x double> [ %n10.i.us, %loop.i87.us ], [ zeroinitializer, %f2_body.us ]
  %r11.i.us = phi <8 x double> [ %n11.i.us, %loop.i87.us ], [ zeroinitializer, %f2_body.us ]
  %r12.i.us = phi <8 x double> [ %n12.i.us, %loop.i87.us ], [ zeroinitializer, %f2_body.us ]
  %r13.i.us = phi <8 x double> [ %n13.i.us, %loop.i87.us ], [ zeroinitializer, %f2_body.us ]
  %boff.i.us = shl i64 %k.i88.us, 5
  %brow.i.us = getelementptr inbounds double, ptr %pack_buf, i64 %boff.i.us
  %bp1.i.us = getelementptr inbounds double, ptr %brow.i.us, i64 8
  %bp2.i.us = getelementptr inbounds double, ptr %brow.i.us, i64 16
  %bp3.i.us = getelementptr inbounds double, ptr %brow.i.us, i64 24
  %b0.i.us = load <8 x double>, ptr %brow.i.us, align 64
  %b1.i.us = load <8 x double>, ptr %bp1.i.us, align 64
  %b2.i.us = load <8 x double>, ptr %bp2.i.us, align 64
  %b3.i.us = load <8 x double>, ptr %bp3.i.us, align 64
  %pa0.i.us = getelementptr inbounds double, ptr %gep926.us, i64 %k.i88.us
  %pa1.i.us = getelementptr inbounds double, ptr %a1.i.us, i64 %k.i88.us
  %sa0.i.us = load double, ptr %pa0.i.us, align 8
  %sa1.i.us = load double, ptr %pa1.i.us, align 8
  %ai0.i.us = insertelement <8 x double> poison, double %sa0.i.us, i64 0
  %av0.i.us = shufflevector <8 x double> %ai0.i.us, <8 x double> poison, <8 x i32> zeroinitializer
  %ai1.i.us = insertelement <8 x double> poison, double %sa1.i.us, i64 0
  %av1.i.us = shufflevector <8 x double> %ai1.i.us, <8 x double> poison, <8 x i32> zeroinitializer
  %n00.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %av0.i.us, <8 x double> %b0.i.us, <8 x double> %r00.i.us)
  %n01.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %av0.i.us, <8 x double> %b1.i.us, <8 x double> %r01.i.us)
  %n02.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %av0.i.us, <8 x double> %b2.i.us, <8 x double> %r02.i.us)
  %n03.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %av0.i.us, <8 x double> %b3.i.us, <8 x double> %r03.i.us)
  %n10.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %av1.i.us, <8 x double> %b0.i.us, <8 x double> %r10.i.us)
  %n11.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %av1.i.us, <8 x double> %b1.i.us, <8 x double> %r11.i.us)
  %n12.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %av1.i.us, <8 x double> %b2.i.us, <8 x double> %r12.i.us)
  %n13.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %av1.i.us, <8 x double> %b3.i.us, <8 x double> %r13.i.us)
  %kn.i89.us = add nuw nsw i64 %k.i88.us, 1
  %exitcond1041.not = icmp eq i64 %kn.i89.us, %smax1043
  br i1 %exitcond1041.not, label %store.i.us, label %loop.i87.us

store.i.us:                                       ; preds = %loop.i87.us, %f2_body.us
  %f00.i.us = phi <8 x double> [ zeroinitializer, %f2_body.us ], [ %n00.i.us, %loop.i87.us ]
  %f01.i.us = phi <8 x double> [ zeroinitializer, %f2_body.us ], [ %n01.i.us, %loop.i87.us ]
  %f02.i.us = phi <8 x double> [ zeroinitializer, %f2_body.us ], [ %n02.i.us, %loop.i87.us ]
  %f03.i.us = phi <8 x double> [ zeroinitializer, %f2_body.us ], [ %n03.i.us, %loop.i87.us ]
  %f10.i.us = phi <8 x double> [ zeroinitializer, %f2_body.us ], [ %n10.i.us, %loop.i87.us ]
  %f11.i.us = phi <8 x double> [ zeroinitializer, %f2_body.us ], [ %n11.i.us, %loop.i87.us ]
  %f12.i.us = phi <8 x double> [ zeroinitializer, %f2_body.us ], [ %n12.i.us, %loop.i87.us ]
  %f13.i.us = phi <8 x double> [ zeroinitializer, %f2_body.us ], [ %n13.i.us, %loop.i87.us ]
  %c1.i.us = getelementptr inbounds double, ptr %gep924.us, i64 %nj64
  %c01.i.us = getelementptr inbounds double, ptr %gep924.us, i64 8
  %c02.i.us = getelementptr inbounds double, ptr %gep924.us, i64 16
  %c03.i.us = getelementptr inbounds double, ptr %gep924.us, i64 24
  %c11.i.us = getelementptr inbounds double, ptr %c1.i.us, i64 8
  %c12.i.us = getelementptr inbounds double, ptr %c1.i.us, i64 16
  %c13.i.us = getelementptr inbounds double, ptr %c1.i.us, i64 24
  br i1 %is0.i99.i.us, label %m0.i.i.us, label %check1.i100.i.us

check1.i100.i.us:                                 ; preds = %store.i.us
  %old.i102.i.us = load <8 x double>, ptr %gep924.us, align 8
  br i1 %is1.i101.i.us, label %m1.i.i.us, label %m2.i.i.us

m2.i.i.us:                                        ; preds = %check1.i100.i.us
  %bo.i106.i.us = fmul <8 x double> %bv.i73.i593, %old.i102.i.us
  %v2.i107.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f00.i.us, <8 x double> %av.i66.i586, <8 x double> %bo.i106.i.us)
  store <8 x double> %v2.i107.i.us, ptr %gep924.us, align 8
  %old.i86.i.us = load <8 x double>, ptr %c01.i.us, align 8
  %bo.i90.i.us = fmul <8 x double> %bv.i73.i593, %old.i86.i.us
  %v2.i91.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f01.i.us, <8 x double> %av.i66.i586, <8 x double> %bo.i90.i.us)
  store <8 x double> %v2.i91.i.us, ptr %c01.i.us, align 8
  %old.i70.i.us = load <8 x double>, ptr %c02.i.us, align 8
  %bo.i74.i.us = fmul <8 x double> %bv.i73.i593, %old.i70.i.us
  %v2.i75.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f02.i.us, <8 x double> %av.i66.i586, <8 x double> %bo.i74.i.us)
  store <8 x double> %v2.i75.i.us, ptr %c02.i.us, align 8
  %old.i54.i.us = load <8 x double>, ptr %c03.i.us, align 8
  %bo.i58.i.us = fmul <8 x double> %bv.i73.i593, %old.i54.i.us
  %v2.i59.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f03.i.us, <8 x double> %av.i66.i586, <8 x double> %bo.i58.i.us)
  store <8 x double> %v2.i59.i.us, ptr %c03.i.us, align 8
  %old.i38.i.us = load <8 x double>, ptr %c1.i.us, align 8
  %bo.i42.i.us = fmul <8 x double> %bv.i73.i593, %old.i38.i.us
  %v2.i43.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f10.i.us, <8 x double> %av.i66.i586, <8 x double> %bo.i42.i.us)
  store <8 x double> %v2.i43.i.us, ptr %c1.i.us, align 8
  %old.i22.i.us = load <8 x double>, ptr %c11.i.us, align 8
  %bo.i26.i.us = fmul <8 x double> %bv.i73.i593, %old.i22.i.us
  %v2.i27.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f11.i.us, <8 x double> %av.i66.i586, <8 x double> %bo.i26.i.us)
  store <8 x double> %v2.i27.i.us, ptr %c11.i.us, align 8
  %old.i6.i.us = load <8 x double>, ptr %c12.i.us, align 8
  %bo.i10.i.us = fmul <8 x double> %bv.i73.i593, %old.i6.i.us
  %v2.i11.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f12.i.us, <8 x double> %av.i66.i586, <8 x double> %bo.i10.i.us)
  store <8 x double> %v2.i11.i.us, ptr %c12.i.us, align 8
  %old.i.i.us = load <8 x double>, ptr %c13.i.us, align 8
  %bo.i.i.us = fmul <8 x double> %bv.i73.i593, %old.i.i.us
  %v2.i.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f13.i.us, <8 x double> %av.i66.i586, <8 x double> %bo.i.i.us)
  br label %micro_2x32.exit.us

m1.i.i.us:                                        ; preds = %check1.i100.i.us
  %v1.i109.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f00.i.us, <8 x double> %av.i66.i586, <8 x double> %old.i102.i.us)
  store <8 x double> %v1.i109.i.us, ptr %gep924.us, align 8
  %old.i86.i757.us = load <8 x double>, ptr %c01.i.us, align 8
  %v1.i93.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f01.i.us, <8 x double> %av.i66.i586, <8 x double> %old.i86.i757.us)
  store <8 x double> %v1.i93.i.us, ptr %c01.i.us, align 8
  %old.i70.i760.us = load <8 x double>, ptr %c02.i.us, align 8
  %v1.i77.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f02.i.us, <8 x double> %av.i66.i586, <8 x double> %old.i70.i760.us)
  store <8 x double> %v1.i77.i.us, ptr %c02.i.us, align 8
  %old.i54.i763.us = load <8 x double>, ptr %c03.i.us, align 8
  %v1.i61.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f03.i.us, <8 x double> %av.i66.i586, <8 x double> %old.i54.i763.us)
  store <8 x double> %v1.i61.i.us, ptr %c03.i.us, align 8
  %old.i38.i766.us = load <8 x double>, ptr %c1.i.us, align 8
  %v1.i45.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f10.i.us, <8 x double> %av.i66.i586, <8 x double> %old.i38.i766.us)
  store <8 x double> %v1.i45.i.us, ptr %c1.i.us, align 8
  %old.i22.i769.us = load <8 x double>, ptr %c11.i.us, align 8
  %v1.i29.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f11.i.us, <8 x double> %av.i66.i586, <8 x double> %old.i22.i769.us)
  store <8 x double> %v1.i29.i.us, ptr %c11.i.us, align 8
  %old.i6.i772.us = load <8 x double>, ptr %c12.i.us, align 8
  %v1.i13.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f12.i.us, <8 x double> %av.i66.i586, <8 x double> %old.i6.i772.us)
  store <8 x double> %v1.i13.i.us, ptr %c12.i.us, align 8
  %old.i.i775.us = load <8 x double>, ptr %c13.i.us, align 8
  %v1.i.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f13.i.us, <8 x double> %av.i66.i586, <8 x double> %old.i.i775.us)
  br label %micro_2x32.exit.us

m0.i.i.us:                                        ; preds = %store.i.us
  %v0.i111.i.us = fmul <8 x double> %av.i66.i586, %f00.i.us
  store <8 x double> %v0.i111.i.us, ptr %gep924.us, align 8
  %v0.i95.i.us = fmul <8 x double> %av.i66.i586, %f01.i.us
  store <8 x double> %v0.i95.i.us, ptr %c01.i.us, align 8
  %v0.i79.i.us = fmul <8 x double> %av.i66.i586, %f02.i.us
  store <8 x double> %v0.i79.i.us, ptr %c02.i.us, align 8
  %v0.i63.i.us = fmul <8 x double> %av.i66.i586, %f03.i.us
  store <8 x double> %v0.i63.i.us, ptr %c03.i.us, align 8
  %v0.i47.i.us = fmul <8 x double> %av.i66.i586, %f10.i.us
  store <8 x double> %v0.i47.i.us, ptr %c1.i.us, align 8
  %v0.i31.i.us = fmul <8 x double> %av.i66.i586, %f11.i.us
  store <8 x double> %v0.i31.i.us, ptr %c11.i.us, align 8
  %v0.i15.i.us = fmul <8 x double> %av.i66.i586, %f12.i.us
  store <8 x double> %v0.i15.i.us, ptr %c12.i.us, align 8
  %v0.i.i.us = fmul <8 x double> %av.i66.i586, %f13.i.us
  br label %micro_2x32.exit.us

micro_2x32.exit.us:                               ; preds = %m0.i.i.us, %m1.i.i.us, %m2.i.i.us
  %v0.i.i.us.sink = phi <8 x double> [ %v0.i.i.us, %m0.i.i.us ], [ %v1.i.i.us, %m1.i.i.us ], [ %v2.i.i.us, %m2.i.i.us ]
  store <8 x double> %v0.i.i.us.sink, ptr %c13.i.us, align 8
  %fi2_p2.us = add nuw nsw i64 %fi2_p2930.us, 2
  %do_f2.not.us = icmp ugt i64 %fi2_p2.us, %ni64
  br i1 %do_f2.not.us, label %f1_check.us, label %f2_body.us

f1_check.us:                                      ; preds = %micro_2x32.exit.us, %f2_check.preheader.us
  %fi2.lcssa.us = phi i64 [ %fi4.lcssa.us, %f2_check.preheader.us ], [ %fi2_p2930.us, %micro_2x32.exit.us ]
  %do_f1.us = icmp slt i64 %fi2.lcssa.us, %ni64
  br i1 %do_f1.us, label %f1_body.us, label %kc_latch.us

f1_body.us:                                       ; preds = %f1_check.us
  %f1_c0.us = mul i64 %fi2.lcssa.us, %nj64
  %gep935.us = getelementptr double, ptr %invariant.gep934, i64 %f1_c0.us
  %f1_a0.us = mul i64 %fi2.lcssa.us, %nk64
  %1 = getelementptr double, ptr %A, i64 %f1_a0.us
  %f1_ap.us = getelementptr double, ptr %1, i64 %kc.us
  br i1 %ok.i.us, label %loop.i163.us.preheader, label %store.i92.us

loop.i163.us.preheader:                           ; preds = %f1_body.us
  %xtraiter1114 = and i64 %smax1113, 1
  %2 = icmp slt i64 %indvars.iv1034, 2
  br i1 %2, label %store.i92.us.loopexit.unr-lcssa, label %loop.i163.us.preheader.new

loop.i163.us.preheader.new:                       ; preds = %loop.i163.us.preheader
  %unroll_iter1121 = and i64 %smax1113, 254
  br label %loop.i163.us

loop.i163.us:                                     ; preds = %loop.i163.us, %loop.i163.us.preheader.new
  %k.i164.us = phi i64 [ 0, %loop.i163.us.preheader.new ], [ %kn.i186.us.1, %loop.i163.us ]
  %r00.i165.us = phi <8 x double> [ zeroinitializer, %loop.i163.us.preheader.new ], [ %n00.i182.us.1, %loop.i163.us ]
  %r01.i166.us = phi <8 x double> [ zeroinitializer, %loop.i163.us.preheader.new ], [ %n01.i183.us.1, %loop.i163.us ]
  %r02.i167.us = phi <8 x double> [ zeroinitializer, %loop.i163.us.preheader.new ], [ %n02.i184.us.1, %loop.i163.us ]
  %r03.i168.us = phi <8 x double> [ zeroinitializer, %loop.i163.us.preheader.new ], [ %n03.i185.us.1, %loop.i163.us ]
  %niter1122 = phi i64 [ 0, %loop.i163.us.preheader.new ], [ %niter1122.next.1, %loop.i163.us ]
  %boff.i169.us = shl i64 %k.i164.us, 5
  %brow.i170.us = getelementptr inbounds double, ptr %pack_buf, i64 %boff.i169.us
  %bp1.i171.us = getelementptr inbounds double, ptr %brow.i170.us, i64 8
  %bp2.i172.us = getelementptr inbounds double, ptr %brow.i170.us, i64 16
  %bp3.i173.us = getelementptr inbounds double, ptr %brow.i170.us, i64 24
  %b0.i174.us = load <8 x double>, ptr %brow.i170.us, align 64
  %b1.i175.us = load <8 x double>, ptr %bp1.i171.us, align 64
  %b2.i176.us = load <8 x double>, ptr %bp2.i172.us, align 64
  %b3.i177.us = load <8 x double>, ptr %bp3.i173.us, align 64
  %pa0.i178.us = getelementptr inbounds double, ptr %f1_ap.us, i64 %k.i164.us
  %sa0.i179.us = load double, ptr %pa0.i178.us, align 8
  %ai0.i180.us = insertelement <8 x double> poison, double %sa0.i179.us, i64 0
  %av0.i181.us = shufflevector <8 x double> %ai0.i180.us, <8 x double> poison, <8 x i32> zeroinitializer
  %n00.i182.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %av0.i181.us, <8 x double> %b0.i174.us, <8 x double> %r00.i165.us)
  %n01.i183.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %av0.i181.us, <8 x double> %b1.i175.us, <8 x double> %r01.i166.us)
  %n02.i184.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %av0.i181.us, <8 x double> %b2.i176.us, <8 x double> %r02.i167.us)
  %n03.i185.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %av0.i181.us, <8 x double> %b3.i177.us, <8 x double> %r03.i168.us)
  %kn.i186.us = or disjoint i64 %k.i164.us, 1
  %boff.i169.us.1 = shl i64 %kn.i186.us, 5
  %brow.i170.us.1 = getelementptr inbounds double, ptr %pack_buf, i64 %boff.i169.us.1
  %bp1.i171.us.1 = getelementptr inbounds double, ptr %brow.i170.us.1, i64 8
  %bp2.i172.us.1 = getelementptr inbounds double, ptr %brow.i170.us.1, i64 16
  %bp3.i173.us.1 = getelementptr inbounds double, ptr %brow.i170.us.1, i64 24
  %b0.i174.us.1 = load <8 x double>, ptr %brow.i170.us.1, align 64
  %b1.i175.us.1 = load <8 x double>, ptr %bp1.i171.us.1, align 64
  %b2.i176.us.1 = load <8 x double>, ptr %bp2.i172.us.1, align 64
  %b3.i177.us.1 = load <8 x double>, ptr %bp3.i173.us.1, align 64
  %pa0.i178.us.1 = getelementptr inbounds double, ptr %f1_ap.us, i64 %kn.i186.us
  %sa0.i179.us.1 = load double, ptr %pa0.i178.us.1, align 8
  %ai0.i180.us.1 = insertelement <8 x double> poison, double %sa0.i179.us.1, i64 0
  %av0.i181.us.1 = shufflevector <8 x double> %ai0.i180.us.1, <8 x double> poison, <8 x i32> zeroinitializer
  %n00.i182.us.1 = call <8 x double> @llvm.fma.v8f64(<8 x double> %av0.i181.us.1, <8 x double> %b0.i174.us.1, <8 x double> %n00.i182.us)
  %n01.i183.us.1 = call <8 x double> @llvm.fma.v8f64(<8 x double> %av0.i181.us.1, <8 x double> %b1.i175.us.1, <8 x double> %n01.i183.us)
  %n02.i184.us.1 = call <8 x double> @llvm.fma.v8f64(<8 x double> %av0.i181.us.1, <8 x double> %b2.i176.us.1, <8 x double> %n02.i184.us)
  %n03.i185.us.1 = call <8 x double> @llvm.fma.v8f64(<8 x double> %av0.i181.us.1, <8 x double> %b3.i177.us.1, <8 x double> %n03.i185.us)
  %kn.i186.us.1 = add nuw nsw i64 %k.i164.us, 2
  %niter1122.next.1 = add i64 %niter1122, 2
  %niter1122.ncmp.1 = icmp eq i64 %niter1122.next.1, %unroll_iter1121
  br i1 %niter1122.ncmp.1, label %store.i92.us.loopexit.unr-lcssa, label %loop.i163.us

store.i92.us.loopexit.unr-lcssa:                  ; preds = %loop.i163.us, %loop.i163.us.preheader
  %n00.i182.us.lcssa.ph = phi <8 x double> [ undef, %loop.i163.us.preheader ], [ %n00.i182.us.1, %loop.i163.us ]
  %n01.i183.us.lcssa.ph = phi <8 x double> [ undef, %loop.i163.us.preheader ], [ %n01.i183.us.1, %loop.i163.us ]
  %n02.i184.us.lcssa.ph = phi <8 x double> [ undef, %loop.i163.us.preheader ], [ %n02.i184.us.1, %loop.i163.us ]
  %n03.i185.us.lcssa.ph = phi <8 x double> [ undef, %loop.i163.us.preheader ], [ %n03.i185.us.1, %loop.i163.us ]
  %k.i164.us.unr = phi i64 [ 0, %loop.i163.us.preheader ], [ %kn.i186.us.1, %loop.i163.us ]
  %r00.i165.us.unr = phi <8 x double> [ zeroinitializer, %loop.i163.us.preheader ], [ %n00.i182.us.1, %loop.i163.us ]
  %r01.i166.us.unr = phi <8 x double> [ zeroinitializer, %loop.i163.us.preheader ], [ %n01.i183.us.1, %loop.i163.us ]
  %r02.i167.us.unr = phi <8 x double> [ zeroinitializer, %loop.i163.us.preheader ], [ %n02.i184.us.1, %loop.i163.us ]
  %r03.i168.us.unr = phi <8 x double> [ zeroinitializer, %loop.i163.us.preheader ], [ %n03.i185.us.1, %loop.i163.us ]
  %lcmp.mod1116.not = icmp eq i64 %xtraiter1114, 0
  br i1 %lcmp.mod1116.not, label %store.i92.us, label %loop.i163.us.epil

loop.i163.us.epil:                                ; preds = %store.i92.us.loopexit.unr-lcssa
  %boff.i169.us.epil = shl i64 %k.i164.us.unr, 5
  %brow.i170.us.epil = getelementptr inbounds double, ptr %pack_buf, i64 %boff.i169.us.epil
  %bp1.i171.us.epil = getelementptr inbounds double, ptr %brow.i170.us.epil, i64 8
  %bp2.i172.us.epil = getelementptr inbounds double, ptr %brow.i170.us.epil, i64 16
  %bp3.i173.us.epil = getelementptr inbounds double, ptr %brow.i170.us.epil, i64 24
  %b0.i174.us.epil = load <8 x double>, ptr %brow.i170.us.epil, align 64
  %b1.i175.us.epil = load <8 x double>, ptr %bp1.i171.us.epil, align 64
  %b2.i176.us.epil = load <8 x double>, ptr %bp2.i172.us.epil, align 64
  %b3.i177.us.epil = load <8 x double>, ptr %bp3.i173.us.epil, align 64
  %pa0.i178.us.epil = getelementptr inbounds double, ptr %f1_ap.us, i64 %k.i164.us.unr
  %sa0.i179.us.epil = load double, ptr %pa0.i178.us.epil, align 8
  %ai0.i180.us.epil = insertelement <8 x double> poison, double %sa0.i179.us.epil, i64 0
  %av0.i181.us.epil = shufflevector <8 x double> %ai0.i180.us.epil, <8 x double> poison, <8 x i32> zeroinitializer
  %n00.i182.us.epil = call <8 x double> @llvm.fma.v8f64(<8 x double> %av0.i181.us.epil, <8 x double> %b0.i174.us.epil, <8 x double> %r00.i165.us.unr)
  %n01.i183.us.epil = call <8 x double> @llvm.fma.v8f64(<8 x double> %av0.i181.us.epil, <8 x double> %b1.i175.us.epil, <8 x double> %r01.i166.us.unr)
  %n02.i184.us.epil = call <8 x double> @llvm.fma.v8f64(<8 x double> %av0.i181.us.epil, <8 x double> %b2.i176.us.epil, <8 x double> %r02.i167.us.unr)
  %n03.i185.us.epil = call <8 x double> @llvm.fma.v8f64(<8 x double> %av0.i181.us.epil, <8 x double> %b3.i177.us.epil, <8 x double> %r03.i168.us.unr)
  br label %store.i92.us

store.i92.us:                                     ; preds = %loop.i163.us.epil, %store.i92.us.loopexit.unr-lcssa, %f1_body.us
  %f00.i93.us = phi <8 x double> [ zeroinitializer, %f1_body.us ], [ %n00.i182.us.lcssa.ph, %store.i92.us.loopexit.unr-lcssa ], [ %n00.i182.us.epil, %loop.i163.us.epil ]
  %f01.i94.us = phi <8 x double> [ zeroinitializer, %f1_body.us ], [ %n01.i183.us.lcssa.ph, %store.i92.us.loopexit.unr-lcssa ], [ %n01.i183.us.epil, %loop.i163.us.epil ]
  %f02.i95.us = phi <8 x double> [ zeroinitializer, %f1_body.us ], [ %n02.i184.us.lcssa.ph, %store.i92.us.loopexit.unr-lcssa ], [ %n02.i184.us.epil, %loop.i163.us.epil ]
  %f03.i96.us = phi <8 x double> [ zeroinitializer, %f1_body.us ], [ %n03.i185.us.lcssa.ph, %store.i92.us.loopexit.unr-lcssa ], [ %n03.i185.us.epil, %loop.i163.us.epil ]
  %c01.i97.us = getelementptr inbounds double, ptr %gep935.us, i64 8
  %c02.i98.us = getelementptr inbounds double, ptr %gep935.us, i64 16
  %c03.i99.us = getelementptr inbounds double, ptr %gep935.us, i64 24
  %is0.i35.i102.us = and i1 %b_is_0, %is_kc0.us
  br i1 %is0.i35.i102.us, label %m0.i.i149.us, label %check1.i36.i103.us

check1.i36.i103.us:                               ; preds = %store.i92.us
  %is1.i37.i104.us = icmp eq i64 %cur_bm.us, 1
  %old.i38.i105.us = load <8 x double>, ptr %gep935.us, align 8
  br i1 %is1.i37.i104.us, label %m1.i.i147.us, label %m2.i.i142.us

m2.i.i142.us:                                     ; preds = %check1.i36.i103.us
  %bo.i42.i109.us = fmul <8 x double> %bv.i73.i593, %old.i38.i105.us
  %v2.i43.i110.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f00.i93.us, <8 x double> %av.i66.i586, <8 x double> %bo.i42.i109.us)
  store <8 x double> %v2.i43.i110.us, ptr %gep935.us, align 8
  %old.i22.i117.us = load <8 x double>, ptr %c01.i97.us, align 8
  %bo.i26.i121.us = fmul <8 x double> %bv.i73.i593, %old.i22.i117.us
  %v2.i27.i122.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f01.i94.us, <8 x double> %av.i66.i586, <8 x double> %bo.i26.i121.us)
  store <8 x double> %v2.i27.i122.us, ptr %c01.i97.us, align 8
  %old.i6.i129.us = load <8 x double>, ptr %c02.i98.us, align 8
  %bo.i10.i133.us = fmul <8 x double> %bv.i73.i593, %old.i6.i129.us
  %v2.i11.i134.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f02.i95.us, <8 x double> %av.i66.i586, <8 x double> %bo.i10.i133.us)
  store <8 x double> %v2.i11.i134.us, ptr %c02.i98.us, align 8
  %old.i.i141.us = load <8 x double>, ptr %c03.i99.us, align 8
  %bo.i.i145.us = fmul <8 x double> %bv.i73.i593, %old.i.i141.us
  %v2.i.i146.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f03.i96.us, <8 x double> %av.i66.i586, <8 x double> %bo.i.i145.us)
  br label %kc_latch.us.sink.split

m1.i.i147.us:                                     ; preds = %check1.i36.i103.us
  %v1.i45.i160.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f00.i93.us, <8 x double> %av.i66.i586, <8 x double> %old.i38.i105.us)
  store <8 x double> %v1.i45.i160.us, ptr %gep935.us, align 8
  %old.i22.i117778.us = load <8 x double>, ptr %c01.i97.us, align 8
  %v1.i29.i156.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f01.i94.us, <8 x double> %av.i66.i586, <8 x double> %old.i22.i117778.us)
  store <8 x double> %v1.i29.i156.us, ptr %c01.i97.us, align 8
  %old.i6.i129781.us = load <8 x double>, ptr %c02.i98.us, align 8
  %v1.i13.i152.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f02.i95.us, <8 x double> %av.i66.i586, <8 x double> %old.i6.i129781.us)
  store <8 x double> %v1.i13.i152.us, ptr %c02.i98.us, align 8
  %old.i.i141784.us = load <8 x double>, ptr %c03.i99.us, align 8
  %v1.i.i148.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f03.i96.us, <8 x double> %av.i66.i586, <8 x double> %old.i.i141784.us)
  br label %kc_latch.us.sink.split

m0.i.i149.us:                                     ; preds = %store.i92.us
  %v0.i47.i162.us = fmul <8 x double> %av.i66.i586, %f00.i93.us
  store <8 x double> %v0.i47.i162.us, ptr %gep935.us, align 8
  %v0.i31.i158.us = fmul <8 x double> %av.i66.i586, %f01.i94.us
  store <8 x double> %v0.i31.i158.us, ptr %c01.i97.us, align 8
  %v0.i15.i154.us = fmul <8 x double> %av.i66.i586, %f02.i95.us
  store <8 x double> %v0.i15.i154.us, ptr %c02.i98.us, align 8
  %v0.i.i150.us = fmul <8 x double> %av.i66.i586, %f03.i96.us
  br label %kc_latch.us.sink.split

kc_latch.us.sink.split:                           ; preds = %m2.i.i142.us, %m1.i.i147.us, %m0.i.i149.us
  %v0.i.i150.us.sink = phi <8 x double> [ %v0.i.i150.us, %m0.i.i149.us ], [ %v1.i.i148.us, %m1.i.i147.us ], [ %v2.i.i146.us, %m2.i.i142.us ]
  store <8 x double> %v0.i.i150.us.sink, ptr %c03.i99.us, align 8
  br label %kc_latch.us

kc_latch.us:                                      ; preds = %kc_latch.us.sink.split, %f1_check.us
  %kc_next.us = add nuw nsw i64 %kc.us, 144
  %kc_cont.us = icmp ult i64 %kc_next.us, %nk64
  %indvars.iv.next1035 = add nsw i64 %indvars.iv1034, -144
  br i1 %kc_cont.us, label %kc_loop.us, label %jc_latch

f2_check.preheader.us:                            ; preds = %f4_body.us, %pack_b_32.exit.us
  %fi4.lcssa.us = phi i64 [ 0, %pack_b_32.exit.us ], [ %fi4_p4921.us, %f4_body.us ]
  %fi2_p2927.us = or disjoint i64 %fi4.lcssa.us, 2
  %do_f2.not928.us = icmp ugt i64 %fi2_p2927.us, %ni64
  br i1 %do_f2.not928.us, label %f1_check.us, label %f2_body.lr.ph.us

f2_body.lr.ph.us:                                 ; preds = %f2_check.preheader.us
  %is0.i99.i.us = and i1 %b_is_0, %is_kc0.us
  %is1.i101.i.us = icmp eq i64 %cur_bm.us, 1
  br label %f2_body.us

jc_loop.split:                                    ; preds = %jc_loop
  %is_gt16 = icmp sgt i32 %jr_raw, 16
  br i1 %is_gt16, label %kc_loop.us936, label %jc_loop.split.split

kc_loop.us936:                                    ; preds = %jc_loop.split, %kc_latch.loopexit.us
  %indvars.iv1022 = phi i64 [ %indvars.iv.next1023, %kc_latch.loopexit.us ], [ %nk64, %jc_loop.split ]
  %kc.us937 = phi i64 [ %kc_next.us964, %kc_latch.loopexit.us ], [ 0, %jc_loop.split ]
  %smin1094 = call i64 @llvm.smin.i64(i64 %indvars.iv1022, i64 144)
  %smax1095 = call i64 @llvm.smax.i64(i64 %smin1094, i64 1)
  %smin1087 = call i64 @llvm.smin.i64(i64 %indvars.iv1022, i64 144)
  %smax1088 = call i64 @llvm.smax.i64(i64 %smin1087, i64 1)
  %krem64.us938 = sub nsw i64 %nk64, %kc.us937
  %klen.us939 = call i64 @llvm.smin.i64(i64 %krem64.us938, i64 144)
  %is_kc0.us940 = icmp eq i64 %kc.us937, 0
  %cur_bm.us941 = select i1 %is_kc0.us940, i64 %beta_mode, i64 1
  %b_row_off.us942 = mul nuw i64 %kc.us937, %nj64
  %gep933.us943 = getelementptr double, ptr %invariant.gep932, i64 %b_row_off.us942
  %ok.i59.us = icmp sgt i64 %krem64.us938, 0
  br i1 %ok.i59.us, label %loop.i76.us.preheader, label %pack_b_tail.exit85.us

loop.i76.us.preheader:                            ; preds = %kc_loop.us936
  %xtraiter1089 = and i64 %smax1088, 1
  %3 = icmp slt i64 %indvars.iv1022, 2
  br i1 %3, label %pack_b_tail.exit85.us.loopexit.unr-lcssa, label %loop.i76.us.preheader.new

loop.i76.us.preheader.new:                        ; preds = %loop.i76.us.preheader
  %unroll_iter1092 = and i64 %smax1088, 254
  br label %loop.i76.us

loop.i76.us:                                      ; preds = %loop.i76.us, %loop.i76.us.preheader.new
  %k.i77.us = phi i64 [ 0, %loop.i76.us.preheader.new ], [ %kn.i83.us.1, %loop.i76.us ]
  %niter1093 = phi i64 [ 0, %loop.i76.us.preheader.new ], [ %niter1093.next.1, %loop.i76.us ]
  %soff.i78.us = mul nuw nsw i64 %k.i77.us, %nj64
  %srow.i79.us = getelementptr inbounds double, ptr %gep933.us943, i64 %soff.i78.us
  %doff.i80.us = shl i64 %k.i77.us, 5
  %drow.i81.us = getelementptr inbounds double, ptr %pack_buf, i64 %doff.i80.us
  %v0.i82.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %srow.i79.us, i32 8, <8 x i1> %m.i9.i, <8 x double> zeroinitializer)
  store <8 x double> %v0.i82.us, ptr %drow.i81.us, align 64
  %s1b.i.us = getelementptr inbounds double, ptr %srow.i79.us, i64 8
  %s2b.i.us = getelementptr inbounds double, ptr %srow.i79.us, i64 16
  %s3b.i.us = getelementptr inbounds double, ptr %srow.i79.us, i64 24
  %d1b.i.us = getelementptr inbounds double, ptr %drow.i81.us, i64 8
  %d2b.i.us = getelementptr inbounds double, ptr %drow.i81.us, i64 16
  %d3b.i.us = getelementptr inbounds double, ptr %drow.i81.us, i64 24
  %v1b.i.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %s1b.i.us, i32 8, <8 x i1> %m.i6.i40, <8 x double> zeroinitializer)
  %v2b.i.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %s2b.i.us, i32 8, <8 x i1> %m.i3.i71, <8 x double> zeroinitializer)
  %v3b.i.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %s3b.i.us, i32 8, <8 x i1> %m.i.i75, <8 x double> zeroinitializer)
  store <8 x double> %v1b.i.us, ptr %d1b.i.us, align 64
  store <8 x double> %v2b.i.us, ptr %d2b.i.us, align 64
  store <8 x double> %v3b.i.us, ptr %d3b.i.us, align 64
  %kn.i83.us = or disjoint i64 %k.i77.us, 1
  %soff.i78.us.1 = mul nuw nsw i64 %kn.i83.us, %nj64
  %srow.i79.us.1 = getelementptr inbounds double, ptr %gep933.us943, i64 %soff.i78.us.1
  %doff.i80.us.1 = shl i64 %kn.i83.us, 5
  %drow.i81.us.1 = getelementptr inbounds double, ptr %pack_buf, i64 %doff.i80.us.1
  %v0.i82.us.1 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %srow.i79.us.1, i32 8, <8 x i1> %m.i9.i, <8 x double> zeroinitializer)
  store <8 x double> %v0.i82.us.1, ptr %drow.i81.us.1, align 64
  %s1b.i.us.1 = getelementptr inbounds double, ptr %srow.i79.us.1, i64 8
  %s2b.i.us.1 = getelementptr inbounds double, ptr %srow.i79.us.1, i64 16
  %s3b.i.us.1 = getelementptr inbounds double, ptr %srow.i79.us.1, i64 24
  %d1b.i.us.1 = getelementptr inbounds double, ptr %drow.i81.us.1, i64 8
  %d2b.i.us.1 = getelementptr inbounds double, ptr %drow.i81.us.1, i64 16
  %d3b.i.us.1 = getelementptr inbounds double, ptr %drow.i81.us.1, i64 24
  %v1b.i.us.1 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %s1b.i.us.1, i32 8, <8 x i1> %m.i6.i40, <8 x double> zeroinitializer)
  %v2b.i.us.1 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %s2b.i.us.1, i32 8, <8 x i1> %m.i3.i71, <8 x double> zeroinitializer)
  %v3b.i.us.1 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %s3b.i.us.1, i32 8, <8 x i1> %m.i.i75, <8 x double> zeroinitializer)
  store <8 x double> %v1b.i.us.1, ptr %d1b.i.us.1, align 64
  store <8 x double> %v2b.i.us.1, ptr %d2b.i.us.1, align 64
  store <8 x double> %v3b.i.us.1, ptr %d3b.i.us.1, align 64
  %kn.i83.us.1 = add nuw nsw i64 %k.i77.us, 2
  %niter1093.next.1 = add i64 %niter1093, 2
  %niter1093.ncmp.1 = icmp eq i64 %niter1093.next.1, %unroll_iter1092
  br i1 %niter1093.ncmp.1, label %pack_b_tail.exit85.us.loopexit.unr-lcssa, label %loop.i76.us

pack_b_tail.exit85.us.loopexit.unr-lcssa:         ; preds = %loop.i76.us, %loop.i76.us.preheader
  %k.i77.us.unr = phi i64 [ 0, %loop.i76.us.preheader ], [ %kn.i83.us.1, %loop.i76.us ]
  %lcmp.mod1091.not = icmp eq i64 %xtraiter1089, 0
  br i1 %lcmp.mod1091.not, label %pack_b_tail.exit85.us, label %loop.i76.us.epil

loop.i76.us.epil:                                 ; preds = %pack_b_tail.exit85.us.loopexit.unr-lcssa
  %soff.i78.us.epil = mul nuw nsw i64 %k.i77.us.unr, %nj64
  %srow.i79.us.epil = getelementptr inbounds double, ptr %gep933.us943, i64 %soff.i78.us.epil
  %doff.i80.us.epil = shl i64 %k.i77.us.unr, 5
  %drow.i81.us.epil = getelementptr inbounds double, ptr %pack_buf, i64 %doff.i80.us.epil
  %v0.i82.us.epil = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %srow.i79.us.epil, i32 8, <8 x i1> %m.i9.i, <8 x double> zeroinitializer)
  store <8 x double> %v0.i82.us.epil, ptr %drow.i81.us.epil, align 64
  %s1b.i.us.epil = getelementptr inbounds double, ptr %srow.i79.us.epil, i64 8
  %s2b.i.us.epil = getelementptr inbounds double, ptr %srow.i79.us.epil, i64 16
  %s3b.i.us.epil = getelementptr inbounds double, ptr %srow.i79.us.epil, i64 24
  %d1b.i.us.epil = getelementptr inbounds double, ptr %drow.i81.us.epil, i64 8
  %d2b.i.us.epil = getelementptr inbounds double, ptr %drow.i81.us.epil, i64 16
  %d3b.i.us.epil = getelementptr inbounds double, ptr %drow.i81.us.epil, i64 24
  %v1b.i.us.epil = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %s1b.i.us.epil, i32 8, <8 x i1> %m.i6.i40, <8 x double> zeroinitializer)
  %v2b.i.us.epil = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %s2b.i.us.epil, i32 8, <8 x i1> %m.i3.i71, <8 x double> zeroinitializer)
  %v3b.i.us.epil = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %s3b.i.us.epil, i32 8, <8 x i1> %m.i.i75, <8 x double> zeroinitializer)
  store <8 x double> %v1b.i.us.epil, ptr %d1b.i.us.epil, align 64
  store <8 x double> %v2b.i.us.epil, ptr %d2b.i.us.epil, align 64
  store <8 x double> %v3b.i.us.epil, ptr %d3b.i.us.epil, align 64
  br label %pack_b_tail.exit85.us

pack_b_tail.exit85.us:                            ; preds = %loop.i76.us.epil, %pack_b_tail.exit85.us.loopexit.unr-lcssa, %kc_loop.us936
  store ptr %tmp_c, ptr %ctx, align 8
  store i64 256, ptr %ctx_sc, align 8
  store i64 %klen.us939, ptr %ctx_k, align 8
  store double 1.000000e+00, ptr %ctx_al, align 8
  %invariant.gep903.us = getelementptr double, ptr %A, i64 %kc.us937
  call void @llvm.memset.p0.i64(ptr noundef nonnull align 8 dereferenceable(16) %ctx_be, i8 0, i64 16, i1 false)
  br i1 %do_tg4.not905, label %tg1_check.preheader.us, label %tg4_body.lr.ph.us

tg4_body.us:                                      ; preds = %tg4_body.lr.ph.us.split, %tg4_body.us
  %ti_p4907.us = phi i64 [ %ti_p4.us, %tg4_body.us ], [ 4, %tg4_body.lr.ph.us.split ]
  %ti906.us = phi i64 [ %ti_p4907.us, %tg4_body.us ], [ 0, %tg4_body.lr.ph.us.split ]
  %tg_c0.us = mul nuw i64 %ti906.us, %nj64
  %gep902.us = getelementptr double, ptr %invariant.gep934, i64 %tg_c0.us
  %tg_a0.us = mul nuw i64 %ti906.us, %nk64
  %gep904.us = getelementptr double, ptr %invariant.gep903.us, i64 %tg_a0.us
  store ptr %gep904.us, ptr %ctx_a, align 8
  call fastcc void @micro_4x32(ptr nonnull %ctx)
  %v0.i189.us953 = load <8 x double>, ptr %tmp_c, align 64
  %v1.i190.us954 = load <8 x double>, ptr %t1.i.us950, align 64
  %v2.i191.us955 = load <8 x double>, ptr %t2.i.us951, align 64
  %v3.i192.us956 = load <8 x double>, ptr %t3.i.us952, align 64
  %c1.i193.us957 = getelementptr inbounds double, ptr %gep902.us, i64 8
  %c2.i.us958 = getelementptr inbounds double, ptr %gep902.us, i64 16
  %c3.i.us959 = getelementptr inbounds double, ptr %gep902.us, i64 24
  %old.i38.i199.us960 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %gep902.us, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  %bo.i42.i203.us = fmul <8 x double> %bv.i73.i593, %old.i38.i199.us960
  %v2.i43.i204.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %v0.i189.us953, <8 x double> %av.i66.i586, <8 x double> %bo.i42.i203.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i43.i204.us, ptr %gep902.us, i32 8, <8 x i1> %m.i)
  %old.i22.i210.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c1.i193.us957, i32 8, <8 x i1> %m.i3, <8 x double> zeroinitializer)
  %bo.i26.i214.us = fmul <8 x double> %bv.i73.i593, %old.i22.i210.us
  %v2.i27.i215.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %v1.i190.us954, <8 x double> %av.i66.i586, <8 x double> %bo.i26.i214.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i27.i215.us, ptr nonnull %c1.i193.us957, i32 8, <8 x i1> %m.i3)
  %old.i6.i221.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c2.i.us958, i32 8, <8 x i1> %m.i12, <8 x double> zeroinitializer)
  %bo.i10.i225.us = fmul <8 x double> %bv.i73.i593, %old.i6.i221.us
  %v2.i11.i226.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %v2.i191.us955, <8 x double> %av.i66.i586, <8 x double> %bo.i10.i225.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i11.i226.us, ptr nonnull %c2.i.us958, i32 8, <8 x i1> %m.i12)
  %old.i.i232.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c3.i.us959, i32 8, <8 x i1> %m.i9, <8 x double> zeroinitializer)
  %bo.i.i236.us = fmul <8 x double> %bv.i73.i593, %old.i.i232.us
  %v2.i.i237.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %v3.i192.us956, <8 x double> %av.i66.i586, <8 x double> %bo.i.i236.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i.i237.us, ptr nonnull %c3.i.us959, i32 8, <8 x i1> %m.i9)
  %crow.i.us947.1 = getelementptr inbounds double, ptr %gep902.us, i64 %nj64
  %v0.i189.us953.1 = load <8 x double>, ptr %trow.i.us949.1, align 64
  %v1.i190.us954.1 = load <8 x double>, ptr %t1.i.us950.1, align 64
  %v2.i191.us955.1 = load <8 x double>, ptr %t2.i.us951.1, align 64
  %v3.i192.us956.1 = load <8 x double>, ptr %t3.i.us952.1, align 64
  %c1.i193.us957.1 = getelementptr inbounds double, ptr %crow.i.us947.1, i64 8
  %c2.i.us958.1 = getelementptr inbounds double, ptr %crow.i.us947.1, i64 16
  %c3.i.us959.1 = getelementptr inbounds double, ptr %crow.i.us947.1, i64 24
  %old.i38.i199.us960.1 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %crow.i.us947.1, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  %bo.i42.i203.us.1 = fmul <8 x double> %bv.i73.i593, %old.i38.i199.us960.1
  %v2.i43.i204.us.1 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v0.i189.us953.1, <8 x double> %av.i66.i586, <8 x double> %bo.i42.i203.us.1)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i43.i204.us.1, ptr %crow.i.us947.1, i32 8, <8 x i1> %m.i)
  %old.i22.i210.us.1 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c1.i193.us957.1, i32 8, <8 x i1> %m.i3, <8 x double> zeroinitializer)
  %bo.i26.i214.us.1 = fmul <8 x double> %bv.i73.i593, %old.i22.i210.us.1
  %v2.i27.i215.us.1 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v1.i190.us954.1, <8 x double> %av.i66.i586, <8 x double> %bo.i26.i214.us.1)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i27.i215.us.1, ptr nonnull %c1.i193.us957.1, i32 8, <8 x i1> %m.i3)
  %old.i6.i221.us.1 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c2.i.us958.1, i32 8, <8 x i1> %m.i12, <8 x double> zeroinitializer)
  %bo.i10.i225.us.1 = fmul <8 x double> %bv.i73.i593, %old.i6.i221.us.1
  %v2.i11.i226.us.1 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v2.i191.us955.1, <8 x double> %av.i66.i586, <8 x double> %bo.i10.i225.us.1)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i11.i226.us.1, ptr nonnull %c2.i.us958.1, i32 8, <8 x i1> %m.i12)
  %old.i.i232.us.1 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c3.i.us959.1, i32 8, <8 x i1> %m.i9, <8 x double> zeroinitializer)
  %bo.i.i236.us.1 = fmul <8 x double> %bv.i73.i593, %old.i.i232.us.1
  %v2.i.i237.us.1 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v3.i192.us956.1, <8 x double> %av.i66.i586, <8 x double> %bo.i.i236.us.1)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i.i237.us.1, ptr nonnull %c3.i.us959.1, i32 8, <8 x i1> %m.i9)
  %crow.i.us947.2 = getelementptr inbounds double, ptr %gep902.us, i64 %coff.i.us946.2
  %v0.i189.us953.2 = load <8 x double>, ptr %trow.i.us949.2, align 64
  %v1.i190.us954.2 = load <8 x double>, ptr %t1.i.us950.2, align 64
  %v2.i191.us955.2 = load <8 x double>, ptr %t2.i.us951.2, align 64
  %v3.i192.us956.2 = load <8 x double>, ptr %t3.i.us952.2, align 64
  %c1.i193.us957.2 = getelementptr inbounds double, ptr %crow.i.us947.2, i64 8
  %c2.i.us958.2 = getelementptr inbounds double, ptr %crow.i.us947.2, i64 16
  %c3.i.us959.2 = getelementptr inbounds double, ptr %crow.i.us947.2, i64 24
  %old.i38.i199.us960.2 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %crow.i.us947.2, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  %bo.i42.i203.us.2 = fmul <8 x double> %bv.i73.i593, %old.i38.i199.us960.2
  %v2.i43.i204.us.2 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v0.i189.us953.2, <8 x double> %av.i66.i586, <8 x double> %bo.i42.i203.us.2)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i43.i204.us.2, ptr %crow.i.us947.2, i32 8, <8 x i1> %m.i)
  %old.i22.i210.us.2 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c1.i193.us957.2, i32 8, <8 x i1> %m.i3, <8 x double> zeroinitializer)
  %bo.i26.i214.us.2 = fmul <8 x double> %bv.i73.i593, %old.i22.i210.us.2
  %v2.i27.i215.us.2 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v1.i190.us954.2, <8 x double> %av.i66.i586, <8 x double> %bo.i26.i214.us.2)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i27.i215.us.2, ptr nonnull %c1.i193.us957.2, i32 8, <8 x i1> %m.i3)
  %old.i6.i221.us.2 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c2.i.us958.2, i32 8, <8 x i1> %m.i12, <8 x double> zeroinitializer)
  %bo.i10.i225.us.2 = fmul <8 x double> %bv.i73.i593, %old.i6.i221.us.2
  %v2.i11.i226.us.2 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v2.i191.us955.2, <8 x double> %av.i66.i586, <8 x double> %bo.i10.i225.us.2)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i11.i226.us.2, ptr nonnull %c2.i.us958.2, i32 8, <8 x i1> %m.i12)
  %old.i.i232.us.2 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c3.i.us959.2, i32 8, <8 x i1> %m.i9, <8 x double> zeroinitializer)
  %bo.i.i236.us.2 = fmul <8 x double> %bv.i73.i593, %old.i.i232.us.2
  %v2.i.i237.us.2 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v3.i192.us956.2, <8 x double> %av.i66.i586, <8 x double> %bo.i.i236.us.2)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i.i237.us.2, ptr nonnull %c3.i.us959.2, i32 8, <8 x i1> %m.i9)
  %crow.i.us947.3 = getelementptr inbounds double, ptr %gep902.us, i64 %coff.i.us946.3
  %v0.i189.us953.3 = load <8 x double>, ptr %trow.i.us949.3, align 64
  %v1.i190.us954.3 = load <8 x double>, ptr %t1.i.us950.3, align 64
  %v2.i191.us955.3 = load <8 x double>, ptr %t2.i.us951.3, align 64
  %v3.i192.us956.3 = load <8 x double>, ptr %t3.i.us952.3, align 64
  %c1.i193.us957.3 = getelementptr inbounds double, ptr %crow.i.us947.3, i64 8
  %c2.i.us958.3 = getelementptr inbounds double, ptr %crow.i.us947.3, i64 16
  %c3.i.us959.3 = getelementptr inbounds double, ptr %crow.i.us947.3, i64 24
  %old.i38.i199.us960.3 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %crow.i.us947.3, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  %bo.i42.i203.us.3 = fmul <8 x double> %bv.i73.i593, %old.i38.i199.us960.3
  %v2.i43.i204.us.3 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v0.i189.us953.3, <8 x double> %av.i66.i586, <8 x double> %bo.i42.i203.us.3)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i43.i204.us.3, ptr %crow.i.us947.3, i32 8, <8 x i1> %m.i)
  %old.i22.i210.us.3 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c1.i193.us957.3, i32 8, <8 x i1> %m.i3, <8 x double> zeroinitializer)
  %bo.i26.i214.us.3 = fmul <8 x double> %bv.i73.i593, %old.i22.i210.us.3
  %v2.i27.i215.us.3 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v1.i190.us954.3, <8 x double> %av.i66.i586, <8 x double> %bo.i26.i214.us.3)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i27.i215.us.3, ptr nonnull %c1.i193.us957.3, i32 8, <8 x i1> %m.i3)
  %old.i6.i221.us.3 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c2.i.us958.3, i32 8, <8 x i1> %m.i12, <8 x double> zeroinitializer)
  %bo.i10.i225.us.3 = fmul <8 x double> %bv.i73.i593, %old.i6.i221.us.3
  %v2.i11.i226.us.3 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v2.i191.us955.3, <8 x double> %av.i66.i586, <8 x double> %bo.i10.i225.us.3)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i11.i226.us.3, ptr nonnull %c2.i.us958.3, i32 8, <8 x i1> %m.i12)
  %old.i.i232.us.3 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c3.i.us959.3, i32 8, <8 x i1> %m.i9, <8 x double> zeroinitializer)
  %bo.i.i236.us.3 = fmul <8 x double> %bv.i73.i593, %old.i.i232.us.3
  %v2.i.i237.us.3 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v3.i192.us956.3, <8 x double> %av.i66.i586, <8 x double> %bo.i.i236.us.3)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i.i237.us.3, ptr nonnull %c3.i.us959.3, i32 8, <8 x i1> %m.i9)
  %ti_p4.us = add nuw nsw i64 %ti_p4907.us, 4
  %do_tg4.not.us = icmp ugt i64 %ti_p4.us, %ni64
  br i1 %do_tg4.not.us, label %tg1_check.preheader.us, label %tg4_body.us

tg1_body.us:                                      ; preds = %tg1_body.lr.ph.us, %micro_1x32_masked.exit.us
  %ti1914.us = phi i64 [ %ti.lcssa.us, %tg1_body.lr.ph.us ], [ %ti1_n.us, %micro_1x32_masked.exit.us ]
  %tg1_c0.us = mul i64 %ti1914.us, %nj64
  %gep910.us = getelementptr double, ptr %invariant.gep934, i64 %tg1_c0.us
  %tg1_a0.us = mul i64 %ti1914.us, %nk64
  %gep912.us = getelementptr double, ptr %invariant.gep903.us, i64 %tg1_a0.us
  br i1 %ok.i59.us, label %loop.i328.us.preheader, label %store.i256.us

loop.i328.us.preheader:                           ; preds = %tg1_body.us
  br i1 %4, label %store.i256.us.loopexit.unr-lcssa, label %loop.i328.us

loop.i328.us:                                     ; preds = %loop.i328.us.preheader, %loop.i328.us
  %k.i329.us = phi i64 [ %kn.i351.us.1, %loop.i328.us ], [ 0, %loop.i328.us.preheader ]
  %r00.i330.us = phi <8 x double> [ %n00.i347.us.1, %loop.i328.us ], [ zeroinitializer, %loop.i328.us.preheader ]
  %r01.i331.us = phi <8 x double> [ %n01.i348.us.1, %loop.i328.us ], [ zeroinitializer, %loop.i328.us.preheader ]
  %r02.i332.us = phi <8 x double> [ %n02.i349.us.1, %loop.i328.us ], [ zeroinitializer, %loop.i328.us.preheader ]
  %r03.i333.us = phi <8 x double> [ %n03.i350.us.1, %loop.i328.us ], [ zeroinitializer, %loop.i328.us.preheader ]
  %niter1104 = phi i64 [ %niter1104.next.1, %loop.i328.us ], [ 0, %loop.i328.us.preheader ]
  %boff.i334.us = shl i64 %k.i329.us, 5
  %brow.i335.us = getelementptr inbounds double, ptr %pack_buf, i64 %boff.i334.us
  %bp1.i336.us = getelementptr inbounds double, ptr %brow.i335.us, i64 8
  %bp2.i337.us = getelementptr inbounds double, ptr %brow.i335.us, i64 16
  %bp3.i338.us = getelementptr inbounds double, ptr %brow.i335.us, i64 24
  %b0.i339.us = load <8 x double>, ptr %brow.i335.us, align 64
  %b1.i340.us = load <8 x double>, ptr %bp1.i336.us, align 64
  %b2.i341.us = load <8 x double>, ptr %bp2.i337.us, align 64
  %b3.i342.us = load <8 x double>, ptr %bp3.i338.us, align 64
  %pa0.i343.us = getelementptr inbounds double, ptr %gep912.us, i64 %k.i329.us
  %sa0.i344.us = load double, ptr %pa0.i343.us, align 8
  %ai0.i345.us = insertelement <8 x double> poison, double %sa0.i344.us, i64 0
  %av0.i346.us = shufflevector <8 x double> %ai0.i345.us, <8 x double> poison, <8 x i32> zeroinitializer
  %n00.i347.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %av0.i346.us, <8 x double> %b0.i339.us, <8 x double> %r00.i330.us)
  %n01.i348.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %av0.i346.us, <8 x double> %b1.i340.us, <8 x double> %r01.i331.us)
  %n02.i349.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %av0.i346.us, <8 x double> %b2.i341.us, <8 x double> %r02.i332.us)
  %n03.i350.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %av0.i346.us, <8 x double> %b3.i342.us, <8 x double> %r03.i333.us)
  %kn.i351.us = or disjoint i64 %k.i329.us, 1
  %boff.i334.us.1 = shl i64 %kn.i351.us, 5
  %brow.i335.us.1 = getelementptr inbounds double, ptr %pack_buf, i64 %boff.i334.us.1
  %bp1.i336.us.1 = getelementptr inbounds double, ptr %brow.i335.us.1, i64 8
  %bp2.i337.us.1 = getelementptr inbounds double, ptr %brow.i335.us.1, i64 16
  %bp3.i338.us.1 = getelementptr inbounds double, ptr %brow.i335.us.1, i64 24
  %b0.i339.us.1 = load <8 x double>, ptr %brow.i335.us.1, align 64
  %b1.i340.us.1 = load <8 x double>, ptr %bp1.i336.us.1, align 64
  %b2.i341.us.1 = load <8 x double>, ptr %bp2.i337.us.1, align 64
  %b3.i342.us.1 = load <8 x double>, ptr %bp3.i338.us.1, align 64
  %pa0.i343.us.1 = getelementptr inbounds double, ptr %gep912.us, i64 %kn.i351.us
  %sa0.i344.us.1 = load double, ptr %pa0.i343.us.1, align 8
  %ai0.i345.us.1 = insertelement <8 x double> poison, double %sa0.i344.us.1, i64 0
  %av0.i346.us.1 = shufflevector <8 x double> %ai0.i345.us.1, <8 x double> poison, <8 x i32> zeroinitializer
  %n00.i347.us.1 = call <8 x double> @llvm.fma.v8f64(<8 x double> %av0.i346.us.1, <8 x double> %b0.i339.us.1, <8 x double> %n00.i347.us)
  %n01.i348.us.1 = call <8 x double> @llvm.fma.v8f64(<8 x double> %av0.i346.us.1, <8 x double> %b1.i340.us.1, <8 x double> %n01.i348.us)
  %n02.i349.us.1 = call <8 x double> @llvm.fma.v8f64(<8 x double> %av0.i346.us.1, <8 x double> %b2.i341.us.1, <8 x double> %n02.i349.us)
  %n03.i350.us.1 = call <8 x double> @llvm.fma.v8f64(<8 x double> %av0.i346.us.1, <8 x double> %b3.i342.us.1, <8 x double> %n03.i350.us)
  %kn.i351.us.1 = add nuw nsw i64 %k.i329.us, 2
  %niter1104.next.1 = add i64 %niter1104, 2
  %niter1104.ncmp.1 = icmp eq i64 %niter1104.next.1, %unroll_iter1103
  br i1 %niter1104.ncmp.1, label %store.i256.us.loopexit.unr-lcssa, label %loop.i328.us

store.i256.us.loopexit.unr-lcssa:                 ; preds = %loop.i328.us, %loop.i328.us.preheader
  %n00.i347.us.lcssa.ph = phi <8 x double> [ undef, %loop.i328.us.preheader ], [ %n00.i347.us.1, %loop.i328.us ]
  %n01.i348.us.lcssa.ph = phi <8 x double> [ undef, %loop.i328.us.preheader ], [ %n01.i348.us.1, %loop.i328.us ]
  %n02.i349.us.lcssa.ph = phi <8 x double> [ undef, %loop.i328.us.preheader ], [ %n02.i349.us.1, %loop.i328.us ]
  %n03.i350.us.lcssa.ph = phi <8 x double> [ undef, %loop.i328.us.preheader ], [ %n03.i350.us.1, %loop.i328.us ]
  %k.i329.us.unr = phi i64 [ 0, %loop.i328.us.preheader ], [ %kn.i351.us.1, %loop.i328.us ]
  %r00.i330.us.unr = phi <8 x double> [ zeroinitializer, %loop.i328.us.preheader ], [ %n00.i347.us.1, %loop.i328.us ]
  %r01.i331.us.unr = phi <8 x double> [ zeroinitializer, %loop.i328.us.preheader ], [ %n01.i348.us.1, %loop.i328.us ]
  %r02.i332.us.unr = phi <8 x double> [ zeroinitializer, %loop.i328.us.preheader ], [ %n02.i349.us.1, %loop.i328.us ]
  %r03.i333.us.unr = phi <8 x double> [ zeroinitializer, %loop.i328.us.preheader ], [ %n03.i350.us.1, %loop.i328.us ]
  br i1 %lcmp.mod1098.not, label %store.i256.us, label %loop.i328.us.epil

loop.i328.us.epil:                                ; preds = %store.i256.us.loopexit.unr-lcssa
  %boff.i334.us.epil = shl i64 %k.i329.us.unr, 5
  %brow.i335.us.epil = getelementptr inbounds double, ptr %pack_buf, i64 %boff.i334.us.epil
  %bp1.i336.us.epil = getelementptr inbounds double, ptr %brow.i335.us.epil, i64 8
  %bp2.i337.us.epil = getelementptr inbounds double, ptr %brow.i335.us.epil, i64 16
  %bp3.i338.us.epil = getelementptr inbounds double, ptr %brow.i335.us.epil, i64 24
  %b0.i339.us.epil = load <8 x double>, ptr %brow.i335.us.epil, align 64
  %b1.i340.us.epil = load <8 x double>, ptr %bp1.i336.us.epil, align 64
  %b2.i341.us.epil = load <8 x double>, ptr %bp2.i337.us.epil, align 64
  %b3.i342.us.epil = load <8 x double>, ptr %bp3.i338.us.epil, align 64
  %pa0.i343.us.epil = getelementptr inbounds double, ptr %gep912.us, i64 %k.i329.us.unr
  %sa0.i344.us.epil = load double, ptr %pa0.i343.us.epil, align 8
  %ai0.i345.us.epil = insertelement <8 x double> poison, double %sa0.i344.us.epil, i64 0
  %av0.i346.us.epil = shufflevector <8 x double> %ai0.i345.us.epil, <8 x double> poison, <8 x i32> zeroinitializer
  %n00.i347.us.epil = call <8 x double> @llvm.fma.v8f64(<8 x double> %av0.i346.us.epil, <8 x double> %b0.i339.us.epil, <8 x double> %r00.i330.us.unr)
  %n01.i348.us.epil = call <8 x double> @llvm.fma.v8f64(<8 x double> %av0.i346.us.epil, <8 x double> %b1.i340.us.epil, <8 x double> %r01.i331.us.unr)
  %n02.i349.us.epil = call <8 x double> @llvm.fma.v8f64(<8 x double> %av0.i346.us.epil, <8 x double> %b2.i341.us.epil, <8 x double> %r02.i332.us.unr)
  %n03.i350.us.epil = call <8 x double> @llvm.fma.v8f64(<8 x double> %av0.i346.us.epil, <8 x double> %b3.i342.us.epil, <8 x double> %r03.i333.us.unr)
  br label %store.i256.us

store.i256.us:                                    ; preds = %loop.i328.us.epil, %store.i256.us.loopexit.unr-lcssa, %tg1_body.us
  %f00.i257.us = phi <8 x double> [ zeroinitializer, %tg1_body.us ], [ %n00.i347.us.lcssa.ph, %store.i256.us.loopexit.unr-lcssa ], [ %n00.i347.us.epil, %loop.i328.us.epil ]
  %f01.i258.us = phi <8 x double> [ zeroinitializer, %tg1_body.us ], [ %n01.i348.us.lcssa.ph, %store.i256.us.loopexit.unr-lcssa ], [ %n01.i348.us.epil, %loop.i328.us.epil ]
  %f02.i259.us = phi <8 x double> [ zeroinitializer, %tg1_body.us ], [ %n02.i349.us.lcssa.ph, %store.i256.us.loopexit.unr-lcssa ], [ %n02.i349.us.epil, %loop.i328.us.epil ]
  %f03.i260.us = phi <8 x double> [ zeroinitializer, %tg1_body.us ], [ %n03.i350.us.lcssa.ph, %store.i256.us.loopexit.unr-lcssa ], [ %n03.i350.us.epil, %loop.i328.us.epil ]
  %c01.i261.us = getelementptr inbounds double, ptr %gep910.us, i64 8
  %c02.i262.us = getelementptr inbounds double, ptr %gep910.us, i64 16
  %c03.i263.us = getelementptr inbounds double, ptr %gep910.us, i64 24
  br i1 %is0.i35.i266.us, label %m0.i.i314.us, label %check1.i36.i267.us

check1.i36.i267.us:                               ; preds = %store.i256.us
  %old.i38.i269.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %gep910.us, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  br i1 %is1.i37.i268.us, label %m1.i.i312.us, label %m2.i.i306.us

m2.i.i306.us:                                     ; preds = %check1.i36.i267.us
  %bo.i42.i273.us = fmul <8 x double> %bv.i73.i593, %old.i38.i269.us
  %v2.i43.i274.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f00.i257.us, <8 x double> %av.i66.i586, <8 x double> %bo.i42.i273.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i43.i274.us, ptr %gep910.us, i32 8, <8 x i1> %m.i)
  %old.i22.i281.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c01.i261.us, i32 8, <8 x i1> %m.i3, <8 x double> zeroinitializer)
  %bo.i26.i285.us = fmul <8 x double> %bv.i73.i593, %old.i22.i281.us
  %v2.i27.i286.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f01.i258.us, <8 x double> %av.i66.i586, <8 x double> %bo.i26.i285.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i27.i286.us, ptr nonnull %c01.i261.us, i32 8, <8 x i1> %m.i3)
  %old.i6.i293.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c02.i262.us, i32 8, <8 x i1> %m.i12, <8 x double> zeroinitializer)
  %bo.i10.i297.us = fmul <8 x double> %bv.i73.i593, %old.i6.i293.us
  %v2.i11.i298.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f02.i259.us, <8 x double> %av.i66.i586, <8 x double> %bo.i10.i297.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i11.i298.us, ptr nonnull %c02.i262.us, i32 8, <8 x i1> %m.i12)
  %old.i.i305.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c03.i263.us, i32 8, <8 x i1> %m.i9, <8 x double> zeroinitializer)
  %bo.i.i309.us = fmul <8 x double> %bv.i73.i593, %old.i.i305.us
  %v2.i.i310.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f03.i260.us, <8 x double> %av.i66.i586, <8 x double> %bo.i.i309.us)
  br label %micro_1x32_masked.exit.us

m1.i.i312.us:                                     ; preds = %check1.i36.i267.us
  %v1.i45.i325.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f00.i257.us, <8 x double> %av.i66.i586, <8 x double> %old.i38.i269.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i45.i325.us, ptr %gep910.us, i32 8, <8 x i1> %m.i)
  %old.i22.i281796.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c01.i261.us, i32 8, <8 x i1> %m.i3, <8 x double> zeroinitializer)
  %v1.i29.i321.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f01.i258.us, <8 x double> %av.i66.i586, <8 x double> %old.i22.i281796.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i29.i321.us, ptr nonnull %c01.i261.us, i32 8, <8 x i1> %m.i3)
  %old.i6.i293799.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c02.i262.us, i32 8, <8 x i1> %m.i12, <8 x double> zeroinitializer)
  %v1.i13.i317.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f02.i259.us, <8 x double> %av.i66.i586, <8 x double> %old.i6.i293799.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i13.i317.us, ptr nonnull %c02.i262.us, i32 8, <8 x i1> %m.i12)
  %old.i.i305802.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c03.i263.us, i32 8, <8 x i1> %m.i9, <8 x double> zeroinitializer)
  %v1.i.i313.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f03.i260.us, <8 x double> %av.i66.i586, <8 x double> %old.i.i305802.us)
  br label %micro_1x32_masked.exit.us

m0.i.i314.us:                                     ; preds = %store.i256.us
  %v0.i47.i327.us = fmul <8 x double> %av.i66.i586, %f00.i257.us
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i47.i327.us, ptr %gep910.us, i32 8, <8 x i1> %m.i)
  %v0.i31.i323.us = fmul <8 x double> %av.i66.i586, %f01.i258.us
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i31.i323.us, ptr nonnull %c01.i261.us, i32 8, <8 x i1> %m.i3)
  %v0.i15.i319.us = fmul <8 x double> %av.i66.i586, %f02.i259.us
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i15.i319.us, ptr nonnull %c02.i262.us, i32 8, <8 x i1> %m.i12)
  %v0.i.i315.us = fmul <8 x double> %av.i66.i586, %f03.i260.us
  br label %micro_1x32_masked.exit.us

micro_1x32_masked.exit.us:                        ; preds = %m0.i.i314.us, %m1.i.i312.us, %m2.i.i306.us
  %v0.i.i315.us.sink = phi <8 x double> [ %v0.i.i315.us, %m0.i.i314.us ], [ %v1.i.i313.us, %m1.i.i312.us ], [ %v2.i.i310.us, %m2.i.i306.us ]
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i.i315.us.sink, ptr nonnull %c03.i263.us, i32 8, <8 x i1> %m.i9)
  %ti1_n.us = add nuw nsw i64 %ti1914.us, 1
  %exitcond1033.not = icmp eq i64 %ti1_n.us, %ni64
  br i1 %exitcond1033.not, label %kc_latch.loopexit.us, label %tg1_body.us

tg1_check.preheader.us:                           ; preds = %tg4_body.us, %tg4_body.us.us981, %tg4_body.us.us, %pack_b_tail.exit85.us
  %ti.lcssa.us = phi i64 [ 0, %pack_b_tail.exit85.us ], [ %ti_p4907.us.us, %tg4_body.us.us ], [ %ti_p4907.us.us982, %tg4_body.us.us981 ], [ %ti_p4907.us, %tg4_body.us ]
  %do_tg1913.us = icmp ult i64 %ti.lcssa.us, %ni64
  br i1 %do_tg1913.us, label %tg1_body.lr.ph.us, label %kc_latch.loopexit.us

kc_latch.loopexit.us:                             ; preds = %micro_1x32_masked.exit.us, %tg1_check.preheader.us
  %kc_next.us964 = add nuw nsw i64 %kc.us937, 144
  %kc_cont.us965 = icmp ult i64 %kc_next.us964, %nk64
  %indvars.iv.next1023 = add nsw i64 %indvars.iv1022, -144
  br i1 %kc_cont.us965, label %kc_loop.us936, label %jc_latch

tg4_body.lr.ph.us:                                ; preds = %pack_b_tail.exit85.us
  %is0.i35.i196.us = and i1 %b_is_0, %is_kc0.us940
  br i1 %is0.i35.i196.us, label %tg4_body.us.us, label %tg4_body.lr.ph.us.split

tg4_body.us.us:                                   ; preds = %tg4_body.lr.ph.us, %tg4_body.us.us
  %ti_p4907.us.us = phi i64 [ %ti_p4.us.us, %tg4_body.us.us ], [ 4, %tg4_body.lr.ph.us ]
  %ti906.us.us = phi i64 [ %ti_p4907.us.us, %tg4_body.us.us ], [ 0, %tg4_body.lr.ph.us ]
  %tg_c0.us.us = mul nuw i64 %ti906.us.us, %nj64
  %gep902.us.us = getelementptr double, ptr %invariant.gep934, i64 %tg_c0.us.us
  %tg_a0.us.us = mul nuw i64 %ti906.us.us, %nk64
  %gep904.us.us = getelementptr double, ptr %invariant.gep903.us, i64 %tg_a0.us.us
  store ptr %gep904.us.us, ptr %ctx_a, align 8
  call fastcc void @micro_4x32(ptr nonnull %ctx)
  %v0.i189.us.us.us = load <8 x double>, ptr %tmp_c, align 64
  %v1.i190.us.us.us = load <8 x double>, ptr %t1.i.us.us.us, align 64
  %v2.i191.us.us.us = load <8 x double>, ptr %t2.i.us.us.us, align 64
  %v3.i192.us.us.us = load <8 x double>, ptr %t3.i.us.us.us, align 64
  %c1.i193.us.us.us = getelementptr inbounds double, ptr %gep902.us.us, i64 8
  %c2.i.us.us.us = getelementptr inbounds double, ptr %gep902.us.us, i64 16
  %c3.i.us.us.us = getelementptr inbounds double, ptr %gep902.us.us, i64 24
  %v0.i47.i254.us.us.us = fmul <8 x double> %av.i66.i586, %v0.i189.us.us.us
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i47.i254.us.us.us, ptr %gep902.us.us, i32 8, <8 x i1> %m.i)
  %v0.i31.i250.us.us.us = fmul <8 x double> %av.i66.i586, %v1.i190.us.us.us
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i31.i250.us.us.us, ptr nonnull %c1.i193.us.us.us, i32 8, <8 x i1> %m.i3)
  %v0.i15.i246.us.us.us = fmul <8 x double> %av.i66.i586, %v2.i191.us.us.us
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i15.i246.us.us.us, ptr nonnull %c2.i.us.us.us, i32 8, <8 x i1> %m.i12)
  %v0.i.i242.us.us.us = fmul <8 x double> %av.i66.i586, %v3.i192.us.us.us
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i.i242.us.us.us, ptr nonnull %c3.i.us.us.us, i32 8, <8 x i1> %m.i9)
  %crow.i.us.us.us.1 = getelementptr inbounds double, ptr %gep902.us.us, i64 %nj64
  %v0.i189.us.us.us.1 = load <8 x double>, ptr %trow.i.us.us.us.1, align 64
  %v1.i190.us.us.us.1 = load <8 x double>, ptr %t1.i.us.us.us.1, align 64
  %v2.i191.us.us.us.1 = load <8 x double>, ptr %t2.i.us.us.us.1, align 64
  %v3.i192.us.us.us.1 = load <8 x double>, ptr %t3.i.us.us.us.1, align 64
  %c1.i193.us.us.us.1 = getelementptr inbounds double, ptr %crow.i.us.us.us.1, i64 8
  %c2.i.us.us.us.1 = getelementptr inbounds double, ptr %crow.i.us.us.us.1, i64 16
  %c3.i.us.us.us.1 = getelementptr inbounds double, ptr %crow.i.us.us.us.1, i64 24
  %v0.i47.i254.us.us.us.1 = fmul <8 x double> %av.i66.i586, %v0.i189.us.us.us.1
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i47.i254.us.us.us.1, ptr %crow.i.us.us.us.1, i32 8, <8 x i1> %m.i)
  %v0.i31.i250.us.us.us.1 = fmul <8 x double> %av.i66.i586, %v1.i190.us.us.us.1
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i31.i250.us.us.us.1, ptr nonnull %c1.i193.us.us.us.1, i32 8, <8 x i1> %m.i3)
  %v0.i15.i246.us.us.us.1 = fmul <8 x double> %av.i66.i586, %v2.i191.us.us.us.1
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i15.i246.us.us.us.1, ptr nonnull %c2.i.us.us.us.1, i32 8, <8 x i1> %m.i12)
  %v0.i.i242.us.us.us.1 = fmul <8 x double> %av.i66.i586, %v3.i192.us.us.us.1
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i.i242.us.us.us.1, ptr nonnull %c3.i.us.us.us.1, i32 8, <8 x i1> %m.i9)
  %crow.i.us.us.us.2 = getelementptr inbounds double, ptr %gep902.us.us, i64 %coff.i.us.us.us.2
  %v0.i189.us.us.us.2 = load <8 x double>, ptr %trow.i.us.us.us.2, align 64
  %v1.i190.us.us.us.2 = load <8 x double>, ptr %t1.i.us.us.us.2, align 64
  %v2.i191.us.us.us.2 = load <8 x double>, ptr %t2.i.us.us.us.2, align 64
  %v3.i192.us.us.us.2 = load <8 x double>, ptr %t3.i.us.us.us.2, align 64
  %c1.i193.us.us.us.2 = getelementptr inbounds double, ptr %crow.i.us.us.us.2, i64 8
  %c2.i.us.us.us.2 = getelementptr inbounds double, ptr %crow.i.us.us.us.2, i64 16
  %c3.i.us.us.us.2 = getelementptr inbounds double, ptr %crow.i.us.us.us.2, i64 24
  %v0.i47.i254.us.us.us.2 = fmul <8 x double> %av.i66.i586, %v0.i189.us.us.us.2
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i47.i254.us.us.us.2, ptr %crow.i.us.us.us.2, i32 8, <8 x i1> %m.i)
  %v0.i31.i250.us.us.us.2 = fmul <8 x double> %av.i66.i586, %v1.i190.us.us.us.2
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i31.i250.us.us.us.2, ptr nonnull %c1.i193.us.us.us.2, i32 8, <8 x i1> %m.i3)
  %v0.i15.i246.us.us.us.2 = fmul <8 x double> %av.i66.i586, %v2.i191.us.us.us.2
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i15.i246.us.us.us.2, ptr nonnull %c2.i.us.us.us.2, i32 8, <8 x i1> %m.i12)
  %v0.i.i242.us.us.us.2 = fmul <8 x double> %av.i66.i586, %v3.i192.us.us.us.2
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i.i242.us.us.us.2, ptr nonnull %c3.i.us.us.us.2, i32 8, <8 x i1> %m.i9)
  %crow.i.us.us.us.3 = getelementptr inbounds double, ptr %gep902.us.us, i64 %coff.i.us.us.us.3
  %v0.i189.us.us.us.3 = load <8 x double>, ptr %trow.i.us.us.us.3, align 64
  %v1.i190.us.us.us.3 = load <8 x double>, ptr %t1.i.us.us.us.3, align 64
  %v2.i191.us.us.us.3 = load <8 x double>, ptr %t2.i.us.us.us.3, align 64
  %v3.i192.us.us.us.3 = load <8 x double>, ptr %t3.i.us.us.us.3, align 64
  %c1.i193.us.us.us.3 = getelementptr inbounds double, ptr %crow.i.us.us.us.3, i64 8
  %c2.i.us.us.us.3 = getelementptr inbounds double, ptr %crow.i.us.us.us.3, i64 16
  %c3.i.us.us.us.3 = getelementptr inbounds double, ptr %crow.i.us.us.us.3, i64 24
  %v0.i47.i254.us.us.us.3 = fmul <8 x double> %av.i66.i586, %v0.i189.us.us.us.3
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i47.i254.us.us.us.3, ptr %crow.i.us.us.us.3, i32 8, <8 x i1> %m.i)
  %v0.i31.i250.us.us.us.3 = fmul <8 x double> %av.i66.i586, %v1.i190.us.us.us.3
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i31.i250.us.us.us.3, ptr nonnull %c1.i193.us.us.us.3, i32 8, <8 x i1> %m.i3)
  %v0.i15.i246.us.us.us.3 = fmul <8 x double> %av.i66.i586, %v2.i191.us.us.us.3
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i15.i246.us.us.us.3, ptr nonnull %c2.i.us.us.us.3, i32 8, <8 x i1> %m.i12)
  %v0.i.i242.us.us.us.3 = fmul <8 x double> %av.i66.i586, %v3.i192.us.us.us.3
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i.i242.us.us.us.3, ptr nonnull %c3.i.us.us.us.3, i32 8, <8 x i1> %m.i9)
  %ti_p4.us.us = add nuw nsw i64 %ti_p4907.us.us, 4
  %do_tg4.not.us.us = icmp ugt i64 %ti_p4.us.us, %ni64
  br i1 %do_tg4.not.us.us, label %tg1_check.preheader.us, label %tg4_body.us.us

tg4_body.lr.ph.us.split:                          ; preds = %tg4_body.lr.ph.us
  %is1.i37.i198.us = icmp eq i64 %cur_bm.us941, 1
  br i1 %is1.i37.i198.us, label %tg4_body.us.us981, label %tg4_body.us

tg4_body.us.us981:                                ; preds = %tg4_body.lr.ph.us.split, %tg4_body.us.us981
  %ti_p4907.us.us982 = phi i64 [ %ti_p4.us.us988, %tg4_body.us.us981 ], [ 4, %tg4_body.lr.ph.us.split ]
  %ti906.us.us983 = phi i64 [ %ti_p4907.us.us982, %tg4_body.us.us981 ], [ 0, %tg4_body.lr.ph.us.split ]
  %tg_c0.us.us984 = mul nuw i64 %ti906.us.us983, %nj64
  %gep902.us.us985 = getelementptr double, ptr %invariant.gep934, i64 %tg_c0.us.us984
  %tg_a0.us.us986 = mul nuw i64 %ti906.us.us983, %nk64
  %gep904.us.us987 = getelementptr double, ptr %invariant.gep903.us, i64 %tg_a0.us.us986
  store ptr %gep904.us.us987, ptr %ctx_a, align 8
  call fastcc void @micro_4x32(ptr nonnull %ctx)
  %v0.i189.us891.us.us = load <8 x double>, ptr %tmp_c, align 64
  %v1.i190.us892.us.us = load <8 x double>, ptr %t1.i.us888.us.us, align 64
  %v2.i191.us893.us.us = load <8 x double>, ptr %t2.i.us889.us.us, align 64
  %v3.i192.us894.us.us = load <8 x double>, ptr %t3.i.us890.us.us, align 64
  %c1.i193.us895.us.us = getelementptr inbounds double, ptr %gep902.us.us985, i64 8
  %c2.i.us896.us.us = getelementptr inbounds double, ptr %gep902.us.us985, i64 16
  %c3.i.us897.us.us = getelementptr inbounds double, ptr %gep902.us.us985, i64 24
  %old.i38.i199.us.us.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %gep902.us.us985, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  %v1.i45.i252.us.us.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %v0.i189.us891.us.us, <8 x double> %av.i66.i586, <8 x double> %old.i38.i199.us.us.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i45.i252.us.us.us, ptr %gep902.us.us985, i32 8, <8 x i1> %m.i)
  %old.i22.i210787.us.us.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c1.i193.us895.us.us, i32 8, <8 x i1> %m.i3, <8 x double> zeroinitializer)
  %v1.i29.i248.us.us.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %v1.i190.us892.us.us, <8 x double> %av.i66.i586, <8 x double> %old.i22.i210787.us.us.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i29.i248.us.us.us, ptr nonnull %c1.i193.us895.us.us, i32 8, <8 x i1> %m.i3)
  %old.i6.i221790.us.us.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c2.i.us896.us.us, i32 8, <8 x i1> %m.i12, <8 x double> zeroinitializer)
  %v1.i13.i244.us.us.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %v2.i191.us893.us.us, <8 x double> %av.i66.i586, <8 x double> %old.i6.i221790.us.us.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i13.i244.us.us.us, ptr nonnull %c2.i.us896.us.us, i32 8, <8 x i1> %m.i12)
  %old.i.i232793.us.us.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c3.i.us897.us.us, i32 8, <8 x i1> %m.i9, <8 x double> zeroinitializer)
  %v1.i.i240.us.us.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %v3.i192.us894.us.us, <8 x double> %av.i66.i586, <8 x double> %old.i.i232793.us.us.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i.i240.us.us.us, ptr nonnull %c3.i.us897.us.us, i32 8, <8 x i1> %m.i9)
  %crow.i.us885.us.us.1 = getelementptr inbounds double, ptr %gep902.us.us985, i64 %nj64
  %v0.i189.us891.us.us.1 = load <8 x double>, ptr %trow.i.us887.us.us.1, align 64
  %v1.i190.us892.us.us.1 = load <8 x double>, ptr %t1.i.us888.us.us.1, align 64
  %v2.i191.us893.us.us.1 = load <8 x double>, ptr %t2.i.us889.us.us.1, align 64
  %v3.i192.us894.us.us.1 = load <8 x double>, ptr %t3.i.us890.us.us.1, align 64
  %c1.i193.us895.us.us.1 = getelementptr inbounds double, ptr %crow.i.us885.us.us.1, i64 8
  %c2.i.us896.us.us.1 = getelementptr inbounds double, ptr %crow.i.us885.us.us.1, i64 16
  %c3.i.us897.us.us.1 = getelementptr inbounds double, ptr %crow.i.us885.us.us.1, i64 24
  %old.i38.i199.us.us.us.1 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %crow.i.us885.us.us.1, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  %v1.i45.i252.us.us.us.1 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v0.i189.us891.us.us.1, <8 x double> %av.i66.i586, <8 x double> %old.i38.i199.us.us.us.1)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i45.i252.us.us.us.1, ptr %crow.i.us885.us.us.1, i32 8, <8 x i1> %m.i)
  %old.i22.i210787.us.us.us.1 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c1.i193.us895.us.us.1, i32 8, <8 x i1> %m.i3, <8 x double> zeroinitializer)
  %v1.i29.i248.us.us.us.1 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v1.i190.us892.us.us.1, <8 x double> %av.i66.i586, <8 x double> %old.i22.i210787.us.us.us.1)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i29.i248.us.us.us.1, ptr nonnull %c1.i193.us895.us.us.1, i32 8, <8 x i1> %m.i3)
  %old.i6.i221790.us.us.us.1 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c2.i.us896.us.us.1, i32 8, <8 x i1> %m.i12, <8 x double> zeroinitializer)
  %v1.i13.i244.us.us.us.1 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v2.i191.us893.us.us.1, <8 x double> %av.i66.i586, <8 x double> %old.i6.i221790.us.us.us.1)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i13.i244.us.us.us.1, ptr nonnull %c2.i.us896.us.us.1, i32 8, <8 x i1> %m.i12)
  %old.i.i232793.us.us.us.1 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c3.i.us897.us.us.1, i32 8, <8 x i1> %m.i9, <8 x double> zeroinitializer)
  %v1.i.i240.us.us.us.1 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v3.i192.us894.us.us.1, <8 x double> %av.i66.i586, <8 x double> %old.i.i232793.us.us.us.1)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i.i240.us.us.us.1, ptr nonnull %c3.i.us897.us.us.1, i32 8, <8 x i1> %m.i9)
  %crow.i.us885.us.us.2 = getelementptr inbounds double, ptr %gep902.us.us985, i64 %coff.i.us884.us.us.2
  %v0.i189.us891.us.us.2 = load <8 x double>, ptr %trow.i.us887.us.us.2, align 64
  %v1.i190.us892.us.us.2 = load <8 x double>, ptr %t1.i.us888.us.us.2, align 64
  %v2.i191.us893.us.us.2 = load <8 x double>, ptr %t2.i.us889.us.us.2, align 64
  %v3.i192.us894.us.us.2 = load <8 x double>, ptr %t3.i.us890.us.us.2, align 64
  %c1.i193.us895.us.us.2 = getelementptr inbounds double, ptr %crow.i.us885.us.us.2, i64 8
  %c2.i.us896.us.us.2 = getelementptr inbounds double, ptr %crow.i.us885.us.us.2, i64 16
  %c3.i.us897.us.us.2 = getelementptr inbounds double, ptr %crow.i.us885.us.us.2, i64 24
  %old.i38.i199.us.us.us.2 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %crow.i.us885.us.us.2, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  %v1.i45.i252.us.us.us.2 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v0.i189.us891.us.us.2, <8 x double> %av.i66.i586, <8 x double> %old.i38.i199.us.us.us.2)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i45.i252.us.us.us.2, ptr %crow.i.us885.us.us.2, i32 8, <8 x i1> %m.i)
  %old.i22.i210787.us.us.us.2 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c1.i193.us895.us.us.2, i32 8, <8 x i1> %m.i3, <8 x double> zeroinitializer)
  %v1.i29.i248.us.us.us.2 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v1.i190.us892.us.us.2, <8 x double> %av.i66.i586, <8 x double> %old.i22.i210787.us.us.us.2)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i29.i248.us.us.us.2, ptr nonnull %c1.i193.us895.us.us.2, i32 8, <8 x i1> %m.i3)
  %old.i6.i221790.us.us.us.2 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c2.i.us896.us.us.2, i32 8, <8 x i1> %m.i12, <8 x double> zeroinitializer)
  %v1.i13.i244.us.us.us.2 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v2.i191.us893.us.us.2, <8 x double> %av.i66.i586, <8 x double> %old.i6.i221790.us.us.us.2)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i13.i244.us.us.us.2, ptr nonnull %c2.i.us896.us.us.2, i32 8, <8 x i1> %m.i12)
  %old.i.i232793.us.us.us.2 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c3.i.us897.us.us.2, i32 8, <8 x i1> %m.i9, <8 x double> zeroinitializer)
  %v1.i.i240.us.us.us.2 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v3.i192.us894.us.us.2, <8 x double> %av.i66.i586, <8 x double> %old.i.i232793.us.us.us.2)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i.i240.us.us.us.2, ptr nonnull %c3.i.us897.us.us.2, i32 8, <8 x i1> %m.i9)
  %crow.i.us885.us.us.3 = getelementptr inbounds double, ptr %gep902.us.us985, i64 %coff.i.us884.us.us.3
  %v0.i189.us891.us.us.3 = load <8 x double>, ptr %trow.i.us887.us.us.3, align 64
  %v1.i190.us892.us.us.3 = load <8 x double>, ptr %t1.i.us888.us.us.3, align 64
  %v2.i191.us893.us.us.3 = load <8 x double>, ptr %t2.i.us889.us.us.3, align 64
  %v3.i192.us894.us.us.3 = load <8 x double>, ptr %t3.i.us890.us.us.3, align 64
  %c1.i193.us895.us.us.3 = getelementptr inbounds double, ptr %crow.i.us885.us.us.3, i64 8
  %c2.i.us896.us.us.3 = getelementptr inbounds double, ptr %crow.i.us885.us.us.3, i64 16
  %c3.i.us897.us.us.3 = getelementptr inbounds double, ptr %crow.i.us885.us.us.3, i64 24
  %old.i38.i199.us.us.us.3 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %crow.i.us885.us.us.3, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  %v1.i45.i252.us.us.us.3 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v0.i189.us891.us.us.3, <8 x double> %av.i66.i586, <8 x double> %old.i38.i199.us.us.us.3)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i45.i252.us.us.us.3, ptr %crow.i.us885.us.us.3, i32 8, <8 x i1> %m.i)
  %old.i22.i210787.us.us.us.3 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c1.i193.us895.us.us.3, i32 8, <8 x i1> %m.i3, <8 x double> zeroinitializer)
  %v1.i29.i248.us.us.us.3 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v1.i190.us892.us.us.3, <8 x double> %av.i66.i586, <8 x double> %old.i22.i210787.us.us.us.3)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i29.i248.us.us.us.3, ptr nonnull %c1.i193.us895.us.us.3, i32 8, <8 x i1> %m.i3)
  %old.i6.i221790.us.us.us.3 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c2.i.us896.us.us.3, i32 8, <8 x i1> %m.i12, <8 x double> zeroinitializer)
  %v1.i13.i244.us.us.us.3 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v2.i191.us893.us.us.3, <8 x double> %av.i66.i586, <8 x double> %old.i6.i221790.us.us.us.3)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i13.i244.us.us.us.3, ptr nonnull %c2.i.us896.us.us.3, i32 8, <8 x i1> %m.i12)
  %old.i.i232793.us.us.us.3 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c3.i.us897.us.us.3, i32 8, <8 x i1> %m.i9, <8 x double> zeroinitializer)
  %v1.i.i240.us.us.us.3 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v3.i192.us894.us.us.3, <8 x double> %av.i66.i586, <8 x double> %old.i.i232793.us.us.us.3)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i.i240.us.us.us.3, ptr nonnull %c3.i.us897.us.us.3, i32 8, <8 x i1> %m.i9)
  %ti_p4.us.us988 = add nuw nsw i64 %ti_p4907.us.us982, 4
  %do_tg4.not.us.us989 = icmp ugt i64 %ti_p4.us.us988, %ni64
  br i1 %do_tg4.not.us.us989, label %tg1_check.preheader.us, label %tg4_body.us.us981

tg1_body.lr.ph.us:                                ; preds = %tg1_check.preheader.us
  %is0.i35.i266.us = and i1 %b_is_0, %is_kc0.us940
  %is1.i37.i268.us = icmp eq i64 %cur_bm.us941, 1
  %xtraiter1096 = and i64 %smax1095, 1
  %4 = icmp slt i64 %indvars.iv1022, 2
  %unroll_iter1103 = and i64 %smax1095, 254
  %lcmp.mod1098.not = icmp eq i64 %xtraiter1096, 0
  br label %tg1_body.us

jc_loop.split.split:                              ; preds = %jc_loop.split
  br i1 %is_gt8, label %kc_loop.us970, label %kc_loop

kc_loop.us970:                                    ; preds = %jc_loop.split.split, %kc_latch.loopexit855.us
  %indvars.iv1010 = phi i64 [ %indvars.iv.next1011, %kc_latch.loopexit855.us ], [ %nk64, %jc_loop.split.split ]
  %kc.us971 = phi i64 [ %kc_next.us979, %kc_latch.loopexit855.us ], [ 0, %jc_loop.split.split ]
  %smin1078 = call i64 @llvm.smin.i64(i64 %indvars.iv1010, i64 144)
  %smax1079 = call i64 @llvm.smax.i64(i64 %smin1078, i64 1)
  %smin1071 = call i64 @llvm.smin.i64(i64 %indvars.iv1010, i64 144)
  %smax1072 = call i64 @llvm.smax.i64(i64 %smin1071, i64 1)
  %smin1018 = call i64 @llvm.smin.i64(i64 %indvars.iv1010, i64 144)
  %smax1019 = call i64 @llvm.smax.i64(i64 %smin1018, i64 1)
  %is_kc0.us974 = icmp eq i64 %kc.us971, 0
  %cur_bm.us975 = select i1 %is_kc0.us974, i64 %beta_mode, i64 1
  %b_row_off.us976 = mul nuw i64 %kc.us971, %nj64
  %gep933.us977 = getelementptr double, ptr %invariant.gep932, i64 %b_row_off.us976
  %ok.i32.us = icmp ult i64 %kc.us971, %nk64
  br i1 %ok.i32.us, label %loop.i49.us.preheader, label %pack_b_tail.exit58.us

loop.i49.us.preheader:                            ; preds = %kc_loop.us970
  %xtraiter1073 = and i64 %smax1072, 1
  %5 = icmp slt i64 %indvars.iv1010, 2
  br i1 %5, label %pack_b_tail.exit58.us.loopexit.unr-lcssa, label %loop.i49.us.preheader.new

loop.i49.us.preheader.new:                        ; preds = %loop.i49.us.preheader
  %unroll_iter1076 = and i64 %smax1072, 254
  br label %loop.i49.us

loop.i49.us:                                      ; preds = %loop.i49.us, %loop.i49.us.preheader.new
  %k.i50.us = phi i64 [ 0, %loop.i49.us.preheader.new ], [ %kn.i56.us.1, %loop.i49.us ]
  %niter1077 = phi i64 [ 0, %loop.i49.us.preheader.new ], [ %niter1077.next.1, %loop.i49.us ]
  %soff.i51.us = mul nuw nsw i64 %k.i50.us, %nj64
  %srow.i52.us = getelementptr inbounds double, ptr %gep933.us977, i64 %soff.i51.us
  %doff.i53.us = shl i64 %k.i50.us, 4
  %drow.i54.us = getelementptr inbounds double, ptr %pack_buf, i64 %doff.i53.us
  %v0.i55.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %srow.i52.us, i32 8, <8 x i1> %m.i9.i, <8 x double> zeroinitializer)
  store <8 x double> %v0.i55.us, ptr %drow.i54.us, align 64
  %s1a.i.us = getelementptr inbounds double, ptr %srow.i52.us, i64 8
  %d1a.i.us = getelementptr inbounds double, ptr %drow.i54.us, i64 8
  %v1a.i.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %s1a.i.us, i32 8, <8 x i1> %m.i6.i40, <8 x double> zeroinitializer)
  store <8 x double> %v1a.i.us, ptr %d1a.i.us, align 64
  %kn.i56.us = or disjoint i64 %k.i50.us, 1
  %soff.i51.us.1 = mul nuw nsw i64 %kn.i56.us, %nj64
  %srow.i52.us.1 = getelementptr inbounds double, ptr %gep933.us977, i64 %soff.i51.us.1
  %doff.i53.us.1 = shl i64 %kn.i56.us, 4
  %drow.i54.us.1 = getelementptr inbounds double, ptr %pack_buf, i64 %doff.i53.us.1
  %v0.i55.us.1 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %srow.i52.us.1, i32 8, <8 x i1> %m.i9.i, <8 x double> zeroinitializer)
  store <8 x double> %v0.i55.us.1, ptr %drow.i54.us.1, align 64
  %s1a.i.us.1 = getelementptr inbounds double, ptr %srow.i52.us.1, i64 8
  %d1a.i.us.1 = getelementptr inbounds double, ptr %drow.i54.us.1, i64 8
  %v1a.i.us.1 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %s1a.i.us.1, i32 8, <8 x i1> %m.i6.i40, <8 x double> zeroinitializer)
  store <8 x double> %v1a.i.us.1, ptr %d1a.i.us.1, align 64
  %kn.i56.us.1 = add nuw nsw i64 %k.i50.us, 2
  %niter1077.next.1 = add i64 %niter1077, 2
  %niter1077.ncmp.1 = icmp eq i64 %niter1077.next.1, %unroll_iter1076
  br i1 %niter1077.ncmp.1, label %pack_b_tail.exit58.us.loopexit.unr-lcssa, label %loop.i49.us

pack_b_tail.exit58.us.loopexit.unr-lcssa:         ; preds = %loop.i49.us, %loop.i49.us.preheader
  %k.i50.us.unr = phi i64 [ 0, %loop.i49.us.preheader ], [ %kn.i56.us.1, %loop.i49.us ]
  %lcmp.mod1075.not = icmp eq i64 %xtraiter1073, 0
  br i1 %lcmp.mod1075.not, label %pack_b_tail.exit58.us, label %loop.i49.us.epil

loop.i49.us.epil:                                 ; preds = %pack_b_tail.exit58.us.loopexit.unr-lcssa
  %soff.i51.us.epil = mul nuw nsw i64 %k.i50.us.unr, %nj64
  %srow.i52.us.epil = getelementptr inbounds double, ptr %gep933.us977, i64 %soff.i51.us.epil
  %doff.i53.us.epil = shl i64 %k.i50.us.unr, 4
  %drow.i54.us.epil = getelementptr inbounds double, ptr %pack_buf, i64 %doff.i53.us.epil
  %v0.i55.us.epil = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %srow.i52.us.epil, i32 8, <8 x i1> %m.i9.i, <8 x double> zeroinitializer)
  store <8 x double> %v0.i55.us.epil, ptr %drow.i54.us.epil, align 64
  %s1a.i.us.epil = getelementptr inbounds double, ptr %srow.i52.us.epil, i64 8
  %d1a.i.us.epil = getelementptr inbounds double, ptr %drow.i54.us.epil, i64 8
  %v1a.i.us.epil = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %s1a.i.us.epil, i32 8, <8 x i1> %m.i6.i40, <8 x double> zeroinitializer)
  store <8 x double> %v1a.i.us.epil, ptr %d1a.i.us.epil, align 64
  br label %pack_b_tail.exit58.us

pack_b_tail.exit58.us:                            ; preds = %loop.i49.us.epil, %pack_b_tail.exit58.us.loopexit.unr-lcssa, %kc_loop.us970
  %invariant.gep870.us = getelementptr double, ptr %A, i64 %kc.us971
  br i1 %do_sg6.not859, label %mg1_check.preheader.us, label %mg6_body.lr.ph.us

mg6_body.us:                                      ; preds = %mg6_body.lr.ph.us, %micro_6x16_masked.exit.us
  %mi_p6874.us = phi i64 [ 6, %mg6_body.lr.ph.us ], [ %mi_p6.us, %micro_6x16_masked.exit.us ]
  %mi873.us = phi i64 [ 0, %mg6_body.lr.ph.us ], [ %mi_p6874.us, %micro_6x16_masked.exit.us ]
  %mg_c0.us = mul nuw i64 %mi873.us, %nj64
  %gep869.us = getelementptr double, ptr %invariant.gep934, i64 %mg_c0.us
  %mg_a0.us = mul nuw i64 %mi873.us, %nk64
  %gep871.us = getelementptr double, ptr %invariant.gep870.us, i64 %mg_a0.us
  %a1.i353.us = getelementptr inbounds double, ptr %gep871.us, i64 %nk64
  %a2.i.us = getelementptr inbounds double, ptr %a1.i353.us, i64 %nk64
  %a3.i.us = getelementptr inbounds double, ptr %a2.i.us, i64 %nk64
  %a4.i.us = getelementptr inbounds double, ptr %a3.i.us, i64 %nk64
  %a5.i.us = getelementptr inbounds double, ptr %a4.i.us, i64 %nk64
  br i1 %ok.i32.us, label %loop.i487.us, label %store.i355.us

loop.i487.us:                                     ; preds = %mg6_body.us, %loop.i487.us
  %k.i488.us = phi i64 [ %kn.i511.us, %loop.i487.us ], [ 0, %mg6_body.us ]
  %r00.i489.us = phi <8 x double> [ %n00.i507.us, %loop.i487.us ], [ zeroinitializer, %mg6_body.us ]
  %r01.i490.us = phi <8 x double> [ %n01.i508.us, %loop.i487.us ], [ zeroinitializer, %mg6_body.us ]
  %r10.i491.us = phi <8 x double> [ %n10.i509.us, %loop.i487.us ], [ zeroinitializer, %mg6_body.us ]
  %r11.i492.us = phi <8 x double> [ %n11.i510.us, %loop.i487.us ], [ zeroinitializer, %mg6_body.us ]
  %r20.i.us = phi <8 x double> [ %n20.i.us, %loop.i487.us ], [ zeroinitializer, %mg6_body.us ]
  %r21.i.us = phi <8 x double> [ %n21.i.us, %loop.i487.us ], [ zeroinitializer, %mg6_body.us ]
  %r30.i.us = phi <8 x double> [ %n30.i.us, %loop.i487.us ], [ zeroinitializer, %mg6_body.us ]
  %r31.i.us = phi <8 x double> [ %n31.i.us, %loop.i487.us ], [ zeroinitializer, %mg6_body.us ]
  %r40.i.us = phi <8 x double> [ %n40.i.us, %loop.i487.us ], [ zeroinitializer, %mg6_body.us ]
  %r41.i.us = phi <8 x double> [ %n41.i.us, %loop.i487.us ], [ zeroinitializer, %mg6_body.us ]
  %r50.i.us = phi <8 x double> [ %n50.i.us, %loop.i487.us ], [ zeroinitializer, %mg6_body.us ]
  %r51.i.us = phi <8 x double> [ %n51.i.us, %loop.i487.us ], [ zeroinitializer, %mg6_body.us ]
  %boff.i493.us = shl i64 %k.i488.us, 4
  %brow.i494.us = getelementptr inbounds double, ptr %pack_buf, i64 %boff.i493.us
  %bp1.i495.us = getelementptr inbounds double, ptr %brow.i494.us, i64 8
  %b0.i496.us = load <8 x double>, ptr %brow.i494.us, align 64
  %b1.i497.us = load <8 x double>, ptr %bp1.i495.us, align 64
  %pa0.i498.us = getelementptr inbounds double, ptr %gep871.us, i64 %k.i488.us
  %pa1.i499.us = getelementptr inbounds double, ptr %a1.i353.us, i64 %k.i488.us
  %pa2.i.us = getelementptr inbounds double, ptr %a2.i.us, i64 %k.i488.us
  %pa3.i.us = getelementptr inbounds double, ptr %a3.i.us, i64 %k.i488.us
  %pa4.i.us = getelementptr inbounds double, ptr %a4.i.us, i64 %k.i488.us
  %pa5.i.us = getelementptr inbounds double, ptr %a5.i.us, i64 %k.i488.us
  %s0.i.us = load double, ptr %pa0.i498.us, align 8
  %s1.i500.us = load double, ptr %pa1.i499.us, align 8
  %s2.i501.us = load double, ptr %pa2.i.us, align 8
  %s3.i502.us = load double, ptr %pa3.i.us, align 8
  %s4.i.us = load double, ptr %pa4.i.us, align 8
  %s5.i.us = load double, ptr %pa5.i.us, align 8
  %i0.i.us = insertelement <8 x double> poison, double %s0.i.us, i64 0
  %v0.i503.us = shufflevector <8 x double> %i0.i.us, <8 x double> poison, <8 x i32> zeroinitializer
  %i1.i.us = insertelement <8 x double> poison, double %s1.i500.us, i64 0
  %v1.i504.us = shufflevector <8 x double> %i1.i.us, <8 x double> poison, <8 x i32> zeroinitializer
  %i2.i.us = insertelement <8 x double> poison, double %s2.i501.us, i64 0
  %v2.i505.us = shufflevector <8 x double> %i2.i.us, <8 x double> poison, <8 x i32> zeroinitializer
  %i3.i.us = insertelement <8 x double> poison, double %s3.i502.us, i64 0
  %v3.i506.us = shufflevector <8 x double> %i3.i.us, <8 x double> poison, <8 x i32> zeroinitializer
  %i4.i.us = insertelement <8 x double> poison, double %s4.i.us, i64 0
  %v4.i.us = shufflevector <8 x double> %i4.i.us, <8 x double> poison, <8 x i32> zeroinitializer
  %i5.i.us = insertelement <8 x double> poison, double %s5.i.us, i64 0
  %v5.i.us = shufflevector <8 x double> %i5.i.us, <8 x double> poison, <8 x i32> zeroinitializer
  %n00.i507.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %v0.i503.us, <8 x double> %b0.i496.us, <8 x double> %r00.i489.us)
  %n01.i508.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %v0.i503.us, <8 x double> %b1.i497.us, <8 x double> %r01.i490.us)
  %n10.i509.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %v1.i504.us, <8 x double> %b0.i496.us, <8 x double> %r10.i491.us)
  %n11.i510.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %v1.i504.us, <8 x double> %b1.i497.us, <8 x double> %r11.i492.us)
  %n20.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %v2.i505.us, <8 x double> %b0.i496.us, <8 x double> %r20.i.us)
  %n21.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %v2.i505.us, <8 x double> %b1.i497.us, <8 x double> %r21.i.us)
  %n30.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %v3.i506.us, <8 x double> %b0.i496.us, <8 x double> %r30.i.us)
  %n31.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %v3.i506.us, <8 x double> %b1.i497.us, <8 x double> %r31.i.us)
  %n40.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %v4.i.us, <8 x double> %b0.i496.us, <8 x double> %r40.i.us)
  %n41.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %v4.i.us, <8 x double> %b1.i497.us, <8 x double> %r41.i.us)
  %n50.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %v5.i.us, <8 x double> %b0.i496.us, <8 x double> %r50.i.us)
  %n51.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %v5.i.us, <8 x double> %b1.i497.us, <8 x double> %r51.i.us)
  %kn.i511.us = add nuw nsw i64 %k.i488.us, 1
  %exitcond1017.not = icmp eq i64 %kn.i511.us, %smax1019
  br i1 %exitcond1017.not, label %store.i355.us, label %loop.i487.us

store.i355.us:                                    ; preds = %loop.i487.us, %mg6_body.us
  %f00.i356.us = phi <8 x double> [ zeroinitializer, %mg6_body.us ], [ %n00.i507.us, %loop.i487.us ]
  %f01.i357.us = phi <8 x double> [ zeroinitializer, %mg6_body.us ], [ %n01.i508.us, %loop.i487.us ]
  %f10.i358.us = phi <8 x double> [ zeroinitializer, %mg6_body.us ], [ %n10.i509.us, %loop.i487.us ]
  %f11.i359.us = phi <8 x double> [ zeroinitializer, %mg6_body.us ], [ %n11.i510.us, %loop.i487.us ]
  %f20.i.us = phi <8 x double> [ zeroinitializer, %mg6_body.us ], [ %n20.i.us, %loop.i487.us ]
  %f21.i.us = phi <8 x double> [ zeroinitializer, %mg6_body.us ], [ %n21.i.us, %loop.i487.us ]
  %f30.i.us = phi <8 x double> [ zeroinitializer, %mg6_body.us ], [ %n30.i.us, %loop.i487.us ]
  %f31.i.us = phi <8 x double> [ zeroinitializer, %mg6_body.us ], [ %n31.i.us, %loop.i487.us ]
  %f40.i.us = phi <8 x double> [ zeroinitializer, %mg6_body.us ], [ %n40.i.us, %loop.i487.us ]
  %f41.i.us = phi <8 x double> [ zeroinitializer, %mg6_body.us ], [ %n41.i.us, %loop.i487.us ]
  %f50.i.us = phi <8 x double> [ zeroinitializer, %mg6_body.us ], [ %n50.i.us, %loop.i487.us ]
  %f51.i.us = phi <8 x double> [ zeroinitializer, %mg6_body.us ], [ %n51.i.us, %loop.i487.us ]
  %c1.i360.us = getelementptr inbounds double, ptr %gep869.us, i64 %nj64
  %c2.i361.us = getelementptr inbounds double, ptr %c1.i360.us, i64 %nj64
  %c3.i362.us = getelementptr inbounds double, ptr %c2.i361.us, i64 %nj64
  %c4.i.us = getelementptr inbounds double, ptr %c3.i362.us, i64 %nj64
  %c5.i.us = getelementptr inbounds double, ptr %c4.i.us, i64 %nj64
  %c0b.i.us = getelementptr inbounds double, ptr %gep869.us, i64 8
  %c1b.i.us = getelementptr inbounds double, ptr %c1.i360.us, i64 8
  %c2b.i.us = getelementptr inbounds double, ptr %c2.i361.us, i64 8
  %c3b.i.us = getelementptr inbounds double, ptr %c3.i362.us, i64 8
  %c4b.i.us = getelementptr inbounds double, ptr %c4.i.us, i64 8
  %c5b.i.us = getelementptr inbounds double, ptr %c5.i.us, i64 8
  br i1 %is0.i163.i.us, label %m0.i.i457.us, label %check1.i164.i.us

check1.i164.i.us:                                 ; preds = %store.i355.us
  %old.i166.i.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %gep869.us, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  br i1 %is1.i165.i.us, label %m1.i.i455.us, label %m2.i.i449.us

m2.i.i449.us:                                     ; preds = %check1.i164.i.us
  %bo.i170.i.us = fmul <8 x double> %bv.i73.i593, %old.i166.i.us
  %v2.i171.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f00.i356.us, <8 x double> %av.i66.i586, <8 x double> %bo.i170.i.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i171.i.us, ptr %gep869.us, i32 8, <8 x i1> %m.i)
  %old.i150.i.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c0b.i.us, i32 8, <8 x i1> %m.i3, <8 x double> zeroinitializer)
  %bo.i154.i.us = fmul <8 x double> %bv.i73.i593, %old.i150.i.us
  %v2.i155.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f01.i357.us, <8 x double> %av.i66.i586, <8 x double> %bo.i154.i.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i155.i.us, ptr nonnull %c0b.i.us, i32 8, <8 x i1> %m.i3)
  %old.i134.i.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %c1.i360.us, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  %bo.i138.i.us = fmul <8 x double> %bv.i73.i593, %old.i134.i.us
  %v2.i139.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f10.i358.us, <8 x double> %av.i66.i586, <8 x double> %bo.i138.i.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i139.i.us, ptr %c1.i360.us, i32 8, <8 x i1> %m.i)
  %old.i118.i.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c1b.i.us, i32 8, <8 x i1> %m.i3, <8 x double> zeroinitializer)
  %bo.i122.i.us = fmul <8 x double> %bv.i73.i593, %old.i118.i.us
  %v2.i123.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f11.i359.us, <8 x double> %av.i66.i586, <8 x double> %bo.i122.i.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i123.i.us, ptr nonnull %c1b.i.us, i32 8, <8 x i1> %m.i3)
  %old.i102.i368.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %c2.i361.us, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  %bo.i106.i372.us = fmul <8 x double> %bv.i73.i593, %old.i102.i368.us
  %v2.i107.i373.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f20.i.us, <8 x double> %av.i66.i586, <8 x double> %bo.i106.i372.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i107.i373.us, ptr %c2.i361.us, i32 8, <8 x i1> %m.i)
  %old.i86.i379.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c2b.i.us, i32 8, <8 x i1> %m.i3, <8 x double> zeroinitializer)
  %bo.i90.i383.us = fmul <8 x double> %bv.i73.i593, %old.i86.i379.us
  %v2.i91.i384.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f21.i.us, <8 x double> %av.i66.i586, <8 x double> %bo.i90.i383.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i91.i384.us, ptr nonnull %c2b.i.us, i32 8, <8 x i1> %m.i3)
  %old.i70.i390.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %c3.i362.us, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  %bo.i74.i394.us = fmul <8 x double> %bv.i73.i593, %old.i70.i390.us
  %v2.i75.i395.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f30.i.us, <8 x double> %av.i66.i586, <8 x double> %bo.i74.i394.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i75.i395.us, ptr %c3.i362.us, i32 8, <8 x i1> %m.i)
  %old.i54.i401.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c3b.i.us, i32 8, <8 x i1> %m.i3, <8 x double> zeroinitializer)
  %bo.i58.i405.us = fmul <8 x double> %bv.i73.i593, %old.i54.i401.us
  %v2.i59.i406.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f31.i.us, <8 x double> %av.i66.i586, <8 x double> %bo.i58.i405.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i59.i406.us, ptr nonnull %c3b.i.us, i32 8, <8 x i1> %m.i3)
  %old.i38.i412.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %c4.i.us, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  %bo.i42.i416.us = fmul <8 x double> %bv.i73.i593, %old.i38.i412.us
  %v2.i43.i417.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f40.i.us, <8 x double> %av.i66.i586, <8 x double> %bo.i42.i416.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i43.i417.us, ptr %c4.i.us, i32 8, <8 x i1> %m.i)
  %old.i22.i424.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c4b.i.us, i32 8, <8 x i1> %m.i3, <8 x double> zeroinitializer)
  %bo.i26.i428.us = fmul <8 x double> %bv.i73.i593, %old.i22.i424.us
  %v2.i27.i429.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f41.i.us, <8 x double> %av.i66.i586, <8 x double> %bo.i26.i428.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i27.i429.us, ptr nonnull %c4b.i.us, i32 8, <8 x i1> %m.i3)
  %old.i6.i436.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %c5.i.us, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  %bo.i10.i440.us = fmul <8 x double> %bv.i73.i593, %old.i6.i436.us
  %v2.i11.i441.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f50.i.us, <8 x double> %av.i66.i586, <8 x double> %bo.i10.i440.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i11.i441.us, ptr %c5.i.us, i32 8, <8 x i1> %m.i)
  %old.i.i448.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c5b.i.us, i32 8, <8 x i1> %m.i3, <8 x double> zeroinitializer)
  %bo.i.i452.us = fmul <8 x double> %bv.i73.i593, %old.i.i448.us
  %v2.i.i453.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f51.i.us, <8 x double> %av.i66.i586, <8 x double> %bo.i.i452.us)
  br label %micro_6x16_masked.exit.us

m1.i.i455.us:                                     ; preds = %check1.i164.i.us
  %v1.i173.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f00.i356.us, <8 x double> %av.i66.i586, <8 x double> %old.i166.i.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i173.i.us, ptr %gep869.us, i32 8, <8 x i1> %m.i)
  %old.i150.i805.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c0b.i.us, i32 8, <8 x i1> %m.i3, <8 x double> zeroinitializer)
  %v1.i157.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f01.i357.us, <8 x double> %av.i66.i586, <8 x double> %old.i150.i805.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i157.i.us, ptr nonnull %c0b.i.us, i32 8, <8 x i1> %m.i3)
  %old.i134.i808.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %c1.i360.us, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  %v1.i141.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f10.i358.us, <8 x double> %av.i66.i586, <8 x double> %old.i134.i808.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i141.i.us, ptr %c1.i360.us, i32 8, <8 x i1> %m.i)
  %old.i118.i811.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c1b.i.us, i32 8, <8 x i1> %m.i3, <8 x double> zeroinitializer)
  %v1.i125.i.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f11.i359.us, <8 x double> %av.i66.i586, <8 x double> %old.i118.i811.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i125.i.us, ptr nonnull %c1b.i.us, i32 8, <8 x i1> %m.i3)
  %old.i102.i368814.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %c2.i361.us, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  %v1.i109.i484.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f20.i.us, <8 x double> %av.i66.i586, <8 x double> %old.i102.i368814.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i109.i484.us, ptr %c2.i361.us, i32 8, <8 x i1> %m.i)
  %old.i86.i379817.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c2b.i.us, i32 8, <8 x i1> %m.i3, <8 x double> zeroinitializer)
  %v1.i93.i480.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f21.i.us, <8 x double> %av.i66.i586, <8 x double> %old.i86.i379817.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i93.i480.us, ptr nonnull %c2b.i.us, i32 8, <8 x i1> %m.i3)
  %old.i70.i390820.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %c3.i362.us, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  %v1.i77.i476.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f30.i.us, <8 x double> %av.i66.i586, <8 x double> %old.i70.i390820.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i77.i476.us, ptr %c3.i362.us, i32 8, <8 x i1> %m.i)
  %old.i54.i401823.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c3b.i.us, i32 8, <8 x i1> %m.i3, <8 x double> zeroinitializer)
  %v1.i61.i472.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f31.i.us, <8 x double> %av.i66.i586, <8 x double> %old.i54.i401823.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i61.i472.us, ptr nonnull %c3b.i.us, i32 8, <8 x i1> %m.i3)
  %old.i38.i412826.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %c4.i.us, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  %v1.i45.i468.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f40.i.us, <8 x double> %av.i66.i586, <8 x double> %old.i38.i412826.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i45.i468.us, ptr %c4.i.us, i32 8, <8 x i1> %m.i)
  %old.i22.i424829.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c4b.i.us, i32 8, <8 x i1> %m.i3, <8 x double> zeroinitializer)
  %v1.i29.i464.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f41.i.us, <8 x double> %av.i66.i586, <8 x double> %old.i22.i424829.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i29.i464.us, ptr nonnull %c4b.i.us, i32 8, <8 x i1> %m.i3)
  %old.i6.i436832.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %c5.i.us, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  %v1.i13.i460.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f50.i.us, <8 x double> %av.i66.i586, <8 x double> %old.i6.i436832.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i13.i460.us, ptr %c5.i.us, i32 8, <8 x i1> %m.i)
  %old.i.i448835.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c5b.i.us, i32 8, <8 x i1> %m.i3, <8 x double> zeroinitializer)
  %v1.i.i456.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f51.i.us, <8 x double> %av.i66.i586, <8 x double> %old.i.i448835.us)
  br label %micro_6x16_masked.exit.us

m0.i.i457.us:                                     ; preds = %store.i355.us
  %v0.i175.i.us = fmul <8 x double> %av.i66.i586, %f00.i356.us
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i175.i.us, ptr %gep869.us, i32 8, <8 x i1> %m.i)
  %v0.i159.i.us = fmul <8 x double> %av.i66.i586, %f01.i357.us
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i159.i.us, ptr nonnull %c0b.i.us, i32 8, <8 x i1> %m.i3)
  %v0.i143.i.us = fmul <8 x double> %av.i66.i586, %f10.i358.us
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i143.i.us, ptr %c1.i360.us, i32 8, <8 x i1> %m.i)
  %v0.i127.i.us = fmul <8 x double> %av.i66.i586, %f11.i359.us
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i127.i.us, ptr nonnull %c1b.i.us, i32 8, <8 x i1> %m.i3)
  %v0.i111.i486.us = fmul <8 x double> %av.i66.i586, %f20.i.us
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i111.i486.us, ptr %c2.i361.us, i32 8, <8 x i1> %m.i)
  %v0.i95.i482.us = fmul <8 x double> %av.i66.i586, %f21.i.us
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i95.i482.us, ptr nonnull %c2b.i.us, i32 8, <8 x i1> %m.i3)
  %v0.i79.i478.us = fmul <8 x double> %av.i66.i586, %f30.i.us
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i79.i478.us, ptr %c3.i362.us, i32 8, <8 x i1> %m.i)
  %v0.i63.i474.us = fmul <8 x double> %av.i66.i586, %f31.i.us
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i63.i474.us, ptr nonnull %c3b.i.us, i32 8, <8 x i1> %m.i3)
  %v0.i47.i470.us = fmul <8 x double> %av.i66.i586, %f40.i.us
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i47.i470.us, ptr %c4.i.us, i32 8, <8 x i1> %m.i)
  %v0.i31.i466.us = fmul <8 x double> %av.i66.i586, %f41.i.us
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i31.i466.us, ptr nonnull %c4b.i.us, i32 8, <8 x i1> %m.i3)
  %v0.i15.i462.us = fmul <8 x double> %av.i66.i586, %f50.i.us
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i15.i462.us, ptr %c5.i.us, i32 8, <8 x i1> %m.i)
  %v0.i.i458.us = fmul <8 x double> %av.i66.i586, %f51.i.us
  br label %micro_6x16_masked.exit.us

micro_6x16_masked.exit.us:                        ; preds = %m0.i.i457.us, %m1.i.i455.us, %m2.i.i449.us
  %v0.i.i458.us.sink = phi <8 x double> [ %v0.i.i458.us, %m0.i.i457.us ], [ %v1.i.i456.us, %m1.i.i455.us ], [ %v2.i.i453.us, %m2.i.i449.us ]
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i.i458.us.sink, ptr nonnull %c5b.i.us, i32 8, <8 x i1> %m.i3)
  %mi_p6.us = add nuw nsw i64 %mi_p6874.us, 6
  %do_mg6.not.us = icmp ugt i64 %mi_p6.us, %ni64
  br i1 %do_mg6.not.us, label %mg1_check.preheader.us, label %mg6_body.us

mg1_body.us:                                      ; preds = %mg1_body.lr.ph.us, %micro_1x16_masked.exit.us
  %mi1881.us = phi i64 [ %mi.lcssa.us, %mg1_body.lr.ph.us ], [ %mi1_n.us, %micro_1x16_masked.exit.us ]
  %mg1_c0.us = mul i64 %mi1881.us, %nj64
  %gep877.us = getelementptr double, ptr %invariant.gep934, i64 %mg1_c0.us
  %mg1_a0.us = mul i64 %mi1881.us, %nk64
  %gep879.us = getelementptr double, ptr %invariant.gep870.us, i64 %mg1_a0.us
  br i1 %ok.i32.us, label %loop.i550.us.preheader, label %store.i514.us

loop.i550.us.preheader:                           ; preds = %mg1_body.us
  br i1 %6, label %store.i514.us.loopexit.unr-lcssa, label %loop.i550.us

loop.i550.us:                                     ; preds = %loop.i550.us.preheader, %loop.i550.us
  %k.i551.us = phi i64 [ %kn.i565.us.1, %loop.i550.us ], [ 0, %loop.i550.us.preheader ]
  %r00.i552.us = phi <8 x double> [ %n00.i563.us.1, %loop.i550.us ], [ zeroinitializer, %loop.i550.us.preheader ]
  %r01.i553.us = phi <8 x double> [ %n01.i564.us.1, %loop.i550.us ], [ zeroinitializer, %loop.i550.us.preheader ]
  %niter1086 = phi i64 [ %niter1086.next.1, %loop.i550.us ], [ 0, %loop.i550.us.preheader ]
  %boff.i554.us = shl i64 %k.i551.us, 4
  %brow.i555.us = getelementptr inbounds double, ptr %pack_buf, i64 %boff.i554.us
  %bp1.i556.us = getelementptr inbounds double, ptr %brow.i555.us, i64 8
  %b0.i557.us = load <8 x double>, ptr %brow.i555.us, align 64
  %b1.i558.us = load <8 x double>, ptr %bp1.i556.us, align 64
  %pa0.i559.us = getelementptr inbounds double, ptr %gep879.us, i64 %k.i551.us
  %s0.i560.us = load double, ptr %pa0.i559.us, align 8
  %i0.i561.us = insertelement <8 x double> poison, double %s0.i560.us, i64 0
  %v0.i562.us = shufflevector <8 x double> %i0.i561.us, <8 x double> poison, <8 x i32> zeroinitializer
  %n00.i563.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %v0.i562.us, <8 x double> %b0.i557.us, <8 x double> %r00.i552.us)
  %n01.i564.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %v0.i562.us, <8 x double> %b1.i558.us, <8 x double> %r01.i553.us)
  %kn.i565.us = or disjoint i64 %k.i551.us, 1
  %boff.i554.us.1 = shl i64 %kn.i565.us, 4
  %brow.i555.us.1 = getelementptr inbounds double, ptr %pack_buf, i64 %boff.i554.us.1
  %bp1.i556.us.1 = getelementptr inbounds double, ptr %brow.i555.us.1, i64 8
  %b0.i557.us.1 = load <8 x double>, ptr %brow.i555.us.1, align 64
  %b1.i558.us.1 = load <8 x double>, ptr %bp1.i556.us.1, align 64
  %pa0.i559.us.1 = getelementptr inbounds double, ptr %gep879.us, i64 %kn.i565.us
  %s0.i560.us.1 = load double, ptr %pa0.i559.us.1, align 8
  %i0.i561.us.1 = insertelement <8 x double> poison, double %s0.i560.us.1, i64 0
  %v0.i562.us.1 = shufflevector <8 x double> %i0.i561.us.1, <8 x double> poison, <8 x i32> zeroinitializer
  %n00.i563.us.1 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v0.i562.us.1, <8 x double> %b0.i557.us.1, <8 x double> %n00.i563.us)
  %n01.i564.us.1 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v0.i562.us.1, <8 x double> %b1.i558.us.1, <8 x double> %n01.i564.us)
  %kn.i565.us.1 = add nuw nsw i64 %k.i551.us, 2
  %niter1086.next.1 = add i64 %niter1086, 2
  %niter1086.ncmp.1 = icmp eq i64 %niter1086.next.1, %unroll_iter1085
  br i1 %niter1086.ncmp.1, label %store.i514.us.loopexit.unr-lcssa, label %loop.i550.us

store.i514.us.loopexit.unr-lcssa:                 ; preds = %loop.i550.us, %loop.i550.us.preheader
  %n00.i563.us.lcssa.ph = phi <8 x double> [ undef, %loop.i550.us.preheader ], [ %n00.i563.us.1, %loop.i550.us ]
  %n01.i564.us.lcssa.ph = phi <8 x double> [ undef, %loop.i550.us.preheader ], [ %n01.i564.us.1, %loop.i550.us ]
  %k.i551.us.unr = phi i64 [ 0, %loop.i550.us.preheader ], [ %kn.i565.us.1, %loop.i550.us ]
  %r00.i552.us.unr = phi <8 x double> [ zeroinitializer, %loop.i550.us.preheader ], [ %n00.i563.us.1, %loop.i550.us ]
  %r01.i553.us.unr = phi <8 x double> [ zeroinitializer, %loop.i550.us.preheader ], [ %n01.i564.us.1, %loop.i550.us ]
  br i1 %lcmp.mod1082.not, label %store.i514.us, label %loop.i550.us.epil

loop.i550.us.epil:                                ; preds = %store.i514.us.loopexit.unr-lcssa
  %boff.i554.us.epil = shl i64 %k.i551.us.unr, 4
  %brow.i555.us.epil = getelementptr inbounds double, ptr %pack_buf, i64 %boff.i554.us.epil
  %bp1.i556.us.epil = getelementptr inbounds double, ptr %brow.i555.us.epil, i64 8
  %b0.i557.us.epil = load <8 x double>, ptr %brow.i555.us.epil, align 64
  %b1.i558.us.epil = load <8 x double>, ptr %bp1.i556.us.epil, align 64
  %pa0.i559.us.epil = getelementptr inbounds double, ptr %gep879.us, i64 %k.i551.us.unr
  %s0.i560.us.epil = load double, ptr %pa0.i559.us.epil, align 8
  %i0.i561.us.epil = insertelement <8 x double> poison, double %s0.i560.us.epil, i64 0
  %v0.i562.us.epil = shufflevector <8 x double> %i0.i561.us.epil, <8 x double> poison, <8 x i32> zeroinitializer
  %n00.i563.us.epil = call <8 x double> @llvm.fma.v8f64(<8 x double> %v0.i562.us.epil, <8 x double> %b0.i557.us.epil, <8 x double> %r00.i552.us.unr)
  %n01.i564.us.epil = call <8 x double> @llvm.fma.v8f64(<8 x double> %v0.i562.us.epil, <8 x double> %b1.i558.us.epil, <8 x double> %r01.i553.us.unr)
  br label %store.i514.us

store.i514.us:                                    ; preds = %loop.i550.us.epil, %store.i514.us.loopexit.unr-lcssa, %mg1_body.us
  %f00.i515.us = phi <8 x double> [ zeroinitializer, %mg1_body.us ], [ %n00.i563.us.lcssa.ph, %store.i514.us.loopexit.unr-lcssa ], [ %n00.i563.us.epil, %loop.i550.us.epil ]
  %f01.i516.us = phi <8 x double> [ zeroinitializer, %mg1_body.us ], [ %n01.i564.us.lcssa.ph, %store.i514.us.loopexit.unr-lcssa ], [ %n01.i564.us.epil, %loop.i550.us.epil ]
  %c0b.i517.us = getelementptr inbounds double, ptr %gep877.us, i64 8
  br i1 %is0.i3.i520.us, label %m0.i.i544.us, label %check1.i4.i521.us

check1.i4.i521.us:                                ; preds = %store.i514.us
  %old.i6.i523.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %gep877.us, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  br i1 %is1.i5.i522.us, label %m1.i.i542.us, label %m2.i.i536.us

m2.i.i536.us:                                     ; preds = %check1.i4.i521.us
  %bo.i10.i527.us = fmul <8 x double> %bv.i73.i593, %old.i6.i523.us
  %v2.i11.i528.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f00.i515.us, <8 x double> %av.i66.i586, <8 x double> %bo.i10.i527.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i11.i528.us, ptr %gep877.us, i32 8, <8 x i1> %m.i)
  %old.i.i535.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c0b.i517.us, i32 8, <8 x i1> %m.i3, <8 x double> zeroinitializer)
  %bo.i.i539.us = fmul <8 x double> %bv.i73.i593, %old.i.i535.us
  %v2.i.i540.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f01.i516.us, <8 x double> %av.i66.i586, <8 x double> %bo.i.i539.us)
  br label %micro_1x16_masked.exit.us

m1.i.i542.us:                                     ; preds = %check1.i4.i521.us
  %v1.i13.i547.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f00.i515.us, <8 x double> %av.i66.i586, <8 x double> %old.i6.i523.us)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i13.i547.us, ptr %gep877.us, i32 8, <8 x i1> %m.i)
  %old.i.i535838.us = call <8 x double> @llvm.masked.load.v8f64.p0(ptr nonnull %c0b.i517.us, i32 8, <8 x i1> %m.i3, <8 x double> zeroinitializer)
  %v1.i.i543.us = call <8 x double> @llvm.fma.v8f64(<8 x double> %f01.i516.us, <8 x double> %av.i66.i586, <8 x double> %old.i.i535838.us)
  br label %micro_1x16_masked.exit.us

m0.i.i544.us:                                     ; preds = %store.i514.us
  %v0.i15.i549.us = fmul <8 x double> %av.i66.i586, %f00.i515.us
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i15.i549.us, ptr %gep877.us, i32 8, <8 x i1> %m.i)
  %v0.i.i545.us = fmul <8 x double> %av.i66.i586, %f01.i516.us
  br label %micro_1x16_masked.exit.us

micro_1x16_masked.exit.us:                        ; preds = %m0.i.i544.us, %m1.i.i542.us, %m2.i.i536.us
  %v0.i.i545.us.sink = phi <8 x double> [ %v0.i.i545.us, %m0.i.i544.us ], [ %v1.i.i543.us, %m1.i.i542.us ], [ %v2.i.i540.us, %m2.i.i536.us ]
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i.i545.us.sink, ptr nonnull %c0b.i517.us, i32 8, <8 x i1> %m.i3)
  %mi1_n.us = add nuw nsw i64 %mi1881.us, 1
  %exitcond1021.not = icmp eq i64 %mi1_n.us, %ni64
  br i1 %exitcond1021.not, label %kc_latch.loopexit855.us, label %mg1_body.us

mg1_check.preheader.us:                           ; preds = %micro_6x16_masked.exit.us, %pack_b_tail.exit58.us
  %mi.lcssa.us = phi i64 [ 0, %pack_b_tail.exit58.us ], [ %mi_p6874.us, %micro_6x16_masked.exit.us ]
  %do_mg1880.us = icmp ult i64 %mi.lcssa.us, %ni64
  br i1 %do_mg1880.us, label %mg1_body.lr.ph.us, label %kc_latch.loopexit855.us

kc_latch.loopexit855.us:                          ; preds = %micro_1x16_masked.exit.us, %mg1_check.preheader.us
  %kc_next.us979 = add nuw nsw i64 %kc.us971, 144
  %kc_cont.us980 = icmp ult i64 %kc_next.us979, %nk64
  %indvars.iv.next1011 = add nsw i64 %indvars.iv1010, -144
  br i1 %kc_cont.us980, label %kc_loop.us970, label %jc_latch

mg6_body.lr.ph.us:                                ; preds = %pack_b_tail.exit58.us
  %is0.i163.i.us = and i1 %b_is_0, %is_kc0.us974
  %is1.i165.i.us = icmp eq i64 %cur_bm.us975, 1
  br label %mg6_body.us

mg1_body.lr.ph.us:                                ; preds = %mg1_check.preheader.us
  %is0.i3.i520.us = and i1 %b_is_0, %is_kc0.us974
  %is1.i5.i522.us = icmp eq i64 %cur_bm.us975, 1
  %xtraiter1080 = and i64 %smax1079, 1
  %6 = icmp slt i64 %indvars.iv1010, 2
  %unroll_iter1085 = and i64 %smax1079, 254
  %lcmp.mod1082.not = icmp eq i64 %xtraiter1080, 0
  br label %mg1_body.us

kc_loop:                                          ; preds = %jc_loop.split.split, %kc_latch.loopexit856
  %indvars.iv = phi i64 [ %indvars.iv.next, %kc_latch.loopexit856 ], [ %nk64, %jc_loop.split.split ]
  %kc = phi i64 [ %kc_next, %kc_latch.loopexit856 ], [ 0, %jc_loop.split.split ]
  %smin1063 = call i64 @llvm.smin.i64(i64 %indvars.iv, i64 144)
  %smax1064 = call i64 @llvm.smax.i64(i64 %smin1063, i64 1)
  %smin = call i64 @llvm.smin.i64(i64 %indvars.iv, i64 144)
  %smax = call i64 @llvm.smax.i64(i64 %smin, i64 1)
  %smin1006 = call i64 @llvm.smin.i64(i64 %indvars.iv, i64 144)
  %smax1007 = call i64 @llvm.smax.i64(i64 %smin1006, i64 1)
  %is_kc0 = icmp eq i64 %kc, 0
  %cur_bm = select i1 %is_kc0, i64 %beta_mode, i64 1
  %b_row_off = mul nuw i64 %kc, %nj64
  %gep933 = getelementptr double, ptr %invariant.gep932, i64 %b_row_off
  %ok.i22 = icmp ult i64 %kc, %nk64
  br i1 %ok.i22, label %loop.i23.preheader, label %pack_b_tail.exit

loop.i23.preheader:                               ; preds = %kc_loop
  %xtraiter = and i64 %smax, 3
  %7 = icmp slt i64 %indvars.iv, 4
  br i1 %7, label %pack_b_tail.exit.loopexit.unr-lcssa, label %loop.i23.preheader.new

loop.i23.preheader.new:                           ; preds = %loop.i23.preheader
  %unroll_iter = and i64 %smax, 252
  br label %loop.i23

loop.i23:                                         ; preds = %loop.i23, %loop.i23.preheader.new
  %k.i24 = phi i64 [ 0, %loop.i23.preheader.new ], [ %kn.i30.3, %loop.i23 ]
  %niter = phi i64 [ 0, %loop.i23.preheader.new ], [ %niter.next.3, %loop.i23 ]
  %soff.i25 = mul nuw nsw i64 %k.i24, %nj64
  %srow.i26 = getelementptr inbounds double, ptr %gep933, i64 %soff.i25
  %doff.i27 = shl i64 %k.i24, 3
  %drow.i28 = getelementptr inbounds double, ptr %pack_buf, i64 %doff.i27
  %v0.i29 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %srow.i26, i32 8, <8 x i1> %m.i9.i, <8 x double> zeroinitializer)
  store <8 x double> %v0.i29, ptr %drow.i28, align 64
  %kn.i30 = or disjoint i64 %k.i24, 1
  %soff.i25.1 = mul nuw nsw i64 %kn.i30, %nj64
  %srow.i26.1 = getelementptr inbounds double, ptr %gep933, i64 %soff.i25.1
  %doff.i27.1 = shl i64 %kn.i30, 3
  %drow.i28.1 = getelementptr inbounds double, ptr %pack_buf, i64 %doff.i27.1
  %v0.i29.1 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %srow.i26.1, i32 8, <8 x i1> %m.i9.i, <8 x double> zeroinitializer)
  store <8 x double> %v0.i29.1, ptr %drow.i28.1, align 64
  %kn.i30.1 = or disjoint i64 %k.i24, 2
  %soff.i25.2 = mul nuw nsw i64 %kn.i30.1, %nj64
  %srow.i26.2 = getelementptr inbounds double, ptr %gep933, i64 %soff.i25.2
  %doff.i27.2 = shl i64 %kn.i30.1, 3
  %drow.i28.2 = getelementptr inbounds double, ptr %pack_buf, i64 %doff.i27.2
  %v0.i29.2 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %srow.i26.2, i32 8, <8 x i1> %m.i9.i, <8 x double> zeroinitializer)
  store <8 x double> %v0.i29.2, ptr %drow.i28.2, align 64
  %kn.i30.2 = or disjoint i64 %k.i24, 3
  %soff.i25.3 = mul nuw nsw i64 %kn.i30.2, %nj64
  %srow.i26.3 = getelementptr inbounds double, ptr %gep933, i64 %soff.i25.3
  %doff.i27.3 = shl i64 %kn.i30.2, 3
  %drow.i28.3 = getelementptr inbounds double, ptr %pack_buf, i64 %doff.i27.3
  %v0.i29.3 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %srow.i26.3, i32 8, <8 x i1> %m.i9.i, <8 x double> zeroinitializer)
  store <8 x double> %v0.i29.3, ptr %drow.i28.3, align 64
  %kn.i30.3 = add nuw nsw i64 %k.i24, 4
  %niter.next.3 = add i64 %niter, 4
  %niter.ncmp.3 = icmp eq i64 %niter.next.3, %unroll_iter
  br i1 %niter.ncmp.3, label %pack_b_tail.exit.loopexit.unr-lcssa, label %loop.i23

pack_b_tail.exit.loopexit.unr-lcssa:              ; preds = %loop.i23, %loop.i23.preheader
  %k.i24.unr = phi i64 [ 0, %loop.i23.preheader ], [ %kn.i30.3, %loop.i23 ]
  %lcmp.mod.not = icmp eq i64 %xtraiter, 0
  br i1 %lcmp.mod.not, label %pack_b_tail.exit, label %loop.i23.epil

loop.i23.epil:                                    ; preds = %pack_b_tail.exit.loopexit.unr-lcssa, %loop.i23.epil
  %k.i24.epil = phi i64 [ %kn.i30.epil, %loop.i23.epil ], [ %k.i24.unr, %pack_b_tail.exit.loopexit.unr-lcssa ]
  %epil.iter = phi i64 [ %epil.iter.next, %loop.i23.epil ], [ 0, %pack_b_tail.exit.loopexit.unr-lcssa ]
  %soff.i25.epil = mul nuw nsw i64 %k.i24.epil, %nj64
  %srow.i26.epil = getelementptr inbounds double, ptr %gep933, i64 %soff.i25.epil
  %doff.i27.epil = shl i64 %k.i24.epil, 3
  %drow.i28.epil = getelementptr inbounds double, ptr %pack_buf, i64 %doff.i27.epil
  %v0.i29.epil = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %srow.i26.epil, i32 8, <8 x i1> %m.i9.i, <8 x double> zeroinitializer)
  store <8 x double> %v0.i29.epil, ptr %drow.i28.epil, align 64
  %kn.i30.epil = add nuw nsw i64 %k.i24.epil, 1
  %epil.iter.next = add i64 %epil.iter, 1
  %epil.iter.cmp.not = icmp eq i64 %epil.iter.next, %xtraiter
  br i1 %epil.iter.cmp.not, label %pack_b_tail.exit, label %loop.i23.epil, !llvm.loop !3

pack_b_tail.exit:                                 ; preds = %pack_b_tail.exit.loopexit.unr-lcssa, %loop.i23.epil, %kc_loop
  %invariant.gep857 = getelementptr double, ptr %A, i64 %kc
  br i1 %do_sg6.not859, label %sg1_check.preheader, label %sg6_body.lr.ph

sg6_body.lr.ph:                                   ; preds = %pack_b_tail.exit
  %is0.i67.i587 = and i1 %b_is_0, %is_kc0
  %is1.i69.i589 = icmp eq i64 %cur_bm, 1
  br label %sg6_body

sg1_check.preheader:                              ; preds = %micro_6x8_masked.exit, %pack_b_tail.exit
  %si.lcssa = phi i64 [ 0, %pack_b_tail.exit ], [ %si_p6861, %micro_6x8_masked.exit ]
  %do_sg1866 = icmp ult i64 %si.lcssa, %ni64
  br i1 %do_sg1866, label %sg1_body.lr.ph, label %kc_latch.loopexit856

sg1_body.lr.ph:                                   ; preds = %sg1_check.preheader
  %is0.i.i729 = and i1 %b_is_0, %is_kc0
  %is1.i.i731 = icmp eq i64 %cur_bm, 1
  %xtraiter1065 = and i64 %smax1064, 3
  %8 = icmp slt i64 %indvars.iv, 4
  %unroll_iter1069 = and i64 %smax1064, 252
  %lcmp.mod1067.not = icmp eq i64 %xtraiter1065, 0
  br label %sg1_body

sg6_body:                                         ; preds = %sg6_body.lr.ph, %micro_6x8_masked.exit
  %si_p6861 = phi i64 [ 6, %sg6_body.lr.ph ], [ %si_p6, %micro_6x8_masked.exit ]
  %si860 = phi i64 [ 0, %sg6_body.lr.ph ], [ %si_p6861, %micro_6x8_masked.exit ]
  %sg_c0 = mul nuw i64 %si860, %nj64
  %gep = getelementptr double, ptr %invariant.gep934, i64 %sg_c0
  %sg_a0 = mul nuw i64 %si860, %nk64
  %gep858 = getelementptr double, ptr %invariant.gep857, i64 %sg_a0
  %a1.i567 = getelementptr inbounds double, ptr %gep858, i64 %nk64
  %a2.i568 = getelementptr inbounds double, ptr %a1.i567, i64 %nk64
  %a3.i569 = getelementptr inbounds double, ptr %a2.i568, i64 %nk64
  %a4.i570 = getelementptr inbounds double, ptr %a3.i569, i64 %nk64
  %a5.i571 = getelementptr inbounds double, ptr %a4.i570, i64 %nk64
  br i1 %ok.i22, label %loop.i681, label %store.i573

loop.i681:                                        ; preds = %sg6_body, %loop.i681
  %k.i682 = phi i64 [ %kn.i722, %loop.i681 ], [ 0, %sg6_body ]
  %r00.i683 = phi <8 x double> [ %n00.i716, %loop.i681 ], [ zeroinitializer, %sg6_body ]
  %r10.i684 = phi <8 x double> [ %n10.i717, %loop.i681 ], [ zeroinitializer, %sg6_body ]
  %r20.i685 = phi <8 x double> [ %n20.i718, %loop.i681 ], [ zeroinitializer, %sg6_body ]
  %r30.i686 = phi <8 x double> [ %n30.i719, %loop.i681 ], [ zeroinitializer, %sg6_body ]
  %r40.i687 = phi <8 x double> [ %n40.i720, %loop.i681 ], [ zeroinitializer, %sg6_body ]
  %r50.i688 = phi <8 x double> [ %n50.i721, %loop.i681 ], [ zeroinitializer, %sg6_body ]
  %boff.i689 = shl i64 %k.i682, 3
  %brow.i690 = getelementptr inbounds double, ptr %pack_buf, i64 %boff.i689
  %b0.i691 = load <8 x double>, ptr %brow.i690, align 64
  %pa0.i692 = getelementptr inbounds double, ptr %gep858, i64 %k.i682
  %pa1.i693 = getelementptr inbounds double, ptr %a1.i567, i64 %k.i682
  %pa2.i694 = getelementptr inbounds double, ptr %a2.i568, i64 %k.i682
  %pa3.i695 = getelementptr inbounds double, ptr %a3.i569, i64 %k.i682
  %pa4.i696 = getelementptr inbounds double, ptr %a4.i570, i64 %k.i682
  %pa5.i697 = getelementptr inbounds double, ptr %a5.i571, i64 %k.i682
  %s0.i698 = load double, ptr %pa0.i692, align 8
  %s1.i699 = load double, ptr %pa1.i693, align 8
  %s2.i700 = load double, ptr %pa2.i694, align 8
  %s3.i701 = load double, ptr %pa3.i695, align 8
  %s4.i702 = load double, ptr %pa4.i696, align 8
  %s5.i703 = load double, ptr %pa5.i697, align 8
  %i0.i704 = insertelement <8 x double> poison, double %s0.i698, i64 0
  %v0.i705 = shufflevector <8 x double> %i0.i704, <8 x double> poison, <8 x i32> zeroinitializer
  %i1.i706 = insertelement <8 x double> poison, double %s1.i699, i64 0
  %v1.i707 = shufflevector <8 x double> %i1.i706, <8 x double> poison, <8 x i32> zeroinitializer
  %i2.i708 = insertelement <8 x double> poison, double %s2.i700, i64 0
  %v2.i709 = shufflevector <8 x double> %i2.i708, <8 x double> poison, <8 x i32> zeroinitializer
  %i3.i710 = insertelement <8 x double> poison, double %s3.i701, i64 0
  %v3.i711 = shufflevector <8 x double> %i3.i710, <8 x double> poison, <8 x i32> zeroinitializer
  %i4.i712 = insertelement <8 x double> poison, double %s4.i702, i64 0
  %v4.i713 = shufflevector <8 x double> %i4.i712, <8 x double> poison, <8 x i32> zeroinitializer
  %i5.i714 = insertelement <8 x double> poison, double %s5.i703, i64 0
  %v5.i715 = shufflevector <8 x double> %i5.i714, <8 x double> poison, <8 x i32> zeroinitializer
  %n00.i716 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v0.i705, <8 x double> %b0.i691, <8 x double> %r00.i683)
  %n10.i717 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v1.i707, <8 x double> %b0.i691, <8 x double> %r10.i684)
  %n20.i718 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v2.i709, <8 x double> %b0.i691, <8 x double> %r20.i685)
  %n30.i719 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v3.i711, <8 x double> %b0.i691, <8 x double> %r30.i686)
  %n40.i720 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v4.i713, <8 x double> %b0.i691, <8 x double> %r40.i687)
  %n50.i721 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v5.i715, <8 x double> %b0.i691, <8 x double> %r50.i688)
  %kn.i722 = add nuw nsw i64 %k.i682, 1
  %exitcond1005.not = icmp eq i64 %kn.i722, %smax1007
  br i1 %exitcond1005.not, label %store.i573, label %loop.i681

store.i573:                                       ; preds = %loop.i681, %sg6_body
  %f00.i574 = phi <8 x double> [ zeroinitializer, %sg6_body ], [ %n00.i716, %loop.i681 ]
  %f10.i575 = phi <8 x double> [ zeroinitializer, %sg6_body ], [ %n10.i717, %loop.i681 ]
  %f20.i576 = phi <8 x double> [ zeroinitializer, %sg6_body ], [ %n20.i718, %loop.i681 ]
  %f30.i577 = phi <8 x double> [ zeroinitializer, %sg6_body ], [ %n30.i719, %loop.i681 ]
  %f40.i578 = phi <8 x double> [ zeroinitializer, %sg6_body ], [ %n40.i720, %loop.i681 ]
  %f50.i579 = phi <8 x double> [ zeroinitializer, %sg6_body ], [ %n50.i721, %loop.i681 ]
  %c1.i580 = getelementptr inbounds double, ptr %gep, i64 %nj64
  %c2.i581 = getelementptr inbounds double, ptr %c1.i580, i64 %nj64
  %c3.i582 = getelementptr inbounds double, ptr %c2.i581, i64 %nj64
  %c4.i583 = getelementptr inbounds double, ptr %c3.i582, i64 %nj64
  %c5.i584 = getelementptr inbounds double, ptr %c4.i583, i64 %nj64
  br i1 %is0.i67.i587, label %m0.i.i659, label %check1.i68.i588

check1.i68.i588:                                  ; preds = %store.i573
  %old.i70.i590 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %gep, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  br i1 %is1.i69.i589, label %m1.i.i657, label %m2.i.i651

m0.i.i659:                                        ; preds = %store.i573
  %v0.i79.i680 = fmul <8 x double> %av.i66.i586, %f00.i574
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i79.i680, ptr %gep, i32 8, <8 x i1> %m.i)
  %v0.i63.i676 = fmul <8 x double> %av.i66.i586, %f10.i575
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i63.i676, ptr %c1.i580, i32 8, <8 x i1> %m.i)
  %v0.i47.i672 = fmul <8 x double> %av.i66.i586, %f20.i576
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i47.i672, ptr %c2.i581, i32 8, <8 x i1> %m.i)
  %v0.i31.i668 = fmul <8 x double> %av.i66.i586, %f30.i577
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i31.i668, ptr %c3.i582, i32 8, <8 x i1> %m.i)
  %v0.i15.i664 = fmul <8 x double> %av.i66.i586, %f40.i578
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i15.i664, ptr %c4.i583, i32 8, <8 x i1> %m.i)
  %v0.i.i660 = fmul <8 x double> %av.i66.i586, %f50.i579
  br label %micro_6x8_masked.exit

m1.i.i657:                                        ; preds = %check1.i68.i588
  %v1.i77.i678 = call <8 x double> @llvm.fma.v8f64(<8 x double> %f00.i574, <8 x double> %av.i66.i586, <8 x double> %old.i70.i590)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i77.i678, ptr %gep, i32 8, <8 x i1> %m.i)
  %old.i54.i602841 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %c1.i580, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  %v1.i61.i674 = call <8 x double> @llvm.fma.v8f64(<8 x double> %f10.i575, <8 x double> %av.i66.i586, <8 x double> %old.i54.i602841)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i61.i674, ptr %c1.i580, i32 8, <8 x i1> %m.i)
  %old.i38.i614844 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %c2.i581, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  %v1.i45.i670 = call <8 x double> @llvm.fma.v8f64(<8 x double> %f20.i576, <8 x double> %av.i66.i586, <8 x double> %old.i38.i614844)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i45.i670, ptr %c2.i581, i32 8, <8 x i1> %m.i)
  %old.i22.i626847 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %c3.i582, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  %v1.i29.i666 = call <8 x double> @llvm.fma.v8f64(<8 x double> %f30.i577, <8 x double> %av.i66.i586, <8 x double> %old.i22.i626847)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i29.i666, ptr %c3.i582, i32 8, <8 x i1> %m.i)
  %old.i6.i638850 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %c4.i583, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  %v1.i13.i662 = call <8 x double> @llvm.fma.v8f64(<8 x double> %f40.i578, <8 x double> %av.i66.i586, <8 x double> %old.i6.i638850)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v1.i13.i662, ptr %c4.i583, i32 8, <8 x i1> %m.i)
  %old.i.i650853 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %c5.i584, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  %v1.i.i658 = call <8 x double> @llvm.fma.v8f64(<8 x double> %f50.i579, <8 x double> %av.i66.i586, <8 x double> %old.i.i650853)
  br label %micro_6x8_masked.exit

m2.i.i651:                                        ; preds = %check1.i68.i588
  %bo.i74.i594 = fmul <8 x double> %bv.i73.i593, %old.i70.i590
  %v2.i75.i595 = call <8 x double> @llvm.fma.v8f64(<8 x double> %f00.i574, <8 x double> %av.i66.i586, <8 x double> %bo.i74.i594)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i75.i595, ptr %gep, i32 8, <8 x i1> %m.i)
  %old.i54.i602 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %c1.i580, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  %bo.i58.i606 = fmul <8 x double> %bv.i73.i593, %old.i54.i602
  %v2.i59.i607 = call <8 x double> @llvm.fma.v8f64(<8 x double> %f10.i575, <8 x double> %av.i66.i586, <8 x double> %bo.i58.i606)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i59.i607, ptr %c1.i580, i32 8, <8 x i1> %m.i)
  %old.i38.i614 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %c2.i581, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  %bo.i42.i618 = fmul <8 x double> %bv.i73.i593, %old.i38.i614
  %v2.i43.i619 = call <8 x double> @llvm.fma.v8f64(<8 x double> %f20.i576, <8 x double> %av.i66.i586, <8 x double> %bo.i42.i618)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i43.i619, ptr %c2.i581, i32 8, <8 x i1> %m.i)
  %old.i22.i626 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %c3.i582, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  %bo.i26.i630 = fmul <8 x double> %bv.i73.i593, %old.i22.i626
  %v2.i27.i631 = call <8 x double> @llvm.fma.v8f64(<8 x double> %f30.i577, <8 x double> %av.i66.i586, <8 x double> %bo.i26.i630)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i27.i631, ptr %c3.i582, i32 8, <8 x i1> %m.i)
  %old.i6.i638 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %c4.i583, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  %bo.i10.i642 = fmul <8 x double> %bv.i73.i593, %old.i6.i638
  %v2.i11.i643 = call <8 x double> @llvm.fma.v8f64(<8 x double> %f40.i578, <8 x double> %av.i66.i586, <8 x double> %bo.i10.i642)
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v2.i11.i643, ptr %c4.i583, i32 8, <8 x i1> %m.i)
  %old.i.i650 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %c5.i584, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  %bo.i.i654 = fmul <8 x double> %bv.i73.i593, %old.i.i650
  %v2.i.i655 = call <8 x double> @llvm.fma.v8f64(<8 x double> %f50.i579, <8 x double> %av.i66.i586, <8 x double> %bo.i.i654)
  br label %micro_6x8_masked.exit

micro_6x8_masked.exit:                            ; preds = %m0.i.i659, %m1.i.i657, %m2.i.i651
  %v0.i.i660.sink = phi <8 x double> [ %v0.i.i660, %m0.i.i659 ], [ %v1.i.i658, %m1.i.i657 ], [ %v2.i.i655, %m2.i.i651 ]
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i.i660.sink, ptr %c5.i584, i32 8, <8 x i1> %m.i)
  %si_p6 = add nuw nsw i64 %si_p6861, 6
  %do_sg6.not = icmp ugt i64 %si_p6, %ni64
  br i1 %do_sg6.not, label %sg1_check.preheader, label %sg6_body

sg1_body:                                         ; preds = %sg1_body.lr.ph, %micro_1x8_masked.exit
  %si1867 = phi i64 [ %si.lcssa, %sg1_body.lr.ph ], [ %si1_n, %micro_1x8_masked.exit ]
  %sg1_c0 = mul i64 %si1867, %nj64
  %gep863 = getelementptr double, ptr %invariant.gep934, i64 %sg1_c0
  %sg1_a0 = mul i64 %si1867, %nk64
  %gep865 = getelementptr double, ptr %invariant.gep857, i64 %sg1_a0
  br i1 %ok.i22, label %loop.i743.preheader, label %store.i725

loop.i743.preheader:                              ; preds = %sg1_body
  br i1 %8, label %store.i725.loopexit.unr-lcssa, label %loop.i743

loop.i743:                                        ; preds = %loop.i743.preheader, %loop.i743
  %k.i744 = phi i64 [ %kn.i754.3, %loop.i743 ], [ 0, %loop.i743.preheader ]
  %r00.i745 = phi <8 x double> [ %n00.i753.3, %loop.i743 ], [ zeroinitializer, %loop.i743.preheader ]
  %niter1070 = phi i64 [ %niter1070.next.3, %loop.i743 ], [ 0, %loop.i743.preheader ]
  %boff.i746 = shl i64 %k.i744, 3
  %brow.i747 = getelementptr inbounds double, ptr %pack_buf, i64 %boff.i746
  %b0.i748 = load <8 x double>, ptr %brow.i747, align 64
  %pa0.i749 = getelementptr inbounds double, ptr %gep865, i64 %k.i744
  %s0.i750 = load double, ptr %pa0.i749, align 8
  %i0.i751 = insertelement <8 x double> poison, double %s0.i750, i64 0
  %v0.i752 = shufflevector <8 x double> %i0.i751, <8 x double> poison, <8 x i32> zeroinitializer
  %n00.i753 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v0.i752, <8 x double> %b0.i748, <8 x double> %r00.i745)
  %kn.i754 = or disjoint i64 %k.i744, 1
  %boff.i746.1 = shl i64 %kn.i754, 3
  %brow.i747.1 = getelementptr inbounds double, ptr %pack_buf, i64 %boff.i746.1
  %b0.i748.1 = load <8 x double>, ptr %brow.i747.1, align 64
  %pa0.i749.1 = getelementptr inbounds double, ptr %gep865, i64 %kn.i754
  %s0.i750.1 = load double, ptr %pa0.i749.1, align 8
  %i0.i751.1 = insertelement <8 x double> poison, double %s0.i750.1, i64 0
  %v0.i752.1 = shufflevector <8 x double> %i0.i751.1, <8 x double> poison, <8 x i32> zeroinitializer
  %n00.i753.1 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v0.i752.1, <8 x double> %b0.i748.1, <8 x double> %n00.i753)
  %kn.i754.1 = or disjoint i64 %k.i744, 2
  %boff.i746.2 = shl i64 %kn.i754.1, 3
  %brow.i747.2 = getelementptr inbounds double, ptr %pack_buf, i64 %boff.i746.2
  %b0.i748.2 = load <8 x double>, ptr %brow.i747.2, align 64
  %pa0.i749.2 = getelementptr inbounds double, ptr %gep865, i64 %kn.i754.1
  %s0.i750.2 = load double, ptr %pa0.i749.2, align 8
  %i0.i751.2 = insertelement <8 x double> poison, double %s0.i750.2, i64 0
  %v0.i752.2 = shufflevector <8 x double> %i0.i751.2, <8 x double> poison, <8 x i32> zeroinitializer
  %n00.i753.2 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v0.i752.2, <8 x double> %b0.i748.2, <8 x double> %n00.i753.1)
  %kn.i754.2 = or disjoint i64 %k.i744, 3
  %boff.i746.3 = shl i64 %kn.i754.2, 3
  %brow.i747.3 = getelementptr inbounds double, ptr %pack_buf, i64 %boff.i746.3
  %b0.i748.3 = load <8 x double>, ptr %brow.i747.3, align 64
  %pa0.i749.3 = getelementptr inbounds double, ptr %gep865, i64 %kn.i754.2
  %s0.i750.3 = load double, ptr %pa0.i749.3, align 8
  %i0.i751.3 = insertelement <8 x double> poison, double %s0.i750.3, i64 0
  %v0.i752.3 = shufflevector <8 x double> %i0.i751.3, <8 x double> poison, <8 x i32> zeroinitializer
  %n00.i753.3 = call <8 x double> @llvm.fma.v8f64(<8 x double> %v0.i752.3, <8 x double> %b0.i748.3, <8 x double> %n00.i753.2)
  %kn.i754.3 = add nuw nsw i64 %k.i744, 4
  %niter1070.next.3 = add i64 %niter1070, 4
  %niter1070.ncmp.3 = icmp eq i64 %niter1070.next.3, %unroll_iter1069
  br i1 %niter1070.ncmp.3, label %store.i725.loopexit.unr-lcssa, label %loop.i743

store.i725.loopexit.unr-lcssa:                    ; preds = %loop.i743, %loop.i743.preheader
  %n00.i753.lcssa.ph = phi <8 x double> [ undef, %loop.i743.preheader ], [ %n00.i753.3, %loop.i743 ]
  %k.i744.unr = phi i64 [ 0, %loop.i743.preheader ], [ %kn.i754.3, %loop.i743 ]
  %r00.i745.unr = phi <8 x double> [ zeroinitializer, %loop.i743.preheader ], [ %n00.i753.3, %loop.i743 ]
  br i1 %lcmp.mod1067.not, label %store.i725, label %loop.i743.epil

loop.i743.epil:                                   ; preds = %store.i725.loopexit.unr-lcssa, %loop.i743.epil
  %k.i744.epil = phi i64 [ %kn.i754.epil, %loop.i743.epil ], [ %k.i744.unr, %store.i725.loopexit.unr-lcssa ]
  %r00.i745.epil = phi <8 x double> [ %n00.i753.epil, %loop.i743.epil ], [ %r00.i745.unr, %store.i725.loopexit.unr-lcssa ]
  %epil.iter1066 = phi i64 [ %epil.iter1066.next, %loop.i743.epil ], [ 0, %store.i725.loopexit.unr-lcssa ]
  %boff.i746.epil = shl i64 %k.i744.epil, 3
  %brow.i747.epil = getelementptr inbounds double, ptr %pack_buf, i64 %boff.i746.epil
  %b0.i748.epil = load <8 x double>, ptr %brow.i747.epil, align 64
  %pa0.i749.epil = getelementptr inbounds double, ptr %gep865, i64 %k.i744.epil
  %s0.i750.epil = load double, ptr %pa0.i749.epil, align 8
  %i0.i751.epil = insertelement <8 x double> poison, double %s0.i750.epil, i64 0
  %v0.i752.epil = shufflevector <8 x double> %i0.i751.epil, <8 x double> poison, <8 x i32> zeroinitializer
  %n00.i753.epil = call <8 x double> @llvm.fma.v8f64(<8 x double> %v0.i752.epil, <8 x double> %b0.i748.epil, <8 x double> %r00.i745.epil)
  %kn.i754.epil = add nuw nsw i64 %k.i744.epil, 1
  %epil.iter1066.next = add i64 %epil.iter1066, 1
  %epil.iter1066.cmp.not = icmp eq i64 %epil.iter1066.next, %xtraiter1065
  br i1 %epil.iter1066.cmp.not, label %store.i725, label %loop.i743.epil, !llvm.loop !5

store.i725:                                       ; preds = %store.i725.loopexit.unr-lcssa, %loop.i743.epil, %sg1_body
  %f00.i726 = phi <8 x double> [ zeroinitializer, %sg1_body ], [ %n00.i753.lcssa.ph, %store.i725.loopexit.unr-lcssa ], [ %n00.i753.epil, %loop.i743.epil ]
  br i1 %is0.i.i729, label %m0.i.i741, label %check1.i.i730

m0.i.i741:                                        ; preds = %store.i725
  %v0.i.i742 = fmul <8 x double> %av.i66.i586, %f00.i726
  br label %micro_1x8_masked.exit

check1.i.i730:                                    ; preds = %store.i725
  %old.i.i732 = call <8 x double> @llvm.masked.load.v8f64.p0(ptr %gep863, i32 8, <8 x i1> %m.i, <8 x double> zeroinitializer)
  br i1 %is1.i.i731, label %m1.i.i739, label %m2.i.i733

m1.i.i739:                                        ; preds = %check1.i.i730
  %v1.i.i740 = call <8 x double> @llvm.fma.v8f64(<8 x double> %f00.i726, <8 x double> %av.i66.i586, <8 x double> %old.i.i732)
  br label %micro_1x8_masked.exit

m2.i.i733:                                        ; preds = %check1.i.i730
  %bo.i.i736 = fmul <8 x double> %bv.i73.i593, %old.i.i732
  %v2.i.i737 = call <8 x double> @llvm.fma.v8f64(<8 x double> %f00.i726, <8 x double> %av.i66.i586, <8 x double> %bo.i.i736)
  br label %micro_1x8_masked.exit

micro_1x8_masked.exit:                            ; preds = %m0.i.i741, %m1.i.i739, %m2.i.i733
  %v0.i.i742.sink = phi <8 x double> [ %v0.i.i742, %m0.i.i741 ], [ %v1.i.i740, %m1.i.i739 ], [ %v2.i.i737, %m2.i.i733 ]
  call void @llvm.masked.store.v8f64.p0(<8 x double> %v0.i.i742.sink, ptr %gep863, i32 8, <8 x i1> %m.i)
  %si1_n = add nuw nsw i64 %si1867, 1
  %exitcond1009.not = icmp eq i64 %si1_n, %ni64
  br i1 %exitcond1009.not, label %kc_latch.loopexit856, label %sg1_body

kc_latch.loopexit856:                             ; preds = %micro_1x8_masked.exit, %sg1_check.preheader
  %kc_next = add nuw nsw i64 %kc, 144
  %kc_cont = icmp ult i64 %kc_next, %nk64
  %indvars.iv.next = add nsw i64 %indvars.iv, -144
  br i1 %kc_cont, label %kc_loop, label %jc_latch

jc_latch:                                         ; preds = %kc_latch.loopexit856, %kc_latch.loopexit855.us, %kc_latch.loopexit.us, %kc_latch.us
  %jc_next = add nuw nsw i64 %jc, 32
  %jc_cont = icmp ult i64 %jc_next, %nj64
  br i1 %jc_cont, label %jc_loop, label %ret

ret.sink.split:                                   ; preds = %ob_tail, %ot_m
  %otm.sink = phi <8 x double> [ %otm, %ot_m ], [ zeroinitializer, %ob_tail ]
  tail call void @llvm.masked.store.v8f64.p0(<8 x double> %otm.sink, ptr %otp, i32 8, <8 x i1> %m.i21)
  br label %ret

ret:                                              ; preds = %jc_latch, %ret.sink.split, %ob_tail_chk, %only_beta, %entry
  ret void
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i64 @llvm.smin.i64(i64, i64) #5

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i64 @llvm.smax.i64(i64, i64) #5

; Function Attrs: nocallback nofree nounwind willreturn memory(argmem: write)
declare void @llvm.memset.p0.i64(ptr nocapture writeonly, i8, i64, i1 immarg) #6

attributes #0 = { mustprogress nocallback nofree nosync nounwind speculatable willreturn memory(none) }
attributes #1 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: read) }
attributes #2 = { mustprogress nocallback nofree nosync nounwind willreturn memory(argmem: write) }
attributes #3 = { noinline nounwind uwtable "min-legal-vector-width"="512" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+64bit,+adx,+aes,+avx,+avx2,+avx512bf16,+avx512bitalg,+avx512bw,+avx512cd,+avx512dq,+avx512f,+avx512ifma,+avx512vbmi,+avx512vbmi2,+avx512vl,+avx512vnni,+avx512vp2intersect,+avx512vpopcntdq,+avxvnni,+bmi,+bmi2,+clflushopt,+clwb,+clzero,+cmov,+crc32,+cx16,+cx8,+evex512,+f16c,+fma,+fsgsbase,+fxsr,+gfni,+invpcid,+lzcnt,+mmx,+movbe,+movdir64b,+movdiri,+mwaitx,+pclmul,+pku,+popcnt,+prfchw,+rdpid,+rdpru,+rdrnd,+rdseed,+sahf,+sha,+shstk,+sse,+sse2,+sse3,+sse4.1,+sse4.2,+sse4a,+ssse3,+vaes,+vpclmulqdq,+wbnoinvd,+x87,+xsave,+xsavec,+xsaveopt,+xsaves,-amx-bf16,-amx-complex,-amx-fp16,-amx-int8,-amx-tile,-avx10.1-256,-avx10.1-512,-avx512er,-avx512fp16,-avx512pf,-avxifma,-avxneconvert,-avxvnniint16,-avxvnniint8,-cldemote,-cmpccxadd,-enqcmd,-fma4,-hreset,-kl,-lwp,-pconfig,-prefetchi,-prefetchwt1,-ptwrite,-raoint,-rtm,-serialize,-sgx,-sha512,-sm3,-sm4,-tbm,-tsxldtrk,-uintr,-usermsr,-waitpkg,-widekl,-xop" }
attributes #4 = { nounwind uwtable "min-legal-vector-width"="512" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+64bit,+adx,+aes,+avx,+avx2,+avx512bf16,+avx512bitalg,+avx512bw,+avx512cd,+avx512dq,+avx512f,+avx512ifma,+avx512vbmi,+avx512vbmi2,+avx512vl,+avx512vnni,+avx512vp2intersect,+avx512vpopcntdq,+avxvnni,+bmi,+bmi2,+clflushopt,+clwb,+clzero,+cmov,+crc32,+cx16,+cx8,+evex512,+f16c,+fma,+fsgsbase,+fxsr,+gfni,+invpcid,+lzcnt,+mmx,+movbe,+movdir64b,+movdiri,+mwaitx,+pclmul,+pku,+popcnt,+prfchw,+rdpid,+rdpru,+rdrnd,+rdseed,+sahf,+sha,+shstk,+sse,+sse2,+sse3,+sse4.1,+sse4.2,+sse4a,+ssse3,+vaes,+vpclmulqdq,+wbnoinvd,+x87,+xsave,+xsavec,+xsaveopt,+xsaves,-amx-bf16,-amx-complex,-amx-fp16,-amx-int8,-amx-tile,-avx10.1-256,-avx10.1-512,-avx512er,-avx512fp16,-avx512pf,-avxifma,-avxneconvert,-avxvnniint16,-avxvnniint8,-cldemote,-cmpccxadd,-enqcmd,-fma4,-hreset,-kl,-lwp,-pconfig,-prefetchi,-prefetchwt1,-ptwrite,-raoint,-rtm,-serialize,-sgx,-sha512,-sm3,-sm4,-tbm,-tsxldtrk,-uintr,-usermsr,-waitpkg,-widekl,-xop" }
attributes #5 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
attributes #6 = { nocallback nofree nounwind willreturn memory(argmem: write) }

!llvm.module.flags = !{!0, !1, !2}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 8, !"PIC Level", i32 2}
!2 = !{i32 7, !"uwtable", i32 2}
!3 = distinct !{!3, !4}
!4 = !{!"llvm.loop.unroll.disable"}
!5 = distinct !{!5, !4}
