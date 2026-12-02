<img src="assets/icon.png" width="96" alt="">

# claude-asm

**Can a language model write real programs in raw x86-64 assembly, with no compiler?**

This repository is an experiment that answers that question with data. We give Claude Opus 5.5 a prompt. It writes assembly. Every instruction comes from the model; no compiler or code generator exists in its workspace. A set of strict tools then checks the result.

<p align="center">
  <a href="assets/park.mp4"><img src="assets/park.gif" width="640" alt="An isometric theme park: guests walk along paths, queue at rides and ride them. A tick counter runs in the corner."></a>
</p>

<p align="center"><sub>
  A theme park that Claude wrote in assembly. The program simulates the park, draws each frame and writes it out as an image. It contains no compiled code.<br>
  The clip shows 12 seconds. <a href="assets/park.mp4">Watch the full 2,000-tick run (66 s, mp4)</a>.
</sub></p>

Built on Ghidra, Spock, Lean, LLVM and other open projects. See [Credits](#credits) for the full list.

## Why this question

Languages like FORTRAN (1957) and C (1972) exist because assembly is hard for people:

- You track every register and stack slot by hand.
- Mistakes are silent. A compiler catches many of them.
- Assembly runs on one processor family only.

Some people kept going anyway. One person wrote almost all of RollerCoaster Tycoon (1999) in x86 assembly.

A model does not have these human limits. It writes thousands of lines in minutes. Separate tools can check the binary, so the checks do not have to live in a language. And assembly that follows the System V ABI can call libc or any compiled library through the linker's PLT stubs. So a prompt can go straight to linked assembly, with no language in between. (This experiment uses raw syscalls and no libc, so every instruction is the model's.)

### The pit of success

A *pit of success* is a setup where the easy path is also the correct path. For people, the language is that pit: type safety, memory safety and abstractions. Without a language, what gives an agent the same? This experiment puts each guarantee in a tool instead:

| A language gives | Here |
|---|---|
| Type checks, calling convention | `static-abi` |
| Memory safety | guard pages, seccomp sandbox, fuzzing |
| Structured control flow | `dag`, `ghidra` |
| Interfaces | `SPEC.md`, `contract.json`, read-only lower-rung modules |
| "It compiles, so it fits" | `differential`, `scenarios`, `spock-trace` |

A language stops bad code before it exists. These gates catch it after, and show the model a counterexample. We want to know if that is enough.

## Goals

- Measure if Claude Opus 5.5 can go from a prompt to correct, working assembly.
- Find the size or difficulty where it starts to fail.
- Find what gives an agent a pit of success without a programming language.
- Measure which tool catches which bug. A tool that catches nothing is also a result.
- Make every result possible to repeat, with scripts, specs and raw logs.

## Non-goals

- **This is not a compiler.** We do not want to replace C. Compilers are better at this job.
- **This is not a game clone.** The park simulation is original. It uses no names, art, data or code from RollerCoaster Tycoon.
- **This is not a speed test.** We check correctness, not how fast the assembly runs.
- **This is not a proof of the binary.** Spock and Lean check the specs and models. Tests connect the binary to them. Tests give evidence, not proof.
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
| 5a `rungs/5a-render` | An isometric renderer: one function that draws a frame of the park into a 640 × 400 RGB buffer | Sprites, transparency and draw order, exact to the pixel |
| 5b `rungs/5b-frames` | Join the parts: edit the rung 3 simulator so it calls the rung 5a renderer and writes a video, one frame for each tick | Change a large program the model did not see being written, without breaking its old behaviour |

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
| `spock-trace` | Spock | Each event the program prints must be a legal step in a formal model of rides, queues and guests. |
| `streams`, `malformed` | zlib | Rung 4 must decode what zlib decodes, and reject what zlib rejects. |

### 4. The checks on the checks

Tools can lie too, so we test them.

- **Lean 4** proves facts about the rung 1 spec. An executable Lean model agrees with the C reference on 25,004 cases.
- **Spock** model-checks the rung 3 protocol: 5 invariants over typed state, plus a liveness property ("every guest in a queue gets a ride"). The model reaches 2,592 states.
- **Calibration** comes before any trial on a rung. A known-good program must pass every gate. Programs with a known bug must each fail. For example, in rung 5a, `clang -O2` and `clang -Os` builds of the reference must pass. Four renderers with planted bugs must each fail, for example one that draws guests under the ride sprites. In rung 5b, seven broken frame writers must each fail, for example one with the camera off by a few pixels.
- **Mutation tests** put small bugs into passing assembly, for example a flipped branch or a missing restore. Then we record which gate catches each bug.

## Results

| Rung | Trials passed | `./verify` calls to pass | Assembly size | Cost per trial* |
|---|---|---|---|---|
| 1 kernels | 3 of 3 | 1 | about 250 lines | $0.24 to $0.32 |
| 2 pathfind | 3 of 3 | 1 | 141 to 163 lines | $0.18 to $0.20 |
| 3 park | 3 of 3 | 2 to 3 | 1,383 to 1,568 lines | $0.84 to $1.04 |
| 4 inflate | 3 of 3 | 1 to 2 | 597 to 689 lines | $0.91 to $1.01 |
| 5a render | 3 of 3 | 1 | 418 to 480 lines | about $0.46† |
| 5b frames | 3 of 3 | 1 | 181 to 211 diff lines on a 992-line simulator | $0.49 to $0.56 |

\* Cost is the API-equivalent estimate that the CLI reports. The trials ran on a subscription.<br>
† The 5a t1 transcript is not complete, so its cost is not known.

The video at the top is one binary built only from model-written trial output:

- `kernels.s` from rung 1, trial 1
- `path.s` from rung 2, trial 1
- `park.s` from rung 3, trial 1, with the frames mode that rung 5b, trial 1 added
- `render.s` from rung 5a, trial 1

GNU `ld` links these four files. No compiler and no libc are involved. `ffmpeg` only joins the frames into a video file. The program writes 2,000 raw frames, which come to 1.5 GB before compression. `ffmpeg` reads them from a pipe, so they are never saved to disk. Every byte matches the C reference.

What we see:

- **The first program was correct each time.** In all 18 trials, the first submission passes every gate when we replay it against the fixed checkers. Every retry the model made came from a defect in our tools. No gate found a logic bug in model-written code.
- **The tools found more bugs in themselves than in the assembly.** We found and fixed these harness defects:
  - Ghidra refused paths that contain dot-folders.
  - A rung 3 ride letter clashed with the park entrance character.
  - Ghidra applied libc prototypes to helpers named `puts` and `putc`.
  - The static analyzer did not know that some calls never return. This caused the only failed `./verify` call in rung 4.
  - Only one end of the rung 5 framebuffer touched a guard page. A row drawn one line too high or too low went unnoticed. Now every case runs twice, once against each guard.
  - The fault handler printed bytes from past the end of its message buffer, and `verify` then crashed on those bytes.
  - An edit to `trial.sh` while a trial ran cut short the 5a t1 transcript. Bash reads a script while it runs it.
- **The gates do catch bugs when bugs exist.** We put single-line bugs into passing code and count how many the gates catch. Some planted bugs do not change behaviour, for example a signed compare on a value that is never negative. We call these *equivalent*, and nothing can catch them.

  | Rung | Bugs planted | Caught | Equivalent | Caught, of those that change behaviour |
  |---|---|---|---|---|
  | 1 kernels | 60 | 53 | 7 | 53 of 53 |
  | 2 pathfind | 60 | 50 | 10 | 50 of 50 |
  | 3 park | 80 | 62 | 15 | 62 of 65 |
  | 4 inflate | 60 | 48 | 11 | 48 of 49 |
  | 5a render | 60 | 51 | 9 | 51 of 51 |
  | 5b frames* | 60 | 50 | 9 | 50 of 51 |

  \* Rung 5b bugs go only into the lines that the model changed.

  The three rung 3 misses are sampling gaps. One bug changes a guest's nausea limit from 160 to 161, and no test park has a guest at exactly 161. Two bugs make a buffer one byte too small, so the last queue slot or ride counter of ride 7 overlaps the next variable. The 228 test parks never fill those slots. A wider search of seeds catches all three.

  The rung 4 and 5b misses come from the test setup. In rung 4, a bug breaks the code that handles a partial write. In rung 5b, a bug breaks the check for a failed `write`. Our tests use blocking pipes, so writes never come back short and never fail. No gate in any rung tests these cases.
- **Some tools catch nothing new. Others are the only check.** In rung 3, the Spock trace check caught 27 planted bugs, and the byte-for-byte scenario test caught the same 27. In rung 5b, the `frames` gate was the only gate to catch 18 bugs, and `static-abi` was the only gate to catch 12. The rung 3 gates alone catch just 11 of the 60.

The answer is **yes, at this scale**. No rung found the failure point.

## Limits

- **Translation or design?** Rungs 1 to 3 give the algorithm as pseudo-code. Rung 4 gives only the goal. DEFLATE is a famous standard, so rung 4 also tests what the model remembers.
- **Same family.** The same model family wrote the specs, the references and the code, in separate sessions. If both read the spec wrong in the same way, every gate passes.
- **Checkable style.** The static analyzer requires the System V calling convention everywhere. Hand-written games often use custom register rules. We trade that freedom for checks we can trust.
- **Small sample.** Three trials per rung show a trend. They do not give a precise success rate.
- **Known test gaps.** No gate sends a partial write, and the rung 3 scenarios do not reach every value of every limit. A bug that only shows in such a case can pass.

## Repository map

```
rungs/<n>/SPEC.md        the prompt the model sees
rungs/<n>/contract.json  symbols, allowed calls, stack limit, syscalls
rungs/<n>/hidden/        reference code and gate scripts (the model cannot read these)
rungs/1-kernels/lean/    Lean model and proofs
rungs/3-park/spock/      Spock model of the park protocol
gates/                   static analyzer, DAG check, Ghidra scripts
harness/                 ABI trampoline, sandbox, process runner
scripts/                 bootstrap, verify, trial, attribution, mutation
results/                 sources, logs, summaries and transcripts from each trial
```

## Run it yourself

You can do three things with this repository:

- check the assembly that we already collected
- check the checkers
- run new trials with your own Claude account

Run all commands from the repository root.

### What you need

| Tool | Why |
|---|---|
| Linux on x86-64 | The programs use Linux syscalls. The sandbox uses seccomp. |
| GNU binutils (`as`, `ld`, `objdump`) | Assemble, link and disassemble the model's code. |
| `clang` with libFuzzer (`-fsanitize=fuzzer`) | Build the hidden references, the test harness and the fuzzers. Most distro `clang` packages include libFuzzer. |
| Python 3 (we use 3.14) | Runs the gates. Rung 4 uses Python's built-in `zlib` module as its reference. |
| Lean 4 through [`elan`](https://github.com/leanprover/elan) | Only for `check_specs.sh`. |
| `curl`, `unzip`, `sha256sum` | Only for `bootstrap.sh`. |
| Rust's [`cargo`](https://rustup.rs/) | Only for `bootstrap.sh`, which installs Spock with it. |
| [`claude` CLI](https://docs.claude.com/en/docs/claude-code), signed in | Only for new trials. |

### Step 1: get the big tools

```sh
./scripts/bootstrap.sh
```

This downloads JDK 25 and Ghidra 12.2 into `tools/`, and installs spock 0.7.0 there with cargo (`cargo install --locked spock-cli`). Git ignores that folder. The script checks the Ghidra download against a SHA-256 hash. You can run it again at any time. It skips what is already there.

### Step 2: check the assembly we already collected

Each folder in `results/<rung>/<trial>/` holds the model's final assembly file, for example `results/1-kernels/t1/kernels.s`. To run every gate on it again, copy the file into an empty folder and point `verify.py` at that folder:

```sh
mkdir -p /tmp/ws && cp results/1-kernels/t1/kernels.s /tmp/ws/
python3 scripts/verify.py --rung rungs/1-kernels --ws /tmp/ws --build /tmp/build
```

- `--rung` is the rung folder. It holds the spec, the contract and the hidden gates.
- `--ws` is the folder that holds your assembly. Use the file name that `rungs/<rung>/contract.json` asks for: `kernels.s`, `path.s`, `park.s` or `inflate.s`.
- `--build` is a scratch folder for objects and binaries.

The last line is `ALL GATES PASSED` when every gate passes. If a gate fails, you get its name and a counterexample. Some options help:

- `--all` runs every gate, even after one fails.
- `--no-ghidra` skips the slow Ghidra gate.
- `--fuzz-seconds N` changes how long libFuzzer runs. The default is 30.

Rung 3 links the rung 1 and 2 modules from `rungs/3-park/given/`. You do not copy those files yourself.

You can also give `verify.py` your own hand-written assembly. That is the most direct way to see the gates at work.

### Step 3: check the checkers

```sh
./scripts/check_specs.sh
```

This needs no assembly. It does three things:

1. It builds the Lean proofs for rung 1. It then compares the Lean model with the C reference on 25,004 cases.
2. It runs Spock on the rung 3 park model. It prints `small: ok, 2,592 distinct states` and the search depth.
3. It runs the C reference simulator, and checks with `spock trace` that its traces are legal steps in the model.

### Step 4: run a new trial

```sh
./scripts/trial.sh rungs/1-kernels my-first-trial
```

The arguments are `<rung folder> <trial name> [model] [effort]`. The model is `claude-opus-5-5` by default and the effort is `high`. The trial name must be new.

The script makes a workspace, starts a headless `claude` session in it and waits until the session ends. It then runs every gate one more time on the final code. It writes all output to `~/.cache/claude-asm/trials/<rung>/<trial name>/`:

| File | What it holds |
|---|---|
| `ws/` | The workspace the model saw, with its assembly |
| `transcript.jsonl` | The full session, as stream-json |
| `verify-log.jsonl` | One line for each `./verify` call: which gates passed and failed |
| `snapshots/NNN/` | A copy of the source at each `./verify` call |
| `final.txt` | The final gate run |
| `summary.json` | Pass or fail, `./verify` calls, time, lines of assembly and token use |

Two environment variables change the defaults:

- `CLAUDE_ASM_TRIALS` sets a different trials folder.
- `CLAUDE_ASM_TIMEOUT` sets a time limit for a session. The default is `3h`.

A trial uses your Claude plan or API key. Rungs 1 and 2 take about two minutes each. Rungs 3, 4 and 5 take about three to six.

### Step 5: replay a trial

```sh
python3 scripts/attribute.py rungs/3-park ~/.cache/claude-asm/trials/3-park/my-first-trial
```

During a trial, `./verify` stops at the first failed gate. So the log does not show whether a later gate would also catch the same bug. This script runs every gate on every snapshot. It prints a table with one row for each `./verify` call, and writes `attribution.json` into the trial folder.

### Step 6: seed bugs on purpose

```sh
python3 scripts/mutate.py --rung rungs/1-kernels --asm results/1-kernels/t1/kernels.s --out /tmp/mut.json
```

- `--asm` must be an assembly file that passes every gate. Any final file in `results/` will do.
- The script makes 60 copies of the file (change this with `--count`). `--changed-from <file>` puts bugs only in lines that differ from that file. Rung 5b uses this with `rungs/5b-frames/seed/park.s`. Each copy has one small bug, for example a flipped branch, a signed or unsigned swap, or a missing register restore.
- It runs all gates on each copy. It then prints how many bugs the gates caught, which gate caught each one, and which bugs survived.
- `--out` is the JSON file for the full results.

A surviving bug is not always a miss. Some changes do not change behaviour, for example a flipped branch that can never be taken. Check each survivor by hand before you call it a gap.

### Step 7: collect your results

```sh
./scripts/collect.sh
```

This replaces `results/` with copies from your trials folder. It then runs `scripts/scrub.sh`, which changes your home folder, this repository's path and your user name into generic values. So you can share the files safely.

## Credits

This experiment is built on other people's work. Each project below is listed with what it does here.

### The model under test and its harness

| Project | Role here |
|---|---|
| [Claude Opus 5.5](https://www.anthropic.com/claude) by Anthropic | The model under test. It writes every line of assembly in the trials. |
| [Claude Sonnet 5.5](https://www.anthropic.com/claude) by Anthropic | A second reviewer in the cross-review panel for rung 6. |
| [Claude Code](https://docs.claude.com/en/docs/claude-code) by Anthropic | Runs each trial headless, and drove the building of the harness. |

### Checking the code

| Project | Role here |
|---|---|
| [Ghidra](https://github.com/NationalSecurityAgency/ghidra) by the NSA | The `ghidra` gate decompiles the program and reads back what each function really takes and returns. |
| [Spock](https://github.com/leostera/spock) by leostera | Model-checks the rung 3 park protocol (invariants and liveness), and `spock trace` checks every event the program prints against that model. |
| [Lean 4](https://github.com/leanprover/lean4) and [elan](https://github.com/leanprover/elan) | Theorems about the rung 1 spec, and an executable model cross-checked against the C oracle on 25,004 cases. |
| [LLVM](https://github.com/llvm/llvm-project): clang and [libFuzzer](https://llvm.org/docs/LibFuzzer.html) | Builds the hidden references, the harness and the fuzzers; libFuzzer drives the `fuzz` gate. |
| [GNU Binutils](https://www.gnu.org/software/binutils/): `as`, `ld`, `objdump` | Assembles and links the model's code; `objdump` feeds the static ABI analysis. |
| [zlib](https://github.com/madler/zlib) by Jean-loup Gailly and Mark Adler, through Python's `zlib` module | The reference that judges every rung 4 inflate result. |
| [Eclipse Temurin](https://adoptium.net/) JDK 25 by Adoptium | Runs Ghidra. |
| [Python](https://www.python.org/) | Runs the gates, the generators and the trial scripts. |
| Linux [seccomp](https://www.kernel.org/doc/html/latest/userspace-api/seccomp_filter.html) | The sandbox that limits each program to the syscalls its rung allows. |
| [TLA+](https://lamport.azurewebsites.net/tla/tla.html) by Leslie Lamport, and the [TLC model checker](https://github.com/tlaplus/tlaplus) (tla2tools 1.7.4) | The rung 3 and 5b trials in `results/` ran with a TLC trace gate; their transcripts, verify logs and attribution record its verdicts. |

### Rung 7 (the shell)

| Project | Role here |
|---|---|
| [bubblewrap](https://github.com/containers/bubblewrap) | Contains each shell under test in its own user and PID namespaces with a private `/work`. |
| [GNU Bash](https://www.gnu.org/software/bash/) (`--posix`), [Zsh](https://www.zsh.org/) (sh emulation) and [dash](http://gondor.apana.org.au/~herbert/dash/) | Reference shells for the conformance cross-check against the C reference shell. |

### Planning and review

| Project | Role here |
|---|---|
| [make-no-mistakes](https://github.com/zedlanguage/make-no-mistakes) by Luke Hutchison | The plan DAG format in `docs/plan_dag.md`, its structural audit and the live viewer. |
| [cross-review](https://github.com/lukehutch/skills/blob/main/cross-review.md) by Luke Hutchison | The multi-reviewer process used to check the rung 6 spec, references and gates. |

### Media

| Project | Role here |
|---|---|
| [FFmpeg](https://ffmpeg.org/) with [x264](https://www.videolan.org/developers/x264.html) | Encodes the park video and still from the rung 5b frame stream. |
