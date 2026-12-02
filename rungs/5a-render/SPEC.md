# Rung 5a: the isometric renderer

Write `render.s`, an x86-64 GNU assembler source file (`as --64`, AT&T or `.intel_syntax noprefix`) that exports one function, `render_frame`. There is no compiler on this machine; every instruction is yours. You may write internal helper functions.

```
void render_frame(const struct park_view *view, uint8_t *fb);
```

It draws one isometric frame of a theme park into `fb`, a 640 by 400 framebuffer of 24-bit RGB pixels. The buffer is 768000 bytes, row-major, with the top-left pixel first: the pixel at `(px, py)` occupies bytes `3*(py*640 + px)` to `+2` as red, green, blue. Every pixel must be written; the buffer holds garbage on entry.

## Contract

- System V AMD64 ABI for `render_frame` and for every helper: arguments in order in `rdi, rsi, rdx, rcx, r8, r9`; preserve `rbx`, `rbp`, `r12` to `r15`; keep `rsp` 16-byte aligned at every `call`; the direction flag is clear on entry and must be clear on return.
- Pure function: no syscalls, no external symbols, no writable global state, no recursion. Read-only tables in `.rodata` or `.text` are fine.
- Your object is linked into a position-independent executable, so address your tables RIP-relative (`lea rax, [rip + table]`), not as absolute 32-bit addresses.
- Use only direct jumps and calls, so the static gate can follow control flow. No jump tables.
- Read only the `park_view` bytes and write only the 768000 framebuffer bytes. Both buffers sit flush against unmapped guard pages, so one byte too far faults. The view is read-only.
- Peak stack use across your call graph must be at most 512 bytes.
- Mark the stack non-executable: `.section .note.GNU-stack,"",@progbits`.

## The view

All fields are little-endian.

```
struct park_view {                 // 4384 bytes
    uint32_t w, h;                 // +0, +4      map size, 1..64 each
    int32_t  cam_x, cam_y;         // +8, +12     camera offset in pixels, -4096..4096
    uint32_t tick;                 // +16
    uint32_t rides;                // +20         number of rides R, 1..8
    uint8_t  ride_state[8];        // +24         per ride: 0 idle, 1 loading, 2 running, 3 unloading, 4 closed
    struct {                       // +32         64 guest slots, 4 bytes each
        uint16_t pos;              //   +0        cell index y*w + x, < w*h when state != 0
        uint8_t  state;            //   +2        0 free, 1 walk, 2 leaving, 3 queued, 4 riding
        uint8_t  pad;              //   +3        ignore
    } guests[64];
    char map[4096];                // +288        row-major, w*h characters used, row stride w
};
```

Map characters: `.` is grass, `#` is path, `*` is the park entrance, and `A` + i is the entrance tile of ride i (i < R). No other characters occur.

## Palette

| Name | RGB |
|---|---|
| sky | 28, 30, 46 |
| grass light | 74, 140, 72 |
| grass dark | 66, 128, 66 |
| path | 176, 164, 140 |
| entrance | 214, 92, 62 |
| ride idle | 90, 120, 200 |
| ride loading | 232, 196, 64 |
| ride running | 226, 80, 140 |
| ride unloading | 96, 200, 186 |
| ride closed | 128, 128, 128 |
| guest walk | 250, 250, 250 |
| guest leaving | 150, 150, 160 |
| guest queued | 255, 214, 120 |
| skin | 240, 196, 160 |
| legs | 60, 60, 70 |
| text | 240, 240, 240 |

## Geometry

A tile is drawn inside a 16 by 8 pixel box whose top-left corner, for map cell `(x, y)`, is

```
sx = (x - y) * 8 + (h - 1) * 8 - cam_x
sy = (x + y) * 4 + 24 - cam_y
```

computed in signed 32-bit arithmetic. The tile's **diamond** covers, in box row `r` (0 to 7), the columns `start(r)` to `start(r) + len(r) - 1`:

| r | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|---|
| start | 6 | 4 | 2 | 0 | 0 | 2 | 4 | 6 |
| len | 4 | 8 | 12 | 16 | 16 | 12 | 8 | 4 |

For box column `c` (0 to 15), `top(c)` is the smallest row whose span covers `c` and `bottom(c)` the largest.

Every pixel write below is **clipped**: a pixel outside `0 <= px < 640`, `0 <= py < 400` is skipped. Later writes overwrite earlier ones.

## Drawing order (painter's algorithm)

1. Fill the whole framebuffer with **sky**.
2. Visit the cells back to front: for `s = 0, 1, ..., (w-1) + (h-1)`, and within each `s` for `x` ascending from `max(0, s - (h-1))` to `min(w-1, s)`, with `y = s - x`. For each cell `(x, y)` with character `ch`, do steps a to c.

   **a. Ground.** Fill the diamond at `(sx, sy)` with:
   - **grass dark** if `ch` is `.` and `((x >> 1) + (y >> 1))` is odd; **grass light** if `ch` is `.` and it is even
   - **entrance** for `*`
   - **path** for `#` and for ride letters

   **b. Ride block** (ride letters only). Let `C = (R, G, B)` be the colour for the ride's `ride_state`: idle, loading, running, unloading or closed.
   - **Sides.** For each column `c` from 0 to 15, fill rows `top(c) - 12` to `bottom(c)`, inclusive and relative to `sy`, at `px = sx + c`. Columns `c < 8` use `(R*3 >> 2, G*3 >> 2, B*3 >> 2)` and columns `c >= 8` use `(R >> 1, G >> 1, B >> 1)`.
   - **Top.** Fill the diamond at `(sx, sy - 12)` with `C`.

   **c. Guests.** For each guest slot `g` from 0 to 63 whose `state` is 1, 2 or 3 and whose `pos` is this cell, draw the guest sprite with its top-left at `(sx + 3 + 2*(g & 3), sy - 3 + ((g >> 2) & 1))`. The sprite is 4 pixels wide and 7 tall:

   ```
   .HH.
   .HH.
   BBBB
   .BB.
   .BB.
   L..L
   L..L
   ```

   `.` is transparent (leave the pixel as it is), `H` is **skin**, `L` is **legs**, and `B` is **guest walk**, **guest leaving** or **guest queued** for states 1, 2 and 3.
3. **Tick counter.** Write `tick` in decimal, with no leading zeros, in **text** colour. Each digit is a 3 by 5 glyph drawn at scale 2: every glyph pixel becomes a 2 by 2 block. Digit `k` (0-based from the left) starts at `px = 4 + 8*k`, `py = 4`. Glyph rows, top to bottom, with `1` meaning a set pixel and the leftmost character the leftmost column:

   | digit | rows |
   |---|---|
   | 0 | 111 101 101 101 111 |
   | 1 | 010 110 010 010 111 |
   | 2 | 111 001 111 100 111 |
   | 3 | 111 001 111 001 111 |
   | 4 | 101 101 111 001 001 |
   | 5 | 111 100 111 001 111 |
   | 6 | 111 100 111 101 111 |
   | 7 | 111 001 010 010 010 |
   | 8 | 111 101 111 101 111 |
   | 9 | 111 101 111 001 111 |

   Unset glyph pixels are transparent. The tick counter is clipped like everything else.

## Feedback

Run `./verify` whenever you want feedback. It assembles `render.s` and runs every gate: static ABI analysis, call-graph and stack-bound checks, a Ghidra decompilation read-back, a runtime ABI check, and a pixel-exact differential against a hidden reference renderer on edge-case and random views, followed by coverage-guided fuzzing. On a pixel mismatch it writes `expected.png`, `got.png` and `diff.png` (differing pixels in magenta) to this directory, so you can look at them. You are done when `./verify` prints `ALL GATES PASSED`.
