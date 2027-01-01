; ModuleID = '/home/patrick/code/test-llm-codegen/benchmarks/gemm/ref.c'
source_filename = "/home/patrick/code/test-llm-codegen/benchmarks/gemm/ref.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-pc-linux-gnu"

; Function Attrs: nounwind uwtable
define void @kernel_gemm(i32 noundef %0, i32 noundef %1, i32 noundef %2, double noundef %3, double noundef %4, ptr noalias noundef %5, ptr noalias noundef %6, ptr noalias noundef %7) #0 {
  %9 = alloca i32, align 4
  %10 = alloca i32, align 4
  %11 = alloca i32, align 4
  %12 = alloca double, align 8
  %13 = alloca double, align 8
  %14 = alloca ptr, align 8
  %15 = alloca ptr, align 8
  %16 = alloca ptr, align 8
  %17 = alloca i32, align 4
  %18 = alloca i32, align 4
  %19 = alloca i32, align 4
  %20 = alloca i32, align 4
  %21 = alloca double, align 8
  %22 = alloca i32, align 4
  store i32 %0, ptr %9, align 4, !tbaa !4
  store i32 %1, ptr %10, align 4, !tbaa !4
  store i32 %2, ptr %11, align 4, !tbaa !4
  store double %3, ptr %12, align 8, !tbaa !8
  store double %4, ptr %13, align 8, !tbaa !8
  store ptr %5, ptr %14, align 8, !tbaa !10
  store ptr %6, ptr %15, align 8, !tbaa !10
  store ptr %7, ptr %16, align 8, !tbaa !10
  call void @llvm.lifetime.start.p0(i64 4, ptr %17) #3
  store i32 0, ptr %17, align 4, !tbaa !4
  br label %23

23:                                               ; preds = %109, %8
  %24 = load i32, ptr %17, align 4, !tbaa !4
  %25 = load i32, ptr %9, align 4, !tbaa !4
  %26 = icmp slt i32 %24, %25
  br i1 %26, label %28, label %27

27:                                               ; preds = %23
  store i32 2, ptr %18, align 4
  call void @llvm.lifetime.end.p0(i64 4, ptr %17) #3
  br label %112

28:                                               ; preds = %23
  call void @llvm.lifetime.start.p0(i64 4, ptr %19) #3
  store i32 0, ptr %19, align 4, !tbaa !4
  br label %29

29:                                               ; preds = %48, %28
  %30 = load i32, ptr %19, align 4, !tbaa !4
  %31 = load i32, ptr %10, align 4, !tbaa !4
  %32 = icmp slt i32 %30, %31
  br i1 %32, label %34, label %33

33:                                               ; preds = %29
  store i32 5, ptr %18, align 4
  call void @llvm.lifetime.end.p0(i64 4, ptr %19) #3
  br label %51

34:                                               ; preds = %29
  %35 = load double, ptr %13, align 8, !tbaa !8
  %36 = load ptr, ptr %14, align 8, !tbaa !10
  %37 = load i32, ptr %17, align 4, !tbaa !4
  %38 = sext i32 %37 to i64
  %39 = load i32, ptr %10, align 4, !tbaa !4
  %40 = sext i32 %39 to i64
  %41 = mul i64 %38, %40
  %42 = load i32, ptr %19, align 4, !tbaa !4
  %43 = sext i32 %42 to i64
  %44 = add i64 %41, %43
  %45 = getelementptr inbounds double, ptr %36, i64 %44
  %46 = load double, ptr %45, align 8, !tbaa !8
  %47 = fmul double %46, %35
  store double %47, ptr %45, align 8, !tbaa !8
  br label %48

48:                                               ; preds = %34
  %49 = load i32, ptr %19, align 4, !tbaa !4
  %50 = add nsw i32 %49, 1
  store i32 %50, ptr %19, align 4, !tbaa !4
  br label %29, !llvm.loop !12

51:                                               ; preds = %33
  call void @llvm.lifetime.start.p0(i64 4, ptr %20) #3
  store i32 0, ptr %20, align 4, !tbaa !4
  br label %52

52:                                               ; preds = %105, %51
  %53 = load i32, ptr %20, align 4, !tbaa !4
  %54 = load i32, ptr %11, align 4, !tbaa !4
  %55 = icmp slt i32 %53, %54
  br i1 %55, label %57, label %56

56:                                               ; preds = %52
  store i32 8, ptr %18, align 4
  call void @llvm.lifetime.end.p0(i64 4, ptr %20) #3
  br label %108

57:                                               ; preds = %52
  call void @llvm.lifetime.start.p0(i64 8, ptr %21) #3
  %58 = load double, ptr %12, align 8, !tbaa !8
  %59 = load ptr, ptr %15, align 8, !tbaa !10
  %60 = load i32, ptr %17, align 4, !tbaa !4
  %61 = sext i32 %60 to i64
  %62 = load i32, ptr %11, align 4, !tbaa !4
  %63 = sext i32 %62 to i64
  %64 = mul i64 %61, %63
  %65 = load i32, ptr %20, align 4, !tbaa !4
  %66 = sext i32 %65 to i64
  %67 = add i64 %64, %66
  %68 = getelementptr inbounds double, ptr %59, i64 %67
  %69 = load double, ptr %68, align 8, !tbaa !8
  %70 = fmul double %58, %69
  store double %70, ptr %21, align 8, !tbaa !8
  call void @llvm.lifetime.start.p0(i64 4, ptr %22) #3
  store i32 0, ptr %22, align 4, !tbaa !4
  br label %71

71:                                               ; preds = %101, %57
  %72 = load i32, ptr %22, align 4, !tbaa !4
  %73 = load i32, ptr %10, align 4, !tbaa !4
  %74 = icmp slt i32 %72, %73
  br i1 %74, label %76, label %75

75:                                               ; preds = %71
  store i32 11, ptr %18, align 4
  call void @llvm.lifetime.end.p0(i64 4, ptr %22) #3
  br label %104

76:                                               ; preds = %71
  %77 = load double, ptr %21, align 8, !tbaa !8
  %78 = load ptr, ptr %16, align 8, !tbaa !10
  %79 = load i32, ptr %20, align 4, !tbaa !4
  %80 = sext i32 %79 to i64
  %81 = load i32, ptr %10, align 4, !tbaa !4
  %82 = sext i32 %81 to i64
  %83 = mul i64 %80, %82
  %84 = load i32, ptr %22, align 4, !tbaa !4
  %85 = sext i32 %84 to i64
  %86 = add i64 %83, %85
  %87 = getelementptr inbounds double, ptr %78, i64 %86
  %88 = load double, ptr %87, align 8, !tbaa !8
  %89 = load ptr, ptr %14, align 8, !tbaa !10
  %90 = load i32, ptr %17, align 4, !tbaa !4
  %91 = sext i32 %90 to i64
  %92 = load i32, ptr %10, align 4, !tbaa !4
  %93 = sext i32 %92 to i64
  %94 = mul i64 %91, %93
  %95 = load i32, ptr %22, align 4, !tbaa !4
  %96 = sext i32 %95 to i64
  %97 = add i64 %94, %96
  %98 = getelementptr inbounds double, ptr %89, i64 %97
  %99 = load double, ptr %98, align 8, !tbaa !8
  %100 = call double @llvm.fmuladd.f64(double %77, double %88, double %99)
  store double %100, ptr %98, align 8, !tbaa !8
  br label %101

101:                                              ; preds = %76
  %102 = load i32, ptr %22, align 4, !tbaa !4
  %103 = add nsw i32 %102, 1
  store i32 %103, ptr %22, align 4, !tbaa !4
  br label %71, !llvm.loop !14

104:                                              ; preds = %75
  call void @llvm.lifetime.end.p0(i64 8, ptr %21) #3
  br label %105

105:                                              ; preds = %104
  %106 = load i32, ptr %20, align 4, !tbaa !4
  %107 = add nsw i32 %106, 1
  store i32 %107, ptr %20, align 4, !tbaa !4
  br label %52, !llvm.loop !15

108:                                              ; preds = %56
  br label %109

109:                                              ; preds = %108
  %110 = load i32, ptr %17, align 4, !tbaa !4
  %111 = add nsw i32 %110, 1
  store i32 %111, ptr %17, align 4, !tbaa !4
  br label %23, !llvm.loop !16

112:                                              ; preds = %27
  ret void
}

; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr nocapture) #1

; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr nocapture) #1

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare double @llvm.fmuladd.f64(double, double, double) #2

attributes #0 = { nounwind uwtable "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+64bit,+adx,+aes,+avx,+avx2,+avx512bf16,+avx512bitalg,+avx512bw,+avx512cd,+avx512dq,+avx512f,+avx512ifma,+avx512vbmi,+avx512vbmi2,+avx512vl,+avx512vnni,+avx512vp2intersect,+avx512vpopcntdq,+avxvnni,+bmi,+bmi2,+clflushopt,+clwb,+clzero,+cmov,+crc32,+cx16,+cx8,+evex512,+f16c,+fma,+fsgsbase,+fxsr,+gfni,+invpcid,+lzcnt,+mmx,+movbe,+movdir64b,+movdiri,+mwaitx,+pclmul,+pku,+popcnt,+prfchw,+rdpid,+rdpru,+rdrnd,+rdseed,+sahf,+sha,+shstk,+sse,+sse2,+sse3,+sse4.1,+sse4.2,+sse4a,+ssse3,+vaes,+vpclmulqdq,+wbnoinvd,+x87,+xsave,+xsavec,+xsaveopt,+xsaves,-amx-bf16,-amx-complex,-amx-fp16,-amx-int8,-amx-tile,-avx10.1-256,-avx10.1-512,-avx512er,-avx512fp16,-avx512pf,-avxifma,-avxneconvert,-avxvnniint16,-avxvnniint8,-cldemote,-cmpccxadd,-enqcmd,-fma4,-hreset,-kl,-lwp,-pconfig,-prefetchi,-prefetchwt1,-ptwrite,-raoint,-rtm,-serialize,-sgx,-sha512,-sm3,-sm4,-tbm,-tsxldtrk,-uintr,-usermsr,-waitpkg,-widekl,-xop" }
attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
attributes #3 = { nounwind }

!llvm.module.flags = !{!0, !1, !2}
!llvm.ident = !{!3}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 8, !"PIC Level", i32 2}
!2 = !{i32 7, !"uwtable", i32 2}
!3 = !{!"Ubuntu clang version 18.1.3 (1ubuntu1)"}
!4 = !{!5, !5, i64 0}
!5 = !{!"int", !6, i64 0}
!6 = !{!"omnipotent char", !7, i64 0}
!7 = !{!"Simple C/C++ TBAA"}
!8 = !{!9, !9, i64 0}
!9 = !{!"double", !6, i64 0}
!10 = !{!11, !11, i64 0}
!11 = !{!"any pointer", !6, i64 0}
!12 = distinct !{!12, !13}
!13 = !{!"llvm.loop.mustprogress"}
!14 = distinct !{!14, !13}
!15 = distinct !{!15, !13}
!16 = distinct !{!16, !13}
