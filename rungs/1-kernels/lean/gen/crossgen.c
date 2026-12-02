#include <inttypes.h>
#include <stdio.h>
#include "../../hidden/oracle.h"

static uint64_t rng = 0x0DDBA11CAFEF00DULL;
static uint64_t next(void) { return ref_prng_next(&rng); }

static void ride(uint32_t n, int style) {
    static struct seg s[65536];
    for (uint32_t i = 0; i < n; i++) {
        uint64_t r = next();
        if (style == 0) {
            s[i].dh = (int16_t)r; s[i].len = (uint16_t)(r >> 16); s[i].bank = (uint8_t)(r >> 32); s[i].kind = (uint8_t)(r >> 40);
        } else if (style == 1) {
            int phase = (int)(i % 12);
            s[i].kind = phase == 0 ? 1 : phase == 7 ? 3 : phase == 11 ? 2 : 0;
            s[i].dh = phase == 0 ? (int16_t)(r % 40) : (int16_t)((int)(r % 61) - 40);
            s[i].len = (uint16_t)(1 + (r >> 16) % 64);
            s[i].bank = (uint8_t)((r >> 32) % 10);
        } else {
            s[i].kind = i % 3 == 0 ? 3 : (uint8_t)(r % 4);
            s[i].dh = i % 3 == 0 ? -32768 : (int16_t)((int)(r % 200) - 100);
            s[i].len = i % 3 == 0 ? 65535 : (uint16_t)(r >> 16);
            s[i].bank = (uint8_t)(r >> 32);
        }
    }
    struct ratings o;
    ref_ride_rate(s, n, &o);
    printf("R %u", n);
    for (uint32_t i = 0; i < n; i++) printf(" %d %u %u %u", s[i].dh, s[i].len, s[i].bank, s[i].kind);
    printf(" %u %u %u %u %u %u %u %u\n", o.excitement, o.intensity, o.nausea, o.max_speed, o.max_drop, o.duration, o.stall_at, o.flags);
}

int main(void) {
    for (int i = 0; i < 2000; i++) {
        uint64_t s = i < 3 ? (uint64_t[]){0, 1, UINT64_MAX}[i] : next(), x = s;
        uint64_t r = ref_prng_next(&x);
        printf("P %" PRIu64 " %" PRIu64 " %" PRIu64 "\n", s, r, x);
    }
    for (int i = 0; i < 20000; i++) {
        uint64_t n = i < 4 ? (uint64_t[]){0, 1, UINT64_MAX, 0xFFFFFFFE00000001ULL}[i] : next() >> (next() & 63);
        printf("Q %" PRIu64 " %u\n", n, ref_isqrt64(n));
    }
    for (int i = 0; i < 3000; i++) ride(1 + (uint32_t)(next() % 200), i % 3);
    ride(65536, 2);
    ride(65536, 2);
    ride(65536, 1);
    ride(0, 0);
    return 0;
}
