#!/usr/bin/env bash
# film.sh <night|title|worlds-a|worlds-b> <words: yes|no> <name> <folders in v2/noche...> : finishes the frames and makes v2/noche/<name>.mp4 of them, in a short turn of Blender
export TEMP=D:/desa-studio-trabajo/tmp TMP=D:/desa-studio-trabajo/tmp
HERE="$(cd "$(dirname "$0")" && pwd -W)"; B="$(ls -d "/c/Program Files/Blender Foundation"/*/blender.exe | tail -1)"; N=D:/desa-studio-trabajo/tanda1/v2/noche; C=$1; W=$2; O=$3; shift 3
py -B -X utf8 "$HERE/finish.py" "$C" "$W" "$N/$O" "${@/#/$N/}" || exit 1
bash /d/desa-studio-trabajo/tanda1/turno.sh blender v2 "$B" -b --factory-startup --python "$HERE/../previs/encode.py" -- "$N/$O/frames" "$N/$O/sound.wav" "$N/$O.mp4" > "$N/$O-encode.log" 2>&1
ls -la "$N/$O.mp4"
