"""Takes the finished pictures to assets/page, as they are uploaded, and puts together the sheets the user judges.
py -X utf8 assets/page/make/deliver.py icons|thumbs <folder of the sheets>"""

import shutil
import sys
from pathlib import Path

from PIL import Image, ImageDraw

import compare
from kit import WORK, font

PAGE = Path(__file__).resolve().parents[1]
HEAVIEST = 3 * 1024 * 1024  # over this Roblox does not try a thumbnail on each player
TITLES = ("1 · El robo de puntillas", "2 · La carreta huyendo", "3 · La Legendary", "4 · El corral lleno", "5 · Los cinco biomas")


def icons(out: Path) -> None:
    for name in "abc":
        picture = Image.open(WORK / "icons" / f"{name}.png").convert("RGB")
        assert picture.size == (512, 512), (name, picture.size)
        picture.save(PAGE / f"icon-{name}.png", optimize=True)
        shutil.copy(PAGE / f"icon-{name}.png", out)
    compare.main(str(out / "lamina-iconos.png"))


def thumbs(out: Path) -> None:
    whole = Image.new("RGB", (1960, 1830), "#191b1f")
    pen = ImageDraw.Draw(whole)
    pen.text((30, 18), "Cinco miniaturas", "#f4f4f6", font(34))
    for index, name in enumerate("abcde"):
        picture = Image.open(WORK / "thumbs" / f"{name}.png").convert("RGB")
        assert picture.size == (1920, 1080), (name, picture.size)
        file = PAGE / f"thumb-{index + 1}.jpg"
        picture.save(file, quality=94, subsampling=0, optimize=True)
        assert file.stat().st_size < HEAVIEST, (file.name, file.stat().st_size)
        shutil.copy(file, out)
        x, y = 30 + index % 2 * 960, 80 + index // 2 * 585
        whole.paste(picture.resize((940, 529), Image.LANCZOS), (x, y))
        pen.text((x, y + 533), TITLES[index], "#f4f4f6", font(22))
        # As small as in a row of the start page of a phone.
        small = picture.resize((256, 144), Image.LANCZOS)
        whole.paste(small, (990 + index % 3 * 290, 80 + 2 * 585 + index // 3 * 170))
    pen.text((990, 80 + 2 * 585 + 340), "En pequeño, como en el móvil", "#a9acb8", font(20))
    whole.save(out / "lamina-miniaturas.png")


if __name__ == "__main__":
    where = Path(sys.argv[2])
    where.mkdir(parents=True, exist_ok=True)
    {"icons": icons, "thumbs": thumbs}[sys.argv[1]](where)
