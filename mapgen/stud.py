"""The one texture of the map, ours: it multiplies the colour of a piece (decision D25)."""

from __future__ import annotations

import numpy as np
from PIL import Image, ImageDraw

from .mesher import TILE

CELL = 64  # pixels a cube takes


def _cubes(tones: np.ndarray) -> Image.Image:
    """TILE x TILE cubes, each of its own tone."""
    return Image.fromarray(np.kron(tones, np.ones((CELL, CELL))).astype(np.uint8))


def tile() -> Image.Image:
    """Above, a cube seen from the top, with its stud; below, seen from a side, with its edges."""
    rng = np.random.default_rng(25)
    studs = _cubes(rng.integers(240, 256, (TILE, TILE)))
    sides = _cubes(rng.integers(226, 256, (TILE, TILE)))
    top, side = ImageDraw.Draw(studs), ImageDraw.Draw(sides)
    near, far = CELL // 4, CELL - CELL // 4 - 1
    for i in range(TILE):
        for j in range(TILE):
            x, y = i * CELL, j * CELL
            tone = studs.getpixel((x, y))
            top.rectangle((x + near + 4, y + near + 4, x + far + 5, y + far + 5), fill=172)
            top.rectangle((x + near, y + near, x + far, y + far), fill=tone, outline=150, width=4)
            side.rectangle((x, y, x + CELL - 1, y + CELL - 1), outline=212, width=1)
    whole = Image.new("L", (TILE * CELL, 2 * TILE * CELL))
    whole.paste(studs, (0, 0))
    whole.paste(sides, (0, TILE * CELL))
    return whole.convert("RGB")
