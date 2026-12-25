"""Finds the square that each drawing fills, for VIEWS in make.py: py -X utf8 assets/ui/vector/measure.py
A browser without a window (Edge, which comes with Windows) draws the SVG; picture() is also what makes the PNG."""

import subprocess
import tempfile
from pathlib import Path

from PIL import Image

import make

EDGE = "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe"
ROOM = 100  # what is looked at round the square of 256


def page(html: str, size: tuple[int, int]) -> Image.Image:
    """A page as a picture, see-through where it has nothing."""
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as place:
        (Path(place) / "page.html").write_text(html, encoding="utf-8")
        subprocess.run([EDGE, "--headless=new", "--disable-gpu", "--no-first-run", f"--user-data-dir={place}/edge", "--hide-scrollbars",
                        "--allow-file-access-from-files", "--default-background-color=00000000", f"--window-size={size[0]},{size[1]}",
                        f"--screenshot={place}/page.png", f"file:///{place}/page.html"], check=True, capture_output=True, timeout=90)  # fmt: skip
        return Image.open(Path(place) / "page.png").convert("RGBA").copy()


def picture(svg: str, side: int) -> Image.Image:
    return page(f"<body style='margin:0'><div style='width:{side}px;height:{side}px'>{svg.replace('<svg ', '<svg style=width:100%;height:100% ', 1)}</div>", (max(side, 500), max(side, 500))).crop((0, 0, side, side))


if __name__ == "__main__":
    whole = 256 + 2 * ROOM
    for name, draw in make.ICONS.items():
        make.VIEWS[name] = (-ROOM, -ROOM, whole)
        draw().save(name)
        x0, y0, x1, y1 = picture((make.HERE / f"{name}.svg").read_text(encoding="utf-8"), 2 * whole).getbbox()
        x0, y0, x1, y1 = (v / 2 - ROOM for v in (x0, y0, x1, y1))
        side = max(x1 - x0, y1 - y0) + 2
        print(f'    "{name}": ({(x0 + x1 - side) / 2:.1f}, {(y0 + y1 - side) / 2:.1f}, {side:.1f}),')
