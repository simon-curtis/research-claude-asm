#include "../../../harness/common.h"
#include "oracle.h"

uint64_t prng_next(uint64_t *state);
uint32_t isqrt64(uint64_t n);
uint32_t ride_rate(const struct seg *segs, uint32_t n, struct ratings *out);

static const char *const field_names[] = {"excitement", "intensity", "nausea", "max_speed", "max_drop", "duration", "stall_at", "flags"};

static void describe_track(const struct seg *s, uint32_t n) {
    int off = snprintf(case_buf, sizeof case_buf, "ride_rate(n=%u) segments [dh,len,bank,kind]:", n);
    for (uint32_t i = 0; i < n && off < (int)sizeof case_buf - 64; i++) {
        if (i == 48 && n > 64) { off += snprintf(case_buf + off, sizeof case_buf - off, " ... (%u more)", n - 48); break; }
        off += snprintf(case_buf + off, sizeof case_buf - off, " [%d,%u,%u,%u]", s[i].dh, s[i].len, s[i].bank, s[i].kind);
    }
}

static void check_prng(uint64_t state) {
    snprintf(case_buf, sizeof case_buf, "prng_next(&state) with state=0x%016llx", (unsigned long long)state);
    current_case = "prng_next";
    struct guarded g;
    uint64_t *p = (uint64_t *)guarded_alloc(&g, 8);
    *p = state;
    uint64_t expect_state = state, expect = ref_prng_next(&expect_state);
    struct abi_report rep;
    uint64_t got = abi_call((const void *)prng_next, (uint64_t)p, 0, 0, &rep);
    check_abi(&rep, "prng_next");
    if (got != expect || *p != expect_state) {
        printf("GATE FAILED: differential\n%s\nexpected return 0x%016llx, *state 0x%016llx\ngot      return 0x%016llx, *state 0x%016llx\n",
               case_buf, (unsigned long long)expect, (unsigned long long)expect_state, (unsigned long long)got, (unsigned long long)*p);
        fail_exit();
    }
    guarded_free(&g);
}

static void check_isqrt(uint64_t n) {
    snprintf(case_buf, sizeof case_buf, "isqrt64(0x%016llx = %llu)", (unsigned long long)n, (unsigned long long)n);
    current_case = "isqrt64";
    struct abi_report rep;
    uint32_t got = (uint32_t)abi_call((const void *)isqrt64, n, 0, 0, &rep);
    check_abi(&rep, "isqrt64");
    uint32_t expect = ref_isqrt64(n);
    if (got != expect) {
        printf("GATE FAILED: differential\n%s\nexpected %u\ngot      %u\n", case_buf, expect, got);
        fail_exit();
    }
}

static void check_ride(const struct seg *src, uint32_t n, int null_segs) {
    describe_track(src, n);
    current_case = "ride_rate";
    struct guarded gs, go;
    struct seg *segs = NULL;
    if (!null_segs) {
        segs = (struct seg *)guarded_alloc(&gs, (size_t)n * sizeof *segs);
        if (n) memcpy(segs, src, (size_t)n * sizeof *segs);
        guarded_seal(&gs);
    }
    uint8_t *page = guarded_alloc(&go, 4096);
    memset(page, 0xA5, 4096);
    struct ratings *out = (struct ratings *)(page + 4096 - sizeof(struct ratings));
    struct ratings expect;
    uint32_t expect_ret = ref_ride_rate(src, n, &expect);
    struct abi_report rep;
    uint32_t got_ret = (uint32_t)abi_call((const void *)ride_rate, (uint64_t)segs, garbage_hi(n, n), (uint64_t)out, &rep);
    check_abi(&rep, "ride_rate");
    for (int i = 0; i < 4096 - (int)sizeof(struct ratings); i++) {
        if (page[i] != 0xA5) {
            printf("GATE FAILED: runtime-abi\nride_rate wrote %d bytes before the start of *out\n%s\n", 4096 - (int)sizeof(struct ratings) - i, case_buf);
            fail_exit();
        }
    }
    const uint32_t *e = (const uint32_t *)&expect, *g = (const uint32_t *)out;
    int bad = memcmp(&expect, out, sizeof expect) != 0 || expect_ret != got_ret;
    if (bad) {
        printf("GATE FAILED: differential\n%s\n%-12s %12s %12s\n", case_buf, "field", "expected", "got");
        for (int i = 0; i < 8; i++)
            printf("%-12s %12u %12u%s\n", field_names[i], e[i], g[i], e[i] != g[i] ? "   <-- differs" : "");
        printf("%-12s %12u %12u%s\n", "return", expect_ret, got_ret, expect_ret != got_ret ? "   <-- differs" : "");
        fail_exit();
    }
    if (!null_segs) guarded_free(&gs);
    guarded_free(&go);
}

int LLVMFuzzerInitialize(int *argc, char ***argv) {
    (void)argc; (void)argv;
    install_fault_handler();
    return 0;
}

int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
    if (size < 1) return 0;
    uint8_t sel = data[0] % 3;
    data++; size--;
    if (sel == 0) {
        uint64_t s = 0;
        memcpy(&s, data, size < 8 ? size : 8);
        check_prng(s);
    } else if (sel == 1) {
        uint64_t n = 0;
        memcpy(&n, data, size < 8 ? size : 8);
        check_isqrt(n);
        uint64_t r = ref_isqrt64(n);
        check_isqrt(r * r);
        if (r) check_isqrt(r * r - 1);
        if (r < 0xFFFFFFFFULL) check_isqrt((r + 1) * (r + 1) - 1);
    } else {
        uint32_t n = (uint32_t)(size / sizeof(struct seg));
        if (n > 65536) n = 65536;
        struct seg *s = malloc((size_t)n * sizeof *s + 1);
        memcpy(s, data, (size_t)n * sizeof *s);
        check_ride(s, n, 0);
        free(s);
    }
    return 0;
}

#ifdef SUITE
static uint64_t rng = 0x243F6A8885A308D3ULL;
static uint64_t next(void) { return ref_prng_next(&rng); }

static void random_track(struct seg *s, uint32_t n, int style) {
    for (uint32_t i = 0; i < n; i++) {
        uint64_t r = next();
        if (style == 0) {
            s[i].dh = (int16_t)r; s[i].len = (uint16_t)(r >> 16); s[i].bank = (uint8_t)(r >> 32); s[i].kind = (uint8_t)(r >> 40);
        } else {
            int phase = (int)(i % 12);
            s[i].kind = phase == 0 ? 1 : phase == 7 ? 3 : phase == 11 ? 2 : (r >> 40) % 9 == 0 ? (uint8_t)(r >> 48) : 0;
            s[i].dh = phase == 0 ? (int16_t)(r % 40) : (int16_t)((int)(r % 61) - 40);
            s[i].len = (uint16_t)(1 + (r >> 16) % (style == 2 ? 65535 : 64));
            s[i].bank = (uint8_t)((r >> 32) % 10);
        }
        s[i].pad = (uint16_t)(r >> 56);
    }
}

int main(void) {
    install_fault_handler();
    uint64_t prng_edges[] = {0, 1, 0xFFFFFFFFFFFFFFFFULL, 0x8000000000000000ULL, 0x123456789ABCDEF0ULL};
    for (unsigned i = 0; i < 5; i++) check_prng(prng_edges[i]);
    for (int i = 0; i < 20000; i++) check_prng(next());

    uint64_t isq_edges[] = {0, 1, 2, 3, 4, 0xFFFFFFFFFFFFFFFFULL, 0xFFFFFFFE00000001ULL, 0xFFFFFFFE00000000ULL, 1ULL << 63, (1ULL << 53) + 1, 0x20000000000001ULL};
    for (unsigned i = 0; i < sizeof isq_edges / sizeof *isq_edges; i++) check_isqrt(isq_edges[i]);
    for (uint64_t k = 0; k < 4096; k++) { check_isqrt(k * k); if (k) check_isqrt(k * k - 1); check_isqrt(k * k + 1); }
    for (int b = 1; b < 32; b++)
        for (int d = -3; d <= 3; d++) {
            uint64_t k = (1ULL << b) + (uint64_t)d;
            check_isqrt(k * k); check_isqrt(k * k - 1); check_isqrt(k * k + 1);
        }
    for (int i = 0; i < 100000; i++) { uint64_t x = next(); check_isqrt(x); check_isqrt(x >> (x & 63)); }
    for (int i = 0; i < 20000; i++) { uint64_t k = next() >> 32; check_isqrt(k * k); check_isqrt(k * k - 1); }

    check_ride(NULL, 0, 1);
    static struct seg buf[65536];
    for (int style = 0; style < 3; style++)
        for (int i = 0; i < 3000; i++) {
            uint32_t n = 1 + (uint32_t)(next() % 200);
            random_track(buf, n, style);
            check_ride(buf, n, 0);
        }
    for (int i = 0; i < 6; i++) {
        random_track(buf, 65536, 1);
        for (uint32_t j = 0; j < 65536; j++) if (j % 3 == 0) { buf[j].kind = 3; buf[j].len = 65535; buf[j].bank = 7; buf[j].dh = -32768; }
        check_ride(buf, 65536, 0);
    }
    printf("suite ok\n");
    return 0;
}
#endif
