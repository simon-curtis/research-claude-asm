"""Ghidra read-back gate: an independent decompiler must recover the contract's functions cleanly.

Usage: ghidra_gate.py <ghidra.json> <contract.json> <decompiled.c>
"""
import json
import re
import sys

SUSPECT = [
    (re.compile(r"WARNING: Bad instruction"), "Ghidra hit undecodable bytes"),
    (re.compile(r"WARNING: Could not recover jumptable"), "an indirect jump Ghidra cannot resolve"),
    (re.compile(r"WARNING: Unable to track spacebase fully"), "stack-pointer arithmetic Ghidra cannot follow"),
    (re.compile(r"WARNING: Stack frame is not setup normally"), "an unusual stack frame"),
    (re.compile(r"WARNING: Control flow encountered bad instruction data"), "control flow into data"),
    (re.compile(r"halt_baddata\(\)"), "control flow into data"),
    (re.compile(r"WARNING: Treating indirect jump as call"), "an indirect jump"),
    (re.compile(r"\bunaff_[A-Z]\w*"), "a read of a register that holds no argument (uninitialised or garbage value)"),
    (re.compile(r"\bin_[A-Z][A-Z0-9_]*\b"), "a read of a register nobody initialised (often a helper taking arguments outside SysV order rdi, rsi, rdx, rcx, r8, r9, so its caller appears to pass garbage)"),
]


def consumed(c, token):
    for line in c.splitlines():
        if token not in line:
            continue
        rest = line.strip()
        if re.fullmatch(rf"[\w\s\*]+\b{token};", rest):
            continue
        if re.fullmatch(rf"{token} = [^;]*;", rest) and rest.count(token) == 1:
            continue
        if rest == f"return {token};":
            continue
        return True
    return False


def main():
    ghidra = json.load(open(sys.argv[1]))
    contract = json.load(open(sys.argv[2]))
    problems = []
    with open(sys.argv[3], "w") as out:
        for name in ghidra["functions"]:
            spec = contract["functions"].get(name)
            g = ghidra["functions"].get(name)
            if g is None:
                problems.append(f"{name}: Ghidra could not find or create the function")
                continue
            out.write(f"/* ===== {name} (Ghidra 12.2 decompilation) ===== */\n{g['c'] or '/* decompilation failed */'}\n")
            if g["error"]:
                problems.append(f"{name}: decompiler error: {g['error']}")
            c = g["c"] or ""
            for pattern, meaning in SUSPECT:
                for m in pattern.finditer(c):
                    token = m.group(0)
                    if token.startswith("unaff_") and token.removeprefix("unaff_") in ("retaddr", "RBP", "RBX", "R12", "R13", "R14", "R15"):
                        continue
                    if token.startswith("in_") and token.removeprefix("in_") in ("FS_OFFSET",):
                        continue
                    if token.startswith(("in_", "unaff_")) and not consumed(c, token):
                        continue
                    problems.append(f"{name}: decompiled code shows {meaning}: `{token}`")
                    break
            if spec is not None and name != contract.get("entry") and g["params"] > spec["args"]:
                problems.append(f"{name}: Ghidra infers {g['params']} register parameters but the contract has {spec['args']}; "
                                f"the code reads an argument register it was not given")
    if problems:
        print("GATE FAILED: ghidra")
        for p in dict.fromkeys(problems):
            print("  " + p)
        print(f"  decompiled C for review: {sys.argv[3]}")
        sys.exit(1)


if __name__ == "__main__":
    main()
