/*
 * libperfsim.so — Fast configurable RISC-V (rv64gc) QEMU TCG timing & cache plugin.
 *
 * Implements design.md Section 6:
 *   - PC-validated ROI gating (__tlc_roi_enter / __tlc_roi_exit) + optional warmup cache priming
 *   - Translation-time RV64IMAFDC decoding (hardwired x0)
 *   - Deferred two-phase memory retirement (handling ld a0, 0(a0) and split unaligned accesses)
 *   - Out-of-order register renaming, finite issue width, and finite ROB retirement ring buffer
 *   - 8-entry Store Buffer with store-to-load forwarding + configurable L1d -> L2 -> DRAM caches
 *     (supports 8B L1d / 64B L2, write-no-allocate, separate tag + data latencies so L2 < L1)
 *   - Causal gshare branch predictor with configurable mispredict penalty (including 0 cyc)
 */

#include <ctype.h>
#include <inttypes.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include <qemu-plugin.h>

#include "rv64_decode.h"

QEMU_PLUGIN_EXPORT int qemu_plugin_version = QEMU_PLUGIN_VERSION;

/* ---------- Configuration ---------- */

typedef struct {
    uint32_t size_bytes;
    uint32_t line_bytes;
    uint32_t associativity;
    bool write_allocate;
    uint32_t tag_latency;
    uint32_t data_latency;
    uint32_t miss_bus_latency;
} cache_cfg_t;

typedef struct {
    char name[64];
    uint32_t issue_width;
    uint32_t rob_size;
    uint32_t store_buffer_entries;
    uint32_t store_forward_latency;
    cache_cfg_t l1d;
    cache_cfg_t l2;
    uint32_t dram_latency;
    uint32_t op_latency[OP_CLASS_COUNT];
    uint32_t gshare_bits;
    uint32_t mispredict_penalty;
} sim_cfg_t;

/* ---------- Minimal Self-Contained JSON Profile Parser ---------- */

static const char *find_section(const char *json, const char *section_key) {
    char pat[96];
    snprintf(pat, sizeof(pat), "\"%s\"", section_key);
    const char *p = strstr(json, pat);
    if (!p) return NULL;
    p = strchr(p + strlen(pat), '{');
    return p;
}

static const char *section_end(const char *sec_start) {
    if (!sec_start || *sec_start != '{') return NULL;
    int depth = 0;
    for (const char *p = sec_start; *p; p++) {
        if (*p == '{') depth++;
        else if (*p == '}') {
            depth--;
            if (depth == 0) return p;
        }
    }
    return NULL;
}

static bool parse_u32_in_range(const char *start, const char *end, const char *key, uint32_t *out) {
    char pat[96];
    snprintf(pat, sizeof(pat), "\"%s\"", key);
    const char *p = start;
    while (p && p < end) {
        p = strstr(p, pat);
        if (!p || p >= end) return false;
        p += strlen(pat);
        while (p < end && isspace((unsigned char)*p)) p++;
        if (p < end && *p == ':') {
            p++;
            while (p < end && isspace((unsigned char)*p)) p++;
            if (p < end && isdigit((unsigned char)*p)) {
                *out = (uint32_t)strtoul(p, NULL, 10);
                return true;
            }
        }
    }
    return false;
}

static bool parse_bool_in_range(const char *start, const char *end, const char *key, bool *out) {
    char pat[96];
    snprintf(pat, sizeof(pat), "\"%s\"", key);
    const char *p = strstr(start, pat);
    if (!p || p >= end) return false;
    p += strlen(pat);
    while (p < end && (isspace((unsigned char)*p) || *p == ':')) p++;
    if (strncmp(p, "true", 4) == 0) { *out = true; return true; }
    if (strncmp(p, "false", 5) == 0) { *out = false; return true; }
    return false;
}

static bool parse_str_in_range(const char *start, const char *end, const char *key, char *out, size_t out_sz) {
    char pat[96];
    snprintf(pat, sizeof(pat), "\"%s\"", key);
    const char *p = strstr(start, pat);
    if (!p || p >= end) return false;
    p += strlen(pat);
    p = strchr(p, ':');
    if (!p || p >= end) return false;
    p = strchr(p + 1, '"');
    if (!p || p >= end) return false;
    p++;
    const char *q = strchr(p, '"');
    if (!q || q >= end) return false;
    size_t len = (size_t)(q - p);
    if (len >= out_sz) len = out_sz - 1;
    memcpy(out, p, len);
    out[len] = '\0';
    return true;
}

static void cfg_set_defaults(sim_cfg_t *c) {
    memset(c, 0, sizeof(*c));
    snprintf(c->name, sizeof(c->name), "normal");
    c->issue_width = 4;
    c->rob_size = 128;
    c->store_buffer_entries = 8;
    c->store_forward_latency = 4;

    c->l1d = (cache_cfg_t){32768, 64, 8, true, 1, 3, 0};
    c->l2 = (cache_cfg_t){262144, 64, 8, true, 3, 10, 0};
    c->dram_latency = 120;

    c->op_latency[OP_INT_ALU] = 1;
    c->op_latency[OP_INT_BITWISE] = 1;
    c->op_latency[OP_INT_MULT] = 3;
    c->op_latency[OP_INT_DIV] = 20;
    c->op_latency[OP_FLOAT_ADD] = 3;
    c->op_latency[OP_FLOAT_MULT] = 4;
    c->op_latency[OP_FLOAT_FMA] = 5;
    c->op_latency[OP_FLOAT_DIVSQRT] = 15;
    c->op_latency[OP_LOAD] = 0;
    c->op_latency[OP_STORE] = 1;
    c->op_latency[OP_BRANCH] = 1;
    c->op_latency[OP_OTHER] = 1;

    c->gshare_bits = 12;
    c->mispredict_penalty = 15;
}

static bool load_profile_json(const char *path, sim_cfg_t *c) {
    FILE *fp = fopen(path, "rb");
    if (!fp) return false;
    fseek(fp, 0, SEEK_END);
    long fsz = ftell(fp);
    fseek(fp, 0, SEEK_SET);
    if (fsz <= 0 || fsz > 1024 * 1024) { fclose(fp); return false; }
    char *buf = (char *)malloc((size_t)fsz + 1);
    if (!buf) { fclose(fp); return false; }
    size_t n = fread(buf, 1, (size_t)fsz, fp);
    fclose(fp);
    buf[n] = '\0';

    const char *end = buf + n;
    parse_str_in_range(buf, end, "name", c->name, sizeof(c->name));
    parse_u32_in_range(buf, end, "issue_width", &c->issue_width);
    parse_u32_in_range(buf, end, "rob_size", &c->rob_size);
    parse_u32_in_range(buf, end, "store_buffer_entries", &c->store_buffer_entries);
    parse_u32_in_range(buf, end, "store_forward_latency", &c->store_forward_latency);
    parse_u32_in_range(buf, end, "dram_latency", &c->dram_latency);

    const char *s_l1 = find_section(buf, "l1d");
    const char *e_l1 = section_end(s_l1);
    if (s_l1 && e_l1) {
        parse_u32_in_range(s_l1, e_l1, "size_bytes", &c->l1d.size_bytes);
        parse_u32_in_range(s_l1, e_l1, "line_bytes", &c->l1d.line_bytes);
        parse_u32_in_range(s_l1, e_l1, "associativity", &c->l1d.associativity);
        parse_bool_in_range(s_l1, e_l1, "write_allocate", &c->l1d.write_allocate);
        parse_u32_in_range(s_l1, e_l1, "tag_latency", &c->l1d.tag_latency);
        parse_u32_in_range(s_l1, e_l1, "data_latency", &c->l1d.data_latency);
        parse_u32_in_range(s_l1, e_l1, "miss_bus_latency", &c->l1d.miss_bus_latency);
    }

    const char *s_l2 = find_section(buf, "l2");
    const char *e_l2 = section_end(s_l2);
    if (s_l2 && e_l2) {
        parse_u32_in_range(s_l2, e_l2, "size_bytes", &c->l2.size_bytes);
        parse_u32_in_range(s_l2, e_l2, "line_bytes", &c->l2.line_bytes);
        parse_u32_in_range(s_l2, e_l2, "associativity", &c->l2.associativity);
        parse_bool_in_range(s_l2, e_l2, "write_allocate", &c->l2.write_allocate);
        parse_u32_in_range(s_l2, e_l2, "tag_latency", &c->l2.tag_latency);
        parse_u32_in_range(s_l2, e_l2, "data_latency", &c->l2.data_latency);
        parse_u32_in_range(s_l2, e_l2, "miss_bus_latency", &c->l2.miss_bus_latency);
    }

    const char *s_lat = find_section(buf, "latencies");
    const char *e_lat = section_end(s_lat);
    if (s_lat && e_lat) {
        parse_u32_in_range(s_lat, e_lat, "IntAlu", &c->op_latency[OP_INT_ALU]);
        parse_u32_in_range(s_lat, e_lat, "IntBitwise", &c->op_latency[OP_INT_BITWISE]);
        parse_u32_in_range(s_lat, e_lat, "IntMult", &c->op_latency[OP_INT_MULT]);
        parse_u32_in_range(s_lat, e_lat, "IntDiv", &c->op_latency[OP_INT_DIV]);
        parse_u32_in_range(s_lat, e_lat, "FloatAdd", &c->op_latency[OP_FLOAT_ADD]);
        parse_u32_in_range(s_lat, e_lat, "FloatMult", &c->op_latency[OP_FLOAT_MULT]);
        parse_u32_in_range(s_lat, e_lat, "FloatFMA", &c->op_latency[OP_FLOAT_FMA]);
        parse_u32_in_range(s_lat, e_lat, "FloatDivSqrt", &c->op_latency[OP_FLOAT_DIVSQRT]);
        parse_u32_in_range(s_lat, e_lat, "Load", &c->op_latency[OP_LOAD]);
        parse_u32_in_range(s_lat, e_lat, "Store", &c->op_latency[OP_STORE]);
        parse_u32_in_range(s_lat, e_lat, "Branch", &c->op_latency[OP_BRANCH]);
        parse_u32_in_range(s_lat, e_lat, "Other", &c->op_latency[OP_OTHER]);
    }

    const char *s_bp = find_section(buf, "branch_predictor");
    const char *e_bp = section_end(s_bp);
    if (s_bp && e_bp) {
        parse_u32_in_range(s_bp, e_bp, "gshare_bits", &c->gshare_bits);
        parse_u32_in_range(s_bp, e_bp, "mispredict_penalty", &c->mispredict_penalty);
    }

    free(buf);
    return true;
}

/* ---------- Set-Associative LRU Cache ---------- */

typedef struct {
    uint64_t tag;
    uint64_t lru_tick;
    bool valid;
} cache_line_t;

typedef struct {
    cache_cfg_t cfg;
    uint32_t num_sets;
    uint32_t line_shift;
    uint32_t set_mask;
    uint64_t tick;
    cache_line_t *lines; /* num_sets * associativity */
} lru_cache_t;

static uint32_t log2_u32(uint32_t x) {
    uint32_t r = 0;
    while (x > 1) { x >>= 1; r++; }
    return r;
}

static void cache_init(lru_cache_t *c, const cache_cfg_t *cfg) {
    c->cfg = *cfg;
    if (c->cfg.line_bytes < 8) c->cfg.line_bytes = 8;
    if (c->cfg.associativity < 1) c->cfg.associativity = 1;
    uint32_t total_lines = c->cfg.size_bytes / c->cfg.line_bytes;
    c->num_sets = total_lines / c->cfg.associativity;
    if (c->num_sets < 1) c->num_sets = 1;
    c->line_shift = log2_u32(c->cfg.line_bytes);
    c->set_mask = c->num_sets - 1;
    c->tick = 0;
    c->lines = (cache_line_t *)calloc((size_t)c->num_sets * c->cfg.associativity, sizeof(cache_line_t));
}

static void cache_flush(lru_cache_t *c) {
    memset(c->lines, 0, (size_t)c->num_sets * c->cfg.associativity * sizeof(cache_line_t));
    c->tick = 0;
}

static bool cache_probe(lru_cache_t *c, uint64_t vaddr) {
    uint64_t line_addr = vaddr >> c->line_shift;
    uint32_t set_idx = (uint32_t)(line_addr & c->set_mask);
    uint64_t tag = line_addr;
    cache_line_t *set = &c->lines[(size_t)set_idx * c->cfg.associativity];
    c->tick++;
    for (uint32_t w = 0; w < c->cfg.associativity; w++) {
        if (set[w].valid && set[w].tag == tag) {
            set[w].lru_tick = c->tick;
            return true;
        }
    }
    return false;
}

static void cache_install(lru_cache_t *c, uint64_t vaddr) {
    uint64_t line_addr = vaddr >> c->line_shift;
    uint32_t set_idx = (uint32_t)(line_addr & c->set_mask);
    uint64_t tag = line_addr;
    cache_line_t *set = &c->lines[(size_t)set_idx * c->cfg.associativity];
    c->tick++;
    uint32_t victim = 0;
    uint64_t min_tick = UINT64_MAX;
    for (uint32_t w = 0; w < c->cfg.associativity; w++) {
        if (!set[w].valid) {
            victim = w;
            break;
        }
        if (set[w].tag == tag) {
            set[w].lru_tick = c->tick;
            return;
        }
        if (set[w].lru_tick < min_tick) {
            min_tick = set[w].lru_tick;
            victim = w;
        }
    }
    set[victim].valid = true;
    set[victim].tag = tag;
    set[victim].lru_tick = c->tick;
}

/* ---------- Store Buffer ---------- */

#define MAX_SB_ENTRIES 32

typedef struct {
    uint64_t addr;
    uint32_t size;
    uint64_t ready_cycle;
    uint64_t drain_cycle;
    bool valid;
} sb_entry_t;

/* ---------- Simulator Global State ---------- */

#define MAX_PENDING_MEM 8

typedef struct {
    bool valid;
    decoded_insn_t insn;
    int num_mem;
    uint64_t mem_vaddr[MAX_PENDING_MEM];
    uint32_t mem_size[MAX_PENDING_MEM];
    bool mem_is_store[MAX_PENDING_MEM];
} pending_insn_t;

typedef struct {
    sim_cfg_t cfg;
    char out_path[512];
    bool cold_cache_on_roi;

    /* PC-validated ROI addresses (0 = unchecked if not provided) */
    uint64_t roi_enter_pc;
    uint64_t roi_exit_pc;
    uint64_t warmup_enter_pc;
    uint64_t warmup_exit_pc;

    /* State flags */
    bool in_roi;
    bool in_warmup;
    bool tamper_detected;
    uint64_t tamper_pc;
    uint64_t roi_entries;
    uint64_t warmup_entries;

    /* OoO Pipeline / ROB state */
    uint64_t reg_ready[64];
    uint64_t *retire_ring;
    uint64_t seq;
    uint64_t fetch_cycle;
    uint64_t dispatch_cycle;
    uint64_t prev_retire_cycle;
    uint32_t issued_in_cycle;

    /* Store Buffer */
    sb_entry_t sb[MAX_SB_ENTRIES];
    uint32_t sb_count;

    /* Caches */
    lru_cache_t l1d;
    lru_cache_t l2;

    /* Gshare Branch Predictor */
    uint8_t *bht;
    uint32_t bht_mask;
    uint32_t bhr;

    /* Pending instruction for two-phase memory retirement */
    pending_insn_t pending;

    /* Accumulated ROI telemetry */
    uint64_t total_cycles;
    uint64_t instructions;
    uint64_t l1d_hits;
    uint64_t l1d_misses;
    uint64_t l2_hits;
    uint64_t l2_misses;
    uint64_t dram_accesses;
    uint64_t sb_forwards;
    uint64_t branches;
    uint64_t branch_mispredicts;
    uint64_t op_counts[OP_CLASS_COUNT];
} sim_state_t;

static sim_state_t G;

/* ---------- Memory Hierarchy Evaluation ---------- */

static uint64_t eval_load(uint64_t vaddr, uint32_t size, uint64_t access_cycle, bool count_stats) {
    /* 1. Check Store Buffer for store-to-load forwarding */
    if (count_stats) {
        for (uint32_t i = 0; i < G.sb_count; i++) {
            sb_entry_t *e = &G.sb[i];
            if (e->valid && e->drain_cycle > access_cycle) {
                uint64_t s0 = e->addr, s1 = e->addr + e->size;
                uint64_t l0 = vaddr, l1 = vaddr + size;
                if (l0 >= s0 && l1 <= s1) {
                    G.sb_forwards++;
                    uint64_t fwd_start = (e->ready_cycle > access_cycle) ? e->ready_cycle : access_cycle;
                    return (fwd_start - access_cycle) + G.cfg.store_forward_latency;
                }
            }
        }
    }

    /* 2. Probe L1d */
    if (cache_probe(&G.l1d, vaddr)) {
        if (count_stats) G.l1d_hits++;
        return (uint64_t)G.cfg.l1d.tag_latency + G.cfg.l1d.data_latency;
    }

    if (count_stats) G.l1d_misses++;

    /* 3. Probe L2 */
    if (cache_probe(&G.l2, vaddr)) {
        if (count_stats) G.l2_hits++;
        cache_install(&G.l1d, vaddr);
        return (uint64_t)G.cfg.l1d.tag_latency +
               G.cfg.l2.tag_latency +
               G.cfg.l2.data_latency +
               G.cfg.l2.miss_bus_latency;
    }

    /* 4. DRAM miss */
    if (count_stats) {
        G.l2_misses++;
        G.dram_accesses++;
    }
    cache_install(&G.l2, vaddr);
    cache_install(&G.l1d, vaddr);
    return (uint64_t)G.cfg.l1d.tag_latency + G.cfg.l2.tag_latency + G.cfg.dram_latency;
}

static uint64_t eval_store(uint64_t vaddr, uint32_t size, uint64_t op_ready, bool count_stats) {
    /* Update caches honoring write_allocate policy */
    uint64_t drain_lat;
    if (cache_probe(&G.l1d, vaddr)) {
        drain_lat = (uint64_t)G.cfg.l1d.tag_latency + G.cfg.l1d.data_latency;
    } else {
        if (G.cfg.l1d.write_allocate) {
            cache_install(&G.l1d, vaddr);
        }
        if (cache_probe(&G.l2, vaddr)) {
            drain_lat = (uint64_t)G.cfg.l1d.tag_latency + G.cfg.l2.tag_latency +
                        G.cfg.l2.data_latency + G.cfg.l2.miss_bus_latency;
        } else {
            if (G.cfg.l2.write_allocate) {
                cache_install(&G.l2, vaddr);
            }
            drain_lat = (uint64_t)G.cfg.l1d.tag_latency + G.cfg.l2.tag_latency + G.cfg.dram_latency;
        }
    }

    if (!count_stats || G.sb_count == 0) {
        return 0;
    }

    /* Insert into Store Buffer; stall only if all entries are still busy draining */
    uint32_t slot = 0;
    uint64_t earliest = UINT64_MAX;
    for (uint32_t i = 0; i < G.sb_count; i++) {
        if (!G.sb[i].valid || G.sb[i].drain_cycle <= op_ready) {
            slot = i;
            earliest = op_ready;
            break;
        }
        if (G.sb[i].drain_cycle < earliest) {
            earliest = G.sb[i].drain_cycle;
            slot = i;
        }
    }

    uint64_t stall = (earliest > op_ready) ? (earliest - op_ready) : 0;
    uint64_t start = op_ready + stall;
    G.sb[slot].valid = true;
    G.sb[slot].addr = vaddr;
    G.sb[slot].size = size;
    G.sb[slot].ready_cycle = start;
    G.sb[slot].drain_cycle = start + drain_lat;
    return stall;
}

/* ---------- Two-Phase Instruction Finalization ---------- */

static void finalize_pending(uint64_t next_pc_actual) {
    if (!G.pending.valid) return;
    const decoded_insn_t *ins = &G.pending.insn;

    /* 1. Dispatch cycle (fetch clock + ROB head retirement + issue width) */
    uint64_t disp = G.fetch_cycle;
    if (disp < G.dispatch_cycle) disp = G.dispatch_cycle;

    if (G.seq >= G.cfg.rob_size) {
        uint64_t rob_head_retire = G.retire_ring[G.seq % G.cfg.rob_size];
        if (disp < rob_head_retire) disp = rob_head_retire;
    }

    if (disp == G.dispatch_cycle) {
        if (G.issued_in_cycle >= G.cfg.issue_width) {
            disp++;
            G.dispatch_cycle = disp;
            G.issued_in_cycle = 1;
        } else {
            G.issued_in_cycle++;
        }
    } else {
        G.dispatch_cycle = disp;
        G.issued_in_cycle = 1;
    }

    /* 2. Operand readiness (hardwired x0 never delays; read BEFORE updating rd!) */
    uint64_t op_ready = disp;
    if (ins->rs1 > 0 && G.reg_ready[ins->rs1] > op_ready) op_ready = G.reg_ready[ins->rs1];
    if (ins->rs2 > 0 && G.reg_ready[ins->rs2] > op_ready) op_ready = G.reg_ready[ins->rs2];
    if (ins->rs3 > 0 && G.reg_ready[ins->rs3] > op_ready) op_ready = G.reg_ready[ins->rs3];

    /* 3. Compute execution + memory latency */
    uint64_t exec_lat = G.cfg.op_latency[ins->op_class];
    if (G.pending.num_mem > 0) {
        uint64_t max_mlat = 0;
        for (int k = 0; k < G.pending.num_mem; k++) {
            uint64_t mlat;
            if (G.pending.mem_is_store[k]) {
                mlat = eval_store(G.pending.mem_vaddr[k], G.pending.mem_size[k], op_ready, true);
            } else {
                mlat = eval_load(G.pending.mem_vaddr[k], G.pending.mem_size[k], op_ready, true);
            }
            if (mlat > max_mlat) max_mlat = mlat;
        }
        exec_lat += max_mlat;
    }

    uint64_t complete_cyc = op_ready + exec_lat;

    /* 4. Update renamed destination register readiness */
    if (ins->rd > 0) {
        G.reg_ready[ins->rd] = complete_cyc;
    }

    /* 5. In-order ROB retirement */
    uint64_t retire_cyc = (complete_cyc > G.prev_retire_cycle) ? complete_cyc : G.prev_retire_cycle;
    G.retire_ring[G.seq % G.cfg.rob_size] = retire_cyc;
    G.prev_retire_cycle = retire_cyc;
    G.seq++;
    G.instructions++;
    G.op_counts[ins->op_class]++;

    /* 6. Causal gshare branch prediction */
    if (ins->is_cond_branch) {
        G.branches++;
        bool actual_taken = (next_pc_actual != ins->next_pc);
        uint32_t idx = (uint32_t)(((ins->pc >> 1) ^ G.bhr) & G.bht_mask);
        bool pred_taken = (G.bht[idx] >= 2);
        if (actual_taken) {
            if (G.bht[idx] < 3) G.bht[idx]++;
        } else {
            if (G.bht[idx] > 0) G.bht[idx]--;
        }
        G.bhr = ((G.bhr << 1) | (actual_taken ? 1U : 0U)) & G.bht_mask;

        if (pred_taken != actual_taken) {
            G.branch_mispredicts++;
            if (G.cfg.mispredict_penalty > 0) {
                uint64_t resolve = (complete_cyc > G.dispatch_cycle) ? complete_cyc : G.dispatch_cycle;
                uint64_t resume = resolve + G.cfg.mispredict_penalty;
                if (resume > G.fetch_cycle) G.fetch_cycle = resume;
            }
        }
    }

    G.pending.valid = false;
    G.pending.num_mem = 0;
}

static void reset_pipeline_for_roi(void) {
    memset(G.reg_ready, 0, sizeof(G.reg_ready));
    memset(G.retire_ring, 0, G.cfg.rob_size * sizeof(uint64_t));
    memset(G.sb, 0, sizeof(G.sb));
    G.seq = 0;
    G.fetch_cycle = 0;
    G.dispatch_cycle = 0;
    G.prev_retire_cycle = 0;
    G.issued_in_cycle = 0;
    G.pending.valid = false;
    G.pending.num_mem = 0;
    if (G.cold_cache_on_roi) {
        cache_flush(&G.l1d);
        cache_flush(&G.l2);
    }
}

/* ---------- QEMU TCG Callbacks ---------- */

static void vcpu_insn_exec_cb(unsigned int vcpu_idx, void *userdata) {
    (void)vcpu_idx;
    const decoded_insn_t *cur = (const decoded_insn_t *)userdata;

    if (cur->roi_event != 0) {
        if (cur->roi_event == 1) { /* ROI_ENTER */
            if (G.roi_enter_pc != 0 && cur->pc != G.roi_enter_pc) {
                G.tamper_detected = true;
                G.tamper_pc = cur->pc;
                return;
            }
            if (!G.in_roi) {
                reset_pipeline_for_roi();
                G.in_roi = true;
                G.roi_entries++;
            }
            return;
        }
        if (cur->roi_event == 2) { /* ROI_EXIT */
            if (G.roi_exit_pc != 0 && cur->pc != G.roi_exit_pc) {
                G.tamper_detected = true;
                G.tamper_pc = cur->pc;
                return;
            }
            if (G.in_roi) {
                finalize_pending(cur->pc);
                uint64_t end_cyc = (G.prev_retire_cycle > G.dispatch_cycle)
                                       ? G.prev_retire_cycle
                                       : G.dispatch_cycle;
                G.total_cycles += end_cyc;
                G.in_roi = false;
                G.pending.valid = false;
            }
            return;
        }
        if (cur->roi_event == 3) { /* WARMUP_ENTER */
            if (G.warmup_enter_pc != 0 && cur->pc != G.warmup_enter_pc) {
                G.tamper_detected = true;
                G.tamper_pc = cur->pc;
                return;
            }
            G.in_warmup = true;
            G.warmup_entries++;
            return;
        }
        if (cur->roi_event == 4) { /* WARMUP_EXIT */
            if (G.warmup_exit_pc != 0 && cur->pc != G.warmup_exit_pc) {
                G.tamper_detected = true;
                G.tamper_pc = cur->pc;
                return;
            }
            G.in_warmup = false;
            return;
        }
    }

    if (G.in_roi) {
        finalize_pending(cur->pc);
        G.pending.valid = true;
        G.pending.insn = *cur;
        G.pending.num_mem = 0;
    } else if (G.in_warmup && cur->is_cond_branch) {
        /* Prime branch predictor state during untimed warmup */
        if (G.pending.valid && G.pending.insn.is_cond_branch) {
            bool actual_taken = (cur->pc != G.pending.insn.next_pc);
            uint32_t idx = (uint32_t)(((G.pending.insn.pc >> 1) ^ G.bhr) & G.bht_mask);
            if (actual_taken) { if (G.bht[idx] < 3) G.bht[idx]++; }
            else              { if (G.bht[idx] > 0) G.bht[idx]--; }
            G.bhr = ((G.bhr << 1) | (actual_taken ? 1U : 0U)) & G.bht_mask;
        }
        G.pending.valid = true;
        G.pending.insn = *cur;
    } else if (G.in_warmup && G.pending.valid && G.pending.insn.is_cond_branch) {
        bool actual_taken = (cur->pc != G.pending.insn.next_pc);
        uint32_t idx = (uint32_t)(((G.pending.insn.pc >> 1) ^ G.bhr) & G.bht_mask);
        if (actual_taken) { if (G.bht[idx] < 3) G.bht[idx]++; }
        else              { if (G.bht[idx] > 0) G.bht[idx]--; }
        G.bhr = ((G.bhr << 1) | (actual_taken ? 1U : 0U)) & G.bht_mask;
        G.pending.valid = false;
    }
}

static void vcpu_mem_cb(unsigned int vcpu_idx, qemu_plugin_meminfo_t info, uint64_t vaddr, void *userdata) {
    (void)vcpu_idx;
    (void)userdata;
    bool is_store = qemu_plugin_mem_is_store(info);
    uint32_t size = 1U << qemu_plugin_mem_size_shift(info);

    if (G.in_roi) {
        if (G.pending.valid && G.pending.num_mem < MAX_PENDING_MEM) {
            int k = G.pending.num_mem++;
            G.pending.mem_vaddr[k] = vaddr;
            G.pending.mem_size[k] = size;
            G.pending.mem_is_store[k] = is_store;
        }
    } else if (G.in_warmup) {
        /* Prime L1d / L2 caches during untimed warmup without counting stats */
        if (is_store) {
            (void)eval_store(vaddr, size, 0, false);
        } else {
            (void)eval_load(vaddr, size, 0, false);
        }
    }
}

static void vcpu_tb_trans(qemu_plugin_id_t id, struct qemu_plugin_tb *tb) {
    (void)id;
    size_t n = qemu_plugin_tb_n_insns(tb);
    for (size_t i = 0; i < n; i++) {
        struct qemu_plugin_insn *insn = qemu_plugin_tb_get_insn(tb, i);
        uint64_t pc = qemu_plugin_insn_vaddr(insn);
        size_t sz = qemu_plugin_insn_size(insn);
        uint8_t buf[8] = {0};
        size_t copied = qemu_plugin_insn_data(insn, buf, (sz < sizeof(buf)) ? sz : sizeof(buf));

        decoded_insn_t *dec = (decoded_insn_t *)malloc(sizeof(decoded_insn_t));
        decode_rv64_insn(buf, copied, pc, dec);

        qemu_plugin_register_vcpu_insn_exec_cb(insn, vcpu_insn_exec_cb, QEMU_PLUGIN_CB_NO_REGS, dec);
        if (dec->op_class == OP_LOAD || dec->op_class == OP_STORE) {
            qemu_plugin_register_vcpu_mem_cb(insn, vcpu_mem_cb, QEMU_PLUGIN_CB_NO_REGS, QEMU_PLUGIN_MEM_RW, NULL);
        }
    }
}

static void plugin_exit(qemu_plugin_id_t id, void *p) {
    (void)id;
    (void)p;
    if (G.in_roi) {
        finalize_pending(0);
        uint64_t end_cyc = (G.prev_retire_cycle > G.dispatch_cycle)
                               ? G.prev_retire_cycle
                               : G.dispatch_cycle;
        G.total_cycles += end_cyc;
        G.in_roi = false;
    }

    double ipc = (G.total_cycles > 0) ? ((double)G.instructions / (double)G.total_cycles) : 0.0;

    FILE *out = stderr;
    if (G.out_path[0] != '\0') {
        FILE *fp = fopen(G.out_path, "w");
        if (fp) out = fp;
    }

    fprintf(
        out,
        "{"
        "\"ok\": %s, "
        "\"profile\": \"%s\", "
        "\"tamper_detected\": %s, "
        "\"tamper_pc\": \"0x%" PRIx64 "\", "
        "\"roi_entries\": %" PRIu64 ", "
        "\"warmup_entries\": %" PRIu64 ", "
        "\"cycles\": %" PRIu64 ", "
        "\"instructions\": %" PRIu64 ", "
        "\"ipc\": %.4f, "
        "\"l1d_hits\": %" PRIu64 ", "
        "\"l1d_misses\": %" PRIu64 ", "
        "\"l2_hits\": %" PRIu64 ", "
        "\"l2_misses\": %" PRIu64 ", "
        "\"dram_accesses\": %" PRIu64 ", "
        "\"sb_forwards\": %" PRIu64 ", "
        "\"branches\": %" PRIu64 ", "
        "\"branch_mispredicts\": %" PRIu64 ", "
        "\"op_counts\": {"
        "\"IntAlu\": %" PRIu64 ", \"IntBitwise\": %" PRIu64 ", \"IntMult\": %" PRIu64 ", "
        "\"IntDiv\": %" PRIu64 ", \"FloatAdd\": %" PRIu64 ", \"FloatMult\": %" PRIu64 ", "
        "\"FloatFMA\": %" PRIu64 ", \"FloatDivSqrt\": %" PRIu64 ", \"Load\": %" PRIu64 ", "
        "\"Store\": %" PRIu64 ", \"Branch\": %" PRIu64 ", \"Other\": %" PRIu64
        "}}\n",
        (!G.tamper_detected && G.roi_entries > 0) ? "true" : "false",
        G.cfg.name,
        G.tamper_detected ? "true" : "false",
        G.tamper_pc,
        G.roi_entries,
        G.warmup_entries,
        G.total_cycles,
        G.instructions,
        ipc,
        G.l1d_hits,
        G.l1d_misses,
        G.l2_hits,
        G.l2_misses,
        G.dram_accesses,
        G.sb_forwards,
        G.branches,
        G.branch_mispredicts,
        G.op_counts[OP_INT_ALU], G.op_counts[OP_INT_BITWISE], G.op_counts[OP_INT_MULT],
        G.op_counts[OP_INT_DIV], G.op_counts[OP_FLOAT_ADD], G.op_counts[OP_FLOAT_MULT],
        G.op_counts[OP_FLOAT_FMA], G.op_counts[OP_FLOAT_DIVSQRT], G.op_counts[OP_LOAD],
        G.op_counts[OP_STORE], G.op_counts[OP_BRANCH], G.op_counts[OP_OTHER]
    );

    if (out != stderr) {
        fclose(out);
    }
}

QEMU_PLUGIN_EXPORT int qemu_plugin_install(
    qemu_plugin_id_t id,
    const qemu_info_t *info,
    int argc,
    char **argv
) {
    (void)info;
    memset(&G, 0, sizeof(G));
    cfg_set_defaults(&G.cfg);

    for (int i = 0; i < argc; i++) {
        char *eq = strchr(argv[i], '=');
        if (!eq) continue;
        size_t klen = (size_t)(eq - argv[i]);
        const char *val = eq + 1;
        if (klen == 7 && strncmp(argv[i], "profile", 7) == 0) {
            if (!load_profile_json(val, &G.cfg)) {
                fprintf(stderr, "perfsim: failed to load profile '%s'\n", val);
                return -1;
            }
        } else if (klen == 3 && strncmp(argv[i], "out", 3) == 0) {
            snprintf(G.out_path, sizeof(G.out_path), "%s", val);
        } else if (klen == 12 && strncmp(argv[i], "roi_enter_pc", 12) == 0) {
            G.roi_enter_pc = strtoull(val, NULL, 0);
        } else if (klen == 11 && strncmp(argv[i], "roi_exit_pc", 11) == 0) {
            G.roi_exit_pc = strtoull(val, NULL, 0);
        } else if (klen == 15 && strncmp(argv[i], "warmup_enter_pc", 15) == 0) {
            G.warmup_enter_pc = strtoull(val, NULL, 0);
        } else if (klen == 14 && strncmp(argv[i], "warmup_exit_pc", 14) == 0) {
            G.warmup_exit_pc = strtoull(val, NULL, 0);
        } else if (klen == 10 && strncmp(argv[i], "cold_cache", 10) == 0) {
            G.cold_cache_on_roi = (strcmp(val, "1") == 0 || strcmp(val, "true") == 0);
        }
    }

    if (G.cfg.rob_size < 1) G.cfg.rob_size = 1;
    if (G.cfg.issue_width < 1) G.cfg.issue_width = 1;
    G.retire_ring = (uint64_t *)calloc(G.cfg.rob_size, sizeof(uint64_t));

    G.sb_count = G.cfg.store_buffer_entries;
    if (G.sb_count > MAX_SB_ENTRIES) G.sb_count = MAX_SB_ENTRIES;

    cache_init(&G.l1d, &G.cfg.l1d);
    cache_init(&G.l2, &G.cfg.l2);

    uint32_t bht_size = 1U << (G.cfg.gshare_bits > 16 ? 16 : G.cfg.gshare_bits);
    G.bht_mask = bht_size - 1;
    G.bht = (uint8_t *)malloc(bht_size);
    memset(G.bht, 1, bht_size); /* weakly not-taken initial state */

    qemu_plugin_register_vcpu_tb_trans_cb(id, vcpu_tb_trans);
    qemu_plugin_register_atexit_cb(id, plugin_exit, NULL);
    return 0;
}
