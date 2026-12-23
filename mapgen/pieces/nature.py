"""Trees, bushes and nests. A trunk starts under the ground, for the slopes."""

from __future__ import annotations

import math
from functools import partial

import numpy as np

from ..piece import Box, Piece
from ..voxels import Grid
from .colors import STRAW, WOOD, WOOD_DARK

LEAF = ("#4f9d38", "#69bb45", "#8edc5c")


def _crown(grid: Grid, center, radius: float) -> None:
    """A ball of leaves, darker below and lighter above."""
    ball = grid.ball(center, (radius, radius * 0.85, radius), 0.35, 0.8)
    lift = (grid.Y - center[1]) / radius
    grid.put(ball & (lift < -0.2), LEAF[0])
    grid.put(ball & (lift >= -0.2) & (lift < 0.35), LEAF[1])
    grid.put(ball & (lift >= 0.35), LEAF[2])


def oak(seed: int) -> Grid:
    rng = np.random.default_rng(seed)
    grid = Grid((-13, -2, -13), (13, 30, 13), seed=seed)
    grid.put(grid.limb((0, -2, 0), (0, 14, 0), 2.6, 1.7), WOOD_DARK)
    for k in range(4):
        a = k * 1.6 + 0.4
        grid.put(grid.limb((0, 0.5, 0), (3.6 * math.cos(a), -1.5, 3.6 * math.sin(a)), 1.4, 0.9), WOOD_DARK)
    _crown(grid, (0, 18, 0), 7.4)
    for k in range(4):
        a = k * 1.6 + seed
        _crown(grid, (6 * math.cos(a), 15 + rng.uniform(-1, 3), 6 * math.sin(a)), rng.uniform(4.2, 5.4))
    _crown(grid, (rng.uniform(-2, 2), 23, rng.uniform(-2, 2)), 4.6)
    return grid


def pine() -> Grid:
    grid = Grid((-9, -2, -9), (9, 30, 9))
    grid.put(grid.limb((0, -2, 0), (0, 10, 0), 1.6, 1.2), WOOD_DARK)
    grid.put(grid.limb((0, 8, 0), (0, 25, 0), 2.4, 1.2), "#2f8a4c")
    turn = np.arctan2(grid.Z, grid.X)
    away = grid.X**2 + grid.Z**2
    for bottom, wide in ((5, 8), (11, 6.6), (17, 5), (23, 3.2)):
        for step in range(6):
            radius = wide - step * 1.15
            if radius < 0.8:
                break
            ring = away < (radius + (0.5 * np.sin(turn * 7) if step < 2 else 0)) ** 2
            color = "#2f8a4c" if step < 2 else "#37995a" if step < 4 else "#43ab68"
            grid.put(ring & (grid.Y > bottom + step) & (grid.Y < bottom + step + 1), color)
    return grid


def bush() -> Grid:
    """A round bush with red berries."""
    grid = Grid((-6, 0, -5), (6, 7, 5), seed=6)
    for center, radii in (((-2, 1.5, 0), (3.6, 3.4, 3.4)), ((2, 1.2, 0.6), (3.2, 2.8, 3)), ((0, 2.6, -1), (3, 3, 3))):
        grid.put(grid.ball(center, radii, 0.25, 1), LEAF[0])
    grid.paint(grid.Y > 2, LEAF[1])
    grid.paint(grid.Y > 4, LEAF[2])
    grid.paint(grid.speckle(0.08) & (grid.Y > 1), "#e5484d")
    return grid


EGGS = (("#f4e9d2", "#f08a5d"), ("#d9f0ff", "#4aa3df"), ("#ffe9b0", "#e9b532"))


def nest() -> Grid:
    """A nest of branches, 20 across, with three giant eggs."""
    grid = Grid((-12, 0, -12), (12, 11, 12), seed=7)
    x, y, z = grid.X, grid.Y, grid.Z
    away, turn = np.sqrt(x**2 + z**2), np.arctan2(z, x)
    ring = (away < 9 + 0.7 * np.sin(turn * 9)) & (y < 3.4 - abs(away - 7) * 0.5)
    grid.put(ring, WOOD_DARK)
    grid.paint(np.sin(turn * 11 + y * 2) > 0.45, WOOD)
    grid.paint(np.sin(turn * 7 - y * 3) > 0.8, "#c49a5f")
    grid.put((away < 6) & (y < 1), STRAW)
    for index, (shell, spot) in enumerate(EGGS):
        a = index * 2.1 + 0.5
        egg = grid.ball((3.7 * math.cos(a), 4.6, 3.7 * math.sin(a)), (3, 4.6, 3))
        grid.put(egg, shell)
        grid.paint(egg & (np.sin(x * 1.3 + index) * np.sin(y * 1.2) * np.sin(z * 1.4) > 0.3), spot)
    return grid


TRUNK = (Box((0, 7, 0), (5, 14, 5)),)

PIECES = (
    *(Piece(f"Oak{letter}", "medium", "margin", partial(oak, seed), TRUNK, buried=-2) for letter, seed in zip("ABC", range(3))),
    Piece("Pine", "medium", "margin", pine, TRUNK, buried=-2),
    Piece("BerryBush", "small", "base", bush),
    Piece("EggNest", "medium", "margin", nest, solids=(Box((0, 3, 0), (15, 6, 15)),)),
)
