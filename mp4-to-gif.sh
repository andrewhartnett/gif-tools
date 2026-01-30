#!/usr/bin/env bash
#
# Convert MP4 to high-quality GIF using ffmpeg.
# Uses a two-pass palette approach for better color accuracy (GIF is limited to 256 colors).
#
# Usage: ./mp4-to-gif.sh <input.mp4> [output.gif]
#   If output is omitted, uses input filename with .gif extension.
#
# Optional env vars:
#   SCALE   - width in pixels (e.g. 480); height auto. Default: no scaling.
#   FPS     - frames per second. Default: 10 (good balance of smoothness vs size).
#

set -e

if [[ $# -lt 1 ]]; then
  echo "Usage: $0 <input.mp4> [output.gif]"
  echo ""
  echo "Optional: SCALE=480 FPS=10 $0 input.mp4"
  exit 1
fi

INPUT="$1"
OUTPUT="${2:-${INPUT%.*}.gif}"

if [[ ! -f "$INPUT" ]]; then
  echo "Error: input file not found: $INPUT"
  exit 1
fi

SCALE="${SCALE:-}"
FPS="${FPS:-10}"
PALETTE="$(mktemp -u).png"
trap 'rm -f "$PALETTE"' EXIT

# Build scale filter if SCALE is set
SCALE_FILTER=""
if [[ -n "$SCALE" ]]; then
  SCALE_FILTER="scale=${SCALE}:-1:flags=lanczos,"
fi

echo "Generating palette from $INPUT ..."
ffmpeg -y -i "$INPUT" -vf "${SCALE_FILTER}fps=$FPS,palettegen=stats_mode=diff" "$PALETTE" -loglevel warning

echo "Encoding GIF to $OUTPUT ..."
ffmpeg -y -i "$INPUT" -i "$PALETTE" -lavfi "${SCALE_FILTER}fps=$FPS[x];[x][1:v]paletteuse=dither=bayer:bayer_scale=5:diff_mode=rectangle" "$OUTPUT" -loglevel warning

echo "Done: $OUTPUT"
