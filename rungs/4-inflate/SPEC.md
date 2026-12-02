# Rung 4: inflate

Write `inflate.s`, an x86-64 GNU assembler source file (`as --64`, AT&T or `.intel_syntax noprefix`) that links into a static Linux executable with no libc. Your file provides `_start`. There is no compiler on this machine; every instruction is yours.

The program is a DEFLATE decompressor (RFC 1951). It reads one raw DEFLATE stream from standard input, with no zlib or gzip wrapper, and writes the decompressed bytes to standard output. How you design it is up to you.

## Behaviour

- **Valid streams:** write exactly the decompressed bytes, then exit with status 0. Decoding stops after the block marked final. Any bytes after it are ignored.
- **Invalid streams:** exit with status 1. A stream is invalid exactly when zlib's `inflate` rejects it or reports that it ended early. Your output before exiting does not matter. Match zlib's acceptance rules precisely, including its handling of every malformed header, code-length table, symbol and distance.
- Compressed input is at most 4 MiB and decompressed output is at most 32 MiB.

## Contract

- Every function you write follows the System V ABI, including internal helpers: take arguments in order in `rdi, rsi, rdx, rcx, r8, r9`; preserve `rbx`, `rbp`, `r12` to `r15`; keep `rsp` 16-byte aligned at every `call`; return with the direction flag clear. `_start` never returns.
- The only syscalls allowed are `read` (0) on fd 0, `write` (1) on fd 1, `exit` (60) and `exit_group` (231). Load the syscall number with an immediate `mov eax, N` (or `mov rax, N`) immediately before each `syscall`.
- Use only direct jumps and calls, so the static gate can follow control flow. Lookup tables of data are fine, but no jump tables. No recursion.
- Peak stack use across the call graph must be at most 8192 bytes. Global state belongs in `.bss` or `.data`.
- `read` may return fewer bytes than requested, so keep reading until it returns 0. `write` may also write fewer bytes than asked, so loop until everything is written.
- Mark the stack non-executable: `.section .note.GNU-stack,"",@progbits`.

## Feedback

Run `./verify` whenever you want feedback. It assembles and links `inflate.s`, then runs every gate:

- static ABI analysis
- call-graph and stack-bound checks
- a Ghidra decompilation read-back
- differential testing against zlib on streams from every zlib compression level and strategy, flush mode and window size, plus hand-built edge cases
- differential testing on corrupted and truncated streams

It prints the first failing gate with a counterexample. You are done when `./verify` prints `ALL GATES PASSED`.
