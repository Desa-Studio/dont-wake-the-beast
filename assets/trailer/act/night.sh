#!/usr/bin/env bash
# night.sh <folder in v2/noche> <width> <samples> [look | shots...] : paints night.py in one turn of Blender. With SCENE=worlds, worlds.py,
# and then a or b, the script, goes before the shots
export TEMP=D:/desa-studio-trabajo/tmp TMP=D:/desa-studio-trabajo/tmp PYTHONDONTWRITEBYTECODE=1
HERE="$(cd "$(dirname "$0")" && pwd -W)"; B="$(ls -d "/c/Program Files/Blender Foundation"/*/blender.exe | tail -1)"; N=D:/desa-studio-trabajo/tanda1/v2/noche; mkdir -p $N; F=$1; shift
L=$N/$F-$$.log
bash /d/desa-studio-trabajo/tanda1/turno.sh blender v2 "$B" -b --factory-startup --python-exit-code 1 --python "$HERE/${SCENE:-night}.py" -- "$N/$F" "$@" > "$L" 2>&1
grep -E "built|NIGHT_DONE|Error|error:" "$L" | tail -4; tail -1 "$L"
