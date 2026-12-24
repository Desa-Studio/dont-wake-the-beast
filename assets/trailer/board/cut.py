"""Cuts the pictures the storyboard is drawn with: the approved beasts out of their sheets and the places out of the
captures of the game. py -X utf8 assets/trailer/board/cut.py <out>"""

import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[3]
OUT = Path(sys.argv[1])
# Where each view is in a sheet of 2352 x 2542, as column, row and the height of its row.
VIEWS = {"stand": (1, 0), "side": (1, 1), "nap": (0, 2), "napside": (1, 2)}
ROWS = ((130, 890), (940, 1690), (1740, 2500))
PLACES = {
    "meadow": "05-meadow", "above": "06-meadow-arriba", "swamp": "07-swamp", "canyon": "09-canyon", "dragon": "10-canyon-fondo",
    "frost": "13-frost", "volcano": "16-volcano", "base": "01-base", "exit": "02-salida",
}  # fmt: skip


def cut(sheet: Image.Image, view: str) -> Image.Image:
    column, row = VIEWS[view]
    top, low = ROWS[row]
    cell = sheet.crop((column * 784, top, column * 784 + 784, low))
    pixels = np.asarray(cell, float)
    # The paper and the disc of shade a sleeper lies on, and only where they touch the edge: a horn is as light as they are.
    disc = np.array((203, 208, 197), float)
    empty = np.minimum(np.abs(pixels - pixels[4, 4]).sum(axis=2), np.abs(pixels - disc).sum(axis=2)) < 22
    around = Image.fromarray(np.where(empty, 0, 255).astype(np.uint8)).copy()  # one over an array cannot be painted
    ImageDraw.floodfill(around, (0, 0), 128)
    mask = Image.fromarray(np.where(np.asarray(around) == 128, 0, 255).astype(np.uint8)).filter(ImageFilter.MedianFilter(7))
    made = cell.convert("RGBA")
    made.putalpha(mask.filter(ImageFilter.GaussianBlur(0.8)))
    return made.crop(mask.getbbox())


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for rarity in ("common", "uncommon", "rare", "epic"):
        sheet = Image.open(ROOT / f"creatures/approved/meadow_{rarity}/sheet.png").convert("RGB")
        for view in VIEWS:
            cut(sheet, view).save(OUT / f"{rarity}-{view}.png")
    for name, file in PLACES.items():
        both = Image.open(ROOT / f"specs/003-mapa-voxel/jugado/{file}.jpg").convert("RGB")
        # The capture of the game is the right half, under its title.
        both.crop((1122, 58, 2214, 672)).save(OUT / f"{name}.png")


main()
