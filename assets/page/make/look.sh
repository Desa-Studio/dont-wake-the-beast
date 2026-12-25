#!/usr/bin/env bash
# Paints some pictures in one turn, one after another, and puts them in a sheet: look.sh <script> <names> [samples]
# A name is a letter, as in `look.sh thumbs abc`.
export TEMP=D:/desa-studio-trabajo/tmp TMP=D:/desa-studio-trabajo/tmp
bash /d/desa-studio-trabajo/tanda1/turno.sh blender l1 py assets/page/make/$1.py $2 $3 2>&1 | tail -n 12
py - "$1" "$2" <<'P'
import sys
from PIL import Image
base = f"D:/desa-studio-trabajo/tanda1/l1/{sys.argv[1]}"
made = [Image.open(f"{base}/{n}-look.png") for n in sys.argv[2]]
across = 3 if made[0].width < 900 else 2
w, h = made[0].size
row = Image.new("RGB", (w * min(across, len(made)), h * -(-len(made) // across)))
for i, m in enumerate(made):
    row.paste(m, (i % across * w, i // across * h))
row.save(f"{base}/all.png")
P
