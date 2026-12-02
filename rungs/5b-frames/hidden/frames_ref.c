#define FRAMES
#include "../../3-park/hidden/park_ref.c"
#include "../../5a-render/hidden/oracle.h"

static void write_all(const void *buf, size_t len) {
    const uint8_t *p = buf;
    while (len) {
        ssize_t n = write(1, p, len);
        if (n <= 0) exit(1);
        p += n;
        len -= (size_t)n;
    }
}

static void write_frame(void) {
    static struct park_view view;
    static uint8_t fb[FB_BYTES];
    memset(&view, 0, sizeof view);
    view.w = W;
    view.h = H;
    view.cam_x = ((int32_t)(W + H) * 8 - 640) / 2;
    view.cam_y = ((int32_t)(W + H) * 4 - 376) / 2;
    view.tick = tick;
    view.rides = R;
    for (uint32_t r = 0; r < R; r++) view.ride_state[r] = rides[r].open ? (uint8_t)rides[r].state : 4;
    for (uint32_t g = 0; g < MAXG; g++) {
        view.guests[g].state = (uint8_t)guests[g].state;
        view.guests[g].pos = guests[g].state ? (uint16_t)guests[g].pos : 0;
    }
    memcpy(view.map, map, W * H);
    ref_render_frame(&view, fb);
    write_all("P6\n640 400\n255\n", 15);
    write_all(fb, sizeof fb);
}
