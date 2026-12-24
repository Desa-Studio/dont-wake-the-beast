"""Puts the views of a treadmill in one sheet: py sheet.py <out> <levels...>; with `all`, the whole ladder."""

import sys
from pathlib import Path

from PIL import Image

ORDER = ("run", "run_awake", "front", "front_awake", "side", "back")


def join(files, columns, side, target):
    sheet = Image.new("RGB", (columns * side, -(-len(files) // columns) * side), "white")
    for i, file in enumerate(files):
        with Image.open(file) as image:
            sheet.paste(image.convert("RGB").resize((side, side), Image.LANCZOS), (i % columns * side, i // columns * side))
    sheet.save(target, quality=88)


def main(out, *levels):
    views = Path(out) / "views"
    if levels == ("all",):
        found = sorted(views.glob("*_front_awake.png"), key=lambda f: int(f.name.split("_")[0]))
        join(found, 4, 480, Path(out) / "ladder.jpg")
        join(found, 11, 110, Path(out) / "small.jpg")
        return
    if levels[0] == "draft":
        join([views / f"{level}_{view}.png" for level in levels[1:] for view in ORDER[2:]], 4, 400, Path(out) / "draft.jpg")
        return
    for level in levels:
        join([views / f"{level}_{view}.png" for view in ORDER], 3, 560, Path(out) / f"{level}.jpg")


main(*sys.argv[1:])
