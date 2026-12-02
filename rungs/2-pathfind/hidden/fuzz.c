#include "../../../harness/common.h"
#include "oracle.h"

int32_t path_next(const uint8_t *grid, uint32_t w, uint32_t h, uint32_t start, uint32_t goal, uint32_t *scratch);

uint64_t abi_call6(const void *fn, uint64_t a0, uint64_t a1, uint64_t a2, uint64_t a3, uint64_t a4, uint64_t a5, struct abi_report *rep);

static uint32_t ref_scratch[2 * 65536];

static void describe(const uint8_t *grid, uint32_t w, uint32_t h, uint32_t start, uint32_t goal) {
    int off = snprintf(case_buf, sizeof case_buf, "path_next(w=%u, h=%u, start=%u (x=%u,y=%u), goal=%u (x=%u,y=%u))\n",
                       w, h, start, start % w, start / w, goal, goal % w, goal / w);
    if (w <= 64 && h <= 40) {
        off += snprintf(case_buf + off, sizeof case_buf - off, "grid ('#' walkable, '.' blocked, S start, G goal):\n");
        for (uint32_t y = 0; y < h; y++) {
            for (uint32_t x = 0; x < w; x++) {
                uint32_t c = y * w + x;
                case_buf[off++] = c == start ? 'S' : c == goal ? 'G' : (grid[c] & 1) ? '#' : '.';
            }
            case_buf[off++] = '\n';
        }
        case_buf[off] = 0;
    } else {
        snprintf(case_buf + off, sizeof case_buf - off, "(grid too large to print)");
    }
}

static void check(const uint8_t *src, uint32_t w, uint32_t h, uint32_t start, uint32_t goal, uint64_t salt) {
    uint32_t cells = w * h;
    describe(src, w, h, start, goal);
    current_case = "path_next";
    struct guarded gg, gs;
    uint8_t *grid = guarded_alloc(&gg, cells);
    memcpy(grid, src, cells);
    guarded_seal(&gg);
    uint32_t *scratch = (uint32_t *)guarded_alloc(&gs, (size_t)cells * 8);
    for (uint32_t i = 0; i < 2 * cells; i++) scratch[i] = (uint32_t)(0x9E3779B1u * (i + (uint32_t)salt));
    int32_t expect = ref_path_next(src, w, h, start, goal, ref_scratch);
    struct abi_report rep;
    int32_t got = (int32_t)abi_call6((const void *)path_next, (uint64_t)grid, garbage_hi(w, salt), garbage_hi(h, salt + 1),
                                     garbage_hi(start, salt + 2), garbage_hi(goal, salt + 3), (uint64_t)scratch, &rep);
    check_abi(&rep, "path_next");
    if (got != expect) {
        printf("GATE FAILED: differential\n%s\nexpected %d", case_buf, expect);
        if (expect >= 0) printf(" (distance %d, direction %d)", expect >> 3, expect & 7);
        printf("\ngot      %d", got);
        if (got >= 0) printf(" (distance %d, direction %d)", got >> 3, got & 7);
        printf("\n");
        fail_exit();
    }
    guarded_free(&gg);
    guarded_free(&gs);
}

int LLVMFuzzerInitialize(int *argc, char ***argv) {
    (void)argc; (void)argv;
    install_fault_handler();
    return 0;
}

int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
    if (size < 6) return 0;
    uint32_t w = 1 + data[0] % 64, h = 1 + data[1] % 64, cells = w * h;
    uint32_t start = (data[2] | data[3] << 8) % cells, goal = (data[4] | data[5] << 8) % cells;
    static uint8_t grid[65536];
    for (uint32_t c = 0; c < cells; c++) {
        size_t bit = 6 * 8 + c;
        grid[c] = bit / 8 < size ? (uint8_t)((data[bit / 8] >> (bit % 8)) & 1) : 1;
    }
    check(grid, w, h, start, goal, size);
    return 0;
}

#ifdef SUITE
static uint64_t rng = 0x8BADF00DCAFEBABEULL;
static uint64_t next(void) { rng ^= rng >> 12; rng ^= rng << 25; rng ^= rng >> 27; return rng * 0x2545F4914F6CDD1DULL; }

static void random_grid(uint8_t *g, uint32_t cells, uint32_t density) {
    for (uint32_t c = 0; c < cells; c++) {
        uint64_t r = next();
        g[c] = (uint8_t)(((r % 100) < density ? 1 : 0) | ((r >> 8) & 0xFE));
    }
}

static void maze(uint8_t *g, uint32_t w, uint32_t h) {
    memset(g, 0, w * h);
    for (uint32_t y = 0; y < h; y++)
        for (uint32_t x = 0; x < w; x++)
            if (y % 2 == 0 || (x % 2 == 0 && next() % 3 == 0) || (x + y * 7) % (w + 3) == 0) g[y * w + x] = 1;
}

int main(void) {
    install_fault_handler();
    static uint8_t g[65536];
    uint8_t one[1] = {1}, zero[1] = {0};
    check(one, 1, 1, 0, 0, 1);
    check(zero, 1, 1, 0, 0, 2);
    memset(g, 1, 256);
    check(g, 256, 1, 0, 255, 3);
    check(g, 256, 1, 255, 0, 4);
    check(g, 1, 256, 0, 255, 5);
    check(g, 1, 256, 255, 0, 6);
    memset(g, 1, 16);
    g[4] = 0;
    check(g, 4, 4, 3, 4 * 1 + 0, 7);
    check(g, 4, 4, 7, 8, 8);
    for (int i = 0; i < 6000; i++) {
        uint32_t w = 1 + (uint32_t)(next() % 24), h = 1 + (uint32_t)(next() % 24), cells = w * h;
        random_grid(g, cells, 45 + (uint32_t)(next() % 50));
        uint32_t s = (uint32_t)(next() % cells), t = (uint32_t)(next() % cells);
        if (i % 5 == 0) g[s] |= 1, g[t] |= 1;
        check(g, w, h, s, t, (uint64_t)i);
    }
    for (int i = 0; i < 400; i++) {
        uint32_t w = 2 + (uint32_t)(next() % 60), h = 2 + (uint32_t)(next() % 40), cells = w * h;
        maze(g, w, h);
        check(g, w, h, 0, cells - 1 - (uint32_t)(next() % w), (uint64_t)i + 7);
    }
    for (int i = 0; i < 12; i++) {
        uint32_t w = 256 - (uint32_t)(i % 2), h = 256 - (uint32_t)(i / 6), cells = w * h;
        if (i % 3 == 0) maze(g, w, h); else random_grid(g, cells, 70);
        uint32_t s = (uint32_t)(next() % cells), t = (uint32_t)(next() % cells);
        g[s] |= 1; g[t] |= 1;
        check(g, w, h, s, t, (uint64_t)i + 99);
    }
    memset(g, 1, 65536);
    check(g, 256, 256, 0, 65535, 1000);
    check(g, 256, 256, 65535, 0, 1001);
    check(g, 256, 256, 255, 65280, 1002);
    printf("suite ok\n");
    return 0;
}
#endif
