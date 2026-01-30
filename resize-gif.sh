#!/usr/bin/env bash
#
# Resize a GIF by a percentage using ffmpeg.
# Uses a two-pass palette so the resized GIF keeps good color quality.
#
# Usage: ./resize-gif.sh <input.gif> <percent> [output.gif]
#   percent - shrink (or grow) amount, 1-100 (e.g. 50 = half size).
#   If output is omitted, creates input_50pct.gif (using the percent in the name).
#

set -e

if [[ $# -lt 2 ]]; then
  echo "Usage: $0 <input.gif> <percent> [output.gif]"
  echo ""
  echo "  percent  - scale size, 1-100 (e.g. 50 = half width/height)"
  echo "  output   - optional; default is input_<percent>pct.gif"
  echo ""
  echo "Examples:"
  echo "  $0 animation.gif 50           → animation_50pct.gif (half size)"
  echo "  $0 animation.gif 25 out.gif  → out.gif (quarter size)"
  exit 1
fi

INPUT="$1"
PCT="$2"
OUTPUT="${3:-${INPUT%.*}_${PCT}pct.gif}"

if [[ ! -f "$INPUT" ]]; then
  echo "Error: input file not found: $INPUT"
  exit 1
fi

if ! [[ "$PCT" =~ ^[0-9]+$ ]] || [[ "$PCT" -lt 1 ]] || [[ "$PCT" -gt 100 ]]; then
  echo "Error: percent must be an integer between 1 and 100 (got: $PCT)"
  exit 1
fi

# Even dimensions for GIF; scale by percent
SCALE_EXPR="trunc(iw*${PCT}/100)*2:trunc(ih*${PCT}/100)*2"
PALETTE="$(mktemp -u).png"
trap 'rm -f "$PALETTE"' EXIT

echo "Generating palette at ${PCT}% size ..."
ffmpeg -y -i "$INPUT" -vf "scale=${SCALE_EXPR}:flags=lanczos,palettegen=stats_mode=diff" "$PALETTE" -loglevel warning

echo "Encoding resized GIF to $OUTPUT ..."
ffmpeg -y -i "$INPUT" -i "$PALETTE" -lavfi "scale=${SCALE_EXPR}:flags=lanczos[x];[x][1:v]paletteuse=dither=bayer:bayer_scale=5:diff_mode=rectangle" "$OUTPUT" -loglevel warning

echo "Done: $OUTPUT"
