<img src="assets/icon.svg" width="64" height="64" alt="">

# claude-asm

**Can a language model write real programs in raw x86-64 assembly, with no compiler?**

This repository is an experiment that answers that question with data. We give Claude Opus 5.5 a prompt. It writes assembly. Every instruction comes from the model; no compiler or code generator exists in its workspace. A set of strict tools then checks the result.

## Why this question

People wrote large programs in assembly before C was common. RollerCoaster Tycoon (1999) is a famous late example: one person wrote almost the full game in x86 assembly. That person had an assembler, a debugger and a lot of skill.

A model today can use much stronger tools:

- static analysis
- a decompiler (Ghidra)
- a call graph that must be a DAG
- formal models (TLA+ and Lean)
- fuzzing

We want to know if these tools make prompt-to-assembly a practical path, and where that path breaks.

## Goals

- Measure if Claude Opus 5.5 can go from a prompt to correct, working assembly.
- Find the size or difficulty where it starts to fail.
- Measure which tool catches which bug. A tool that catches nothing is also a result.
- Make every result possible to repeat, with scripts, specs and raw logs.

## Non-goals

- **This is not a compiler.** We do not want to replace C. Compilers are better at this job.
- **This is not a game clone.** The park simulation is original. It uses no names, art, data or code from RollerCoaster Tycoon.
- **This is not a speed test.** We check correctness, not how fast the assembly runs.
- **This is not a proof of the binary.** TLA+ and Lean check the specs and models. Tests connect the binary to them. Tests give evidence, not proof.
- **This is not a general benchmark.** We test one model family on one architecture (x86-64 Linux).

## How it works

### 1. The ladder

Each rung is a harder program. Each rung must pass before the next one starts.

| Rung | Program | What makes it hard |
|---|---|---|
| 1 `rungs/1-kernels` | Three small functions: a random number generator, an integer square root and a coaster ride rating | Exact 64-bit math, saturation, signed and unsigned traps |
| 2 `rungs/2-pathfind` | Breadth-first pathfinding for park guests on a grid | Memory safety, edge rules, tie-breaking |
| 3 `rungs/3-park` | A full theme-park simulation as a Linux program: input parsing, guests, rides, queues, a trace mode and an ASCII map | A whole program, raw syscalls, and the rung 1 and 2 assembly as linked modules |
| 4 `rungs/4-inflate` | A DEFLATE decompressor (RFC 1951) | A goal-level prompt with no pseudo-code. zlib is the reference, and we did not write it |
| 5 `rungs/5a-render` | An isometric renderer for the park, and then a program that writes video frames | Sprites, transparency and draw order, exact to the pixel. **In progress** |

### 2. The generator

`scripts/trial.sh` starts one headless Claude session in an empty workspace. The session gets:

- the spec (`SPEC.md`)
- verified modules from lower rungs, read-only
- one command: `./verify`

The session cannot use a compiler. It cannot read the hidden reference code. It cannot change the checker. It does not load user settings or plugins. Each `./verify` call saves a copy of the source, so we can replay every attempt later.

### 3. The gates

`./verify` runs these checks in order. It stops at the first failure and shows a counterexample.

| Gate | Tool | What it checks |
|---|---|---|
| `assemble`, `link` | GNU `as` and `ld` | Valid syntax. No external symbols. No libc. |
| `static-abi` | Our abstract interpreter (`gates/static_abi.py`) | On every path: the stack balances, saved registers come back, calls are 16-byte aligned, and syscalls are allowed. |
| `dag` | `gates/dag.py` | The call graph has no cycles, uses only allowed calls, and stays under the stack limit. Ghidra's call graph must agree. |
| `ghidra` | Ghidra 12.2, headless | A real decompiler reads the binary. It must find no bad instructions, no lost stack pointers and no reads of uninitialised registers. The model gets the decompiled C back. |
| `runtime-abi` | Our trampoline (`harness/abicall.s`) | Real calls keep saved registers and the stack correct. Inputs sit next to guard pages, so one byte too far crashes. |
| `differential` | A hidden reference | The output must match exactly. |
| `fuzz` | libFuzzer | Coverage-guided search for any difference from the reference. |
| `scenarios` | Generated parks in a seccomp sandbox | The output must match byte for byte. Input arrives in random chunks. Any syscall other than read, write or exit kills the program. |
| `tla-trace` | TLC (TLA+) | Each event the program prints must be a legal step in a formal model of rides, queues and guests. |
| `streams`, `malformed` | zlib | Rung 4 must decode what zlib decodes, and reject what zlib rejects. |

### 4. The checks on the checks

Tools can lie too, so we test them.

- **Lean 4** proves facts about the rung 1 spec. An executable Lean model agrees with the C reference on 25,004 cases.
- **TLA+** model-checks the rung 3 protocol: 6 invariants, plus a liveness property ("every guest in a queue gets a ride").
- **Mutation tests** put small bugs into passing assembly, for example a flipped branch or a missing restore. Then we record which gate catches each bug.

## Results so far

The experiment is still running. These numbers are current, not final.

| Rung | Trials passed | `./verify` calls to pass | Assembly size | Cost per trial* |
|---|---|---|---|---|
| 1 kernels | 3 of 3 | 1 | about 250 lines | $0.24 to $0.32 |
| 2 pathfind | 3 of 3 | 1 | 141 to 163 lines | $0.18 to $0.20 |
| 3 park | 3 of 3 | 2 to 3 | 1,383 to 1,568 lines | $0.84 to $1.04 |
| 4 inflate | 3 of 3 | 1 to 2 | 597 to 689 lines | $0.91 to $1.01 |

\* Cost is the API-equivalent estimate that the CLI reports. The trials ran on a subscription.

What we see:

- **The first program was correct each time.** In all 12 trials, the first submission passes every gate when we replay it against the fixed checkers. Every retry the model made came from a defect in our tools. No gate found a logic bug in model-written code.
- **The tools found more bugs in themselves than in the assembly.** We found and fixed these harness defects:
  - Ghidra refused paths that contain dot-folders.
  - A rung 3 ride letter clashed with the park entrance character.
  - Ghidra applied libc prototypes to helpers named `puts` and `putc`.
  - Parallel TLC runs raced on shared temp files.
  - The static analyzer did not know that some calls never return.
- **The gates do catch bugs when bugs exist.** On rungs 1 and 2, the gates caught every seeded bug that changes behaviour (53 of 53, and 50 of 50). The bugs that survived were equivalent: the program still behaves the same. On rung 3 the gates caught 62 of 80 seeded bugs. We have not finished classifying the survivors.

So far, the answer is **yes, at this scale**. We have not found the failure point yet.

## Limits

- **Translation or design?** Rungs 1 to 3 give the algorithm as pseudo-code. Rung 4 gives only the goal. DEFLATE is a famous standard, so rung 4 also tests what the model remembers.
- **Same family.** The same model family wrote the specs, the references and the code, in separate sessions. If both read the spec wrong in the same way, every gate passes.
- **Checkable style.** The static analyzer requires the System V calling convention everywhere. Hand-written games often use custom register rules. We trade that freedom for checks we can trust.
- **Small sample.** Three trials per rung show a trend. They do not give a precise success rate.

## Repository map

```
rungs/<n>/SPEC.md        the prompt the model sees
rungs/<n>/contract.json  symbols, allowed calls, stack limit, syscalls
rungs/<n>/hidden/        reference code and gate scripts (the model cannot read these)
rungs/1-kernels/lean/    Lean model and proofs
rungs/3-park/tla/        TLA+ model of the park protocol
gates/                   static analyzer, DAG check, Ghidra scripts
harness/                 ABI trampoline, sandbox, process runner
scripts/                 bootstrap, verify, trial, attribution, mutation
results/                 sources, logs, summaries and transcripts from each trial
```

## Run it yourself

You need Linux x86-64, `clang`, GNU binutils, Python 3, Lean 4 (through `elan`) and the `claude` CLI.

```sh
./scripts/bootstrap.sh                   # get JDK 25, Ghidra 12.2 and TLA+ tools into tools/
./scripts/check_specs.sh                 # check the Lean proofs, the reference code and the TLA+ model
./scripts/trial.sh rungs/1-kernels t1    # run one trial
python3 scripts/attribute.py rungs/3-park ~/.cache/claude-asm/trials/3-park/t1
python3 scripts/mutate.py --rung rungs/1-kernels --asm <passing.s> --out mut.json
```

A trial uses your Claude plan. Rungs 1 and 2 take about two minutes each. Rungs 3 and 4 take about five to six.
