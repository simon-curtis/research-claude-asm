"""Replay every source snapshot a trial verified through all gates, so each real bug is attributed to every gate that catches it.

Usage: attribute.py <rung-dir> <trial-dir> [--jobs N] [--fuzz-seconds N]
Writes <trial-dir>/attribution.json and prints a matrix.
"""
import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def replay(rung, snap, fuzz_seconds):
    with tempfile.TemporaryDirectory(prefix="attr-") as d:
        ws, build = os.path.join(d, "ws"), os.path.join(d, "build")
        shutil.copytree(snap, ws)
        res = os.path.join(d, "res.json")
        subprocess.run([sys.executable, os.path.join(ROOT, "scripts", "verify.py"), "--rung", rung, "--ws", ws, "--build", build,
                        "--all", "--json", res, "--fuzz-seconds", str(fuzz_seconds)], capture_output=True, text=True, timeout=3600)
        gates = json.load(open(res)) if os.path.exists(res) else []
    return {g["gate"]: (g.get("caught_as") if not g["ok"] else "ok") for g in gates}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("rung")
    ap.add_argument("trial")
    ap.add_argument("--jobs", type=int, default=4)
    ap.add_argument("--fuzz-seconds", type=int, default=20)
    args = ap.parse_args()
    rung = os.path.abspath(args.rung)
    log = [json.loads(l) for l in open(os.path.join(args.trial, "verify-log.jsonl"))]
    snaps = [r.get("snapshot") for r in log]
    with ThreadPoolExecutor(args.jobs) as ex:
        rows = list(ex.map(lambda s: replay(rung, s, args.fuzz_seconds) if s and os.path.isdir(s) else {}, snaps))
    out = []
    for i, (entry, row) in enumerate(zip(log, rows)):
        first = next((g.get("caught_as") or g["gate"] for g in entry["gates"] if not g["ok"]), "PASS")
        out.append({"call": i + 1, "first_failure_seen": first, "all_gates": row})
    json.dump(out, open(os.path.join(args.trial, "attribution.json"), "w"), indent=2)
    gates = list(dict.fromkeys(g for r in rows for g in r))
    print("call  first-failure       " + " ".join(f"{g[:11]:>11}" for g in gates))
    for r in out:
        cells = " ".join(f"{('FAIL' if r['all_gates'].get(g) not in ('ok', None) else ('-' if g not in r['all_gates'] else 'ok')):>11}" for g in gates)
        print(f"{r['call']:4d}  {r['first_failure_seen'][:18]:18s}  {cells}")


if __name__ == "__main__":
    main()
