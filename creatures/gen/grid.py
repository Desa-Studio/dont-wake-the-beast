"""The brick grid: which cells hold a brick, and each brick's colour and bone.

Axes: x to the creature's right, y up, z to its back. Its front is -z, as LookVector in Roblox.
"""

from __future__ import annotations

from dataclasses import dataclass

import numpy as np


@dataclass(frozen=True)
class Grid:
    # All three have the shape (nx, ny, nz).
    occ: np.ndarray  # bool: a brick is here
    color: np.ndarray  # uint8: index into `palette`
    bone: np.ndarray  # uint8: index into `bones`
    palette: tuple[tuple[int, int, int], ...]
    bones: tuple[str, ...]
    studs_per_brick: float
    # The point of the grid, in bricks, that becomes the centre of the model.
    origin: tuple[float, float, float]
