"""The review sheet and the GIFs, put together with Pillow from the frames Blender painted."""

from __future__ import annotations

import math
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


# How many pixels a stud takes at 20 studs, on a screen 1.080 pixels tall with the camera of the game,
# which sees 70 degrees from top to bottom.
FAR_STUDS = 20.0
PIXELS_PER_STUD = 1080 / (2 * FAR_STUDS * math.tan(math.radians(35.0)))
GRASS = (86, 158, 58)  # the one of Config/BiomeLooks/Meadow
FAR_ROW = 420
_ROWS = ("De pie", "Dormida")
_MUTATION_LINES = 1


def _seen_far(frame: Image.Image, studs: float) -> Image.Image:
    """A frame that is `studs` wide as big as it is at FAR_STUDS, without the empty part round it."""
    box = frame.getbbox() or (0, 0, 1, 1)
    scale = studs * PIXELS_PER_STUD / frame.width
    cut = frame.crop(box)
    return cut.resize((max(1, round(cut.width * scale)), max(1, round(cut.height * scale))), Image.Resampling.LANCZOS)


def mutations_width(cell: int, count: int) -> int:
    return count * (cell + GAP) + GAP


def mutations(
    stand: Sequence[tuple[Image.Image, float]], lying: Sequence[tuple[Image.Image, float]],
    names: Sequence[str], title: str, lines: Sequence[str],
) -> Image.Image:  # fmt: skip
    """A creature and its mutations side by side: standing, asleep, and both as seen from afar.

    `stand` and `lying` have for each name its frame, on a clear film, and how many studs it is wide.
    Under the title, each column has its name and its line.
    """
    cell, top = stand[0][0].width, header_height(_MUTATION_LINES)
    height = top + 2 * (cell + CAPTION + GAP) + FAR_ROW + CAPTION + GAP
    made = Image.new("RGB", (mutations_width(cell, len(names)), height), BACKGROUND)
    draw, small = ImageDraw.Draw(made), font(17)
    draw.text((GAP, GAP), title, fill=INK, font=font(28))
    for column, name in enumerate(names):
        x = GAP + column * (cell + GAP)
        draw.text((x + 2, GAP + TITLE), lines[column], fill=INK, font=small)
        for row, frames in enumerate((stand, lying)):
            y = top + row * (cell + CAPTION + GAP)
            made.paste(on_background(frames[column][0]), (x, y))
            draw.text((x + 2, y + cell + 3), f"{name} · {_ROWS[row].lower()}", fill=INK, font=small)
        y = top + 2 * (cell + CAPTION + GAP)
        far = Image.new("RGBA", (cell, FAR_ROW), (*GRASS, 255))
        small_ones = [_seen_far(*frames[column]) for frames in (stand, lying)]
        # The two share out the room that is left, and stand on one line.
        space = max(0, cell - sum(each.width for each in small_ones)) // 3
        at = space
        for each in small_ones:
            far.alpha_composite(each, (min(at, max(0, cell - each.width)), max(0, (FAR_ROW + max(e.height for e in small_ones)) // 2 - each.height)))
            at += each.width + space
        made.paste(far.convert("RGB"), (x, y))
        draw.text((x + 2, y + FAR_ROW + 3), f"{name} · a {FAR_STUDS:g} studs, a su tamaño en una pantalla de 1.080", fill=INK, font=small)
    return made


def mutation_cells(made: Image.Image, count: int) -> list[list[Image.Image]]:
    """The pictures of a sheet that `mutations` put together: the row standing and the one asleep."""
    cell = (made.width - GAP) // count - GAP
    top = header_height(_MUTATION_LINES)
    return [
        [made.crop((x, y, x + cell, y + cell)).convert("RGB") for x in range(GAP, count * (cell + GAP), cell + GAP)]
        for y in (top, top + cell + CAPTION + GAP)
    ]


def wall(rows: dict[str, dict[str, Sequence[Image.Image]]], names: Sequence[str], cell: int = 380) -> Image.Image:
    """Every creature with its mutations in one picture: a row for each, by the name to write on it.

    Each has for a name its picture standing and the one asleep, which go side by side. The place of
    a name that a creature lacks is left blank.
    """
    wide, tall = 2 * cell + GAP, cell + CAPTION + GAP
    made = Image.new("RGB", (GAP + len(names) * (wide + GAP), GAP + len(rows) * tall), BACKGROUND)
    draw, small = ImageDraw.Draw(made), font(17)
    for row, (creature, pictures) in enumerate(rows.items()):
        for column, name in enumerate(names):
            if name not in pictures:
                continue
            x, y = GAP + column * (wide + GAP), GAP + row * tall
            for part, frame in enumerate(pictures[name]):
                made.paste(frame.resize((cell, cell), Image.Resampling.LANCZOS), (x + part * cell, y))
            draw.text((x + 2, y + cell + 3), f"{creature} · {name}", fill=INK, font=small)
    return made
