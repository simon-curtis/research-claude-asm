"""Run a candidate program with input fed in random-sized chunks, so short reads are exercised."""
import random
import subprocess
import threading
import time

SIGNALS = {11: "SIGSEGV", 7: "SIGBUS", 4: "SIGILL", 8: "SIGFPE", 31: "SIGSYS (forbidden syscall, killed by the sandbox)",
           9: "SIGKILL", 24: "SIGXCPU (CPU limit)"}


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

    threads = [threading.Thread(target=feed, args=(proc, data, random.Random(chunk_seed))),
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
        return f"was killed by signal {-code} {SIGNALS.get(-code, '')}"
    return f"exited with status {code}"
