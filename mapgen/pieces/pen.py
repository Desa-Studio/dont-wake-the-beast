"""One plot, 40 x 50: its front edge is on z = 0 and looks at -z, its middle is x = 0.

The places of the game (Rules/WorldLayout.plot) stay clear: the cart at x -16..-8, z 9..21; the
treadmill at x -3..3, z 10..20; the delivery zone at x -12..12, z 22..28; the plate at x 13..19 beside
it; and the pen at x -13..13, z 28.5..46.5.
"""

from __future__ import annotations

import numpy as np

from ..piece import Box, Piece
from ..voxels import Grid
from .colors import (
    BONE, BONE_DARK, IRON, SAND, SAND_LIGHT, SHADE, STONE, STRAW, WHITE, WOOD, WOOD_DARK, WOOD_DEEP,
)

LOW, HIGH = (-21, -1, -2), (21, 20, 51)
# A tusk at each front corner: it leaves 34 studs free on the ground and bends in over the heads.
TUSK = ((18.6, -1, 0.5), (19.2, 4, 0.5), (18.4, 9, 0.5), (15, 13.6, 0.5), (10.6, 16.6, 0.5), (8, 17, 0.5))


def _fence(grid: Grid) -> None:
    x, y, z = grid.X, grid.Y, grid.Z
    side = (abs(x) > 19) & (abs(x) < 20) & (z > 2) & (z < 49)
    back = (abs(x) < 20) & (z > 48) & (z < 49)
    for bottom in (1, 3):
        grid.put((side | back) & (y > bottom) & (y < bottom + 1), WOOD)
    posts = (side & (np.floor(z) % 6 == 1)) | (back & (np.floor(x + 20) % 6 == 0))
    grid.put(posts & (y > 0) & (y < 5), WOOD_DARK)
    grid.put(posts & (y > 5) & (y < 7), BONE)


def _stable(grid: Grid) -> None:
    middle = (-16, 43)
    grid.put(grid.box(middle, 0, (6, 7, 9)), "#efe2c4")
    grid.put(grid.box((-16, 38.5), 0, (4, 5, 1)), WOOD_DEEP)
    for x in (-18.5, -13.5):
        for z in (38.5, 47.5):
            grid.put(grid.box((x, z), 0, (1, 7, 1)), WOOD_DARK)
    grid.put(grid.box((-16, 38.5), 5, (6, 1, 1)), WOOD_DARK)


def _tools(grid: Grid) -> None:
    """The trough and the bales, in the other back corner."""
    grid.put(grid.box((16, 44.5), 0, (5, 2, 3)), WOOD)
    grid.put(grid.box((16, 44.5), 1, (3, 1, 1)), "#46b8e0")
    grid.put(grid.box((16.5, 39), 0, (4, 3, 3)), STRAW)
    grid.put(grid.box((17, 39), 3, (3, 2, 3)), STRAW)
    grid.paint(grid.box((16.5, 39), 0, (1, 5, 3)), WOOD_DARK)


def pen() -> Grid:
    grid = Grid(LOW, HIGH, seed=1)
    x, y, z = grid.X, grid.Y, grid.Z
    floor = (abs(x) < 20) & (y < 0) & (z > 0) & (z < 50)
    grid.put(floor, SAND)
    grid.paint(floor & grid.speckle(0.22, 3), SAND_LIGHT)
    grid.paint(floor & (((x / 13.4) ** 6 + ((z - 37.5) / 9.4) ** 6) < 1), STRAW)
    _fence(grid)
    _stable(grid)
    _tools(grid)
    for side in (-1, 1):
        points = [(side * a, b, c) for a, b, c in TUSK]
        grid.put(grid.box((side * 18.5, 0.5), 0, (3, 3, 3)), STONE)
        grid.put(grid.curve(points, 1.7, 0.8), BONE)
        grid.paint(grid.curve(points, 1.7, 0.8) & (abs(y - 7.5) < 1), BONE_DARK)
        grid.put(grid.box((side * 7.5, 0.5), 15, (1, 2, 1)), IRON)
    grid.put(grid.box((0, 0.5), 10, (18, 5, 1)), WOOD_DARK)
    return grid


def pen_tint() -> Grid:
    """What takes the colour of the owner: the roof, the mat of the delivery zone and the board."""
    grid = Grid(LOW, HIGH, seed=2)
    x, y, z = grid.X, grid.Y, grid.Z
    for step in range(4):
        grid.put(grid.box((-16, 43), 7 + step, (min(6, 8 - 2 * step), 1, 12)), WHITE if step % 2 == 0 else SHADE)
    mat = (abs(x) < 12) & (y < 0) & (z > 22) & (z < 28)
    grid.put(mat, WHITE)
    grid.paint(mat & ((abs(x) > 11) | (z < 23) | (z > 27)), SHADE)
    # A paw, cut out of the mat: the sand shows through.
    for px, pz, r in ((0, 24.2, 1.9), (-3, 26.0, 1), (0, 26.6, 1), (3, 26.0, 1)):
        grid.cut(((x - px) ** 2 + (z - pz) ** 2 < r * r + 0.3) & (y < 0))
    grid.put(grid.box((0, -0.5), 11, (16, 3, 1)), WHITE)
    return grid


PIECES = (
    Piece(
        "Pen",
        "medium",
        "base",
        pen,
        solids=(
            Box((-19.5, 3.5, 25.5), (1, 7, 47)),
            Box((19.5, 3.5, 25.5), (1, 7, 47)),
            Box((0, 3.5, 48.5), (40, 7, 1)),
            Box((-18.5, 4, 0.5), (3, 8, 3)),
            Box((18.5, 4, 0.5), (3, 8, 3)),
            Box((-16, 3.5, 43), (6, 7, 10)),
            Box((16, 1, 44.5), (5, 2, 3)),
            Box((16.5, 2.5, 39), (4, 5, 3)),
        ),
        buried=-1,
    ),
    Piece("PenTint", "medium", "base", pen_tint, buried=-1, tint=True),
)
