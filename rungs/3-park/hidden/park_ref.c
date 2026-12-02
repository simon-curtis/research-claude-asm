#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#include "../../1-kernels/hidden/oracle.h"
#include "../../2-pathfind/hidden/oracle.h"

enum { MAXG = 64, QMAX = 16, MAXR = 8, MAXSEG = 512 };
enum { G_FREE, G_WALK, G_LEAVING, G_QUEUED, G_RIDING };
enum { R_IDLE, R_LOADING, R_RUNNING, R_UNLOADING };

static uint8_t input[1 << 18];
static size_t in_len, in_pos;
static uint32_t W, H, R, T;
static uint64_t prng_state;
static char map[64 * 64];
static uint8_t walk[64 * 64];
static uint32_t scratch[2 * 64 * 64];
static uint32_t entrance_cell;
static int trace;
static char out[1 << 24];
static size_t out_len;

struct ride {
    uint32_t cap, dur, price, cell, open;
    struct ratings rating;
    uint32_t state, timer, queue[QMAX], qlen, riders[32], nriders, total_riders, income;
};
static struct ride rides[MAXR];

struct guest {
    uint32_t state, pos, target, money, happiness, nausea;
};
static struct guest guests[MAXG];
static uint32_t spawned, exited, tick;

static void emit(const char *fmt, ...) __attribute__((format(printf, 1, 2)));
#include <stdarg.h>
static void emit(const char *fmt, ...) {
    va_list ap;
    va_start(ap, fmt);
    out_len += (size_t)vsnprintf(out + out_len, sizeof out - out_len, fmt, ap);
    va_end(ap);
}

static int is_space(uint8_t c) { return c == ' ' || c == '\t' || c == '\n' || c == '\r'; }

static const uint8_t *token(size_t *len) {
    while (in_pos < in_len && is_space(input[in_pos])) in_pos++;
    size_t s = in_pos;
    while (in_pos < in_len && !is_space(input[in_pos])) in_pos++;
    *len = in_pos - s;
    return input + s;
}

static int64_t number(void) {
    size_t len;
    const uint8_t *t = token(&len);
    int neg = 0;
    size_t i = 0;
    if (len && t[0] == '-') neg = 1, i = 1;
    uint64_t v = 0;
    for (; i < len; i++) v = v * 10 + (uint64_t)(t[i] - '0');
    return neg ? -(int64_t)v : (int64_t)v;
}

static uint64_t unumber(void) {
    size_t len;
    const uint8_t *t = token(&len);
    uint64_t v = 0;
    for (size_t i = 0; i < len; i++) v = v * 10 + (uint64_t)(t[i] - '0');
    return v;
}

static char ride_letter(uint32_t r) { return (char)('A' + r); }

static void pick_target(uint32_t g) {
    struct guest *gu = &guests[g];
    uint32_t open[MAXR], n = 0;
    for (uint32_t r = 0; r < R; r++)
        if (rides[r].open) open[n++] = r;
    if (n == 0 || gu->happiness < 40 || gu->nausea > 160) {
        gu->state = G_LEAVING;
        if (trace) emit("t %u leaving %u\n", tick, g);
        return;
    }
    uint32_t k = open[ref_prng_next(&prng_state) % n];
    if (gu->money < rides[k].price) {
        gu->state = G_LEAVING;
        if (trace) emit("t %u leaving %u\n", tick, g);
        return;
    }
    gu->target = k;
    gu->state = G_WALK;
}

static void step(struct guest *gu, int32_t r) {
    switch (r & 7) {
        case 0: gu->pos -= W; break;
        case 1: gu->pos += 1; break;
        case 2: gu->pos += W; break;
        case 3: gu->pos -= 1; break;
    }
}

static void rides_phase(void) {
    for (uint32_t r = 0; r < R; r++) {
        struct ride *ri = &rides[r];
        if (ri->state == R_RUNNING) {
            if (--ri->timer == 0) {
                ri->state = R_UNLOADING;
                if (trace) emit("t %u arrive %c\n", tick, ride_letter(r));
            }
        } else if (ri->state == R_UNLOADING) {
            for (uint32_t i = 0; i < ri->nriders; i++) {
                uint32_t g = ri->riders[i];
                struct guest *gu = &guests[g];
                if (trace) emit("t %u unload %u %c\n", tick, g, ride_letter(r));
                gu->pos = ri->cell;
                gu->happiness += ri->rating.excitement / 50;
                if (gu->happiness > 255) gu->happiness = 255;
                gu->nausea += ri->rating.nausea / 64;
                if (gu->nausea > 255) gu->nausea = 255;
                gu->state = G_WALK;
                pick_target(g);
            }
            ri->nriders = 0;
            ri->state = R_IDLE;
            if (trace) emit("t %u idle %c\n", tick, ride_letter(r));
        } else if (ri->state == R_IDLE) {
            if (ri->qlen) {
                ri->state = R_LOADING;
                if (trace) emit("t %u load %c\n", tick, ride_letter(r));
            }
        } else {
            while (ri->nriders < ri->cap && ri->qlen) {
                uint32_t g = ri->queue[0];
                memmove(ri->queue, ri->queue + 1, (ri->qlen - 1) * sizeof *ri->queue);
                ri->qlen--;
                guests[g].money -= ri->price;
                ri->income += ri->price;
                ri->total_riders++;
                ri->riders[ri->nriders++] = g;
                guests[g].state = G_RIDING;
                if (trace) emit("t %u board %u %c\n", tick, g, ride_letter(r));
            }
            ri->state = R_RUNNING;
            ri->timer = ri->dur;
            if (trace) emit("t %u depart %c\n", tick, ride_letter(r));
        }
    }
}

static void free_guest(uint32_t g) {
    guests[g].state = G_FREE;
    exited++;
    if (trace) emit("t %u exit %u\n", tick, g);
}

static void guests_phase(void) {
    for (uint32_t g = 0; g < MAXG; g++) {
        struct guest *gu = &guests[g];
        if (gu->state == G_WALK) {
            struct ride *ri = &rides[gu->target];
            if (gu->pos == ri->cell) {
                if (ri->qlen < QMAX) {
                    ri->queue[ri->qlen++] = g;
                    gu->state = G_QUEUED;
                    if (trace) emit("t %u join %u %c\n", tick, g, ride_letter(gu->target));
                } else {
                    gu->happiness = gu->happiness >= 5 ? gu->happiness - 5 : 0;
                    pick_target(g);
                }
            } else {
                int32_t r = ref_path_next(walk, W, H, gu->pos, ri->cell, scratch);
                if (r < 0) {
                    gu->happiness = gu->happiness >= 10 ? gu->happiness - 10 : 0;
                    pick_target(g);
                } else {
                    step(gu, r);
                }
            }
        } else if (gu->state == G_LEAVING) {
            if (gu->pos == entrance_cell) {
                free_guest(g);
            } else {
                int32_t r = ref_path_next(walk, W, H, gu->pos, entrance_cell, scratch);
                if (r < 0) free_guest(g);
                else step(gu, r);
            }
        }
    }
}

static void spawn_phase(void) {
    if (tick % 4 != 0) return;
    for (uint32_t g = 0; g < MAXG; g++) {
        if (guests[g].state != G_FREE) continue;
        struct guest *gu = &guests[g];
        gu->pos = entrance_cell;
        gu->money = 20 + (uint32_t)(ref_prng_next(&prng_state) % 80);
        gu->happiness = 160;
        gu->nausea = 0;
        gu->state = G_WALK;
        spawned++;
        if (trace) emit("t %u spawn %u\n", tick, g);
        pick_target(g);
        return;
    }
}

#ifdef FRAMES
static uint32_t frame_every;
static void write_frame(void);
#endif

int main(int argc, char **argv) {
    trace = argc >= 2 && strcmp(argv[1], "--trace") == 0;
#ifdef FRAMES
    if (argc >= 3 && strcmp(argv[1], "--frames") == 0) frame_every = (uint32_t)strtoul(argv[2], NULL, 10);
#endif
    ssize_t n;
    while ((n = read(0, input + in_len, sizeof input - in_len)) > 0) in_len += (size_t)n;

    W = (uint32_t)number();
    H = (uint32_t)number();
    for (uint32_t y = 0; y < H; y++) {
        size_t len;
        const uint8_t *row = token(&len);
        for (uint32_t x = 0; x < W; x++) {
            char c = (char)row[x];
            uint32_t cell = y * W + x;
            map[cell] = c;
            walk[cell] = c != '.';
            if (c == '*') entrance_cell = cell;
            if (c >= 'A' && c <= 'H') rides[c - 'A'].cell = cell;
        }
    }
    R = (uint32_t)number();
    static struct seg segs[MAXSEG];
    for (uint32_t r = 0; r < R; r++) {
        struct ride *ri = &rides[r];
        ri->cap = (uint32_t)number();
        ri->dur = (uint32_t)number();
        ri->price = (uint32_t)number();
        uint32_t nseg = (uint32_t)number();
        for (uint32_t i = 0; i < nseg; i++) {
            segs[i].dh = (int16_t)number();
            segs[i].len = (uint16_t)number();
            segs[i].bank = (uint8_t)number();
            segs[i].kind = (uint8_t)number();
            segs[i].pad = 0;
        }
        ref_ride_rate(segs, nseg, &ri->rating);
        ri->open = ri->rating.flags & 1;
    }
    T = (uint32_t)number();
    prng_state = unumber();

    for (tick = 0; tick < T; tick++) {
        rides_phase();
        guests_phase();
        spawn_phase();
#ifdef FRAMES
        if (frame_every && tick % frame_every == 0) write_frame();
#endif
    }
#ifdef FRAMES
    if (frame_every) return 0;
#endif

    uint32_t total = 0, in_park = 0, happy = 0;
    for (uint32_t r = 0; r < R; r++) {
        struct ride *ri = &rides[r];
        if (ri->open)
            emit("ride %c open excitement %u intensity %u nausea %u riders %u income %u\n", ride_letter(r),
                 ri->rating.excitement, ri->rating.intensity, ri->rating.nausea, ri->total_riders, ri->income);
        else
            emit("ride %c closed\n", ride_letter(r));
        total += ri->income;
    }
    for (uint32_t g = 0; g < MAXG; g++)
        if (guests[g].state != G_FREE) in_park++, happy += guests[g].happiness;
    emit("guests spawned %u exited %u in_park %u\n", spawned, exited, in_park);
    emit("income %u\n", total);
    emit("happiness %u\n", happy);
    for (uint32_t y = 0; y < H; y++) {
        for (uint32_t x = 0; x < W; x++) {
            uint32_t cell = y * W + x;
            char c = map[cell];
            if (c == '#' || c == '.') {
                for (uint32_t g = 0; g < MAXG; g++)
                    if ((guests[g].state == G_WALK || guests[g].state == G_LEAVING) && guests[g].pos == cell) { c = '@'; break; }
            }
            out[out_len++] = c;
        }
        out[out_len++] = '\n';
    }
    fwrite(out, 1, out_len, stdout);
    return 0;
}
