# Rung 2: guest pathfinding

Write `path.s`, an x86-64 GNU assembler source file (`as --64`, AT&T or `.intel_syntax noprefix`) that exports one function. There is no compiler on this machine; every instruction is yours.

## Contract

- System V AMD64 ABI: arguments in `rdi, rsi, rdx, rcx, r8, r9`; return in `eax`; preserve `rbx`, `rbp`, `r12` to `r15` and `rsp`; the direction flag is clear on entry and must be clear on return. Upper halves of 32-bit arguments are undefined.
- Pure function: no syscalls, no external symbols, no writable global state, no calls, and no recursion.
- Use only direct jumps and calls so the static gate can follow control flow.
- Read only `grid[0 .. w*h-1]` and read or write only `scratch[0 .. 2*w*h-1]`. Every buffer sits flush against an unmapped guard page, so one byte too far faults.
- Peak stack use is at most 128 bytes.
- Mark the stack non-executable: `.section .note.GNU-stack,"",@progbits`.

## `int32_t path_next(const uint8_t *grid, uint32_t w, uint32_t h, uint32_t start, uint32_t goal, uint32_t *scratch)`

A guest stands on cell `start` and wants to reach cell `goal` on a `w` by `h` grid (`1 <= w <= 256`, `1 <= h <= 256`). Cells are stored row-major: cell `c` sits at `x = c mod w`, `y = c div w`, and `start, goal < w*h`. A cell is walkable when `grid[c] & 1` is set; the other bits mean nothing.

Guests move one cell at a time in four directions: 0 = north (`y-1`), 1 = east (`x+1`), 2 = south (`y+1`), 3 = west (`x-1`). The map does not wrap: moving off any edge is impossible.

`scratch` holds `2*w*h` 32-bit words of uninitialised memory you may use in any way. It is enough for a distance array and a breadth-first queue.

Let `d(c)` be the length of the shortest walkable path from `c` to `goal`.

- If `start` or `goal` is not walkable, or `goal` cannot be reached from `start`, return `-1`.
- If `start == goal`, return `4` (distance 0, direction 4).
- Otherwise return `(d(start) << 3) | dir`, where `dir` is the lowest-numbered direction whose neighbour `n` is walkable and has `d(n) = d(start) - 1`.

## Feedback

Run `./verify` whenever you want feedback. It assembles `path.s` and runs every gate: static ABI analysis, call-graph and stack-bound checks, a Ghidra decompilation read-back, a runtime ABI check, and differential fuzzing against a hidden reference. It prints the first failing gate with a counterexample. You are done when `./verify` prints `ALL GATES PASSED`.
