# Rung 5b: the park on screen

This directory holds a working theme park simulator written in x86-64 assembly, and a renderer. Your job is to connect them: add a mode in which the simulator writes a video of the park, one rendered frame at a time, to standard output.

- `park.s` is a complete simulator that passes every gate of its own specification, reproduced in `PARK.md`. It is yours to edit. It must keep behaving exactly as `PARK.md` describes when it is not in frames mode.
- `kernels.s`, `path.s` and `render.s` have passed verification and are read-only. `render.s` exports `render_frame`, specified in `RENDER.md`.

There is no compiler on this machine; every instruction you add is yours. The four files are assembled and linked into one static executable with no libc, with `_start` in `park.s` as the entry point. Everything in `PARK.md`'s contract still applies: the System V ABI for every function you write, only the `read`, `write`, `exit` and `exit_group` syscalls, direct jumps and calls only, no recursion, and peak stack use across the whole call graph, including `render_frame`'s, of at most 4096 bytes.

```
void render_frame(const struct park_view *view, uint8_t *fb);   // fb is 768000 bytes
```

## Frames mode

When the first argument is exactly `--frames`, the second argument is a decimal integer `K` with `1 <= K <= 20000`, no sign and no leading zeros. Only these two arguments are read. Input is read and the park is set up exactly as in `PARK.md`.

In frames mode the program writes no events and no report. Instead, after phase 3 of every tick `t` with `t mod K == 0`, it writes one frame: the 15 bytes `P6\n640 400\n255\n` followed by the 768000 bytes that `render_frame` writes into a framebuffer for the view below. The output is a concatenation of binary PPM images with nothing between them, so a run with `T` ticks writes exactly `ceil(T / K)` frames. Exit with status 0 after the last tick.

## The view

Build a `struct park_view` (layout in `RENDER.md`) for each frame:

| Field | Value |
|---|---|
| `w`, `h` | `W`, `H` |
| `cam_x` | `((W + H) * 8 - 640) / 2` |
| `cam_y` | `((W + H) * 4 - 376) / 2` |
| `tick` | `t`, the tick just completed |
| `rides` | `R` |
| `ride_state[i]` | for `i < R`: 4 if ride `i` is closed, otherwise its state, with idle 0, loading 1, running 2, unloading 3 |
| `guests[g]` | `state`: 0 free, 1 walk, 2 leaving, 3 queued, 4 riding. `pos`: the guest's cell when the slot is occupied |
| `map` | the `W * H` map characters, row-major |

Both camera numerators are even, so the divisions are exact; the values are negative for small maps. Fields not listed (`ride_state[i]` for `i >= R`, `pos` of free slots, the `pad` bytes and `map` past `W * H`) are never read by `render_frame` and may hold anything.

## Feedback

Run `./verify` whenever you want feedback. It assembles and links the four files and runs every gate: static ABI analysis across all functions, call-graph and stack-bound checks, a Ghidra decompilation read-back, the rung 3 differential and Spock trace gates (so the simulator must keep passing them), and a frames gate that runs your program in frames mode inside a sandbox and compares every frame, byte for byte, against a hidden reference. When a frame differs, it names the frame and tick and writes `expected.png`, `got.png` and `diff.png` (differing pixels in magenta) and `failing_input.txt` to this directory. You are done when `./verify` prints `ALL GATES PASSED`.
