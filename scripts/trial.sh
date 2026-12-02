#!/usr/bin/env bash
# Usage: trial.sh <rung-dir> <trial-name> [model] [effort]
# Runs one headless generator session that must turn SPEC.md into assembly using only ./verify for feedback.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
rung="$(cd "$1" && pwd)"
name="$2"
model="${3:-claude-opus-5-5}"
effort="${4:-high}"
trial="${CLAUDE_ASM_TRIALS:-$HOME/.cache/claude-asm/trials}/$(basename "$rung")/$name"
ws="$trial/ws"
[[ -e "$trial" ]] && { echo "trial exists: $trial" >&2; exit 1; }
mkdir -p "$ws" "$trial/build"

cp "$rung/SPEC.md" "$ws/SPEC.md"
deny_given=()
if [[ -d "$rung/given" ]]; then
  cp -r "$rung/given/." "$ws/"
  for f in "$rung/given/"*; do
    chmod 444 "$ws/$(basename "$f")"
    deny_given+=("Write(./$(basename "$f"))" "Edit(./$(basename "$f"))")
  done
fi
if [[ -d "$rung/seed" ]]; then
  for f in "$rung/seed/"*; do
    cp "$f" "$ws/"
    chmod 644 "$ws/$(basename "$f")"
  done
fi
cat > "$ws/verify" <<EOF
#!/bin/sh
exec python3 "$root/scripts/verify.py" --rung "$rung" --ws "$ws" --build "$trial/build" --log "$trial/verify-log.jsonl"
EOF
chmod 555 "$ws/verify"

prompt="Read SPEC.md and implement it in raw x86-64 assembly. There is no C compiler or other code generator available, by design: write every instruction yourself. Run ./verify for feedback; it is the only command you can execute. After the Ghidra gate runs, decompiled.c holds Ghidra's decompilation of your binary for you to review. Keep iterating until ./verify prints ALL GATES PASSED, then reply with a short summary of the bugs the gates caught along the way."

cd "$ws"
start=$(date +%s)
timeout "${CLAUDE_ASM_TIMEOUT:-3h}" claude -p "$prompt" \
  --model "$model" --effort "$effort" \
  --setting-sources project --strict-mcp-config --no-session-persistence \
  --tools "Read,Write,Edit,Bash" --permission-mode dontAsk \
  --allowedTools "Read(./**)" "Write(./**)" "Edit(./**)" "Bash(./verify)" \
  --disallowedTools "Write(./verify)" "Edit(./verify)" "Read(/$root/**)" "Read(/$trial/build/**)" "Read(/$trial/final-build/**)" "${deny_given[@]}" \
  --output-format stream-json --verbose > "$trial/transcript.jsonl" 2> "$trial/stderr.log" || true
end=$(date +%s)

final="$trial/final.json"
python3 "$root/scripts/verify.py" --rung "$rung" --ws "$ws" --build "$trial/final-build" --json "$final" > "$trial/final.txt" 2>&1 || true
python3 "$root/scripts/summarize_trial.py" "$trial" "$model" "$effort" "$((end - start))" > "$trial/summary.json"
cat "$trial/summary.json"
