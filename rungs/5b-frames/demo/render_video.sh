#!/usr/bin/env bash
# Usage: render_video.sh <prog.elf from a passing rung 5b trial> <out.mp4> [still.png]
# Runs the 2,000-tick demo park in frames mode and encodes every frame at 30 fps, upscaled 2x with nearest-neighbour.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
prog="$1"
out="$2"
python3 "$here/make_park.py" | "$prog" --frames 1 \
  | ffmpeg -loglevel error -y -f image2pipe -c:v ppm -framerate 30 -i - \
      -vf scale=1280:800:flags=neighbor -c:v libx264 -crf 18 -preset slow -pix_fmt yuv420p "$out"
if [[ $# -ge 3 ]]; then
  ffmpeg -loglevel error -y -ss 40 -i "$out" -frames:v 1 -update 1 "$3"
fi
