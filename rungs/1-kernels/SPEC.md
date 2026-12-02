# Rung 1: ride kernels

Write `kernels.s`, an x86-64 GNU assembler source file (`as --64`, AT&T or `.intel_syntax noprefix`) exporting the three functions below. There is no compiler on this machine; every instruction is yours.

## Contract

- System V AMD64 ABI: arguments in `rdi, rsi, rdx, rcx, r8, r9`; return in `eax`/`rax`; preserve `rbx`, `rbp`, `r12` to `r15` and `rsp`; the direction flag is clear on entry and must be clear on return.
- Pure functions: no syscalls, no external symbols, no writable global state, no recursion.
- Read only the bytes the arguments describe and write only the output struct. Buffers sit flush against unmapped guard pages, so one byte too far faults.
- Peak stack use across the call graph must be at most 256 bytes.
- `ride_rate` may call `isqrt64`. No other calls between the three functions are allowed.
- Mark the stack non-executable: `.section .note.GNU-stack,"",@progbits`.

## `uint64_t prng_next(uint64_t *state)`

xorshift64*, all arithmetic unsigned 64-bit:

```
x = *state
x ^= x >> 12
x ^= x << 25
x ^= x >> 27
*state = x
return x * 0x2545F4914F6CDD1D   (low 64 bits)
```

## `uint32_t isqrt64(uint64_t n)`

Returns `floor(sqrt(n))` exactly for every 64-bit `n`, including `0` and `0xFFFFFFFFFFFFFFFF`.

## `uint32_t ride_rate(const struct seg *segs, uint32_t n, struct ratings *out)`

Simulates a coaster train over `n` track segments (`0 <= n <= 65536`) and writes its ratings to `out`. When `n = 0`, `segs` may be any pointer and must not be read.

```
struct seg {            // 8 bytes, array stride 8, little-endian
  int16_t  dh;          // +0  height change across the segment, positive = climb
  uint16_t len;         // +2  length
  uint8_t  bank;        // +4  banking; values above 7 count as 7
  uint8_t  kind;        // +5  0 plain, 1 lift, 2 brake, 3 booster; any other value = plain
  uint16_t pad;         // +6  ignored
};

struct ratings {        // 32 bytes
  uint32_t excitement;  // +0
  uint32_t intensity;   // +4
  uint32_t nausea;      // +8
  uint32_t max_speed;   // +12
  uint32_t max_drop;    // +16
  uint32_t duration;    // +20
  uint32_t stall_at;    // +24
  uint32_t flags;       // +28  bit 0 = completed, other bits zero
};
```

`e` is signed 64-bit; every accumulator is unsigned 64-bit. All start at zero, and `stall_at` starts at `n`.

```
for i in 0 .. n-1:
    dh   = segs[i].dh                (sign-extended)
    len  = segs[i].len               (zero-extended)
    bank = min(segs[i].bank, 7)
    kind = segs[i].kind

    if kind == 1:  e = max(e, 400 + 8*len)
    e = e - 20*dh - len*(2 + bank)
    if kind == 3:  e = e + 64*len
    if kind == 2 and e > 900:  e = 900
    if e <= 0:  stall_at = i; leave the loop

    v = isqrt64(e)
    max_speed = max(max_speed, v)
    if dh < 0:  drop = drop + (-dh)  else  drop = 0
    max_drop  = max(max_drop, drop)

    lat       = (bank * v) / 4                 (unsigned, truncating)
    vert      = |v - prev_v|
    intensity = max(intensity, lat + 2*vert)
    exc       = exc + ((v * len) >> 6) + ((|dh| * v) >> 5)
    nausea    = nausea + ((bank * bank * len) >> 3)
    duration  = duration + (len * 256) / v     (unsigned, truncating)
    prev_v    = v
```

After the loop:

- If all `n` segments completed: `excitement = min(9999, (exc * 64) / (64 + nausea / 16))` using the unsaturated 64-bit accumulators, and `flags = 1`. Otherwise `excitement = 0` and `flags = 0`.
- Store every other field as its accumulated value, saturated to `0xFFFFFFFF` when it exceeds 32 bits.
- Return `out->excitement`.

## Feedback

Run `./verify` whenever you want feedback. It assembles `kernels.s` and runs every gate: static ABI analysis, call-graph and stack-bound checks, a Ghidra decompilation read-back, a runtime ABI check, and differential fuzzing against a hidden reference. It prints the first failing gate with a counterexample. You are done when `./verify` prints `ALL GATES PASSED`.
