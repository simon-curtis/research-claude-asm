"""Negative controls: seed single-line bugs into passing assembly and record which gates catch each.

Usage: mutate.py --rung DIR --asm FILE --out FILE [--count N] [--jobs N] [--seed S] [--fuzz-seconds N]
"""
import argparse
import difflib
import json
import os
import random
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

FLIP = {"ja": "jbe", "jbe": "ja", "jb": "jae", "jae": "jb", "jl": "jge", "jge": "jl", "jle": "jg", "jg": "jle",
        "je": "jne", "jne": "je", "jz": "jnz", "jnz": "jz", "js": "jns", "jns": "js"}
SIGN = {"ja": "jg", "jg": "ja", "jb": "jl", "jl": "jb", "jae": "jge", "jge": "jae", "jbe": "jle", "jle": "jbe",
        "shr": "sar", "sar": "shr", "div": "idiv", "idiv": "div", "movzx": "movsx", "movsx": "movzx",
        "cmova": "cmovg", "cmovg": "cmova", "cmovb": "cmovl", "cmovl": "cmovb", "setb": "setl", "seta": "setg"}
REGS = ["rax", "rcx", "rdx", "rsi", "rdi", "r8", "r9", "r10", "r11", "rbx", "rbp", "r12", "r13", "r14", "r15"]
CALLEE = ["rbx", "rbp", "r12", "r13", "r14", "r15"]


def is_insn(line):
    s = line.split("#")[0].strip()
    return bool(s) and not s.startswith(".") and not s.endswith(":") and not re.match(r"^[\w.]+:\s*$", s)


def mnemonic(line):
    s = line.split("#")[0].strip()
    return s.split()[0] if s else ""


def mutants(lines):
    out = []
    for i, line in enumerate(lines):
        if not is_insn(line):
            continue
        m = mnemonic(line)
        body = line.split("#")[0]
        if m in FLIP:
            out.append(("flip-branch", i, line.replace(m, FLIP[m], 1)))
        if m in SIGN:
            out.append(("signedness", i, line.replace(m, SIGN[m], 1)))
        for num in re.finditer(r"(?<![\w$])(\$?)(-?\d+)(?![\w])", body):
            if num.group(2) in ("0",) and "[" in body[:num.start()]:
                continue
            v = int(num.group(2))
            for d in (1, -1):
                out.append(("off-by-one", i, line[:num.start(2)] + str(v + d) + line[num.end(2):]))
        out.append(("delete", i, ""))
        regs = [r for r in REGS if re.search(rf"\b%?{r}\b", body)]
        for r in regs:
            for alt in REGS:
                if alt != r:
                    out.append(("wrong-register", i, re.sub(rf"\b{r}\b", alt, line, count=1)))
        if m == "ret":
            for r in CALLEE:
                out.append(("clobber-callee-saved", i, f"    xor {r}, {r}\n{line}" if "intel" in "".join(lines[:5]) else f"    xorq %{r}, %{r}\n{line}"))
            out.append(("leave-df-set", i, ("    std\n" if True else "") + line))
    return out


def run_one(args, lines, mut, idx):
    kind, i, replacement = mut
    new = list(lines)
    new[i] = replacement
    with tempfile.TemporaryDirectory(dir=args.tmp) as d:
        ws, build = os.path.join(d, "ws"), os.path.join(d, "build")
        os.makedirs(ws)
        contract = json.load(open(os.path.join(args.rung, "contract.json")))
        with open(os.path.join(ws, contract["source"]), "w") as f:
            f.write("\n".join(new) + "\n")
        res = os.path.join(d, "res.json")
        cmd = [sys.executable, os.path.join(ROOT, "scripts", "verify.py"), "--rung", args.rung, "--ws", ws, "--build", build,
               "--all", "--json", res, "--fuzz-seconds", str(args.fuzz_seconds)]
        subprocess.run(cmd, capture_output=True, text=True, timeout=1800)
        gates = json.load(open(res)) if os.path.exists(res) else []
    return {"id": idx, "kind": kind, "line": i + 1, "before": lines[i].strip(), "after": replacement.strip(),
            "caught_by": [g.get("caught_as") or g["gate"] for g in gates if not g["ok"]], "ran": [g["gate"] for g in gates],
            "details": {g["gate"]: g["detail"][:400] for g in gates if not g["ok"]}}


def changed_lines(base, lines):
    matcher = difflib.SequenceMatcher(None, base, lines, autojunk=False)
    return {j for tag, _, _, j1, j2 in matcher.get_opcodes() if tag != "equal" for j in range(j1, j2)}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--rung", required=True)
    ap.add_argument("--asm", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--count", type=int, default=60)
    ap.add_argument("--jobs", type=int, default=6)
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--fuzz-seconds", type=int, default=8)
    ap.add_argument("--tmp", default=None)
    ap.add_argument("--changed-from", help="mutate only lines that differ from this base file")
    args = ap.parse_args()
    args.rung = os.path.abspath(args.rung)
    lines = open(args.asm).read().splitlines()
    pool = mutants(lines)
    if args.changed_from:
        changed = changed_lines(open(args.changed_from).read().splitlines(), lines)
        pool = [m for m in pool if m[1] in changed]
    rng = random.Random(args.seed)
    by_kind = {}
    for m in pool:
        by_kind.setdefault(m[0], []).append(m)
    chosen = []
    kinds = sorted(by_kind)
    while len(chosen) < min(args.count, len(pool)):
        k = kinds[len(chosen) % len(kinds)]
        if by_kind[k]:
            chosen.append(by_kind[k].pop(rng.randrange(len(by_kind[k]))))
        elif all(not v for v in by_kind.values()):
            break
        else:
            kinds.remove(k)
    with ThreadPoolExecutor(args.jobs) as ex:
        results = list(ex.map(lambda p: run_one(args, lines, p[1], p[0]), enumerate(chosen)))
    json.dump({"asm": args.asm, "pool": len(pool), "results": results}, open(args.out, "w"), indent=2)
    killed = [r for r in results if r["caught_by"]]
    print(f"{len(killed)}/{len(results)} mutants caught")
    gates = sorted({g for r in results for g in r["ran"] + r["caught_by"]})
    for g in gates:
        kills = sum(1 for r in results if g in r["caught_by"])
        unique = sum(1 for r in results if r["caught_by"] == [g])
        print(f"  {g:14s} caught {kills:3d}   only gate to catch {unique:3d}")
    for r in results:
        if not r["caught_by"]:
            print(f"  SURVIVED {r['kind']:22s} line {r['line']}: {r['before']}  ->  {r['after']}")


if __name__ == "__main__":
    main()
