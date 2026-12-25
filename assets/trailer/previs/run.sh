#!/usr/bin/env bash
# run.sh : paints in one turn of Blender the scenes stage.py left in jobs.json. About two seconds a picture, and some more to load each map.
export TEMP=D:/desa-studio-trabajo/tmp TMP=D:/desa-studio-trabajo/tmp
HERE="$(cd "$(dirname "$0")" && pwd -W)"; P=D:/desa-studio-trabajo/tanda1/v2/previs
B="$(ls -d "/c/Program Files/Blender Foundation"/*/blender.exe | tail -1)"
bash /d/desa-studio-trabajo/tanda1/turno.sh blender v2 "$B" -b --factory-startup --python "$HERE/paint.py" -- "$P/${1:-jobs}.json" "$P/l1/assets/page/make/bpy_paint.py" > "$P/${1:-jobs}.log" 2>&1
grep -E "^PAINTED|^FAILED|ALL_DONE|Error" "$P/${1:-jobs}.log" | tail -${2:-70}
