"""What stands on the plaza: its floor, the market, the stands of the carts and the lamps."""

from __future__ import annotations

from functools import partial

import numpy as np

from ..piece import Box, Piece
from ..voxels import Grid
from .colors import (
    BONE, IRON, LAMP, SAND_LIGHT, STONE, STONE_LIGHT, STRAW, WOOD, WOOD_DARK, WOOD_DEEP,
)

PAW = ((0, -34, 9), (-12, -46, 4.6), (-4.4, -50, 4.6), (4.4, -50, 4.6), (12, -46, 4.6))
CREAM = "#fff4e0"


def floor() -> Grid:
    """The whole plaza, 368 x 60, on z -60..0: slabs, the two ways and a giant paw where they meet."""
    grid = Grid((-184, 0, -60), (184, 1, 0), seed=3)
    x, z = grid.X, grid.Z
    grid.put(grid.Y < 1, "#cfcabf")
    grid.paint((np.floor(x / 8) + np.floor(z / 8)) % 2 == 0, "#c6c0b4")
    edge = np.round(1.3 * np.sin(z * 0.3)) + 17
    grid.paint((abs(x) < edge) | (abs(z + 13) < np.round(np.sin(x * 0.23)) + 6), SAND_LIGHT)
    for px, pz, r in PAW:
        grid.paint((x - px) ** 2 + (z - pz) ** 2 < r * r, "#dcdde0")
    return grid


def stall(stripe: str, goods: tuple[str, ...], tall: int) -> Grid:
    """A counter at +z under a striped awning, with `goods` on it and in the crates in front."""
    grid = Grid((-9, 0, -6), (9, 16, 7), seed=4)
    x, y, z = grid.X, grid.Y, grid.Z
    for sx in (-6.5, 6.5):
        grid.put(grid.box((sx, -3.5), 0, (1, 12, 1)), WOOD_DARK)
        grid.put(grid.box((sx, 4.5), 0, (1, 9, 1)), WOOD_DARK)
    grid.put(grid.box((0, 3), 0, (14, 3, 3)), WOOD)
    grid.put(grid.box((0, 3), 3, (16, 1, 4)), WOOD_DARK)
    grid.put(grid.box((0, -3.5), 0, (12, 8, 1)), WOOD)
    grid.put(grid.box((0, -2.5), 5, (12, 1, 2)), WOOD_DARK)
    for row in range(12):
        top = 13 - row // 3
        # The last row of each step goes one lower, to meet the next.
        low = top - (2 if row % 3 == 2 and row < 11 else 1)
        slope = (abs(x) < 8) & (z > row - 6) & (z < row - 5) & (y > low) & (y < top)
        striped = np.floor((x + 8) / 2) % 2 == 0
        grid.put(slope & striped, stripe)
        grid.put(slope & ~striped, CREAM)
    for index, color in enumerate(goods):
        gx = -5 + index * 10 / (len(goods) - 1)
        grid.put(grid.box((gx, 3), 4, (2, tall + index % 2, 2)), color)
        grid.put(grid.box((gx, -2.5), 6, (2, 1 + (index + 1) % 2, 1)), goods[(index + 2) % len(goods)])
        grid.put(grid.box((gx, 6), 0, (2, 1, 2)), WOOD_DEEP)
        grid.put(grid.box((gx, 6), 1, (2, 1, 2)), color)
    return grid


def barrel() -> Grid:
    grid = Grid((-3, 0, -3), (3, 6, 3))
    away = (grid.X - 0.5) ** 2 + (grid.Z - 0.5) ** 2
    round_ = away < 6.5
    grid.put(round_ & (grid.Y < 5), WOOD)
    grid.paint(round_ & ((abs(grid.Y - 1.5) < 0.5) | (abs(grid.Y - 3.5) < 0.5)), IRON)
    grid.paint(grid.tops() & (away < 3), WOOD_DARK)
    return grid


def hay() -> Grid:
    grid = Grid((-4, 0, -3), (4, 6, 3))
    grid.put(grid.box((0, 0), 0, (8, 3, 4)), STRAW)
    grid.put(grid.box((0, 0), 3, (6, 2, 4)), STRAW)
    grid.paint(abs(abs(grid.X) - 1.5) < 0.6, WOOD)
    return grid


def sacks() -> Grid:
    """Two open sacks with food for beasts against a crate with more."""
    grid = Grid((-6, 0, -3), (6, 6, 4))
    for x, z, food in ((-3.5, 0.5, "#e5484d"), (0.5, 1.5, "#8edc5c")):
        grid.put(grid.box((x, z), 0, (5, 2, 3)) | grid.box((x, z), 0, (3, 2, 5)), "#c9b088")
        grid.put(grid.box((x, z), 2, (3, 2, 3)), "#d9c39a")
        grid.paint(grid.box((x, z), 3, (1, 1, 1)) | grid.box((x, z), 3, (3, 1, 1)), food)
        grid.put(grid.box((x, z), 4, (1, 1, 1)), food)
    grid.put(grid.box((4, -0.5), 0, (4, 3, 5)), WOOD)
    grid.paint(grid.box((4, -0.5), 1, (4, 1, 5)), WOOD_DARK)
    grid.put(grid.box((4, -0.5), 3, (2, 1, 3)), "#f2913d")
    return grid


def lantern() -> Grid:
    """A bone that holds a lamp out towards +x."""
    grid = Grid((-3, 0, -3), (7, 16, 3))
    grid.put(grid.box((0, 0), 0, (4, 1, 4)), STONE)
    grid.put(grid.curve([(0, 0, 0), (-0.6, 6, 0), (0.4, 11, 0), (4, 13, 0)], 1.2, 0.9), BONE)
    grid.put(grid.box((4.5, 0.5), 11, (1, 1, 1)), IRON)
    grid.put(grid.box((4.5, 0.5), 10, (5, 1, 5)), IRON)
    grid.put(grid.box((4.5, 0.5), 7, (3, 3, 3)), LAMP, glow=True)
    grid.put(grid.box((4.5, 0.5), 6, (5, 1, 5)), IRON)
    return grid


def cart_stand() -> Grid:
    """Two steps of stone for a cart of up to 9 x 11; the rebirth it takes is written on its front, -z."""
    grid = Grid((-8, 0, -11), (8, 6, 9))
    grid.put(grid.box((0, 0), 0, (15, 1, 17)), STONE)
    grid.put(grid.box((0, 0), 1, (13, 2, 15)), STONE_LIGHT)
    grid.paint(grid.box((0, 0), 2, (13, 1, 15)) & ~grid.box((0, 0), 2, (11, 1, 13)), "#e6bf2c")
    grid.put(grid.box((0, -7.5), 1, (9, 4, 1)), WOOD_DARK)
    for sx in (-6.5, 6.5):
        grid.put(grid.box((sx, -7.5), 1, (2, 3, 2)), BONE)
    return grid


def _solid(x: float, y: float, z: float) -> tuple[Box, ...]:
    return (Box((0, y / 2, 0), (x, y, z)),)


STALLS = {
    "StallFood": ("#e5484d", ("#f08a5d", "#ffdf4a", "#e5484d", "#8edc5c"), 1),
    "StallPotions": ("#3f8fe8", ("#46e6ff", "#8a5be0", "#e5484d", "#57c04a"), 2),
    "StallEggs": ("#57c04a", ("#f4e9d2", "#bfe6ff", "#ffe08f", "#ffc2dd"), 2),
    "StallStraw": ("#f2913d", (STRAW, WOOD, STRAW, WOOD_DEEP), 2),
}

PIECES = (
    Piece("PlazaFloor", "giant", "base", floor),
    *(
        Piece(name, "small", "base", partial(stall, *look), solids=(Box((0, 5, 1.5), (14, 10, 11)),))
        for name, look in STALLS.items()
    ),
    Piece("Barrel", "small", "base", barrel, solids=(Box((0.5, 2.5, 0.5), (5, 5, 5)),)),
    Piece("HayBale", "small", "base", hay, solids=_solid(8, 5, 4)),
    Piece("Sacks", "small", "base", sacks, solids=_solid(12, 4, 6)),
    Piece("Lantern", "small", "base", lantern, solids=(Box((0, 6, 0), (3, 12, 3)),)),
    Piece("CartStand", "small", "base", cart_stand, solids=_solid(15, 3, 17)),
)
