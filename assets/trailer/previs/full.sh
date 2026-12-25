#!/usr/bin/env bash
# full.sh : in one turn of Blender, paints every scene of jobs.json and makes the two films: v2/previs/previs-a.mp4 and previs-b.mp4
if [ "$1" != go ]; then exec bash /d/desa-studio-trabajo/tanda1/turno.sh blender v2 bash "$0" go; fi
export TEMP=D:/desa-studio-trabajo/tmp TMP=D:/desa-studio-trabajo/tmp
HERE="$(cd "$(dirname "$0")" && pwd -W)"; P=D:/desa-studio-trabajo/tanda1/v2/previs
B="$(ls -d "/c/Program Files/Blender Foundation"/*/blender.exe | tail -1)"
"$B" -b --factory-startup --python "$HERE/paint.py" -- "$P/jobs.json" "$P/l1/assets/page/make/bpy_paint.py" > "$P/jobs.log" 2>&1
grep -E "^FAILED|ALL_DONE" "$P/jobs.log"
for V in a b; do
  py -X utf8 "$HERE/animatic.py" $V && "$B" -b --factory-startup --python "$HERE/encode.py" -- "$P/frames-$V" "$P/sound-$V.wav" "$P/previs-$V.mp4" > "$P/encode-$V.log" 2>&1
  tail -2 "$P/encode-$V.log"; ls -la "$P/previs-$V.mp4"
done
