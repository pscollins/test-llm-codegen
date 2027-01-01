; ModuleID = '/home/patrick/code/test-llm-codegen/benchmarks/gemm/ref.c'
source_filename = "/home/patrick/code/test-llm-codegen/benchmarks/gemm/ref.c"
target datalayout = "e-m:e-p:64:64-i64:64-i128:128-n32:64-S128"
target triple = "riscv64-unknown-linux-gnu"

; Function Attrs: nounwind uwtable
define void @kernel_gemm(i32 noundef signext %0, i32 noundef signext %1, i32 noundef signext %2, double noundef %3, double noundef %4, ptr noalias noundef %5, ptr noalias noundef %6, ptr noalias noundef %7) #0 {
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
  store i32 %0, ptr %9, align 4, !tbaa !6
  store i32 %1, ptr %10, align 4, !tbaa !6
  store i32 %2, ptr %11, align 4, !tbaa !6
  store double %3, ptr %12, align 8, !tbaa !10
  store double %4, ptr %13, align 8, !tbaa !10
  store ptr %5, ptr %14, align 8, !tbaa !12
  store ptr %6, ptr %15, align 8, !tbaa !12
  store ptr %7, ptr %16, align 8, !tbaa !12
  call void @llvm.lifetime.start.p0(i64 4, ptr %17) #3
  store i32 0, ptr %17, align 4, !tbaa !6
  br label %23

23:                                               ; preds = %109, %8
  %24 = load i32, ptr %17, align 4, !tbaa !6
  %25 = load i32, ptr %9, align 4, !tbaa !6
  %26 = icmp slt i32 %24, %25
  br i1 %26, label %28, label %27

27:                                               ; preds = %23
  store i32 2, ptr %18, align 4
  call void @llvm.lifetime.end.p0(i64 4, ptr %17) #3
  br label %112

28:                                               ; preds = %23
  call void @llvm.lifetime.start.p0(i64 4, ptr %19) #3
  store i32 0, ptr %19, align 4, !tbaa !6
  br label %29

29:                                               ; preds = %48, %28
  %30 = load i32, ptr %19, align 4, !tbaa !6
  %31 = load i32, ptr %10, align 4, !tbaa !6
  %32 = icmp slt i32 %30, %31
  br i1 %32, label %34, label %33

33:                                               ; preds = %29
  store i32 5, ptr %18, align 4
  call void @llvm.lifetime.end.p0(i64 4, ptr %19) #3
  br label %51

34:                                               ; preds = %29
  %35 = load double, ptr %13, align 8, !tbaa !10
  %36 = load ptr, ptr %14, align 8, !tbaa !12
  %37 = load i32, ptr %17, align 4, !tbaa !6
  %38 = sext i32 %37 to i64
  %39 = load i32, ptr %10, align 4, !tbaa !6
  %40 = sext i32 %39 to i64
  %41 = mul i64 %38, %40
  %42 = load i32, ptr %19, align 4, !tbaa !6
  %43 = sext i32 %42 to i64
  %44 = add i64 %41, %43
  %45 = getelementptr inbounds double, ptr %36, i64 %44
  %46 = load double, ptr %45, align 8, !tbaa !10
  %47 = fmul double %46, %35
  store double %47, ptr %45, align 8, !tbaa !10
  br label %48

48:                                               ; preds = %34
  %49 = load i32, ptr %19, align 4, !tbaa !6
  %50 = add nsw i32 %49, 1
  store i32 %50, ptr %19, align 4, !tbaa !6
  br label %29, !llvm.loop !14

51:                                               ; preds = %33
  call void @llvm.lifetime.start.p0(i64 4, ptr %20) #3
  store i32 0, ptr %20, align 4, !tbaa !6
  br label %52

52:                                               ; preds = %105, %51
  %53 = load i32, ptr %20, align 4, !tbaa !6
  %54 = load i32, ptr %11, align 4, !tbaa !6
  %55 = icmp slt i32 %53, %54
  br i1 %55, label %57, label %56

56:                                               ; preds = %52
  store i32 8, ptr %18, align 4
  call void @llvm.lifetime.end.p0(i64 4, ptr %20) #3
  br label %108

57:                                               ; preds = %52
  call void @llvm.lifetime.start.p0(i64 8, ptr %21) #3
  %58 = load double, ptr %12, align 8, !tbaa !10
  %59 = load ptr, ptr %15, align 8, !tbaa !12
  %60 = load i32, ptr %17, align 4, !tbaa !6
  %61 = sext i32 %60 to i64
  %62 = load i32, ptr %11, align 4, !tbaa !6
  %63 = sext i32 %62 to i64
  %64 = mul i64 %61, %63
  %65 = load i32, ptr %20, align 4, !tbaa !6
  %66 = sext i32 %65 to i64
  %67 = add i64 %64, %66
  %68 = getelementptr inbounds double, ptr %59, i64 %67
  %69 = load double, ptr %68, align 8, !tbaa !10
  %70 = fmul double %58, %69
  store double %70, ptr %21, align 8, !tbaa !10
  call void @llvm.lifetime.start.p0(i64 4, ptr %22) #3
  store i32 0, ptr %22, align 4, !tbaa !6
  br label %71

71:                                               ; preds = %101, %57
  %72 = load i32, ptr %22, align 4, !tbaa !6
  %73 = load i32, ptr %10, align 4, !tbaa !6
  %74 = icmp slt i32 %72, %73
  br i1 %74, label %76, label %75

75:                                               ; preds = %71
  store i32 11, ptr %18, align 4
  call void @llvm.lifetime.end.p0(i64 4, ptr %22) #3
  br label %104

76:                                               ; preds = %71
  %77 = load double, ptr %21, align 8, !tbaa !10
  %78 = load ptr, ptr %16, align 8, !tbaa !12
  %79 = load i32, ptr %20, align 4, !tbaa !6
  %80 = sext i32 %79 to i64
  %81 = load i32, ptr %10, align 4, !tbaa !6
  %82 = sext i32 %81 to i64
  %83 = mul i64 %80, %82
  %84 = load i32, ptr %22, align 4, !tbaa !6
  %85 = sext i32 %84 to i64
  %86 = add i64 %83, %85
  %87 = getelementptr inbounds double, ptr %78, i64 %86
  %88 = load double, ptr %87, align 8, !tbaa !10
  %89 = load ptr, ptr %14, align 8, !tbaa !12
  %90 = load i32, ptr %17, align 4, !tbaa !6
  %91 = sext i32 %90 to i64
  %92 = load i32, ptr %10, align 4, !tbaa !6
  %93 = sext i32 %92 to i64
  %94 = mul i64 %91, %93
  %95 = load i32, ptr %22, align 4, !tbaa !6
  %96 = sext i32 %95 to i64
  %97 = add i64 %94, %96
  %98 = getelementptr inbounds double, ptr %89, i64 %97
  %99 = load double, ptr %98, align 8, !tbaa !10
  %100 = call double @llvm.fmuladd.f64(double %77, double %88, double %99)
  store double %100, ptr %98, align 8, !tbaa !10
  br label %101

101:                                              ; preds = %76
  %102 = load i32, ptr %22, align 4, !tbaa !6
  %103 = add nsw i32 %102, 1
  store i32 %103, ptr %22, align 4, !tbaa !6
  br label %71, !llvm.loop !16

104:                                              ; preds = %75
  call void @llvm.lifetime.end.p0(i64 8, ptr %21) #3
  br label %105

105:                                              ; preds = %104
  %106 = load i32, ptr %20, align 4, !tbaa !6
  %107 = add nsw i32 %106, 1
  store i32 %107, ptr %20, align 4, !tbaa !6
  br label %52, !llvm.loop !17

108:                                              ; preds = %56
  br label %109

109:                                              ; preds = %108
  %110 = load i32, ptr %17, align 4, !tbaa !6
  %111 = add nsw i32 %110, 1
  store i32 %111, ptr %17, align 4, !tbaa !6
  br label %23, !llvm.loop !18

112:                                              ; preds = %27
  ret void
}

; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.start.p0(i64 immarg, ptr nocapture) #1

; Function Attrs: nocallback nofree nosync nounwind willreturn memory(argmem: readwrite)
declare void @llvm.lifetime.end.p0(i64 immarg, ptr nocapture) #1

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare double @llvm.fmuladd.f64(double, double, double) #2

attributes #0 = { nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="generic-rv64" "target-features"="+64bit,+a,+c,+d,+f,+m,+relax,+zicsr,+zifencei,-e,-experimental-zacas,-experimental-zcmop,-experimental-zfbfmin,-experimental-zicfilp,-experimental-zicfiss,-experimental-zimop,-experimental-ztso,-experimental-zvfbfmin,-experimental-zvfbfwma,-h,-smaia,-smepmp,-ssaia,-svinval,-svnapot,-svpbmt,-v,-xcvalu,-xcvbi,-xcvbitmanip,-xcvelw,-xcvmac,-xcvmem,-xcvsimd,-xsfvcp,-xsfvfnrclipxfqf,-xsfvfwmaccqqq,-xsfvqmaccdod,-xsfvqmaccqoq,-xtheadba,-xtheadbb,-xtheadbs,-xtheadcmo,-xtheadcondmov,-xtheadfmemidx,-xtheadmac,-xtheadmemidx,-xtheadmempair,-xtheadsync,-xtheadvdot,-xventanacondops,-za128rs,-za64rs,-zawrs,-zba,-zbb,-zbc,-zbkb,-zbkc,-zbkx,-zbs,-zca,-zcb,-zcd,-zce,-zcf,-zcmp,-zcmt,-zdinx,-zfa,-zfh,-zfhmin,-zfinx,-zhinx,-zhinxmin,-zic64b,-zicbom,-zicbop,-zicboz,-ziccamoa,-ziccif,-zicclsm,-ziccrse,-zicntr,-zicond,-zihintntl,-zihintpause,-zihpm,-zk,-zkn,-zknd,-zkne,-zknh,-zkr,-zks,-zksed,-zksh,-zkt,-zmmul,-zvbb,-zvbc,-zve32f,-zve32x,-zve64d,-zve64f,-zve64x,-zvfh,-zvfhmin,-zvkb,-zvkg,-zvkn,-zvknc,-zvkned,-zvkng,-zvknha,-zvknhb,-zvks,-zvksc,-zvksed,-zvksg,-zvksh,-zvkt,-zvl1024b,-zvl128b,-zvl16384b,-zvl2048b,-zvl256b,-zvl32768b,-zvl32b,-zvl4096b,-zvl512b,-zvl64b,-zvl65536b,-zvl8192b" }
attributes #1 = { nocallback nofree nosync nounwind willreturn memory(argmem: readwrite) }
attributes #2 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
attributes #3 = { nounwind }

!llvm.module.flags = !{!0, !1, !2, !3, !4}
!llvm.ident = !{!5}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 1, !"target-abi", !"lp64d"}
!2 = !{i32 8, !"PIC Level", i32 2}
!3 = !{i32 7, !"uwtable", i32 2}
!4 = !{i32 8, !"SmallDataLimit", i32 0}
!5 = !{!"Ubuntu clang version 18.1.3 (1ubuntu1)"}
!6 = !{!7, !7, i64 0}
!7 = !{!"int", !8, i64 0}
!8 = !{!"omnipotent char", !9, i64 0}
!9 = !{!"Simple C/C++ TBAA"}
!10 = !{!11, !11, i64 0}
!11 = !{!"double", !8, i64 0}
!12 = !{!13, !13, i64 0}
!13 = !{!"any pointer", !8, i64 0}
!14 = distinct !{!14, !15}
!15 = !{!"llvm.loop.mustprogress"}
!16 = distinct !{!16, !15}
!17 = distinct !{!17, !15}
!18 = distinct !{!18, !15}
