#ifndef TLC_RV64_DECODE_H
#define TLC_RV64_DECODE_H

#include <stdint.h>

typedef enum {
    OP_INT_ALU = 0,
    OP_INT_BITWISE,
    OP_INT_MULT,
    OP_INT_DIV,
    OP_FLOAT_ADD,
    OP_FLOAT_MULT,
    OP_FLOAT_FMA,
    OP_FLOAT_DIVSQRT,
    OP_LOAD,
    OP_STORE,
    OP_BRANCH,
    OP_OTHER,
    OP_CLASS_COUNT
} op_class_t;

/*
 * Decoded RV64GC (RV64IMAFD + RVC) instruction.
 * Register indices:
 *   -1     = unused (or hardwired x0 destination)
 *   1..31  = integer registers x1..x31
 *   32..63 = floating-point registers f0..f31
 */
typedef struct {
    uint64_t pc;
    uint64_t next_pc;
    op_class_t op_class;
    int8_t rd;
    int8_t rs1;
    int8_t rs2;
    int8_t rs3;
    uint8_t is_cond_branch;
    uint8_t roi_event; /* 0=none, 1=roi_enter, 2=roi_exit, 3=warmup_enter, 4=warmup_exit */
} decoded_insn_t;

static inline int8_t norm_xreg(int r) {
    return (r == 0) ? -1 : (int8_t)r;
}

static inline int8_t freg(int r) {
    return (int8_t)(32 + (r & 31));
}

static inline void decode_rv64_16(uint16_t insn, uint64_t pc, decoded_insn_t *out) {
    out->pc = pc;
    out->next_pc = pc + 2;
    out->op_class = OP_OTHER;
    out->rd = -1;
    out->rs1 = -1;
    out->rs2 = -1;
    out->rs3 = -1;
    out->is_cond_branch = 0;
    out->roi_event = 0;

    uint32_t q = insn & 0x3U;
    uint32_t f3 = (insn >> 13) & 0x7U;

    if (q == 0) {
        int rd_p = 8 + ((insn >> 2) & 7);
        int rs1_p = 8 + ((insn >> 7) & 7);
        int rs2_p = rd_p;
        switch (f3) {
            case 0: /* C.ADDI4SPN */
                out->op_class = OP_INT_ALU;
                out->rd = norm_xreg(rd_p);
                out->rs1 = 2; /* sp */
                break;
            case 1: /* C.FLD */
                out->op_class = OP_LOAD;
                out->rd = freg(rd_p);
                out->rs1 = norm_xreg(rs1_p);
                break;
            case 2: /* C.LW */
            case 3: /* C.LD */
                out->op_class = OP_LOAD;
                out->rd = norm_xreg(rd_p);
                out->rs1 = norm_xreg(rs1_p);
                break;
            case 5: /* C.FSD */
                out->op_class = OP_STORE;
                out->rs1 = norm_xreg(rs1_p);
                out->rs2 = freg(rs2_p);
                break;
            case 6: /* C.SW */
            case 7: /* C.SD */
                out->op_class = OP_STORE;
                out->rs1 = norm_xreg(rs1_p);
                out->rs2 = norm_xreg(rs2_p);
                break;
            default:
                break;
        }
    } else if (q == 1) {
        int rd = (insn >> 7) & 31;
        int rd_p = 8 + ((insn >> 7) & 7);
        int rs2_p = 8 + ((insn >> 2) & 7);
        switch (f3) {
            case 0: /* C.NOP / C.ADDI */
                if (rd != 0) {
                    out->op_class = OP_INT_ALU;
                    out->rd = norm_xreg(rd);
                    out->rs1 = norm_xreg(rd);
                }
                break;
            case 1: /* C.ADDIW */
                out->op_class = OP_INT_ALU;
                out->rd = norm_xreg(rd);
                out->rs1 = norm_xreg(rd);
                break;
            case 2: /* C.LI (addi rd, x0, imm -> IntAlu) */
                out->op_class = OP_INT_ALU;
                out->rd = norm_xreg(rd);
                break;
            case 3: /* C.ADDI16SP / C.LUI */
                out->op_class = OP_INT_ALU;
                out->rd = norm_xreg(rd);
                if (rd == 2) out->rs1 = 2;
                break;
            case 4: {
                uint32_t sub = (insn >> 10) & 3U;
                if (sub == 0 || sub == 1 || sub == 2) {
                    /* C.SRLI, C.SRAI, C.ANDI */
                    out->op_class = OP_INT_BITWISE;
                    out->rd = norm_xreg(rd_p);
                    out->rs1 = norm_xreg(rd_p);
                } else {
                    uint32_t bit12 = (insn >> 12) & 1U;
                    uint32_t low2 = (insn >> 5) & 3U;
                    out->rd = norm_xreg(rd_p);
                    out->rs1 = norm_xreg(rd_p);
                    out->rs2 = norm_xreg(rs2_p);
                    if ((bit12 == 0 && low2 == 0) || (bit12 == 1 && (low2 == 0 || low2 == 1))) {
                        /* C.SUB, C.SUBW, C.ADDW */
                        out->op_class = OP_INT_ALU;
                    } else {
                        /* C.XOR, C.OR, C.AND */
                        out->op_class = OP_INT_BITWISE;
                    }
                }
                break;
            }
            case 5: /* C.J */
                out->op_class = OP_BRANCH;
                break;
            case 6: /* C.BEQZ */
            case 7: /* C.BNEZ */
                out->op_class = OP_BRANCH;
                out->rs1 = norm_xreg(rd_p);
                out->is_cond_branch = 1;
                break;
            default:
                break;
        }
    } else if (q == 2) {
        int rd = (insn >> 7) & 31;
        int rs2 = (insn >> 2) & 31;
        uint32_t bit12 = (insn >> 12) & 1U;
        switch (f3) {
            case 0: /* C.SLLI */
                out->op_class = OP_INT_BITWISE;
                out->rd = norm_xreg(rd);
                out->rs1 = norm_xreg(rd);
                break;
            case 1: /* C.FLDSP */
                out->op_class = OP_LOAD;
                out->rd = freg(rd);
                out->rs1 = 2;
                break;
            case 2: /* C.LWSP */
            case 3: /* C.LDSP */
                out->op_class = OP_LOAD;
                out->rd = norm_xreg(rd);
                out->rs1 = 2;
                break;
            case 4:
                if (bit12 == 0) {
                    if (rs2 == 0) { /* C.JR */
                        out->op_class = OP_BRANCH;
                        out->rs1 = norm_xreg(rd);
                    } else { /* C.MV (addi rd, rs2, 0 -> IntAlu) */
                        out->op_class = OP_INT_ALU;
                        out->rd = norm_xreg(rd);
                        out->rs1 = norm_xreg(rs2);
                    }
                } else {
                    if (rd == 0 && rs2 == 0) {
                        out->op_class = OP_OTHER; /* C.EBREAK */
                    } else if (rs2 == 0) { /* C.JALR */
                        out->op_class = OP_BRANCH;
                        out->rd = 1; /* ra */
                        out->rs1 = norm_xreg(rd);
                    } else { /* C.ADD */
                        out->op_class = OP_INT_ALU;
                        out->rd = norm_xreg(rd);
                        out->rs1 = norm_xreg(rd);
                        out->rs2 = norm_xreg(rs2);
                    }
                }
                break;
            case 5: /* C.FSDSP */
                out->op_class = OP_STORE;
                out->rs1 = 2;
                out->rs2 = freg(rs2);
                break;
            case 6: /* C.SWSP */
            case 7: /* C.SDSP */
                out->op_class = OP_STORE;
                out->rs1 = 2;
                out->rs2 = norm_xreg(rs2);
                break;
            default:
                break;
        }
    }
}

static inline void decode_rv64_32(uint32_t insn, uint64_t pc, decoded_insn_t *out) {
    out->pc = pc;
    out->next_pc = pc + 4;
    out->op_class = OP_OTHER;
    out->rd = -1;
    out->rs1 = -1;
    out->rs2 = -1;
    out->rs3 = -1;
    out->is_cond_branch = 0;
    out->roi_event = 0;

    /* Check architectural-NOP ROI / warmup sentinel encodings */
    if (insn == 0x70102013U) { out->roi_event = 1; return; } /* slti x0, x0, 0x701 */
    if (insn == 0x70202013U) { out->roi_event = 2; return; } /* slti x0, x0, 0x702 */
    if (insn == 0x70302013U) { out->roi_event = 3; return; } /* slti x0, x0, 0x703 */
    if (insn == 0x70402013U) { out->roi_event = 4; return; } /* slti x0, x0, 0x704 */

    uint32_t opcode = insn & 0x7FU;
    int rd = (int)((insn >> 7) & 31U);
    uint32_t f3 = (insn >> 12) & 7U;
    int rs1 = (int)((insn >> 15) & 31U);
    int rs2 = (int)((insn >> 20) & 31U);
    uint32_t f7 = (insn >> 25) & 0x7FU;
    int rs3 = (int)((insn >> 27) & 31U);

    switch (opcode) {
        case 0x37: /* LUI */
        case 0x17: /* AUIPC */
            out->op_class = OP_INT_ALU;
            out->rd = norm_xreg(rd);
            break;

        case 0x6F: /* JAL */
            out->op_class = OP_BRANCH;
            out->rd = norm_xreg(rd);
            break;

        case 0x67: /* JALR */
            out->op_class = OP_BRANCH;
            out->rd = norm_xreg(rd);
            out->rs1 = norm_xreg(rs1);
            break;

        case 0x63: /* Conditional BRANCH */
            out->op_class = OP_BRANCH;
            out->rs1 = norm_xreg(rs1);
            out->rs2 = norm_xreg(rs2);
            out->is_cond_branch = 1;
            break;

        case 0x03: /* Integer LOAD */
            out->op_class = OP_LOAD;
            out->rd = norm_xreg(rd);
            out->rs1 = norm_xreg(rs1);
            break;

        case 0x07: /* FP LOAD (FLW/FLD) */
            out->op_class = OP_LOAD;
            out->rd = freg(rd);
            out->rs1 = norm_xreg(rs1);
            break;

        case 0x23: /* Integer STORE */
            out->op_class = OP_STORE;
            out->rs1 = norm_xreg(rs1);
            out->rs2 = norm_xreg(rs2);
            break;

        case 0x27: /* FP STORE (FSW/FSD) */
            out->op_class = OP_STORE;
            out->rs1 = norm_xreg(rs1);
            out->rs2 = freg(rs2);
            break;

        case 0x13: /* OP-IMM */
        case 0x1B: /* OP-IMM-32 */
            out->rd = norm_xreg(rd);
            out->rs1 = norm_xreg(rs1);
            if (f3 == 0 || f3 == 2 || f3 == 3) {
                /* ADDI, ADDIW, SLTI, SLTIU */
                out->op_class = (rd == 0 && rs1 == 0 && f3 == 0) ? OP_OTHER : OP_INT_ALU;
            } else {
                /* SLLI, SRLI, SRAI, XORI, ORI, ANDI */
                out->op_class = OP_INT_BITWISE;
            }
            break;

        case 0x33: /* OP */
        case 0x3B: /* OP-32 */
            out->rd = norm_xreg(rd);
            out->rs1 = norm_xreg(rs1);
            out->rs2 = norm_xreg(rs2);
            if (f7 == 0x01) {
                out->op_class = (f3 < 4) ? OP_INT_MULT : OP_INT_DIV;
            } else if (f3 == 0 || f3 == 2 || f3 == 3) {
                out->op_class = OP_INT_ALU;
            } else {
                out->op_class = OP_INT_BITWISE;
            }
            break;

        case 0x43: /* FMADD */
        case 0x47: /* FMSUB */
        case 0x4B: /* FNMSUB */
        case 0x4F: /* FNMADD */
            out->op_class = OP_FLOAT_FMA;
            out->rd = freg(rd);
            out->rs1 = freg(rs1);
            out->rs2 = freg(rs2);
            out->rs3 = freg(rs3);
            break;

        case 0x53: { /* OP-FP */
            uint32_t f5 = f7 >> 2;
            switch (f5) {
                case 0x00: /* FADD */
                case 0x01: /* FSUB */
                case 0x05: /* FMIN / FMAX */
                    out->op_class = OP_FLOAT_ADD;
                    out->rd = freg(rd);
                    out->rs1 = freg(rs1);
                    out->rs2 = freg(rs2);
                    break;
                case 0x02: /* FMUL */
                    out->op_class = OP_FLOAT_MULT;
                    out->rd = freg(rd);
                    out->rs1 = freg(rs1);
                    out->rs2 = freg(rs2);
                    break;
                case 0x03: /* FDIV */
                    out->op_class = OP_FLOAT_DIVSQRT;
                    out->rd = freg(rd);
                    out->rs1 = freg(rs1);
                    out->rs2 = freg(rs2);
                    break;
                case 0x0B: /* FSQRT */
                    out->op_class = OP_FLOAT_DIVSQRT;
                    out->rd = freg(rd);
                    out->rs1 = freg(rs1);
                    break;
                case 0x04: /* FSGNJ / FMV.S / FMV.D / FABS / FNEG */
                    out->op_class = OP_OTHER;
                    out->rd = freg(rd);
                    out->rs1 = freg(rs1);
                    out->rs2 = freg(rs2);
                    break;
                case 0x08: /* FCVT.S.D / FCVT.D.S */
                    out->op_class = OP_FLOAT_ADD;
                    out->rd = freg(rd);
                    out->rs1 = freg(rs1);
                    break;
                case 0x14: /* FEQ / FLT / FLE */
                    out->op_class = OP_FLOAT_ADD;
                    out->rd = norm_xreg(rd);
                    out->rs1 = freg(rs1);
                    out->rs2 = freg(rs2);
                    break;
                case 0x18: /* FCVT.W/L.S/D */
                    out->op_class = OP_FLOAT_ADD;
                    out->rd = norm_xreg(rd);
                    out->rs1 = freg(rs1);
                    break;
                case 0x1A: /* FCVT.S/D.W/L */
                    out->op_class = OP_FLOAT_ADD;
                    out->rd = freg(rd);
                    out->rs1 = norm_xreg(rs1);
                    break;
                case 0x1C: /* FMV.X.W/D / FCLASS */
                    out->op_class = OP_OTHER;
                    out->rd = norm_xreg(rd);
                    out->rs1 = freg(rs1);
                    break;
                case 0x1E: /* FMV.W/D.X */
                    out->op_class = OP_OTHER;
                    out->rd = freg(rd);
                    out->rs1 = norm_xreg(rs1);
                    break;
                default:
                    out->op_class = OP_OTHER;
                    break;
            }
            break;
        }

        case 0x2F: /* AMO */
            out->op_class = OP_LOAD;
            out->rd = norm_xreg(rd);
            out->rs1 = norm_xreg(rs1);
            out->rs2 = norm_xreg(rs2);
            break;

        default:
            out->op_class = OP_OTHER;
            break;
    }
}

static inline void decode_rv64_insn(const uint8_t *bytes, size_t len, uint64_t pc, decoded_insn_t *out) {
    if (len >= 2 && (bytes[0] & 0x3U) != 0x3U) {
        uint16_t raw16 = (uint16_t)bytes[0] | ((uint16_t)bytes[1] << 8);
        decode_rv64_16(raw16, pc, out);
    } else if (len >= 4) {
        uint32_t raw32 = (uint32_t)bytes[0] |
                         ((uint32_t)bytes[1] << 8) |
                         ((uint32_t)bytes[2] << 16) |
                         ((uint32_t)bytes[3] << 24);
        decode_rv64_32(raw32, pc, out);
    } else {
        out->pc = pc;
        out->next_pc = pc + len;
        out->op_class = OP_OTHER;
        out->rd = out->rs1 = out->rs2 = out->rs3 = -1;
        out->is_cond_branch = 0;
        out->roi_event = 0;
    }
}

#endif /* TLC_RV64_DECODE_H */
