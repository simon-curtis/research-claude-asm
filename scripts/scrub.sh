#!/usr/bin/env bash
# Replaces machine-specific paths and the local user name in collected results with generic values.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
target="${1:-$root/results}"
export SCRUB_ROOT="$root" SCRUB_HOME="$HOME" SCRUB_SLUG="${HOME//\//-}" SCRUB_USER="$(id -un)"
find "$target" -type f \( -name '*.json' -o -name '*.jsonl' -o -name '*.txt' -o -name '*.s' \) -print0 |
  xargs -0 -r perl -pi -e '
    s#\Q$ENV{SCRUB_ROOT}\E#<repo>#g;
    s#\Q$ENV{SCRUB_HOME}\E#/home/user#g;
    s#\Q$ENV{SCRUB_SLUG}\E-#-home-user-#g;
    s#(\s)\Q$ENV{SCRUB_USER}\E(\s+\d+ [A-Z][a-z]{2} )#${1}user${2}#g;
  '
