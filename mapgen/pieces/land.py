"""The slopes round the base: terraces of earth and grass, in the coordinates of the map.

Only the ground nobody walks on, and only as far as it can be seen (decision D27).
"""

from __future__ import annotations

import math
from functools import partial

import numpy as np

from ..piece import Piece
from ..voxels import Grid
from .colors import GRASS_DEEP

BASE_HALF, STAGE_HALF, BACK, STEP = 184, 100, 50, -60  # Rules/WorldLayout
EARTH = ("#9a7350", "#8a6646", "#a88058", "#7d5a3c")
TERRACE, RISE, LEVELS = 14, 5, 6


def waves(x: np.ndarray, z: np.ndarray, pitch: float, seed: int) -> np.ndarray:
    """Smooth noise around 0, about -2 to 2."""
    rng = np.random.default_rng(seed)
    total = np.zeros(np.broadcast(x, z).shape)
    for octave in range(4):
        a, f = rng.uniform(0, math.tau), pitch * 1.6**octave
        across = np.sin((x * math.cos(a) + z * math.sin(a)) * f + rng.uniform(0, 6))
        along = np.sin((z * math.cos(a) - x * math.sin(a)) * f * 0.8 + rng.uniform(0, 6))
        total += across * along / 1.35**octave
    return total


def outside(x: np.ndarray, z: np.ndarray) -> np.ndarray:
    """How far a point is from the ground a player walks on; 0 or less on it."""
    x = abs(x)
    base = np.hypot(np.maximum(x - BASE_HALF, 0), np.maximum(np.maximum(z - BACK, STEP - z), 0))
    stage = np.where(z <= STEP, np.maximum(x - STAGE_HALF, 0), np.hypot(np.maximum(x - STAGE_HALF, 0), z - STEP))
    return np.minimum(base, stage)


def height(x: np.ndarray, z: np.ndarray) -> np.ndarray:
    """How high the slope is, in whole studs: a terrace every 14 studs."""
    away = np.maximum(outside(x, z) + np.round(waves(x, z, 0.12, 8)) * 1.5, 0.5)
    level = np.minimum(np.floor(away / TERRACE), LEVELS)
    return np.maximum(5 + level * RISE + np.round(waves(x, z, 0.03, 3)), 4)


def slope(low: tuple[float, float], high: tuple[float, float]) -> Grid:
    grid = Grid((low[0], 0, low[1]), (high[0], 40, high[1]), seed=9)
    x, z = grid.X[:, 0, :], grid.Z[:, 0, :]
    top = np.where(outside(x, z) > 0, height(x, z), 0)[:, None, :]
    grid.put(grid.Y < top, EARTH[0])
    for index, color in enumerate(EARTH):
        grid.paint(np.floor(grid.Y / 3) % len(EARTH) == index, color)
    grass = grid.tops()
    grid.paint(grass, GRASS_DEEP)
    grid.paint(grass & (waves(x, z, 0.05, 5)[:, None, :] > 0.5), "#74bd4e")
    return grid


PIECES = tuple(
    Piece(name, "giant", "slope", partial(slope, low, high))
    for name, low, high in (
        ("HillWest", (-264, -160), (-100, 50)),
        ("HillEast", (100, -160), (264, 50)),
        ("HillBack", (-250, 50), (250, 142)),
    )
)
