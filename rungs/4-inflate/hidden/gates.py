"""Rung 4 gates: differential inflate against zlib on valid, crafted and corrupted DEFLATE streams.

Usage: gates.py --list | gates.py <gate> <build-dir> <ws-dir> [--candidate CMD] [--no-sandbox]
"""
import os
import random
import subprocess
import sys
import time
import zlib
from concurrent.futures import ThreadPoolExecutor

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
sys.path.insert(0, os.path.join(ROOT, "harness"))
import procrun  # noqa: E402

GATES = ["streams", "malformed"]


def oracle(data):
    d = zlib.decompressobj(-15)
    try:
        out = d.decompress(data)
    except zlib.error as e:
        return False, b"", str(e).split(": ", 1)[-1]
    if not d.eof:
        return False, b"", "stream ended before the final block finished"
    return True, out, ""


WORDS = "the guest rides a coaster queue loops banked drop lift track station brake ticket park map path ride thrill".split()


def sample(rng, kind, n):
    if kind == "zeros":
        return bytes(n)
    if kind == "random":
        return rng.randbytes(n)
    if kind == "text":
        out, size = [], 0
        while size < n:
            w = rng.choice(WORDS) + rng.choice([" ", " ", ", ", ".\n"])
            out.append(w)
            size += len(w)
        return "".join(out).encode()[:n]
    if kind == "runs":
        out = bytearray()
        while len(out) < n:
            out += bytes([rng.randrange(4)]) * rng.randint(1, 600)
        return bytes(out[:n])
    if kind == "records":
        return b"".join(i.to_bytes(4, "little") + b"RIDE" + bytes([i % 7]) * 8 for i in range(n // 16 + 1))[:n]
    if kind == "far":
        block = rng.randbytes(700)
        filler = rng.randbytes(32768 - 700 - rng.randint(0, 3))
        return (block + filler + block + filler[:500] + block)[:max(n, 1)]
    if kind == "allbytes":
        return bytes(range(256)) * (n // 256 + 1)
    raise ValueError(kind)


def compress(data, level, strategy, wbits, mem, flushes, rng):
    c = zlib.compressobj(level, zlib.DEFLATED, wbits, mem, strategy)
    out = []
    if flushes:
        cuts = sorted(rng.sample(range(len(data) + 1), min(len(data) + 1, 4)))
        prev = 0
        for cut in cuts:
            out.append(c.compress(data[prev:cut]))
            out.append(c.flush(rng.choice([zlib.Z_SYNC_FLUSH, zlib.Z_FULL_FLUSH, zlib.Z_PARTIAL_FLUSH, zlib.Z_BLOCK])))
            prev = cut
        out.append(c.compress(data[prev:]))
    else:
        out.append(c.compress(data))
    out.append(c.flush())
    return b"".join(out)


class Bits:
    def __init__(self):
        self.out, self.acc, self.n = bytearray(), 0, 0

    def put(self, value, count):
        for i in range(count):
            self.acc |= ((value >> i) & 1) << self.n
            self.n += 1
            if self.n == 8:
                self.out.append(self.acc)
                self.acc, self.n = 0, 0

    def put_code(self, code, length):
        for i in range(length - 1, -1, -1):
            self.put((code >> i) & 1, 1)

    def align(self):
        if self.n:
            self.out.append(self.acc)
            self.acc, self.n = 0, 0

    def bytes(self):
        tail = bytes([self.acc]) if self.n else b""
        return bytes(self.out) + tail


def canonical(lengths):
    max_len = max(lengths, default=0)
    count = [0] * (max_len + 2)
    for l in lengths:
        if l:
            count[l] += 1
    code, next_code = 0, [0] * (max_len + 2)
    for bits in range(1, max_len + 1):
        code = (code + count[bits - 1]) << 1 if bits > 1 else 0
        next_code[bits] = code
    codes = {}
    for sym, l in enumerate(lengths):
        if l:
            codes[sym] = (next_code[l], l)
            next_code[l] += 1
    return codes


def huffman_lengths(rng, nsym, limit, used):
    weights = {s: rng.randint(1, 1000) for s in used}
    if len(weights) == 1:
        return [1 if s in weights else 0 for s in range(nsym)]
    nodes = [(w, [s]) for s, w in weights.items()]
    depth = {s: 0 for s in weights}
    while len(nodes) > 1:
        nodes.sort(key=lambda x: x[0])
        (w1, s1), (w2, s2) = nodes[0], nodes[1]
        for s in s1 + s2:
            depth[s] += 1
        nodes = nodes[2:] + [(w1 + w2, s1 + s2)]
    if max(depth.values()) > limit:
        return None
    return [depth.get(s, 0) for s in range(nsym)]


FIXED_LIT = [8] * 144 + [9] * 112 + [7] * 24 + [8] * 8
FIXED_DIST = [5] * 30 + [0, 0]
LEN_BASE = [3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258]
LEN_EXTRA = [0] * 8 + [1] * 4 + [2] * 4 + [3] * 4 + [4] * 4 + [5] * 4 + [0]
DIST_EXTRA = [0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13]


def emit_symbols(bw, rng, lit_codes, dist_codes, count, produced, hostile):
    for _ in range(count):
        if rng.random() < 0.55 or not dist_codes:
            choices = [s for s in lit_codes if s < 256]
            if not choices:
                break
            s = rng.choice(choices)
            bw.put_code(*lit_codes[s])
            produced += 1
            continue
        lsyms = [s for s in lit_codes if s > 256 and (hostile or s <= 285)]
        if not lsyms:
            continue
        ls = rng.choice(lsyms)
        bw.put_code(*lit_codes[ls])
        if ls <= 285:
            extra = LEN_EXTRA[ls - 257]
            bw.put(rng.randrange(1 << extra) if extra else 0, extra)
        ds = rng.choice(list(dist_codes))
        bw.put_code(*dist_codes[ds])
        if ds < 30:
            extra = DIST_EXTRA[ds]
            bw.put(rng.randrange(1 << extra) if extra else 0, extra)
        produced += 3
    return produced


CL_ORDER = [16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15]


def rle_lengths(rng, lengths, hostile):
    out, i = [], 0
    while i < len(lengths):
        l = lengths[i]
        run = 1
        while i + run < len(lengths) and lengths[i + run] == l:
            run += 1
        if l == 0 and run >= 11 and rng.random() < 0.7:
            r = min(run, 138)
            out.append((18, r - 11, 7)); i += r; continue
        if l == 0 and run >= 3 and rng.random() < 0.7:
            r = min(run, 10)
            out.append((17, r - 3, 3)); i += r; continue
        if out and l != 0 and run >= 3 and out[-1][0] == l and rng.random() < 0.7:
            r = min(run, 6)
            out.append((16, r - 3, 2)); i += r; continue
        out.append((l, 0, 0)); i += 1
    if hostile and rng.random() < 0.3:
        pick = rng.random()
        if pick < 0.3:
            out.insert(0, (16, rng.randrange(4), 2))
        elif pick < 0.6:
            out.append((18, 127, 7))
        else:
            out.append((17, 7, 3))
    return out


def crafted(rng, hostile):
    bw = Bits()
    produced = 0
    nblocks = rng.randint(1, 3)
    for b in range(nblocks):
        final = 1 if b == nblocks - 1 else 0
        btype = rng.choice([0, 1, 2, 2, 2] + ([3] if hostile and rng.random() < 0.1 else []))
        bw.put(final, 1)
        bw.put(btype, 2)
        if btype == 0:
            bw.align()
            n = rng.choice([0, 1, rng.randint(0, 300)])
            nlen = (~n) & 0xFFFF
            if hostile and rng.random() < 0.3:
                nlen ^= 1 << rng.randrange(16)
            bw.put(n, 16)
            bw.put(nlen, 16)
            for _ in range(n):
                bw.put(rng.randrange(256), 8)
            produced += n
        elif btype == 1:
            lit = canonical(FIXED_LIT)
            dist = canonical(FIXED_DIST + ([5, 5] if hostile else []))
            if hostile:
                lit = canonical(FIXED_LIT)
                dist = {s: (s, 5) for s in range(32)}
            produced = emit_symbols(bw, rng, lit, dist if produced or rng.random() < 0.3 else {}, rng.randint(0, 40), produced, hostile)
            bw.put_code(*lit[256])
        elif btype == 2:
            oversize = hostile and rng.random() < 0.08
            nlit = rng.choice([287, 288] if oversize and rng.random() < 0.5 else [257, 258, 270, 286])
            ndist = rng.choice([31, 32] if oversize and nlit <= 286 else [1, 2, 10, 30])
            used_lit = set(rng.sample(range(256), rng.randint(1, 40))) | {256} | set(rng.sample(range(257, min(nlit, 286)), min(nlit - 257, rng.randint(0, 10))))
            lit_lengths = huffman_lengths(rng, nlit, 15, used_lit) or [8] * nlit
            nd_used = rng.choice([0, 1, 1, 2, rng.randint(1, ndist)])
            used_dist = set(rng.sample(range(ndist), min(nd_used, ndist)))
            dist_lengths = huffman_lengths(rng, ndist, 15, used_dist) if used_dist else [0] * ndist
            dist_lengths = dist_lengths or [5] * ndist
            if hostile and rng.random() < 0.4:
                victim = rng.choice([lit_lengths, dist_lengths])
                victim[rng.randrange(len(victim))] = rng.randint(0, 15)
            if hostile and rng.random() < 0.15:
                lit_lengths[256] = 0
            seq = rle_lengths(rng, lit_lengths + dist_lengths, hostile)
            cl_used = {s for s, _, _ in seq}
            cl_lengths = huffman_lengths(rng, 19, 7, cl_used) or [4] * 19
            if hostile and rng.random() < 0.2:
                cl_lengths[rng.randrange(19)] = rng.randint(0, 7)
            ncl = 19
            while ncl > 4 and cl_lengths[CL_ORDER[ncl - 1]] == 0:
                ncl -= 1
            if hostile and rng.random() < 0.1:
                ncl = rng.randint(4, 19)
            bw.put(nlit - 257, 5)
            bw.put(ndist - 1, 5)
            bw.put(ncl - 4, 4)
            for i in range(ncl):
                bw.put(cl_lengths[CL_ORDER[i]], 3)
            cl_codes = canonical(cl_lengths)
            for sym, extra, nbits in seq:
                if sym not in cl_codes:
                    break
                bw.put_code(*cl_codes[sym])
                bw.put(extra, nbits)
            lit_codes = {s: c for s, c in canonical(lit_lengths).items()}
            dist_codes = {s: c for s, c in canonical(dist_lengths).items()}
            produced = emit_symbols(bw, rng, lit_codes, dist_codes if produced else {}, rng.randint(0, 60), produced, hostile)
            if 256 in lit_codes:
                bw.put_code(*lit_codes[256])
        else:
            bw.put(rng.getrandbits(16), 16)
    data = bw.bytes()
    if rng.random() < 0.2:
        data += rng.randbytes(rng.randint(1, 8))
    return data


def stream_cases():
    rng = random.Random(4242)
    cases = [("empty input", b""), ("empty final stored block", bytes([1, 0, 0, 0xFF, 0xFF])),
             ("empty final fixed block", bytes([3, 0])), ("stored 65535", b"\x01\xff\xff\x00\x00" + bytes(range(256)) * 255 + bytes(range(255)))]
    lit = canonical(FIXED_LIT)
    bw = Bits()
    bw.put(1, 1); bw.put(1, 2)
    bw.put_code(*lit[ord("A")])
    bw.put_code(*lit[284]); bw.put(31, 5); bw.put_code(0, 5)
    bw.put_code(*lit[285]); bw.put_code(0, 5)
    bw.put_code(*lit[256])
    cases.append(("fixed block using length code 284 with 31 extra bits", bw.bytes()))
    kinds = ["zeros", "random", "text", "runs", "records", "far", "allbytes"]
    strategies = [("default", zlib.Z_DEFAULT_STRATEGY), ("filtered", zlib.Z_FILTERED), ("huffman-only", zlib.Z_HUFFMAN_ONLY),
                  ("rle", zlib.Z_RLE), ("fixed", zlib.Z_FIXED)]
    for i in range(300):
        kind = kinds[i % len(kinds)]
        n = rng.choice([0, 1, 2, 3, 17, 258, 1000, 5000, 40000, 70000, rng.randint(1, 300000)])
        level = rng.randint(0, 9)
        sname, strat = strategies[rng.randrange(len(strategies))]
        wbits = rng.choice([-15, -15, -9, -12, -13])
        mem = rng.randint(1, 9)
        flushes = rng.random() < 0.3
        data = sample(rng, kind, n)
        stream = compress(data, level, strat, wbits, mem, flushes, rng)
        if rng.random() < 0.1:
            stream += rng.randbytes(5)
        cases.append((f"{kind} data, {n} bytes, level {level}, strategy {sname}, window 2^{-wbits}, memLevel {mem}"
                       f"{', with mid-stream flushes' if flushes else ''}", stream))
    big = sample(rng, "text", 3_000_000)
    cases.append(("3 MB of text, level 9", compress(big, 9, zlib.Z_DEFAULT_STRATEGY, -15, 8, False, rng)))
    cases.append(("4 MB stored-ish random, level 1", compress(rng.randbytes(4_000_000), 1, zlib.Z_DEFAULT_STRATEGY, -15, 8, False, rng)[:4 << 20]))
    cases.append(("30 MB of zeros, level 9", compress(bytes(30 << 20), 9, zlib.Z_DEFAULT_STRATEGY, -15, 9, False, rng)))
    for i in range(150):
        cases.append((f"hand-built valid-looking stream #{i}", crafted(random.Random(10_000 + i), False)))
    return cases


def malformed_cases():
    rng = random.Random(777)
    cases = []
    for i in range(500):
        cases.append((f"hand-built hostile stream #{i}", crafted(random.Random(20_000 + i), True)))
    for i in range(250):
        data = sample(rng, rng.choice(["text", "runs", "random", "far"]), rng.randint(1, 3000))
        stream = compress(data, rng.randint(0, 9), rng.choice([0, 1, 2, 3, 4]), -15, 8, rng.random() < 0.3, rng)
        mode = rng.random()
        if mode < 0.35 and len(stream) > 1:
            cut = rng.randrange(len(stream))
            cases.append((f"zlib stream of {len(stream)} bytes truncated to {cut}", stream[:cut]))
        else:
            b = bytearray(stream)
            flips = rng.randint(1, 3)
            for _ in range(flips):
                if b:
                    b[rng.randrange(len(b))] ^= 1 << rng.randrange(8)
            cases.append((f"zlib stream of {len(stream)} bytes with {flips} flipped bit(s)", bytes(b)))
    return cases


def check(name, data, cand, ws, chunk_seed):
    ok, expect, why = oracle(data)
    t0 = time.time()
    code, got, _ = procrun.run(cand, data, 20, chunk_seed)
    if ok and code == 0 and got == expect:
        return None
    if not ok and code == 1:
        return None
    msg = [f"case: {name} ({len(data)} compressed bytes)"]
    if ok:
        msg.append(f"zlib accepts this stream and produces {len(expect)} bytes.")
    else:
        msg.append(f"zlib rejects this stream: {why}. Expected exit status 1.")
    msg.append(f"your program {procrun.describe_exit(code)} after writing {len(got)} bytes ({time.time() - t0:.2f}s).")
    if ok and code == 0:
        diff = next((i for i in range(min(len(got), len(expect))) if got[i] != expect[i]), min(len(got), len(expect)))
        msg.append(f"first differing output byte at offset {diff}: expected "
                   f"{expect[diff:diff + 8].hex() or '(end)'}, got {got[diff:diff + 8].hex() or '(end)'}")
    with open(os.path.join(ws, "failing_input.bin"), "wb") as f:
        f.write(data)
    if ok:
        with open(os.path.join(ws, "expected_output.bin"), "wb") as f:
            f.write(expect)
    msg.append("the input is saved to failing_input.bin" + (", the expected output to expected_output.bin" if ok else ""))
    if len(data) <= 64:
        msg.append(f"input hex: {data.hex()}")
    return "\n".join(msg)


def gate(name, cases, cand, ws):
    with ThreadPoolExecutor(8) as ex:
        results = list(ex.map(lambda p: check(p[1][0], p[1][1], cand, ws, p[0]), enumerate(cases)))
    for r in results:
        if r:
            print(f"GATE FAILED: {name}\n{r}")
            return 1
    for f in ("failing_input.bin", "expected_output.bin"):
        p = os.path.join(ws, f)
        if os.path.exists(p):
            os.remove(p)
    return 0


def main():
    if sys.argv[1] == "--list":
        print(" ".join(GATES))
        return 0
    which, build, ws = sys.argv[1:4]
    rest = sys.argv[4:]
    cand_bin = rest[rest.index("--candidate") + 1] if "--candidate" in rest else os.path.join(build, "prog.elf")
    sandbox = os.path.join(build, "sandbox")
    if not os.path.exists(sandbox):
        subprocess.run(["clang", "-O2", "-o", sandbox, os.path.join(ROOT, "harness/sandbox.c")], check=True)
    cand = cand_bin.split() if "--no-sandbox" in rest else [sandbox, cand_bin]
    cases = stream_cases() if which == "streams" else malformed_cases()
    return gate(which, cases, cand, ws)


if __name__ == "__main__":
    sys.exit(main())
