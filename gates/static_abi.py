"""Static ABI gate: abstract interpretation of every exported function's control-flow graph.

Usage: static_abi.py <linked.elf> <contract.json> <out.json>
"""
import json
import re
import subprocess
import sys

CALLEE_SAVED = {
    "rbx": ["rbx", "ebx", "bx", "bl", "bh"],
    "rbp": ["rbp", "ebp", "bp", "bpl"],
    "r12": ["r12", "r12d", "r12w", "r12b", "r12l"],
    "r13": ["r13", "r13d", "r13w", "r13b", "r13l"],
    "r14": ["r14", "r14d", "r14w", "r14b", "r14l"],
    "r15": ["r15", "r15d", "r15w", "r15b", "r15l"],
}
ALIAS = {a: r for r, names in CALLEE_SAVED.items() for a in names}
RSP = {"rsp", "esp", "sp", "spl"}
NO_DEST = {"cmp", "test", "bt", "push", "jmp", "call", "ret", "nop", "ucomisd", "ucomiss", "comisd", "comiss",
           "prefetcht0", "prefetcht1", "prefetcht2", "prefetchnta", "ptest", "endbr64"}
CONDITIONAL = re.compile(r"^(j(?!mp)[a-z]+|loop[a-z]*|jrcxz|jecxz)$")
LINE = re.compile(r"^\s*([0-9a-f]+):\s+(.*)$")
TARGET = re.compile(r"^([0-9a-f]+)\s+<([^>]+)>")


def split_operands(text):
    ops, depth, cur = [], 0, ""
    for ch in text:
        if ch == "[":
            depth += 1
        elif ch == "]":
            depth -= 1
        if ch == "," and depth == 0:
            ops.append(cur.strip())
            cur = ""
        else:
            cur += ch
    if cur.strip():
        ops.append(cur.strip())
    return ops


def parse_int(s):
    return int(s, 0)


class Insn:
    def __init__(self, addr, text):
        self.addr = addr
        text = text.split("#")[0].strip()
        parts = text.split(None, 1)
        prefixes = []
        while parts and parts[0] in ("rep", "repz", "repnz", "repe", "repne", "lock", "notrack", "bnd", "data16", "cs", "ds"):
            prefixes.append(parts[0])
            parts = parts[1].split(None, 1) if len(parts) > 1 else []
        self.mnemonic = parts[0] if parts else "(bad)"
        self.operand_text = parts[1] if len(parts) > 1 else ""
        self.ops = split_operands(self.operand_text)
        self.target = None
        self.target_name = None
        m = TARGET.match(self.operand_text)
        if m:
            self.target = int(m.group(1), 16)
            self.target_name = m.group(2)
        self.text = text


def disassemble(elf):
    out = subprocess.run(["objdump", "-d", "-M", "intel", "--no-show-raw-insn", "-w", elf],
                         capture_output=True, text=True, check=True).stdout
    insns = {}
    for line in out.splitlines():
        m = LINE.match(line)
        if m:
            insns[int(m.group(1), 16)] = Insn(int(m.group(1), 16), m.group(2))
    return insns


def symbols(elf):
    out = subprocess.run(["readelf", "-sW", elf], capture_output=True, text=True, check=True).stdout
    syms = {}
    for line in out.splitlines():
        f = line.split()
        if len(f) >= 8 and f[0][:-1].isdigit() and f[7] not in ("", "UND") and f[6] != "UND":
            syms[f[7]] = {"addr": int(f[1], 16), "size": int(f[2], 0 if f[2].startswith("0x") else 10), "type": f[3], "bind": f[4]}
    return syms


def mem_rsp_offset(op):
    m = re.search(r"\[(rsp|rbp)\s*([+-]\s*0x[0-9a-f]+|[+-]\s*\d+)?\]", op)
    if not m:
        return None
    base = m.group(1)
    disp = parse_int(m.group(2).replace(" ", "")) if m.group(2) else 0
    return base, disp


class State:
    def __init__(self):
        self.off = 0
        self.regs = {r: "orig" for r in CALLEE_SAVED}
        self.slots = {}
        self.rbp_off = None
        self.df = False
        self.rax = None

    def copy(self):
        s = State()
        s.off, s.regs, s.slots, s.rbp_off, s.df, s.rax = self.off, dict(self.regs), dict(self.slots), self.rbp_off, self.df, self.rax
        return s

    def key(self):
        return (self.off, tuple(sorted(self.regs.items())), tuple(sorted(self.slots.items())), self.rbp_off, self.df, self.rax)


class Analyzer:
    def __init__(self, elf, contract):
        self.insns = disassemble(elf)
        self.syms = symbols(elf)
        self.contract = contract
        self.entry = contract.get("entry")
        self.text_end = max(self.insns) + 1
        self.addr_to_fn = {}
        by_addr = {}
        for name, sym in self.syms.items():
            by_addr.setdefault(sym["addr"], []).append(name)
        for insn in self.insns.values():
            if insn.mnemonic == "call" and insn.target is not None and insn.target in by_addr:
                names = by_addr[insn.target]
                self.addr_to_fn[insn.target] = next((n for n in names if n in contract["functions"]), names[0])
        for name in list(contract["functions"]) + list(contract.get("given", {})):
            if name in self.syms:
                self.addr_to_fn[self.syms[name]["addr"]] = name
        self.violations = []
        self.noreturn = set()

    def fn_range(self, name):
        start = self.syms[name]["addr"]
        size = self.syms[name]["size"]
        return start, (start + size if size else self.text_end)

    def flag(self, fn, insn, msg):
        where = f"{fn}+0x{insn.addr - self.syms[fn]['addr']:x}" if insn else fn
        text = f"   ({insn.text})" if insn else ""
        self.violations.append(f"{where}: {msg}{text}")

    def analyze(self, fn):
        start, end = self.fn_range(fn)
        info = {"calls": set(), "tail_calls": set(), "frame": 8, "call_sites": [], "rets": 0, "entry": fn == self.entry}
        seen = {}
        work = [(start, State())]
        reported = set()

        def flag_once(insn, msg):
            k = (insn.addr if insn else None, msg)
            if k not in reported:
                reported.add(k)
                self.flag(fn, insn, msg)

        while work:
            addr, st = work.pop()
            if addr not in self.insns or not (start <= addr < end):
                flag_once(None, f"control reaches 0x{addr:x}, outside the function or not an instruction boundary")
                continue
            prev = seen.get(addr)
            if prev is not None:
                if prev.off != st.off:
                    flag_once(self.insns[addr], f"paths reach here with different stack depths ({-prev.off} vs {-st.off} bytes)")
                    continue
                if prev.key() == st.key():
                    continue
                merged = prev.copy()
                for r in merged.regs:
                    if prev.regs[r] != st.regs[r]:
                        merged.regs[r] = "modified"
                merged.slots = {k: v for k, v in prev.slots.items() if st.slots.get(k) == v}
                merged.df = prev.df or st.df
                if merged.rbp_off != st.rbp_off:
                    merged.rbp_off = None
                if merged.key() == prev.key():
                    continue
                st = merged
            seen[addr] = st.copy()
            insn = self.insns[addr]
            succ = self.step(fn, insn, st, info, flag_once)
            nxt = min((a for a in self.insns if a > addr), default=None)
            for s in succ:
                target = nxt if s == "next" else s
                if target is None:
                    flag_once(insn, "falls off the end of the code")
                    continue
                work.append((target, st.copy()))
        info["calls"] = sorted(info["calls"])
        info["tail_calls"] = sorted(info["tail_calls"])
        return info

    def write_reg(self, st, reg_name, insn, flag_once):
        r = ALIAS.get(reg_name)
        if r:
            st.regs[r] = "modified"
            if r == "rbp":
                st.rbp_off = None
        if reg_name in RSP:
            flag_once(insn, "rsp modified in a way the analyzer cannot follow")
            st.off = None

    def step(self, fn, insn, st, info, flag_once):
        m, ops = insn.mnemonic, insn.ops
        if st.off is None:
            return []
        if m in ("(bad)",) or m.startswith("(bad"):
            flag_once(insn, "undecodable bytes in the instruction stream")
            return []
        for op in ops:
            ref = mem_rsp_offset(op)
            if ref:
                base, disp = ref
                at = st.off + disp if base == "rsp" else (st.rbp_off + disp if st.rbp_off is not None else None)
                if at is not None:
                    info["frame"] = max(info["frame"], 8 - at)
                    if at >= 8 and m != "lea" and not info["entry"]:
                        flag_once(insn, f"accesses the caller's frame at entry_rsp+{at}; no stack arguments exist in this contract")
        if m in ("syscall", "sysenter", "int"):
            allowed = self.contract.get("syscalls") or []
            if not allowed:
                flag_once(insn, "syscall in a pure function")
            elif m != "syscall":
                flag_once(insn, "use the syscall instruction")
            elif st.rax is None:
                flag_once(insn, "syscall number not statically known; load it with mov eax, N right before syscall")
            elif st.rax not in allowed:
                flag_once(insn, f"syscall {st.rax} is not allowed (allowed: {allowed})")
            elif st.rax in (60, 231):
                return []
            st.rax = None
        self.track_rax(m, ops, st)
        if m == "std":
            st.df = True
        if m == "cld":
            st.df = False
        if m == "cpuid":
            st.regs["rbx"] = "modified"

        if m == "ret":
            info["rets"] += 1
            if info["entry"]:
                flag_once(insn, "ret from the entry point; _start must exit with a syscall")
                return []
            self.check_exit(insn, st, flag_once, "ret")
            return []
        if m == "push":
            st.off -= 8
            info["frame"] = max(info["frame"], 8 - st.off)
            r = ALIAS.get(ops[0])
            if r and ops[0] in (r,) and st.regs[r] == "orig":
                st.slots[st.off] = r
            else:
                st.slots.pop(st.off, None)
            return ["next"]
        if m == "pop":
            r = ALIAS.get(ops[0])
            if ops[0] in RSP:
                flag_once(insn, "pop rsp cannot be followed")
                return []
            if r:
                st.regs[r] = "orig" if st.slots.get(st.off) == r and ops[0] == r else "modified"
                if r == "rbp":
                    st.rbp_off = None
            st.slots.pop(st.off, None)
            st.off += 8
            return ["next"]
        if m == "leave":
            if st.rbp_off is None:
                flag_once(insn, "leave without a tracked frame pointer")
                return []
            st.off = st.rbp_off
            st.regs["rbp"] = "orig" if st.slots.get(st.off) == "rbp" else "modified"
            st.slots = {k: v for k, v in st.slots.items() if k > st.off}
            st.off += 8
            st.rbp_off = None
            return ["next"]
        if m == "call":
            if insn.target is None:
                flag_once(insn, "indirect call; use direct calls so control flow can be verified")
                return ["next"]
            st.rax = None
            callee = self.addr_to_fn.get(insn.target)
            if callee is None:
                flag_once(insn, f"call to {insn.target_name}, which is not a function symbol")
            else:
                info["calls"].add(callee)
                info["call_sites"].append({"depth": -st.off, "callee": callee})
                if callee in self.noreturn:
                    return []
            want = 0 if info["entry"] else 8
            if (st.off % 16) != want:
                flag_once(insn, f"stack misaligned at call: rsp is {(want - st.off) % 16} bytes off a 16-byte boundary")
            return ["next"]
        if m == "jmp":
            if insn.target is None:
                flag_once(insn, "indirect jump; use direct jumps so control flow can be verified")
                return []
            callee = self.addr_to_fn.get(insn.target)
            if callee is not None and callee != fn:
                info["tail_calls"].add(callee)
                info["calls"].add(callee)
                info["call_sites"].append({"depth": -st.off - 8, "callee": callee})
                self.check_exit(insn, st, flag_once, "tail call")
                return []
            return [insn.target]
        if CONDITIONAL.match(m):
            if insn.target is None:
                flag_once(insn, "indirect conditional branch")
                return ["next"]
            return [insn.target, "next"]

        if ops and ops[0] in RSP:
            if m in ("sub", "add") and len(ops) == 2 and re.fullmatch(r"-?(0x[0-9a-f]+|\d+)", ops[1]):
                st.off += -parse_int(ops[1]) if m == "sub" else parse_int(ops[1])
                info["frame"] = max(info["frame"], 8 - st.off)
                st.slots = {k: v for k, v in st.slots.items() if k >= st.off}
                return ["next"]
            if m == "lea":
                ref = mem_rsp_offset(ops[1])
                if ref:
                    base, disp = ref
                    if base == "rsp":
                        st.off += disp
                    elif st.rbp_off is not None:
                        st.off = st.rbp_off + disp
                    else:
                        flag_once(insn, "lea rsp from an untracked rbp")
                        return []
                    info["frame"] = max(info["frame"], 8 - st.off)
                    return ["next"]
            if m == "mov" and len(ops) == 2 and ops[1] == "rbp" and st.rbp_off is not None:
                st.off = st.rbp_off
                return ["next"]
            if m == "and" and len(ops) == 2 and re.fullmatch(r"-?(0x[0-9a-f]+|\d+)", ops[1]):
                mask = parse_int(ops[1]) & 0xFFFFFFFFFFFFFFFF
                if mask == 0xFFFFFFFFFFFFFFF0:
                    base = 0 if info["entry"] else 8
                    st.off -= (base + st.off) % 16
                    info["frame"] = max(info["frame"], 8 - st.off)
                    st.slots = {k: v for k, v in st.slots.items() if k >= st.off}
                    return ["next"]
            flag_once(insn, "rsp modified in a way the analyzer cannot follow")
            return []

        if m == "mov" and len(ops) == 2 and ops[0] == "rbp" and ops[1] == "rsp":
            st.regs["rbp"] = "modified"
            st.rbp_off = st.off
            return ["next"]

        if m in ("mov",) and len(ops) == 2 and ops[0] in CALLEE_SAVED and "[" in ops[1]:
            ref = mem_rsp_offset(ops[1])
            slot = None
            if ref:
                base, disp = ref
                slot = st.off + disp if base == "rsp" else (st.rbp_off + disp if st.rbp_off is not None else None)
            st.regs[ops[0]] = "orig" if slot is not None and st.slots.get(slot) == ops[0] else "modified"
            if ops[0] == "rbp":
                st.rbp_off = None
            return ["next"]

        if ops and "[" in ops[0]:
            ref = mem_rsp_offset(ops[0])
            if ref:
                base, disp = ref
                slot = st.off + disp if base == "rsp" else (st.rbp_off + disp if st.rbp_off is not None else None)
                if slot is not None:
                    src = ops[1] if len(ops) > 1 else None
                    if m == "mov" and src in CALLEE_SAVED and st.regs[src] == "orig":
                        st.slots[slot] = src
                    else:
                        st.slots.pop(slot, None)
            return ["next"]

        if m == "xchg" or m == "xadd" or m == "cmpxchg":
            for op in ops:
                self.write_reg(st, op, insn, flag_once)
            return ["next"]
        reads_only = m in ("mul", "div", "idiv") or (m == "imul" and len(ops) == 1)
        if m not in NO_DEST and ops and not reads_only:
            self.write_reg(st, ops[0], insn, flag_once)
        return ["next"]

    def track_rax(self, m, ops, st):
        if not ops or ops[0] not in ("rax", "eax", "ax", "al", "ah"):
            return
        if m == "mov" and len(ops) == 2 and re.fullmatch(r"-?(0x[0-9a-f]+|\d+)", ops[1]) and ops[0] in ("rax", "eax"):
            st.rax = parse_int(ops[1])
        elif m == "xor" and len(ops) == 2 and ops[1] == ops[0] and ops[0] in ("rax", "eax"):
            st.rax = 0
        elif m not in NO_DEST:
            st.rax = None

    def check_exit(self, insn, st, flag_once, how):
        if st.off != 0:
            flag_once(insn, f"{how} with rsp {-st.off} bytes below its entry value (unbalanced push/pop or sub/add)")
        for r, status in st.regs.items():
            if status != "orig":
                flag_once(insn, f"{how} with callee-saved {r} not restored to its entry value")
        if st.df:
            flag_once(insn, f"{how} with the direction flag possibly set (std without cld)")


def section_checks(elf, contract, violations):
    out = subprocess.run(["readelf", "-SW", elf], capture_output=True, text=True, check=True).stdout
    for line in out.splitlines():
        m = re.search(r"\]\s+(\S+)\s+(\S+)\s+[0-9a-f]+\s+[0-9a-f]+\s+([0-9a-f]+)\s+[0-9a-f]+\s+(\S*)", line)
        if not m:
            continue
        name, typ, size, flags = m.group(1), m.group(2), int(m.group(3), 16), m.group(4)
        if "W" in flags and size > 0 and not contract.get("writable_data") and name not in (".note.GNU-stack",):
            violations.append(f"section {name}: {size} bytes of writable global state; the contract forbids it")
        if "X" in flags and "W" in flags:
            violations.append(f"section {name} is both writable and executable")
    ph = subprocess.run(["readelf", "-lW", elf], capture_output=True, text=True).stdout
    for line in ph.splitlines():
        if "GNU_STACK" in line and "RWE" in line:
            violations.append("executable stack: add .section .note.GNU-stack,\"\",@progbits")


def main():
    elf, contract_path, out_path = sys.argv[1:4]
    contract = json.load(open(contract_path))
    a = Analyzer(elf, contract)
    report = {"functions": {}, "violations": a.violations}
    for name in contract["functions"]:
        if name not in a.syms:
            a.violations.append(f"{name}: required symbol is not defined (is it .globl?)")
            continue
        if a.syms[name]["bind"] != "GLOBAL":
            a.violations.append(f"{name}: symbol is {a.syms[name]['bind']}, needs .globl")
    names = sorted(set(a.addr_to_fn.values()), key=lambda n: a.syms[n]["addr"])
    base = list(a.violations)
    while True:
        a.violations[:] = list(base)
        report["functions"] = {name: a.analyze(name) for name in names}
        noreturn = {n for n, info in report["functions"].items()
                    if info["rets"] == 0 and not info["tail_calls"] and not info["entry"]}
        if noreturn == a.noreturn:
            break
        a.noreturn = noreturn
    report["noreturn"] = sorted(a.noreturn)
    section_checks(elf, contract, a.violations)
    json.dump(report, open(out_path, "w"), indent=2, default=list)
    if a.violations:
        print("GATE FAILED: static-abi")
        for v in a.violations[:25]:
            print("  " + v)
        sys.exit(1)


if __name__ == "__main__":
    main()
