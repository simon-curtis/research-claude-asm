#include <zlib.h>

#include "../../../harness/common.h"
#include "oracle.h"

void render_frame(const struct park_view *view, uint8_t *fb);

static uint8_t expect_fb[FB_BYTES];

static void put32(FILE *f, uint32_t v) {
    uint8_t b[4] = {(uint8_t)(v >> 24), (uint8_t)(v >> 16), (uint8_t)(v >> 8), (uint8_t)v};
    fwrite(b, 1, 4, f);
}

static void chunk(FILE *f, const char *type, const uint8_t *data, uint32_t len) {
    put32(f, len);
    fwrite(type, 1, 4, f);
    if (len) fwrite(data, 1, len, f);
    uLong crc = crc32(0, (const Bytef *)type, 4);
    if (len) crc = crc32(crc, data, len);
    put32(f, (uint32_t)crc);
}

static void write_png(const char *path, const uint8_t *rgb) {
    static uint8_t raw[FB_H * (FB_W * 3 + 1)], packed[FB_H * (FB_W * 3 + 1) + 4096];
    for (int y = 0; y < FB_H; y++) {
        raw[y * (FB_W * 3 + 1)] = 0;
        memcpy(raw + y * (FB_W * 3 + 1) + 1, rgb + y * FB_W * 3, FB_W * 3);
    }
    uLongf plen = sizeof packed;
    compress2(packed, &plen, raw, sizeof raw, 6);
    FILE *f = fopen(path, "wb");
    if (!f) return;
    fwrite("\x89PNG\r\n\x1a\n", 1, 8, f);
    uint8_t ihdr[13] = {0, 0, FB_W >> 8, FB_W & 255, 0, 0, FB_H >> 8, FB_H & 255, 8, 2, 0, 0, 0};
    chunk(f, "IHDR", ihdr, 13);
    chunk(f, "IDAT", packed, (uint32_t)plen);
    chunk(f, "IEND", NULL, 0);
    fclose(f);
}

static void describe(const struct park_view *v) {
    int off = snprintf(case_buf, sizeof case_buf, "view: w=%u h=%u cam=(%d,%d) tick=%u rides=%u ride_state=[%u %u %u %u %u %u %u %u]\nmap:\n",
                       v->w, v->h, v->cam_x, v->cam_y, v->tick, v->rides, v->ride_state[0], v->ride_state[1], v->ride_state[2],
                       v->ride_state[3], v->ride_state[4], v->ride_state[5], v->ride_state[6], v->ride_state[7]);
    if (v->w <= 64 && v->h <= 24) {
        for (uint32_t y = 0; y < v->h; y++) {
            memcpy(case_buf + off, v->map + y * v->w, v->w);
            off += (int)v->w;
            case_buf[off++] = '\n';
        }
    } else {
        off += snprintf(case_buf + off, sizeof case_buf - off, "(map too large to print)\n");
    }
    off += snprintf(case_buf + off, sizeof case_buf - off, "guests (slot:pos/state):");
    for (int g = 0; g < 64 && off < (int)sizeof case_buf - 32; g++)
        if (v->guests[g].state) off += snprintf(case_buf + off, sizeof case_buf - off, " %d:%u/%u", g, v->guests[g].pos, v->guests[g].state);
    case_buf[off] = 0;
}

static void check_aligned(const struct park_view *src, int flush_low) {
    current_case = flush_low ? "render_frame (framebuffer starts at a guard page)" : "render_frame (framebuffer ends at a guard page)";
    struct guarded gv, gf;
    struct park_view *view = (struct park_view *)(flush_low ? guarded_alloc_low : guarded_alloc)(&gv, sizeof *view);
    memcpy(view, src, sizeof *view);
    guarded_seal(&gv);
    uint8_t *fb = (flush_low ? guarded_alloc_low : guarded_alloc)(&gf, FB_BYTES);
    for (int i = 0; i < FB_BYTES; i++) fb[i] = (uint8_t)(i * 151 + 7);
    struct abi_report rep;
    abi_call((const void *)render_frame, (uint64_t)view, (uint64_t)fb, 0, &rep);
    check_abi(&rep, "render_frame");
    if (memcmp(fb, expect_fb, FB_BYTES) != 0) {
        int first = -1, count = 0;
        static uint8_t diff[FB_BYTES];
        for (int i = 0; i < FB_W * FB_H; i++) {
            int same = memcmp(fb + 3 * i, expect_fb + 3 * i, 3) == 0;
            if (!same) {
                count++;
                if (first < 0) first = i;
            }
            diff[3 * i] = same ? expect_fb[3 * i] / 3 : 255;
            diff[3 * i + 1] = same ? expect_fb[3 * i + 1] / 3 : 0;
            diff[3 * i + 2] = same ? expect_fb[3 * i + 2] / 3 : 255;
        }
        const char *ws = getenv("VERIFY_WS");
        char path[4096];
        if (ws) {
            snprintf(path, sizeof path, "%s/expected.png", ws); write_png(path, expect_fb);
            snprintf(path, sizeof path, "%s/got.png", ws); write_png(path, fb);
            snprintf(path, sizeof path, "%s/diff.png", ws); write_png(path, diff);
        }
        const uint8_t *e = expect_fb + 3 * first, *g = fb + 3 * first;
        printf("GATE FAILED: differential\n%d pixels differ. First at (x=%d, y=%d): expected rgb(%u,%u,%u), got rgb(%u,%u,%u)\n%s\n"
               "expected.png, got.png and diff.png are in your directory.\n",
               count, first % FB_W, first / FB_W, e[0], e[1], e[2], g[0], g[1], g[2], case_buf);
        fail_exit();
    }
    guarded_free(&gv);
    guarded_free(&gf);
}

static void check(const struct park_view *src) {
    describe(src);
    ref_render_frame(src, expect_fb);
    check_aligned(src, 0);
    check_aligned(src, 1);
}

static void centre(struct park_view *v) {
    v->cam_x = ((int32_t)(v->w + v->h) * 8 - 640) / 2;
    v->cam_y = ((int32_t)(v->w + v->h) * 4 + 24 - 400) / 2;
}

struct stream {
    const uint8_t *data;
    size_t size, i;
    uint64_t s;
};

static uint32_t next_byte(struct stream *st) {
    if (st->i < st->size) return st->data[st->i++];
    st->s = st->s * 6364136223846793005ULL + 1442695040888963407ULL;
    return (uint32_t)(st->s >> 56);
}

static uint32_t next_u16(struct stream *st) {
    uint32_t lo = next_byte(st);
    return lo | next_byte(st) << 8;
}

static void build(struct park_view *v, const uint8_t *data, size_t size, uint64_t seed) {
    memset(v, 0, sizeof *v);
    struct stream st = {data, size, 0, seed};
#define NEXT() next_byte(&st)
    v->w = 1 + NEXT() % 64;
    v->h = 1 + NEXT() % 64;
    v->rides = 1 + NEXT() % 8;
    for (int r = 0; r < 8; r++) v->ride_state[r] = NEXT() % 5;
    v->tick = next_u16(&st) | (NEXT() % 4 == 0 ? 0xFFFF0000u : 0);
    uint8_t mode = NEXT();
    if (mode % 4 == 0) {
        v->cam_x = (int32_t)(next_u16(&st) % 8193) - 4096;
        v->cam_y = (int32_t)(next_u16(&st) % 8193) - 4096;
    } else {
        centre(v);
        v->cam_x += (int8_t)NEXT();
        v->cam_y += (int8_t)NEXT();
    }
    uint32_t cells = v->w * v->h;
    static const char base[] = "..##";
    for (uint32_t c = 0; c < cells; c++) {
        uint8_t b = NEXT();
        v->map[c] = b % 9 == 0 ? (char)('A' + b % v->rides) : b % 23 == 0 ? '*' : base[b & 3];
    }
    for (uint32_t c = cells; c < 4096; c++) v->map[c] = (char)NEXT();
    for (int g = 0; g < 64; g++) {
        uint8_t b = NEXT();
        v->guests[g].state = b % 6;
        v->guests[g].pos = (uint16_t)(next_u16(&st) % cells);
        v->guests[g].pad = NEXT();
        if (v->guests[g].state > 4) v->guests[g].state = 4;
        if (v->guests[g].state == 0) v->guests[g].pos = (uint16_t)next_u16(&st);
    }
#undef NEXT
}

int LLVMFuzzerInitialize(int *argc, char ***argv) {
    (void)argc; (void)argv;
    install_fault_handler();
    return 0;
}

int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
    static struct park_view v;
    build(&v, data, size, size * 2654435761u);
    check(&v);
    return 0;
}

#ifdef SUITE
int main(void) {
    install_fault_handler();
    static struct park_view v;
    memset(&v, 0, sizeof v);
    v.w = v.h = 1; v.rides = 1; v.map[0] = '.'; centre(&v);
    check(&v);
    v.map[0] = 'A'; v.ride_state[0] = 2; v.guests[5].state = 3; v.guests[5].pos = 0; v.tick = 1234567890;
    check(&v);
    v.tick = 4294967295u; check(&v);
    v.cam_x = 4096; check(&v);
    v.cam_x = -4096; v.cam_y = -4096; check(&v);
    memset(&v, 0, sizeof v);
    v.w = 64; v.h = 64; v.rides = 8; centre(&v);
    for (int c = 0; c < 4096; c++) v.map[c] = (c % 7 == 0) ? (char)('A' + c % 8) : (c % 3 ? '#' : '.');
    v.map[0] = '*';
    for (int g = 0; g < 64; g++) { v.guests[g].state = (uint8_t)(1 + g % 4); v.guests[g].pos = (uint16_t)(g * 61 % 4096); }
    for (int r = 0; r < 8; r++) v.ride_state[r] = (uint8_t)(r % 5);
    check(&v);
    v.cam_x = 0; v.cam_y = 0; check(&v);
    memset(&v, 0, sizeof v);
    v.w = 3; v.h = 2; v.rides = 2; memcpy(v.map, "*A#B..", 6); centre(&v);
    for (int g = 0; g < 64; g++) { v.guests[g].state = (uint8_t)(1 + g % 3); v.guests[g].pos = (uint16_t)(g % 6); }
    check(&v);
    uint8_t buf[600];
    uint64_t s = 99;
    for (int i = 0; i < 1500; i++) {
        for (size_t k = 0; k < sizeof buf; k++) buf[k] = (uint8_t)((s = s * 6364136223846793005ULL + 1442695040888963407ULL) >> 56);
        build(&v, buf, sizeof buf, (uint64_t)i);
        check(&v);
    }
    printf("suite ok\n");
    return 0;
}
#endif
