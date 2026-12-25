"""The sheet the user judges the icons with: big, and among those of other games, as small as Roblox shows them.
py assets/page/make/compare.py <out>. The icons of others are only looked at: they stay out of the repository."""

import random
import sys

from PIL import Image, ImageDraw

from kit import WORK, font

INK, PAPER, DIM = "#f4f4f6", "#191b1f", "#a9acb8"
NAMES = {"a": "A · La montaña", "b": "B · Demasiado grande", "c": "C · La bestia de oro"}


def rounded(picture: Image.Image, side: int) -> Image.Image:
    made = picture.convert("RGB").resize((side, side), Image.LANCZOS).convert("RGBA")
    mask = Image.new("L", (side * 4, side * 4), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, side * 4 - 1, side * 4 - 1), side // 2, 255)
    made.putalpha(mask.resize((side, side), Image.LANCZOS))
    return made


def main(out: str) -> None:
    ours = {name: Image.open(WORK / "icons" / f"{name}.png") for name in "abc"}
    others = [Image.open(p) for p in sorted((WORK / "others").glob("*.png"))]
    random.Random(7).shuffle(others)
    whole = Image.new("RGB", (1640, 1240), PAPER)
    pen = ImageDraw.Draw(whole)
    pen.text((40, 24), "Tres propuestas de icono", INK, font(34))
    for i, (name, picture) in enumerate(ours.items()):
        big = rounded(picture, 500)
        whole.paste(big, (40 + i * 530, 84), big)
        pen.text((44 + i * 530, 594), NAMES[name], INK, font(24))
    for row, (side, y, across, label) in enumerate(((150, 690, 9, "Como en la portada de Roblox, entre otros juegos"), (50, 1080, 21, "A 50 píxeles"))):
        pen.text((40, y - 40), label, DIM, font(20))
        spots = {"a": 1, "b": 4, "c": 7} if across == 9 else {"a": 3, "b": 10, "c": 16}
        kept = iter(others * 3)
        for line in range(2):
            for n in range(across):
                name = next((k for k, v in spots.items() if v == n and (line == 0 or across == 9)), None) if line == 0 else None
                small = rounded(ours[name] if name else next(kept), side)
                gap = (1640 - 80 - across * side) // (across - 1)
                whole.paste(small, (40 + n * (side + gap), y + line * (side + 18)), small)
    whole.save(out)


if __name__ == "__main__":
    main(sys.argv[1])
