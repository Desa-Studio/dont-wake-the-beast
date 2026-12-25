"""The last sheet: the three icons and the five thumbnails, large and as small as a phone shows them.
From the root: py -X utf8 assets/page/make/final.py <out>"""

import sys
from pathlib import Path

from PIL import Image, ImageDraw

from compare import DIM, INK, NAMES, PAPER, rounded
from deliver import TITLES
from kit import font

PAGE = Path(__file__).resolve().parents[1]


def main(out: str) -> None:
    whole = Image.new("RGB", (1960, 2560), PAPER)
    pen = ImageDraw.Draw(whole)
    pen.text((30, 24), "Carry a Sleeping Beast", INK, font(46))
    pen.text((30, 84), "Tres iconos para elegir uno, y las cinco miniaturas", DIM, font(24))
    for i, (name, label) in enumerate(NAMES.items()):
        icon, x = Image.open(PAGE / f"icon-{name}.png"), 30 + i * 640
        for side, a, b in ((460, 0, 0), (100, 480, 0), (50, 480, 116)):
            small = rounded(icon, side)
            whole.paste(small, (x + a, 136 + b), small)
        pen.text((x + 4, 606), label, INK, font(26))
    for i, title in enumerate(TITLES):
        thumb, x, y = Image.open(PAGE / f"thumb-{i + 1}.jpg"), 30 + i % 2 * 960, 680 + i // 2 * 590
        whole.paste(thumb.resize((940, 529), Image.LANCZOS), (x, y))
        pen.text((x, y + 535), title, INK, font(24))
        whole.paste(thumb.resize((231, 130), Image.LANCZOS), (990 + i % 3 * 250, 680 + 2 * 590 + i // 3 * 150))
    pen.text((990, 680 + 2 * 590 + 310), "En pequeño, como en el móvil", DIM, font(22))
    whole.save(out)


if __name__ == "__main__":
    main(sys.argv[1])
