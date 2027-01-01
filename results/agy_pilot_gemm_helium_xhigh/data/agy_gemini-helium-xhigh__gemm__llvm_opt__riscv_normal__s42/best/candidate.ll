; ModuleID = '<stdin>'
source_filename = "/home/patrick/code/test-llm-codegen/benchmarks/gemm/ref.c"
target datalayout = "e-m:e-p:64:64-i64:64-i128:128-n32:64-S128"
target triple = "riscv64-unknown-linux-gnu"

; Function Attrs: mustprogress nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare double @llvm.fma.f64(double, double, double) #0

; Function Attrs: noinline nounwind uwtable
define internal fastcc void @winograd_k48_bnz_j4(i64 %n_i4, i64 %n_j6, ptr nocapture readonly %pA, i64 %sA, ptr nocapture readonly %pB, i64 %sB, ptr nocapture %pC, ptr nocapture %work) unnamed_addr #1 {
entry:
  tail call void asm sideeffect ".macro _k0f_m1 o\0Afld f24,0(s2)\0Afld f25,0(t5)\0Afld f26,0(t6)\0Afld f27,0(t3)\0Afld f28,(\\o)($4)\0Afld f29,(\\o+8)($4)\0Afmul.d f0,f24,f28\0Afmul.d f6,f25,f28\0Afmul.d f12,f26,f28\0Afmul.d f18,f27,f28\0Afld f28,(\\o+16)($4)\0Afmul.d f1,f24,f29\0Afmul.d f7,f25,f29\0Afmul.d f13,f26,f29\0Afmul.d f19,f27,f29\0Afld f29,(\\o+24)($4)\0Afmul.d f2,f24,f28\0Afmul.d f8,f25,f28\0Afmul.d f14,f26,f28\0Afmul.d f20,f27,f28\0Afld f28,(\\o+32)($4)\0Afmul.d f3,f24,f29\0Afmul.d f9,f25,f29\0Afmul.d f15,f26,f29\0Afmul.d f21,f27,f29\0Afld f29,(\\o+40)($4)\0Aadd t4,$4,$5\0Afmul.d f4,f24,f28\0Afmul.d f10,f25,f28\0Afmul.d f16,f26,f28\0Afmul.d f22,f27,f28\0Afmul.d f5,f24,f29\0Afmul.d f11,f25,f29\0Afmul.d f17,f26,f29\0Afmul.d f23,f27,f29\0A.endm\0A.macro _krf o,bo\0Afld f24,\\o(s2)\0Afld f25,\\o(t5)\0Afld f26,\\o(t6)\0Afld f27,\\o(t3)\0Afld f28,(\\bo)(t4)\0Afld f29,(\\bo+8)(t4)\0Afmadd.d f0,f24,f28,f0\0Afmadd.d f6,f25,f28,f6\0Afmadd.d f12,f26,f28,f12\0Afmadd.d f18,f27,f28,f18\0Afld f28,(\\bo+16)(t4)\0Afmadd.d f1,f24,f29,f1\0Afmadd.d f7,f25,f29,f7\0Afmadd.d f13,f26,f29,f13\0Afmadd.d f19,f27,f29,f19\0Afld f29,(\\bo+24)(t4)\0Afmadd.d f2,f24,f28,f2\0Afmadd.d f8,f25,f28,f8\0Afmadd.d f14,f26,f28,f14\0Afmadd.d f20,f27,f28,f20\0Afld f28,(\\bo+32)(t4)\0Afmadd.d f3,f24,f29,f3\0Afmadd.d f9,f25,f29,f9\0Afmadd.d f15,f26,f29,f15\0Afmadd.d f21,f27,f29,f21\0Afld f29,(\\bo+40)(t4)\0Aadd t4,t4,$5\0Afmadd.d f4,f24,f28,f4\0Afmadd.d f10,f25,f28,f10\0Afmadd.d f16,f26,f28,f16\0Afmadd.d f22,f27,f28,f22\0Afmadd.d f5,f24,f29,f5\0Afmadd.d f11,f25,f29,f11\0Afmadd.d f17,f26,f29,f17\0Afmadd.d f23,f27,f29,f23\0A.endm\0A.macro _krfn o,bo\0Afld f24,\\o(s2)\0Afld f25,\\o(t5)\0Afld f26,\\o(t6)\0Afld f27,\\o(t3)\0Afld f28,(\\bo)(t4)\0Afld f29,(\\bo+8)(t4)\0Afmadd.d f0,f24,f28,f0\0Afmadd.d f6,f25,f28,f6\0Afmadd.d f12,f26,f28,f12\0Afmadd.d f18,f27,f28,f18\0Afld f28,(\\bo+16)(t4)\0Afmadd.d f1,f24,f29,f1\0Afmadd.d f7,f25,f29,f7\0Afmadd.d f13,f26,f29,f13\0Afmadd.d f19,f27,f29,f19\0Afld f29,(\\bo+24)(t4)\0Afmadd.d f2,f24,f28,f2\0Afmadd.d f8,f25,f28,f8\0Afmadd.d f14,f26,f28,f14\0Afmadd.d f20,f27,f28,f20\0Afld f28,(\\bo+32)(t4)\0Afmadd.d f3,f24,f29,f3\0Afmadd.d f9,f25,f29,f9\0Afmadd.d f15,f26,f29,f15\0Afmadd.d f21,f27,f29,f21\0Afld f29,(\\bo+40)(t4)\0Afmadd.d f4,f24,f28,f4\0Afmadd.d f10,f25,f28,f10\0Afmadd.d f16,f26,f28,f16\0Afmadd.d f22,f27,f28,f22\0Afmadd.d f5,f24,f29,f5\0Afmadd.d f11,f25,f29,f11\0Afmadd.d f17,f26,f29,f17\0Afmadd.d f23,f27,f29,f23\0A.endm\0A.macro _krf_s0 bo\0Afld f24,192(s2)\0Afld f25,192(t5)\0Afld f26,192(t6)\0Afld f27,192(t3)\0Afld f28,(\\bo)(s11)\0Afld f29,(\\bo+8)(s11)\0Afsd f0,(-1728+0)($7)\0Afsd f6,(-1728+48)($7)\0Afsd f12,(-1728+96)($7)\0Afsd f18,(-1728+144)($7)\0Afmadd.d f0,f24,f28,f0\0Afmadd.d f6,f25,f28,f6\0Afmadd.d f12,f26,f28,f12\0Afmadd.d f18,f27,f28,f18\0Afld f28,(\\bo+16)(s11)\0Afsd f1,(-1728+8)($7)\0Afsd f7,(-1728+56)($7)\0Afsd f13,(-1728+104)($7)\0Afsd f19,(-1728+152)($7)\0Afmadd.d f1,f24,f29,f1\0Afmadd.d f7,f25,f29,f7\0Afmadd.d f13,f26,f29,f13\0Afmadd.d f19,f27,f29,f19\0Afld f29,(\\bo+24)(s11)\0Afsd f2,(-1728+16)($7)\0Afsd f8,(-1728+64)($7)\0Afsd f14,(-1728+112)($7)\0Afsd f20,(-1728+160)($7)\0Afmadd.d f2,f24,f28,f2\0Afmadd.d f8,f25,f28,f8\0Afmadd.d f14,f26,f28,f14\0Afmadd.d f20,f27,f28,f20\0Afld f28,(\\bo+32)(s11)\0Afsd f3,(-1728+24)($7)\0Afsd f9,(-1728+72)($7)\0Afsd f15,(-1728+120)($7)\0Afsd f21,(-1728+168)($7)\0Afmadd.d f3,f24,f29,f3\0Afmadd.d f9,f25,f29,f9\0Afmadd.d f15,f26,f29,f15\0Afmadd.d f21,f27,f29,f21\0Afld f29,(\\bo+40)(s11)\0Aadd t4,s11,$5\0Afsd f4,(-1728+32)($7)\0Afsd f10,(-1728+80)($7)\0Afsd f16,(-1728+128)($7)\0Afsd f22,(-1728+176)($7)\0Afmadd.d f4,f24,f28,f4\0Afmadd.d f10,f25,f28,f10\0Afmadd.d f16,f26,f28,f16\0Afmadd.d f22,f27,f28,f22\0Afsd f5,(-1728+40)($7)\0Afsd f11,(-1728+88)($7)\0Afsd f17,(-1728+136)($7)\0Afsd f23,(-1728+184)($7)\0Afmadd.d f5,f24,f29,f5\0Afmadd.d f11,f25,f29,f11\0Afmadd.d f17,f26,f29,f17\0Afmadd.d f23,f27,f29,f23\0A.endm\0A.macro _krm3_0 bo\0Afld f24,960($7)\0Afld f25,1152($7)\0Afld f26,1344($7)\0Afld f27,1536($7)\0Afld f28,(\\bo)(s4)\0Afld f29,(\\bo+8)(s4)\0Afmadd.d f0,f24,f28,f0\0Afmadd.d f6,f25,f28,f6\0Afmadd.d f12,f26,f28,f12\0Afmadd.d f18,f27,f28,f18\0Afld f28,(\\bo+16)(s4)\0Afmadd.d f1,f24,f29,f1\0Afmadd.d f7,f25,f29,f7\0Afmadd.d f13,f26,f29,f13\0Afmadd.d f19,f27,f29,f19\0Afld f29,(\\bo+24)(s4)\0Afmadd.d f2,f24,f28,f2\0Afmadd.d f8,f25,f28,f8\0Afmadd.d f14,f26,f28,f14\0Afmadd.d f20,f27,f28,f20\0Afld f28,(\\bo+32)(s4)\0Afmadd.d f3,f24,f29,f3\0Afmadd.d f9,f25,f29,f9\0Afmadd.d f15,f26,f29,f15\0Afmadd.d f21,f27,f29,f21\0Afld f29,(\\bo+40)(s4)\0Aadd t4,s4,$5\0Afmadd.d f4,f24,f28,f4\0Afmadd.d f10,f25,f28,f10\0Afmadd.d f16,f26,f28,f16\0Afmadd.d f22,f27,f28,f22\0Afmadd.d f5,f24,f29,f5\0Afmadd.d f11,f25,f29,f11\0Afmadd.d f17,f26,f29,f17\0Afmadd.d f23,f27,f29,f23\0A.endm\0A.macro _krm3 o,bo\0Afld f24,(\\o+960)($7)\0Afld f25,(\\o+1152)($7)\0Afld f26,(\\o+1344)($7)\0Afld f27,(\\o+1536)($7)\0Afld f28,(\\bo)(t4)\0Afld f29,(\\bo+8)(t4)\0Afmadd.d f0,f24,f28,f0\0Afmadd.d f6,f25,f28,f6\0Afmadd.d f12,f26,f28,f12\0Afmadd.d f18,f27,f28,f18\0Afld f28,(\\bo+16)(t4)\0Afmadd.d f1,f24,f29,f1\0Afmadd.d f7,f25,f29,f7\0Afmadd.d f13,f26,f29,f13\0Afmadd.d f19,f27,f29,f19\0Afld f29,(\\bo+24)(t4)\0Afmadd.d f2,f24,f28,f2\0Afmadd.d f8,f25,f28,f8\0Afmadd.d f14,f26,f28,f14\0Afmadd.d f20,f27,f28,f20\0Afld f28,(\\bo+32)(t4)\0Afmadd.d f3,f24,f29,f3\0Afmadd.d f9,f25,f29,f9\0Afmadd.d f15,f26,f29,f15\0Afmadd.d f21,f27,f29,f21\0Afld f29,(\\bo+40)(t4)\0Aadd t4,t4,$5\0Afmadd.d f4,f24,f28,f4\0Afmadd.d f10,f25,f28,f10\0Afmadd.d f16,f26,f28,f16\0Afmadd.d f22,f27,f28,f22\0Afmadd.d f5,f24,f29,f5\0Afmadd.d f11,f25,f29,f11\0Afmadd.d f17,f26,f29,f17\0Afmadd.d f23,f27,f29,f23\0A.endm\0A.macro _krm3n o,bo\0Afld f24,(\\o+960)($7)\0Afld f25,(\\o+1152)($7)\0Afld f26,(\\o+1344)($7)\0Afld f27,(\\o+1536)($7)\0Afld f28,(\\bo)(t4)\0Afld f29,(\\bo+8)(t4)\0Afmadd.d f0,f24,f28,f0\0Afmadd.d f6,f25,f28,f6\0Afmadd.d f12,f26,f28,f12\0Afmadd.d f18,f27,f28,f18\0Afld f28,(\\bo+16)(t4)\0Afmadd.d f1,f24,f29,f1\0Afmadd.d f7,f25,f29,f7\0Afmadd.d f13,f26,f29,f13\0Afmadd.d f19,f27,f29,f19\0Afld f29,(\\bo+24)(t4)\0Afmadd.d f2,f24,f28,f2\0Afmadd.d f8,f25,f28,f8\0Afmadd.d f14,f26,f28,f14\0Afmadd.d f20,f27,f28,f20\0Afld f28,(\\bo+32)(t4)\0Afmadd.d f3,f24,f29,f3\0Afmadd.d f9,f25,f29,f9\0Afmadd.d f15,f26,f29,f15\0Afmadd.d f21,f27,f29,f21\0Afld f29,(\\bo+40)(t4)\0Afmadd.d f4,f24,f28,f4\0Afmadd.d f10,f25,f28,f10\0Afmadd.d f16,f26,f28,f16\0Afmadd.d f22,f27,f28,f22\0Afmadd.d f5,f24,f29,f5\0Afmadd.d f11,f25,f29,f11\0Afmadd.d f17,f26,f29,f17\0Afmadd.d f23,f27,f29,f23\0A.endm\0A.macro _ks2_l0\0Afld f0,-1728($7)\0Afld f6,-1680($7)\0Afld f12,-1632($7)\0Afld f18,-1584($7)\0Afld f24,-576($7)\0Afld f25,-384($7)\0Afld f26,-192($7)\0Afld f27,0($7)\0Afld f28,-888(s7)\0Afld f29,-880(s7)\0Afld f1,-1720($7)\0Afld f7,-1672($7)\0Afld f13,-1624($7)\0Afld f19,-1576($7)\0Afmadd.d f0,f24,f28,f0\0Afmadd.d f6,f25,f28,f6\0Afmadd.d f12,f26,f28,f12\0Afmadd.d f18,f27,f28,f18\0Afld f28,-872(s7)\0Afld f2,-1712($7)\0Afld f8,-1664($7)\0Afld f14,-1616($7)\0Afld f20,-1568($7)\0Afmadd.d f1,f24,f29,f1\0Afmadd.d f7,f25,f29,f7\0Afmadd.d f13,f26,f29,f13\0Afmadd.d f19,f27,f29,f19\0Afld f29,-864(s7)\0Afld f3,-1704($7)\0Afld f9,-1656($7)\0Afld f15,-1608($7)\0Afld f21,-1560($7)\0Afmadd.d f2,f24,f28,f2\0Afmadd.d f8,f25,f28,f8\0Afmadd.d f14,f26,f28,f14\0Afmadd.d f20,f27,f28,f20\0Afld f28,-856(s7)\0Afld f4,-1696($7)\0Afld f10,-1648($7)\0Afld f16,-1600($7)\0Afld f22,-1552($7)\0Afmadd.d f3,f24,f29,f3\0Afmadd.d f9,f25,f29,f9\0Afmadd.d f15,f26,f29,f15\0Afmadd.d f21,f27,f29,f21\0Afld f29,-848(s7)\0Afld f5,-1688($7)\0Afld f11,-1640($7)\0Afld f17,-1592($7)\0Afld f23,-1544($7)\0Afmadd.d f4,f24,f28,f4\0Afmadd.d f10,f25,f28,f10\0Afmadd.d f16,f26,f28,f16\0Afmadd.d f22,f27,f28,f22\0Afmadd.d f5,f24,f29,f5\0Afmadd.d f11,f25,f29,f11\0Afmadd.d f17,f26,f29,f17\0Afmadd.d f23,f27,f29,f23\0A.endm\0A.macro _ks2 k\0Afld f24,(\\k*8+-576)($7)\0Afld f25,(\\k*8+-384)($7)\0Afld f26,(\\k*8+-192)($7)\0Afld f27,(\\k*8+0)($7)\0Afld f28,(\\k*48-888)(s7)\0Afld f29,(\\k*48-888+8)(s7)\0Afmadd.d f0,f24,f28,f0\0Afmadd.d f6,f25,f28,f6\0Afmadd.d f12,f26,f28,f12\0Afmadd.d f18,f27,f28,f18\0Afld f28,(\\k*48-888+16)(s7)\0Afmadd.d f1,f24,f29,f1\0Afmadd.d f7,f25,f29,f7\0Afmadd.d f13,f26,f29,f13\0Afmadd.d f19,f27,f29,f19\0Afld f29,(\\k*48-888+24)(s7)\0Afmadd.d f2,f24,f28,f2\0Afmadd.d f8,f25,f28,f8\0Afmadd.d f14,f26,f28,f14\0Afmadd.d f20,f27,f28,f20\0Afld f28,(\\k*48-888+32)(s7)\0Afmadd.d f3,f24,f29,f3\0Afmadd.d f9,f25,f29,f9\0Afmadd.d f15,f26,f29,f15\0Afmadd.d f21,f27,f29,f21\0Afld f29,(\\k*48-888+40)(s7)\0Afmadd.d f4,f24,f28,f4\0Afmadd.d f10,f25,f28,f10\0Afmadd.d f16,f26,f28,f16\0Afmadd.d f22,f27,f28,f22\0Afmadd.d f5,f24,f29,f5\0Afmadd.d f11,f25,f29,f11\0Afmadd.d f17,f26,f29,f17\0Afmadd.d f23,f27,f29,f23\0A.endm\0A.macro _ks3_s0\0Afld f24,192($7)\0Afld f25,384($7)\0Afld f26,576($7)\0Afld f27,768($7)\0Afld f28,(264)(s7)\0Afld f29,(264+8)(s7)\0Afsd f0,(-1728+0)($7)\0Afsd f6,(-1728+48)($7)\0Afsd f12,(-1728+96)($7)\0Afsd f18,(-1728+144)($7)\0Afmadd.d f0,f24,f28,f0\0Afmadd.d f6,f25,f28,f6\0Afmadd.d f12,f26,f28,f12\0Afmadd.d f18,f27,f28,f18\0Afld f28,(264+16)(s7)\0Afsd f1,(-1728+8)($7)\0Afsd f7,(-1728+56)($7)\0Afsd f13,(-1728+104)($7)\0Afsd f19,(-1728+152)($7)\0Afmadd.d f1,f24,f29,f1\0Afmadd.d f7,f25,f29,f7\0Afmadd.d f13,f26,f29,f13\0Afmadd.d f19,f27,f29,f19\0Afld f29,(264+24)(s7)\0Afsd f2,(-1728+16)($7)\0Afsd f8,(-1728+64)($7)\0Afsd f14,(-1728+112)($7)\0Afsd f20,(-1728+160)($7)\0Afmadd.d f2,f24,f28,f2\0Afmadd.d f8,f25,f28,f8\0Afmadd.d f14,f26,f28,f14\0Afmadd.d f20,f27,f28,f20\0Afld f28,(264+32)(s7)\0Afsd f3,(-1728+24)($7)\0Afsd f9,(-1728+72)($7)\0Afsd f15,(-1728+120)($7)\0Afsd f21,(-1728+168)($7)\0Afmadd.d f3,f24,f29,f3\0Afmadd.d f9,f25,f29,f9\0Afmadd.d f15,f26,f29,f15\0Afmadd.d f21,f27,f29,f21\0Afld f29,(264+40)(s7)\0Afsd f4,(-1728+32)($7)\0Afsd f10,(-1728+80)($7)\0Afsd f16,(-1728+128)($7)\0Afsd f22,(-1728+176)($7)\0Afmadd.d f4,f24,f28,f4\0Afmadd.d f10,f25,f28,f10\0Afmadd.d f16,f26,f28,f16\0Afmadd.d f22,f27,f28,f22\0Afsd f5,(-1728+40)($7)\0Afsd f11,(-1728+88)($7)\0Afsd f17,(-1728+136)($7)\0Afsd f23,(-1728+184)($7)\0Afmadd.d f5,f24,f29,f5\0Afmadd.d f11,f25,f29,f11\0Afmadd.d f17,f26,f29,f17\0Afmadd.d f23,f27,f29,f23\0A.endm\0A.macro _ks3 k\0Afld f24,(\\k*8+192)($7)\0Afld f25,(\\k*8+384)($7)\0Afld f26,(\\k*8+576)($7)\0Afld f27,(\\k*8+768)($7)\0Afld f28,(\\k*48+264)(s7)\0Afld f29,(\\k*48+264+8)(s7)\0Afmadd.d f0,f24,f28,f0\0Afmadd.d f6,f25,f28,f6\0Afmadd.d f12,f26,f28,f12\0Afmadd.d f18,f27,f28,f18\0Afld f28,(\\k*48+264+16)(s7)\0Afmadd.d f1,f24,f29,f1\0Afmadd.d f7,f25,f29,f7\0Afmadd.d f13,f26,f29,f13\0Afmadd.d f19,f27,f29,f19\0Afld f29,(\\k*48+264+24)(s7)\0Afmadd.d f2,f24,f28,f2\0Afmadd.d f8,f25,f28,f8\0Afmadd.d f14,f26,f28,f14\0Afmadd.d f20,f27,f28,f20\0Afld f28,(\\k*48+264+32)(s7)\0Afmadd.d f3,f24,f29,f3\0Afmadd.d f9,f25,f29,f9\0Afmadd.d f15,f26,f29,f15\0Afmadd.d f21,f27,f29,f21\0Afld f29,(\\k*48+264+40)(s7)\0Afmadd.d f4,f24,f28,f4\0Afmadd.d f10,f25,f28,f10\0Afmadd.d f16,f26,f28,f16\0Afmadd.d f22,f27,f28,f22\0Afmadd.d f5,f24,f29,f5\0Afmadd.d f11,f25,f29,f11\0Afmadd.d f17,f26,f29,f17\0Afmadd.d f23,f27,f29,f23\0A.endm\0A.macro _kn_s0\0Afld f24,192(t0)\0Afld f25,192(t1)\0Afld f26,192(t2)\0Afld f27,192(t3)\0Afld f28,(0)(t4)\0Afld f29,(0+8)(t4)\0Afsd f0,(-1536+0)($7)\0Afsd f6,(-1536+48)($7)\0Afsd f12,(-1536+96)($7)\0Afsd f18,(-1536+144)($7)\0Afnmsub.d f0,f24,f28,f0\0Afnmsub.d f6,f25,f28,f6\0Afnmsub.d f12,f26,f28,f12\0Afnmsub.d f18,f27,f28,f18\0Afld f28,(0+16)(t4)\0Afsd f1,(-1536+8)($7)\0Afsd f7,(-1536+56)($7)\0Afsd f13,(-1536+104)($7)\0Afsd f19,(-1536+152)($7)\0Afnmsub.d f1,f24,f29,f1\0Afnmsub.d f7,f25,f29,f7\0Afnmsub.d f13,f26,f29,f13\0Afnmsub.d f19,f27,f29,f19\0Afld f29,(0+24)(t4)\0Afsd f2,(-1536+16)($7)\0Afsd f8,(-1536+64)($7)\0Afsd f14,(-1536+112)($7)\0Afsd f20,(-1536+160)($7)\0Afnmsub.d f2,f24,f28,f2\0Afnmsub.d f8,f25,f28,f8\0Afnmsub.d f14,f26,f28,f14\0Afnmsub.d f20,f27,f28,f20\0Afld f28,(0+32)(t4)\0Afsd f3,(-1536+24)($7)\0Afsd f9,(-1536+72)($7)\0Afsd f15,(-1536+120)($7)\0Afsd f21,(-1536+168)($7)\0Afnmsub.d f3,f24,f29,f3\0Afnmsub.d f9,f25,f29,f9\0Afnmsub.d f15,f26,f29,f15\0Afnmsub.d f21,f27,f29,f21\0Afld f29,(0+40)(t4)\0Afsd f4,(-1536+32)($7)\0Afsd f10,(-1536+80)($7)\0Afsd f16,(-1536+128)($7)\0Afsd f22,(-1536+176)($7)\0Afnmsub.d f4,f24,f28,f4\0Afnmsub.d f10,f25,f28,f10\0Afnmsub.d f16,f26,f28,f16\0Afnmsub.d f22,f27,f28,f22\0Afsd f5,(-1536+40)($7)\0Afsd f11,(-1536+88)($7)\0Afsd f17,(-1536+136)($7)\0Afsd f23,(-1536+184)($7)\0Afnmsub.d f5,f24,f29,f5\0Afnmsub.d f11,f25,f29,f11\0Afnmsub.d f17,f26,f29,f17\0Afnmsub.d f23,f27,f29,f23\0A.endm\0A.macro _kn k\0Afld f24,(\\k*8+192)(t0)\0Afld f25,(\\k*8+192)(t1)\0Afld f26,(\\k*8+192)(t2)\0Afld f27,(\\k*8+192)(t3)\0Afld f28,(\\k*48)(t4)\0Afld f29,(\\k*48+8)(t4)\0Afnmsub.d f0,f24,f28,f0\0Afnmsub.d f6,f25,f28,f6\0Afnmsub.d f12,f26,f28,f12\0Afnmsub.d f18,f27,f28,f18\0Afld f28,(\\k*48+16)(t4)\0Afnmsub.d f1,f24,f29,f1\0Afnmsub.d f7,f25,f29,f7\0Afnmsub.d f13,f26,f29,f13\0Afnmsub.d f19,f27,f29,f19\0Afld f29,(\\k*48+24)(t4)\0Afnmsub.d f2,f24,f28,f2\0Afnmsub.d f8,f25,f28,f8\0Afnmsub.d f14,f26,f28,f14\0Afnmsub.d f20,f27,f28,f20\0Afld f28,(\\k*48+32)(t4)\0Afnmsub.d f3,f24,f29,f3\0Afnmsub.d f9,f25,f29,f9\0Afnmsub.d f15,f26,f29,f15\0Afnmsub.d f21,f27,f29,f21\0Afld f29,(\\k*48+40)(t4)\0Afnmsub.d f4,f24,f28,f4\0Afnmsub.d f10,f25,f28,f10\0Afnmsub.d f16,f26,f28,f16\0Afnmsub.d f22,f27,f28,f22\0Afnmsub.d f5,f24,f29,f5\0Afnmsub.d f11,f25,f29,f11\0Afnmsub.d f17,f26,f29,f17\0Afnmsub.d f23,f27,f29,f23\0A.endm\0A.macro _k0fs1\0Afld f24,-1344($7)\0Afld f25,-1152($7)\0Afld f26,-960($7)\0Afld f27,-768($7)\0Afld f28,(-2040)(s7)\0Afld f29,(-2040+8)(s7)\0Afmul.d f0,f24,f28\0Afmul.d f6,f25,f28\0Afmul.d f12,f26,f28\0Afmul.d f18,f27,f28\0Afld f28,(-2040+16)(s7)\0Afmul.d f1,f24,f29\0Afmul.d f7,f25,f29\0Afmul.d f13,f26,f29\0Afmul.d f19,f27,f29\0Afld f29,(-2040+24)(s7)\0Afmul.d f2,f24,f28\0Afmul.d f8,f25,f28\0Afmul.d f14,f26,f28\0Afmul.d f20,f27,f28\0Afld f28,(-2040+32)(s7)\0Afmul.d f3,f24,f29\0Afmul.d f9,f25,f29\0Afmul.d f15,f26,f29\0Afmul.d f21,f27,f29\0Afld f29,(-2040+40)(s7)\0Afmul.d f4,f24,f28\0Afmul.d f10,f25,f28\0Afmul.d f16,f26,f28\0Afmul.d f22,f27,f28\0Afmul.d f5,f24,f29\0Afmul.d f11,f25,f29\0Afmul.d f17,f26,f29\0Afmul.d f23,f27,f29\0A.endm\0A.macro _ks1 k\0Afld f24,(\\k*8+-1344)($7)\0Afld f25,(\\k*8+-1152)($7)\0Afld f26,(\\k*8+-960)($7)\0Afld f27,(\\k*8+-768)($7)\0Afld f28,(\\k*48-2040)(s7)\0Afld f29,(\\k*48-2040+8)(s7)\0Afmadd.d f0,f24,f28,f0\0Afmadd.d f6,f25,f28,f6\0Afmadd.d f12,f26,f28,f12\0Afmadd.d f18,f27,f28,f18\0Afld f28,(\\k*48-2040+16)(s7)\0Afmadd.d f1,f24,f29,f1\0Afmadd.d f7,f25,f29,f7\0Afmadd.d f13,f26,f29,f13\0Afmadd.d f19,f27,f29,f19\0Afld f29,(\\k*48-2040+24)(s7)\0Afmadd.d f2,f24,f28,f2\0Afmadd.d f8,f25,f28,f8\0Afmadd.d f14,f26,f28,f14\0Afmadd.d f20,f27,f28,f20\0Afld f28,(\\k*48-2040+32)(s7)\0Afmadd.d f3,f24,f29,f3\0Afmadd.d f9,f25,f29,f9\0Afmadd.d f15,f26,f29,f15\0Afmadd.d f21,f27,f29,f21\0Afld f29,(\\k*48-2040+40)(s7)\0Afmadd.d f4,f24,f28,f4\0Afmadd.d f10,f25,f28,f10\0Afmadd.d f16,f26,f28,f16\0Afmadd.d f22,f27,f28,f22\0Afmadd.d f5,f24,f29,f5\0Afmadd.d f11,f25,f29,f11\0Afmadd.d f17,f26,f29,f17\0Afmadd.d f23,f27,f29,f23\0A.endm\0A.macro _ero tr,co,a0,a1,a2,a3,a4,a5\0Afld f24,(\\co+0)(\\tr)\0Afld f25,(\\co+8)(\\tr)\0Afld f26,(\\co+16)(\\tr)\0Afld f27,(\\co+24)(\\tr)\0Afld f28,(\\co+32)(\\tr)\0Afld f29,(\\co+40)(\\tr)\0Afmul.d f24,f31,f24\0Afmul.d f25,f31,f25\0Afmul.d f26,f31,f26\0Afmul.d f27,f31,f27\0Afmul.d f28,f31,f28\0Afmul.d f29,f31,f29\0Afmadd.d \\a0,f30,\\a0,f24\0Afmadd.d \\a1,f30,\\a1,f25\0Afmadd.d \\a2,f30,\\a2,f26\0Afmadd.d \\a3,f30,\\a3,f27\0Afmadd.d \\a4,f30,\\a4,f28\0Afmadd.d \\a5,f30,\\a5,f29\0Afsd \\a0,(\\co+0)(\\tr)\0Afsd \\a1,(\\co+8)(\\tr)\0Afsd \\a2,(\\co+16)(\\tr)\0Afsd \\a3,(\\co+24)(\\tr)\0Afsd \\a4,(\\co+32)(\\tr)\0Afsd \\a5,(\\co+40)(\\tr)\0A.endm\0A.macro _m5ho tr,co,bo,h,a0,a1,a2\0Afld f24,(\\bo+\\h*8+0)($7)\0Afld f25,(\\bo+\\h*8+8)($7)\0Afld f26,(\\bo+\\h*8+16)($7)\0Afadd.d f24,f24,\\a0\0Afadd.d f25,f25,\\a1\0Afadd.d f26,f26,\\a2\0Afld f27,(\\co+\\h*8+0)(\\tr)\0Afld f28,(\\co+\\h*8+8)(\\tr)\0Afld f29,(\\co+\\h*8+16)(\\tr)\0Afmul.d f27,f31,f27\0Afmul.d f28,f31,f28\0Afmul.d f29,f31,f29\0Afmadd.d f24,f30,f24,f27\0Afmadd.d f25,f30,f25,f28\0Afmadd.d f26,f30,f26,f29\0Afsd f24,(\\co+\\h*8+0)(\\tr)\0Afsd f25,(\\co+\\h*8+8)(\\tr)\0Afsd f26,(\\co+\\h*8+16)(\\tr)\0A.endm\0A.macro _u4r bo,a0,a1,a2,a3,a4,a5\0Afld f24,(\\bo+0)($7)\0Afld f25,(\\bo+8)($7)\0Afld f26,(\\bo+16)($7)\0Afld f27,(\\bo+24)($7)\0Afld f28,(\\bo+32)($7)\0Afld f29,(\\bo+40)($7)\0Afadd.d \\a0,\\a0,f24\0Afadd.d \\a1,\\a1,f25\0Afadd.d \\a2,\\a2,f26\0Afadd.d \\a3,\\a3,f27\0Afadd.d \\a4,\\a4,f28\0Afadd.d \\a5,\\a5,f29\0A.endm\0A.macro _tstrip u,c,p0,p1\0Afld f0,(\\c+0)(t0)\0Afld f1,(\\c+8)(t0)\0Afld f2,(\\c+16)(t0)\0Afld f3,(\\c+24)(t0)\0Afld f4,(\\c+32)(t0)\0Afld f5,(\\c+40)(t0)\0Afld f6,(\\c+0)(t1)\0Afld f7,(\\c+8)(t1)\0Afld f8,(\\c+16)(t1)\0Afld f9,(\\c+24)(t1)\0Afld f10,(\\c+32)(t1)\0Afld f11,(\\c+40)(t1)\0Afld f12,(\\c+0)(t2)\0Afld f13,(\\c+8)(t2)\0Afld f14,(\\c+16)(t2)\0Afld f15,(\\c+24)(t2)\0Afld f16,(\\c+32)(t2)\0Afld f17,(\\c+40)(t2)\0Afld f18,(\\c+0)(t3)\0Afld f19,(\\c+8)(t3)\0Afld f20,(\\c+16)(t3)\0Afld f21,(\\c+24)(t3)\0Afld f22,(\\c+32)(t3)\0Afld f23,(\\c+40)(t3)\0Afsub.d f24,f6,f0\0Afsub.d f25,f7,f1\0Afsub.d f26,f8,f2\0Afsub.d f27,f9,f3\0Afsub.d f28,f10,f4\0Afsub.d f29,f11,f5\0Afsd f24,(\\u*48-1152)(\\p0)\0Afsd f25,(\\u*48-1144)(\\p0)\0Afsd f26,(\\u*48-1136)(\\p0)\0Afsd f27,(\\u*48-1128)(\\p0)\0Afsd f28,(\\u*48-1120)(\\p0)\0Afsd f29,(\\u*48-1112)(\\p0)\0Afsub.d f24,f18,f24\0Afsub.d f25,f19,f25\0Afsub.d f26,f20,f26\0Afsub.d f27,f21,f27\0Afsub.d f28,f22,f28\0Afsub.d f29,f23,f29\0Afsd f24,(\\u*48+0)(\\p0)\0Afsd f25,(\\u*48+8)(\\p0)\0Afsd f26,(\\u*48+16)(\\p0)\0Afsd f27,(\\u*48+24)(\\p0)\0Afsd f28,(\\u*48+32)(\\p0)\0Afsd f29,(\\u*48+40)(\\p0)\0Afsub.d f0,f18,f6\0Afsub.d f1,f19,f7\0Afsub.d f2,f20,f8\0Afsub.d f3,f21,f9\0Afsub.d f4,f22,f10\0Afsub.d f5,f23,f11\0Afsd f0,(\\u*48-1152)(\\p1)\0Afsd f1,(\\u*48-1144)(\\p1)\0Afsd f2,(\\u*48-1136)(\\p1)\0Afsd f3,(\\u*48-1128)(\\p1)\0Afsd f4,(\\u*48-1120)(\\p1)\0Afsd f5,(\\u*48-1112)(\\p1)\0Afsub.d f24,f24,f12\0Afsub.d f25,f25,f13\0Afsub.d f26,f26,f14\0Afsub.d f27,f27,f15\0Afsub.d f28,f28,f16\0Afsub.d f29,f29,f17\0Afsd f24,(\\u*48+0)(\\p1)\0Afsd f25,(\\u*48+8)(\\p1)\0Afsd f26,(\\u*48+16)(\\p1)\0Afsd f27,(\\u*48+24)(\\p1)\0Afsd f28,(\\u*48+32)(\\p1)\0Afsd f29,(\\u*48+40)(\\p1)\0A.endm\0A.macro _sblkr r,c,p0,p1\0Afld f0,(\\c+0)(\\p0)\0Afld f1,(\\c+8)(\\p0)\0Afld f2,(\\c+16)(\\p0)\0Afld f3,(\\c+24)(\\p0)\0Afld f4,(\\c+32)(\\p0)\0Afld f5,(\\c+40)(\\p0)\0Afld f6,(\\c+192)(\\p0)\0Afld f7,(\\c+200)(\\p0)\0Afld f8,(\\c+208)(\\p0)\0Afld f9,(\\c+216)(\\p0)\0Afld f10,(\\c+224)(\\p0)\0Afld f11,(\\c+232)(\\p0)\0Afld f12,(\\c+0)(\\p1)\0Afld f13,(\\c+8)(\\p1)\0Afld f14,(\\c+16)(\\p1)\0Afld f15,(\\c+24)(\\p1)\0Afld f16,(\\c+32)(\\p1)\0Afld f17,(\\c+40)(\\p1)\0Afld f18,(\\c+192)(\\p1)\0Afld f19,(\\c+200)(\\p1)\0Afld f20,(\\c+208)(\\p1)\0Afld f21,(\\c+216)(\\p1)\0Afld f22,(\\c+224)(\\p1)\0Afld f23,(\\c+232)(\\p1)\0Afadd.d f24,f12,f18\0Afadd.d f25,f13,f19\0Afadd.d f26,f14,f20\0Afadd.d f27,f15,f21\0Afadd.d f28,f16,f22\0Afadd.d f29,f17,f23\0Afsd f24,(\\r*192+\\c+-1344)($7)\0Afsd f25,(\\r*192+\\c+-1336)($7)\0Afsd f26,(\\r*192+\\c+-1328)($7)\0Afsd f27,(\\r*192+\\c+-1320)($7)\0Afsd f28,(\\r*192+\\c+-1312)($7)\0Afsd f29,(\\r*192+\\c+-1304)($7)\0Afsub.d f24,f24,f0\0Afsub.d f25,f25,f1\0Afsub.d f26,f26,f2\0Afsub.d f27,f27,f3\0Afsub.d f28,f28,f4\0Afsub.d f29,f29,f5\0Afsd f24,(\\r*192+\\c+-576)($7)\0Afsd f25,(\\r*192+\\c+-568)($7)\0Afsd f26,(\\r*192+\\c+-560)($7)\0Afsd f27,(\\r*192+\\c+-552)($7)\0Afsd f28,(\\r*192+\\c+-544)($7)\0Afsd f29,(\\r*192+\\c+-536)($7)\0Afsub.d f0,f0,f12\0Afsub.d f1,f1,f13\0Afsub.d f2,f2,f14\0Afsub.d f3,f3,f15\0Afsub.d f4,f4,f16\0Afsub.d f5,f5,f17\0Afsd f0,(\\r*192+\\c+192)($7)\0Afsd f1,(\\r*192+\\c+200)($7)\0Afsd f2,(\\r*192+\\c+208)($7)\0Afsd f3,(\\r*192+\\c+216)($7)\0Afsd f4,(\\r*192+\\c+224)($7)\0Afsd f5,(\\r*192+\\c+232)($7)\0Afsub.d f24,f6,f24\0Afsub.d f25,f7,f25\0Afsub.d f26,f8,f26\0Afsub.d f27,f9,f27\0Afsub.d f28,f10,f28\0Afsub.d f29,f11,f29\0Afsd f24,(\\r*192+\\c+960)($7)\0Afsd f25,(\\r*192+\\c+968)($7)\0Afsd f26,(\\r*192+\\c+976)($7)\0Afsd f27,(\\r*192+\\c+984)($7)\0Afsd f28,(\\r*192+\\c+992)($7)\0Afsd f29,(\\r*192+\\c+1000)($7)\0A.endm\0A.macro _ja_body o\0A_k0f_m1 \\o\0A_krf 8,\\o\0A_krf 16,\\o\0A_krf 24,\\o\0A_krf 32,\\o\0A_krf 40,\\o\0A_krf 48,\\o\0A_krf 56,\\o\0A_krf 64,\\o\0A_krf 72,\\o\0A_krf 80,\\o\0A_krf 88,\\o\0A_krf 96,\\o\0A_krf 104,\\o\0A_krf 112,\\o\0A_krf 120,\\o\0A_krf 128,\\o\0A_krf 136,\\o\0A_krf 144,\\o\0A_krf 152,\\o\0A_krf 160,\\o\0A_krf 168,\\o\0A_krf 176,\\o\0A_krfn 184,\\o\0A_krf_s0 \\o\0A_krf 200,\\o\0A_krf 208,\\o\0A_krf 216,\\o\0A_krf 224,\\o\0A_krf 232,\\o\0A_krf 240,\\o\0A_krf 248,\\o\0A_krf 256,\\o\0A_krf 264,\\o\0A_krf 272,\\o\0A_krf 280,\\o\0A_krf 288,\\o\0A_krf 296,\\o\0A_krf 304,\\o\0A_krf 312,\\o\0A_krf 320,\\o\0A_krf 328,\\o\0A_krf 336,\\o\0A_krf 344,\\o\0A_krf 352,\\o\0A_krf 360,\\o\0A_krf 368,\\o\0A_krfn 376,\\o\0Aadd t1,s3,$5\0Aadd t2,t1,$5\0Aadd t3,t2,$5\0A_ero s3,\\o,f0,f1,f2,f3,f4,f5\0A_ero t1,\\o,f6,f7,f8,f9,f10,f11\0A_ero t2,\\o,f12,f13,f14,f15,f16,f17\0A_ero t3,\\o,f18,f19,f20,f21,f22,f23\0A_ks2_l0\0A_ks2 1\0A_ks2 2\0A_ks2 3\0A_ks2 4\0A_ks2 5\0A_ks2 6\0A_ks2 7\0A_ks2 8\0A_ks2 9\0A_ks2 10\0A_ks2 11\0A_ks2 12\0A_ks2 13\0A_ks2 14\0A_ks2 15\0A_ks2 16\0A_ks2 17\0A_ks2 18\0A_ks2 19\0A_ks2 20\0A_ks2 21\0A_ks2 22\0A_ks2 23\0A_ks3_s0\0A_ks3 1\0A_ks3 2\0A_ks3 3\0A_ks3 4\0A_ks3 5\0A_ks3 6\0A_ks3 7\0A_ks3 8\0A_ks3 9\0A_ks3 10\0A_ks3 11\0A_ks3 12\0A_ks3 13\0A_ks3 14\0A_ks3 15\0A_ks3 16\0A_ks3 17\0A_ks3 18\0A_ks3 19\0A_ks3 20\0A_ks3 21\0A_ks3 22\0A_ks3 23\0Aadd t0,s2,s10\0Aadd t1,t0,$3\0Aadd t2,t1,$3\0Aadd t3,t2,$3\0Aaddi t4,s7,1416\0A_kn_s0\0A_kn 1\0A_kn 2\0A_kn 3\0A_kn 4\0A_kn 5\0A_kn 6\0A_kn 7\0A_kn 8\0A_kn 9\0A_kn 10\0A_kn 11\0A_kn 12\0A_kn 13\0A_kn 14\0A_kn 15\0A_kn 16\0A_kn 17\0A_kn 18\0A_kn 19\0A_kn 20\0A_kn 21\0A_kn 22\0A_kn 23\0Aadd t1,s5,$5\0Aadd t2,t1,$5\0Aadd t3,t2,$5\0A_ero s5,\\o,f0,f1,f2,f3,f4,f5\0A_ero t1,\\o,f6,f7,f8,f9,f10,f11\0A_ero t2,\\o,f12,f13,f14,f15,f16,f17\0A_ero t3,\\o,f18,f19,f20,f21,f22,f23\0A_k0fs1\0A_ks1 1\0A_ks1 2\0A_ks1 3\0A_ks1 4\0A_ks1 5\0A_ks1 6\0A_ks1 7\0A_ks1 8\0A_ks1 9\0A_ks1 10\0A_ks1 11\0A_ks1 12\0A_ks1 13\0A_ks1 14\0A_ks1 15\0A_ks1 16\0A_ks1 17\0A_ks1 18\0A_ks1 19\0A_ks1 20\0A_ks1 21\0A_ks1 22\0A_ks1 23\0A.endm\0A.macro _ja0 o\0A_ja_body \\o\0A.endm\0A.macro _ja o\0Aadd t3,t6,$3\0A_ja_body \\o\0A.endm\0A.macro _jb o\0Aadd t1,t1,s9\0Aadd t2,t2,s9\0Aadd t3,t3,s9\0Asub t0,t1,$5\0A_m5ho t0,\\o,-1536,0,f0,f1,f2\0A_m5ho t0,\\o,-1536,3,f3,f4,f5\0A_m5ho t1,\\o,-1488,0,f6,f7,f8\0A_m5ho t1,\\o,-1488,3,f9,f10,f11\0A_m5ho t2,\\o,-1440,0,f12,f13,f14\0A_m5ho t2,\\o,-1440,3,f15,f16,f17\0A_m5ho t3,\\o,-1392,0,f18,f19,f20\0A_m5ho t3,\\o,-1392,3,f21,f22,f23\0A_u4r -1728,f0,f1,f2,f3,f4,f5\0A_u4r -1680,f6,f7,f8,f9,f10,f11\0A_u4r -1632,f12,f13,f14,f15,f16,f17\0A_u4r -1584,f18,f19,f20,f21,f22,f23\0A_krm3_0 \\o\0A_krm3 8,\\o\0A_krm3 16,\\o\0A_krm3 24,\\o\0A_krm3 32,\\o\0A_krm3 40,\\o\0A_krm3 48,\\o\0A_krm3 56,\\o\0A_krm3 64,\\o\0A_krm3 72,\\o\0A_krm3 80,\\o\0A_krm3 88,\\o\0A_krm3 96,\\o\0A_krm3 104,\\o\0A_krm3 112,\\o\0A_krm3 120,\\o\0A_krm3 128,\\o\0A_krm3 136,\\o\0A_krm3 144,\\o\0A_krm3 152,\\o\0A_krm3 160,\\o\0A_krm3 168,\\o\0A_krm3 176,\\o\0A_krm3n 184,\\o\0Aadd t1,s6,$5\0Aadd t2,t1,$5\0Aadd t3,t2,$5\0A_ero s6,\\o,f0,f1,f2,f3,f4,f5\0A_ero t1,\\o,f6,f7,f8,f9,f10,f11\0A_ero t2,\\o,f12,f13,f14,f15,f16,f17\0A_ero t3,\\o,f18,f19,f20,f21,f22,f23\0A.endm\0A.macro _s_all\0Aadd t2,s2,s10\0A_sblkr 0,0,s2,t2\0A_sblkr 0,48,s2,t2\0A_sblkr 0,96,s2,t2\0A_sblkr 0,144,s2,t2\0Aadd t5,s2,$3\0Aadd t2,t2,$3\0A_sblkr 1,0,t5,t2\0A_sblkr 1,48,t5,t2\0A_sblkr 1,96,t5,t2\0A_sblkr 1,144,t5,t2\0Aadd t6,t5,$3\0Aadd t2,t2,$3\0A_sblkr 2,0,t6,t2\0A_sblkr 2,48,t6,t2\0A_sblkr 2,96,t6,t2\0A_sblkr 2,144,t6,t2\0Aadd t3,t6,$3\0Aadd t2,t2,$3\0A_sblkr 3,0,t3,t2\0A_sblkr 3,48,t3,t2\0A_sblkr 3,96,t3,t2\0A_sblkr 3,144,t3,t2\0Aadd s5,s3,s8\0Aadd s6,s3,s9\0A.endm\0Ald s10,-1768($7)\0Ald s11,-1760($7)\0Ald s8,-1752($7)\0Ald s9,-1744($7)\0Amv t0,$4\0Aadd t1,t0,s9\0Aadd t2,t0,s11\0Aadd t3,t2,s9\0Ali s5,2304\0Aadd t4,$7,s5\0Aaddi t4,t4,576\0Aadd t5,t4,s5\0Aadd t6,t5,s5\0Aadd s1,t6,s5\0Aadd s2,s1,s5\0Aadd s3,s2,s5\0Aadd s4,s3,s5\0Aadd s5,s4,s5\0A.irp u,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22\0A_tstrip \\u,0,t4,t5\0A_tstrip \\u,48,t6,s1\0A_tstrip \\u,96,s2,s3\0A_tstrip \\u,144,s4,s5\0Aadd t0,t0,$5\0Aadd t1,t1,$5\0Aadd t2,t2,$5\0Aadd t3,t3,$5\0A.endr\0A_tstrip 23,0,t4,t5\0A_tstrip 23,48,t6,s1\0A_tstrip 23,96,s2,s3\0A_tstrip 23,144,s4,s5\0Aadd s11,$4,s11\0Aadd s4,s11,s9\0Aaddi s7,t4,888\0Afld f30,-1792($7)\0Afld f31,-1784($7)\0Amv s1,$0\0Amv s2,$2\0Amv s3,$6\0A21:\0A_s_all\0A_ja0 0\0Aaddi t4,t4,1596\0Aaddi s7,t4,1596\0A_jb 0\0A_ja 48\0Aaddi t4,t4,1596\0Aaddi s7,t4,1596\0A_jb 48\0A_ja 96\0Aaddi t4,t4,1596\0Aaddi s7,t4,1596\0A_jb 96\0A_ja 144\0A_jb 144\0Aslli t0,$3,2\0Aadd s2,s2,t0\0Aslli t0,$5,2\0Aadd s3,s3,t0\0Aaddi s1,s1,-1\0Abeqz s1,22f\0Aj 23f\0A22:\0Aj 25f\0A23:\0A_s_all\0A_ja0 144\0Ald t4,-1736($7)\0Aadd s7,s7,t4\0A_jb 144\0A_ja 96\0Ald t4,-1736($7)\0Aadd s7,s7,t4\0A_jb 96\0A_ja 48\0Ald t4,-1736($7)\0Aadd s7,s7,t4\0A_jb 48\0A_ja 0\0A_jb 0\0Aslli t0,$3,2\0Aadd s2,s2,t0\0Aslli t0,$5,2\0Aadd s3,s3,t0\0Aaddi s1,s1,-1\0Abeqz s1,25f\0Aj 21b\0A25:\0A.purgem _k0f_m1\0A.purgem _krf\0A.purgem _krfn\0A.purgem _krf_s0\0A.purgem _krm3_0\0A.purgem _krm3\0A.purgem _krm3n\0A.purgem _ks2_l0\0A.purgem _ks2\0A.purgem _ks3_s0\0A.purgem _ks3\0A.purgem _kn_s0\0A.purgem _kn\0A.purgem _k0fs1\0A.purgem _ks1\0A.purgem _ero\0A.purgem _m5ho\0A.purgem _u4r\0A.purgem _tstrip\0A.purgem _sblkr\0A.purgem _ja_body\0A.purgem _ja0\0A.purgem _ja\0A.purgem _jb\0A.purgem _s_all", "r,r,r,r,r,r,r,r,~{t0},~{t1},~{t2},~{t3},~{t4},~{t5},~{t6},~{s1},~{s2},~{s3},~{s4},~{s5},~{s6},~{s7},~{s8},~{s9},~{s10},~{s11},~{ft0},~{ft1},~{ft2},~{ft3},~{ft4},~{ft5},~{ft6},~{ft7},~{ft8},~{ft9},~{ft10},~{ft11},~{fa0},~{fa1},~{fa2},~{fa3},~{fa4},~{fa5},~{fa6},~{fa7},~{fs0},~{fs1},~{fs2},~{fs3},~{fs4},~{fs5},~{fs6},~{fs7},~{fs8},~{fs9},~{fs10},~{fs11},~{memory}"(i64 %n_i4, i64 %n_j6, ptr %pA, i64 %sA, ptr %pB, i64 %sB, ptr %pC, ptr %work) #5
  ret void
}

; Function Attrs: noinline nounwind uwtable
define internal fastcc void @winograd_k48_bnz(i64 %n_i4, i64 %n_j6, ptr nocapture readonly %pA, i64 %sA, ptr nocapture readonly %pB, i64 %sB, ptr nocapture %pC, ptr nocapture %work) unnamed_addr #1 {
entry:
  tail call void asm sideeffect ".macro _kr o\0Afld f24,\\o(t0)\0Afld f25,\\o(t1)\0Afld f26,\\o(t2)\0Afld f27,\\o(t3)\0Afld f28,0(t4)\0Afld f29,8(t4)\0Afld f30,16(t4)\0Afld f31,24(t4)\0Afmadd.d f0,f24,f28,f0\0Afmadd.d f6,f25,f28,f6\0Afmadd.d f12,f26,f28,f12\0Afmadd.d f18,f27,f28,f18\0Afld f28,32(t4)\0Afmadd.d f1,f24,f29,f1\0Afmadd.d f7,f25,f29,f7\0Afmadd.d f13,f26,f29,f13\0Afmadd.d f19,f27,f29,f19\0Afld f29,40(t4)\0Afmadd.d f2,f24,f30,f2\0Afmadd.d f8,f25,f30,f8\0Afmadd.d f14,f26,f30,f14\0Afmadd.d f20,f27,f30,f20\0Aadd t4,t4,$5\0Afmadd.d f3,f24,f31,f3\0Afmadd.d f9,f25,f31,f9\0Afmadd.d f15,f26,f31,f15\0Afmadd.d f21,f27,f31,f21\0Afmadd.d f4,f24,f28,f4\0Afmadd.d f10,f25,f28,f10\0Afmadd.d f16,f26,f28,f16\0Afmadd.d f22,f27,f28,f22\0Afmadd.d f5,f24,f29,f5\0Afmadd.d f11,f25,f29,f11\0Afmadd.d f17,f26,f29,f17\0Afmadd.d f23,f27,f29,f23\0A.endm\0A.macro _krn o\0Afld f24,\\o(t0)\0Afld f25,\\o(t1)\0Afld f26,\\o(t2)\0Afld f27,\\o(t3)\0Afld f28,0(t4)\0Afld f29,8(t4)\0Afld f30,16(t4)\0Afld f31,24(t4)\0Afmadd.d f0,f24,f28,f0\0Afmadd.d f6,f25,f28,f6\0Afmadd.d f12,f26,f28,f12\0Afmadd.d f18,f27,f28,f18\0Afld f28,32(t4)\0Afmadd.d f1,f24,f29,f1\0Afmadd.d f7,f25,f29,f7\0Afmadd.d f13,f26,f29,f13\0Afmadd.d f19,f27,f29,f19\0Afld f29,40(t4)\0Afmadd.d f2,f24,f30,f2\0Afmadd.d f8,f25,f30,f8\0Afmadd.d f14,f26,f30,f14\0Afmadd.d f20,f27,f30,f20\0Afmadd.d f3,f24,f31,f3\0Afmadd.d f9,f25,f31,f9\0Afmadd.d f15,f26,f31,f15\0Afmadd.d f21,f27,f31,f21\0Afmadd.d f4,f24,f28,f4\0Afmadd.d f10,f25,f28,f10\0Afmadd.d f16,f26,f28,f16\0Afmadd.d f22,f27,f28,f22\0Afmadd.d f5,f24,f29,f5\0Afmadd.d f11,f25,f29,f11\0Afmadd.d f17,f26,f29,f17\0Afmadd.d f23,f27,f29,f23\0A.endm\0A.macro _krm3 o\0Afld f24,(\\o+768)(t0)\0Afld f25,(\\o+960)(t0)\0Afld f26,(\\o+1152)(t0)\0Afld f27,(\\o+1344)(t0)\0Afld f28,0(t4)\0Afld f29,8(t4)\0Afld f30,16(t4)\0Afld f31,24(t4)\0Afmadd.d f0,f24,f28,f0\0Afmadd.d f6,f25,f28,f6\0Afmadd.d f12,f26,f28,f12\0Afmadd.d f18,f27,f28,f18\0Afld f28,32(t4)\0Afmadd.d f1,f24,f29,f1\0Afmadd.d f7,f25,f29,f7\0Afmadd.d f13,f26,f29,f13\0Afmadd.d f19,f27,f29,f19\0Afld f29,40(t4)\0Afmadd.d f2,f24,f30,f2\0Afmadd.d f8,f25,f30,f8\0Afmadd.d f14,f26,f30,f14\0Afmadd.d f20,f27,f30,f20\0Aadd t4,t4,$5\0Afmadd.d f3,f24,f31,f3\0Afmadd.d f9,f25,f31,f9\0Afmadd.d f15,f26,f31,f15\0Afmadd.d f21,f27,f31,f21\0Afmadd.d f4,f24,f28,f4\0Afmadd.d f10,f25,f28,f10\0Afmadd.d f16,f26,f28,f16\0Afmadd.d f22,f27,f28,f22\0Afmadd.d f5,f24,f29,f5\0Afmadd.d f11,f25,f29,f11\0Afmadd.d f17,f26,f29,f17\0Afmadd.d f23,f27,f29,f23\0A.endm\0A.macro _krm3n o\0Afld f24,(\\o+768)(t0)\0Afld f25,(\\o+960)(t0)\0Afld f26,(\\o+1152)(t0)\0Afld f27,(\\o+1344)(t0)\0Afld f28,0(t4)\0Afld f29,8(t4)\0Afld f30,16(t4)\0Afld f31,24(t4)\0Afmadd.d f0,f24,f28,f0\0Afmadd.d f6,f25,f28,f6\0Afmadd.d f12,f26,f28,f12\0Afmadd.d f18,f27,f28,f18\0Afld f28,32(t4)\0Afmadd.d f1,f24,f29,f1\0Afmadd.d f7,f25,f29,f7\0Afmadd.d f13,f26,f29,f13\0Afmadd.d f19,f27,f29,f19\0Afld f29,40(t4)\0Afmadd.d f2,f24,f30,f2\0Afmadd.d f8,f25,f30,f8\0Afmadd.d f14,f26,f30,f14\0Afmadd.d f20,f27,f30,f20\0Afmadd.d f3,f24,f31,f3\0Afmadd.d f9,f25,f31,f9\0Afmadd.d f15,f26,f31,f15\0Afmadd.d f21,f27,f31,f21\0Afmadd.d f4,f24,f28,f4\0Afmadd.d f10,f25,f28,f10\0Afmadd.d f16,f26,f28,f16\0Afmadd.d f22,f27,f28,f22\0Afmadd.d f5,f24,f29,f5\0Afmadd.d f11,f25,f29,f11\0Afmadd.d f17,f26,f29,f17\0Afmadd.d f23,f27,f29,f23\0A.endm\0A.macro _ks k\0Afld f24,(\\k*8+0)(t0)\0Afld f25,(\\k*8+192)(t0)\0Afld f26,(\\k*8+384)(t0)\0Afld f27,(\\k*8+576)(t0)\0Afld f28,(\\k*48+0)(t4)\0Afld f29,(\\k*48+8)(t4)\0Afld f30,(\\k*48+16)(t4)\0Afld f31,(\\k*48+24)(t4)\0Afmadd.d f0,f24,f28,f0\0Afmadd.d f6,f25,f28,f6\0Afmadd.d f12,f26,f28,f12\0Afmadd.d f18,f27,f28,f18\0Afld f28,(\\k*48+32)(t4)\0Afmadd.d f1,f24,f29,f1\0Afmadd.d f7,f25,f29,f7\0Afmadd.d f13,f26,f29,f13\0Afmadd.d f19,f27,f29,f19\0Afld f29,(\\k*48+40)(t4)\0Afmadd.d f2,f24,f30,f2\0Afmadd.d f8,f25,f30,f8\0Afmadd.d f14,f26,f30,f14\0Afmadd.d f20,f27,f30,f20\0Afmadd.d f3,f24,f31,f3\0Afmadd.d f9,f25,f31,f9\0Afmadd.d f15,f26,f31,f15\0Afmadd.d f21,f27,f31,f21\0Afmadd.d f4,f24,f28,f4\0Afmadd.d f10,f25,f28,f10\0Afmadd.d f16,f26,f28,f16\0Afmadd.d f22,f27,f28,f22\0Afmadd.d f5,f24,f29,f5\0Afmadd.d f11,f25,f29,f11\0Afmadd.d f17,f26,f29,f17\0Afmadd.d f23,f27,f29,f23\0A.endm\0A.macro _kss k\0Afld f24,(\\k*8+0)(t0)\0Afld f25,(\\k*8+192)(t0)\0Afld f26,(\\k*8+384)(t0)\0Afld f27,(\\k*8+576)(t0)\0Afld f28,(\\k*48+0)(s7)\0Afld f29,(\\k*48+8)(s7)\0Afld f30,(\\k*48+16)(s7)\0Afld f31,(\\k*48+24)(s7)\0Afmadd.d f0,f24,f28,f0\0Afmadd.d f6,f25,f28,f6\0Afmadd.d f12,f26,f28,f12\0Afmadd.d f18,f27,f28,f18\0Afld f28,(\\k*48+32)(s7)\0Afmadd.d f1,f24,f29,f1\0Afmadd.d f7,f25,f29,f7\0Afmadd.d f13,f26,f29,f13\0Afmadd.d f19,f27,f29,f19\0Afld f29,(\\k*48+40)(s7)\0Afmadd.d f2,f24,f30,f2\0Afmadd.d f8,f25,f30,f8\0Afmadd.d f14,f26,f30,f14\0Afmadd.d f20,f27,f30,f20\0Afmadd.d f3,f24,f31,f3\0Afmadd.d f9,f25,f31,f9\0Afmadd.d f15,f26,f31,f15\0Afmadd.d f21,f27,f31,f21\0Afmadd.d f4,f24,f28,f4\0Afmadd.d f10,f25,f28,f10\0Afmadd.d f16,f26,f28,f16\0Afmadd.d f22,f27,f28,f22\0Afmadd.d f5,f24,f29,f5\0Afmadd.d f11,f25,f29,f11\0Afmadd.d f17,f26,f29,f17\0Afmadd.d f23,f27,f29,f23\0A.endm\0A.macro _kn k\0Afld f24,(\\k*8+192)(t0)\0Afld f25,(\\k*8+192)(t1)\0Afld f26,(\\k*8+192)(t2)\0Afld f27,(\\k*8+192)(t3)\0Afld f28,(\\k*48+0)(t4)\0Afld f29,(\\k*48+8)(t4)\0Afld f30,(\\k*48+16)(t4)\0Afld f31,(\\k*48+24)(t4)\0Afnmsub.d f0,f24,f28,f0\0Afnmsub.d f6,f25,f28,f6\0Afnmsub.d f12,f26,f28,f12\0Afnmsub.d f18,f27,f28,f18\0Afld f28,(\\k*48+32)(t4)\0Afnmsub.d f1,f24,f29,f1\0Afnmsub.d f7,f25,f29,f7\0Afnmsub.d f13,f26,f29,f13\0Afnmsub.d f19,f27,f29,f19\0Afld f29,(\\k*48+40)(t4)\0Afnmsub.d f2,f24,f30,f2\0Afnmsub.d f8,f25,f30,f8\0Afnmsub.d f14,f26,f30,f14\0Afnmsub.d f20,f27,f30,f20\0Afnmsub.d f3,f24,f31,f3\0Afnmsub.d f9,f25,f31,f9\0Afnmsub.d f15,f26,f31,f15\0Afnmsub.d f21,f27,f31,f21\0Afnmsub.d f4,f24,f28,f4\0Afnmsub.d f10,f25,f28,f10\0Afnmsub.d f16,f26,f28,f16\0Afnmsub.d f22,f27,f28,f22\0Afnmsub.d f5,f24,f29,f5\0Afnmsub.d f11,f25,f29,f11\0Afnmsub.d f17,f26,f29,f17\0Afnmsub.d f23,f27,f29,f23\0A.endm\0A.macro _k0f\0Afmul.d f0,f24,f28\0Afmul.d f6,f25,f28\0Afmul.d f12,f26,f28\0Afmul.d f18,f27,f28\0Afld f28,32(t4)\0Afmul.d f1,f24,f29\0Afmul.d f7,f25,f29\0Afmul.d f13,f26,f29\0Afmul.d f19,f27,f29\0Afld f29,40(t4)\0Afmul.d f2,f24,f30\0Afmul.d f8,f25,f30\0Afmul.d f14,f26,f30\0Afmul.d f20,f27,f30\0Afmul.d f3,f24,f31\0Afmul.d f9,f25,f31\0Afmul.d f15,f26,f31\0Afmul.d f21,f27,f31\0Afmul.d f4,f24,f28\0Afmul.d f10,f25,f28\0Afmul.d f16,f26,f28\0Afmul.d f22,f27,f28\0Afmul.d f5,f24,f29\0Afmul.d f11,f25,f29\0Afmul.d f17,f26,f29\0Afmul.d f23,f27,f29\0A.endm\0A.macro _k0fs\0Afmul.d f0,f24,f28\0Afmul.d f6,f25,f28\0Afmul.d f12,f26,f28\0Afmul.d f18,f27,f28\0Afld f28,32(s7)\0Afmul.d f1,f24,f29\0Afmul.d f7,f25,f29\0Afmul.d f13,f26,f29\0Afmul.d f19,f27,f29\0Afld f29,40(s7)\0Afmul.d f2,f24,f30\0Afmul.d f8,f25,f30\0Afmul.d f14,f26,f30\0Afmul.d f20,f27,f30\0Afmul.d f3,f24,f31\0Afmul.d f9,f25,f31\0Afmul.d f15,f26,f31\0Afmul.d f21,f27,f31\0Afmul.d f4,f24,f28\0Afmul.d f10,f25,f28\0Afmul.d f16,f26,f28\0Afmul.d f22,f27,f28\0Afmul.d f5,f24,f29\0Afmul.d f11,f25,f29\0Afmul.d f17,f26,f29\0Afmul.d f23,f27,f29\0A.endm\0A.macro _er tr,a0,a1,a2,a3,a4,a5\0Afld f26,0(\\tr)\0Afld f27,8(\\tr)\0Afld f28,16(\\tr)\0Afld f29,24(\\tr)\0Afld f30,32(\\tr)\0Afld f31,40(\\tr)\0Afmul.d f26,f25,f26\0Afmul.d f27,f25,f27\0Afmul.d f28,f25,f28\0Afmul.d f29,f25,f29\0Afmul.d f30,f25,f30\0Afmul.d f31,f25,f31\0Afmadd.d \\a0,f24,\\a0,f26\0Afmadd.d \\a1,f24,\\a1,f27\0Afmadd.d \\a2,f24,\\a2,f28\0Afmadd.d \\a3,f24,\\a3,f29\0Afmadd.d \\a4,f24,\\a4,f30\0Afmadd.d \\a5,f24,\\a5,f31\0Afsd \\a0,0(\\tr)\0Afsd \\a1,8(\\tr)\0Afsd \\a2,16(\\tr)\0Afsd \\a3,24(\\tr)\0Afsd \\a4,32(\\tr)\0Afsd \\a5,40(\\tr)\0A.endm\0A.macro _m5h tr,bo,h,a0,a1,a2\0Afld f26,(\\bo+\\h*8+0)($7)\0Afld f27,(\\bo+\\h*8+8)($7)\0Afld f28,(\\bo+\\h*8+16)($7)\0Afadd.d f26,f26,\\a0\0Afadd.d f27,f27,\\a1\0Afadd.d f28,f28,\\a2\0Afld f29,(\\h*8+0)(\\tr)\0Afld f30,(\\h*8+8)(\\tr)\0Afld f31,(\\h*8+16)(\\tr)\0Afmul.d f29,f25,f29\0Afmul.d f30,f25,f30\0Afmul.d f31,f25,f31\0Afmadd.d f26,f24,f26,f29\0Afmadd.d f27,f24,f27,f30\0Afmadd.d f28,f24,f28,f31\0Afsd f26,(\\h*8+0)(\\tr)\0Afsd f27,(\\h*8+8)(\\tr)\0Afsd f28,(\\h*8+16)(\\tr)\0A.endm\0A.macro _u4r bo,a0,a1,a2,a3,a4,a5\0Afld f26,(\\bo+0)($7)\0Afld f27,(\\bo+8)($7)\0Afld f28,(\\bo+16)($7)\0Afld f29,(\\bo+24)($7)\0Afld f30,(\\bo+32)($7)\0Afld f31,(\\bo+40)($7)\0Afadd.d \\a0,\\a0,f26\0Afadd.d \\a1,\\a1,f27\0Afadd.d \\a2,\\a2,f28\0Afadd.d \\a3,\\a3,f29\0Afadd.d \\a4,\\a4,f30\0Afadd.d \\a5,\\a5,f31\0A.endm\0A.macro _trow u\0Afld f0,0(t0)\0Afld f1,8(t0)\0Afld f2,16(t0)\0Afld f3,24(t0)\0Afld f4,32(t0)\0Afld f5,40(t0)\0Afld f6,0(t1)\0Afld f7,8(t1)\0Afld f8,16(t1)\0Afld f9,24(t1)\0Afld f10,32(t1)\0Afld f11,40(t1)\0Afld f12,0(t2)\0Afld f13,8(t2)\0Afld f14,16(t2)\0Afld f15,24(t2)\0Afld f16,32(t2)\0Afld f17,40(t2)\0Afld f18,0(t3)\0Afld f19,8(t3)\0Afld f20,16(t3)\0Afld f21,24(t3)\0Afld f22,32(t3)\0Afld f23,40(t3)\0Afsub.d f24,f6,f0\0Afsub.d f25,f7,f1\0Afsub.d f26,f8,f2\0Afsub.d f27,f9,f3\0Afsub.d f28,f10,f4\0Afsub.d f29,f11,f5\0Afsd f24,(\\u*48+0)(t4)\0Afsd f25,(\\u*48+8)(t4)\0Afsd f26,(\\u*48+16)(t4)\0Afsd f27,(\\u*48+24)(t4)\0Afsd f28,(\\u*48+32)(t4)\0Afsd f29,(\\u*48+40)(t4)\0Afsub.d f24,f18,f24\0Afsub.d f25,f19,f25\0Afsub.d f26,f20,f26\0Afsub.d f27,f21,f27\0Afsub.d f28,f22,f28\0Afsub.d f29,f23,f29\0Afsd f24,(\\u*48+0)(t5)\0Afsd f25,(\\u*48+8)(t5)\0Afsd f26,(\\u*48+16)(t5)\0Afsd f27,(\\u*48+24)(t5)\0Afsd f28,(\\u*48+32)(t5)\0Afsd f29,(\\u*48+40)(t5)\0Afsub.d f0,f18,f6\0Afsub.d f1,f19,f7\0Afsub.d f2,f20,f8\0Afsub.d f3,f21,f9\0Afsub.d f4,f22,f10\0Afsub.d f5,f23,f11\0Afsd f0,(\\u*48+0)(t6)\0Afsd f1,(\\u*48+8)(t6)\0Afsd f2,(\\u*48+16)(t6)\0Afsd f3,(\\u*48+24)(t6)\0Afsd f4,(\\u*48+32)(t6)\0Afsd f5,(\\u*48+40)(t6)\0Afsub.d f24,f24,f12\0Afsub.d f25,f25,f13\0Afsub.d f26,f26,f14\0Afsub.d f27,f27,f15\0Afsub.d f28,f28,f16\0Afsub.d f29,f29,f17\0Afsd f24,(\\u*48+1152)(t6)\0Afsd f25,(\\u*48+1160)(t6)\0Afsd f26,(\\u*48+1168)(t6)\0Afsd f27,(\\u*48+1176)(t6)\0Afsd f28,(\\u*48+1184)(t6)\0Afsd f29,(\\u*48+1192)(t6)\0Aadd t0,t0,$5\0Aadd t1,t1,$5\0Aadd t2,t2,$5\0Aadd t3,t3,$5\0A.endm\0A.macro _sblkr r,c\0Afld f0,(\\c+0)(t0)\0Afld f1,(\\c+8)(t0)\0Afld f2,(\\c+16)(t0)\0Afld f3,(\\c+24)(t0)\0Afld f4,(\\c+32)(t0)\0Afld f5,(\\c+40)(t0)\0Afld f6,(\\c+0)(t1)\0Afld f7,(\\c+8)(t1)\0Afld f8,(\\c+16)(t1)\0Afld f9,(\\c+24)(t1)\0Afld f10,(\\c+32)(t1)\0Afld f11,(\\c+40)(t1)\0Afld f12,(\\c+0)(t2)\0Afld f13,(\\c+8)(t2)\0Afld f14,(\\c+16)(t2)\0Afld f15,(\\c+24)(t2)\0Afld f16,(\\c+32)(t2)\0Afld f17,(\\c+40)(t2)\0Afld f18,(\\c+0)(t3)\0Afld f19,(\\c+8)(t3)\0Afld f20,(\\c+16)(t3)\0Afld f21,(\\c+24)(t3)\0Afld f22,(\\c+32)(t3)\0Afld f23,(\\c+40)(t3)\0Afadd.d f24,f12,f18\0Afadd.d f25,f13,f19\0Afadd.d f26,f14,f20\0Afadd.d f27,f15,f21\0Afadd.d f28,f16,f22\0Afadd.d f29,f17,f23\0Afsd f24,(\\r*192+\\c+0)(t4)\0Afsd f25,(\\r*192+\\c+8)(t4)\0Afsd f26,(\\r*192+\\c+16)(t4)\0Afsd f27,(\\r*192+\\c+24)(t4)\0Afsd f28,(\\r*192+\\c+32)(t4)\0Afsd f29,(\\r*192+\\c+40)(t4)\0Afsub.d f24,f24,f0\0Afsub.d f25,f25,f1\0Afsub.d f26,f26,f2\0Afsub.d f27,f27,f3\0Afsub.d f28,f28,f4\0Afsub.d f29,f29,f5\0Afsd f24,(\\r*192+\\c+768)(t4)\0Afsd f25,(\\r*192+\\c+776)(t4)\0Afsd f26,(\\r*192+\\c+784)(t4)\0Afsd f27,(\\r*192+\\c+792)(t4)\0Afsd f28,(\\r*192+\\c+800)(t4)\0Afsd f29,(\\r*192+\\c+808)(t4)\0Afsub.d f0,f0,f12\0Afsub.d f1,f1,f13\0Afsub.d f2,f2,f14\0Afsub.d f3,f3,f15\0Afsub.d f4,f4,f16\0Afsub.d f5,f5,f17\0Afsd f0,(\\r*192+\\c+0)(t5)\0Afsd f1,(\\r*192+\\c+8)(t5)\0Afsd f2,(\\r*192+\\c+16)(t5)\0Afsd f3,(\\r*192+\\c+24)(t5)\0Afsd f4,(\\r*192+\\c+32)(t5)\0Afsd f5,(\\r*192+\\c+40)(t5)\0Afsub.d f24,f6,f24\0Afsub.d f25,f7,f25\0Afsub.d f26,f8,f26\0Afsub.d f27,f9,f27\0Afsub.d f28,f10,f28\0Afsub.d f29,f11,f29\0Afsd f24,(\\r*192+\\c+768)(t5)\0Afsd f25,(\\r*192+\\c+776)(t5)\0Afsd f26,(\\r*192+\\c+784)(t5)\0Afsd f27,(\\r*192+\\c+792)(t5)\0Afsd f28,(\\r*192+\\c+800)(t5)\0Afsd f29,(\\r*192+\\c+808)(t5)\0A.endm\0Ald s10,24($7)\0Ald s11,32($7)\0Ald s8,40($7)\0Ald s9,48($7)\0Amv s4,$1\0Amv s5,$4\0Ali t6,3520\0Aadd s7,$7,t6\0A30:\0Amv t0,s5\0Aadd t1,t0,s9\0Aadd t2,t0,s11\0Aadd t3,t2,s9\0Ali t4,1152\0Aadd t5,s7,t4\0Aadd t6,t5,t4\0Amv t4,s7\0Ali s1,3\0A31:\0A_trow 0\0A_trow 1\0A_trow 2\0A_trow 3\0Aaddi t4,t4,192\0Aaddi t5,t5,192\0Aaddi t6,t6,192\0A_trow 0\0A_trow 1\0A_trow 2\0A_trow 3\0Aaddi t4,t4,192\0Aaddi t5,t5,192\0Aaddi t6,t6,192\0Aaddi s1,s1,-1\0Abnez s1,31b\0Aaddi s5,s5,48\0Ali t6,4608\0Aadd s7,s7,t6\0Aaddi s4,s4,-1\0Abnez s4,30b\0Amv s1,$0\0Amv s2,$2\0Amv s3,$6\0A11:\0Amv t0,s2\0Aaddi t1,t0,192\0Aadd t2,t0,s10\0Aaddi t3,t2,192\0Aaddi t4,$7,448\0Aaddi t5,$7,1984\0A.irp r,0,1,2\0A_sblkr \\r,0\0A_sblkr \\r,48\0A_sblkr \\r,96\0A_sblkr \\r,144\0Aadd t0,t0,$3\0Aadd t1,t1,$3\0Aadd t2,t2,$3\0Aadd t3,t3,$3\0A.endr\0A_sblkr 3,0\0A_sblkr 3,48\0A_sblkr 3,96\0A_sblkr 3,144\0Amv s4,$1\0Amv s5,$4\0Amv s6,s3\0Aaddi s7,t5,1536\0A10:\0Amv t0,s2\0Aadd t1,t0,$3\0Aadd t2,t1,$3\0Aadd t3,t2,$3\0Amv t4,s5\0Afld f24,0(t0)\0Afld f25,0(t1)\0Afld f26,0(t2)\0Afld f27,0(t3)\0Afld f28,0(t4)\0Afld f29,8(t4)\0Afld f30,16(t4)\0Afld f31,24(t4)\0A_k0f\0Aadd t4,t4,$5\0A.irp o,8,16,24,32,40,48,56,64,72,80,88,96,104,112,120,128,136,144,152,160,168,176\0A_kr \\o\0A.endr\0A_krn 184\0A.irp i,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23\0Afsd f\\i,(\\i*8+64)($7)\0A.endr\0Aadd t4,s5,s11\0A.irp o,192,200,208,216,224,232,240,248,256,264,272,280,288,296,304,312,320,328,336,344,352,360,368\0A_kr \\o\0A.endr\0A_krn 376\0Afld f24,0($7)\0Amv t0,s6\0Aadd t1,t0,$5\0Aadd t2,t1,$5\0Aadd t3,t2,$5\0Afld f25,8($7)\0A_er t0,f0,f1,f2,f3,f4,f5\0A_er t1,f6,f7,f8,f9,f10,f11\0A_er t2,f12,f13,f14,f15,f16,f17\0A_er t3,f18,f19,f20,f21,f22,f23\0A.irp i,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23\0Afld f\\i,(\\i*8+64)($7)\0A.endr\0Aaddi t0,$7,1216\0Aaddi t4,s7,1152\0A.irp k,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23\0A_ks \\k\0A.endr\0A.irp i,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23\0Afsd f\\i,(\\i*8+64)($7)\0A.endr\0Aaddi t0,t0,768\0Aaddi t4,t4,1152\0A.irp k,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23\0A_ks \\k\0A.endr\0A.irp i,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23\0Afsd f\\i,(\\i*8+256)($7)\0A.endr\0Aadd t0,s2,s10\0Aadd t1,t0,$3\0Aadd t2,t1,$3\0Aadd t3,t2,$3\0Aaddi t4,t4,1152\0A.irp k,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23\0A_kn \\k\0A.endr\0Afld f24,0($7)\0Aadd t0,s6,s8\0Aadd t1,t0,$5\0Aadd t2,t1,$5\0Aadd t3,t2,$5\0Afld f25,8($7)\0A_er t0,f0,f1,f2,f3,f4,f5\0A_er t1,f6,f7,f8,f9,f10,f11\0A_er t2,f12,f13,f14,f15,f16,f17\0A_er t3,f18,f19,f20,f21,f22,f23\0Aaddi t0,$7,448\0Afld f24,0(t0)\0Afld f25,192(t0)\0Afld f26,384(t0)\0Afld f27,576(t0)\0Afld f28,0(s7)\0Afld f29,8(s7)\0Afld f30,16(s7)\0Afld f31,24(s7)\0A_k0fs\0A.irp k,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23\0A_kss \\k\0A.endr\0Aaddi s7,t4,1152\0Afld f24,0($7)\0Aadd t1,t1,s9\0Aadd t2,t2,s9\0Aadd t3,t3,s9\0Asub t0,t1,$5\0Afld f25,8($7)\0A_m5h t0,256,0,f0,f1,f2\0A_m5h t0,256,3,f3,f4,f5\0A_m5h t1,304,0,f6,f7,f8\0A_m5h t1,304,3,f9,f10,f11\0A_m5h t2,352,0,f12,f13,f14\0A_m5h t2,352,3,f15,f16,f17\0A_m5h t3,400,0,f18,f19,f20\0A_m5h t3,400,3,f21,f22,f23\0A_u4r 64,f0,f1,f2,f3,f4,f5\0A_u4r 112,f6,f7,f8,f9,f10,f11\0A_u4r 160,f12,f13,f14,f15,f16,f17\0A_u4r 208,f18,f19,f20,f21,f22,f23\0Aaddi t0,$7,1984\0Aadd t4,s5,s11\0Aadd t4,t4,s9\0A.irp o,0,8,16,24,32,40,48,56,64,72,80,88,96,104,112,120,128,136,144,152,160,168,176\0A_krm3 \\o\0A.endr\0A_krm3n 184\0Afld f24,0($7)\0Aadd t0,s6,s9\0Aadd t1,t0,$5\0Aadd t2,t1,$5\0Aadd t3,t2,$5\0Afld f25,8($7)\0A_er t0,f0,f1,f2,f3,f4,f5\0A_er t1,f6,f7,f8,f9,f10,f11\0A_er t2,f12,f13,f14,f15,f16,f17\0A_er t3,f18,f19,f20,f21,f22,f23\0Aaddi s5,s5,48\0Aaddi s6,s6,48\0Aaddi s4,s4,-1\0Abeqz s4,12f\0Aj 10b\0A12:\0Aslli t0,$3,2\0Aadd s2,s2,t0\0Aslli t0,$5,2\0Aadd s3,s3,t0\0Aaddi s1,s1,-1\0Abeqz s1,13f\0Aj 11b\0A13:\0A.purgem _kr\0A.purgem _krn\0A.purgem _krm3\0A.purgem _krm3n\0A.purgem _ks\0A.purgem _kss\0A.purgem _kn\0A.purgem _k0f\0A.purgem _k0fs\0A.purgem _er\0A.purgem _m5h\0A.purgem _u4r\0A.purgem _trow\0A.purgem _sblkr", "r,r,r,r,r,r,r,r,~{t0},~{t1},~{t2},~{t3},~{t4},~{t5},~{t6},~{s1},~{s2},~{s3},~{s4},~{s5},~{s6},~{s7},~{s8},~{s9},~{s10},~{s11},~{ft0},~{ft1},~{ft2},~{ft3},~{ft4},~{ft5},~{ft6},~{ft7},~{ft8},~{ft9},~{ft10},~{ft11},~{fa0},~{fa1},~{fa2},~{fa3},~{fa4},~{fa5},~{fa6},~{fa7},~{fs0},~{fs1},~{fs2},~{fs3},~{fs4},~{fs5},~{fs6},~{fs7},~{fs8},~{fs9},~{fs10},~{fs11},~{memory}"(i64 %n_i4, i64 %n_j6, ptr %pA, i64 %sA, ptr %pB, i64 %sB, ptr %pC, ptr %work) #5
  ret void
}

; Function Attrs: noinline nounwind uwtable
define internal fastcc void @winograd_k48_b0(i64 %n_i4, i64 %n_j6, ptr nocapture readonly %pA, i64 %sA, ptr nocapture readonly %pB, i64 %sB, ptr nocapture %pC, ptr nocapture %work) unnamed_addr #1 {
entry:
  tail call void asm sideeffect ".macro _kr o\0Afld f24,\\o(t0)\0Afld f25,\\o(t1)\0Afld f26,\\o(t2)\0Afld f27,\\o(t3)\0Afld f28,0(t4)\0Afld f29,8(t4)\0Afld f30,16(t4)\0Afld f31,24(t4)\0Afmadd.d f0,f24,f28,f0\0Afmadd.d f6,f25,f28,f6\0Afmadd.d f12,f26,f28,f12\0Afmadd.d f18,f27,f28,f18\0Afld f28,32(t4)\0Afmadd.d f1,f24,f29,f1\0Afmadd.d f7,f25,f29,f7\0Afmadd.d f13,f26,f29,f13\0Afmadd.d f19,f27,f29,f19\0Afld f29,40(t4)\0Afmadd.d f2,f24,f30,f2\0Afmadd.d f8,f25,f30,f8\0Afmadd.d f14,f26,f30,f14\0Afmadd.d f20,f27,f30,f20\0Aadd t4,t4,$5\0Afmadd.d f3,f24,f31,f3\0Afmadd.d f9,f25,f31,f9\0Afmadd.d f15,f26,f31,f15\0Afmadd.d f21,f27,f31,f21\0Afmadd.d f4,f24,f28,f4\0Afmadd.d f10,f25,f28,f10\0Afmadd.d f16,f26,f28,f16\0Afmadd.d f22,f27,f28,f22\0Afmadd.d f5,f24,f29,f5\0Afmadd.d f11,f25,f29,f11\0Afmadd.d f17,f26,f29,f17\0Afmadd.d f23,f27,f29,f23\0A.endm\0A.macro _krn o\0Afld f24,\\o(t0)\0Afld f25,\\o(t1)\0Afld f26,\\o(t2)\0Afld f27,\\o(t3)\0Afld f28,0(t4)\0Afld f29,8(t4)\0Afld f30,16(t4)\0Afld f31,24(t4)\0Afmadd.d f0,f24,f28,f0\0Afmadd.d f6,f25,f28,f6\0Afmadd.d f12,f26,f28,f12\0Afmadd.d f18,f27,f28,f18\0Afld f28,32(t4)\0Afmadd.d f1,f24,f29,f1\0Afmadd.d f7,f25,f29,f7\0Afmadd.d f13,f26,f29,f13\0Afmadd.d f19,f27,f29,f19\0Afld f29,40(t4)\0Afmadd.d f2,f24,f30,f2\0Afmadd.d f8,f25,f30,f8\0Afmadd.d f14,f26,f30,f14\0Afmadd.d f20,f27,f30,f20\0Afmadd.d f3,f24,f31,f3\0Afmadd.d f9,f25,f31,f9\0Afmadd.d f15,f26,f31,f15\0Afmadd.d f21,f27,f31,f21\0Afmadd.d f4,f24,f28,f4\0Afmadd.d f10,f25,f28,f10\0Afmadd.d f16,f26,f28,f16\0Afmadd.d f22,f27,f28,f22\0Afmadd.d f5,f24,f29,f5\0Afmadd.d f11,f25,f29,f11\0Afmadd.d f17,f26,f29,f17\0Afmadd.d f23,f27,f29,f23\0A.endm\0A.macro _krf o\0Afld f24,\\o(s2)\0Afld f25,\\o(t5)\0Afld f26,\\o(t6)\0Afld f27,\\o(t3)\0Afld f28,0(t4)\0Afld f29,8(t4)\0Afld f30,16(t4)\0Afld f31,24(t4)\0Afmadd.d f0,f24,f28,f0\0Afmadd.d f6,f25,f28,f6\0Afmadd.d f12,f26,f28,f12\0Afmadd.d f18,f27,f28,f18\0Afld f28,32(t4)\0Afmadd.d f1,f24,f29,f1\0Afmadd.d f7,f25,f29,f7\0Afmadd.d f13,f26,f29,f13\0Afmadd.d f19,f27,f29,f19\0Afld f29,40(t4)\0Afmadd.d f2,f24,f30,f2\0Afmadd.d f8,f25,f30,f8\0Afmadd.d f14,f26,f30,f14\0Afmadd.d f20,f27,f30,f20\0Aadd t4,t4,$5\0Afmadd.d f3,f24,f31,f3\0Afmadd.d f9,f25,f31,f9\0Afmadd.d f15,f26,f31,f15\0Afmadd.d f21,f27,f31,f21\0Afmadd.d f4,f24,f28,f4\0Afmadd.d f10,f25,f28,f10\0Afmadd.d f16,f26,f28,f16\0Afmadd.d f22,f27,f28,f22\0Afmadd.d f5,f24,f29,f5\0Afmadd.d f11,f25,f29,f11\0Afmadd.d f17,f26,f29,f17\0Afmadd.d f23,f27,f29,f23\0A.endm\0A.macro _krfn o\0Afld f24,\\o(s2)\0Afld f25,\\o(t5)\0Afld f26,\\o(t6)\0Afld f27,\\o(t3)\0Afld f28,0(t4)\0Afld f29,8(t4)\0Afld f30,16(t4)\0Afld f31,24(t4)\0Afmadd.d f0,f24,f28,f0\0Afmadd.d f6,f25,f28,f6\0Afmadd.d f12,f26,f28,f12\0Afmadd.d f18,f27,f28,f18\0Afld f28,32(t4)\0Afmadd.d f1,f24,f29,f1\0Afmadd.d f7,f25,f29,f7\0Afmadd.d f13,f26,f29,f13\0Afmadd.d f19,f27,f29,f19\0Afld f29,40(t4)\0Afmadd.d f2,f24,f30,f2\0Afmadd.d f8,f25,f30,f8\0Afmadd.d f14,f26,f30,f14\0Afmadd.d f20,f27,f30,f20\0Afmadd.d f3,f24,f31,f3\0Afmadd.d f9,f25,f31,f9\0Afmadd.d f15,f26,f31,f15\0Afmadd.d f21,f27,f31,f21\0Afmadd.d f4,f24,f28,f4\0Afmadd.d f10,f25,f28,f10\0Afmadd.d f16,f26,f28,f16\0Afmadd.d f22,f27,f28,f22\0Afmadd.d f5,f24,f29,f5\0Afmadd.d f11,f25,f29,f11\0Afmadd.d f17,f26,f29,f17\0Afmadd.d f23,f27,f29,f23\0A.endm\0A.macro _krf_s0 o,bo\0Afld f24,\\o(s2)\0Afld f25,\\o(t5)\0Afld f26,\\o(t6)\0Afld f27,\\o(t3)\0Afld f28,0(t4)\0Afld f29,8(t4)\0Afld f30,16(t4)\0Afld f31,24(t4)\0Afsd f0,(\\bo+0)($7)\0Afsd f6,(\\bo+48)($7)\0Afsd f12,(\\bo+96)($7)\0Afsd f18,(\\bo+144)($7)\0Afmadd.d f0,f24,f28,f0\0Afmadd.d f6,f25,f28,f6\0Afmadd.d f12,f26,f28,f12\0Afmadd.d f18,f27,f28,f18\0Afld f28,32(t4)\0Afsd f1,(\\bo+8)($7)\0Afsd f7,(\\bo+56)($7)\0Afsd f13,(\\bo+104)($7)\0Afsd f19,(\\bo+152)($7)\0Afmadd.d f1,f24,f29,f1\0Afmadd.d f7,f25,f29,f7\0Afmadd.d f13,f26,f29,f13\0Afmadd.d f19,f27,f29,f19\0Afld f29,40(t4)\0Afsd f2,(\\bo+16)($7)\0Afsd f8,(\\bo+64)($7)\0Afsd f14,(\\bo+112)($7)\0Afsd f20,(\\bo+160)($7)\0Afmadd.d f2,f24,f30,f2\0Afmadd.d f8,f25,f30,f8\0Afmadd.d f14,f26,f30,f14\0Afmadd.d f20,f27,f30,f20\0Aadd t4,t4,$5\0Afsd f3,(\\bo+24)($7)\0Afsd f9,(\\bo+72)($7)\0Afsd f15,(\\bo+120)($7)\0Afsd f21,(\\bo+168)($7)\0Afmadd.d f3,f24,f31,f3\0Afmadd.d f9,f25,f31,f9\0Afmadd.d f15,f26,f31,f15\0Afmadd.d f21,f27,f31,f21\0Afsd f4,(\\bo+32)($7)\0Afsd f10,(\\bo+80)($7)\0Afsd f16,(\\bo+128)($7)\0Afsd f22,(\\bo+176)($7)\0Afmadd.d f4,f24,f28,f4\0Afmadd.d f10,f25,f28,f10\0Afmadd.d f16,f26,f28,f16\0Afmadd.d f22,f27,f28,f22\0Afsd f5,(\\bo+40)($7)\0Afsd f11,(\\bo+88)($7)\0Afsd f17,(\\bo+136)($7)\0Afsd f23,(\\bo+184)($7)\0Afmadd.d f5,f24,f29,f5\0Afmadd.d f11,f25,f29,f11\0Afmadd.d f17,f26,f29,f17\0Afmadd.d f23,f27,f29,f23\0A.endm\0A.macro _krm3 o\0Afld f24,(\\o+768)(t0)\0Afld f25,(\\o+960)(t0)\0Afld f26,(\\o+1152)(t0)\0Afld f27,(\\o+1344)(t0)\0Afld f28,0(t4)\0Afld f29,8(t4)\0Afld f30,16(t4)\0Afld f31,24(t4)\0Afmadd.d f0,f24,f28,f0\0Afmadd.d f6,f25,f28,f6\0Afmadd.d f12,f26,f28,f12\0Afmadd.d f18,f27,f28,f18\0Afld f28,32(t4)\0Afmadd.d f1,f24,f29,f1\0Afmadd.d f7,f25,f29,f7\0Afmadd.d f13,f26,f29,f13\0Afmadd.d f19,f27,f29,f19\0Afld f29,40(t4)\0Afmadd.d f2,f24,f30,f2\0Afmadd.d f8,f25,f30,f8\0Afmadd.d f14,f26,f30,f14\0Afmadd.d f20,f27,f30,f20\0Aadd t4,t4,$5\0Afmadd.d f3,f24,f31,f3\0Afmadd.d f9,f25,f31,f9\0Afmadd.d f15,f26,f31,f15\0Afmadd.d f21,f27,f31,f21\0Afmadd.d f4,f24,f28,f4\0Afmadd.d f10,f25,f28,f10\0Afmadd.d f16,f26,f28,f16\0Afmadd.d f22,f27,f28,f22\0Afmadd.d f5,f24,f29,f5\0Afmadd.d f11,f25,f29,f11\0Afmadd.d f17,f26,f29,f17\0Afmadd.d f23,f27,f29,f23\0A.endm\0A.macro _krm3n o\0Afld f24,(\\o+768)(t0)\0Afld f25,(\\o+960)(t0)\0Afld f26,(\\o+1152)(t0)\0Afld f27,(\\o+1344)(t0)\0Afld f28,0(t4)\0Afld f29,8(t4)\0Afld f30,16(t4)\0Afld f31,24(t4)\0Afmadd.d f0,f24,f28,f0\0Afmadd.d f6,f25,f28,f6\0Afmadd.d f12,f26,f28,f12\0Afmadd.d f18,f27,f28,f18\0Afld f28,32(t4)\0Afmadd.d f1,f24,f29,f1\0Afmadd.d f7,f25,f29,f7\0Afmadd.d f13,f26,f29,f13\0Afmadd.d f19,f27,f29,f19\0Afld f29,40(t4)\0Afmadd.d f2,f24,f30,f2\0Afmadd.d f8,f25,f30,f8\0Afmadd.d f14,f26,f30,f14\0Afmadd.d f20,f27,f30,f20\0Afmadd.d f3,f24,f31,f3\0Afmadd.d f9,f25,f31,f9\0Afmadd.d f15,f26,f31,f15\0Afmadd.d f21,f27,f31,f21\0Afmadd.d f4,f24,f28,f4\0Afmadd.d f10,f25,f28,f10\0Afmadd.d f16,f26,f28,f16\0Afmadd.d f22,f27,f28,f22\0Afmadd.d f5,f24,f29,f5\0Afmadd.d f11,f25,f29,f11\0Afmadd.d f17,f26,f29,f17\0Afmadd.d f23,f27,f29,f23\0A.endm\0A.macro _ks k\0Afld f24,(\\k*8+0)(t0)\0Afld f25,(\\k*8+192)(t0)\0Afld f26,(\\k*8+384)(t0)\0Afld f27,(\\k*8+576)(t0)\0Afld f28,(\\k*48+0)(t4)\0Afld f29,(\\k*48+8)(t4)\0Afld f30,(\\k*48+16)(t4)\0Afld f31,(\\k*48+24)(t4)\0Afmadd.d f0,f24,f28,f0\0Afmadd.d f6,f25,f28,f6\0Afmadd.d f12,f26,f28,f12\0Afmadd.d f18,f27,f28,f18\0Afld f28,(\\k*48+32)(t4)\0Afmadd.d f1,f24,f29,f1\0Afmadd.d f7,f25,f29,f7\0Afmadd.d f13,f26,f29,f13\0Afmadd.d f19,f27,f29,f19\0Afld f29,(\\k*48+40)(t4)\0Afmadd.d f2,f24,f30,f2\0Afmadd.d f8,f25,f30,f8\0Afmadd.d f14,f26,f30,f14\0Afmadd.d f20,f27,f30,f20\0Afmadd.d f3,f24,f31,f3\0Afmadd.d f9,f25,f31,f9\0Afmadd.d f15,f26,f31,f15\0Afmadd.d f21,f27,f31,f21\0Afmadd.d f4,f24,f28,f4\0Afmadd.d f10,f25,f28,f10\0Afmadd.d f16,f26,f28,f16\0Afmadd.d f22,f27,f28,f22\0Afmadd.d f5,f24,f29,f5\0Afmadd.d f11,f25,f29,f11\0Afmadd.d f17,f26,f29,f17\0Afmadd.d f23,f27,f29,f23\0A.endm\0A.macro _kss k\0Afld f24,(\\k*8+0)(t0)\0Afld f25,(\\k*8+192)(t0)\0Afld f26,(\\k*8+384)(t0)\0Afld f27,(\\k*8+576)(t0)\0Afld f28,(\\k*48+0)(s7)\0Afld f29,(\\k*48+8)(s7)\0Afld f30,(\\k*48+16)(s7)\0Afld f31,(\\k*48+24)(s7)\0Afmadd.d f0,f24,f28,f0\0Afmadd.d f6,f25,f28,f6\0Afmadd.d f12,f26,f28,f12\0Afmadd.d f18,f27,f28,f18\0Afld f28,(\\k*48+32)(s7)\0Afmadd.d f1,f24,f29,f1\0Afmadd.d f7,f25,f29,f7\0Afmadd.d f13,f26,f29,f13\0Afmadd.d f19,f27,f29,f19\0Afld f29,(\\k*48+40)(s7)\0Afmadd.d f2,f24,f30,f2\0Afmadd.d f8,f25,f30,f8\0Afmadd.d f14,f26,f30,f14\0Afmadd.d f20,f27,f30,f20\0Afmadd.d f3,f24,f31,f3\0Afmadd.d f9,f25,f31,f9\0Afmadd.d f15,f26,f31,f15\0Afmadd.d f21,f27,f31,f21\0Afmadd.d f4,f24,f28,f4\0Afmadd.d f10,f25,f28,f10\0Afmadd.d f16,f26,f28,f16\0Afmadd.d f22,f27,f28,f22\0Afmadd.d f5,f24,f29,f5\0Afmadd.d f11,f25,f29,f11\0Afmadd.d f17,f26,f29,f17\0Afmadd.d f23,f27,f29,f23\0A.endm\0A.macro _ks_l0 bo\0Afld f0,(\\bo+0)($7)\0Afld f6,(\\bo+48)($7)\0Afld f12,(\\bo+96)($7)\0Afld f18,(\\bo+144)($7)\0Afld f24,0(t0)\0Afld f25,192(t0)\0Afld f26,384(t0)\0Afld f27,576(t0)\0Afld f28,0(t4)\0Afld f29,8(t4)\0Afld f30,16(t4)\0Afld f31,24(t4)\0Afld f1,(\\bo+8)($7)\0Afld f7,(\\bo+56)($7)\0Afld f13,(\\bo+104)($7)\0Afld f19,(\\bo+152)($7)\0Afmadd.d f0,f24,f28,f0\0Afmadd.d f6,f25,f28,f6\0Afmadd.d f12,f26,f28,f12\0Afmadd.d f18,f27,f28,f18\0Afld f28,32(t4)\0Afld f2,(\\bo+16)($7)\0Afld f8,(\\bo+64)($7)\0Afld f14,(\\bo+112)($7)\0Afld f20,(\\bo+160)($7)\0Afmadd.d f1,f24,f29,f1\0Afmadd.d f7,f25,f29,f7\0Afmadd.d f13,f26,f29,f13\0Afmadd.d f19,f27,f29,f19\0Afld f29,40(t4)\0Afld f3,(\\bo+24)($7)\0Afld f9,(\\bo+72)($7)\0Afld f15,(\\bo+120)($7)\0Afld f21,(\\bo+168)($7)\0Afmadd.d f2,f24,f30,f2\0Afmadd.d f8,f25,f30,f8\0Afmadd.d f14,f26,f30,f14\0Afmadd.d f20,f27,f30,f20\0Afld f4,(\\bo+32)($7)\0Afld f10,(\\bo+80)($7)\0Afld f16,(\\bo+128)($7)\0Afld f22,(\\bo+176)($7)\0Afmadd.d f3,f24,f31,f3\0Afmadd.d f9,f25,f31,f9\0Afmadd.d f15,f26,f31,f15\0Afmadd.d f21,f27,f31,f21\0Afld f5,(\\bo+40)($7)\0Afld f11,(\\bo+88)($7)\0Afld f17,(\\bo+136)($7)\0Afld f23,(\\bo+184)($7)\0Afmadd.d f4,f24,f28,f4\0Afmadd.d f10,f25,f28,f10\0Afmadd.d f16,f26,f28,f16\0Afmadd.d f22,f27,f28,f22\0Afmadd.d f5,f24,f29,f5\0Afmadd.d f11,f25,f29,f11\0Afmadd.d f17,f26,f29,f17\0Afmadd.d f23,f27,f29,f23\0A.endm\0A.macro _ks_s0 bo\0Afld f24,0(t0)\0Afld f25,192(t0)\0Afld f26,384(t0)\0Afld f27,576(t0)\0Afld f28,0(t4)\0Afld f29,8(t4)\0Afld f30,16(t4)\0Afld f31,24(t4)\0Afsd f0,(\\bo+0)($7)\0Afsd f6,(\\bo+48)($7)\0Afsd f12,(\\bo+96)($7)\0Afsd f18,(\\bo+144)($7)\0Afmadd.d f0,f24,f28,f0\0Afmadd.d f6,f25,f28,f6\0Afmadd.d f12,f26,f28,f12\0Afmadd.d f18,f27,f28,f18\0Afld f28,32(t4)\0Afsd f1,(\\bo+8)($7)\0Afsd f7,(\\bo+56)($7)\0Afsd f13,(\\bo+104)($7)\0Afsd f19,(\\bo+152)($7)\0Afmadd.d f1,f24,f29,f1\0Afmadd.d f7,f25,f29,f7\0Afmadd.d f13,f26,f29,f13\0Afmadd.d f19,f27,f29,f19\0Afld f29,40(t4)\0Afsd f2,(\\bo+16)($7)\0Afsd f8,(\\bo+64)($7)\0Afsd f14,(\\bo+112)($7)\0Afsd f20,(\\bo+160)($7)\0Afmadd.d f2,f24,f30,f2\0Afmadd.d f8,f25,f30,f8\0Afmadd.d f14,f26,f30,f14\0Afmadd.d f20,f27,f30,f20\0Afsd f3,(\\bo+24)($7)\0Afsd f9,(\\bo+72)($7)\0Afsd f15,(\\bo+120)($7)\0Afsd f21,(\\bo+168)($7)\0Afmadd.d f3,f24,f31,f3\0Afmadd.d f9,f25,f31,f9\0Afmadd.d f15,f26,f31,f15\0Afmadd.d f21,f27,f31,f21\0Afsd f4,(\\bo+32)($7)\0Afsd f10,(\\bo+80)($7)\0Afsd f16,(\\bo+128)($7)\0Afsd f22,(\\bo+176)($7)\0Afmadd.d f4,f24,f28,f4\0Afmadd.d f10,f25,f28,f10\0Afmadd.d f16,f26,f28,f16\0Afmadd.d f22,f27,f28,f22\0Afsd f5,(\\bo+40)($7)\0Afsd f11,(\\bo+88)($7)\0Afsd f17,(\\bo+136)($7)\0Afsd f23,(\\bo+184)($7)\0Afmadd.d f5,f24,f29,f5\0Afmadd.d f11,f25,f29,f11\0Afmadd.d f17,f26,f29,f17\0Afmadd.d f23,f27,f29,f23\0A.endm\0A.macro _kn_s0 bo\0Afld f24,192(t0)\0Afld f25,192(t1)\0Afld f26,192(t2)\0Afld f27,192(t3)\0Afld f28,0(t4)\0Afld f29,8(t4)\0Afld f30,16(t4)\0Afld f31,24(t4)\0Afsd f0,(\\bo+0)($7)\0Afsd f6,(\\bo+48)($7)\0Afsd f12,(\\bo+96)($7)\0Afsd f18,(\\bo+144)($7)\0Afnmsub.d f0,f24,f28,f0\0Afnmsub.d f6,f25,f28,f6\0Afnmsub.d f12,f26,f28,f12\0Afnmsub.d f18,f27,f28,f18\0Afld f28,32(t4)\0Afsd f1,(\\bo+8)($7)\0Afsd f7,(\\bo+56)($7)\0Afsd f13,(\\bo+104)($7)\0Afsd f19,(\\bo+152)($7)\0Afnmsub.d f1,f24,f29,f1\0Afnmsub.d f7,f25,f29,f7\0Afnmsub.d f13,f26,f29,f13\0Afnmsub.d f19,f27,f29,f19\0Afld f29,40(t4)\0Afsd f2,(\\bo+16)($7)\0Afsd f8,(\\bo+64)($7)\0Afsd f14,(\\bo+112)($7)\0Afsd f20,(\\bo+160)($7)\0Afnmsub.d f2,f24,f30,f2\0Afnmsub.d f8,f25,f30,f8\0Afnmsub.d f14,f26,f30,f14\0Afnmsub.d f20,f27,f30,f20\0Afsd f3,(\\bo+24)($7)\0Afsd f9,(\\bo+72)($7)\0Afsd f15,(\\bo+120)($7)\0Afsd f21,(\\bo+168)($7)\0Afnmsub.d f3,f24,f31,f3\0Afnmsub.d f9,f25,f31,f9\0Afnmsub.d f15,f26,f31,f15\0Afnmsub.d f21,f27,f31,f21\0Afsd f4,(\\bo+32)($7)\0Afsd f10,(\\bo+80)($7)\0Afsd f16,(\\bo+128)($7)\0Afsd f22,(\\bo+176)($7)\0Afnmsub.d f4,f24,f28,f4\0Afnmsub.d f10,f25,f28,f10\0Afnmsub.d f16,f26,f28,f16\0Afnmsub.d f22,f27,f28,f22\0Afsd f5,(\\bo+40)($7)\0Afsd f11,(\\bo+88)($7)\0Afsd f17,(\\bo+136)($7)\0Afsd f23,(\\bo+184)($7)\0Afnmsub.d f5,f24,f29,f5\0Afnmsub.d f11,f25,f29,f11\0Afnmsub.d f17,f26,f29,f17\0Afnmsub.d f23,f27,f29,f23\0A.endm\0A.macro _kn k\0Afld f24,(\\k*8+192)(t0)\0Afld f25,(\\k*8+192)(t1)\0Afld f26,(\\k*8+192)(t2)\0Afld f27,(\\k*8+192)(t3)\0Afld f28,(\\k*48+0)(t4)\0Afld f29,(\\k*48+8)(t4)\0Afld f30,(\\k*48+16)(t4)\0Afld f31,(\\k*48+24)(t4)\0Afnmsub.d f0,f24,f28,f0\0Afnmsub.d f6,f25,f28,f6\0Afnmsub.d f12,f26,f28,f12\0Afnmsub.d f18,f27,f28,f18\0Afld f28,(\\k*48+32)(t4)\0Afnmsub.d f1,f24,f29,f1\0Afnmsub.d f7,f25,f29,f7\0Afnmsub.d f13,f26,f29,f13\0Afnmsub.d f19,f27,f29,f19\0Afld f29,(\\k*48+40)(t4)\0Afnmsub.d f2,f24,f30,f2\0Afnmsub.d f8,f25,f30,f8\0Afnmsub.d f14,f26,f30,f14\0Afnmsub.d f20,f27,f30,f20\0Afnmsub.d f3,f24,f31,f3\0Afnmsub.d f9,f25,f31,f9\0Afnmsub.d f15,f26,f31,f15\0Afnmsub.d f21,f27,f31,f21\0Afnmsub.d f4,f24,f28,f4\0Afnmsub.d f10,f25,f28,f10\0Afnmsub.d f16,f26,f28,f16\0Afnmsub.d f22,f27,f28,f22\0Afnmsub.d f5,f24,f29,f5\0Afnmsub.d f11,f25,f29,f11\0Afnmsub.d f17,f26,f29,f17\0Afnmsub.d f23,f27,f29,f23\0A.endm\0A.macro _k0f\0Afmul.d f0,f24,f28\0Afmul.d f6,f25,f28\0Afmul.d f12,f26,f28\0Afmul.d f18,f27,f28\0Afld f28,32(t4)\0Afmul.d f1,f24,f29\0Afmul.d f7,f25,f29\0Afmul.d f13,f26,f29\0Afmul.d f19,f27,f29\0Afld f29,40(t4)\0Afmul.d f2,f24,f30\0Afmul.d f8,f25,f30\0Afmul.d f14,f26,f30\0Afmul.d f20,f27,f30\0Afmul.d f3,f24,f31\0Afmul.d f9,f25,f31\0Afmul.d f15,f26,f31\0Afmul.d f21,f27,f31\0Afmul.d f4,f24,f28\0Afmul.d f10,f25,f28\0Afmul.d f16,f26,f28\0Afmul.d f22,f27,f28\0Afmul.d f5,f24,f29\0Afmul.d f11,f25,f29\0Afmul.d f17,f26,f29\0Afmul.d f23,f27,f29\0A.endm\0A.macro _k0fs\0Afmul.d f0,f24,f28\0Afmul.d f6,f25,f28\0Afmul.d f12,f26,f28\0Afmul.d f18,f27,f28\0Afld f28,32(s7)\0Afmul.d f1,f24,f29\0Afmul.d f7,f25,f29\0Afmul.d f13,f26,f29\0Afmul.d f19,f27,f29\0Afld f29,40(s7)\0Afmul.d f2,f24,f30\0Afmul.d f8,f25,f30\0Afmul.d f14,f26,f30\0Afmul.d f20,f27,f30\0Afmul.d f3,f24,f31\0Afmul.d f9,f25,f31\0Afmul.d f15,f26,f31\0Afmul.d f21,f27,f31\0Afmul.d f4,f24,f28\0Afmul.d f10,f25,f28\0Afmul.d f16,f26,f28\0Afmul.d f22,f27,f28\0Afmul.d f5,f24,f29\0Afmul.d f11,f25,f29\0Afmul.d f17,f26,f29\0Afmul.d f23,f27,f29\0A.endm\0A.macro _er tr,a0,a1,a2,a3,a4,a5\0Afmul.d \\a0,f24,\\a0\0Afmul.d \\a1,f24,\\a1\0Afmul.d \\a2,f24,\\a2\0Afmul.d \\a3,f24,\\a3\0Afmul.d \\a4,f24,\\a4\0Afmul.d \\a5,f24,\\a5\0Afsd \\a0,0(\\tr)\0Afsd \\a1,8(\\tr)\0Afsd \\a2,16(\\tr)\0Afsd \\a3,24(\\tr)\0Afsd \\a4,32(\\tr)\0Afsd \\a5,40(\\tr)\0A.endm\0A.macro _m5z tr,bo,a0,a1,a2,a3,a4,a5\0Afld f26,(\\bo+0)($7)\0Afld f27,(\\bo+8)($7)\0Afld f28,(\\bo+16)($7)\0Afld f29,(\\bo+24)($7)\0Afld f30,(\\bo+32)($7)\0Afld f31,(\\bo+40)($7)\0Afadd.d f26,f26,\\a0\0Afadd.d f27,f27,\\a1\0Afadd.d f28,f28,\\a2\0Afadd.d f29,f29,\\a3\0Afadd.d f30,f30,\\a4\0Afadd.d f31,f31,\\a5\0Afmul.d f26,f24,f26\0Afmul.d f27,f24,f27\0Afmul.d f28,f24,f28\0Afmul.d f29,f24,f29\0Afmul.d f30,f24,f30\0Afmul.d f31,f24,f31\0Afsd f26,0(\\tr)\0Afsd f27,8(\\tr)\0Afsd f28,16(\\tr)\0Afsd f29,24(\\tr)\0Afsd f30,32(\\tr)\0Afsd f31,40(\\tr)\0A.endm\0A.macro _u4r bo,a0,a1,a2,a3,a4,a5\0Afld f26,(\\bo+0)($7)\0Afld f27,(\\bo+8)($7)\0Afld f28,(\\bo+16)($7)\0Afld f29,(\\bo+24)($7)\0Afld f30,(\\bo+32)($7)\0Afld f31,(\\bo+40)($7)\0Afadd.d \\a0,\\a0,f26\0Afadd.d \\a1,\\a1,f27\0Afadd.d \\a2,\\a2,f28\0Afadd.d \\a3,\\a3,f29\0Afadd.d \\a4,\\a4,f30\0Afadd.d \\a5,\\a5,f31\0A.endm\0A.macro _trow u\0Afld f0,0(t0)\0Afld f1,8(t0)\0Afld f2,16(t0)\0Afld f3,24(t0)\0Afld f4,32(t0)\0Afld f5,40(t0)\0Afld f6,0(t1)\0Afld f7,8(t1)\0Afld f8,16(t1)\0Afld f9,24(t1)\0Afld f10,32(t1)\0Afld f11,40(t1)\0Afld f12,0(t2)\0Afld f13,8(t2)\0Afld f14,16(t2)\0Afld f15,24(t2)\0Afld f16,32(t2)\0Afld f17,40(t2)\0Afld f18,0(t3)\0Afld f19,8(t3)\0Afld f20,16(t3)\0Afld f21,24(t3)\0Afld f22,32(t3)\0Afld f23,40(t3)\0Afsub.d f24,f6,f0\0Afsub.d f25,f7,f1\0Afsub.d f26,f8,f2\0Afsub.d f27,f9,f3\0Afsub.d f28,f10,f4\0Afsub.d f29,f11,f5\0Afsd f24,(\\u*48+0)(t4)\0Afsd f25,(\\u*48+8)(t4)\0Afsd f26,(\\u*48+16)(t4)\0Afsd f27,(\\u*48+24)(t4)\0Afsd f28,(\\u*48+32)(t4)\0Afsd f29,(\\u*48+40)(t4)\0Afsub.d f24,f18,f24\0Afsub.d f25,f19,f25\0Afsub.d f26,f20,f26\0Afsub.d f27,f21,f27\0Afsub.d f28,f22,f28\0Afsub.d f29,f23,f29\0Afsd f24,(\\u*48+0)(t5)\0Afsd f25,(\\u*48+8)(t5)\0Afsd f26,(\\u*48+16)(t5)\0Afsd f27,(\\u*48+24)(t5)\0Afsd f28,(\\u*48+32)(t5)\0Afsd f29,(\\u*48+40)(t5)\0Afsub.d f0,f18,f6\0Afsub.d f1,f19,f7\0Afsub.d f2,f20,f8\0Afsub.d f3,f21,f9\0Afsub.d f4,f22,f10\0Afsub.d f5,f23,f11\0Afsd f0,(\\u*48+0)(t6)\0Afsd f1,(\\u*48+8)(t6)\0Afsd f2,(\\u*48+16)(t6)\0Afsd f3,(\\u*48+24)(t6)\0Afsd f4,(\\u*48+32)(t6)\0Afsd f5,(\\u*48+40)(t6)\0Afsub.d f24,f24,f12\0Afsub.d f25,f25,f13\0Afsub.d f26,f26,f14\0Afsub.d f27,f27,f15\0Afsub.d f28,f28,f16\0Afsub.d f29,f29,f17\0Afsd f24,(\\u*48+1152)(t6)\0Afsd f25,(\\u*48+1160)(t6)\0Afsd f26,(\\u*48+1168)(t6)\0Afsd f27,(\\u*48+1176)(t6)\0Afsd f28,(\\u*48+1184)(t6)\0Afsd f29,(\\u*48+1192)(t6)\0Aadd t0,t0,$5\0Aadd t1,t1,$5\0Aadd t2,t2,$5\0Aadd t3,t3,$5\0A.endm\0A.macro _tstrip u,c,p0,p1\0Afld f0,(\\c+0)(t0)\0Afld f1,(\\c+8)(t0)\0Afld f2,(\\c+16)(t0)\0Afld f3,(\\c+24)(t0)\0Afld f4,(\\c+32)(t0)\0Afld f5,(\\c+40)(t0)\0Afld f6,(\\c+0)(t1)\0Afld f7,(\\c+8)(t1)\0Afld f8,(\\c+16)(t1)\0Afld f9,(\\c+24)(t1)\0Afld f10,(\\c+32)(t1)\0Afld f11,(\\c+40)(t1)\0Afld f12,(\\c+0)(t2)\0Afld f13,(\\c+8)(t2)\0Afld f14,(\\c+16)(t2)\0Afld f15,(\\c+24)(t2)\0Afld f16,(\\c+32)(t2)\0Afld f17,(\\c+40)(t2)\0Afld f18,(\\c+0)(t3)\0Afld f19,(\\c+8)(t3)\0Afld f20,(\\c+16)(t3)\0Afld f21,(\\c+24)(t3)\0Afld f22,(\\c+32)(t3)\0Afld f23,(\\c+40)(t3)\0Afsub.d f24,f6,f0\0Afsub.d f25,f7,f1\0Afsub.d f26,f8,f2\0Afsub.d f27,f9,f3\0Afsub.d f28,f10,f4\0Afsub.d f29,f11,f5\0Afsd f24,(\\u*48-1152)(\\p0)\0Afsd f25,(\\u*48-1144)(\\p0)\0Afsd f26,(\\u*48-1136)(\\p0)\0Afsd f27,(\\u*48-1128)(\\p0)\0Afsd f28,(\\u*48-1120)(\\p0)\0Afsd f29,(\\u*48-1112)(\\p0)\0Afsub.d f24,f18,f24\0Afsub.d f25,f19,f25\0Afsub.d f26,f20,f26\0Afsub.d f27,f21,f27\0Afsub.d f28,f22,f28\0Afsub.d f29,f23,f29\0Afsd f24,(\\u*48+0)(\\p0)\0Afsd f25,(\\u*48+8)(\\p0)\0Afsd f26,(\\u*48+16)(\\p0)\0Afsd f27,(\\u*48+24)(\\p0)\0Afsd f28,(\\u*48+32)(\\p0)\0Afsd f29,(\\u*48+40)(\\p0)\0Afsub.d f0,f18,f6\0Afsub.d f1,f19,f7\0Afsub.d f2,f20,f8\0Afsub.d f3,f21,f9\0Afsub.d f4,f22,f10\0Afsub.d f5,f23,f11\0Afsd f0,(\\u*48-1152)(\\p1)\0Afsd f1,(\\u*48-1144)(\\p1)\0Afsd f2,(\\u*48-1136)(\\p1)\0Afsd f3,(\\u*48-1128)(\\p1)\0Afsd f4,(\\u*48-1120)(\\p1)\0Afsd f5,(\\u*48-1112)(\\p1)\0Afsub.d f24,f24,f12\0Afsub.d f25,f25,f13\0Afsub.d f26,f26,f14\0Afsub.d f27,f27,f15\0Afsub.d f28,f28,f16\0Afsub.d f29,f29,f17\0Afsd f24,(\\u*48+0)(\\p1)\0Afsd f25,(\\u*48+8)(\\p1)\0Afsd f26,(\\u*48+16)(\\p1)\0Afsd f27,(\\u*48+24)(\\p1)\0Afsd f28,(\\u*48+32)(\\p1)\0Afsd f29,(\\u*48+40)(\\p1)\0A.endm\0A.macro _sblkr r,c\0Afld f0,(\\c+0)(t0)\0Afld f1,(\\c+8)(t0)\0Afld f2,(\\c+16)(t0)\0Afld f3,(\\c+24)(t0)\0Afld f4,(\\c+32)(t0)\0Afld f5,(\\c+40)(t0)\0Afld f6,(\\c+0)(t1)\0Afld f7,(\\c+8)(t1)\0Afld f8,(\\c+16)(t1)\0Afld f9,(\\c+24)(t1)\0Afld f10,(\\c+32)(t1)\0Afld f11,(\\c+40)(t1)\0Afld f12,(\\c+0)(t2)\0Afld f13,(\\c+8)(t2)\0Afld f14,(\\c+16)(t2)\0Afld f15,(\\c+24)(t2)\0Afld f16,(\\c+32)(t2)\0Afld f17,(\\c+40)(t2)\0Afld f18,(\\c+0)(t3)\0Afld f19,(\\c+8)(t3)\0Afld f20,(\\c+16)(t3)\0Afld f21,(\\c+24)(t3)\0Afld f22,(\\c+32)(t3)\0Afld f23,(\\c+40)(t3)\0Afadd.d f24,f12,f18\0Afadd.d f25,f13,f19\0Afadd.d f26,f14,f20\0Afadd.d f27,f15,f21\0Afadd.d f28,f16,f22\0Afadd.d f29,f17,f23\0Afsd f24,(\\r*192+\\c+0)(t4)\0Afsd f25,(\\r*192+\\c+8)(t4)\0Afsd f26,(\\r*192+\\c+16)(t4)\0Afsd f27,(\\r*192+\\c+24)(t4)\0Afsd f28,(\\r*192+\\c+32)(t4)\0Afsd f29,(\\r*192+\\c+40)(t4)\0Afsub.d f24,f24,f0\0Afsub.d f25,f25,f1\0Afsub.d f26,f26,f2\0Afsub.d f27,f27,f3\0Afsub.d f28,f28,f4\0Afsub.d f29,f29,f5\0Afsd f24,(\\r*192+\\c+768)(t4)\0Afsd f25,(\\r*192+\\c+776)(t4)\0Afsd f26,(\\r*192+\\c+784)(t4)\0Afsd f27,(\\r*192+\\c+792)(t4)\0Afsd f28,(\\r*192+\\c+800)(t4)\0Afsd f29,(\\r*192+\\c+808)(t4)\0Afsub.d f0,f0,f12\0Afsub.d f1,f1,f13\0Afsub.d f2,f2,f14\0Afsub.d f3,f3,f15\0Afsub.d f4,f4,f16\0Afsub.d f5,f5,f17\0Afsd f0,(\\r*192+\\c+0)(t5)\0Afsd f1,(\\r*192+\\c+8)(t5)\0Afsd f2,(\\r*192+\\c+16)(t5)\0Afsd f3,(\\r*192+\\c+24)(t5)\0Afsd f4,(\\r*192+\\c+32)(t5)\0Afsd f5,(\\r*192+\\c+40)(t5)\0Afsub.d f24,f6,f24\0Afsub.d f25,f7,f25\0Afsub.d f26,f8,f26\0Afsub.d f27,f9,f27\0Afsub.d f28,f10,f28\0Afsub.d f29,f11,f29\0Afsd f24,(\\r*192+\\c+768)(t5)\0Afsd f25,(\\r*192+\\c+776)(t5)\0Afsd f26,(\\r*192+\\c+784)(t5)\0Afsd f27,(\\r*192+\\c+792)(t5)\0Afsd f28,(\\r*192+\\c+800)(t5)\0Afsd f29,(\\r*192+\\c+808)(t5)\0A.endm\0A.macro _jfast o\0Aadd t3,t6,$3\0Aaddi t4,$4,\\o\0Afld f24,0(s2)\0Afld f25,0(t5)\0Afld f26,0(t6)\0Afld f27,0(t3)\0Afld f28,0(t4)\0Afld f29,8(t4)\0Afld f30,16(t4)\0Afld f31,24(t4)\0A_k0f\0Aadd t4,t4,$5\0A_krf 8\0A_krf 16\0A_krf 24\0A_krf 32\0A_krf 40\0A_krf 48\0A_krf 56\0A_krf 64\0A_krf 72\0A_krf 80\0A_krf 88\0A_krf 96\0A_krf 104\0A_krf 112\0A_krf 120\0A_krf 128\0A_krf 136\0A_krf 144\0A_krf 152\0A_krf 160\0A_krf 168\0A_krf 176\0A_krfn 184\0Aaddi t4,s11,\\o\0A_krf_s0 192,64\0A_krf 200\0A_krf 208\0A_krf 216\0A_krf 224\0A_krf 232\0A_krf 240\0A_krf 248\0A_krf 256\0A_krf 264\0A_krf 272\0A_krf 280\0A_krf 288\0A_krf 296\0A_krf 304\0A_krf 312\0A_krf 320\0A_krf 328\0A_krf 336\0A_krf 344\0A_krf 352\0A_krf 360\0A_krf 368\0A_krfn 376\0Afld f24,0($7)\0Aaddi t0,s3,\\o\0Aadd t1,t0,$5\0Aadd t2,t1,$5\0Aadd t3,t2,$5\0A_er t0,f0,f1,f2,f3,f4,f5\0A_er t1,f6,f7,f8,f9,f10,f11\0A_er t2,f12,f13,f14,f15,f16,f17\0A_er t3,f18,f19,f20,f21,f22,f23\0Aaddi t0,$7,1216\0Aaddi t4,s7,1152\0A_ks_l0 64\0A_ks 1\0A_ks 2\0A_ks 3\0A_ks 4\0A_ks 5\0A_ks 6\0A_ks 7\0A_ks 8\0A_ks 9\0A_ks 10\0A_ks 11\0A_ks 12\0A_ks 13\0A_ks 14\0A_ks 15\0A_ks 16\0A_ks 17\0A_ks 18\0A_ks 19\0A_ks 20\0A_ks 21\0A_ks 22\0A_ks 23\0Aaddi t0,t0,768\0Aaddi t4,t4,1152\0A_ks_s0 64\0A_ks 1\0A_ks 2\0A_ks 3\0A_ks 4\0A_ks 5\0A_ks 6\0A_ks 7\0A_ks 8\0A_ks 9\0A_ks 10\0A_ks 11\0A_ks 12\0A_ks 13\0A_ks 14\0A_ks 15\0A_ks 16\0A_ks 17\0A_ks 18\0A_ks 19\0A_ks 20\0A_ks 21\0A_ks 22\0A_ks 23\0Aadd t0,s2,s10\0Aadd t1,t0,$3\0Aadd t2,t1,$3\0Aadd t3,t2,$3\0Aaddi t4,t4,1152\0A_kn_s0 256\0A_kn 1\0A_kn 2\0A_kn 3\0A_kn 4\0A_kn 5\0A_kn 6\0A_kn 7\0A_kn 8\0A_kn 9\0A_kn 10\0A_kn 11\0A_kn 12\0A_kn 13\0A_kn 14\0A_kn 15\0A_kn 16\0A_kn 17\0A_kn 18\0A_kn 19\0A_kn 20\0A_kn 21\0A_kn 22\0A_kn 23\0Afld f24,0($7)\0Aaddi t0,s5,\\o\0Aadd t1,t0,$5\0Aadd t2,t1,$5\0Aadd t3,t2,$5\0A_er t0,f0,f1,f2,f3,f4,f5\0A_er t1,f6,f7,f8,f9,f10,f11\0A_er t2,f12,f13,f14,f15,f16,f17\0A_er t3,f18,f19,f20,f21,f22,f23\0Aaddi t0,$7,448\0Afld f24,0(t0)\0Afld f25,192(t0)\0Afld f26,384(t0)\0Afld f27,576(t0)\0Afld f28,0(s7)\0Afld f29,8(s7)\0Afld f30,16(s7)\0Afld f31,24(s7)\0A_k0fs\0A_kss 1\0A_kss 2\0A_kss 3\0A_kss 4\0A_kss 5\0A_kss 6\0A_kss 7\0A_kss 8\0A_kss 9\0A_kss 10\0A_kss 11\0A_kss 12\0A_kss 13\0A_kss 14\0A_kss 15\0A_kss 16\0A_kss 17\0A_kss 18\0A_kss 19\0A_kss 20\0A_kss 21\0A_kss 22\0A_kss 23\0Aaddi s7,t4,1152\0Afld f24,0($7)\0Aadd t1,t1,s9\0Aadd t2,t2,s9\0Aadd t3,t3,s9\0Asub t0,t1,$5\0A_m5z t0,256,f0,f1,f2,f3,f4,f5\0A_m5z t1,304,f6,f7,f8,f9,f10,f11\0A_m5z t2,352,f12,f13,f14,f15,f16,f17\0A_m5z t3,400,f18,f19,f20,f21,f22,f23\0A_u4r 64,f0,f1,f2,f3,f4,f5\0A_u4r 112,f6,f7,f8,f9,f10,f11\0A_u4r 160,f12,f13,f14,f15,f16,f17\0A_u4r 208,f18,f19,f20,f21,f22,f23\0Aaddi t0,$7,1984\0Aaddi t4,s4,\\o\0A_krm3 0\0A_krm3 8\0A_krm3 16\0A_krm3 24\0A_krm3 32\0A_krm3 40\0A_krm3 48\0A_krm3 56\0A_krm3 64\0A_krm3 72\0A_krm3 80\0A_krm3 88\0A_krm3 96\0A_krm3 104\0A_krm3 112\0A_krm3 120\0A_krm3 128\0A_krm3 136\0A_krm3 144\0A_krm3 152\0A_krm3 160\0A_krm3 168\0A_krm3 176\0A_krm3n 184\0Afld f24,0($7)\0Aaddi t0,s6,\\o\0Aadd t1,t0,$5\0Aadd t2,t1,$5\0Aadd t3,t2,$5\0A_er t0,f0,f1,f2,f3,f4,f5\0A_er t1,f6,f7,f8,f9,f10,f11\0A_er t2,f12,f13,f14,f15,f16,f17\0A_er t3,f18,f19,f20,f21,f22,f23\0A.endm\0Ald s10,24($7)\0Ald s11,32($7)\0Ald s8,40($7)\0Ald s9,48($7)\0Ali t4,4\0Abeq $1,t4,38f\0Aj 39f\0A38:\0Amv t0,$4\0Aadd t1,t0,s9\0Aadd t2,t0,s11\0Aadd t3,t2,s9\0Ali s5,2304\0Aadd t4,$7,s5\0Aadd t4,t4,s5\0Aaddi t4,t4,64\0Aadd t5,t4,s5\0Aadd t6,t5,s5\0Aadd s1,t6,s5\0Aadd s2,s1,s5\0Aadd s3,s2,s5\0Aadd s4,s3,s5\0Aadd s5,s4,s5\0A.irp u,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22\0A_tstrip \\u,0,t4,t5\0A_tstrip \\u,48,t6,s1\0A_tstrip \\u,96,s2,s3\0A_tstrip \\u,144,s4,s5\0Aadd t0,t0,$5\0Aadd t1,t1,$5\0Aadd t2,t2,$5\0Aadd t3,t3,$5\0A.endr\0A_tstrip 23,0,t4,t5\0A_tstrip 23,48,t6,s1\0A_tstrip 23,96,s2,s3\0A_tstrip 23,144,s4,s5\0Aadd s11,$4,s11\0Aadd s4,s11,s9\0Amv s1,$0\0Amv s2,$2\0Amv s3,$6\0A21:\0Amv t0,s2\0Aaddi t1,t0,192\0Aadd t2,t0,s10\0Aaddi t3,t2,192\0Aaddi t4,$7,448\0Aaddi t5,$7,1984\0A.irp r,0,1,2\0A_sblkr \\r,0\0A_sblkr \\r,48\0A_sblkr \\r,96\0A_sblkr \\r,144\0Aadd t0,t0,$3\0Aadd t1,t1,$3\0Aadd t2,t2,$3\0Aadd t3,t3,$3\0A.endr\0A_sblkr 3,0\0A_sblkr 3,48\0A_sblkr 3,96\0A_sblkr 3,144\0Aaddi s7,t5,1536\0Aadd t5,s2,$3\0Aadd t6,t5,$3\0Aadd s5,s3,s8\0Aadd s6,s3,s9\0A_jfast 0\0A_jfast 48\0A_jfast 96\0A_jfast 144\0Aslli t0,$3,2\0Aadd s2,s2,t0\0Aslli t0,$5,2\0Aadd s3,s3,t0\0Aaddi s1,s1,-1\0Abeqz s1,22f\0Aj 21b\0A22:\0Aj 13f\0A39:\0Amv s4,$1\0Amv s5,$4\0Ali t6,3520\0Aadd s7,$7,t6\0A30:\0Amv t0,s5\0Aadd t1,t0,s9\0Aadd t2,t0,s11\0Aadd t3,t2,s9\0Ali t4,1152\0Aadd t5,s7,t4\0Aadd t6,t5,t4\0Amv t4,s7\0Ali s1,3\0A31:\0A_trow 0\0A_trow 1\0A_trow 2\0A_trow 3\0Aaddi t4,t4,192\0Aaddi t5,t5,192\0Aaddi t6,t6,192\0A_trow 0\0A_trow 1\0A_trow 2\0A_trow 3\0Aaddi t4,t4,192\0Aaddi t5,t5,192\0Aaddi t6,t6,192\0Aaddi s1,s1,-1\0Abnez s1,31b\0Aaddi s5,s5,48\0Ali t6,4608\0Aadd s7,s7,t6\0Aaddi s4,s4,-1\0Abnez s4,30b\0Amv s1,$0\0Amv s2,$2\0Amv s3,$6\0A11:\0Amv t0,s2\0Aaddi t1,t0,192\0Aadd t2,t0,s10\0Aaddi t3,t2,192\0Aaddi t4,$7,448\0Aaddi t5,$7,1984\0A.irp r,0,1,2\0A_sblkr \\r,0\0A_sblkr \\r,48\0A_sblkr \\r,96\0A_sblkr \\r,144\0Aadd t0,t0,$3\0Aadd t1,t1,$3\0Aadd t2,t2,$3\0Aadd t3,t3,$3\0A.endr\0A_sblkr 3,0\0A_sblkr 3,48\0A_sblkr 3,96\0A_sblkr 3,144\0Amv s4,$1\0Amv s5,$4\0Amv s6,s3\0Aaddi s7,t5,1536\0A10:\0Amv t0,s2\0Aadd t1,t0,$3\0Aadd t2,t1,$3\0Aadd t3,t2,$3\0Amv t4,s5\0Afld f24,0(t0)\0Afld f25,0(t1)\0Afld f26,0(t2)\0Afld f27,0(t3)\0Afld f28,0(t4)\0Afld f29,8(t4)\0Afld f30,16(t4)\0Afld f31,24(t4)\0A_k0f\0Aadd t4,t4,$5\0A.irp o,8,16,24,32,40,48,56,64,72,80,88,96,104,112,120,128,136,144,152,160,168,176\0A_kr \\o\0A.endr\0A_krn 184\0A.irp i,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23\0Afsd f\\i,(\\i*8+64)($7)\0A.endr\0Aadd t4,s5,s11\0A.irp o,192,200,208,216,224,232,240,248,256,264,272,280,288,296,304,312,320,328,336,344,352,360,368\0A_kr \\o\0A.endr\0A_krn 376\0Afld f24,0($7)\0Amv t0,s6\0Aadd t1,t0,$5\0Aadd t2,t1,$5\0Aadd t3,t2,$5\0A_er t0,f0,f1,f2,f3,f4,f5\0A_er t1,f6,f7,f8,f9,f10,f11\0A_er t2,f12,f13,f14,f15,f16,f17\0A_er t3,f18,f19,f20,f21,f22,f23\0Aaddi t0,$7,1216\0Aaddi t4,s7,1152\0A_ks_l0 64\0A.irp k,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23\0A_ks \\k\0A.endr\0Aaddi t0,t0,768\0Aaddi t4,t4,1152\0A_ks_s0 64\0A.irp k,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23\0A_ks \\k\0A.endr\0Aadd t0,s2,s10\0Aadd t1,t0,$3\0Aadd t2,t1,$3\0Aadd t3,t2,$3\0Aaddi t4,t4,1152\0A_kn_s0 256\0A.irp k,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23\0A_kn \\k\0A.endr\0Afld f24,0($7)\0Aadd t0,s6,s8\0Aadd t1,t0,$5\0Aadd t2,t1,$5\0Aadd t3,t2,$5\0A_er t0,f0,f1,f2,f3,f4,f5\0A_er t1,f6,f7,f8,f9,f10,f11\0A_er t2,f12,f13,f14,f15,f16,f17\0A_er t3,f18,f19,f20,f21,f22,f23\0Aaddi t0,$7,448\0Afld f24,0(t0)\0Afld f25,192(t0)\0Afld f26,384(t0)\0Afld f27,576(t0)\0Afld f28,0(s7)\0Afld f29,8(s7)\0Afld f30,16(s7)\0Afld f31,24(s7)\0A_k0fs\0A.irp k,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23\0A_kss \\k\0A.endr\0Aaddi s7,t4,1152\0Afld f24,0($7)\0Aadd t1,t1,s9\0Aadd t2,t2,s9\0Aadd t3,t3,s9\0Asub t0,t1,$5\0A_m5z t0,256,f0,f1,f2,f3,f4,f5\0A_m5z t1,304,f6,f7,f8,f9,f10,f11\0A_m5z t2,352,f12,f13,f14,f15,f16,f17\0A_m5z t3,400,f18,f19,f20,f21,f22,f23\0A_u4r 64,f0,f1,f2,f3,f4,f5\0A_u4r 112,f6,f7,f8,f9,f10,f11\0A_u4r 160,f12,f13,f14,f15,f16,f17\0A_u4r 208,f18,f19,f20,f21,f22,f23\0Aaddi t0,$7,1984\0Aadd t4,s5,s11\0Aadd t4,t4,s9\0A.irp o,0,8,16,24,32,40,48,56,64,72,80,88,96,104,112,120,128,136,144,152,160,168,176\0A_krm3 \\o\0A.endr\0A_krm3n 184\0Afld f24,0($7)\0Aadd t0,s6,s9\0Aadd t1,t0,$5\0Aadd t2,t1,$5\0Aadd t3,t2,$5\0A_er t0,f0,f1,f2,f3,f4,f5\0A_er t1,f6,f7,f8,f9,f10,f11\0A_er t2,f12,f13,f14,f15,f16,f17\0A_er t3,f18,f19,f20,f21,f22,f23\0Aaddi s5,s5,48\0Aaddi s6,s6,48\0Aaddi s4,s4,-1\0Abeqz s4,12f\0Aj 10b\0A12:\0Aslli t0,$3,2\0Aadd s2,s2,t0\0Aslli t0,$5,2\0Aadd s3,s3,t0\0Aaddi s1,s1,-1\0Abeqz s1,13f\0Aj 11b\0A13:\0A.purgem _kr\0A.purgem _krn\0A.purgem _krf\0A.purgem _krfn\0A.purgem _krf_s0\0A.purgem _krm3\0A.purgem _krm3n\0A.purgem _ks\0A.purgem _kss\0A.purgem _ks_l0\0A.purgem _ks_s0\0A.purgem _kn_s0\0A.purgem _kn\0A.purgem _k0f\0A.purgem _k0fs\0A.purgem _er\0A.purgem _m5z\0A.purgem _u4r\0A.purgem _trow\0A.purgem _tstrip\0A.purgem _sblkr\0A.purgem _jfast", "r,r,r,r,r,r,r,r,~{t0},~{t1},~{t2},~{t3},~{t4},~{t5},~{t6},~{s1},~{s2},~{s3},~{s4},~{s5},~{s6},~{s7},~{s8},~{s9},~{s10},~{s11},~{ft0},~{ft1},~{ft2},~{ft3},~{ft4},~{ft5},~{ft6},~{ft7},~{ft8},~{ft9},~{ft10},~{ft11},~{fa0},~{fa1},~{fa2},~{fa3},~{fa4},~{fa5},~{fa6},~{fa7},~{fs0},~{fs1},~{fs2},~{fs3},~{fs4},~{fs5},~{fs6},~{fs7},~{fs8},~{fs9},~{fs10},~{fs11},~{memory}"(i64 %n_i4, i64 %n_j6, ptr %pA, i64 %sA, ptr %pB, i64 %sB, ptr %pC, ptr %work) #5
  ret void
}

; Function Attrs: noinline nounwind uwtable
define internal fastcc void @run_i4_j46_asm(i64 %n_i4, i64 %n_j6, i64 %klen, ptr nocapture readonly %pA0, i64 %sA, ptr nocapture readonly %pB0, i64 %sB, ptr nocapture %pC0, ptr nocapture readonly %params) unnamed_addr #1 {
entry:
  tail call void asm sideeffect "mv s1, $0\0Amv s2, $3\0Amv s3, $7\0Ald s7, 16($8)\0A11:\0Amv s4, $1\0Amv s5, $5\0Amv s6, s3\0A10:\0Amv t0, s2\0Aadd t1, t0, $4\0Aadd t2, t1, $4\0Aadd t3, t2, $4\0Amv t4, s5\0Ali t6, 16\0Abgeu $2, t6, 16f\0Aj 9f\0A16:\0Afld f24, 0(t0)\0Afld f25, 0(t1)\0Afld f26, 0(t2)\0Afld f27, 0(t3)\0Afld f28, 0(t4)\0Afld f29, 8(t4)\0Afld f30, 16(t4)\0Afld f31, 24(t4)\0Afmul.d f0, f24, f28\0Afmul.d f6, f25, f28\0Afmul.d f12, f26, f28\0Afmul.d f18, f27, f28\0Afld f28, 32(t4)\0Afmul.d f1, f24, f29\0Afmul.d f7, f25, f29\0Afmul.d f13, f26, f29\0Afmul.d f19, f27, f29\0Afld f29, 40(t4)\0Afmul.d f2, f24, f30\0Afmul.d f8, f25, f30\0Afmul.d f14, f26, f30\0Afmul.d f20, f27, f30\0Aadd t4, t4, $6\0Afmul.d f3, f24, f31\0Afmul.d f9, f25, f31\0Afmul.d f15, f26, f31\0Afmul.d f21, f27, f31\0Afmul.d f4, f24, f28\0Afmul.d f10, f25, f28\0Afmul.d f16, f26, f28\0Afmul.d f22, f27, f28\0Afmul.d f5, f24, f29\0Afmul.d f11, f25, f29\0Afmul.d f17, f26, f29\0Afmul.d f23, f27, f29\0A.irp o,8,16,24,32,40,48,56,64,72,80,88,96,104,112,120\0Afld f24, \\o(t0)\0Afld f25, \\o(t1)\0Afld f26, \\o(t2)\0Afld f27, \\o(t3)\0Afld f28, 0(t4)\0Afld f29, 8(t4)\0Afld f30, 16(t4)\0Afld f31, 24(t4)\0Afmadd.d f0, f24, f28, f0\0Afmadd.d f6, f25, f28, f6\0Afmadd.d f12, f26, f28, f12\0Afmadd.d f18, f27, f28, f18\0Afld f28, 32(t4)\0Afmadd.d f1, f24, f29, f1\0Afmadd.d f7, f25, f29, f7\0Afmadd.d f13, f26, f29, f13\0Afmadd.d f19, f27, f29, f19\0Afld f29, 40(t4)\0Afmadd.d f2, f24, f30, f2\0Afmadd.d f8, f25, f30, f8\0Afmadd.d f14, f26, f30, f14\0Afmadd.d f20, f27, f30, f20\0Aadd t4, t4, $6\0Afmadd.d f3, f24, f31, f3\0Afmadd.d f9, f25, f31, f9\0Afmadd.d f15, f26, f31, f15\0Afmadd.d f21, f27, f31, f21\0Afmadd.d f4, f24, f28, f4\0Afmadd.d f10, f25, f28, f10\0Afmadd.d f16, f26, f28, f16\0Afmadd.d f22, f27, f28, f22\0Afmadd.d f5, f24, f29, f5\0Afmadd.d f11, f25, f29, f11\0Afmadd.d f17, f26, f29, f17\0Afmadd.d f23, f27, f29, f23\0A.endr\0Aaddi t0, t0, 128\0Aaddi t1, t1, 128\0Aaddi t2, t2, 128\0Aaddi t3, t3, 128\0Aaddi t5, $2, -16\0Abnez t5, 15f\0Aj 4f\0A15:\0Aandi t6, t5, -16\0Abnez t6, 17f\0Aj 2f\0A17:\0Aslli t6, t6, 3\0Aadd t6, t0, t6\0A1:\0A.irp o,0,8,16,24,32,40,48,56,64,72,80,88,96,104,112,120\0Afld f24, \\o(t0)\0Afld f25, \\o(t1)\0Afld f26, \\o(t2)\0Afld f27, \\o(t3)\0Afld f28, 0(t4)\0Afld f29, 8(t4)\0Afld f30, 16(t4)\0Afld f31, 24(t4)\0Afmadd.d f0, f24, f28, f0\0Afmadd.d f6, f25, f28, f6\0Afmadd.d f12, f26, f28, f12\0Afmadd.d f18, f27, f28, f18\0Afld f28, 32(t4)\0Afmadd.d f1, f24, f29, f1\0Afmadd.d f7, f25, f29, f7\0Afmadd.d f13, f26, f29, f13\0Afmadd.d f19, f27, f29, f19\0Afld f29, 40(t4)\0Afmadd.d f2, f24, f30, f2\0Afmadd.d f8, f25, f30, f8\0Afmadd.d f14, f26, f30, f14\0Afmadd.d f20, f27, f30, f20\0Aadd t4, t4, $6\0Afmadd.d f3, f24, f31, f3\0Afmadd.d f9, f25, f31, f9\0Afmadd.d f15, f26, f31, f15\0Afmadd.d f21, f27, f31, f21\0Afmadd.d f4, f24, f28, f4\0Afmadd.d f10, f25, f28, f10\0Afmadd.d f16, f26, f28, f16\0Afmadd.d f22, f27, f28, f22\0Afmadd.d f5, f24, f29, f5\0Afmadd.d f11, f25, f29, f11\0Afmadd.d f17, f26, f29, f17\0Afmadd.d f23, f27, f29, f23\0A.endr\0Aaddi t0, t0, 128\0Aaddi t1, t1, 128\0Aaddi t2, t2, 128\0Aaddi t3, t3, 128\0Abltu t0, t6, 1b\0Aj 2f\0A9:\0Afld f24, 0(t0)\0Afld f25, 0(t1)\0Afld f26, 0(t2)\0Afld f27, 0(t3)\0Afld f28, 0(t4)\0Afld f29, 8(t4)\0Afld f30, 16(t4)\0Afld f31, 24(t4)\0Afmul.d f0, f24, f28\0Afmul.d f6, f25, f28\0Afmul.d f12, f26, f28\0Afmul.d f18, f27, f28\0Afld f28, 32(t4)\0Afmul.d f1, f24, f29\0Afmul.d f7, f25, f29\0Afmul.d f13, f26, f29\0Afmul.d f19, f27, f29\0Afld f29, 40(t4)\0Afmul.d f2, f24, f30\0Afmul.d f8, f25, f30\0Afmul.d f14, f26, f30\0Afmul.d f20, f27, f30\0Aadd t4, t4, $6\0Afmul.d f3, f24, f31\0Afmul.d f9, f25, f31\0Afmul.d f15, f26, f31\0Afmul.d f21, f27, f31\0Afmul.d f4, f24, f28\0Afmul.d f10, f25, f28\0Afmul.d f16, f26, f28\0Afmul.d f22, f27, f28\0Afmul.d f5, f24, f29\0Afmul.d f11, f25, f29\0Afmul.d f17, f26, f29\0Afmul.d f23, f27, f29\0Aaddi t5, $2, -1\0Abnez t5, 18f\0Aj 4f\0A18:\0Aaddi t0, t0, 8\0Aaddi t1, t1, 8\0Aaddi t2, t2, 8\0Aaddi t3, t3, 8\0A2:\0Aandi t5, t5, 15\0Abeqz t5, 4f\0Aandi t6, t5, 8\0Abeqz t6, 3f\0A.irp o,0,8,16,24,32,40,48,56\0Afld f24, \\o(t0)\0Afld f25, \\o(t1)\0Afld f26, \\o(t2)\0Afld f27, \\o(t3)\0Afld f28, 0(t4)\0Afld f29, 8(t4)\0Afld f30, 16(t4)\0Afld f31, 24(t4)\0Afmadd.d f0, f24, f28, f0\0Afmadd.d f6, f25, f28, f6\0Afmadd.d f12, f26, f28, f12\0Afmadd.d f18, f27, f28, f18\0Afld f28, 32(t4)\0Afmadd.d f1, f24, f29, f1\0Afmadd.d f7, f25, f29, f7\0Afmadd.d f13, f26, f29, f13\0Afmadd.d f19, f27, f29, f19\0Afld f29, 40(t4)\0Afmadd.d f2, f24, f30, f2\0Afmadd.d f8, f25, f30, f8\0Afmadd.d f14, f26, f30, f14\0Afmadd.d f20, f27, f30, f20\0Aadd t4, t4, $6\0Afmadd.d f3, f24, f31, f3\0Afmadd.d f9, f25, f31, f9\0Afmadd.d f15, f26, f31, f15\0Afmadd.d f21, f27, f31, f21\0Afmadd.d f4, f24, f28, f4\0Afmadd.d f10, f25, f28, f10\0Afmadd.d f16, f26, f28, f16\0Afmadd.d f22, f27, f28, f22\0Afmadd.d f5, f24, f29, f5\0Afmadd.d f11, f25, f29, f11\0Afmadd.d f17, f26, f29, f17\0Afmadd.d f23, f27, f29, f23\0A.endr\0Aaddi t0, t0, 64\0Aaddi t1, t1, 64\0Aaddi t2, t2, 64\0Aaddi t3, t3, 64\0A3:\0Aandi t6, t5, 4\0Abeqz t6, 7f\0A.irp o,0,8,16,24\0Afld f24, \\o(t0)\0Afld f25, \\o(t1)\0Afld f26, \\o(t2)\0Afld f27, \\o(t3)\0Afld f28, 0(t4)\0Afld f29, 8(t4)\0Afld f30, 16(t4)\0Afld f31, 24(t4)\0Afmadd.d f0, f24, f28, f0\0Afmadd.d f6, f25, f28, f6\0Afmadd.d f12, f26, f28, f12\0Afmadd.d f18, f27, f28, f18\0Afld f28, 32(t4)\0Afmadd.d f1, f24, f29, f1\0Afmadd.d f7, f25, f29, f7\0Afmadd.d f13, f26, f29, f13\0Afmadd.d f19, f27, f29, f19\0Afld f29, 40(t4)\0Afmadd.d f2, f24, f30, f2\0Afmadd.d f8, f25, f30, f8\0Afmadd.d f14, f26, f30, f14\0Afmadd.d f20, f27, f30, f20\0Aadd t4, t4, $6\0Afmadd.d f3, f24, f31, f3\0Afmadd.d f9, f25, f31, f9\0Afmadd.d f15, f26, f31, f15\0Afmadd.d f21, f27, f31, f21\0Afmadd.d f4, f24, f28, f4\0Afmadd.d f10, f25, f28, f10\0Afmadd.d f16, f26, f28, f16\0Afmadd.d f22, f27, f28, f22\0Afmadd.d f5, f24, f29, f5\0Afmadd.d f11, f25, f29, f11\0Afmadd.d f17, f26, f29, f17\0Afmadd.d f23, f27, f29, f23\0A.endr\0Aaddi t0, t0, 32\0Aaddi t1, t1, 32\0Aaddi t2, t2, 32\0Aaddi t3, t3, 32\0A7:\0Aandi t6, t5, 2\0Abeqz t6, 8f\0A.irp o,0,8\0Afld f24, \\o(t0)\0Afld f25, \\o(t1)\0Afld f26, \\o(t2)\0Afld f27, \\o(t3)\0Afld f28, 0(t4)\0Afld f29, 8(t4)\0Afld f30, 16(t4)\0Afld f31, 24(t4)\0Afmadd.d f0, f24, f28, f0\0Afmadd.d f6, f25, f28, f6\0Afmadd.d f12, f26, f28, f12\0Afmadd.d f18, f27, f28, f18\0Afld f28, 32(t4)\0Afmadd.d f1, f24, f29, f1\0Afmadd.d f7, f25, f29, f7\0Afmadd.d f13, f26, f29, f13\0Afmadd.d f19, f27, f29, f19\0Afld f29, 40(t4)\0Afmadd.d f2, f24, f30, f2\0Afmadd.d f8, f25, f30, f8\0Afmadd.d f14, f26, f30, f14\0Afmadd.d f20, f27, f30, f20\0Aadd t4, t4, $6\0Afmadd.d f3, f24, f31, f3\0Afmadd.d f9, f25, f31, f9\0Afmadd.d f15, f26, f31, f15\0Afmadd.d f21, f27, f31, f21\0Afmadd.d f4, f24, f28, f4\0Afmadd.d f10, f25, f28, f10\0Afmadd.d f16, f26, f28, f16\0Afmadd.d f22, f27, f28, f22\0Afmadd.d f5, f24, f29, f5\0Afmadd.d f11, f25, f29, f11\0Afmadd.d f17, f26, f29, f17\0Afmadd.d f23, f27, f29, f23\0A.endr\0Aaddi t0, t0, 16\0Aaddi t1, t1, 16\0Aaddi t2, t2, 16\0Aaddi t3, t3, 16\0A8:\0Aandi t6, t5, 1\0Abeqz t6, 4f\0Afld f24, 0(t0)\0Afld f25, 0(t1)\0Afld f26, 0(t2)\0Afld f27, 0(t3)\0Afld f28, 0(t4)\0Afld f29, 8(t4)\0Afld f30, 16(t4)\0Afld f31, 24(t4)\0Afmadd.d f0, f24, f28, f0\0Afmadd.d f6, f25, f28, f6\0Afmadd.d f12, f26, f28, f12\0Afmadd.d f18, f27, f28, f18\0Afld f28, 32(t4)\0Afmadd.d f1, f24, f29, f1\0Afmadd.d f7, f25, f29, f7\0Afmadd.d f13, f26, f29, f13\0Afmadd.d f19, f27, f29, f19\0Afld f29, 40(t4)\0Afmadd.d f2, f24, f30, f2\0Afmadd.d f8, f25, f30, f8\0Afmadd.d f14, f26, f30, f14\0Afmadd.d f20, f27, f30, f20\0Afmadd.d f3, f24, f31, f3\0Afmadd.d f9, f25, f31, f9\0Afmadd.d f15, f26, f31, f15\0Afmadd.d f21, f27, f31, f21\0Afmadd.d f4, f24, f28, f4\0Afmadd.d f10, f25, f28, f10\0Afmadd.d f16, f26, f28, f16\0Afmadd.d f22, f27, f28, f22\0Afmadd.d f5, f24, f29, f5\0Afmadd.d f11, f25, f29, f11\0Afmadd.d f17, f26, f29, f17\0Afmadd.d f23, f27, f29, f23\0A4:\0Afld f24, 0($8)\0Amv t0, s6\0Aadd t1, t0, $6\0Aadd t2, t1, $6\0Aadd t3, t2, $6\0Abnez s7, 5f\0Afld f25, 8($8)\0Afld f26, 0(t0)\0Afld f27, 8(t0)\0Afld f28, 16(t0)\0Afld f29, 24(t0)\0Afld f30, 32(t0)\0Afld f31, 40(t0)\0Afmul.d f26, f25, f26\0Afmul.d f27, f25, f27\0Afmul.d f28, f25, f28\0Afmul.d f29, f25, f29\0Afmul.d f30, f25, f30\0Afmul.d f31, f25, f31\0Afmadd.d f0, f24, f0, f26\0Afmadd.d f1, f24, f1, f27\0Afmadd.d f2, f24, f2, f28\0Afmadd.d f3, f24, f3, f29\0Afmadd.d f4, f24, f4, f30\0Afmadd.d f5, f24, f5, f31\0Afsd f0, 0(t0)\0Afsd f1, 8(t0)\0Afsd f2, 16(t0)\0Afsd f3, 24(t0)\0Afsd f4, 32(t0)\0Afsd f5, 40(t0)\0Afld f26, 0(t1)\0Afld f27, 8(t1)\0Afld f28, 16(t1)\0Afld f29, 24(t1)\0Afld f30, 32(t1)\0Afld f31, 40(t1)\0Afmul.d f26, f25, f26\0Afmul.d f27, f25, f27\0Afmul.d f28, f25, f28\0Afmul.d f29, f25, f29\0Afmul.d f30, f25, f30\0Afmul.d f31, f25, f31\0Afmadd.d f6, f24, f6, f26\0Afmadd.d f7, f24, f7, f27\0Afmadd.d f8, f24, f8, f28\0Afmadd.d f9, f24, f9, f29\0Afmadd.d f10, f24, f10, f30\0Afmadd.d f11, f24, f11, f31\0Afsd f6, 0(t1)\0Afsd f7, 8(t1)\0Afsd f8, 16(t1)\0Afsd f9, 24(t1)\0Afsd f10, 32(t1)\0Afsd f11, 40(t1)\0Afld f26, 0(t2)\0Afld f27, 8(t2)\0Afld f28, 16(t2)\0Afld f29, 24(t2)\0Afld f30, 32(t2)\0Afld f31, 40(t2)\0Afmul.d f26, f25, f26\0Afmul.d f27, f25, f27\0Afmul.d f28, f25, f28\0Afmul.d f29, f25, f29\0Afmul.d f30, f25, f30\0Afmul.d f31, f25, f31\0Afmadd.d f12, f24, f12, f26\0Afmadd.d f13, f24, f13, f27\0Afmadd.d f14, f24, f14, f28\0Afmadd.d f15, f24, f15, f29\0Afmadd.d f16, f24, f16, f30\0Afmadd.d f17, f24, f17, f31\0Afsd f12, 0(t2)\0Afsd f13, 8(t2)\0Afsd f14, 16(t2)\0Afsd f15, 24(t2)\0Afsd f16, 32(t2)\0Afsd f17, 40(t2)\0Afld f26, 0(t3)\0Afld f27, 8(t3)\0Afld f28, 16(t3)\0Afld f29, 24(t3)\0Afld f30, 32(t3)\0Afld f31, 40(t3)\0Afmul.d f26, f25, f26\0Afmul.d f27, f25, f27\0Afmul.d f28, f25, f28\0Afmul.d f29, f25, f29\0Afmul.d f30, f25, f30\0Afmul.d f31, f25, f31\0Afmadd.d f18, f24, f18, f26\0Afmadd.d f19, f24, f19, f27\0Afmadd.d f20, f24, f20, f28\0Afmadd.d f21, f24, f21, f29\0Afmadd.d f22, f24, f22, f30\0Afmadd.d f23, f24, f23, f31\0Afsd f18, 0(t3)\0Afsd f19, 8(t3)\0Afsd f20, 16(t3)\0Afsd f21, 24(t3)\0Afsd f22, 32(t3)\0Afsd f23, 40(t3)\0Aj 6f\0A5:\0Afmul.d f0, f24, f0\0Afmul.d f1, f24, f1\0Afmul.d f2, f24, f2\0Afmul.d f3, f24, f3\0Afmul.d f4, f24, f4\0Afmul.d f5, f24, f5\0Afsd f0, 0(t0)\0Afsd f1, 8(t0)\0Afsd f2, 16(t0)\0Afsd f3, 24(t0)\0Afsd f4, 32(t0)\0Afsd f5, 40(t0)\0Afmul.d f6, f24, f6\0Afmul.d f7, f24, f7\0Afmul.d f8, f24, f8\0Afmul.d f9, f24, f9\0Afmul.d f10, f24, f10\0Afmul.d f11, f24, f11\0Afsd f6, 0(t1)\0Afsd f7, 8(t1)\0Afsd f8, 16(t1)\0Afsd f9, 24(t1)\0Afsd f10, 32(t1)\0Afsd f11, 40(t1)\0Afmul.d f12, f24, f12\0Afmul.d f13, f24, f13\0Afmul.d f14, f24, f14\0Afmul.d f15, f24, f15\0Afmul.d f16, f24, f16\0Afmul.d f17, f24, f17\0Afsd f12, 0(t2)\0Afsd f13, 8(t2)\0Afsd f14, 16(t2)\0Afsd f15, 24(t2)\0Afsd f16, 32(t2)\0Afsd f17, 40(t2)\0Afmul.d f18, f24, f18\0Afmul.d f19, f24, f19\0Afmul.d f20, f24, f20\0Afmul.d f21, f24, f21\0Afmul.d f22, f24, f22\0Afmul.d f23, f24, f23\0Afsd f18, 0(t3)\0Afsd f19, 8(t3)\0Afsd f20, 16(t3)\0Afsd f21, 24(t3)\0Afsd f22, 32(t3)\0Afsd f23, 40(t3)\0A6:\0Aaddi s5, s5, 48\0Aaddi s6, s6, 48\0Aaddi s4, s4, -1\0Abeqz s4, 12f\0Aj 10b\0A12:\0Aslli t0, $4, 2\0Aadd s2, s2, t0\0Aslli t0, $6, 2\0Aadd s3, s3, t0\0Aaddi s1, s1, -1\0Abeqz s1, 13f\0Aj 11b\0A13:", "r,r,r,r,r,r,r,r,r,~{t0},~{t1},~{t2},~{t3},~{t4},~{t5},~{t6},~{s1},~{s2},~{s3},~{s4},~{s5},~{s6},~{s7},~{ft0},~{ft1},~{ft2},~{ft3},~{ft4},~{ft5},~{ft6},~{ft7},~{ft8},~{ft9},~{ft10},~{ft11},~{fa0},~{fa1},~{fa2},~{fa3},~{fa4},~{fa5},~{fa6},~{fa7},~{fs0},~{fs1},~{fs2},~{fs3},~{fs4},~{fs5},~{fs6},~{fs7},~{fs8},~{fs9},~{fs10},~{fs11},~{memory}"(i64 %n_i4, i64 %n_j6, i64 %klen, ptr %pA0, i64 %sA, ptr %pB0, i64 %sB, ptr %pC0, ptr %params) #5
  ret void
}

; Function Attrs: noinline nounwind uwtable
define internal fastcc void @gemm_rect(i64 %i0, i64 %i1, i64 %j0, i64 %j1, i64 %k0, i64 %k1, double %alpha, double %beta_in, i64 %nj64, i64 %nk64, ptr nocapture %C, ptr nocapture readonly %A, ptr nocapture readonly %B, ptr nocapture %params) unnamed_addr #1 {
entry:
  %m = sub nuw nsw i64 %i1, %i0
  %n = sub i64 %j1, %j0
  %d = sub i64 %k1, %k0
  %i0_nk = mul nuw nsw i64 %nk64, %i0
  %0 = getelementptr double, ptr %A, i64 %i0_nk
  %A_base = getelementptr double, ptr %0, i64 %k0
  %k0_nj = mul nuw nsw i64 %nj64, %k0
  %1 = getelementptr double, ptr %B, i64 %k0_nj
  %B_base = getelementptr double, ptr %1, i64 %j0
  %i0_nj = mul nuw nsw i64 %nj64, %i0
  %2 = getelementptr double, ptr %C, i64 %i0_nj
  %C_base = getelementptr double, ptr %2, i64 %j0
  %sA = shl nuw nsw i64 %nk64, 3
  %sB = shl nuw nsw i64 %nj64, 3
  %pp1 = getelementptr inbounds i64, ptr %params, i64 1
  %pp2 = getelementptr inbounds i64, ptr %params, i64 2
  %n_i4 = lshr i64 %m, 2
  %i_after_4 = and i64 %m, -4
  %has_i4 = icmp ugt i64 %m, 3
  %ldA2.i = shl nuw nsw i64 %nk64, 1
  %ldB2.i = shl nuw nsw i64 %nj64, 1
  %i2_p2 = or disjoint i64 %i_after_4, 2
  %i2_enter.not = icmp sgt i64 %i2_p2, %m
  %i2_mul_nk = mul nuw nsw i64 %i_after_4, %nk64
  %3 = getelementptr double, ptr %A_base, i64 %i2_mul_nk
  %i2_mul_nj = mul nuw nsw i64 %i_after_4, %nj64
  %pC2_row = getelementptr inbounds double, ptr %C_base, i64 %i2_mul_nj
  br label %jc_loop

jc_loop:                                          ; preds = %jc_latch, %entry
  %indvars.iv342 = phi i64 [ %indvars.iv.next343, %jc_latch ], [ 54, %entry ]
  %jc = phi i64 [ %jc_p54, %jc_latch ], [ 0, %entry ]
  %smin369 = tail call i64 @llvm.smin.i64(i64 %indvars.iv342, i64 %n)
  %jc_p54 = add nuw nsw i64 %jc, 54
  %jc_end = tail call i64 @llvm.smin.i64(i64 %jc_p54, i64 %n)
  %w_jc = sub nuw nsw i64 %jc_end, %jc
  %n_j6 = udiv i64 %w_jc, 6
  %j6_len = mul nuw nsw i64 %n_j6, 6
  %j_after_46 = add nuw nsw i64 %j6_len, %jc
  %has_j6 = icmp ugt i64 %w_jc, 5
  %has_i4_j6 = and i1 %has_i4, %has_j6
  %has_jtail = icmp slt i64 %j_after_46, %jc_end
  %has_i4_jtail = and i1 %has_i4, %has_jtail
  %pC_jc = getelementptr inbounds double, ptr %C_base, i64 %jc
  %j42_p2 = add nuw nsw i64 %j_after_46, 2
  %j42_enter.not = icmp sgt i64 %j42_p2, %jc_end
  br label %kc_loop

kc_loop:                                          ; preds = %kc_latch, %jc_loop
  %indvar = phi i64 [ %indvar.next, %kc_latch ], [ 0, %jc_loop ]
  %indvars.iv291 = phi i64 [ %indvars.iv.next292, %kc_latch ], [ 0, %jc_loop ]
  %indvars.iv = phi i64 [ %indvars.iv.next, %kc_latch ], [ 64, %jc_loop ]
  %kc = phi i64 [ %kc_p64, %kc_latch ], [ 0, %jc_loop ]
  %smin361 = tail call i64 @llvm.smin.i64(i64 %indvars.iv, i64 %d)
  %4 = add i64 %smin361, %indvars.iv291
  %smax362 = tail call i64 @llvm.smax.i64(i64 %4, i64 2)
  %5 = add nsw i64 %smax362, -1
  %6 = add nsw i64 %smax362, -2
  %7 = shl i64 %indvar, 6
  %8 = sub i64 %smin361, %7
  %smax294 = tail call i64 @llvm.smax.i64(i64 %8, i64 2)
  %9 = add nsw i64 %smax294, -1
  %10 = add nsw i64 %smax294, -2
  %kc_p64 = add nuw nsw i64 %kc, 64
  %kc_lt = icmp slt i64 %kc_p64, %d
  %kc_end = tail call i64 @llvm.smin.i64(i64 %kc_p64, i64 %d)
  %klen = sub nuw nsw i64 %kc_end, %kc
  %is_kc0 = icmp eq i64 %kc, 0
  %beta_eff = select i1 %is_kc0, double %beta_in, double 1.000000e+00
  %is_b0 = fcmp oeq double %beta_eff, 0.000000e+00
  %is_b0_64 = zext i1 %is_b0 to i64
  store double %beta_eff, ptr %pp1, align 8
  store i64 %is_b0_64, ptr %pp2, align 8
  %kc_mul_nj = mul nuw nsw i64 %kc, %nj64
  %pB_kc = getelementptr inbounds double, ptr %B_base, i64 %kc_mul_nj
  br i1 %has_i4_j6, label %call_fast, label %jtail_check

call_fast:                                        ; preds = %kc_loop
  %pA_kc = getelementptr inbounds double, ptr %A_base, i64 %kc
  %pB_jc = getelementptr inbounds double, ptr %pB_kc, i64 %jc
  tail call fastcc void @run_i4_j46_asm(i64 %n_i4, i64 %n_j6, i64 %klen, ptr %pA_kc, i64 %sA, ptr %pB_jc, i64 %sB, ptr %pC_jc, ptr nonnull %params)
  br label %jtail_check

jtail_check:                                      ; preds = %call_fast, %kc_loop
  br i1 %has_i4_jtail, label %i4_jt_loop.preheader, label %i2_check

i4_jt_loop.preheader:                             ; preds = %jtail_check
  %invariant.gep = getelementptr double, ptr %A_base, i64 %kc
  %has_more.i = icmp ugt i64 %klen, 1
  %xtraiter = and i64 %9, 3
  %11 = icmp ult i64 %10, 3
  %unroll_iter = and i64 %9, -4
  %lcmp.mod.not = icmp eq i64 %xtraiter, 0
  %xtraiter305 = and i64 %5, 3
  %12 = icmp ult i64 %6, 3
  %unroll_iter312 = and i64 %5, -4
  %lcmp.mod307.not = icmp eq i64 %xtraiter305, 0
  br label %i4_jt_loop

i4_jt_loop:                                       ; preds = %i4_jt_loop.preheader, %i4_jt_latch
  %i4 = phi i64 [ %i4_next, %i4_jt_latch ], [ 0, %i4_jt_loop.preheader ]
  %i4_mul_nk = mul nuw nsw i64 %i4, %nk64
  %gep = getelementptr double, ptr %invariant.gep, i64 %i4_mul_nk
  %i4_mul_nj = mul nuw nsw i64 %i4, %nj64
  %pC4_row = getelementptr inbounds double, ptr %C_base, i64 %i4_mul_nj
  br i1 %j42_enter.not, label %j41_check, label %j42_loop.preheader

j42_loop.preheader:                               ; preds = %i4_jt_loop
  %pA1.i = getelementptr inbounds double, ptr %gep, i64 %nk64
  %pA2.i = getelementptr inbounds double, ptr %gep, i64 %ldA2.i
  %pA3.i = getelementptr inbounds double, ptr %pA2.i, i64 %nk64
  br label %j42_loop

j42_loop:                                         ; preds = %j42_loop.preheader, %mk_4x2.exit
  %j42 = phi i64 [ %j42_next, %mk_4x2.exit ], [ %j_after_46, %j42_loop.preheader ]
  %pB42 = getelementptr inbounds double, ptr %pB_kc, i64 %j42
  %pC42 = getelementptr inbounds double, ptr %pC4_row, i64 %j42
  %a0_0.i = load double, ptr %gep, align 8
  %a1_0.i = load double, ptr %pA1.i, align 8
  %a2_0.i = load double, ptr %pA2.i, align 8
  %a3_0.i = load double, ptr %pA3.i, align 8
  %pB_01.i = getelementptr inbounds double, ptr %pB42, i64 1
  %b0_0.i = load double, ptr %pB42, align 8
  %b1_0.i = load double, ptr %pB_01.i, align 8
  %m00.i = fmul fast double %b0_0.i, %a0_0.i
  %m01.i = fmul fast double %b1_0.i, %a0_0.i
  %m10.i = fmul fast double %b0_0.i, %a1_0.i
  %m11.i = fmul fast double %b1_0.i, %a1_0.i
  %m20.i = fmul fast double %b0_0.i, %a2_0.i
  %m21.i = fmul fast double %b1_0.i, %a2_0.i
  %m30.i = fmul fast double %b0_0.i, %a3_0.i
  %m31.i = fmul fast double %b1_0.i, %a3_0.i
  br i1 %has_more.i, label %k_loop.i.preheader, label %epi.i

k_loop.i.preheader:                               ; preds = %j42_loop
  br i1 %11, label %epi.i.loopexit.unr-lcssa, label %k_loop.i

k_loop.i:                                         ; preds = %k_loop.i.preheader, %k_loop.i
  %k.i = phi i64 [ %k_next.i.3, %k_loop.i ], [ 1, %k_loop.i.preheader ]
  %pB.pn.i = phi ptr [ %pB_k.i.3, %k_loop.i ], [ %pB42, %k_loop.i.preheader ]
  %c00.i = phi double [ %n00.i.3, %k_loop.i ], [ %m00.i, %k_loop.i.preheader ]
  %c01.i = phi double [ %n01.i.3, %k_loop.i ], [ %m01.i, %k_loop.i.preheader ]
  %c10.i = phi double [ %n10.i.3, %k_loop.i ], [ %m10.i, %k_loop.i.preheader ]
  %c11.i = phi double [ %n11.i.3, %k_loop.i ], [ %m11.i, %k_loop.i.preheader ]
  %c20.i = phi double [ %n20.i.3, %k_loop.i ], [ %m20.i, %k_loop.i.preheader ]
  %c21.i = phi double [ %n21.i.3, %k_loop.i ], [ %m21.i, %k_loop.i.preheader ]
  %c30.i = phi double [ %n30.i.3, %k_loop.i ], [ %m30.i, %k_loop.i.preheader ]
  %c31.i = phi double [ %n31.i.3, %k_loop.i ], [ %m31.i, %k_loop.i.preheader ]
  %niter = phi i64 [ %niter.next.3, %k_loop.i ], [ 0, %k_loop.i.preheader ]
  %pB_k.i = getelementptr inbounds double, ptr %pB.pn.i, i64 %nj64
  %pA0_k.i = getelementptr inbounds double, ptr %gep, i64 %k.i
  %pA1_k.i = getelementptr inbounds double, ptr %pA1.i, i64 %k.i
  %pA2_k.i = getelementptr inbounds double, ptr %pA2.i, i64 %k.i
  %pA3_k.i = getelementptr inbounds double, ptr %pA3.i, i64 %k.i
  %a0.i = load double, ptr %pA0_k.i, align 8
  %a1.i = load double, ptr %pA1_k.i, align 8
  %a2.i = load double, ptr %pA2_k.i, align 8
  %a3.i = load double, ptr %pA3_k.i, align 8
  %pB_k1.i = getelementptr inbounds double, ptr %pB_k.i, i64 1
  %b0.i = load double, ptr %pB_k.i, align 8
  %b1.i = load double, ptr %pB_k1.i, align 8
  %n00.i = tail call fast double @llvm.fma.f64(double %a0.i, double %b0.i, double %c00.i)
  %n01.i = tail call fast double @llvm.fma.f64(double %a0.i, double %b1.i, double %c01.i)
  %n10.i = tail call fast double @llvm.fma.f64(double %a1.i, double %b0.i, double %c10.i)
  %n11.i = tail call fast double @llvm.fma.f64(double %a1.i, double %b1.i, double %c11.i)
  %n20.i = tail call fast double @llvm.fma.f64(double %a2.i, double %b0.i, double %c20.i)
  %n21.i = tail call fast double @llvm.fma.f64(double %a2.i, double %b1.i, double %c21.i)
  %n30.i = tail call fast double @llvm.fma.f64(double %a3.i, double %b0.i, double %c30.i)
  %n31.i = tail call fast double @llvm.fma.f64(double %a3.i, double %b1.i, double %c31.i)
  %k_next.i = add nuw nsw i64 %k.i, 1
  %pB_k.i.1 = getelementptr inbounds double, ptr %pB_k.i, i64 %nj64
  %pA0_k.i.1 = getelementptr inbounds double, ptr %gep, i64 %k_next.i
  %pA1_k.i.1 = getelementptr inbounds double, ptr %pA1.i, i64 %k_next.i
  %pA2_k.i.1 = getelementptr inbounds double, ptr %pA2.i, i64 %k_next.i
  %pA3_k.i.1 = getelementptr inbounds double, ptr %pA3.i, i64 %k_next.i
  %a0.i.1 = load double, ptr %pA0_k.i.1, align 8
  %a1.i.1 = load double, ptr %pA1_k.i.1, align 8
  %a2.i.1 = load double, ptr %pA2_k.i.1, align 8
  %a3.i.1 = load double, ptr %pA3_k.i.1, align 8
  %pB_k1.i.1 = getelementptr inbounds double, ptr %pB_k.i.1, i64 1
  %b0.i.1 = load double, ptr %pB_k.i.1, align 8
  %b1.i.1 = load double, ptr %pB_k1.i.1, align 8
  %n00.i.1 = tail call fast double @llvm.fma.f64(double %a0.i.1, double %b0.i.1, double %n00.i)
  %n01.i.1 = tail call fast double @llvm.fma.f64(double %a0.i.1, double %b1.i.1, double %n01.i)
  %n10.i.1 = tail call fast double @llvm.fma.f64(double %a1.i.1, double %b0.i.1, double %n10.i)
  %n11.i.1 = tail call fast double @llvm.fma.f64(double %a1.i.1, double %b1.i.1, double %n11.i)
  %n20.i.1 = tail call fast double @llvm.fma.f64(double %a2.i.1, double %b0.i.1, double %n20.i)
  %n21.i.1 = tail call fast double @llvm.fma.f64(double %a2.i.1, double %b1.i.1, double %n21.i)
  %n30.i.1 = tail call fast double @llvm.fma.f64(double %a3.i.1, double %b0.i.1, double %n30.i)
  %n31.i.1 = tail call fast double @llvm.fma.f64(double %a3.i.1, double %b1.i.1, double %n31.i)
  %k_next.i.1 = add nuw nsw i64 %k.i, 2
  %pB_k.i.2 = getelementptr inbounds double, ptr %pB_k.i.1, i64 %nj64
  %pA0_k.i.2 = getelementptr inbounds double, ptr %gep, i64 %k_next.i.1
  %pA1_k.i.2 = getelementptr inbounds double, ptr %pA1.i, i64 %k_next.i.1
  %pA2_k.i.2 = getelementptr inbounds double, ptr %pA2.i, i64 %k_next.i.1
  %pA3_k.i.2 = getelementptr inbounds double, ptr %pA3.i, i64 %k_next.i.1
  %a0.i.2 = load double, ptr %pA0_k.i.2, align 8
  %a1.i.2 = load double, ptr %pA1_k.i.2, align 8
  %a2.i.2 = load double, ptr %pA2_k.i.2, align 8
  %a3.i.2 = load double, ptr %pA3_k.i.2, align 8
  %pB_k1.i.2 = getelementptr inbounds double, ptr %pB_k.i.2, i64 1
  %b0.i.2 = load double, ptr %pB_k.i.2, align 8
  %b1.i.2 = load double, ptr %pB_k1.i.2, align 8
  %n00.i.2 = tail call fast double @llvm.fma.f64(double %a0.i.2, double %b0.i.2, double %n00.i.1)
  %n01.i.2 = tail call fast double @llvm.fma.f64(double %a0.i.2, double %b1.i.2, double %n01.i.1)
  %n10.i.2 = tail call fast double @llvm.fma.f64(double %a1.i.2, double %b0.i.2, double %n10.i.1)
  %n11.i.2 = tail call fast double @llvm.fma.f64(double %a1.i.2, double %b1.i.2, double %n11.i.1)
  %n20.i.2 = tail call fast double @llvm.fma.f64(double %a2.i.2, double %b0.i.2, double %n20.i.1)
  %n21.i.2 = tail call fast double @llvm.fma.f64(double %a2.i.2, double %b1.i.2, double %n21.i.1)
  %n30.i.2 = tail call fast double @llvm.fma.f64(double %a3.i.2, double %b0.i.2, double %n30.i.1)
  %n31.i.2 = tail call fast double @llvm.fma.f64(double %a3.i.2, double %b1.i.2, double %n31.i.1)
  %k_next.i.2 = add nuw nsw i64 %k.i, 3
  %pB_k.i.3 = getelementptr inbounds double, ptr %pB_k.i.2, i64 %nj64
  %pA0_k.i.3 = getelementptr inbounds double, ptr %gep, i64 %k_next.i.2
  %pA1_k.i.3 = getelementptr inbounds double, ptr %pA1.i, i64 %k_next.i.2
  %pA2_k.i.3 = getelementptr inbounds double, ptr %pA2.i, i64 %k_next.i.2
  %pA3_k.i.3 = getelementptr inbounds double, ptr %pA3.i, i64 %k_next.i.2
  %a0.i.3 = load double, ptr %pA0_k.i.3, align 8
  %a1.i.3 = load double, ptr %pA1_k.i.3, align 8
  %a2.i.3 = load double, ptr %pA2_k.i.3, align 8
  %a3.i.3 = load double, ptr %pA3_k.i.3, align 8
  %pB_k1.i.3 = getelementptr inbounds double, ptr %pB_k.i.3, i64 1
  %b0.i.3 = load double, ptr %pB_k.i.3, align 8
  %b1.i.3 = load double, ptr %pB_k1.i.3, align 8
  %n00.i.3 = tail call fast double @llvm.fma.f64(double %a0.i.3, double %b0.i.3, double %n00.i.2)
  %n01.i.3 = tail call fast double @llvm.fma.f64(double %a0.i.3, double %b1.i.3, double %n01.i.2)
  %n10.i.3 = tail call fast double @llvm.fma.f64(double %a1.i.3, double %b0.i.3, double %n10.i.2)
  %n11.i.3 = tail call fast double @llvm.fma.f64(double %a1.i.3, double %b1.i.3, double %n11.i.2)
  %n20.i.3 = tail call fast double @llvm.fma.f64(double %a2.i.3, double %b0.i.3, double %n20.i.2)
  %n21.i.3 = tail call fast double @llvm.fma.f64(double %a2.i.3, double %b1.i.3, double %n21.i.2)
  %n30.i.3 = tail call fast double @llvm.fma.f64(double %a3.i.3, double %b0.i.3, double %n30.i.2)
  %n31.i.3 = tail call fast double @llvm.fma.f64(double %a3.i.3, double %b1.i.3, double %n31.i.2)
  %k_next.i.3 = add nuw nsw i64 %k.i, 4
  %niter.next.3 = add i64 %niter, 4
  %niter.ncmp.3.not = icmp eq i64 %niter.next.3, %unroll_iter
  br i1 %niter.ncmp.3.not, label %epi.i.loopexit.unr-lcssa, label %k_loop.i, !llvm.loop !6

epi.i.loopexit.unr-lcssa:                         ; preds = %k_loop.i, %k_loop.i.preheader
  %n00.i.lcssa.ph = phi double [ undef, %k_loop.i.preheader ], [ %n00.i.3, %k_loop.i ]
  %n01.i.lcssa.ph = phi double [ undef, %k_loop.i.preheader ], [ %n01.i.3, %k_loop.i ]
  %n10.i.lcssa.ph = phi double [ undef, %k_loop.i.preheader ], [ %n10.i.3, %k_loop.i ]
  %n11.i.lcssa.ph = phi double [ undef, %k_loop.i.preheader ], [ %n11.i.3, %k_loop.i ]
  %n20.i.lcssa.ph = phi double [ undef, %k_loop.i.preheader ], [ %n20.i.3, %k_loop.i ]
  %n21.i.lcssa.ph = phi double [ undef, %k_loop.i.preheader ], [ %n21.i.3, %k_loop.i ]
  %n30.i.lcssa.ph = phi double [ undef, %k_loop.i.preheader ], [ %n30.i.3, %k_loop.i ]
  %n31.i.lcssa.ph = phi double [ undef, %k_loop.i.preheader ], [ %n31.i.3, %k_loop.i ]
  %k.i.unr = phi i64 [ 1, %k_loop.i.preheader ], [ %k_next.i.3, %k_loop.i ]
  %pB.pn.i.unr = phi ptr [ %pB42, %k_loop.i.preheader ], [ %pB_k.i.3, %k_loop.i ]
  %c00.i.unr = phi double [ %m00.i, %k_loop.i.preheader ], [ %n00.i.3, %k_loop.i ]
  %c01.i.unr = phi double [ %m01.i, %k_loop.i.preheader ], [ %n01.i.3, %k_loop.i ]
  %c10.i.unr = phi double [ %m10.i, %k_loop.i.preheader ], [ %n10.i.3, %k_loop.i ]
  %c11.i.unr = phi double [ %m11.i, %k_loop.i.preheader ], [ %n11.i.3, %k_loop.i ]
  %c20.i.unr = phi double [ %m20.i, %k_loop.i.preheader ], [ %n20.i.3, %k_loop.i ]
  %c21.i.unr = phi double [ %m21.i, %k_loop.i.preheader ], [ %n21.i.3, %k_loop.i ]
  %c30.i.unr = phi double [ %m30.i, %k_loop.i.preheader ], [ %n30.i.3, %k_loop.i ]
  %c31.i.unr = phi double [ %m31.i, %k_loop.i.preheader ], [ %n31.i.3, %k_loop.i ]
  br i1 %lcmp.mod.not, label %epi.i, label %k_loop.i.epil

k_loop.i.epil:                                    ; preds = %epi.i.loopexit.unr-lcssa, %k_loop.i.epil
  %k.i.epil = phi i64 [ %k_next.i.epil, %k_loop.i.epil ], [ %k.i.unr, %epi.i.loopexit.unr-lcssa ]
  %pB.pn.i.epil = phi ptr [ %pB_k.i.epil, %k_loop.i.epil ], [ %pB.pn.i.unr, %epi.i.loopexit.unr-lcssa ]
  %c00.i.epil = phi double [ %n00.i.epil, %k_loop.i.epil ], [ %c00.i.unr, %epi.i.loopexit.unr-lcssa ]
  %c01.i.epil = phi double [ %n01.i.epil, %k_loop.i.epil ], [ %c01.i.unr, %epi.i.loopexit.unr-lcssa ]
  %c10.i.epil = phi double [ %n10.i.epil, %k_loop.i.epil ], [ %c10.i.unr, %epi.i.loopexit.unr-lcssa ]
  %c11.i.epil = phi double [ %n11.i.epil, %k_loop.i.epil ], [ %c11.i.unr, %epi.i.loopexit.unr-lcssa ]
  %c20.i.epil = phi double [ %n20.i.epil, %k_loop.i.epil ], [ %c20.i.unr, %epi.i.loopexit.unr-lcssa ]
  %c21.i.epil = phi double [ %n21.i.epil, %k_loop.i.epil ], [ %c21.i.unr, %epi.i.loopexit.unr-lcssa ]
  %c30.i.epil = phi double [ %n30.i.epil, %k_loop.i.epil ], [ %c30.i.unr, %epi.i.loopexit.unr-lcssa ]
  %c31.i.epil = phi double [ %n31.i.epil, %k_loop.i.epil ], [ %c31.i.unr, %epi.i.loopexit.unr-lcssa ]
  %epil.iter = phi i64 [ %epil.iter.next, %k_loop.i.epil ], [ 0, %epi.i.loopexit.unr-lcssa ]
  %pB_k.i.epil = getelementptr inbounds double, ptr %pB.pn.i.epil, i64 %nj64
  %pA0_k.i.epil = getelementptr inbounds double, ptr %gep, i64 %k.i.epil
  %pA1_k.i.epil = getelementptr inbounds double, ptr %pA1.i, i64 %k.i.epil
  %pA2_k.i.epil = getelementptr inbounds double, ptr %pA2.i, i64 %k.i.epil
  %pA3_k.i.epil = getelementptr inbounds double, ptr %pA3.i, i64 %k.i.epil
  %a0.i.epil = load double, ptr %pA0_k.i.epil, align 8
  %a1.i.epil = load double, ptr %pA1_k.i.epil, align 8
  %a2.i.epil = load double, ptr %pA2_k.i.epil, align 8
  %a3.i.epil = load double, ptr %pA3_k.i.epil, align 8
  %pB_k1.i.epil = getelementptr inbounds double, ptr %pB_k.i.epil, i64 1
  %b0.i.epil = load double, ptr %pB_k.i.epil, align 8
  %b1.i.epil = load double, ptr %pB_k1.i.epil, align 8
  %n00.i.epil = tail call fast double @llvm.fma.f64(double %a0.i.epil, double %b0.i.epil, double %c00.i.epil)
  %n01.i.epil = tail call fast double @llvm.fma.f64(double %a0.i.epil, double %b1.i.epil, double %c01.i.epil)
  %n10.i.epil = tail call fast double @llvm.fma.f64(double %a1.i.epil, double %b0.i.epil, double %c10.i.epil)
  %n11.i.epil = tail call fast double @llvm.fma.f64(double %a1.i.epil, double %b1.i.epil, double %c11.i.epil)
  %n20.i.epil = tail call fast double @llvm.fma.f64(double %a2.i.epil, double %b0.i.epil, double %c20.i.epil)
  %n21.i.epil = tail call fast double @llvm.fma.f64(double %a2.i.epil, double %b1.i.epil, double %c21.i.epil)
  %n30.i.epil = tail call fast double @llvm.fma.f64(double %a3.i.epil, double %b0.i.epil, double %c30.i.epil)
  %n31.i.epil = tail call fast double @llvm.fma.f64(double %a3.i.epil, double %b1.i.epil, double %c31.i.epil)
  %k_next.i.epil = add nuw nsw i64 %k.i.epil, 1
  %epil.iter.next = add nuw nsw i64 %epil.iter, 1
  %epil.iter.cmp.not = icmp eq i64 %epil.iter.next, %xtraiter
  br i1 %epil.iter.cmp.not, label %epi.i, label %k_loop.i.epil, !llvm.loop !9

epi.i:                                            ; preds = %k_loop.i.epil, %epi.i.loopexit.unr-lcssa, %j42_loop
  %f00.i = phi double [ %m00.i, %j42_loop ], [ %n00.i.lcssa.ph, %epi.i.loopexit.unr-lcssa ], [ %n00.i.epil, %k_loop.i.epil ]
  %f01.i = phi double [ %m01.i, %j42_loop ], [ %n01.i.lcssa.ph, %epi.i.loopexit.unr-lcssa ], [ %n01.i.epil, %k_loop.i.epil ]
  %f10.i = phi double [ %m10.i, %j42_loop ], [ %n10.i.lcssa.ph, %epi.i.loopexit.unr-lcssa ], [ %n10.i.epil, %k_loop.i.epil ]
  %f11.i = phi double [ %m11.i, %j42_loop ], [ %n11.i.lcssa.ph, %epi.i.loopexit.unr-lcssa ], [ %n11.i.epil, %k_loop.i.epil ]
  %f20.i = phi double [ %m20.i, %j42_loop ], [ %n20.i.lcssa.ph, %epi.i.loopexit.unr-lcssa ], [ %n20.i.epil, %k_loop.i.epil ]
  %f21.i = phi double [ %m21.i, %j42_loop ], [ %n21.i.lcssa.ph, %epi.i.loopexit.unr-lcssa ], [ %n21.i.epil, %k_loop.i.epil ]
  %f30.i = phi double [ %m30.i, %j42_loop ], [ %n30.i.lcssa.ph, %epi.i.loopexit.unr-lcssa ], [ %n30.i.epil, %k_loop.i.epil ]
  %f31.i = phi double [ %m31.i, %j42_loop ], [ %n31.i.lcssa.ph, %epi.i.loopexit.unr-lcssa ], [ %n31.i.epil, %k_loop.i.epil ]
  %pC1.i = getelementptr inbounds double, ptr %pC42, i64 %nj64
  %pC2.i = getelementptr inbounds double, ptr %pC42, i64 %ldB2.i
  %pC3.i = getelementptr inbounds double, ptr %pC2.i, i64 %nj64
  %pC0_1.i = getelementptr inbounds double, ptr %pC42, i64 1
  %pC1_1.i = getelementptr inbounds double, ptr %pC1.i, i64 1
  %pC2_1.i = getelementptr inbounds double, ptr %pC2.i, i64 1
  %pC3_1.i = getelementptr inbounds double, ptr %pC3.i, i64 1
  br i1 %is_b0, label %epi_b0.i, label %epi_bnz.i

epi_b0.i:                                         ; preds = %epi.i
  %z00.i = fmul fast double %f00.i, %alpha
  %z01.i = fmul fast double %f01.i, %alpha
  %z10.i = fmul fast double %f10.i, %alpha
  %z11.i = fmul fast double %f11.i, %alpha
  %z20.i = fmul fast double %f20.i, %alpha
  %z21.i = fmul fast double %f21.i, %alpha
  %z30.i = fmul fast double %f30.i, %alpha
  %z31.i = fmul fast double %f31.i, %alpha
  br label %mk_4x2.exit

epi_bnz.i:                                        ; preds = %epi.i
  %o00.i = load double, ptr %pC42, align 8
  %o01.i = load double, ptr %pC0_1.i, align 8
  %o10.i = load double, ptr %pC1.i, align 8
  %o11.i = load double, ptr %pC1_1.i, align 8
  %o20.i = load double, ptr %pC2.i, align 8
  %o21.i = load double, ptr %pC2_1.i, align 8
  %o30.i = load double, ptr %pC3.i, align 8
  %o31.i = load double, ptr %pC3_1.i, align 8
  %bo00.i = fmul fast double %o00.i, %beta_eff
  %bo01.i = fmul fast double %o01.i, %beta_eff
  %bo10.i = fmul fast double %o10.i, %beta_eff
  %bo11.i = fmul fast double %o11.i, %beta_eff
  %bo20.i = fmul fast double %o20.i, %beta_eff
  %bo21.i = fmul fast double %o21.i, %beta_eff
  %bo30.i = fmul fast double %o30.i, %beta_eff
  %bo31.i = fmul fast double %o31.i, %beta_eff
  %r00.i = tail call fast double @llvm.fma.f64(double %alpha, double %f00.i, double %bo00.i)
  %r01.i = tail call fast double @llvm.fma.f64(double %alpha, double %f01.i, double %bo01.i)
  %r10.i = tail call fast double @llvm.fma.f64(double %alpha, double %f10.i, double %bo10.i)
  %r11.i = tail call fast double @llvm.fma.f64(double %alpha, double %f11.i, double %bo11.i)
  %r20.i = tail call fast double @llvm.fma.f64(double %alpha, double %f20.i, double %bo20.i)
  %r21.i = tail call fast double @llvm.fma.f64(double %alpha, double %f21.i, double %bo21.i)
  %r30.i = tail call fast double @llvm.fma.f64(double %alpha, double %f30.i, double %bo30.i)
  %r31.i = tail call fast double @llvm.fma.f64(double %alpha, double %f31.i, double %bo31.i)
  br label %mk_4x2.exit

mk_4x2.exit:                                      ; preds = %epi_b0.i, %epi_bnz.i
  %storemerge7.i = phi double [ %r00.i, %epi_bnz.i ], [ %z00.i, %epi_b0.i ]
  %storemerge6.i = phi double [ %r01.i, %epi_bnz.i ], [ %z01.i, %epi_b0.i ]
  %storemerge5.i = phi double [ %r10.i, %epi_bnz.i ], [ %z10.i, %epi_b0.i ]
  %storemerge4.i = phi double [ %r11.i, %epi_bnz.i ], [ %z11.i, %epi_b0.i ]
  %storemerge3.i = phi double [ %r20.i, %epi_bnz.i ], [ %z20.i, %epi_b0.i ]
  %storemerge2.i = phi double [ %r21.i, %epi_bnz.i ], [ %z21.i, %epi_b0.i ]
  %storemerge1.i = phi double [ %r30.i, %epi_bnz.i ], [ %z30.i, %epi_b0.i ]
  %storemerge.i = phi double [ %r31.i, %epi_bnz.i ], [ %z31.i, %epi_b0.i ]
  store double %storemerge7.i, ptr %pC42, align 8
  store double %storemerge6.i, ptr %pC0_1.i, align 8
  store double %storemerge5.i, ptr %pC1.i, align 8
  store double %storemerge4.i, ptr %pC1_1.i, align 8
  store double %storemerge3.i, ptr %pC2.i, align 8
  store double %storemerge2.i, ptr %pC2_1.i, align 8
  store double %storemerge1.i, ptr %pC3.i, align 8
  store double %storemerge.i, ptr %pC3_1.i, align 8
  %j42_next = add nuw nsw i64 %j42, 2
  %j42_next2 = add nuw nsw i64 %j42, 4
  %j42_more.not = icmp sgt i64 %j42_next2, %jc_end
  br i1 %j42_more.not, label %j41_check, label %j42_loop

j41_check:                                        ; preds = %mk_4x2.exit, %i4_jt_loop
  %j_after_42 = phi i64 [ %j_after_46, %i4_jt_loop ], [ %j42_next, %mk_4x2.exit ]
  %j41_enter = icmp slt i64 %j_after_42, %jc_end
  br i1 %j41_enter, label %j41_body, label %i4_jt_latch

j41_body:                                         ; preds = %j41_check
  %pB41 = getelementptr inbounds double, ptr %pB_kc, i64 %j_after_42
  %pC41 = getelementptr inbounds double, ptr %pC4_row, i64 %j_after_42
  %pA1.i1 = getelementptr inbounds double, ptr %gep, i64 %nk64
  %pA2.i3 = getelementptr inbounds double, ptr %gep, i64 %ldA2.i
  %pA3.i4 = getelementptr inbounds double, ptr %pA2.i3, i64 %nk64
  %a0_0.i5 = load double, ptr %gep, align 8
  %a1_0.i6 = load double, ptr %pA1.i1, align 8
  %a2_0.i7 = load double, ptr %pA2.i3, align 8
  %a3_0.i8 = load double, ptr %pA3.i4, align 8
  %b0_0.i9 = load double, ptr %pB41, align 8
  %m00.i10 = fmul fast double %b0_0.i9, %a0_0.i5
  %m10.i11 = fmul fast double %b0_0.i9, %a1_0.i6
  %m20.i12 = fmul fast double %b0_0.i9, %a2_0.i7
  %m30.i13 = fmul fast double %b0_0.i9, %a3_0.i8
  br i1 %has_more.i, label %k_loop.i46.preheader, label %epi.i15

k_loop.i46.preheader:                             ; preds = %j41_body
  br i1 %12, label %epi.i15.loopexit.unr-lcssa, label %k_loop.i46

k_loop.i46:                                       ; preds = %k_loop.i46.preheader, %k_loop.i46
  %k.i47 = phi i64 [ %k_next.i67.3, %k_loop.i46 ], [ 1, %k_loop.i46.preheader ]
  %pB.pn.i48 = phi ptr [ %pB_k.i53.3, %k_loop.i46 ], [ %pB41, %k_loop.i46.preheader ]
  %c00.i49 = phi double [ %n00.i63.3, %k_loop.i46 ], [ %m00.i10, %k_loop.i46.preheader ]
  %c10.i50 = phi double [ %n10.i64.3, %k_loop.i46 ], [ %m10.i11, %k_loop.i46.preheader ]
  %c20.i51 = phi double [ %n20.i65.3, %k_loop.i46 ], [ %m20.i12, %k_loop.i46.preheader ]
  %c30.i52 = phi double [ %n30.i66.3, %k_loop.i46 ], [ %m30.i13, %k_loop.i46.preheader ]
  %niter313 = phi i64 [ %niter313.next.3, %k_loop.i46 ], [ 0, %k_loop.i46.preheader ]
  %pB_k.i53 = getelementptr inbounds double, ptr %pB.pn.i48, i64 %nj64
  %pA0_k.i54 = getelementptr inbounds double, ptr %gep, i64 %k.i47
  %pA1_k.i55 = getelementptr inbounds double, ptr %pA1.i1, i64 %k.i47
  %pA2_k.i56 = getelementptr inbounds double, ptr %pA2.i3, i64 %k.i47
  %pA3_k.i57 = getelementptr inbounds double, ptr %pA3.i4, i64 %k.i47
  %a0.i58 = load double, ptr %pA0_k.i54, align 8
  %a1.i59 = load double, ptr %pA1_k.i55, align 8
  %a2.i60 = load double, ptr %pA2_k.i56, align 8
  %a3.i61 = load double, ptr %pA3_k.i57, align 8
  %b0.i62 = load double, ptr %pB_k.i53, align 8
  %n00.i63 = tail call fast double @llvm.fma.f64(double %a0.i58, double %b0.i62, double %c00.i49)
  %n10.i64 = tail call fast double @llvm.fma.f64(double %a1.i59, double %b0.i62, double %c10.i50)
  %n20.i65 = tail call fast double @llvm.fma.f64(double %a2.i60, double %b0.i62, double %c20.i51)
  %n30.i66 = tail call fast double @llvm.fma.f64(double %a3.i61, double %b0.i62, double %c30.i52)
  %k_next.i67 = add nuw nsw i64 %k.i47, 1
  %pB_k.i53.1 = getelementptr inbounds double, ptr %pB_k.i53, i64 %nj64
  %pA0_k.i54.1 = getelementptr inbounds double, ptr %gep, i64 %k_next.i67
  %pA1_k.i55.1 = getelementptr inbounds double, ptr %pA1.i1, i64 %k_next.i67
  %pA2_k.i56.1 = getelementptr inbounds double, ptr %pA2.i3, i64 %k_next.i67
  %pA3_k.i57.1 = getelementptr inbounds double, ptr %pA3.i4, i64 %k_next.i67
  %a0.i58.1 = load double, ptr %pA0_k.i54.1, align 8
  %a1.i59.1 = load double, ptr %pA1_k.i55.1, align 8
  %a2.i60.1 = load double, ptr %pA2_k.i56.1, align 8
  %a3.i61.1 = load double, ptr %pA3_k.i57.1, align 8
  %b0.i62.1 = load double, ptr %pB_k.i53.1, align 8
  %n00.i63.1 = tail call fast double @llvm.fma.f64(double %a0.i58.1, double %b0.i62.1, double %n00.i63)
  %n10.i64.1 = tail call fast double @llvm.fma.f64(double %a1.i59.1, double %b0.i62.1, double %n10.i64)
  %n20.i65.1 = tail call fast double @llvm.fma.f64(double %a2.i60.1, double %b0.i62.1, double %n20.i65)
  %n30.i66.1 = tail call fast double @llvm.fma.f64(double %a3.i61.1, double %b0.i62.1, double %n30.i66)
  %k_next.i67.1 = add nuw nsw i64 %k.i47, 2
  %pB_k.i53.2 = getelementptr inbounds double, ptr %pB_k.i53.1, i64 %nj64
  %pA0_k.i54.2 = getelementptr inbounds double, ptr %gep, i64 %k_next.i67.1
  %pA1_k.i55.2 = getelementptr inbounds double, ptr %pA1.i1, i64 %k_next.i67.1
  %pA2_k.i56.2 = getelementptr inbounds double, ptr %pA2.i3, i64 %k_next.i67.1
  %pA3_k.i57.2 = getelementptr inbounds double, ptr %pA3.i4, i64 %k_next.i67.1
  %a0.i58.2 = load double, ptr %pA0_k.i54.2, align 8
  %a1.i59.2 = load double, ptr %pA1_k.i55.2, align 8
  %a2.i60.2 = load double, ptr %pA2_k.i56.2, align 8
  %a3.i61.2 = load double, ptr %pA3_k.i57.2, align 8
  %b0.i62.2 = load double, ptr %pB_k.i53.2, align 8
  %n00.i63.2 = tail call fast double @llvm.fma.f64(double %a0.i58.2, double %b0.i62.2, double %n00.i63.1)
  %n10.i64.2 = tail call fast double @llvm.fma.f64(double %a1.i59.2, double %b0.i62.2, double %n10.i64.1)
  %n20.i65.2 = tail call fast double @llvm.fma.f64(double %a2.i60.2, double %b0.i62.2, double %n20.i65.1)
  %n30.i66.2 = tail call fast double @llvm.fma.f64(double %a3.i61.2, double %b0.i62.2, double %n30.i66.1)
  %k_next.i67.2 = add nuw nsw i64 %k.i47, 3
  %pB_k.i53.3 = getelementptr inbounds double, ptr %pB_k.i53.2, i64 %nj64
  %pA0_k.i54.3 = getelementptr inbounds double, ptr %gep, i64 %k_next.i67.2
  %pA1_k.i55.3 = getelementptr inbounds double, ptr %pA1.i1, i64 %k_next.i67.2
  %pA2_k.i56.3 = getelementptr inbounds double, ptr %pA2.i3, i64 %k_next.i67.2
  %pA3_k.i57.3 = getelementptr inbounds double, ptr %pA3.i4, i64 %k_next.i67.2
  %a0.i58.3 = load double, ptr %pA0_k.i54.3, align 8
  %a1.i59.3 = load double, ptr %pA1_k.i55.3, align 8
  %a2.i60.3 = load double, ptr %pA2_k.i56.3, align 8
  %a3.i61.3 = load double, ptr %pA3_k.i57.3, align 8
  %b0.i62.3 = load double, ptr %pB_k.i53.3, align 8
  %n00.i63.3 = tail call fast double @llvm.fma.f64(double %a0.i58.3, double %b0.i62.3, double %n00.i63.2)
  %n10.i64.3 = tail call fast double @llvm.fma.f64(double %a1.i59.3, double %b0.i62.3, double %n10.i64.2)
  %n20.i65.3 = tail call fast double @llvm.fma.f64(double %a2.i60.3, double %b0.i62.3, double %n20.i65.2)
  %n30.i66.3 = tail call fast double @llvm.fma.f64(double %a3.i61.3, double %b0.i62.3, double %n30.i66.2)
  %k_next.i67.3 = add nuw nsw i64 %k.i47, 4
  %niter313.next.3 = add i64 %niter313, 4
  %niter313.ncmp.3.not = icmp eq i64 %niter313.next.3, %unroll_iter312
  br i1 %niter313.ncmp.3.not, label %epi.i15.loopexit.unr-lcssa, label %k_loop.i46, !llvm.loop !10

epi.i15.loopexit.unr-lcssa:                       ; preds = %k_loop.i46, %k_loop.i46.preheader
  %n00.i63.lcssa.ph = phi double [ undef, %k_loop.i46.preheader ], [ %n00.i63.3, %k_loop.i46 ]
  %n10.i64.lcssa.ph = phi double [ undef, %k_loop.i46.preheader ], [ %n10.i64.3, %k_loop.i46 ]
  %n20.i65.lcssa.ph = phi double [ undef, %k_loop.i46.preheader ], [ %n20.i65.3, %k_loop.i46 ]
  %n30.i66.lcssa.ph = phi double [ undef, %k_loop.i46.preheader ], [ %n30.i66.3, %k_loop.i46 ]
  %k.i47.unr = phi i64 [ 1, %k_loop.i46.preheader ], [ %k_next.i67.3, %k_loop.i46 ]
  %pB.pn.i48.unr = phi ptr [ %pB41, %k_loop.i46.preheader ], [ %pB_k.i53.3, %k_loop.i46 ]
  %c00.i49.unr = phi double [ %m00.i10, %k_loop.i46.preheader ], [ %n00.i63.3, %k_loop.i46 ]
  %c10.i50.unr = phi double [ %m10.i11, %k_loop.i46.preheader ], [ %n10.i64.3, %k_loop.i46 ]
  %c20.i51.unr = phi double [ %m20.i12, %k_loop.i46.preheader ], [ %n20.i65.3, %k_loop.i46 ]
  %c30.i52.unr = phi double [ %m30.i13, %k_loop.i46.preheader ], [ %n30.i66.3, %k_loop.i46 ]
  br i1 %lcmp.mod307.not, label %epi.i15, label %k_loop.i46.epil

k_loop.i46.epil:                                  ; preds = %epi.i15.loopexit.unr-lcssa, %k_loop.i46.epil
  %k.i47.epil = phi i64 [ %k_next.i67.epil, %k_loop.i46.epil ], [ %k.i47.unr, %epi.i15.loopexit.unr-lcssa ]
  %pB.pn.i48.epil = phi ptr [ %pB_k.i53.epil, %k_loop.i46.epil ], [ %pB.pn.i48.unr, %epi.i15.loopexit.unr-lcssa ]
  %c00.i49.epil = phi double [ %n00.i63.epil, %k_loop.i46.epil ], [ %c00.i49.unr, %epi.i15.loopexit.unr-lcssa ]
  %c10.i50.epil = phi double [ %n10.i64.epil, %k_loop.i46.epil ], [ %c10.i50.unr, %epi.i15.loopexit.unr-lcssa ]
  %c20.i51.epil = phi double [ %n20.i65.epil, %k_loop.i46.epil ], [ %c20.i51.unr, %epi.i15.loopexit.unr-lcssa ]
  %c30.i52.epil = phi double [ %n30.i66.epil, %k_loop.i46.epil ], [ %c30.i52.unr, %epi.i15.loopexit.unr-lcssa ]
  %epil.iter306 = phi i64 [ %epil.iter306.next, %k_loop.i46.epil ], [ 0, %epi.i15.loopexit.unr-lcssa ]
  %pB_k.i53.epil = getelementptr inbounds double, ptr %pB.pn.i48.epil, i64 %nj64
  %pA0_k.i54.epil = getelementptr inbounds double, ptr %gep, i64 %k.i47.epil
  %pA1_k.i55.epil = getelementptr inbounds double, ptr %pA1.i1, i64 %k.i47.epil
  %pA2_k.i56.epil = getelementptr inbounds double, ptr %pA2.i3, i64 %k.i47.epil
  %pA3_k.i57.epil = getelementptr inbounds double, ptr %pA3.i4, i64 %k.i47.epil
  %a0.i58.epil = load double, ptr %pA0_k.i54.epil, align 8
  %a1.i59.epil = load double, ptr %pA1_k.i55.epil, align 8
  %a2.i60.epil = load double, ptr %pA2_k.i56.epil, align 8
  %a3.i61.epil = load double, ptr %pA3_k.i57.epil, align 8
  %b0.i62.epil = load double, ptr %pB_k.i53.epil, align 8
  %n00.i63.epil = tail call fast double @llvm.fma.f64(double %a0.i58.epil, double %b0.i62.epil, double %c00.i49.epil)
  %n10.i64.epil = tail call fast double @llvm.fma.f64(double %a1.i59.epil, double %b0.i62.epil, double %c10.i50.epil)
  %n20.i65.epil = tail call fast double @llvm.fma.f64(double %a2.i60.epil, double %b0.i62.epil, double %c20.i51.epil)
  %n30.i66.epil = tail call fast double @llvm.fma.f64(double %a3.i61.epil, double %b0.i62.epil, double %c30.i52.epil)
  %k_next.i67.epil = add nuw nsw i64 %k.i47.epil, 1
  %epil.iter306.next = add nuw nsw i64 %epil.iter306, 1
  %epil.iter306.cmp.not = icmp eq i64 %epil.iter306.next, %xtraiter305
  br i1 %epil.iter306.cmp.not, label %epi.i15, label %k_loop.i46.epil, !llvm.loop !11

epi.i15:                                          ; preds = %k_loop.i46.epil, %epi.i15.loopexit.unr-lcssa, %j41_body
  %f00.i16 = phi double [ %m00.i10, %j41_body ], [ %n00.i63.lcssa.ph, %epi.i15.loopexit.unr-lcssa ], [ %n00.i63.epil, %k_loop.i46.epil ]
  %f10.i17 = phi double [ %m10.i11, %j41_body ], [ %n10.i64.lcssa.ph, %epi.i15.loopexit.unr-lcssa ], [ %n10.i64.epil, %k_loop.i46.epil ]
  %f20.i18 = phi double [ %m20.i12, %j41_body ], [ %n20.i65.lcssa.ph, %epi.i15.loopexit.unr-lcssa ], [ %n20.i65.epil, %k_loop.i46.epil ]
  %f30.i19 = phi double [ %m30.i13, %j41_body ], [ %n30.i66.lcssa.ph, %epi.i15.loopexit.unr-lcssa ], [ %n30.i66.epil, %k_loop.i46.epil ]
  %pC1.i20 = getelementptr inbounds double, ptr %pC41, i64 %nj64
  %pC2.i22 = getelementptr inbounds double, ptr %pC41, i64 %ldB2.i
  %pC3.i23 = getelementptr inbounds double, ptr %pC2.i22, i64 %nj64
  br i1 %is_b0, label %epi_b0.i41, label %epi_bnz.i24

epi_b0.i41:                                       ; preds = %epi.i15
  %z00.i42 = fmul fast double %f00.i16, %alpha
  %z10.i43 = fmul fast double %f10.i17, %alpha
  %z20.i44 = fmul fast double %f20.i18, %alpha
  %z30.i45 = fmul fast double %f30.i19, %alpha
  br label %mk_4x1.exit

epi_bnz.i24:                                      ; preds = %epi.i15
  %o00.i25 = load double, ptr %pC41, align 8
  %o10.i26 = load double, ptr %pC1.i20, align 8
  %o20.i27 = load double, ptr %pC2.i22, align 8
  %o30.i28 = load double, ptr %pC3.i23, align 8
  %bo00.i29 = fmul fast double %o00.i25, %beta_eff
  %bo10.i30 = fmul fast double %o10.i26, %beta_eff
  %bo20.i31 = fmul fast double %o20.i27, %beta_eff
  %bo30.i32 = fmul fast double %o30.i28, %beta_eff
  %r00.i33 = tail call fast double @llvm.fma.f64(double %alpha, double %f00.i16, double %bo00.i29)
  %r10.i34 = tail call fast double @llvm.fma.f64(double %alpha, double %f10.i17, double %bo10.i30)
  %r20.i35 = tail call fast double @llvm.fma.f64(double %alpha, double %f20.i18, double %bo20.i31)
  %r30.i36 = tail call fast double @llvm.fma.f64(double %alpha, double %f30.i19, double %bo30.i32)
  br label %mk_4x1.exit

mk_4x1.exit:                                      ; preds = %epi_b0.i41, %epi_bnz.i24
  %storemerge3.i37 = phi double [ %r00.i33, %epi_bnz.i24 ], [ %z00.i42, %epi_b0.i41 ]
  %storemerge2.i38 = phi double [ %r10.i34, %epi_bnz.i24 ], [ %z10.i43, %epi_b0.i41 ]
  %storemerge1.i39 = phi double [ %r20.i35, %epi_bnz.i24 ], [ %z20.i44, %epi_b0.i41 ]
  %storemerge.i40 = phi double [ %r30.i36, %epi_bnz.i24 ], [ %z30.i45, %epi_b0.i41 ]
  store double %storemerge3.i37, ptr %pC41, align 8
  store double %storemerge2.i38, ptr %pC1.i20, align 8
  store double %storemerge1.i39, ptr %pC2.i22, align 8
  store double %storemerge.i40, ptr %pC3.i23, align 8
  br label %i4_jt_latch

i4_jt_latch:                                      ; preds = %mk_4x1.exit, %j41_check
  %i4_next = add nuw nsw i64 %i4, 4
  %i4_more = icmp slt i64 %i4_next, %i_after_4
  br i1 %i4_more, label %i4_jt_loop, label %i2_check

i2_check:                                         ; preds = %i4_jt_latch, %jtail_check
  br i1 %i2_enter.not, label %i1_check, label %i2_body

i2_body:                                          ; preds = %i2_check
  %pA2_b = getelementptr double, ptr %3, i64 %kc
  br i1 %has_j6, label %j26_loop.preheader, label %j21_check

j26_loop.preheader:                               ; preds = %i2_body
  %pA1.i69 = getelementptr inbounds double, ptr %pA2_b, i64 %nk64
  %has_more.i79 = icmp ugt i64 %klen, 1
  %xtraiter316 = and i64 %5, 3
  %13 = icmp ult i64 %6, 3
  %unroll_iter331 = and i64 %5, -4
  %lcmp.mod318.not = icmp eq i64 %xtraiter316, 0
  br label %j26_loop

j26_loop:                                         ; preds = %j26_loop.preheader, %mk_2x6.exit
  %j26 = phi i64 [ %j26_next, %mk_2x6.exit ], [ %jc, %j26_loop.preheader ]
  %pB26 = getelementptr inbounds double, ptr %pB_kc, i64 %j26
  %pC26 = getelementptr inbounds double, ptr %pC2_row, i64 %j26
  %a0_0.i70 = load double, ptr %pA2_b, align 8
  %a1_0.i71 = load double, ptr %pA1.i69, align 8
  %pB_01.i72 = getelementptr inbounds double, ptr %pB26, i64 1
  %pB_02.i = getelementptr inbounds double, ptr %pB26, i64 2
  %pB_03.i = getelementptr inbounds double, ptr %pB26, i64 3
  %pB_04.i = getelementptr inbounds double, ptr %pB26, i64 4
  %pB_05.i = getelementptr inbounds double, ptr %pB26, i64 5
  %b0_0.i73 = load double, ptr %pB26, align 8
  %b1_0.i74 = load double, ptr %pB_01.i72, align 8
  %b2_0.i = load double, ptr %pB_02.i, align 8
  %b3_0.i = load double, ptr %pB_03.i, align 8
  %b4_0.i = load double, ptr %pB_04.i, align 8
  %b5_0.i = load double, ptr %pB_05.i, align 8
  %m00.i75 = fmul fast double %b0_0.i73, %a0_0.i70
  %m01.i76 = fmul fast double %b1_0.i74, %a0_0.i70
  %m02.i = fmul fast double %b2_0.i, %a0_0.i70
  %m03.i = fmul fast double %b3_0.i, %a0_0.i70
  %m04.i = fmul fast double %b4_0.i, %a0_0.i70
  %m05.i = fmul fast double %b5_0.i, %a0_0.i70
  %m10.i77 = fmul fast double %b0_0.i73, %a1_0.i71
  %m11.i78 = fmul fast double %b1_0.i74, %a1_0.i71
  %m12.i = fmul fast double %b2_0.i, %a1_0.i71
  %m13.i = fmul fast double %b3_0.i, %a1_0.i71
  %m14.i = fmul fast double %b4_0.i, %a1_0.i71
  %m15.i = fmul fast double %b5_0.i, %a1_0.i71
  br i1 %has_more.i79, label %k_loop.i114.preheader, label %epi.i80

k_loop.i114.preheader:                            ; preds = %j26_loop
  br i1 %13, label %epi.i80.loopexit.unr-lcssa, label %k_loop.i114

k_loop.i114:                                      ; preds = %k_loop.i114.preheader, %k_loop.i114
  %k.i115 = phi i64 [ %k_next.i133.3, %k_loop.i114 ], [ 1, %k_loop.i114.preheader ]
  %pB.pn.i116 = phi ptr [ %pB_k.i121.3, %k_loop.i114 ], [ %pB26, %k_loop.i114.preheader ]
  %c00.i117 = phi double [ %n00.i129.3, %k_loop.i114 ], [ %m00.i75, %k_loop.i114.preheader ]
  %c01.i118 = phi double [ %n01.i130.3, %k_loop.i114 ], [ %m01.i76, %k_loop.i114.preheader ]
  %c02.i = phi double [ %n02.i.3, %k_loop.i114 ], [ %m02.i, %k_loop.i114.preheader ]
  %c03.i = phi double [ %n03.i.3, %k_loop.i114 ], [ %m03.i, %k_loop.i114.preheader ]
  %c04.i = phi double [ %n04.i.3, %k_loop.i114 ], [ %m04.i, %k_loop.i114.preheader ]
  %c05.i = phi double [ %n05.i.3, %k_loop.i114 ], [ %m05.i, %k_loop.i114.preheader ]
  %c10.i119 = phi double [ %n10.i131.3, %k_loop.i114 ], [ %m10.i77, %k_loop.i114.preheader ]
  %c11.i120 = phi double [ %n11.i132.3, %k_loop.i114 ], [ %m11.i78, %k_loop.i114.preheader ]
  %c12.i = phi double [ %n12.i.3, %k_loop.i114 ], [ %m12.i, %k_loop.i114.preheader ]
  %c13.i = phi double [ %n13.i.3, %k_loop.i114 ], [ %m13.i, %k_loop.i114.preheader ]
  %c14.i = phi double [ %n14.i.3, %k_loop.i114 ], [ %m14.i, %k_loop.i114.preheader ]
  %c15.i = phi double [ %n15.i.3, %k_loop.i114 ], [ %m15.i, %k_loop.i114.preheader ]
  %niter332 = phi i64 [ %niter332.next.3, %k_loop.i114 ], [ 0, %k_loop.i114.preheader ]
  %pB_k.i121 = getelementptr inbounds double, ptr %pB.pn.i116, i64 %nj64
  %pA0_k.i122 = getelementptr inbounds double, ptr %pA2_b, i64 %k.i115
  %pA1_k.i123 = getelementptr inbounds double, ptr %pA1.i69, i64 %k.i115
  %a0.i124 = load double, ptr %pA0_k.i122, align 8
  %a1.i125 = load double, ptr %pA1_k.i123, align 8
  %pB_k1.i126 = getelementptr inbounds double, ptr %pB_k.i121, i64 1
  %pB_k2.i = getelementptr inbounds double, ptr %pB_k.i121, i64 2
  %pB_k3.i = getelementptr inbounds double, ptr %pB_k.i121, i64 3
  %pB_k4.i = getelementptr inbounds double, ptr %pB_k.i121, i64 4
  %pB_k5.i = getelementptr inbounds double, ptr %pB_k.i121, i64 5
  %b0.i127 = load double, ptr %pB_k.i121, align 8
  %b1.i128 = load double, ptr %pB_k1.i126, align 8
  %b2.i = load double, ptr %pB_k2.i, align 8
  %b3.i = load double, ptr %pB_k3.i, align 8
  %b4.i = load double, ptr %pB_k4.i, align 8
  %b5.i = load double, ptr %pB_k5.i, align 8
  %n00.i129 = tail call fast double @llvm.fma.f64(double %a0.i124, double %b0.i127, double %c00.i117)
  %n01.i130 = tail call fast double @llvm.fma.f64(double %a0.i124, double %b1.i128, double %c01.i118)
  %n02.i = tail call fast double @llvm.fma.f64(double %a0.i124, double %b2.i, double %c02.i)
  %n03.i = tail call fast double @llvm.fma.f64(double %a0.i124, double %b3.i, double %c03.i)
  %n04.i = tail call fast double @llvm.fma.f64(double %a0.i124, double %b4.i, double %c04.i)
  %n05.i = tail call fast double @llvm.fma.f64(double %a0.i124, double %b5.i, double %c05.i)
  %n10.i131 = tail call fast double @llvm.fma.f64(double %a1.i125, double %b0.i127, double %c10.i119)
  %n11.i132 = tail call fast double @llvm.fma.f64(double %a1.i125, double %b1.i128, double %c11.i120)
  %n12.i = tail call fast double @llvm.fma.f64(double %a1.i125, double %b2.i, double %c12.i)
  %n13.i = tail call fast double @llvm.fma.f64(double %a1.i125, double %b3.i, double %c13.i)
  %n14.i = tail call fast double @llvm.fma.f64(double %a1.i125, double %b4.i, double %c14.i)
  %n15.i = tail call fast double @llvm.fma.f64(double %a1.i125, double %b5.i, double %c15.i)
  %k_next.i133 = add nuw nsw i64 %k.i115, 1
  %pB_k.i121.1 = getelementptr inbounds double, ptr %pB_k.i121, i64 %nj64
  %pA0_k.i122.1 = getelementptr inbounds double, ptr %pA2_b, i64 %k_next.i133
  %pA1_k.i123.1 = getelementptr inbounds double, ptr %pA1.i69, i64 %k_next.i133
  %a0.i124.1 = load double, ptr %pA0_k.i122.1, align 8
  %a1.i125.1 = load double, ptr %pA1_k.i123.1, align 8
  %pB_k1.i126.1 = getelementptr inbounds double, ptr %pB_k.i121.1, i64 1
  %pB_k2.i.1 = getelementptr inbounds double, ptr %pB_k.i121.1, i64 2
  %pB_k3.i.1 = getelementptr inbounds double, ptr %pB_k.i121.1, i64 3
  %pB_k4.i.1 = getelementptr inbounds double, ptr %pB_k.i121.1, i64 4
  %pB_k5.i.1 = getelementptr inbounds double, ptr %pB_k.i121.1, i64 5
  %b0.i127.1 = load double, ptr %pB_k.i121.1, align 8
  %b1.i128.1 = load double, ptr %pB_k1.i126.1, align 8
  %b2.i.1 = load double, ptr %pB_k2.i.1, align 8
  %b3.i.1 = load double, ptr %pB_k3.i.1, align 8
  %b4.i.1 = load double, ptr %pB_k4.i.1, align 8
  %b5.i.1 = load double, ptr %pB_k5.i.1, align 8
  %n00.i129.1 = tail call fast double @llvm.fma.f64(double %a0.i124.1, double %b0.i127.1, double %n00.i129)
  %n01.i130.1 = tail call fast double @llvm.fma.f64(double %a0.i124.1, double %b1.i128.1, double %n01.i130)
  %n02.i.1 = tail call fast double @llvm.fma.f64(double %a0.i124.1, double %b2.i.1, double %n02.i)
  %n03.i.1 = tail call fast double @llvm.fma.f64(double %a0.i124.1, double %b3.i.1, double %n03.i)
  %n04.i.1 = tail call fast double @llvm.fma.f64(double %a0.i124.1, double %b4.i.1, double %n04.i)
  %n05.i.1 = tail call fast double @llvm.fma.f64(double %a0.i124.1, double %b5.i.1, double %n05.i)
  %n10.i131.1 = tail call fast double @llvm.fma.f64(double %a1.i125.1, double %b0.i127.1, double %n10.i131)
  %n11.i132.1 = tail call fast double @llvm.fma.f64(double %a1.i125.1, double %b1.i128.1, double %n11.i132)
  %n12.i.1 = tail call fast double @llvm.fma.f64(double %a1.i125.1, double %b2.i.1, double %n12.i)
  %n13.i.1 = tail call fast double @llvm.fma.f64(double %a1.i125.1, double %b3.i.1, double %n13.i)
  %n14.i.1 = tail call fast double @llvm.fma.f64(double %a1.i125.1, double %b4.i.1, double %n14.i)
  %n15.i.1 = tail call fast double @llvm.fma.f64(double %a1.i125.1, double %b5.i.1, double %n15.i)
  %k_next.i133.1 = add nuw nsw i64 %k.i115, 2
  %pB_k.i121.2 = getelementptr inbounds double, ptr %pB_k.i121.1, i64 %nj64
  %pA0_k.i122.2 = getelementptr inbounds double, ptr %pA2_b, i64 %k_next.i133.1
  %pA1_k.i123.2 = getelementptr inbounds double, ptr %pA1.i69, i64 %k_next.i133.1
  %a0.i124.2 = load double, ptr %pA0_k.i122.2, align 8
  %a1.i125.2 = load double, ptr %pA1_k.i123.2, align 8
  %pB_k1.i126.2 = getelementptr inbounds double, ptr %pB_k.i121.2, i64 1
  %pB_k2.i.2 = getelementptr inbounds double, ptr %pB_k.i121.2, i64 2
  %pB_k3.i.2 = getelementptr inbounds double, ptr %pB_k.i121.2, i64 3
  %pB_k4.i.2 = getelementptr inbounds double, ptr %pB_k.i121.2, i64 4
  %pB_k5.i.2 = getelementptr inbounds double, ptr %pB_k.i121.2, i64 5
  %b0.i127.2 = load double, ptr %pB_k.i121.2, align 8
  %b1.i128.2 = load double, ptr %pB_k1.i126.2, align 8
  %b2.i.2 = load double, ptr %pB_k2.i.2, align 8
  %b3.i.2 = load double, ptr %pB_k3.i.2, align 8
  %b4.i.2 = load double, ptr %pB_k4.i.2, align 8
  %b5.i.2 = load double, ptr %pB_k5.i.2, align 8
  %n00.i129.2 = tail call fast double @llvm.fma.f64(double %a0.i124.2, double %b0.i127.2, double %n00.i129.1)
  %n01.i130.2 = tail call fast double @llvm.fma.f64(double %a0.i124.2, double %b1.i128.2, double %n01.i130.1)
  %n02.i.2 = tail call fast double @llvm.fma.f64(double %a0.i124.2, double %b2.i.2, double %n02.i.1)
  %n03.i.2 = tail call fast double @llvm.fma.f64(double %a0.i124.2, double %b3.i.2, double %n03.i.1)
  %n04.i.2 = tail call fast double @llvm.fma.f64(double %a0.i124.2, double %b4.i.2, double %n04.i.1)
  %n05.i.2 = tail call fast double @llvm.fma.f64(double %a0.i124.2, double %b5.i.2, double %n05.i.1)
  %n10.i131.2 = tail call fast double @llvm.fma.f64(double %a1.i125.2, double %b0.i127.2, double %n10.i131.1)
  %n11.i132.2 = tail call fast double @llvm.fma.f64(double %a1.i125.2, double %b1.i128.2, double %n11.i132.1)
  %n12.i.2 = tail call fast double @llvm.fma.f64(double %a1.i125.2, double %b2.i.2, double %n12.i.1)
  %n13.i.2 = tail call fast double @llvm.fma.f64(double %a1.i125.2, double %b3.i.2, double %n13.i.1)
  %n14.i.2 = tail call fast double @llvm.fma.f64(double %a1.i125.2, double %b4.i.2, double %n14.i.1)
  %n15.i.2 = tail call fast double @llvm.fma.f64(double %a1.i125.2, double %b5.i.2, double %n15.i.1)
  %k_next.i133.2 = add nuw nsw i64 %k.i115, 3
  %pB_k.i121.3 = getelementptr inbounds double, ptr %pB_k.i121.2, i64 %nj64
  %pA0_k.i122.3 = getelementptr inbounds double, ptr %pA2_b, i64 %k_next.i133.2
  %pA1_k.i123.3 = getelementptr inbounds double, ptr %pA1.i69, i64 %k_next.i133.2
  %a0.i124.3 = load double, ptr %pA0_k.i122.3, align 8
  %a1.i125.3 = load double, ptr %pA1_k.i123.3, align 8
  %pB_k1.i126.3 = getelementptr inbounds double, ptr %pB_k.i121.3, i64 1
  %pB_k2.i.3 = getelementptr inbounds double, ptr %pB_k.i121.3, i64 2
  %pB_k3.i.3 = getelementptr inbounds double, ptr %pB_k.i121.3, i64 3
  %pB_k4.i.3 = getelementptr inbounds double, ptr %pB_k.i121.3, i64 4
  %pB_k5.i.3 = getelementptr inbounds double, ptr %pB_k.i121.3, i64 5
  %b0.i127.3 = load double, ptr %pB_k.i121.3, align 8
  %b1.i128.3 = load double, ptr %pB_k1.i126.3, align 8
  %b2.i.3 = load double, ptr %pB_k2.i.3, align 8
  %b3.i.3 = load double, ptr %pB_k3.i.3, align 8
  %b4.i.3 = load double, ptr %pB_k4.i.3, align 8
  %b5.i.3 = load double, ptr %pB_k5.i.3, align 8
  %n00.i129.3 = tail call fast double @llvm.fma.f64(double %a0.i124.3, double %b0.i127.3, double %n00.i129.2)
  %n01.i130.3 = tail call fast double @llvm.fma.f64(double %a0.i124.3, double %b1.i128.3, double %n01.i130.2)
  %n02.i.3 = tail call fast double @llvm.fma.f64(double %a0.i124.3, double %b2.i.3, double %n02.i.2)
  %n03.i.3 = tail call fast double @llvm.fma.f64(double %a0.i124.3, double %b3.i.3, double %n03.i.2)
  %n04.i.3 = tail call fast double @llvm.fma.f64(double %a0.i124.3, double %b4.i.3, double %n04.i.2)
  %n05.i.3 = tail call fast double @llvm.fma.f64(double %a0.i124.3, double %b5.i.3, double %n05.i.2)
  %n10.i131.3 = tail call fast double @llvm.fma.f64(double %a1.i125.3, double %b0.i127.3, double %n10.i131.2)
  %n11.i132.3 = tail call fast double @llvm.fma.f64(double %a1.i125.3, double %b1.i128.3, double %n11.i132.2)
  %n12.i.3 = tail call fast double @llvm.fma.f64(double %a1.i125.3, double %b2.i.3, double %n12.i.2)
  %n13.i.3 = tail call fast double @llvm.fma.f64(double %a1.i125.3, double %b3.i.3, double %n13.i.2)
  %n14.i.3 = tail call fast double @llvm.fma.f64(double %a1.i125.3, double %b4.i.3, double %n14.i.2)
  %n15.i.3 = tail call fast double @llvm.fma.f64(double %a1.i125.3, double %b5.i.3, double %n15.i.2)
  %k_next.i133.3 = add nuw nsw i64 %k.i115, 4
  %niter332.next.3 = add i64 %niter332, 4
  %niter332.ncmp.3.not = icmp eq i64 %niter332.next.3, %unroll_iter331
  br i1 %niter332.ncmp.3.not, label %epi.i80.loopexit.unr-lcssa, label %k_loop.i114, !llvm.loop !12

epi.i80.loopexit.unr-lcssa:                       ; preds = %k_loop.i114, %k_loop.i114.preheader
  %n00.i129.lcssa.ph = phi double [ undef, %k_loop.i114.preheader ], [ %n00.i129.3, %k_loop.i114 ]
  %n01.i130.lcssa.ph = phi double [ undef, %k_loop.i114.preheader ], [ %n01.i130.3, %k_loop.i114 ]
  %n02.i.lcssa.ph = phi double [ undef, %k_loop.i114.preheader ], [ %n02.i.3, %k_loop.i114 ]
  %n03.i.lcssa.ph = phi double [ undef, %k_loop.i114.preheader ], [ %n03.i.3, %k_loop.i114 ]
  %n04.i.lcssa.ph = phi double [ undef, %k_loop.i114.preheader ], [ %n04.i.3, %k_loop.i114 ]
  %n05.i.lcssa.ph = phi double [ undef, %k_loop.i114.preheader ], [ %n05.i.3, %k_loop.i114 ]
  %n10.i131.lcssa.ph = phi double [ undef, %k_loop.i114.preheader ], [ %n10.i131.3, %k_loop.i114 ]
  %n11.i132.lcssa.ph = phi double [ undef, %k_loop.i114.preheader ], [ %n11.i132.3, %k_loop.i114 ]
  %n12.i.lcssa.ph = phi double [ undef, %k_loop.i114.preheader ], [ %n12.i.3, %k_loop.i114 ]
  %n13.i.lcssa.ph = phi double [ undef, %k_loop.i114.preheader ], [ %n13.i.3, %k_loop.i114 ]
  %n14.i.lcssa.ph = phi double [ undef, %k_loop.i114.preheader ], [ %n14.i.3, %k_loop.i114 ]
  %n15.i.lcssa.ph = phi double [ undef, %k_loop.i114.preheader ], [ %n15.i.3, %k_loop.i114 ]
  %k.i115.unr = phi i64 [ 1, %k_loop.i114.preheader ], [ %k_next.i133.3, %k_loop.i114 ]
  %pB.pn.i116.unr = phi ptr [ %pB26, %k_loop.i114.preheader ], [ %pB_k.i121.3, %k_loop.i114 ]
  %c00.i117.unr = phi double [ %m00.i75, %k_loop.i114.preheader ], [ %n00.i129.3, %k_loop.i114 ]
  %c01.i118.unr = phi double [ %m01.i76, %k_loop.i114.preheader ], [ %n01.i130.3, %k_loop.i114 ]
  %c02.i.unr = phi double [ %m02.i, %k_loop.i114.preheader ], [ %n02.i.3, %k_loop.i114 ]
  %c03.i.unr = phi double [ %m03.i, %k_loop.i114.preheader ], [ %n03.i.3, %k_loop.i114 ]
  %c04.i.unr = phi double [ %m04.i, %k_loop.i114.preheader ], [ %n04.i.3, %k_loop.i114 ]
  %c05.i.unr = phi double [ %m05.i, %k_loop.i114.preheader ], [ %n05.i.3, %k_loop.i114 ]
  %c10.i119.unr = phi double [ %m10.i77, %k_loop.i114.preheader ], [ %n10.i131.3, %k_loop.i114 ]
  %c11.i120.unr = phi double [ %m11.i78, %k_loop.i114.preheader ], [ %n11.i132.3, %k_loop.i114 ]
  %c12.i.unr = phi double [ %m12.i, %k_loop.i114.preheader ], [ %n12.i.3, %k_loop.i114 ]
  %c13.i.unr = phi double [ %m13.i, %k_loop.i114.preheader ], [ %n13.i.3, %k_loop.i114 ]
  %c14.i.unr = phi double [ %m14.i, %k_loop.i114.preheader ], [ %n14.i.3, %k_loop.i114 ]
  %c15.i.unr = phi double [ %m15.i, %k_loop.i114.preheader ], [ %n15.i.3, %k_loop.i114 ]
  br i1 %lcmp.mod318.not, label %epi.i80, label %k_loop.i114.epil

k_loop.i114.epil:                                 ; preds = %epi.i80.loopexit.unr-lcssa, %k_loop.i114.epil
  %k.i115.epil = phi i64 [ %k_next.i133.epil, %k_loop.i114.epil ], [ %k.i115.unr, %epi.i80.loopexit.unr-lcssa ]
  %pB.pn.i116.epil = phi ptr [ %pB_k.i121.epil, %k_loop.i114.epil ], [ %pB.pn.i116.unr, %epi.i80.loopexit.unr-lcssa ]
  %c00.i117.epil = phi double [ %n00.i129.epil, %k_loop.i114.epil ], [ %c00.i117.unr, %epi.i80.loopexit.unr-lcssa ]
  %c01.i118.epil = phi double [ %n01.i130.epil, %k_loop.i114.epil ], [ %c01.i118.unr, %epi.i80.loopexit.unr-lcssa ]
  %c02.i.epil = phi double [ %n02.i.epil, %k_loop.i114.epil ], [ %c02.i.unr, %epi.i80.loopexit.unr-lcssa ]
  %c03.i.epil = phi double [ %n03.i.epil, %k_loop.i114.epil ], [ %c03.i.unr, %epi.i80.loopexit.unr-lcssa ]
  %c04.i.epil = phi double [ %n04.i.epil, %k_loop.i114.epil ], [ %c04.i.unr, %epi.i80.loopexit.unr-lcssa ]
  %c05.i.epil = phi double [ %n05.i.epil, %k_loop.i114.epil ], [ %c05.i.unr, %epi.i80.loopexit.unr-lcssa ]
  %c10.i119.epil = phi double [ %n10.i131.epil, %k_loop.i114.epil ], [ %c10.i119.unr, %epi.i80.loopexit.unr-lcssa ]
  %c11.i120.epil = phi double [ %n11.i132.epil, %k_loop.i114.epil ], [ %c11.i120.unr, %epi.i80.loopexit.unr-lcssa ]
  %c12.i.epil = phi double [ %n12.i.epil, %k_loop.i114.epil ], [ %c12.i.unr, %epi.i80.loopexit.unr-lcssa ]
  %c13.i.epil = phi double [ %n13.i.epil, %k_loop.i114.epil ], [ %c13.i.unr, %epi.i80.loopexit.unr-lcssa ]
  %c14.i.epil = phi double [ %n14.i.epil, %k_loop.i114.epil ], [ %c14.i.unr, %epi.i80.loopexit.unr-lcssa ]
  %c15.i.epil = phi double [ %n15.i.epil, %k_loop.i114.epil ], [ %c15.i.unr, %epi.i80.loopexit.unr-lcssa ]
  %epil.iter317 = phi i64 [ %epil.iter317.next, %k_loop.i114.epil ], [ 0, %epi.i80.loopexit.unr-lcssa ]
  %pB_k.i121.epil = getelementptr inbounds double, ptr %pB.pn.i116.epil, i64 %nj64
  %pA0_k.i122.epil = getelementptr inbounds double, ptr %pA2_b, i64 %k.i115.epil
  %pA1_k.i123.epil = getelementptr inbounds double, ptr %pA1.i69, i64 %k.i115.epil
  %a0.i124.epil = load double, ptr %pA0_k.i122.epil, align 8
  %a1.i125.epil = load double, ptr %pA1_k.i123.epil, align 8
  %pB_k1.i126.epil = getelementptr inbounds double, ptr %pB_k.i121.epil, i64 1
  %pB_k2.i.epil = getelementptr inbounds double, ptr %pB_k.i121.epil, i64 2
  %pB_k3.i.epil = getelementptr inbounds double, ptr %pB_k.i121.epil, i64 3
  %pB_k4.i.epil = getelementptr inbounds double, ptr %pB_k.i121.epil, i64 4
  %pB_k5.i.epil = getelementptr inbounds double, ptr %pB_k.i121.epil, i64 5
  %b0.i127.epil = load double, ptr %pB_k.i121.epil, align 8
  %b1.i128.epil = load double, ptr %pB_k1.i126.epil, align 8
  %b2.i.epil = load double, ptr %pB_k2.i.epil, align 8
  %b3.i.epil = load double, ptr %pB_k3.i.epil, align 8
  %b4.i.epil = load double, ptr %pB_k4.i.epil, align 8
  %b5.i.epil = load double, ptr %pB_k5.i.epil, align 8
  %n00.i129.epil = tail call fast double @llvm.fma.f64(double %a0.i124.epil, double %b0.i127.epil, double %c00.i117.epil)
  %n01.i130.epil = tail call fast double @llvm.fma.f64(double %a0.i124.epil, double %b1.i128.epil, double %c01.i118.epil)
  %n02.i.epil = tail call fast double @llvm.fma.f64(double %a0.i124.epil, double %b2.i.epil, double %c02.i.epil)
  %n03.i.epil = tail call fast double @llvm.fma.f64(double %a0.i124.epil, double %b3.i.epil, double %c03.i.epil)
  %n04.i.epil = tail call fast double @llvm.fma.f64(double %a0.i124.epil, double %b4.i.epil, double %c04.i.epil)
  %n05.i.epil = tail call fast double @llvm.fma.f64(double %a0.i124.epil, double %b5.i.epil, double %c05.i.epil)
  %n10.i131.epil = tail call fast double @llvm.fma.f64(double %a1.i125.epil, double %b0.i127.epil, double %c10.i119.epil)
  %n11.i132.epil = tail call fast double @llvm.fma.f64(double %a1.i125.epil, double %b1.i128.epil, double %c11.i120.epil)
  %n12.i.epil = tail call fast double @llvm.fma.f64(double %a1.i125.epil, double %b2.i.epil, double %c12.i.epil)
  %n13.i.epil = tail call fast double @llvm.fma.f64(double %a1.i125.epil, double %b3.i.epil, double %c13.i.epil)
  %n14.i.epil = tail call fast double @llvm.fma.f64(double %a1.i125.epil, double %b4.i.epil, double %c14.i.epil)
  %n15.i.epil = tail call fast double @llvm.fma.f64(double %a1.i125.epil, double %b5.i.epil, double %c15.i.epil)
  %k_next.i133.epil = add nuw nsw i64 %k.i115.epil, 1
  %epil.iter317.next = add nuw nsw i64 %epil.iter317, 1
  %epil.iter317.cmp.not = icmp eq i64 %epil.iter317.next, %xtraiter316
  br i1 %epil.iter317.cmp.not, label %epi.i80, label %k_loop.i114.epil, !llvm.loop !13

epi.i80:                                          ; preds = %k_loop.i114.epil, %epi.i80.loopexit.unr-lcssa, %j26_loop
  %f00.i81 = phi double [ %m00.i75, %j26_loop ], [ %n00.i129.lcssa.ph, %epi.i80.loopexit.unr-lcssa ], [ %n00.i129.epil, %k_loop.i114.epil ]
  %f01.i82 = phi double [ %m01.i76, %j26_loop ], [ %n01.i130.lcssa.ph, %epi.i80.loopexit.unr-lcssa ], [ %n01.i130.epil, %k_loop.i114.epil ]
  %f02.i = phi double [ %m02.i, %j26_loop ], [ %n02.i.lcssa.ph, %epi.i80.loopexit.unr-lcssa ], [ %n02.i.epil, %k_loop.i114.epil ]
  %f03.i = phi double [ %m03.i, %j26_loop ], [ %n03.i.lcssa.ph, %epi.i80.loopexit.unr-lcssa ], [ %n03.i.epil, %k_loop.i114.epil ]
  %f04.i = phi double [ %m04.i, %j26_loop ], [ %n04.i.lcssa.ph, %epi.i80.loopexit.unr-lcssa ], [ %n04.i.epil, %k_loop.i114.epil ]
  %f05.i = phi double [ %m05.i, %j26_loop ], [ %n05.i.lcssa.ph, %epi.i80.loopexit.unr-lcssa ], [ %n05.i.epil, %k_loop.i114.epil ]
  %f10.i83 = phi double [ %m10.i77, %j26_loop ], [ %n10.i131.lcssa.ph, %epi.i80.loopexit.unr-lcssa ], [ %n10.i131.epil, %k_loop.i114.epil ]
  %f11.i84 = phi double [ %m11.i78, %j26_loop ], [ %n11.i132.lcssa.ph, %epi.i80.loopexit.unr-lcssa ], [ %n11.i132.epil, %k_loop.i114.epil ]
  %f12.i = phi double [ %m12.i, %j26_loop ], [ %n12.i.lcssa.ph, %epi.i80.loopexit.unr-lcssa ], [ %n12.i.epil, %k_loop.i114.epil ]
  %f13.i = phi double [ %m13.i, %j26_loop ], [ %n13.i.lcssa.ph, %epi.i80.loopexit.unr-lcssa ], [ %n13.i.epil, %k_loop.i114.epil ]
  %f14.i = phi double [ %m14.i, %j26_loop ], [ %n14.i.lcssa.ph, %epi.i80.loopexit.unr-lcssa ], [ %n14.i.epil, %k_loop.i114.epil ]
  %f15.i = phi double [ %m15.i, %j26_loop ], [ %n15.i.lcssa.ph, %epi.i80.loopexit.unr-lcssa ], [ %n15.i.epil, %k_loop.i114.epil ]
  %pC1.i85 = getelementptr inbounds double, ptr %pC26, i64 %nj64
  %pC0_1.i86 = getelementptr inbounds double, ptr %pC26, i64 1
  %pC0_2.i = getelementptr inbounds double, ptr %pC26, i64 2
  %pC0_3.i = getelementptr inbounds double, ptr %pC26, i64 3
  %pC0_4.i = getelementptr inbounds double, ptr %pC26, i64 4
  %pC0_5.i = getelementptr inbounds double, ptr %pC26, i64 5
  %pC1_1.i87 = getelementptr inbounds double, ptr %pC1.i85, i64 1
  %pC1_2.i = getelementptr inbounds double, ptr %pC1.i85, i64 2
  %pC1_3.i = getelementptr inbounds double, ptr %pC1.i85, i64 3
  %pC1_4.i = getelementptr inbounds double, ptr %pC1.i85, i64 4
  %pC1_5.i = getelementptr inbounds double, ptr %pC1.i85, i64 5
  br i1 %is_b0, label %epi_b0.i109, label %epi_bnz.i88

epi_b0.i109:                                      ; preds = %epi.i80
  %z00.i110 = fmul fast double %f00.i81, %alpha
  %z01.i111 = fmul fast double %f01.i82, %alpha
  %z02.i = fmul fast double %f02.i, %alpha
  %z03.i = fmul fast double %f03.i, %alpha
  %z04.i = fmul fast double %f04.i, %alpha
  %z05.i = fmul fast double %f05.i, %alpha
  %z10.i112 = fmul fast double %f10.i83, %alpha
  %z11.i113 = fmul fast double %f11.i84, %alpha
  %z12.i = fmul fast double %f12.i, %alpha
  %z13.i = fmul fast double %f13.i, %alpha
  %z14.i = fmul fast double %f14.i, %alpha
  %z15.i = fmul fast double %f15.i, %alpha
  br label %mk_2x6.exit

epi_bnz.i88:                                      ; preds = %epi.i80
  %o00.i89 = load double, ptr %pC26, align 8
  %o01.i90 = load double, ptr %pC0_1.i86, align 8
  %o02.i = load double, ptr %pC0_2.i, align 8
  %o03.i = load double, ptr %pC0_3.i, align 8
  %o04.i = load double, ptr %pC0_4.i, align 8
  %o05.i = load double, ptr %pC0_5.i, align 8
  %o10.i91 = load double, ptr %pC1.i85, align 8
  %o11.i92 = load double, ptr %pC1_1.i87, align 8
  %o12.i = load double, ptr %pC1_2.i, align 8
  %o13.i = load double, ptr %pC1_3.i, align 8
  %o14.i = load double, ptr %pC1_4.i, align 8
  %o15.i = load double, ptr %pC1_5.i, align 8
  %bo00.i93 = fmul fast double %o00.i89, %beta_eff
  %bo01.i94 = fmul fast double %o01.i90, %beta_eff
  %bo02.i = fmul fast double %o02.i, %beta_eff
  %bo03.i = fmul fast double %o03.i, %beta_eff
  %bo04.i = fmul fast double %o04.i, %beta_eff
  %bo05.i = fmul fast double %o05.i, %beta_eff
  %bo10.i95 = fmul fast double %o10.i91, %beta_eff
  %bo11.i96 = fmul fast double %o11.i92, %beta_eff
  %bo12.i = fmul fast double %o12.i, %beta_eff
  %bo13.i = fmul fast double %o13.i, %beta_eff
  %bo14.i = fmul fast double %o14.i, %beta_eff
  %bo15.i = fmul fast double %o15.i, %beta_eff
  %r00.i97 = tail call fast double @llvm.fma.f64(double %alpha, double %f00.i81, double %bo00.i93)
  %r01.i98 = tail call fast double @llvm.fma.f64(double %alpha, double %f01.i82, double %bo01.i94)
  %r02.i = tail call fast double @llvm.fma.f64(double %alpha, double %f02.i, double %bo02.i)
  %r03.i = tail call fast double @llvm.fma.f64(double %alpha, double %f03.i, double %bo03.i)
  %r04.i = tail call fast double @llvm.fma.f64(double %alpha, double %f04.i, double %bo04.i)
  %r05.i = tail call fast double @llvm.fma.f64(double %alpha, double %f05.i, double %bo05.i)
  %r10.i99 = tail call fast double @llvm.fma.f64(double %alpha, double %f10.i83, double %bo10.i95)
  %r11.i100 = tail call fast double @llvm.fma.f64(double %alpha, double %f11.i84, double %bo11.i96)
  %r12.i = tail call fast double @llvm.fma.f64(double %alpha, double %f12.i, double %bo12.i)
  %r13.i = tail call fast double @llvm.fma.f64(double %alpha, double %f13.i, double %bo13.i)
  %r14.i = tail call fast double @llvm.fma.f64(double %alpha, double %f14.i, double %bo14.i)
  %r15.i = tail call fast double @llvm.fma.f64(double %alpha, double %f15.i, double %bo15.i)
  br label %mk_2x6.exit

mk_2x6.exit:                                      ; preds = %epi_b0.i109, %epi_bnz.i88
  %storemerge11.i = phi double [ %r00.i97, %epi_bnz.i88 ], [ %z00.i110, %epi_b0.i109 ]
  %storemerge10.i = phi double [ %r01.i98, %epi_bnz.i88 ], [ %z01.i111, %epi_b0.i109 ]
  %storemerge9.i = phi double [ %r02.i, %epi_bnz.i88 ], [ %z02.i, %epi_b0.i109 ]
  %storemerge8.i = phi double [ %r03.i, %epi_bnz.i88 ], [ %z03.i, %epi_b0.i109 ]
  %storemerge7.i101 = phi double [ %r04.i, %epi_bnz.i88 ], [ %z04.i, %epi_b0.i109 ]
  %storemerge6.i102 = phi double [ %r05.i, %epi_bnz.i88 ], [ %z05.i, %epi_b0.i109 ]
  %storemerge5.i103 = phi double [ %r10.i99, %epi_bnz.i88 ], [ %z10.i112, %epi_b0.i109 ]
  %storemerge4.i104 = phi double [ %r11.i100, %epi_bnz.i88 ], [ %z11.i113, %epi_b0.i109 ]
  %storemerge3.i105 = phi double [ %r12.i, %epi_bnz.i88 ], [ %z12.i, %epi_b0.i109 ]
  %storemerge2.i106 = phi double [ %r13.i, %epi_bnz.i88 ], [ %z13.i, %epi_b0.i109 ]
  %storemerge1.i107 = phi double [ %r14.i, %epi_bnz.i88 ], [ %z14.i, %epi_b0.i109 ]
  %storemerge.i108 = phi double [ %r15.i, %epi_bnz.i88 ], [ %z15.i, %epi_b0.i109 ]
  store double %storemerge11.i, ptr %pC26, align 8
  store double %storemerge10.i, ptr %pC0_1.i86, align 8
  store double %storemerge9.i, ptr %pC0_2.i, align 8
  store double %storemerge8.i, ptr %pC0_3.i, align 8
  store double %storemerge7.i101, ptr %pC0_4.i, align 8
  store double %storemerge6.i102, ptr %pC0_5.i, align 8
  store double %storemerge5.i103, ptr %pC1.i85, align 8
  store double %storemerge4.i104, ptr %pC1_1.i87, align 8
  store double %storemerge3.i105, ptr %pC1_2.i, align 8
  store double %storemerge2.i106, ptr %pC1_3.i, align 8
  store double %storemerge1.i107, ptr %pC1_4.i, align 8
  store double %storemerge.i108, ptr %pC1_5.i, align 8
  %j26_next = add nuw nsw i64 %j26, 6
  %j26_next6 = add nuw nsw i64 %j26, 12
  %j26_more.not = icmp sgt i64 %j26_next6, %jc_end
  br i1 %j26_more.not, label %j21_check, label %j26_loop

j21_check:                                        ; preds = %mk_2x6.exit, %i2_body
  %j_after_26 = phi i64 [ %jc, %i2_body ], [ %j26_next, %mk_2x6.exit ]
  %j21_enter = icmp slt i64 %j_after_26, %jc_end
  br i1 %j21_enter, label %j21_loop.preheader, label %i1_check

j21_loop.preheader:                               ; preds = %j21_check
  %pA1.i135 = getelementptr inbounds double, ptr %pA2_b, i64 %nk64
  %has_more.i141 = icmp ugt i64 %klen, 1
  %xtraiter335 = and i64 %5, 3
  %14 = icmp ult i64 %6, 3
  %unroll_iter340 = and i64 %5, -4
  %lcmp.mod337.not = icmp eq i64 %xtraiter335, 0
  br label %j21_loop

j21_loop:                                         ; preds = %j21_loop.preheader, %mk_2x1.exit
  %j21 = phi i64 [ %j21_next, %mk_2x1.exit ], [ %j_after_26, %j21_loop.preheader ]
  %pB21 = getelementptr inbounds double, ptr %pB_kc, i64 %j21
  %pC21 = getelementptr inbounds double, ptr %pC2_row, i64 %j21
  %a0_0.i136 = load double, ptr %pA2_b, align 8
  %a1_0.i137 = load double, ptr %pA1.i135, align 8
  %b0_0.i138 = load double, ptr %pB21, align 8
  %m00.i139 = fmul fast double %b0_0.i138, %a0_0.i136
  %m10.i140 = fmul fast double %b0_0.i138, %a1_0.i137
  br i1 %has_more.i141, label %k_loop.i158.preheader, label %epi.i142

k_loop.i158.preheader:                            ; preds = %j21_loop
  br i1 %14, label %epi.i142.loopexit.unr-lcssa, label %k_loop.i158

k_loop.i158:                                      ; preds = %k_loop.i158.preheader, %k_loop.i158
  %k.i159 = phi i64 [ %k_next.i171.3, %k_loop.i158 ], [ 1, %k_loop.i158.preheader ]
  %pB.pn.i160 = phi ptr [ %pB_k.i163.3, %k_loop.i158 ], [ %pB21, %k_loop.i158.preheader ]
  %c00.i161 = phi double [ %n00.i169.3, %k_loop.i158 ], [ %m00.i139, %k_loop.i158.preheader ]
  %c10.i162 = phi double [ %n10.i170.3, %k_loop.i158 ], [ %m10.i140, %k_loop.i158.preheader ]
  %niter341 = phi i64 [ %niter341.next.3, %k_loop.i158 ], [ 0, %k_loop.i158.preheader ]
  %pB_k.i163 = getelementptr inbounds double, ptr %pB.pn.i160, i64 %nj64
  %pA0_k.i164 = getelementptr inbounds double, ptr %pA2_b, i64 %k.i159
  %pA1_k.i165 = getelementptr inbounds double, ptr %pA1.i135, i64 %k.i159
  %a0.i166 = load double, ptr %pA0_k.i164, align 8
  %a1.i167 = load double, ptr %pA1_k.i165, align 8
  %b0.i168 = load double, ptr %pB_k.i163, align 8
  %n00.i169 = tail call fast double @llvm.fma.f64(double %a0.i166, double %b0.i168, double %c00.i161)
  %n10.i170 = tail call fast double @llvm.fma.f64(double %a1.i167, double %b0.i168, double %c10.i162)
  %k_next.i171 = add nuw nsw i64 %k.i159, 1
  %pB_k.i163.1 = getelementptr inbounds double, ptr %pB_k.i163, i64 %nj64
  %pA0_k.i164.1 = getelementptr inbounds double, ptr %pA2_b, i64 %k_next.i171
  %pA1_k.i165.1 = getelementptr inbounds double, ptr %pA1.i135, i64 %k_next.i171
  %a0.i166.1 = load double, ptr %pA0_k.i164.1, align 8
  %a1.i167.1 = load double, ptr %pA1_k.i165.1, align 8
  %b0.i168.1 = load double, ptr %pB_k.i163.1, align 8
  %n00.i169.1 = tail call fast double @llvm.fma.f64(double %a0.i166.1, double %b0.i168.1, double %n00.i169)
  %n10.i170.1 = tail call fast double @llvm.fma.f64(double %a1.i167.1, double %b0.i168.1, double %n10.i170)
  %k_next.i171.1 = add nuw nsw i64 %k.i159, 2
  %pB_k.i163.2 = getelementptr inbounds double, ptr %pB_k.i163.1, i64 %nj64
  %pA0_k.i164.2 = getelementptr inbounds double, ptr %pA2_b, i64 %k_next.i171.1
  %pA1_k.i165.2 = getelementptr inbounds double, ptr %pA1.i135, i64 %k_next.i171.1
  %a0.i166.2 = load double, ptr %pA0_k.i164.2, align 8
  %a1.i167.2 = load double, ptr %pA1_k.i165.2, align 8
  %b0.i168.2 = load double, ptr %pB_k.i163.2, align 8
  %n00.i169.2 = tail call fast double @llvm.fma.f64(double %a0.i166.2, double %b0.i168.2, double %n00.i169.1)
  %n10.i170.2 = tail call fast double @llvm.fma.f64(double %a1.i167.2, double %b0.i168.2, double %n10.i170.1)
  %k_next.i171.2 = add nuw nsw i64 %k.i159, 3
  %pB_k.i163.3 = getelementptr inbounds double, ptr %pB_k.i163.2, i64 %nj64
  %pA0_k.i164.3 = getelementptr inbounds double, ptr %pA2_b, i64 %k_next.i171.2
  %pA1_k.i165.3 = getelementptr inbounds double, ptr %pA1.i135, i64 %k_next.i171.2
  %a0.i166.3 = load double, ptr %pA0_k.i164.3, align 8
  %a1.i167.3 = load double, ptr %pA1_k.i165.3, align 8
  %b0.i168.3 = load double, ptr %pB_k.i163.3, align 8
  %n00.i169.3 = tail call fast double @llvm.fma.f64(double %a0.i166.3, double %b0.i168.3, double %n00.i169.2)
  %n10.i170.3 = tail call fast double @llvm.fma.f64(double %a1.i167.3, double %b0.i168.3, double %n10.i170.2)
  %k_next.i171.3 = add nuw nsw i64 %k.i159, 4
  %niter341.next.3 = add i64 %niter341, 4
  %niter341.ncmp.3.not = icmp eq i64 %niter341.next.3, %unroll_iter340
  br i1 %niter341.ncmp.3.not, label %epi.i142.loopexit.unr-lcssa, label %k_loop.i158, !llvm.loop !14

epi.i142.loopexit.unr-lcssa:                      ; preds = %k_loop.i158, %k_loop.i158.preheader
  %n00.i169.lcssa.ph = phi double [ undef, %k_loop.i158.preheader ], [ %n00.i169.3, %k_loop.i158 ]
  %n10.i170.lcssa.ph = phi double [ undef, %k_loop.i158.preheader ], [ %n10.i170.3, %k_loop.i158 ]
  %k.i159.unr = phi i64 [ 1, %k_loop.i158.preheader ], [ %k_next.i171.3, %k_loop.i158 ]
  %pB.pn.i160.unr = phi ptr [ %pB21, %k_loop.i158.preheader ], [ %pB_k.i163.3, %k_loop.i158 ]
  %c00.i161.unr = phi double [ %m00.i139, %k_loop.i158.preheader ], [ %n00.i169.3, %k_loop.i158 ]
  %c10.i162.unr = phi double [ %m10.i140, %k_loop.i158.preheader ], [ %n10.i170.3, %k_loop.i158 ]
  br i1 %lcmp.mod337.not, label %epi.i142, label %k_loop.i158.epil

k_loop.i158.epil:                                 ; preds = %epi.i142.loopexit.unr-lcssa, %k_loop.i158.epil
  %k.i159.epil = phi i64 [ %k_next.i171.epil, %k_loop.i158.epil ], [ %k.i159.unr, %epi.i142.loopexit.unr-lcssa ]
  %pB.pn.i160.epil = phi ptr [ %pB_k.i163.epil, %k_loop.i158.epil ], [ %pB.pn.i160.unr, %epi.i142.loopexit.unr-lcssa ]
  %c00.i161.epil = phi double [ %n00.i169.epil, %k_loop.i158.epil ], [ %c00.i161.unr, %epi.i142.loopexit.unr-lcssa ]
  %c10.i162.epil = phi double [ %n10.i170.epil, %k_loop.i158.epil ], [ %c10.i162.unr, %epi.i142.loopexit.unr-lcssa ]
  %epil.iter336 = phi i64 [ %epil.iter336.next, %k_loop.i158.epil ], [ 0, %epi.i142.loopexit.unr-lcssa ]
  %pB_k.i163.epil = getelementptr inbounds double, ptr %pB.pn.i160.epil, i64 %nj64
  %pA0_k.i164.epil = getelementptr inbounds double, ptr %pA2_b, i64 %k.i159.epil
  %pA1_k.i165.epil = getelementptr inbounds double, ptr %pA1.i135, i64 %k.i159.epil
  %a0.i166.epil = load double, ptr %pA0_k.i164.epil, align 8
  %a1.i167.epil = load double, ptr %pA1_k.i165.epil, align 8
  %b0.i168.epil = load double, ptr %pB_k.i163.epil, align 8
  %n00.i169.epil = tail call fast double @llvm.fma.f64(double %a0.i166.epil, double %b0.i168.epil, double %c00.i161.epil)
  %n10.i170.epil = tail call fast double @llvm.fma.f64(double %a1.i167.epil, double %b0.i168.epil, double %c10.i162.epil)
  %k_next.i171.epil = add nuw nsw i64 %k.i159.epil, 1
  %epil.iter336.next = add nuw nsw i64 %epil.iter336, 1
  %epil.iter336.cmp.not = icmp eq i64 %epil.iter336.next, %xtraiter335
  br i1 %epil.iter336.cmp.not, label %epi.i142, label %k_loop.i158.epil, !llvm.loop !15

epi.i142:                                         ; preds = %k_loop.i158.epil, %epi.i142.loopexit.unr-lcssa, %j21_loop
  %f00.i143 = phi double [ %m00.i139, %j21_loop ], [ %n00.i169.lcssa.ph, %epi.i142.loopexit.unr-lcssa ], [ %n00.i169.epil, %k_loop.i158.epil ]
  %f10.i144 = phi double [ %m10.i140, %j21_loop ], [ %n10.i170.lcssa.ph, %epi.i142.loopexit.unr-lcssa ], [ %n10.i170.epil, %k_loop.i158.epil ]
  %pC1.i145 = getelementptr inbounds double, ptr %pC21, i64 %nj64
  br i1 %is_b0, label %epi_b0.i155, label %epi_bnz.i146

epi_b0.i155:                                      ; preds = %epi.i142
  %z00.i156 = fmul fast double %f00.i143, %alpha
  %z10.i157 = fmul fast double %f10.i144, %alpha
  br label %mk_2x1.exit

epi_bnz.i146:                                     ; preds = %epi.i142
  %o00.i147 = load double, ptr %pC21, align 8
  %o10.i148 = load double, ptr %pC1.i145, align 8
  %bo00.i149 = fmul fast double %o00.i147, %beta_eff
  %bo10.i150 = fmul fast double %o10.i148, %beta_eff
  %r00.i151 = tail call fast double @llvm.fma.f64(double %alpha, double %f00.i143, double %bo00.i149)
  %r10.i152 = tail call fast double @llvm.fma.f64(double %alpha, double %f10.i144, double %bo10.i150)
  br label %mk_2x1.exit

mk_2x1.exit:                                      ; preds = %epi_b0.i155, %epi_bnz.i146
  %storemerge1.i153 = phi double [ %r00.i151, %epi_bnz.i146 ], [ %z00.i156, %epi_b0.i155 ]
  %storemerge.i154 = phi double [ %r10.i152, %epi_bnz.i146 ], [ %z10.i157, %epi_b0.i155 ]
  store double %storemerge1.i153, ptr %pC21, align 8
  store double %storemerge.i154, ptr %pC1.i145, align 8
  %j21_next = add nuw nsw i64 %j21, 1
  %exitcond.not = icmp eq i64 %j21_next, %smin369
  br i1 %exitcond.not, label %i1_check, label %j21_loop

i1_check:                                         ; preds = %mk_2x1.exit, %j21_check, %i2_check
  %i_after_2 = phi i64 [ %i_after_4, %i2_check ], [ %i2_p2, %j21_check ], [ %i2_p2, %mk_2x1.exit ]
  %i1_enter = icmp slt i64 %i_after_2, %m
  br i1 %i1_enter, label %i1_body, label %kc_latch

i1_body:                                          ; preds = %i1_check
  %i1_mul_nk = mul nuw nsw i64 %i_after_2, %nk64
  %15 = getelementptr double, ptr %A_base, i64 %i1_mul_nk
  %pA1_b = getelementptr double, ptr %15, i64 %kc
  %i1_mul_nj = mul nuw nsw i64 %i_after_2, %nj64
  %pC1_row = getelementptr inbounds double, ptr %C_base, i64 %i1_mul_nj
  br i1 %has_j6, label %j16_loop.preheader, label %j11_check

j16_loop.preheader:                               ; preds = %i1_body
  %has_more.i191 = icmp ugt i64 %klen, 1
  %xtraiter348 = and i64 %5, 3
  %16 = icmp ult i64 %6, 3
  %unroll_iter357 = and i64 %5, -4
  %invariant.gep371 = getelementptr double, ptr %pA1_b, i64 1
  %invariant.gep373 = getelementptr double, ptr %pA1_b, i64 2
  %invariant.gep375 = getelementptr double, ptr %pA1_b, i64 3
  %lcmp.mod350.not = icmp eq i64 %xtraiter348, 0
  br label %j16_loop

j16_loop:                                         ; preds = %j16_loop.preheader, %mk_1x6.exit
  %j16 = phi i64 [ %j16_next, %mk_1x6.exit ], [ %jc, %j16_loop.preheader ]
  %pB16 = getelementptr inbounds double, ptr %pB_kc, i64 %j16
  %pC16 = getelementptr inbounds double, ptr %pC1_row, i64 %j16
  %a0_0.i173 = load double, ptr %pA1_b, align 8
  %pB_01.i174 = getelementptr inbounds double, ptr %pB16, i64 1
  %pB_02.i175 = getelementptr inbounds double, ptr %pB16, i64 2
  %pB_03.i176 = getelementptr inbounds double, ptr %pB16, i64 3
  %pB_04.i177 = getelementptr inbounds double, ptr %pB16, i64 4
  %pB_05.i178 = getelementptr inbounds double, ptr %pB16, i64 5
  %b0_0.i179 = load double, ptr %pB16, align 8
  %b1_0.i180 = load double, ptr %pB_01.i174, align 8
  %b2_0.i181 = load double, ptr %pB_02.i175, align 8
  %b3_0.i182 = load double, ptr %pB_03.i176, align 8
  %b4_0.i183 = load double, ptr %pB_04.i177, align 8
  %b5_0.i184 = load double, ptr %pB_05.i178, align 8
  %m00.i185 = fmul fast double %b0_0.i179, %a0_0.i173
  %m01.i186 = fmul fast double %b1_0.i180, %a0_0.i173
  %m02.i187 = fmul fast double %b2_0.i181, %a0_0.i173
  %m03.i188 = fmul fast double %b3_0.i182, %a0_0.i173
  %m04.i189 = fmul fast double %b4_0.i183, %a0_0.i173
  %m05.i190 = fmul fast double %b5_0.i184, %a0_0.i173
  br i1 %has_more.i191, label %k_loop.i236.preheader, label %epi.i192

k_loop.i236.preheader:                            ; preds = %j16_loop
  br i1 %16, label %epi.i192.loopexit.unr-lcssa, label %k_loop.i236

k_loop.i236:                                      ; preds = %k_loop.i236.preheader, %k_loop.i236
  %k.i237 = phi i64 [ %k_next.i265.3, %k_loop.i236 ], [ 1, %k_loop.i236.preheader ]
  %pB.pn.i238 = phi ptr [ %pB_k.i245.3, %k_loop.i236 ], [ %pB16, %k_loop.i236.preheader ]
  %c00.i239 = phi double [ %n00.i259.3, %k_loop.i236 ], [ %m00.i185, %k_loop.i236.preheader ]
  %c01.i240 = phi double [ %n01.i260.3, %k_loop.i236 ], [ %m01.i186, %k_loop.i236.preheader ]
  %c02.i241 = phi double [ %n02.i261.3, %k_loop.i236 ], [ %m02.i187, %k_loop.i236.preheader ]
  %c03.i242 = phi double [ %n03.i262.3, %k_loop.i236 ], [ %m03.i188, %k_loop.i236.preheader ]
  %c04.i243 = phi double [ %n04.i263.3, %k_loop.i236 ], [ %m04.i189, %k_loop.i236.preheader ]
  %c05.i244 = phi double [ %n05.i264.3, %k_loop.i236 ], [ %m05.i190, %k_loop.i236.preheader ]
  %niter358 = phi i64 [ %niter358.next.3, %k_loop.i236 ], [ 0, %k_loop.i236.preheader ]
  %pB_k.i245 = getelementptr inbounds double, ptr %pB.pn.i238, i64 %nj64
  %pA0_k.i246 = getelementptr inbounds double, ptr %pA1_b, i64 %k.i237
  %a0.i247 = load double, ptr %pA0_k.i246, align 8
  %pB_k1.i248 = getelementptr inbounds double, ptr %pB_k.i245, i64 1
  %pB_k2.i249 = getelementptr inbounds double, ptr %pB_k.i245, i64 2
  %pB_k3.i250 = getelementptr inbounds double, ptr %pB_k.i245, i64 3
  %pB_k4.i251 = getelementptr inbounds double, ptr %pB_k.i245, i64 4
  %pB_k5.i252 = getelementptr inbounds double, ptr %pB_k.i245, i64 5
  %b0.i253 = load double, ptr %pB_k.i245, align 8
  %b1.i254 = load double, ptr %pB_k1.i248, align 8
  %b2.i255 = load double, ptr %pB_k2.i249, align 8
  %b3.i256 = load double, ptr %pB_k3.i250, align 8
  %b4.i257 = load double, ptr %pB_k4.i251, align 8
  %b5.i258 = load double, ptr %pB_k5.i252, align 8
  %n00.i259 = tail call fast double @llvm.fma.f64(double %a0.i247, double %b0.i253, double %c00.i239)
  %n01.i260 = tail call fast double @llvm.fma.f64(double %a0.i247, double %b1.i254, double %c01.i240)
  %n02.i261 = tail call fast double @llvm.fma.f64(double %a0.i247, double %b2.i255, double %c02.i241)
  %n03.i262 = tail call fast double @llvm.fma.f64(double %a0.i247, double %b3.i256, double %c03.i242)
  %n04.i263 = tail call fast double @llvm.fma.f64(double %a0.i247, double %b4.i257, double %c04.i243)
  %n05.i264 = tail call fast double @llvm.fma.f64(double %a0.i247, double %b5.i258, double %c05.i244)
  %pB_k.i245.1 = getelementptr inbounds double, ptr %pB_k.i245, i64 %nj64
  %gep372 = getelementptr double, ptr %invariant.gep371, i64 %k.i237
  %a0.i247.1 = load double, ptr %gep372, align 8
  %pB_k1.i248.1 = getelementptr inbounds double, ptr %pB_k.i245.1, i64 1
  %pB_k2.i249.1 = getelementptr inbounds double, ptr %pB_k.i245.1, i64 2
  %pB_k3.i250.1 = getelementptr inbounds double, ptr %pB_k.i245.1, i64 3
  %pB_k4.i251.1 = getelementptr inbounds double, ptr %pB_k.i245.1, i64 4
  %pB_k5.i252.1 = getelementptr inbounds double, ptr %pB_k.i245.1, i64 5
  %b0.i253.1 = load double, ptr %pB_k.i245.1, align 8
  %b1.i254.1 = load double, ptr %pB_k1.i248.1, align 8
  %b2.i255.1 = load double, ptr %pB_k2.i249.1, align 8
  %b3.i256.1 = load double, ptr %pB_k3.i250.1, align 8
  %b4.i257.1 = load double, ptr %pB_k4.i251.1, align 8
  %b5.i258.1 = load double, ptr %pB_k5.i252.1, align 8
  %n00.i259.1 = tail call fast double @llvm.fma.f64(double %a0.i247.1, double %b0.i253.1, double %n00.i259)
  %n01.i260.1 = tail call fast double @llvm.fma.f64(double %a0.i247.1, double %b1.i254.1, double %n01.i260)
  %n02.i261.1 = tail call fast double @llvm.fma.f64(double %a0.i247.1, double %b2.i255.1, double %n02.i261)
  %n03.i262.1 = tail call fast double @llvm.fma.f64(double %a0.i247.1, double %b3.i256.1, double %n03.i262)
  %n04.i263.1 = tail call fast double @llvm.fma.f64(double %a0.i247.1, double %b4.i257.1, double %n04.i263)
  %n05.i264.1 = tail call fast double @llvm.fma.f64(double %a0.i247.1, double %b5.i258.1, double %n05.i264)
  %pB_k.i245.2 = getelementptr inbounds double, ptr %pB_k.i245.1, i64 %nj64
  %gep374 = getelementptr double, ptr %invariant.gep373, i64 %k.i237
  %a0.i247.2 = load double, ptr %gep374, align 8
  %pB_k1.i248.2 = getelementptr inbounds double, ptr %pB_k.i245.2, i64 1
  %pB_k2.i249.2 = getelementptr inbounds double, ptr %pB_k.i245.2, i64 2
  %pB_k3.i250.2 = getelementptr inbounds double, ptr %pB_k.i245.2, i64 3
  %pB_k4.i251.2 = getelementptr inbounds double, ptr %pB_k.i245.2, i64 4
  %pB_k5.i252.2 = getelementptr inbounds double, ptr %pB_k.i245.2, i64 5
  %b0.i253.2 = load double, ptr %pB_k.i245.2, align 8
  %b1.i254.2 = load double, ptr %pB_k1.i248.2, align 8
  %b2.i255.2 = load double, ptr %pB_k2.i249.2, align 8
  %b3.i256.2 = load double, ptr %pB_k3.i250.2, align 8
  %b4.i257.2 = load double, ptr %pB_k4.i251.2, align 8
  %b5.i258.2 = load double, ptr %pB_k5.i252.2, align 8
  %n00.i259.2 = tail call fast double @llvm.fma.f64(double %a0.i247.2, double %b0.i253.2, double %n00.i259.1)
  %n01.i260.2 = tail call fast double @llvm.fma.f64(double %a0.i247.2, double %b1.i254.2, double %n01.i260.1)
  %n02.i261.2 = tail call fast double @llvm.fma.f64(double %a0.i247.2, double %b2.i255.2, double %n02.i261.1)
  %n03.i262.2 = tail call fast double @llvm.fma.f64(double %a0.i247.2, double %b3.i256.2, double %n03.i262.1)
  %n04.i263.2 = tail call fast double @llvm.fma.f64(double %a0.i247.2, double %b4.i257.2, double %n04.i263.1)
  %n05.i264.2 = tail call fast double @llvm.fma.f64(double %a0.i247.2, double %b5.i258.2, double %n05.i264.1)
  %pB_k.i245.3 = getelementptr inbounds double, ptr %pB_k.i245.2, i64 %nj64
  %gep376 = getelementptr double, ptr %invariant.gep375, i64 %k.i237
  %a0.i247.3 = load double, ptr %gep376, align 8
  %pB_k1.i248.3 = getelementptr inbounds double, ptr %pB_k.i245.3, i64 1
  %pB_k2.i249.3 = getelementptr inbounds double, ptr %pB_k.i245.3, i64 2
  %pB_k3.i250.3 = getelementptr inbounds double, ptr %pB_k.i245.3, i64 3
  %pB_k4.i251.3 = getelementptr inbounds double, ptr %pB_k.i245.3, i64 4
  %pB_k5.i252.3 = getelementptr inbounds double, ptr %pB_k.i245.3, i64 5
  %b0.i253.3 = load double, ptr %pB_k.i245.3, align 8
  %b1.i254.3 = load double, ptr %pB_k1.i248.3, align 8
  %b2.i255.3 = load double, ptr %pB_k2.i249.3, align 8
  %b3.i256.3 = load double, ptr %pB_k3.i250.3, align 8
  %b4.i257.3 = load double, ptr %pB_k4.i251.3, align 8
  %b5.i258.3 = load double, ptr %pB_k5.i252.3, align 8
  %n00.i259.3 = tail call fast double @llvm.fma.f64(double %a0.i247.3, double %b0.i253.3, double %n00.i259.2)
  %n01.i260.3 = tail call fast double @llvm.fma.f64(double %a0.i247.3, double %b1.i254.3, double %n01.i260.2)
  %n02.i261.3 = tail call fast double @llvm.fma.f64(double %a0.i247.3, double %b2.i255.3, double %n02.i261.2)
  %n03.i262.3 = tail call fast double @llvm.fma.f64(double %a0.i247.3, double %b3.i256.3, double %n03.i262.2)
  %n04.i263.3 = tail call fast double @llvm.fma.f64(double %a0.i247.3, double %b4.i257.3, double %n04.i263.2)
  %n05.i264.3 = tail call fast double @llvm.fma.f64(double %a0.i247.3, double %b5.i258.3, double %n05.i264.2)
  %k_next.i265.3 = add nuw nsw i64 %k.i237, 4
  %niter358.next.3 = add i64 %niter358, 4
  %niter358.ncmp.3.not = icmp eq i64 %niter358.next.3, %unroll_iter357
  br i1 %niter358.ncmp.3.not, label %epi.i192.loopexit.unr-lcssa, label %k_loop.i236, !llvm.loop !16

epi.i192.loopexit.unr-lcssa:                      ; preds = %k_loop.i236, %k_loop.i236.preheader
  %n00.i259.lcssa.ph = phi double [ undef, %k_loop.i236.preheader ], [ %n00.i259.3, %k_loop.i236 ]
  %n01.i260.lcssa.ph = phi double [ undef, %k_loop.i236.preheader ], [ %n01.i260.3, %k_loop.i236 ]
  %n02.i261.lcssa.ph = phi double [ undef, %k_loop.i236.preheader ], [ %n02.i261.3, %k_loop.i236 ]
  %n03.i262.lcssa.ph = phi double [ undef, %k_loop.i236.preheader ], [ %n03.i262.3, %k_loop.i236 ]
  %n04.i263.lcssa.ph = phi double [ undef, %k_loop.i236.preheader ], [ %n04.i263.3, %k_loop.i236 ]
  %n05.i264.lcssa.ph = phi double [ undef, %k_loop.i236.preheader ], [ %n05.i264.3, %k_loop.i236 ]
  %k.i237.unr = phi i64 [ 1, %k_loop.i236.preheader ], [ %k_next.i265.3, %k_loop.i236 ]
  %pB.pn.i238.unr = phi ptr [ %pB16, %k_loop.i236.preheader ], [ %pB_k.i245.3, %k_loop.i236 ]
  %c00.i239.unr = phi double [ %m00.i185, %k_loop.i236.preheader ], [ %n00.i259.3, %k_loop.i236 ]
  %c01.i240.unr = phi double [ %m01.i186, %k_loop.i236.preheader ], [ %n01.i260.3, %k_loop.i236 ]
  %c02.i241.unr = phi double [ %m02.i187, %k_loop.i236.preheader ], [ %n02.i261.3, %k_loop.i236 ]
  %c03.i242.unr = phi double [ %m03.i188, %k_loop.i236.preheader ], [ %n03.i262.3, %k_loop.i236 ]
  %c04.i243.unr = phi double [ %m04.i189, %k_loop.i236.preheader ], [ %n04.i263.3, %k_loop.i236 ]
  %c05.i244.unr = phi double [ %m05.i190, %k_loop.i236.preheader ], [ %n05.i264.3, %k_loop.i236 ]
  br i1 %lcmp.mod350.not, label %epi.i192, label %k_loop.i236.epil

k_loop.i236.epil:                                 ; preds = %epi.i192.loopexit.unr-lcssa, %k_loop.i236.epil
  %k.i237.epil = phi i64 [ %k_next.i265.epil, %k_loop.i236.epil ], [ %k.i237.unr, %epi.i192.loopexit.unr-lcssa ]
  %pB.pn.i238.epil = phi ptr [ %pB_k.i245.epil, %k_loop.i236.epil ], [ %pB.pn.i238.unr, %epi.i192.loopexit.unr-lcssa ]
  %c00.i239.epil = phi double [ %n00.i259.epil, %k_loop.i236.epil ], [ %c00.i239.unr, %epi.i192.loopexit.unr-lcssa ]
  %c01.i240.epil = phi double [ %n01.i260.epil, %k_loop.i236.epil ], [ %c01.i240.unr, %epi.i192.loopexit.unr-lcssa ]
  %c02.i241.epil = phi double [ %n02.i261.epil, %k_loop.i236.epil ], [ %c02.i241.unr, %epi.i192.loopexit.unr-lcssa ]
  %c03.i242.epil = phi double [ %n03.i262.epil, %k_loop.i236.epil ], [ %c03.i242.unr, %epi.i192.loopexit.unr-lcssa ]
  %c04.i243.epil = phi double [ %n04.i263.epil, %k_loop.i236.epil ], [ %c04.i243.unr, %epi.i192.loopexit.unr-lcssa ]
  %c05.i244.epil = phi double [ %n05.i264.epil, %k_loop.i236.epil ], [ %c05.i244.unr, %epi.i192.loopexit.unr-lcssa ]
  %epil.iter349 = phi i64 [ %epil.iter349.next, %k_loop.i236.epil ], [ 0, %epi.i192.loopexit.unr-lcssa ]
  %pB_k.i245.epil = getelementptr inbounds double, ptr %pB.pn.i238.epil, i64 %nj64
  %pA0_k.i246.epil = getelementptr inbounds double, ptr %pA1_b, i64 %k.i237.epil
  %a0.i247.epil = load double, ptr %pA0_k.i246.epil, align 8
  %pB_k1.i248.epil = getelementptr inbounds double, ptr %pB_k.i245.epil, i64 1
  %pB_k2.i249.epil = getelementptr inbounds double, ptr %pB_k.i245.epil, i64 2
  %pB_k3.i250.epil = getelementptr inbounds double, ptr %pB_k.i245.epil, i64 3
  %pB_k4.i251.epil = getelementptr inbounds double, ptr %pB_k.i245.epil, i64 4
  %pB_k5.i252.epil = getelementptr inbounds double, ptr %pB_k.i245.epil, i64 5
  %b0.i253.epil = load double, ptr %pB_k.i245.epil, align 8
  %b1.i254.epil = load double, ptr %pB_k1.i248.epil, align 8
  %b2.i255.epil = load double, ptr %pB_k2.i249.epil, align 8
  %b3.i256.epil = load double, ptr %pB_k3.i250.epil, align 8
  %b4.i257.epil = load double, ptr %pB_k4.i251.epil, align 8
  %b5.i258.epil = load double, ptr %pB_k5.i252.epil, align 8
  %n00.i259.epil = tail call fast double @llvm.fma.f64(double %a0.i247.epil, double %b0.i253.epil, double %c00.i239.epil)
  %n01.i260.epil = tail call fast double @llvm.fma.f64(double %a0.i247.epil, double %b1.i254.epil, double %c01.i240.epil)
  %n02.i261.epil = tail call fast double @llvm.fma.f64(double %a0.i247.epil, double %b2.i255.epil, double %c02.i241.epil)
  %n03.i262.epil = tail call fast double @llvm.fma.f64(double %a0.i247.epil, double %b3.i256.epil, double %c03.i242.epil)
  %n04.i263.epil = tail call fast double @llvm.fma.f64(double %a0.i247.epil, double %b4.i257.epil, double %c04.i243.epil)
  %n05.i264.epil = tail call fast double @llvm.fma.f64(double %a0.i247.epil, double %b5.i258.epil, double %c05.i244.epil)
  %k_next.i265.epil = add nuw nsw i64 %k.i237.epil, 1
  %epil.iter349.next = add nuw nsw i64 %epil.iter349, 1
  %epil.iter349.cmp.not = icmp eq i64 %epil.iter349.next, %xtraiter348
  br i1 %epil.iter349.cmp.not, label %epi.i192, label %k_loop.i236.epil, !llvm.loop !17

epi.i192:                                         ; preds = %k_loop.i236.epil, %epi.i192.loopexit.unr-lcssa, %j16_loop
  %f00.i193 = phi double [ %m00.i185, %j16_loop ], [ %n00.i259.lcssa.ph, %epi.i192.loopexit.unr-lcssa ], [ %n00.i259.epil, %k_loop.i236.epil ]
  %f01.i194 = phi double [ %m01.i186, %j16_loop ], [ %n01.i260.lcssa.ph, %epi.i192.loopexit.unr-lcssa ], [ %n01.i260.epil, %k_loop.i236.epil ]
  %f02.i195 = phi double [ %m02.i187, %j16_loop ], [ %n02.i261.lcssa.ph, %epi.i192.loopexit.unr-lcssa ], [ %n02.i261.epil, %k_loop.i236.epil ]
  %f03.i196 = phi double [ %m03.i188, %j16_loop ], [ %n03.i262.lcssa.ph, %epi.i192.loopexit.unr-lcssa ], [ %n03.i262.epil, %k_loop.i236.epil ]
  %f04.i197 = phi double [ %m04.i189, %j16_loop ], [ %n04.i263.lcssa.ph, %epi.i192.loopexit.unr-lcssa ], [ %n04.i263.epil, %k_loop.i236.epil ]
  %f05.i198 = phi double [ %m05.i190, %j16_loop ], [ %n05.i264.lcssa.ph, %epi.i192.loopexit.unr-lcssa ], [ %n05.i264.epil, %k_loop.i236.epil ]
  %pC0_1.i199 = getelementptr inbounds double, ptr %pC16, i64 1
  %pC0_2.i200 = getelementptr inbounds double, ptr %pC16, i64 2
  %pC0_3.i201 = getelementptr inbounds double, ptr %pC16, i64 3
  %pC0_4.i202 = getelementptr inbounds double, ptr %pC16, i64 4
  %pC0_5.i203 = getelementptr inbounds double, ptr %pC16, i64 5
  br i1 %is_b0, label %epi_b0.i229, label %epi_bnz.i204

epi_b0.i229:                                      ; preds = %epi.i192
  %z00.i230 = fmul fast double %f00.i193, %alpha
  %z01.i231 = fmul fast double %f01.i194, %alpha
  %z02.i232 = fmul fast double %f02.i195, %alpha
  %z03.i233 = fmul fast double %f03.i196, %alpha
  %z04.i234 = fmul fast double %f04.i197, %alpha
  %z05.i235 = fmul fast double %f05.i198, %alpha
  br label %mk_1x6.exit

epi_bnz.i204:                                     ; preds = %epi.i192
  %o00.i205 = load double, ptr %pC16, align 8
  %o01.i206 = load double, ptr %pC0_1.i199, align 8
  %o02.i207 = load double, ptr %pC0_2.i200, align 8
  %o03.i208 = load double, ptr %pC0_3.i201, align 8
  %o04.i209 = load double, ptr %pC0_4.i202, align 8
  %o05.i210 = load double, ptr %pC0_5.i203, align 8
  %bo00.i211 = fmul fast double %o00.i205, %beta_eff
  %bo01.i212 = fmul fast double %o01.i206, %beta_eff
  %bo02.i213 = fmul fast double %o02.i207, %beta_eff
  %bo03.i214 = fmul fast double %o03.i208, %beta_eff
  %bo04.i215 = fmul fast double %o04.i209, %beta_eff
  %bo05.i216 = fmul fast double %o05.i210, %beta_eff
  %r00.i217 = tail call fast double @llvm.fma.f64(double %alpha, double %f00.i193, double %bo00.i211)
  %r01.i218 = tail call fast double @llvm.fma.f64(double %alpha, double %f01.i194, double %bo01.i212)
  %r02.i219 = tail call fast double @llvm.fma.f64(double %alpha, double %f02.i195, double %bo02.i213)
  %r03.i220 = tail call fast double @llvm.fma.f64(double %alpha, double %f03.i196, double %bo03.i214)
  %r04.i221 = tail call fast double @llvm.fma.f64(double %alpha, double %f04.i197, double %bo04.i215)
  %r05.i222 = tail call fast double @llvm.fma.f64(double %alpha, double %f05.i198, double %bo05.i216)
  br label %mk_1x6.exit

mk_1x6.exit:                                      ; preds = %epi_b0.i229, %epi_bnz.i204
  %storemerge5.i223 = phi double [ %r00.i217, %epi_bnz.i204 ], [ %z00.i230, %epi_b0.i229 ]
  %storemerge4.i224 = phi double [ %r01.i218, %epi_bnz.i204 ], [ %z01.i231, %epi_b0.i229 ]
  %storemerge3.i225 = phi double [ %r02.i219, %epi_bnz.i204 ], [ %z02.i232, %epi_b0.i229 ]
  %storemerge2.i226 = phi double [ %r03.i220, %epi_bnz.i204 ], [ %z03.i233, %epi_b0.i229 ]
  %storemerge1.i227 = phi double [ %r04.i221, %epi_bnz.i204 ], [ %z04.i234, %epi_b0.i229 ]
  %storemerge.i228 = phi double [ %r05.i222, %epi_bnz.i204 ], [ %z05.i235, %epi_b0.i229 ]
  store double %storemerge5.i223, ptr %pC16, align 8
  store double %storemerge4.i224, ptr %pC0_1.i199, align 8
  store double %storemerge3.i225, ptr %pC0_2.i200, align 8
  store double %storemerge2.i226, ptr %pC0_3.i201, align 8
  store double %storemerge1.i227, ptr %pC0_4.i202, align 8
  store double %storemerge.i228, ptr %pC0_5.i203, align 8
  %j16_next = add nuw nsw i64 %j16, 6
  %j16_next6 = add nuw nsw i64 %j16, 12
  %j16_more.not = icmp sgt i64 %j16_next6, %jc_end
  br i1 %j16_more.not, label %j11_check, label %j16_loop

j11_check:                                        ; preds = %mk_1x6.exit, %i1_body
  %j_after_16 = phi i64 [ %jc, %i1_body ], [ %j16_next, %mk_1x6.exit ]
  %j11_enter = icmp slt i64 %j_after_16, %jc_end
  br i1 %j11_enter, label %j11_loop.preheader, label %kc_latch

j11_loop.preheader:                               ; preds = %j11_check
  %has_more.i270 = icmp ugt i64 %klen, 1
  %xtraiter363 = and i64 %5, 3
  %17 = icmp ult i64 %6, 3
  %unroll_iter367 = and i64 %5, -4
  %invariant.gep377 = getelementptr double, ptr %pA1_b, i64 1
  %invariant.gep379 = getelementptr double, ptr %pA1_b, i64 2
  %invariant.gep381 = getelementptr double, ptr %pA1_b, i64 3
  %lcmp.mod365.not = icmp eq i64 %xtraiter363, 0
  br label %j11_loop

j11_loop:                                         ; preds = %j11_loop.preheader, %mk_1x1.exit
  %j11 = phi i64 [ %j11_next, %mk_1x1.exit ], [ %j_after_16, %j11_loop.preheader ]
  %pB11 = getelementptr inbounds double, ptr %pB_kc, i64 %j11
  %pC11 = getelementptr inbounds double, ptr %pC1_row, i64 %j11
  %a0_0.i267 = load double, ptr %pA1_b, align 8
  %b0_0.i268 = load double, ptr %pB11, align 8
  %m00.i269 = fmul fast double %b0_0.i268, %a0_0.i267
  br i1 %has_more.i270, label %k_loop.i280.preheader, label %epi.i271

k_loop.i280.preheader:                            ; preds = %j11_loop
  br i1 %17, label %epi.i271.loopexit.unr-lcssa, label %k_loop.i280

k_loop.i280:                                      ; preds = %k_loop.i280.preheader, %k_loop.i280
  %k.i281 = phi i64 [ %k_next.i289.3, %k_loop.i280 ], [ 1, %k_loop.i280.preheader ]
  %pB.pn.i282 = phi ptr [ %pB_k.i284.3, %k_loop.i280 ], [ %pB11, %k_loop.i280.preheader ]
  %c00.i283 = phi double [ %n00.i288.3, %k_loop.i280 ], [ %m00.i269, %k_loop.i280.preheader ]
  %niter368 = phi i64 [ %niter368.next.3, %k_loop.i280 ], [ 0, %k_loop.i280.preheader ]
  %pB_k.i284 = getelementptr inbounds double, ptr %pB.pn.i282, i64 %nj64
  %pA0_k.i285 = getelementptr inbounds double, ptr %pA1_b, i64 %k.i281
  %a0.i286 = load double, ptr %pA0_k.i285, align 8
  %b0.i287 = load double, ptr %pB_k.i284, align 8
  %n00.i288 = tail call fast double @llvm.fma.f64(double %a0.i286, double %b0.i287, double %c00.i283)
  %pB_k.i284.1 = getelementptr inbounds double, ptr %pB_k.i284, i64 %nj64
  %gep378 = getelementptr double, ptr %invariant.gep377, i64 %k.i281
  %a0.i286.1 = load double, ptr %gep378, align 8
  %b0.i287.1 = load double, ptr %pB_k.i284.1, align 8
  %n00.i288.1 = tail call fast double @llvm.fma.f64(double %a0.i286.1, double %b0.i287.1, double %n00.i288)
  %pB_k.i284.2 = getelementptr inbounds double, ptr %pB_k.i284.1, i64 %nj64
  %gep380 = getelementptr double, ptr %invariant.gep379, i64 %k.i281
  %a0.i286.2 = load double, ptr %gep380, align 8
  %b0.i287.2 = load double, ptr %pB_k.i284.2, align 8
  %n00.i288.2 = tail call fast double @llvm.fma.f64(double %a0.i286.2, double %b0.i287.2, double %n00.i288.1)
  %pB_k.i284.3 = getelementptr inbounds double, ptr %pB_k.i284.2, i64 %nj64
  %gep382 = getelementptr double, ptr %invariant.gep381, i64 %k.i281
  %a0.i286.3 = load double, ptr %gep382, align 8
  %b0.i287.3 = load double, ptr %pB_k.i284.3, align 8
  %n00.i288.3 = tail call fast double @llvm.fma.f64(double %a0.i286.3, double %b0.i287.3, double %n00.i288.2)
  %k_next.i289.3 = add nuw nsw i64 %k.i281, 4
  %niter368.next.3 = add i64 %niter368, 4
  %niter368.ncmp.3.not = icmp eq i64 %niter368.next.3, %unroll_iter367
  br i1 %niter368.ncmp.3.not, label %epi.i271.loopexit.unr-lcssa, label %k_loop.i280, !llvm.loop !18

epi.i271.loopexit.unr-lcssa:                      ; preds = %k_loop.i280, %k_loop.i280.preheader
  %n00.i288.lcssa.ph = phi double [ undef, %k_loop.i280.preheader ], [ %n00.i288.3, %k_loop.i280 ]
  %k.i281.unr = phi i64 [ 1, %k_loop.i280.preheader ], [ %k_next.i289.3, %k_loop.i280 ]
  %pB.pn.i282.unr = phi ptr [ %pB11, %k_loop.i280.preheader ], [ %pB_k.i284.3, %k_loop.i280 ]
  %c00.i283.unr = phi double [ %m00.i269, %k_loop.i280.preheader ], [ %n00.i288.3, %k_loop.i280 ]
  br i1 %lcmp.mod365.not, label %epi.i271, label %k_loop.i280.epil

k_loop.i280.epil:                                 ; preds = %epi.i271.loopexit.unr-lcssa, %k_loop.i280.epil
  %k.i281.epil = phi i64 [ %k_next.i289.epil, %k_loop.i280.epil ], [ %k.i281.unr, %epi.i271.loopexit.unr-lcssa ]
  %pB.pn.i282.epil = phi ptr [ %pB_k.i284.epil, %k_loop.i280.epil ], [ %pB.pn.i282.unr, %epi.i271.loopexit.unr-lcssa ]
  %c00.i283.epil = phi double [ %n00.i288.epil, %k_loop.i280.epil ], [ %c00.i283.unr, %epi.i271.loopexit.unr-lcssa ]
  %epil.iter364 = phi i64 [ %epil.iter364.next, %k_loop.i280.epil ], [ 0, %epi.i271.loopexit.unr-lcssa ]
  %pB_k.i284.epil = getelementptr inbounds double, ptr %pB.pn.i282.epil, i64 %nj64
  %pA0_k.i285.epil = getelementptr inbounds double, ptr %pA1_b, i64 %k.i281.epil
  %a0.i286.epil = load double, ptr %pA0_k.i285.epil, align 8
  %b0.i287.epil = load double, ptr %pB_k.i284.epil, align 8
  %n00.i288.epil = tail call fast double @llvm.fma.f64(double %a0.i286.epil, double %b0.i287.epil, double %c00.i283.epil)
  %k_next.i289.epil = add nuw nsw i64 %k.i281.epil, 1
  %epil.iter364.next = add nuw nsw i64 %epil.iter364, 1
  %epil.iter364.cmp.not = icmp eq i64 %epil.iter364.next, %xtraiter363
  br i1 %epil.iter364.cmp.not, label %epi.i271, label %k_loop.i280.epil, !llvm.loop !19

epi.i271:                                         ; preds = %k_loop.i280.epil, %epi.i271.loopexit.unr-lcssa, %j11_loop
  %f00.i272 = phi double [ %m00.i269, %j11_loop ], [ %n00.i288.lcssa.ph, %epi.i271.loopexit.unr-lcssa ], [ %n00.i288.epil, %k_loop.i280.epil ]
  br i1 %is_b0, label %epi_b0.i278, label %epi_bnz.i273

epi_b0.i278:                                      ; preds = %epi.i271
  %z00.i279 = fmul fast double %f00.i272, %alpha
  br label %mk_1x1.exit

epi_bnz.i273:                                     ; preds = %epi.i271
  %o00.i274 = load double, ptr %pC11, align 8
  %bo00.i275 = fmul fast double %o00.i274, %beta_eff
  %r00.i276 = tail call fast double @llvm.fma.f64(double %alpha, double %f00.i272, double %bo00.i275)
  br label %mk_1x1.exit

mk_1x1.exit:                                      ; preds = %epi_b0.i278, %epi_bnz.i273
  %storemerge.i277 = phi double [ %r00.i276, %epi_bnz.i273 ], [ %z00.i279, %epi_b0.i278 ]
  store double %storemerge.i277, ptr %pC11, align 8
  %j11_next = add nuw nsw i64 %j11, 1
  %exitcond370.not = icmp eq i64 %j11_next, %smin369
  br i1 %exitcond370.not, label %kc_latch, label %j11_loop

kc_latch:                                         ; preds = %mk_1x1.exit, %j11_check, %i1_check
  %indvars.iv.next = add i64 %indvars.iv, 64
  %indvars.iv.next292 = add i64 %indvars.iv291, -64
  %indvar.next = add i64 %indvar, 1
  br i1 %kc_lt, label %kc_loop, label %jc_latch

jc_latch:                                         ; preds = %kc_latch
  %jc_lt = icmp slt i64 %jc_p54, %n
  %indvars.iv.next343 = add i64 %indvars.iv342, 54
  br i1 %jc_lt, label %jc_loop, label %done

done:                                             ; preds = %jc_latch
  ret void
}

; Function Attrs: nounwind uwtable
define void @kernel_gemm(i32 noundef signext %ni, i32 noundef signext %nj, i32 noundef signext %nk, double noundef %alpha, double noundef %beta, ptr noalias nocapture noundef %C, ptr noalias nocapture noundef readonly %A, ptr noalias nocapture noundef readonly %B) local_unnamed_addr #2 {
entry:
  %work = alloca [2744 x double], align 64
  %ni_le0 = icmp slt i32 %ni, 1
  %nj_le0 = icmp slt i32 %nj, 1
  %empty = or i1 %ni_le0, %nj_le0
  br i1 %empty, label %ret, label %check_scale

check_scale:                                      ; preds = %entry
  %ni64 = zext nneg i32 %ni to i64
  %nj64 = zext nneg i32 %nj to i64
  %nk64 = sext i32 %nk to i64
  %nk_le0 = icmp slt i32 %nk, 1
  %a_eq0 = fcmp oeq double %alpha, 0.000000e+00
  %only_scale = or i1 %nk_le0, %a_eq0
  br i1 %only_scale, label %scale_check, label %prep

scale_check:                                      ; preds = %check_scale
  %total = mul nuw nsw i64 %nj64, %ni64
  %b_eq0_s = fcmp oeq double %beta, 0.000000e+00
  br i1 %b_eq0_s, label %zero_loop.preheader, label %scale_loop

zero_loop.preheader:                              ; preds = %scale_check
  %0 = shl i64 %total, 3
  tail call void @llvm.memset.p0.i64(ptr align 8 %C, i8 0, i64 %0, i1 false)
  br label %ret

scale_loop:                                       ; preds = %scale_check, %scale_loop
  %si = phi i64 [ %si_next, %scale_loop ], [ 0, %scale_check ]
  %sp = getelementptr inbounds double, ptr %C, i64 %si
  %sv = load double, ptr %sp, align 8
  %sm = fmul fast double %sv, %beta
  store double %sm, ptr %sp, align 8
  %si_next = add nuw nsw i64 %si, 1
  %exitcond.not = icmp eq i64 %si_next, %total
  br i1 %exitcond.not, label %ret, label %scale_loop

prep:                                             ; preds = %check_scale
  store double %alpha, ptr %work, align 64
  %ge_i8 = icmp ugt i32 %ni, 7
  %ge_j12 = icmp ugt i32 %nj, 11
  %ge_k48 = icmp ugt i32 %nk, 47
  %ge_ij = and i1 %ge_i8, %ge_j12
  %use_w = and i1 %ge_ij, %ge_k48
  br i1 %use_w, label %wino_entry, label %fallback_all

fallback_all:                                     ; preds = %prep
  call fastcc void @gemm_rect(i64 0, i64 %ni64, i64 0, i64 %nj64, i64 0, i64 %nk64, double %alpha, double %beta, i64 %nj64, i64 %nk64, ptr %C, ptr %A, ptr %B, ptr nonnull %work)
  br label %ret

wino_entry:                                       ; preds = %prep
  %sA = shl nuw nsw i64 %nk64, 3
  %sB = shl nuw nsw i64 %nj64, 3
  %n_i4_w = lshr i64 %ni64, 3
  %m2_w = shl nuw nsw i64 %n_i4_w, 2
  %n_j6_tot1 = udiv i32 %nj, 12
  %n_j6_tot.zext = zext nneg i32 %n_j6_tot1 to i64
  %1 = urem i64 %nk64, 48
  %nk_w = sub nuw nsw i64 %nk64, %1
  %m2_sA = mul nuw nsw i64 %sA, %m2_w
  %sB_24 = mul nuw nsw i64 %nj64, 192
  %m2_sB = mul nuw nsw i64 %m2_w, %sB
  %n2_bytes = mul nuw nsw i64 %n_j6_tot.zext, 48
  %pp1 = getelementptr inbounds i64, ptr %work, i64 1
  %pp2 = getelementptr inbounds i64, ptr %work, i64 2
  %pp3 = getelementptr inbounds i64, ptr %work, i64 3
  %pp4 = getelementptr inbounds i64, ptr %work, i64 4
  %pp5 = getelementptr inbounds i64, ptr %work, i64 5
  %pp6 = getelementptr inbounds i64, ptr %work, i64 6
  store i64 %m2_sA, ptr %pp3, align 8
  store i64 %sB_24, ptr %pp4, align 32
  store i64 %m2_sB, ptr %pp5, align 8
  store i64 %n2_bytes, ptr %pp6, align 16
  %pp7 = getelementptr inbounds i64, ptr %work, i64 7
  store i64 -4608, ptr %pp7, align 8
  %work_j4 = getelementptr inbounds i8, ptr %work, i64 1792
  br label %kc_w_loop

kc_w_loop:                                        ; preds = %kc_w_latch, %wino_entry
  %kc_w = phi i64 [ 0, %wino_entry ], [ %kc_w_next, %kc_w_latch ]
  %is_kc0 = icmp eq i64 %kc_w, 0
  %beta_w = select i1 %is_kc0, double %beta, double 1.000000e+00
  %is_b0_w = fcmp oeq double %beta_w, 0.000000e+00
  %is_b0_w64 = zext i1 %is_b0_w to i64
  store double %beta_w, ptr %pp1, align 8
  store i64 %is_b0_w64, ptr %pp2, align 16
  %pA_kw = getelementptr inbounds double, ptr %A, i64 %kc_w
  %kc_mul_nj = mul nuw nsw i64 %kc_w, %nj64
  %pB_kw_base = getelementptr inbounds double, ptr %B, i64 %kc_mul_nj
  br i1 %is_b0_w, label %jb_loop.us, label %jb_loop

jb_loop.us:                                       ; preds = %kc_w_loop, %jb_loop.us
  %jb.us = phi i64 [ %jb_next.us, %jb_loop.us ], [ 0, %kc_w_loop ]
  %rem_j.us = sub nuw nsw i64 %n_j6_tot.zext, %jb.us
  %nb.us = tail call i64 @llvm.smin.i64(i64 %rem_j.us, i64 4)
  %jb_off.us = mul nuw nsw i64 %jb.us, 6
  %pB_kw.us = getelementptr inbounds double, ptr %pB_kw_base, i64 %jb_off.us
  %pC_kw.us = getelementptr inbounds double, ptr %C, i64 %jb_off.us
  call fastcc void @winograd_k48_b0(i64 %n_i4_w, i64 %nb.us, ptr %pA_kw, i64 %sA, ptr %pB_kw.us, i64 %sB, ptr %pC_kw.us, ptr nonnull %work)
  %jb_next.us = add nuw nsw i64 %nb.us, %jb.us
  %jb_more.us = icmp slt i64 %jb_next.us, %n_j6_tot.zext
  br i1 %jb_more.us, label %jb_loop.us, label %kc_w_latch

jb_loop:                                          ; preds = %kc_w_loop, %jb_latch
  %jb = phi i64 [ %jb_next, %jb_latch ], [ 0, %kc_w_loop ]
  %rem_j = sub nuw nsw i64 %n_j6_tot.zext, %jb
  %nb = tail call i64 @llvm.smin.i64(i64 %rem_j, i64 4)
  %jb_off = mul nuw nsw i64 %jb, 6
  %pB_kw = getelementptr inbounds double, ptr %pB_kw_base, i64 %jb_off
  %pC_kw = getelementptr inbounds double, ptr %C, i64 %jb_off
  %lt4 = icmp slt i64 %rem_j, 4
  br i1 %lt4, label %jb_bnz_gen, label %jb_bnz_j4

jb_bnz_j4:                                        ; preds = %jb_loop
  call fastcc void @winograd_k48_bnz_j4(i64 %n_i4_w, i64 %nb, ptr %pA_kw, i64 %sA, ptr %pB_kw, i64 %sB, ptr %pC_kw, ptr nonnull %work_j4)
  br label %jb_latch

jb_bnz_gen:                                       ; preds = %jb_loop
  call fastcc void @winograd_k48_bnz(i64 %n_i4_w, i64 %nb, ptr %pA_kw, i64 %sA, ptr %pB_kw, i64 %sB, ptr %pC_kw, ptr nonnull %work)
  br label %jb_latch

jb_latch:                                         ; preds = %jb_bnz_gen, %jb_bnz_j4
  %jb_next = add nuw nsw i64 %nb, %jb
  %jb_more = icmp slt i64 %jb_next, %n_j6_tot.zext
  br i1 %jb_more, label %jb_loop, label %kc_w_latch

kc_w_latch:                                       ; preds = %jb_latch, %jb_loop.us
  %kc_w_next = add nuw nsw i64 %kc_w, 48
  %kc_w_more = icmp slt i64 %kc_w_next, %nk_w
  br i1 %kc_w_more, label %kc_w_loop, label %ktail_check

ktail_check:                                      ; preds = %kc_w_latch
  %ni_w = and i64 %ni64, 2147483640
  %nj_w = mul nuw nsw i64 %n_j6_tot.zext, 12
  %has_ktail.not = icmp eq i64 %1, 0
  br i1 %has_ktail.not, label %jtail_w_check, label %ktail_body

ktail_body:                                       ; preds = %ktail_check
  call fastcc void @gemm_rect(i64 0, i64 %ni_w, i64 0, i64 %nj_w, i64 %nk_w, i64 %nk64, double %alpha, double 1.000000e+00, i64 %nj64, i64 %nk64, ptr %C, ptr %A, ptr %B, ptr nonnull %work)
  br label %jtail_w_check

jtail_w_check:                                    ; preds = %ktail_body, %ktail_check
  %has_jtail_w = icmp ult i64 %nj_w, %nj64
  br i1 %has_jtail_w, label %jtail_w_body, label %itail_w_check

jtail_w_body:                                     ; preds = %jtail_w_check
  call fastcc void @gemm_rect(i64 0, i64 %ni_w, i64 %nj_w, i64 %nj64, i64 0, i64 %nk64, double %alpha, double %beta, i64 %nj64, i64 %nk64, ptr %C, ptr %A, ptr %B, ptr nonnull %work)
  br label %itail_w_check

itail_w_check:                                    ; preds = %jtail_w_body, %jtail_w_check
  %has_itail_w.not = icmp eq i64 %ni_w, %ni64
  br i1 %has_itail_w.not, label %ret, label %itail_w_body

itail_w_body:                                     ; preds = %itail_w_check
  call fastcc void @gemm_rect(i64 %ni_w, i64 %ni64, i64 0, i64 %nj64, i64 0, i64 %nk64, double %alpha, double %beta, i64 %nj64, i64 %nk64, ptr %C, ptr %A, ptr %B, ptr nonnull %work)
  br label %ret

ret:                                              ; preds = %scale_loop, %zero_loop.preheader, %itail_w_body, %itail_w_check, %fallback_all, %entry
  ret void
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i64 @llvm.smin.i64(i64, i64) #3

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare i64 @llvm.smax.i64(i64, i64) #3

; Function Attrs: nocallback nofree nounwind willreturn memory(argmem: write)
declare void @llvm.memset.p0.i64(ptr nocapture writeonly, i8, i64, i1 immarg) #4

attributes #0 = { mustprogress nocallback nofree nosync nounwind speculatable willreturn memory(none) }
attributes #1 = { noinline nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="generic-rv64" "target-features"="+64bit,+a,+c,+d,+f,+m,+relax,+zicsr,+zifencei,-e,-experimental-zacas,-experimental-zcmop,-experimental-zfbfmin,-experimental-zicfilp,-experimental-zicfiss,-experimental-zimop,-experimental-ztso,-experimental-zvfbfmin,-experimental-zvfbfwma,-h,-smaia,-smepmp,-ssaia,-svinval,-svnapot,-svpbmt,-v,-xcvalu,-xcvbi,-xcvbitmanip,-xcvelw,-xcvmac,-xcvmem,-xcvsimd,-xsfvcp,-xsfvfnrclipxfqf,-xsfvfwmaccqqq,-xsfvqmaccdod,-xsfvqmaccqoq,-xtheadba,-xtheadbb,-xtheadbs,-xtheadcmo,-xtheadcondmov,-xtheadfmemidx,-xtheadmac,-xtheadmemidx,-xtheadmempair,-xtheadsync,-xtheadvdot,-xventanacondops,-za128rs,-za64rs,-zawrs,-zba,-zbb,-zbc,-zbkb,-zbkc,-zbkx,-zbs,-zca,-zcb,-zcd,-zce,-zcf,-zcmp,-zcmt,-zdinx,-zfa,-zfh,-zfhmin,-zfinx,-zhinx,-zhinxmin,-zic64b,-zicbom,-zicbop,-zicboz,-ziccamoa,-ziccif,-zicclsm,-ziccrse,-zicntr,-zicond,-zihintntl,-zihintpause,-zihpm,-zk,-zkn,-zknd,-zkne,-zknh,-zkr,-zks,-zksed,-zksh,-zkt,-zmmul,-zvbb,-zvbc,-zve32f,-zve32x,-zve64d,-zve64f,-zve64x,-zvfh,-zvfhmin,-zvkb,-zvkg,-zvkn,-zvknc,-zvkned,-zvkng,-zvknha,-zvknhb,-zvks,-zvksc,-zvksed,-zvksg,-zvksh,-zvkt,-zvl1024b,-zvl128b,-zvl16384b,-zvl2048b,-zvl32768b,-zvl32b,-zvl4096b,-zvl512b,-zvl64b,-zvl65536b,-zvl8192b" }
attributes #2 = { nounwind uwtable "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="generic-rv64" "target-features"="+64bit,+a,+c,+d,+f,+m,+relax,+zicsr,+zifencei,-e,-experimental-zacas,-experimental-zcmop,-experimental-zfbfmin,-experimental-zicfilp,-experimental-zicfiss,-experimental-zimop,-experimental-ztso,-experimental-zvfbfmin,-experimental-zvfbfwma,-h,-smaia,-smepmp,-ssaia,-svinval,-svnapot,-svpbmt,-v,-xcvalu,-xcvbi,-xcvbitmanip,-xcvelw,-xcvmac,-xcvmem,-xcvsimd,-xsfvcp,-xsfvfnrclipxfqf,-xsfvfwmaccqqq,-xsfvqmaccdod,-xsfvqmaccqoq,-xtheadba,-xtheadbb,-xtheadbs,-xtheadcmo,-xtheadcondmov,-xtheadfmemidx,-xtheadmac,-xtheadmemidx,-xtheadmempair,-xtheadsync,-xtheadvdot,-xventanacondops,-za128rs,-za64rs,-zawrs,-zba,-zbb,-zbc,-zbkb,-zbkc,-zbkx,-zbs,-zca,-zcb,-zcd,-zce,-zcf,-zcmp,-zcmt,-zdinx,-zfa,-zfh,-zfhmin,-zfinx,-zhinx,-zhinxmin,-zic64b,-zicbom,-zicbop,-zicboz,-ziccamoa,-ziccif,-zicclsm,-ziccrse,-zicntr,-zicond,-zihintntl,-zihintpause,-zihpm,-zk,-zkn,-zknd,-zkne,-zknh,-zkr,-zks,-zksed,-zksh,-zkt,-zmmul,-zvbb,-zvbc,-zve32f,-zve32x,-zve64d,-zve64f,-zve64x,-zvfh,-zvfhmin,-zvkb,-zvkg,-zvkn,-zvknc,-zvkned,-zvkng,-zvknha,-zvknhb,-zvks,-zvksc,-zvksed,-zvksg,-zvksh,-zvkt,-zvl1024b,-zvl128b,-zvl16384b,-zvl2048b,-zvl32768b,-zvl32b,-zvl4096b,-zvl512b,-zvl64b,-zvl65536b,-zvl8192b" }
attributes #3 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
attributes #4 = { nocallback nofree nounwind willreturn memory(argmem: write) }
attributes #5 = { nounwind }

!llvm.module.flags = !{!0, !1, !2, !3, !4}
!llvm.ident = !{!5}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 1, !"target-abi", !"lp64d"}
!2 = !{i32 8, !"PIC Level", i32 2}
!3 = !{i32 7, !"uwtable", i32 2}
!4 = !{i32 8, !"SmallDataLimit", i32 0}
!5 = !{!"Ubuntu clang version 18.1.3 (1ubuntu1)"}
!6 = distinct !{!6, !7, !8}
!7 = !{!"llvm.loop.mustprogress"}
!8 = !{!"llvm.loop.unroll.disable"}
!9 = distinct !{!9, !8}
!10 = distinct !{!10, !7, !8}
!11 = distinct !{!11, !8}
!12 = distinct !{!12, !7, !8}
!13 = distinct !{!13, !8}
!14 = distinct !{!14, !7, !8}
!15 = distinct !{!15, !8}
!16 = distinct !{!16, !7, !8}
!17 = distinct !{!17, !8}
!18 = distinct !{!18, !7, !8}
!19 = distinct !{!19, !8}
