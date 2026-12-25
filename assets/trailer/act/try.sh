#!/usr/bin/env bash
# try.sh : in one turn of Blender, checks that it agrees with the numbers of moves.py and paints 20 small frames in v2/escena/try
export TEMP=D:/desa-studio-trabajo/tmp TMP=D:/desa-studio-trabajo/tmp PYTHONDONTWRITEBYTECODE=1
HERE="$(cd "$(dirname "$0")" && pwd -W)"; B="$(ls -d "/c/Program Files/Blender Foundation"/*/blender.exe | tail -1)"; L=D:/desa-studio-trabajo/tanda1/v2/escena/try.log
bash /d/desa-studio-trabajo/tanda1/turno.sh blender v2 "$B" -b --factory-startup --python-exit-code 1 --python "$HERE/play.py" -- try > "$L" 2>&1
grep -E "AGREES|DIFFERS|TRY_DONE|Error" "$L"
