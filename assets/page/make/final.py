"""The last sheet: the icon and the five thumbnails, large and as small as a phone shows them.
From the root: py -X utf8 assets/page/make/final.py <out>"""

import sys
from pathlib import Path

from PIL import Image, ImageDraw

from deliver import TITLES
from kit import font

PAGE = Path(__file__).resolve().parents[1]
INK, PAPER, DIM = "#f4f4f6", "#191b1f", "#a9acb8"


def rounded(picture: Image.Image, side: int) -> Image.Image:
    made = picture.convert("RGB").resize((side, side), Image.LANCZOS).convert("RGBA")
    mask = Image.new("L", (side * 4, side * 4), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, side * 4 - 1, side * 4 - 1), side // 2, 255)
    made.putalpha(mask.resize((side, side), Image.LANCZOS))
    return made


def main(out: str) -> None:
    whole = Image.new("RGB", (1960, 2560), PAPER)
    pen = ImageDraw.Draw(whole)
    pen.text((30, 24), "Carry a Sleeping Beast", INK, font(46))
    pen.text((30, 84), "El icono y las cinco miniaturas, como se suben", DIM, font(24))
    icon = Image.open(PAGE / "icon.png")
    for side, x, y in ((460, 30, 136), (150, 530, 136), (100, 700, 136), (50, 820, 136)):
        small = rounded(icon, side)
        whole.paste(small, (x, y), small)
    pen.text((34, 606), "Icono", INK, font(26))
    for i, title in enumerate(TITLES):
        thumb, x, y = Image.open(PAGE / f"thumb-{i + 1}.jpg"), 30 + i % 2 * 960, 680 + i // 2 * 590
        whole.paste(thumb.resize((940, 529), Image.LANCZOS), (x, y))
        pen.text((x, y + 535), title, INK, font(24))
        whole.paste(thumb.resize((231, 130), Image.LANCZOS), (990 + i % 3 * 250, 680 + 2 * 590 + i // 3 * 150))
    pen.text((990, 680 + 2 * 590 + 310), "En pequeño, como en el móvil", DIM, font(22))
    whole.save(out)


if __name__ == "__main__":
    main(sys.argv[1])
