"""The sleeping giants. They look at +x; what the map never shows of them is left out."""

from __future__ import annotations

import numpy as np

from ..piece import Piece
from ..voxels import Grid
from . import land
from .colors import DARK, GRASS_LIGHT

SIZE = 1.15  # how much bigger than the numbers below the tortoise is
TORTOISE_AT = (-20, 14, 146)  # where it lies, turned to look at the plots


def tortoise() -> Grid:
    """Asleep behind the plots, with grass on its shell. It lies 14 studs up, in the slope."""
    shell, seam, plate = "#6b7f3f", "#4a5a2b", "#8fa353"
    skin, face, rim = "#a58d58", "#b59c66", "#c9b27a"
    grid = Grid((-7, 0, -64), (84, 68, 64), seed=11)
    across, up, back = TORTOISE_AT[0] + grid.Z, TORTOISE_AT[1] + grid.Y, TORTOISE_AT[2] - grid.X
    sunk = up < land.height(across, back) - 1
    grid.X, grid.Y, grid.Z = grid.X / SIZE, grid.Y / SIZE, grid.Z / SIZE
    x, y, z = grid.X, grid.Y, grid.Z
    grid.put(grid.ball((-4, 8, 0), (52, 14, 44)) & (y > 2), rim)
    dome = grid.ball((-6, 10, 0), (48, 44, 41)) & (y > 12)
    grid.put(dome, shell)
    around = np.arctan2(z, x + 6) * 8 / (2 * np.pi) % 1
    joint = ((abs(around - 0.5) < 0.045) & (y < 44)) | (abs(y - 24) < 1) | (abs(y - 40) < 1)
    grid.paint(dome & ((around < 0.16) | (around > 0.84)) & (y > 15) & (y < 38), plate)
    grid.paint(dome & joint, seam)
    grid.paint(dome & (y > 45), GRASS_LIGHT)
    for side in (-1, 1):
        grid.put(grid.ball((32, 4, side * 32), (14, 9, 11)), skin)
    grid.put(grid.limb((38, 12, 0), (54, 10, 0), 10, 9), skin)
    grid.put(grid.ball((58, 10, 0), (13, 10, 11)), face)
    grid.put(grid.ball((67, 7, 0), (4, 5, 7)), "#d8c68e")
    for side in (-1, 1):
        grid.paint(grid.ball((62, 14, side * 8.4), (6, 1.4, 3.4)), DARK)
    grid.cut(sunk)
    return grid


PIECES = (Piece("Tortoise", "giant", "slope", tortoise),)
