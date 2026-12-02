"""Gate pipeline. Stops at the first failing gate unless --all is given.

Usage: verify.py --rung DIR --ws DIR --build DIR [--log FILE] [--all] [--fuzz-seconds N] [--no-ghidra]
"""
import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile
import time

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TOOLS = os.path.join(ROOT, "tools")
GATES = os.path.join(ROOT, "gates")
HARNESS = os.path.join(ROOT, "harness")
GHIDRA_TMP = "/tmp"


class Pipeline:
    def __init__(self, args):
        self.rung = os.path.abspath(args.rung)
        self.ws = os.path.abspath(args.ws)
        self.build = os.path.abspath(args.build)
        self.contract = json.load(open(os.path.join(self.rung, "contract.json")))
        self.contract_path = os.path.join(self.rung, "contract.json")
        self.args = args
        self.results = []
        os.makedirs(self.build, exist_ok=True)

    def path(self, name):
        return os.path.join(self.build, name)

    def run(self, cmd, timeout=600, env=None, cwd=None):
        try:
            p = subprocess.run(cmd, capture_output=True, text=True, errors="replace", timeout=timeout, env=env, cwd=cwd)
            return p.returncode, (p.stdout + p.stderr)
        except subprocess.TimeoutExpired as e:
            out = (e.stdout or b"").decode(errors="replace") if isinstance(e.stdout, bytes) else (e.stdout or "")
            return 124, out + f"\n(timed out after {timeout}s: likely an infinite loop)"

    def gate(self, name, fn):
        t0 = time.time()
        ok, detail = fn()
        reported = name
        for line in detail.splitlines():
            if line.startswith("GATE FAILED: "):
                reported = line.removeprefix("GATE FAILED: ").strip()
                break
        self.results.append({"gate": name, "caught_as": reported if not ok else None, "ok": ok,
                             "seconds": round(time.time() - t0, 2), "detail": detail[-4000:] if not ok else ""})
        if not ok:
            text = detail.strip()
            if not text.startswith("GATE FAILED"):
                text = f"GATE FAILED: {name}\n{text}"
            print(text[-6000:])
        return ok

    def sources(self):
        given = os.path.join(self.rung, "given")
        for name in self.contract.get("sources", [self.contract["source"]]):
            pinned = os.path.join(given, name)
            yield name, pinned if os.path.exists(pinned) else os.path.join(self.ws, name)

    def objects(self):
        names = [n for n, _ in self.sources()]
        return [self.path("prog.o")] if len(names) == 1 else [self.path(n.removesuffix(".s") + ".o") for n in names]

    def assemble(self):
        outs = []
        for (name, src), obj in zip(self.sources(), self.objects()):
            if not os.path.exists(src):
                return False, f"{name} does not exist yet"
            code, out = self.run(["as", "--64", "-o", obj, src])
            if code != 0:
                return False, out
            outs.append(out)
        return True, "".join(outs)

    def link(self):
        entry = self.contract.get("entry") or "0"
        code, out = self.run(["ld", "-static", "-nostdlib", "--no-undefined", "-z", "noexecstack", "-e", entry,
                              "-o", self.path("prog.elf"), *self.objects()])
        return code == 0, out

    def static_abi(self):
        for (name, _), obj in zip(self.sources(), self.objects()):
            sections = self.run(["readelf", "-SW", obj])[1]
            if ".note.GNU-stack" not in sections:
                return False, f"GATE FAILED: static-abi\n  {name}: no .note.GNU-stack section, so the stack would be executable; add .section .note.GNU-stack,\"\",@progbits"
        code, out = self.run([sys.executable, os.path.join(GATES, "static_abi.py"), self.path("prog.elf"),
                              self.contract_path, self.path("static.json")])
        return code == 0, out

    def dag(self, with_ghidra=False):
        cmd = [sys.executable, os.path.join(GATES, "dag.py"), self.path("static.json"), self.contract_path]
        if with_ghidra:
            cmd.append(self.path("ghidra.json"))
        code, out = self.run(cmd)
        return code == 0, out

    def harness_build(self, name, extra):
        hidden = os.path.join(self.rung, "hidden")
        srcs = [os.path.join(hidden, f) for f in sorted(os.listdir(hidden)) if f.endswith(".c")]
        cmd = ["clang", "-O1", "-g", "-I", hidden, *extra, *srcs, os.path.join(HARNESS, "abicall.s"),
               self.path("prog.o"), *self.contract.get("harness_ldflags", []), "-o", self.path(name)]
        code, out = self.run(cmd)
        return code == 0, out

    def suite(self):
        ok, out = self.harness_build("suite", ["-DSUITE", "-fsanitize=fuzzer-no-link"])
        if not ok:
            return False, "harness failed to link against your object (are all symbols .globl?)\n" + out
        code, out = self.run([self.path("suite")], timeout=300, env=dict(os.environ, VERIFY_WS=self.ws))
        return code == 0 and "suite ok" in out, out

    def fuzz(self):
        ok, out = self.harness_build("fuzzer", ["-fsanitize=fuzzer"])
        if not ok:
            return False, out
        corpus = self.path("corpus")
        os.makedirs(corpus, exist_ok=True)
        secs = self.args.fuzz_seconds
        code, out = self.run([self.path("fuzzer"), f"-max_total_time={secs}", f"-max_len={self.contract.get('max_len', 65544)}", "-handle_segv=0",
                              "-handle_bus=0", "-handle_fpe=0", "-handle_ill=0", "-print_final_stats=1",
                              f"-artifact_prefix={self.build}/", corpus], timeout=secs + 120, cwd=self.build,
                             env=dict(os.environ, VERIFY_WS=self.ws))
        if code == 0:
            return True, out
        lines = [l for l in out.splitlines() if not l.startswith(("#", "INFO:", "MS:", "base unit", "0x", "\\x"))]
        return False, "\n".join(lines)

    def ghidra(self):
        if self.args.no_ghidra:
            return True, "skipped"
        env = dict(os.environ, JAVA_HOME=os.path.join(TOOLS, "jdk"))
        with tempfile.TemporaryDirectory(prefix="ghidra-", dir=GHIDRA_TMP) as proj:
            elf = os.path.join(proj, "prog.elf")
            shutil.copy(self.path("prog.elf"), elf)
            cmd = [os.path.join(TOOLS, "ghidra", "support", "analyzeHeadless"), proj, "p", "-import", elf,
                   "-scriptPath", os.path.join(GATES, "ghidra"), "-preScript", "NoLibrarySignatures.java", "-postScript", "ExportAnalysis.java",
                   self.path("ghidra.json"), *self.ghidra_targets(), "-deleteProject"]
            code, out = self.run(cmd, timeout=600, env=env)
        if code != 0 or not os.path.exists(self.path("ghidra.json")):
            return False, "Ghidra headless run failed (harness problem, not yours):\n" + out[-3000:]
        code, out = self.run([sys.executable, os.path.join(GATES, "ghidra_gate.py"), self.path("ghidra.json"),
                              self.contract_path, os.path.join(self.ws, "decompiled.c")])
        if code != 0:
            return False, out
        return self.dag(with_ghidra=True)

    def ghidra_targets(self):
        given = set(self.contract.get("given", {}))
        static = json.load(open(self.path("static.json")))["functions"]
        return list(dict.fromkeys([*self.contract["functions"], *(n for n in static if n not in given)]))

    def execute(self):
        if os.path.exists(self.path("ghidra.json")):
            os.remove(self.path("ghidra.json"))
        stages = [("assemble", self.assemble), ("link", self.link), ("static-abi", self.static_abi), ("dag", self.dag)]
        if self.contract.get("entry"):
            stages += [("ghidra", self.ghidra)]
        else:
            stages += [("differential", self.suite), ("ghidra", self.ghidra), ("fuzz", self.fuzz)]
        stages += self.extras_stages()
        required = {"assemble", "link"}
        for name, fn in stages:
            ok = self.gate(name, fn)
            if not ok and (not self.args.all or name in required):
                break
        passed = all(r["ok"] for r in self.results) and len(self.results) == len(stages)
        if passed:
            print("ALL GATES PASSED")
        if self.args.log:
            snaps = os.path.join(os.path.dirname(self.args.log), "snapshots")
            os.makedirs(snaps, exist_ok=True)
            snap = os.path.join(snaps, f"{len(os.listdir(snaps)) + 1:03d}")
            os.makedirs(snap)
            for name, src in self.sources():
                if os.path.exists(src) and src.startswith(self.ws):
                    shutil.copy(src, os.path.join(snap, name))
            with open(self.args.log, "a") as f:
                f.write(json.dumps({"t": time.time(), "passed": passed, "snapshot": snap, "gates": self.results}) + "\n")
        if self.args.json:
            json.dump(self.results, open(self.args.json, "w"), indent=2)
        return passed

    def extras_stages(self):
        script = os.path.join(self.rung, "hidden", "gates.py")
        if not os.path.exists(script):
            return []
        code, out = self.run([sys.executable, script, "--list"])
        names = out.split()
        return [(n, (lambda n=n: self.rung_gate(script, n))) for n in names]

    def rung_gate(self, script, name):
        code, out = self.run([sys.executable, script, name, self.build, self.ws], timeout=900)
        return code == 0, out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--rung", required=True)
    ap.add_argument("--ws", required=True)
    ap.add_argument("--build", required=True)
    ap.add_argument("--log")
    ap.add_argument("--json")
    ap.add_argument("--all", action="store_true")
    ap.add_argument("--no-ghidra", action="store_true")
    ap.add_argument("--fuzz-seconds", type=int, default=30)
    args = ap.parse_args()
    sys.exit(0 if Pipeline(args).execute() else 1)


if __name__ == "__main__":
    main()
