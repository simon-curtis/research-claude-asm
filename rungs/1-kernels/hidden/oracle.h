#pragma once
#include <stdint.h>

struct seg {
    int16_t dh;
    uint16_t len;
    uint8_t bank;
    uint8_t kind;
    uint16_t pad;
};

struct ratings {
    uint32_t excitement, intensity, nausea, max_speed, max_drop, duration, stall_at, flags;
};

uint64_t ref_prng_next(uint64_t *state);
uint32_t ref_isqrt64(uint64_t n);
uint32_t ref_ride_rate(const struct seg *segs, uint32_t n, struct ratings *out);
