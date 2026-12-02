# Rung 3: the park

Write `park.s`, an x86-64 GNU assembler source file (`as --64`, AT&T or `.intel_syntax noprefix`). It is linked with `kernels.s` and `path.s` into a static Linux executable with no libc. Your file provides the entry point `_start`. There is no compiler on this machine; every instruction is yours.

`kernels.s` and `path.s` are already in this directory. They have passed verification and are read-only. Their functions follow the System V ABI:

```
uint64_t prng_next(uint64_t *state);
uint32_t ride_rate(const struct seg *segs, uint32_t n, struct ratings *out);   // see below
int32_t  path_next(const uint8_t *grid, uint32_t w, uint32_t h, uint32_t start, uint32_t goal, uint32_t *scratch);
```

`ride_rate` reads `n` 8-byte segments laid out as `{int16 dh; uint16 len; uint8 bank; uint8 kind; uint16 pad}` and writes a 32-byte `ratings` struct: `uint32` fields `excitement` at +0, `intensity` at +4, `nausea` at +8, and `flags` at +28. Bit 0 of `flags` means the ride completed and is open. `path_next` takes a grid of `w*h` bytes with bit 0 set on walkable cells and a scratch buffer of `2*w*h` uint32 words. It returns `-1` if the goal is unreachable, `4` if start equals goal, and otherwise `(distance << 3) | dir`, where dir is 0 north (`cell - w`), 1 east (`cell + 1`), 2 south (`cell + w`) or 3 west (`cell - 1`).

## Contract

- Your program must use `prng_next` for every random draw, `path_next` for every route, and `ride_rate` to rate every ride.
- Every function you write follows the System V ABI, including internal helpers: take arguments in order in `rdi, rsi, rdx, rcx, r8, r9`; preserve `rbx`, `rbp`, `r12` to `r15`; keep `rsp` 16-byte aligned at every `call`; return with the direction flag clear. `_start` never returns.
- The only syscalls allowed are `read` (0) on fd 0, `write` (1) on fd 1, `exit` (60) and `exit_group` (231). Load the syscall number with an immediate `mov eax, N` (or `mov rax, N`) immediately before each `syscall`.
- Use only direct jumps and calls so the static gate can follow control flow. No recursion.
- Peak stack use across the call graph must be at most 4096 bytes. Global state belongs in `.bss` or `.data`.
- `read` may return fewer bytes than requested: keep reading until it returns 0. `write` may also write fewer bytes than asked: loop until everything is written.
- Mark the stack non-executable: `.section .note.GNU-stack,"",@progbits`.

## Input

Standard input holds at most 262144 bytes of ASCII tokens separated by any mix of spaces, tabs, `\n` and `\r`. It is always well formed. Integers are decimal, optionally preceded by `-`.

```
W H                      1 <= W, H <= 64
<H rows>                 each row is one token of exactly W characters
R                        1 <= R <= 8
<R ride records>         CAP DUR PRICE NSEG, then NSEG groups of four integers: dh len bank kind
T SEED                   1 <= T <= 20000; 1 <= SEED < 2^64
```

Map characters: `.` is grass and not walkable. `#` is path. `*` is the single park entrance. `A`, `B`, ... `H` are ride entrances: ride `i` (0-based, in record order) has letter `'A' + i`, and each of the first `R` letters appears exactly once. Every character except `.` is walkable. Cells are numbered `y*W + x`.

Ride records: `1 <= CAP <= 32`, `1 <= DUR <= 100`, `0 <= PRICE <= 100`, `1 <= NSEG <= 512`. Segment fields are within their struct types' ranges (`dh` -32768..32767, `len` 0..65535, `bank` and `kind` 0..255).

## Setup

For each ride, build its segments and call `ride_rate`. A ride is **open** when bit 0 of `flags` is set and **closed** otherwise. A closed ride never changes state and nobody targets it. Then set the PRNG state to `SEED`. "Draw" below means `prng_next(&state)`, and `x mod n` is unsigned 64-bit remainder.

## Simulation

There are 64 guest slots, numbered 0 to 63, all initially free. A guest has a state (`walk`, `leaving`, `queued`, `riding`), a cell `pos`, a `target` ride, `money`, `happiness` and `nausea`. A ride has a state (`idle`, `loading`, `running`, `unloading`), a FIFO queue of up to 16 guests, a list of riders in boarding order, a `timer`, a total `riders` count and an `income`. All of these start at zero, empty, or `idle`.

**Choose a target** for guest `g`:
1. If no ride is open, or `happiness < 40`, or `nausea > 160`, `g` becomes `leaving`.
2. Otherwise let `open` be the open rides in index order, and `k = open[draw mod |open|]`. If `money < PRICE(k)`, `g` becomes `leaving`; otherwise `g.target = k` and `g` becomes `walk`.

Run ticks `t = 0, 1, ..., T-1`. Each tick has three phases.

**Phase 1, rides** in index order. Each ride takes the first matching case:
- `running`: decrement `timer`. If it reaches 0, the state becomes `unloading` (event `arrive r`).
- `unloading`: for each rider in boarding order, emit `unload g r`, then set `pos` to the ride's entrance cell, `happiness = min(255, happiness + excitement/50)`, `nausea = min(255, nausea + nausea_rating/64)`, and choose a target. Then clear the riders; the state becomes `idle` (event `idle r`).
- `idle` with a non-empty queue: the state becomes `loading` (event `load r`).
- `loading`: while riders < `CAP` and the queue is non-empty, take the queue head `g`: `money -= PRICE`, add `PRICE` to the ride's income, add 1 to its `riders` count, append `g` to the riders, and `g` becomes `riding` (event `board g r`). Then the state becomes `running` with `timer = DUR` (event `depart r`).

**Phase 2, guests** in slot order 0 to 63, for guests that are `walk` or `leaving` when their turn comes:
- `walk`, at the target's entrance cell: if that ride's queue holds fewer than 16 guests, append `g` and it becomes `queued` (event `join g r`). Otherwise `happiness = max(0, happiness - 5)` and choose a target.
- `walk`, elsewhere: `r = path_next(grid, W, H, pos, target entrance, scratch)`. If `r < 0`, `happiness = max(0, happiness - 10)` and choose a target. Otherwise move `pos` one cell in direction `r & 7`.
- `leaving`, at the park entrance: the slot becomes free (event `exit g`).
- `leaving`, elsewhere: `r = path_next(grid, W, H, pos, entrance, scratch)`. If `r < 0`, the slot becomes free (event `exit g`). Otherwise step as above.

**Phase 3, spawn**: if `t mod 4 == 0` and a slot is free, the lowest free slot `g` gets a new guest (event `spawn g`) with `pos` at the park entrance, `money = 20 + (draw mod 80)`, `happiness = 160` and `nausea = 0`. Then choose a target for it.

Whenever choosing a target makes a guest `leaving`, emit the event `leaving g`.

## Output

When the first argument is exactly `--trace`, write every event as it happens, one line each: `t <tick> <event>`, where guests are slot numbers and rides are letters. Examples: `t 0 spawn 0`, `t 9 join 3 B`, `t 12 board 3 B`. Without that argument, write no events.

After the last tick, write the report:

```
ride <L> open excitement <e> intensity <i> nausea <n> riders <count> income <income>
ride <L> closed
guests spawned <S> exited <X> in_park <P>
income <sum of all ride incomes>
happiness <sum of happiness over guests still in the park>
```

Write one `ride` line per ride in index order, using whichever form applies. `exited` counts freed slots. `in_park` counts occupied slots. The ratings are `ride_rate`'s values. The report ends with the map: `H` lines of `W` characters, where a `#` or `.` cell holding at least one `walk` or `leaving` guest prints as `@`. All numbers are unsigned decimal with no padding. Every line ends with `\n`. Exit with status 0.

## Feedback

Run `./verify` whenever you want feedback. It assembles and links `park.s`, `kernels.s` and `path.s`, then runs every gate: static ABI analysis across all functions, call-graph and stack-bound checks, a Ghidra decompilation read-back, differential testing of your program's output and trace against a hidden reference on generated parks (inside a sandbox that allows only the four syscalls), and a Spock model check of your event trace against a formal model of the ride and queue protocol. It prints the first failing gate with a counterexample. You are done when `./verify` prints `ALL GATES PASSED`.
