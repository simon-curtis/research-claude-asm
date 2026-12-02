#include "oracle.h"

int32_t ref_path_next(const uint8_t *grid, uint32_t w, uint32_t h, uint32_t start, uint32_t goal, uint32_t *scratch) {
    uint32_t cells = w * h;
    if (!(grid[start] & 1) || !(grid[goal] & 1)) return -1;
    if (start == goal) return 4;
    uint32_t *dist = scratch, *queue = scratch + cells;
    for (uint32_t c = 0; c < cells; c++) dist[c] = UINT32_MAX;
    uint32_t head = 0, tail = 0;
    dist[goal] = 0;
    queue[tail++] = goal;
    while (head < tail && dist[start] == UINT32_MAX) {
        uint32_t c = queue[head++], x = c % w, y = c / w;
        uint32_t next[4];
        int count = 0;
        if (y > 0) next[count++] = c - w;
        if (x + 1 < w) next[count++] = c + 1;
        if (y + 1 < h) next[count++] = c + w;
        if (x > 0) next[count++] = c - 1;
        for (int i = 0; i < count; i++) {
            uint32_t n = next[i];
            if ((grid[n] & 1) && dist[n] == UINT32_MAX) {
                dist[n] = dist[c] + 1;
                queue[tail++] = n;
            }
        }
    }
    if (dist[start] == UINT32_MAX) return -1;
    uint32_t d = dist[start], x = start % w, y = start / w;
    int64_t nb[4] = {
        y > 0 ? (int64_t)(start - w) : -1,
        x + 1 < w ? (int64_t)(start + 1) : -1,
        y + 1 < h ? (int64_t)(start + w) : -1,
        x > 0 ? (int64_t)(start - 1) : -1,
    };
    for (int dir = 0; dir < 4; dir++) {
        if (nb[dir] < 0) continue;
        uint32_t n = (uint32_t)nb[dir];
        if (!(grid[n] & 1)) continue;
        if (dist[n] != UINT32_MAX && dist[n] + 1 == d) return (int32_t)((d << 3) | (uint32_t)dir);
    }
    return -1;
}
