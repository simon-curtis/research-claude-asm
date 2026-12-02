#include "oracle.h"

typedef struct { uint8_t r, g, b; } rgb;

static const rgb SKY = {28, 30, 46}, GRASS_LIGHT = {74, 140, 72}, GRASS_DARK = {66, 128, 66}, PATH = {176, 164, 140},
                 ENTRANCE = {214, 92, 62}, SKIN = {240, 196, 160}, LEGS = {60, 60, 70}, TEXT = {240, 240, 240};
static const rgb RIDE[5] = {{90, 120, 200}, {232, 196, 64}, {226, 80, 140}, {96, 200, 186}, {128, 128, 128}};
static const rgb GUEST[4] = {{0, 0, 0}, {250, 250, 250}, {150, 150, 160}, {255, 214, 120}};
static const int START[8] = {6, 4, 2, 0, 0, 2, 4, 6}, LEN[8] = {4, 8, 12, 16, 16, 12, 8, 4};
static const char SPRITE[7][5] = {".HH.", ".HH.", "BBBB", ".BB.", ".BB.", "L..L", "L..L"};
static const char FONT[10][16] = {"111101101101111", "010110010010111", "111001111100111", "111001111001111",
                                     "101101111001001", "111100111001111", "111100111101111", "111001010010010",
                                     "111101111101111", "111101111001111"};

static void plot(uint8_t *fb, int64_t px, int64_t py, rgb c) {
    if (px < 0 || px >= FB_W || py < 0 || py >= FB_H) return;
    uint8_t *p = fb + 3 * (py * FB_W + px);
    p[0] = c.r; p[1] = c.g; p[2] = c.b;
}

static void diamond(uint8_t *fb, int64_t sx, int64_t sy, rgb c) {
    for (int r = 0; r < 8; r++)
        for (int k = 0; k < LEN[r]; k++) plot(fb, sx + START[r] + k, sy + r, c);
}

static int top(int c) {
    for (int r = 0; r < 8; r++) if (c >= START[r] && c < START[r] + LEN[r]) return r;
    return -1;
}

static int bottom(int c) {
    for (int r = 7; r >= 0; r--) if (c >= START[r] && c < START[r] + LEN[r]) return r;
    return -1;
}

void ref_render_frame(const struct park_view *v, uint8_t *fb) {
    for (int i = 0; i < FB_W * FB_H; i++) fb[3 * i] = SKY.r, fb[3 * i + 1] = SKY.g, fb[3 * i + 2] = SKY.b;
    int32_t w = (int32_t)v->w, h = (int32_t)v->h;
    for (int32_t s = 0; s <= (w - 1) + (h - 1); s++) {
        int32_t x0 = s - (h - 1) > 0 ? s - (h - 1) : 0, x1 = s < w - 1 ? s : w - 1;
        for (int32_t x = x0; x <= x1; x++) {
            int32_t y = s - x;
            int64_t sx = (int32_t)((x - y) * 8 + (h - 1) * 8 - v->cam_x);
            int64_t sy = (int32_t)((x + y) * 4 + 24 - v->cam_y);
            char ch = v->map[y * w + x];
            if (ch == '.') diamond(fb, sx, sy, (((x >> 1) + (y >> 1)) & 1) ? GRASS_DARK : GRASS_LIGHT);
            else if (ch == '*') diamond(fb, sx, sy, ENTRANCE);
            else diamond(fb, sx, sy, PATH);
            if (ch >= 'A' && ch <= 'H') {
                rgb c = RIDE[v->ride_state[ch - 'A']];
                rgb left = {(uint8_t)(c.r * 3 >> 2), (uint8_t)(c.g * 3 >> 2), (uint8_t)(c.b * 3 >> 2)};
                rgb right = {(uint8_t)(c.r >> 1), (uint8_t)(c.g >> 1), (uint8_t)(c.b >> 1)};
                for (int col = 0; col < 16; col++)
                    for (int r = top(col) - 12; r <= bottom(col); r++) plot(fb, sx + col, sy + r, col < 8 ? left : right);
                diamond(fb, sx, sy - 12, c);
            }
            uint32_t cell = (uint32_t)(y * w + x);
            for (int g = 0; g < 64; g++) {
                uint8_t st = v->guests[g].state;
                if (st < 1 || st > 3 || v->guests[g].pos != cell) continue;
                int64_t gx = sx + 3 + 2 * (g & 3), gy = sy - 3 + ((g >> 2) & 1);
                for (int r = 0; r < 7; r++)
                    for (int k = 0; k < 4; k++) {
                        char p = SPRITE[r][k];
                        if (p == 'H') plot(fb, gx + k, gy + r, SKIN);
                        else if (p == 'L') plot(fb, gx + k, gy + r, LEGS);
                        else if (p == 'B') plot(fb, gx + k, gy + r, GUEST[st]);
                    }
            }
        }
    }
    char digits[16];
    int n = 0;
    uint32_t t = v->tick;
    do { digits[n++] = (char)('0' + t % 10); t /= 10; } while (t);
    for (int k = 0; k < n; k++) {
        const char *glyph = FONT[digits[n - 1 - k] - '0'];
        for (int r = 0; r < 5; r++)
            for (int c = 0; c < 3; c++)
                if (glyph[r * 3 + c] == '1')
                    for (int dy = 0; dy < 2; dy++)
                        for (int dx = 0; dx < 2; dx++) plot(fb, 4 + 8 * k + 2 * c + dx, 4 + 2 * r + dy, TEXT);
    }
}
