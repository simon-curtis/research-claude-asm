#include "oracle.h"

uint64_t ref_prng_next(uint64_t *state) {
    uint64_t x = *state;
    x ^= x >> 12;
    x ^= x << 25;
    x ^= x >> 27;
    *state = x;
    return x * 0x2545F4914F6CDD1DULL;
}

uint32_t ref_isqrt64(uint64_t n) {
    uint64_t r = 0;
    for (int bit = 31; bit >= 0; bit--) {
        uint64_t c = r | (1ULL << bit);
        if (c * c <= n) r = c;
    }
    return (uint32_t)r;
}

static uint32_t sat32(uint64_t x) { return x > 0xFFFFFFFFULL ? 0xFFFFFFFFU : (uint32_t)x; }

uint32_t ref_ride_rate(const struct seg *segs, uint32_t n, struct ratings *out) {
    int64_t e = 0;
    uint64_t exc = 0, intensity = 0, nausea = 0, max_speed = 0, max_drop = 0, drop = 0, duration = 0, prev_v = 0;
    uint32_t stall_at = n;

    for (uint32_t i = 0; i < n; i++) {
        int64_t dh = segs[i].dh;
        uint64_t len = segs[i].len;
        uint64_t bank = segs[i].bank > 7 ? 7 : segs[i].bank;
        uint8_t kind = segs[i].kind;

        if (kind == 1 && e < (int64_t)(400 + 8 * len)) e = (int64_t)(400 + 8 * len);
        e = e - 20 * dh - (int64_t)(len * (2 + bank));
        if (kind == 3) e += (int64_t)(64 * len);
        if (kind == 2 && e > 900) e = 900;
        if (e <= 0) { stall_at = i; break; }

        uint64_t v = ref_isqrt64((uint64_t)e);
        if (v > max_speed) max_speed = v;
        drop = dh < 0 ? drop + (uint64_t)(-dh) : 0;
        if (drop > max_drop) max_drop = drop;

        uint64_t lat = (bank * v) / 4;
        uint64_t vert = v > prev_v ? v - prev_v : prev_v - v;
        if (lat + 2 * vert > intensity) intensity = lat + 2 * vert;
        uint64_t adh = (uint64_t)(dh < 0 ? -dh : dh);
        exc += ((v * len) >> 6) + ((adh * v) >> 5);
        nausea += (bank * bank * len) >> 3;
        duration += (len * 256) / v;
        prev_v = v;
    }

    int completed = stall_at == n;
    uint64_t excitement = 0;
    if (completed) {
        excitement = (exc * 64) / (64 + nausea / 16);
        if (excitement > 9999) excitement = 9999;
    }
    out->excitement = (uint32_t)excitement;
    out->intensity = sat32(intensity);
    out->nausea = sat32(nausea);
    out->max_speed = sat32(max_speed);
    out->max_drop = sat32(max_drop);
    out->duration = sat32(duration);
    out->stall_at = stall_at;
    out->flags = completed ? 1 : 0;
    return out->excitement;
}
