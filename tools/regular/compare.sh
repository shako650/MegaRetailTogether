#!/usr/bin/env bash
# Compose the two matched Godot renders. The captions occupy a separate band.
set -euo pipefail
old="${1:-../Ryabina-05/build/watch/nod}"
new="${2:-build/watch/nod}"
out="${3:-build/compare.mp4}"
for dir in "$old" "$new"; do
  for i in {000..191}; do test -s "$dir/$i.png"; done
done
ffmpeg -v error -framerate 24 -i "$old/%03d.png" -framerate 24 -i "$new/%03d.png" \
  -filter_complex "[0:v][1:v]hstack=inputs=2:shortest=1,pad=1640:890:0:70:color=0xf8f6f0,drawbox=x=819:y=0:w=2:h=890:color=0xf8f6f0:t=fill,drawtext=font='DejaVu Sans':text='05   /   Было':fontsize=27:fontcolor=0x43403d:x=28:y=21,drawtext=font='DejaVu Sans':text='06   /   Стало':fontsize=27:fontcolor=0x78263b:x=848:y=21" \
  -frames:v 192 -c:v libx264 -threads 3 -pix_fmt yuv420p -crf 15 -movflags +faststart "$out"
