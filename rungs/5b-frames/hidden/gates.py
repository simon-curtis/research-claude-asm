"""Rung 5b gates: the rung 3 gates as regressions, plus a byte-exact frames gate.

Usage: gates.py --list | gates.py <gate> <build-dir> <ws-dir> [--candidate BIN] [--no-sandbox]
"""
import importlib.util
import math
import os
import struct
import subprocess
import sys
import time
import zlib
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
spec = importlib.util.spec_from_file_location("park_gates", os.path.join(ROOT, "rungs/3-park/hidden/gates.py"))
park = importlib.util.module_from_spec(spec)
spec.loader.exec_module(park)

GATES = ["scenarios", "spock-trace", "frames"]
HEADER = b"P6\n640 400\n255\n"
FRAME = len(HEADER) + 640 * 400 * 3


def build_frames_ref(build):
    ref = os.path.join(build, "frames_ref")
    if not os.path.exists(ref):
        subprocess.run(["clang", "-O2", "-o", ref, os.path.join(HERE, "frames_ref.c"),
                        os.path.join(ROOT, "rungs/5a-render/hidden/oracle.c"),
                        os.path.join(ROOT, "rungs/1-kernels/hidden/oracle.c"),
                        os.path.join(ROOT, "rungs/2-pathfind/hidden/oracle.c")], check=True)
    return ref


def ticks_of(text):
    return int(text.split()[-2])


def frame_cases():
    by_name = dict(park.scenarios())
    picks = [("fixed-0", 1), ("fixed-0", 20000), ("fixed-1", 7), ("fixed-2", 250), ("fixed-3", 1)]
    for name in [f"tiny-{i}" for i in range(8)] + [f"small-{i}" for i in range(4)] + ["large-0", "large-1"]:
        t = ticks_of(by_name[name])
        picks.append((name, max(1, math.ceil(t / 9)) + (1 if t > 30 else 0)))
    return [(name, by_name[name], k) for name, k in picks]


def png(path, rgb):
    raw = b"".join(b"\x00" + rgb[y * 1920:(y + 1) * 1920] for y in range(400))
    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
    with open(path, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", 640, 400, 8, 2, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(raw, 6)) + chunk(b"IEND", b""))


def pixel_report(ws, expect, got):
    count, first = 0, None
    diff = bytearray(len(expect))
    for i in range(0, len(expect), 3):
        e, g = expect[i:i + 3], got[i:i + 3]
        if e == g:
            diff[i:i + 3] = bytes(c // 3 for c in e)
        else:
            diff[i:i + 3] = b"\xff\x00\xff"
            count += 1
            if first is None:
                first = (i // 3, e, g)
    png(os.path.join(ws, "expected.png"), expect)
    png(os.path.join(ws, "got.png"), got.ljust(len(expect), b"\x00"))
    png(os.path.join(ws, "diff.png"), bytes(diff))
    p, e, g = first
    return (f"{count} pixels differ. First at (x={p % 640}, y={p // 640}): expected rgb{tuple(e)}, got rgb{tuple(g)}\n"
            "expected.png, got.png and diff.png are in your directory")


def check_frames(name, text, k, ref, cand, ws):
    start = time.time()
    _, expect, _ = park.run([ref, "--frames", str(k)], text, 120, 1)
    ref_secs = time.time() - start
    code, got, _ = park.run([*cand, "--frames", str(k)], text, max(20, 20 * ref_secs), hash(name) & 0xFFFF)
    if code == 0 and got == expect:
        return None
    t = ticks_of(text)
    frames = len(expect) // FRAME
    msg = [f"scenario {name}, arguments: --frames {k} (T = {t}, so {frames} frames, {len(expect)} bytes expected)"]
    if code != 0:
        msg.append(f"your program {park.describe_exit(code)}")
    msg.append(f"your program wrote {len(got)} bytes ({len(got) / FRAME:.3f} frames)")
    for i in range(frames):
        e, g = expect[i * FRAME:(i + 1) * FRAME], got[i * FRAME:(i + 1) * FRAME]
        if e == g:
            continue
        msg.append(f"first differing frame: index {i}, written after tick {i * k}")
        if len(g) < len(HEADER) or g[:len(HEADER)] != HEADER:
            msg.append(f"frame header: expected {HEADER!r}, got {g[:len(HEADER)]!r}")
        else:
            msg.append(pixel_report(ws, e[len(HEADER):], g[len(HEADER):]))
        break
    else:
        if len(got) > len(expect):
            msg.append(f"all {frames} expected frames match, then {len(got) - len(expect)} extra bytes follow")
    with open(os.path.join(ws, "failing_input.txt"), "w") as f:
        f.write(text)
    msg.append("input saved to failing_input.txt")
    if len(text) < 1500:
        msg.append("input:\n" + text)
    return "\n".join(msg)


def gate_frames(build, ws, cand):
    ref = build_frames_ref(build)
    cases = frame_cases()
    with ThreadPoolExecutor(6) as ex:
        results = list(ex.map(lambda c: check_frames(c[0], c[1], c[2], ref, cand, ws), cases))
    for r in results:
        if r:
            print("GATE FAILED: frames\n" + r)
            return 1
    for f in ("failing_input.txt", "expected.png", "got.png", "diff.png"):
        p = os.path.join(ws, f)
        if os.path.exists(p):
            os.remove(p)
    return 0


def main():
    if sys.argv[1] == "--list":
        print(" ".join(GATES))
        return 0
    gate, build, ws = sys.argv[1:4]
    rest = sys.argv[4:]
    cand_bin = rest[rest.index("--candidate") + 1] if "--candidate" in rest else os.path.join(build, "prog.elf")
    _, sandbox = park.build_tools(build)
    cand = [cand_bin] if "--no-sandbox" in rest else [sandbox, cand_bin]
    return {"scenarios": park.gate_scenarios, "spock-trace": park.gate_spock, "frames": gate_frames}[gate](build, ws, cand)


if __name__ == "__main__":
    sys.exit(main())
