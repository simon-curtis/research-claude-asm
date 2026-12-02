#!/usr/bin/env bash
# Checks the specifications and oracles themselves, independent of any generated assembly.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

echo "== Lean: rung 1 spec theorems and executable model"
(cd "$root/rungs/1-kernels/lean" && lake build 2>&1 | tail -1)
clang -O2 -o "$tmp/crossgen" "$root/rungs/1-kernels/lean/gen/crossgen.c" "$root/rungs/1-kernels/hidden/oracle.c"
"$tmp/crossgen" | "$root/rungs/1-kernels/lean/.lake/build/bin/crosscheck"

echo "== TLA+: rung 3 protocol model (invariants and liveness)"
(cd "$root/rungs/3-park/tla" && "$root/tools/jdk/bin/java" -cp "$root/tools/tla2tools.jar" tlc2.TLC -workers auto \
  -metadir "$tmp/tlc" MCPark 2>&1 | grep -E "No error|Error|violated|distinct states")

echo "== TLA+: reference simulator traces conform to the model"
python3 - "$root" "$tmp" <<'EOF'
import os, sys
sys.path.insert(0, os.path.join(sys.argv[1], "rungs/3-park/hidden"))
import gates
ref, _ = gates.build_tools(sys.argv[2])
os.makedirs(os.path.join(sys.argv[2], "ws"), exist_ok=True)
code = gates.gate_tla(sys.argv[2], os.path.join(sys.argv[2], "ws"), [ref])
print("reference traces conform" if code == 0 else "reference traces FAIL")
sys.exit(code)
EOF
