"""Draws the icons of game.py and panels.py: a vector in this folder and a picture of 256 x 256, see-through round it, in
assets/ui/iconos. From the root: py -X utf8 assets/ui/vector/export.py [names]
A browser without a window turns the vectors into pictures: Edge, which comes with Windows."""

import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image

import game
import panels

HERE = Path(__file__).resolve().parent
OUT = HERE.parent / "iconos"
EDGE = "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe"
ROOM, ACROSS = 90, 6  # what is looked at round the square of 256, and how many go in a row


def page(html: str, size: tuple[int, int]) -> Image.Image:
    """A page as a picture, see-through where it has nothing."""
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as place:
        (Path(place) / "page.html").write_text(html, encoding="utf-8")
        subprocess.run([EDGE, "--headless=new", "--disable-gpu", "--no-first-run", f"--user-data-dir={place}/edge", "--hide-scrollbars",
                        "--allow-file-access-from-files", "--default-background-color=00000000", f"--window-size={max(size[0], 500)},{size[1]}",
                        f"--screenshot={place}/page.png", f"file:///{place}/page.html"], check=True, capture_output=True, timeout=120)  # fmt: skip
        return Image.open(Path(place) / "page.png").convert("RGBA").copy()


def pictures(vectors: list[str], side: int) -> list[Image.Image]:
    """Every vector as a picture, all from one page. The ids of each one get a name of their own."""
    cells = "".join(
        f"<div style='position:absolute;left:{k % ACROSS * side}px;top:{k // ACROSS * side}px'>"
        + one.replace('width="256" height="256"', f'width="{side}" height="{side}"').replace('id="p', f'id="i{k}p').replace("url(#p", f"url(#i{k}p") + "</div>"
        for k, one in enumerate(vectors))  # fmt: skip
    whole = page(f"<meta charset=utf-8><body style='margin:0'>{cells}", (ACROSS * side, -(-len(vectors) // ACROSS) * side))
    return [whole.crop((k % ACROSS * side, k // ACROSS * side, (k % ACROSS + 1) * side, (k // ACROSS + 1) * side)) for k in range(len(vectors))]


def main(names: list[str]) -> None:
    icons = {**game.ICONS, **panels.ICONS}
    drawn = {name: icons[name]() for name in names or icons}
    side = 256 + 2 * ROOM
    fitted = []
    for name, picture in zip(drawn, pictures([one.svg((-ROOM, -ROOM, side)) for one in drawn.values()], side)):
        x0, y0, x1, y1 = picture.getbbox()
        assert min(x0, y0) > 0 and max(x1, y1) < side, f"{name} is larger than what is looked at"
        most = max(x1 - x0, y1 - y0) + 4
        fitted.append(drawn[name].svg(((x0 + x1 - most) / 2 - ROOM, (y0 + y1 - most) / 2 - ROOM, most)))
    OUT.mkdir(exist_ok=True)
    for name, vector, picture in zip(drawn, fitted, pictures(fitted, 256)):
        (HERE / f"{name}.svg").write_text(vector, encoding="utf-8", newline="\n")
        picture.save(OUT / f"{name}.png", optimize=True)
    print(len(drawn), "icons")


if __name__ == "__main__":
    main(sys.argv[1:])
