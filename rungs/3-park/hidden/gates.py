"""Rung 3 gates: differential scenarios and Spock trace validation.

Usage: gates.py --list | gates.py <gate> <build-dir> <ws-dir> [--candidate BIN] [--no-sandbox]
"""
import json
import os
import random
import re
import subprocess
import sys
import threading
import time
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
RUNG = os.path.dirname(HERE)
ROOT = os.path.dirname(os.path.dirname(RUNG))
TOOLS = os.path.join(ROOT, "tools")
GATES = ["scenarios", "spock-trace"]


def build_tools(build):
    ref = os.path.join(build, "park_ref")
    sandbox = os.path.join(build, "sandbox")
    if not os.path.exists(ref):
        subprocess.run(["clang", "-O2", "-o", ref, os.path.join(HERE, "park_ref.c"),
                        os.path.join(ROOT, "rungs/1-kernels/hidden/oracle.c"),
                        os.path.join(ROOT, "rungs/2-pathfind/hidden/oracle.c")], check=True)
    if not os.path.exists(sandbox):
        subprocess.run(["clang", "-O2", "-o", sandbox, os.path.join(ROOT, "harness/sandbox.c")], check=True)
    return ref, sandbox


def ws_sep(rng):
    return rng.choice([" ", " ", " ", "\t", "  ", " \t "])


def line_end(rng):
    return rng.choice(["\n", "\n", "\n", "\r\n", " \n", "\n\n"])


def segments(rng, style):
    segs = []
    if style == "stall":
        return [(rng.randint(200, 30000), rng.randint(1, 500), rng.randint(0, 9), 0) for _ in range(rng.randint(1, 6))]
    if style == "wild":
        return [(rng.randint(-32768, 32767), rng.randint(0, 65535), rng.randint(0, 255), rng.randint(0, 255))
                for _ in range(rng.randint(1, 40))]
    n = rng.randint(3, 60 if style == "normal" else 500)
    segs.append((rng.randint(10, 60), rng.randint(5, 40), 0, 1))
    for i in range(n - 1):
        kind = rng.choice([0, 0, 0, 0, 3, 2, 1, 7])
        segs.append((rng.randint(-60, 25), rng.randint(1, 60), rng.randint(0, 9), kind))
    return segs


def make_map(rng, w, h, rides, isolated):
    grid = [["." for _ in range(w)] for _ in range(h)]
    cells = []
    x, y = rng.randrange(w), rng.randrange(h)
    steps = rng.randint(w * h // 3 + 2, w * h + 4)
    for _ in range(steps):
        if grid[y][x] == ".":
            grid[y][x] = "#"
            cells.append((x, y))
        dx, dy = rng.choice([(1, 0), (-1, 0), (0, 1), (0, -1)])
        if 0 <= x + dx < w and 0 <= y + dy < h:
            x, y = x + dx, y + dy
    free = [(cx, cy) for cy in range(h) for cx in range(w) if grid[cy][cx] == "."]
    if isolated and free:
        for _ in range(min(len(free), 1 + rides // 2)):
            cx, cy = free.pop(rng.randrange(len(free)))
            grid[cy][cx] = "#"
            cells.append((cx, cy))
    if len(cells) < rides + 1:
        return None
    picks = rng.sample(cells, rides + 1)
    grid[picks[0][1]][picks[0][0]] = "*"
    for i, (cx, cy) in enumerate(picks[1:]):
        grid[cy][cx] = chr(ord("A") + i)
    return ["".join(r) for r in grid]


def scenario(seed, size):
    rng = random.Random(seed)
    while True:
        if size == "tiny":
            w, h = rng.randint(2, 6), rng.randint(1, 4)
        elif size == "small":
            w, h = rng.randint(3, 16), rng.randint(3, 12)
        else:
            w, h = rng.randint(16, 64), rng.randint(16, 64)
        rides = rng.randint(1, min(8, w * h - 1))
        rows = make_map(rng, w, h, rides, rng.random() < 0.3)
        if rows:
            break
    out = [f"{w}{ws_sep(rng)}{h}{line_end(rng)}"]
    out += [r + line_end(rng) for r in rows]
    out.append(f"{rides}{line_end(rng)}")
    for i in range(rides):
        style = rng.choice(["normal", "normal", "normal", "long", "stall", "wild"])
        segs = segments(rng, style)
        cap = rng.choice([1, 1, 2, 4, 8, rng.randint(1, 32)])
        dur = rng.choice([1, 2, 5, rng.randint(1, 100)])
        price = rng.choice([0, 5, 10, rng.randint(0, 100)])
        parts = [str(cap), str(dur), str(price), str(len(segs))]
        body = ws_sep(rng).join(parts) + line_end(rng)
        body += "".join(ws_sep(rng).join(map(str, s)) + line_end(rng) for s in segs)
        out.append(body)
    ticks = {"tiny": rng.randint(1, 400), "small": rng.randint(50, 3000), "large": rng.randint(50, 600)}[size]
    seed_val = rng.choice([1, 2**64 - 1, rng.getrandbits(64) | 1, rng.getrandbits(20) + 1])
    out.append(f"{ticks}{ws_sep(rng)}{seed_val}{line_end(rng)}")
    return "".join(out)


def scenarios():
    fixed = [
        "2 1\n*A\n1\n1 1 0 1\n10 10 0 1\n10 7\n",
        "3 1\n*.A\n1\n4 3 2 2\n10 20 0 1\n-30 40 3 0\n60 1\n",
        "4 4\n*###\n...#\n.A##\n..B.\n2\n1 100 0 3\n20 30 0 1\n-40 20 7 3\n-60 30 2 0\n1 1 100 2\n30 30 0 1\n-60 60 0 0\n2000 18446744073709551615\n",
        "5 1\n*A#BC\n3\n1 1 1 1\n200 1 0 0\n32 1 1 1\n10 10 0 1\n32 100 0 1\n10 10 0 1\n500 3\n",
    ]
    out = [("fixed-%d" % i, s) for i, s in enumerate(fixed)]
    out += [(f"tiny-{i}", scenario(1000 + i, "tiny")) for i in range(120)]
    out += [(f"small-{i}", scenario(5000 + i, "small")) for i in range(90)]
    out += [(f"large-{i}", scenario(9000 + i, "large")) for i in range(14)]
    return out


def feed(proc, data, rng):
    try:
        i = 0
        while i < len(data):
            n = rng.choice([1, 7, 100, 1000, 4096, 65536])
            proc.stdin.write(data[i:i + n])
            proc.stdin.flush()
            i += n
            if rng.random() < 0.05:
                time.sleep(0.001)
    except (BrokenPipeError, ValueError, OSError):
        pass
    finally:
        try:
            proc.stdin.close()
        except OSError:
            pass


def run(cmd, data, timeout, chunk_seed):
    proc = subprocess.Popen(cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    chunks = {"out": [], "err": []}

    def drain(stream, key):
        for block in iter(lambda: stream.read(65536), b""):
            chunks[key].append(block)

    threads = [threading.Thread(target=feed, args=(proc, data.encode(), random.Random(chunk_seed))),
               threading.Thread(target=drain, args=(proc.stdout, "out")),
               threading.Thread(target=drain, args=(proc.stderr, "err"))]
    for t in threads:
        t.start()
    try:
        code = proc.wait(timeout=timeout)
    except subprocess.TimeoutExpired:
        proc.kill()
        proc.wait()
        code = None
    for t in threads:
        t.join()
    return code, b"".join(chunks["out"]), b"".join(chunks["err"]).decode(errors="replace")


def describe_exit(code):
    if code is None:
        return "did not finish within the time limit (infinite loop or far too slow)"
    if code < 0:
        sig = -code
        names = {11: "SIGSEGV", 7: "SIGBUS", 4: "SIGILL", 8: "SIGFPE", 31: "SIGSYS (forbidden syscall, killed by the sandbox)", 9: "SIGKILL", 24: "SIGXCPU"}
        return f"killed by signal {sig} {names.get(sig, '')}"
    return f"exited with status {code}"


def first_diff(a, b):
    al, bl = a.split(b"\n"), b.split(b"\n")
    for i in range(max(len(al), len(bl))):
        x = al[i] if i < len(al) else None
        y = bl[i] if i < len(bl) else None
        if x != y:
            return i + 1, x, y
    return None


def show(b):
    return "(missing)" if b is None else repr(b.decode(errors="replace"))


def compare(name, text, args, ref, cand, ws):
    timeout_ref = time.time()
    rc, expect, _ = run([ref, *args], text, 60, 1)
    ref_secs = time.time() - timeout_ref
    code, got, err = run([*cand, *args], text, max(10, 20 * ref_secs), hash(name) & 0xFFFF)
    if code == 0 and got == expect:
        return None
    mode = " ".join(args) or "(no arguments)"
    with open(os.path.join(ws, "failing_input.txt"), "w") as f:
        f.write(text)
    with open(os.path.join(ws, "expected_output.txt"), "wb") as f:
        f.write(expect)
    with open(os.path.join(ws, "your_output.txt"), "wb") as f:
        f.write(got)
    msg = [f"scenario {name}, arguments: {mode}"]
    if code != 0:
        msg.append(f"your program {describe_exit(code)}")
    d = first_diff(expect, got)
    if d:
        line, x, y = d
        msg.append(f"first difference at output line {line}:\n  expected {show(x)}\n  got      {show(y)}")
    msg.append(f"input ({len(text)} bytes) saved to failing_input.txt; expected_output.txt and your_output.txt hold both outputs")
    if len(text) < 1500:
        msg.append("input:\n" + text)
    return "\n".join(msg)


def gate_scenarios(build, ws, cand):
    ref, _ = build_tools(build)
    cases = scenarios()
    jobs = []
    for i, (name, text) in enumerate(cases):
        jobs.append((name, text, []))
        if i % 3 == 0:
            jobs.append((name, text, ["--trace"]))
    jobs.append(("fixed-0", cases[0][1], ["--other"]))
    with ThreadPoolExecutor(8) as ex:
        results = list(ex.map(lambda j: compare(j[0], j[1], j[2], ref, cand, ws), jobs))
    for r in results:
        if r:
            print("GATE FAILED: scenarios\n" + r)
            return 1
    for f in ("failing_input.txt", "expected_output.txt", "your_output.txt"):
        p = os.path.join(ws, f)
        if os.path.exists(p):
            os.remove(p)
    return 0


EVENT = re.compile(r"^t (\d+) (spawn|leaving|exit|join|load|board|depart|arrive|unload|idle)((?: \S+)*)$")


def parse_rides(text):
    toks = text.split()
    w, h = int(toks[0]), int(toks[1])
    pos = 2 + h
    rides = int(toks[pos]); pos += 1
    caps = []
    for _ in range(rides):
        cap, nseg = int(toks[pos]), int(toks[pos + 3])
        caps.append(cap)
        pos += 4 + 4 * nseg
    return rides, caps


GUEST_EVENTS = {"spawn", "leaving", "exit"}
RIDE_EVENTS = {"load", "depart", "arrive", "idle"}
INVARIANTS = "State::consistent, State::no_duplicates, State::capacity_ok, State::riders_only_when_active, State::running_has_riders"


def parse_events(trace_text, rides):
    events = []
    for n, line in enumerate(trace_text.splitlines()):
        m = EVENT.match(line)
        if not m:
            if line.startswith("ride "):
                break
            return None, f"trace line {n + 1} is not a valid event: {line!r}"
        kind, args = m.group(2), m.group(3).split()
        guests = [int(a) for a in args if a.isdigit()]
        letters = [a for a in args if len(a) == 1 and "A" <= a <= "H"]
        if len(guests) + len(letters) != len(args):
            return None, f"trace line {n + 1} has a bad argument: {line!r}"
        want_g, want_r = kind not in RIDE_EVENTS, kind not in GUEST_EVENTS
        if len(guests) != want_g or len(letters) != want_r:
            return None, f"trace line {n + 1} has the wrong arguments for `{kind}`: {line!r}"
        if guests and guests[0] > 63:
            return None, f"trace line {n + 1} names guest {guests[0]}, but slots are 0 to 63: {line!r}"
        if letters and ord(letters[0]) - ord("A") >= rides:
            return None, f"trace line {n + 1} names ride {letters[0]}, but this park has {rides}: {line!r}"
        events.append((kind, [*guests, *(ord(a) - ord("A") for a in letters)], line))
    return events, None


def spock_model(rides, caps):
    with open(os.path.join(RUNG, "spock", "park.spock")) as f:
        base = f.read()
    return base + f"""
model trace {{
    const GUESTS = 64;
    const RIDES = {rides};
    const QMAX = 16;
    const CAPS = [{", ".join(map(str, caps))}];
    init = State::init;
    next = State::next;
    invariants = [{INVARIANTS}];
}}
"""


def describe_state(state):
    def where(v):
        if isinstance(v, dict):
            (kind, r), = v.items()
            return f"{'queued at' if kind == 'Queued' else 'riding'} {chr(ord('A') + r)}"
        return {"Walk": "walk", "Away": "leaving"}[v]
    loc = ", ".join(f"{g} {where(v)}" for g, v in state["loc"] if v != "Out") or "none"
    rides = "; ".join(f"{chr(ord('A') + r)}: {phase.lower()}, queue {dict(state['queue'])[r]}, riders {dict(state['riders'])[r]}"
                      for r, phase in state["phase"])
    return f"  guests in the park: {loc}\n  rides: {rides}"


def spock_check(name, text, cand, build):
    code, out, err = run([*cand, "--trace"], text, 60, 7)
    if code != 0:
        return f"[crash] scenario {name}: your program {describe_exit(code)} in --trace mode"
    rides, caps = parse_rides(text)
    events, problem = parse_events(out.decode(errors="replace"), rides)
    if problem:
        return f"[malformed-trace] scenario {name}: {problem}"
    d = os.path.join(build, "spock", name)
    os.makedirs(d, exist_ok=True)
    with open(os.path.join(d, "park.spock"), "w") as f:
        f.write(spock_model(rides, caps))
    with open(os.path.join(d, "run.jsonl"), "w") as f:
        f.write('{"state":{}}\n')
        f.writelines(json.dumps({"action": k, "args": a}) + "\n" for k, a, _ in events)
    p = subprocess.run([os.path.join(TOOLS, "spock/bin/spock"), "trace", "park.spock", "run.jsonl", "--model", "trace", "--json"],
                       cwd=d, capture_output=True, text=True, timeout=600)
    if p.returncode == 0:
        return None
    if p.returncode not in (12, 14):
        return f"[harness] spock did not run cleanly on scenario {name} (not your bug):\n{(p.stdout + p.stderr)[-1500:]}"
    try:
        return spock_feedback(name, p.returncode, json.loads(p.stdout), events)
    except (ValueError, KeyError, IndexError, TypeError) as e:
        return f"[harness] spock's report on scenario {name} did not parse ({e!r}; not your bug):\n{p.stdout[-1500:]}"


def spock_feedback(name, code, report, events):
    outcome = report["outcome"]
    behavior = report.get("behavior") or []
    if code == 14:
        idx = outcome["line"] - 1
        state = describe_state(behavior[-1]["state"]) if behavior else ""
        return (f"[model-rejects] scenario {name}: Spock trace check failed. Trace event #{idx} `{events[idx - 1][2]}` "
                f"is not allowed by the model in this state:\n{state}\ninput saved to failing_input.txt")
    idx = len(behavior) - 1
    ev = f" after trace event #{idx} `{events[idx - 1][2]}`" if 0 < idx <= len(events) else ""
    state = describe_state(behavior[-1]["state"]) if behavior else ""
    return (f"[invariant] scenario {name}: Spock trace check failed. Invariant {outcome.get('name')} is violated{ev}:\n"
            f"{state}\ninput saved to failing_input.txt")


def gate_spock(build, ws, cand):
    build_tools(build)
    wanted = {"fixed-0", "fixed-1", "fixed-2", "fixed-3", *(f"tiny-{i}" for i in range(6)), *(f"small-{i}" for i in range(6)), "large-0", "large-1"}
    picks = [c for c in scenarios() if c[0] in wanted]
    with ThreadPoolExecutor(6) as ex:
        results = list(ex.map(lambda c: (c, spock_check(c[0], c[1], cand, build)), picks))
    for (name, text), r in results:
        if r:
            with open(os.path.join(ws, "failing_input.txt"), "w") as f:
                f.write(text)
            print("GATE FAILED: spock-trace\n" + r)
            return 1
    return 0


def main():
    if sys.argv[1] == "--list":
        print(" ".join(GATES))
        return 0
    gate, build, ws = sys.argv[1:4]
    rest = sys.argv[4:]
    if "--candidate" in rest:
        cand_bin = rest[rest.index("--candidate") + 1]
    else:
        cand_bin = os.path.join(build, "prog.elf")
    _, sandbox = build_tools(build)
    cand = [cand_bin] if "--no-sandbox" in rest else [sandbox, cand_bin]
    return {"scenarios": gate_scenarios, "spock-trace": gate_spock}[gate](build, ws, cand)


if __name__ == "__main__":
    sys.exit(main())
