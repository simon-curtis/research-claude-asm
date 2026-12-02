#!/usr/bin/env bash
# Copies trial outputs from the scratch trial area into results/ in the repository.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
trials="${CLAUDE_ASM_TRIALS:-$HOME/.cache/claude-asm/trials}"
mut="$(dirname "$trials")/mut"
out="$root/results"
rm -rf "$out"
for dir in "$trials"/*/*/; do
  rung="$(basename "$(dirname "$dir")")"
  name="$(basename "$dir")"
  [[ -f "$dir/summary.json" ]] || continue
  dest="$out/$rung/$name"
  mkdir -p "$dest"
  for f in "$dir"ws/*.s; do
    base="$(basename "$f")"
    [[ -f "$root/rungs/$rung/given/$base" ]] || cp "$f" "$dest/"
  done
  for f in summary.json verify-log.jsonl attribution.json final.txt transcript.jsonl; do
    [[ -f "$dir$f" ]] && cp "$dir$f" "$dest/"
  done
  if [[ -d "$dir/snapshots" ]]; then
    for s in "$dir"snapshots/*/; do
      mkdir -p "$dest/snapshots/$(basename "$s")"
      cp "$s"*.s "$dest/snapshots/$(basename "$s")/" 2>/dev/null || true
    done
  fi
done
if [[ -d "$mut" ]]; then
  mkdir -p "$out/mutation"
  cp "$mut"/*.json "$out/mutation/"
fi
"$root/scripts/scrub.sh" "$out"
find "$out" -type f | wc -l
