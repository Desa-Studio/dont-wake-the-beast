"""The review sheet and the GIFs, put together with Pillow from the frames Blender painted."""

from __future__ import annotations

from pathlib import Path
from typing import Sequence

from PIL import Image, ImageDraw, ImageFont

VIEWS = ("front", "three_quarter", "left", "back", "right", "top")
# The third row, of a creature with a sleeping body.
ASLEEP_VIEWS = ("asleep_three_quarter", "asleep_side", "asleep_top")
# What the user reads under each view.
CAPTIONS = {
    "front": "Frente", "three_quarter": "Tres cuartos", "left": "Lado izquierdo",
    "back": "Atrás", "right": "Lado derecho", "top": "Desde arriba",
    "asleep_three_quarter": "Dormida · tres cuartos", "asleep_side": "Dormida · de lado",
    "asleep_top": "Dormida · desde arriba",
}  # fmt: skip
GAP = 12
TITLE, LINE, CAPTION = 40, 22, 24
BACKGROUND = (232, 230, 224)
INK = (40, 40, 44)
COLUMNS = 3
# Fonts with accents, in the order they are tried; Pillow's own has none.
FONTS = ("segoeui.ttf", "arial.ttf", "DejaVuSans.ttf")


def font(size: int):
    for name in FONTS:
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            continue
    return ImageFont.load_default(size=size)


def on_background(image: Image.Image) -> Image.Image:
    """A frame painted on a clear film, laid on the sheet's background."""
    backed = Image.new("RGBA", image.size, (*BACKGROUND, 255))
    backed.alpha_composite(image.convert("RGBA"))
    return backed.convert("RGB")


def header_height(lines: int) -> int:
    return GAP + TITLE + lines * LINE + GAP


def _corner(index: int, cell: int, lines: int) -> tuple[int, int]:
    column, row = index % COLUMNS, index // COLUMNS
    return GAP + column * (cell + GAP), header_height(lines) + row * (cell + CAPTION + GAP)


def cell_centre(index: int, cell: int, lines: int = 2) -> tuple[int, int]:
    """The middle pixel of view number `index` in a sheet of `cell`-pixel views."""
    x, y = _corner(index, cell, lines)
    return x + cell // 2, y + cell // 2


def compose(views: dict[str, Image.Image], title: str, lines: Sequence[str]) -> Image.Image:
    """One image with the six views, each with its name, under the title and the lines.

    And a third row with the creature asleep, when `views` brings it.
    """
    names = VIEWS + (ASLEEP_VIEWS if any(name in views for name in ASLEEP_VIEWS) else ())
    cell = views[VIEWS[0]].width
    rows = (len(names) + COLUMNS - 1) // COLUMNS
    made = Image.new(
        "RGB",
        (COLUMNS * cell + (COLUMNS + 1) * GAP, header_height(len(lines)) + rows * (cell + CAPTION + GAP)),
        BACKGROUND,
    )
    draw = ImageDraw.Draw(made)
    draw.text((GAP, GAP), title, fill=INK, font=font(28))
    small = font(17)
    for number, line in enumerate(lines):
        draw.text((GAP, GAP + TITLE + number * LINE), line, fill=INK, font=small)
    for index, name in enumerate(names):
        x, y = _corner(index, cell, len(lines))
        made.paste(views[name].convert("RGB"), (x, y))
        draw.text((x + 2, y + cell + 3), CAPTIONS[name], fill=INK, font=small)
    return made


def gif(frames: Sequence[Image.Image], path: Path, fps: int = 15) -> None:
    """A looping GIF of the frames."""
    first, *rest = [frame.convert("RGB") for frame in frames]
    # A GIF counts in hundredths of a second.
    first.save(path, save_all=True, append_images=rest, duration=round(100 / fps) * 10, loop=0)
