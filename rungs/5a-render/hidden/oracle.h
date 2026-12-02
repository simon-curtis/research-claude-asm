#pragma once
#include <stdint.h>

enum { FB_W = 640, FB_H = 400, FB_BYTES = FB_W * FB_H * 3 };

struct guest_view {
    uint16_t pos;
    uint8_t state;
    uint8_t pad;
};

struct park_view {
    uint32_t w, h;
    int32_t cam_x, cam_y;
    uint32_t tick;
    uint32_t rides;
    uint8_t ride_state[8];
    struct guest_view guests[64];
    char map[4096];
};

_Static_assert(sizeof(struct park_view) == 4384, "park_view layout");

void ref_render_frame(const struct park_view *view, uint8_t *fb);
