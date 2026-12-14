#!/usr/bin/env bash
# A filmstrip of the unmodified Godot screenshots, with captions below them.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
touch build/.gdignore
list=build/hud-sequence.txt
: >"$list"
for scene in shelf stock pay; do
  for mode in a b c; do
    echo "file '../screenshots/hud/${scene}_${mode}.png'" >>"$list"
    echo "duration 2" >>"$list"
  done
done
echo "file '../screenshots/hud/pay_c.png'" >>"$list"
filter="fps=12,pad=1600:972:0:0:color=0xf9f6ec"
choices=("А   Сдержанный" "Б   Рябина" "В   Погружение")
for i in 0 1 2; do
  filter+=",drawtext=fontfile=art/type/OpenSans-Semibold.ttf:fontsize=31:text='${choices[i]}':fontcolor=0x742733:x=(w-text_w)/2:y=920:enable='eq(mod(floor(t/2),3),$i)'"
done
ffmpeg -v error -f concat -safe 0 -i "$list" -vf "$filter" -t 18 -c:v libx264 -threads 2 -preset veryfast -pix_fmt yuv420p -crf 15 -movflags +faststart -y build/hud-compare.mp4
