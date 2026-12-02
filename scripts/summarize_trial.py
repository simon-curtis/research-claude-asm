"""Usage: summarize_trial.py <trial-dir> <model> <effort> <wall-seconds>"""
import json
import os
import sys


def main():
    trial, model, effort, wall = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4])
    log = os.path.join(trial, "verify-log.jsonl")
    runs = [json.loads(l) for l in open(log)] if os.path.exists(log) else []
    failures = []
    for r in runs:
        bad = [g for g in r["gates"] if not g["ok"]]
        failures.append(bad[0].get("caught_as") or bad[0]["gate"] if bad else "PASS")
    first_pass = next((i + 1 for i, f in enumerate(failures) if f == "PASS"), None)
    usage, cost, turns, result, denied = {}, None, None, None, []
    for line in open(os.path.join(trial, "transcript.jsonl")):
        try:
            ev = json.loads(line)
        except json.JSONDecodeError:
            continue
        if ev.get("type") == "result":
            usage = ev.get("usage", {})
            cost = ev.get("total_cost_usd")
            turns = ev.get("num_turns")
            result = ev.get("result")
            denied = [d.get("tool_name") + ": " + json.dumps(d.get("tool_input"))[:160] for d in ev.get("permission_denials", [])]
    final_path = os.path.join(trial, "final.json")
    final = json.load(open(final_path)) if os.path.exists(final_path) else []
    src = [f for f in os.listdir(os.path.join(trial, "ws")) if f.endswith(".s")]
    lines = sum(len(open(os.path.join(trial, "ws", f)).read().splitlines()) for f in src)
    print(json.dumps({
        "trial": trial, "model": model, "effort": effort, "wall_seconds": wall,
        "passed": bool(final) and all(g["ok"] for g in final),
        "verify_calls": len(runs), "first_pass_at_call": first_pass,
        "failure_sequence": failures,
        "asm_files": src, "asm_lines": lines,
        "turns": turns, "cost_usd": cost,
        "output_tokens": usage.get("output_tokens"), "input_tokens": usage.get("input_tokens"),
        "cache_read_tokens": usage.get("cache_read_input_tokens"),
        "permission_denials": denied, "final_message": result,
    }, indent=2))


if __name__ == "__main__":
    main()
