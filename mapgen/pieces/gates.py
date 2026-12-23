"""The gates of the stages, 200 studs across: tusks, a backbone and an arch of rock with fossils.

Each leaves a way of 150 studs, with nothing of it lower than 12 over the ground.
"""

from __future__ import annotations

import math

import numpy as np

from ..piece import Box, Piece
from ..voxels import Grid
from .colors import BONE, BONE_DARK, IRON, IVORY, LAMP, MOSS, MOSS_DEEP, STONE, WOOD

LOW, HIGH = (-112, 0, -13), (112, 84, 13)
BLOCK = 97  # the middle of each block


def _lamps(grid: Grid, color: str, places: tuple[int, ...]) -> None:
    """A lamp on a chain under the arch at each x of `places`."""
    middle = grid.full.shape[2] // 2
    for x in places:
        column = np.flatnonzero(grid.full[int(x - grid.low[0]), :, middle - 2 : middle + 2].any(axis=1))
        y = int(column.min())
        grid.put(grid.box((x + 0.5, 0.5), y - 6, (1, 7, 1)), IRON)
        grid.put(grid.box((x + 0.5, 0.5), y - 7, (5, 1, 5)), IRON)
        grid.put(grid.box((x, 0), y - 11, (4, 4, 4)), color, glow=True)


def _arc(turn: float, wide: float, high: float) -> tuple[float, float, float]:
    """A point of an arch with straight sides: `turn` goes from 0, at +x, to pi, at -x."""
    side = math.copysign(abs(math.cos(turn)) ** 0.75, math.cos(turn))
    return wide * side, -2 + (high + 2) * max(math.sin(turn), 0) ** 0.9, 0


def tusks() -> Grid:
    """Meadow: two mammoth tusks, face to face."""
    grid = Grid(LOW, HIGH, seed=19)
    for side in (-1, 1):
        points = [
            (side * (97 - 12 * math.sin(t * 2.6) - 82 * t**2.2), -2 + 56 * math.sin(t * 1.75) + 12 * t**7, 0)
            for t in np.linspace(0, 1, 26)
        ]
        grid.put(grid.curve(points, 9.5, 2), IVORY)
        for first in (4, 9):
            grid.paint(grid.limb(points[first], points[first + 1], 10.5, 9.8), WOOD)
        grid.put(grid.box((side * BLOCK, 0), 0, (24, 7, 22)), STONE)
    grid.paint(grid.tops() & (grid.Y < 8), MOSS)
    _lamps(grid, LAMP, (-62, -42, -24, 24, 42, 62))
    return grid


def backbone() -> Grid:
    """Swamp: the backbone of a snake, with its ribs."""
    grid = Grid(LOW, HIGH, seed=20)
    path = np.array([_arc(t, 96, 58)[:2] for t in np.linspace(0, math.pi, 900)])
    along = np.r_[0, np.cumsum(np.hypot(*np.diff(path, axis=0).T))]
    bones = int(along[-1] / 4.6) // 2 * 2
    for index in range(bones + 1):
        x, y = (np.interp(along[-1] * index / bones, along, path[:, k]) for k in (0, 1))
        if index % 2 == 0:
            grid.put(grid.ball((x, y, 0), (3.4, 3.4, 3.8)), BONE_DARK)
            continue
        grid.put(grid.ball((x, y, 0), (4, 4.2, 6)), BONE)
        if 5 < index < bones - 5:
            tip = y + 13 - abs(index - bones / 2) * 0.12
            grid.put(grid.limb((x, y, 0), (x * 1.1, tip, 0), 2.2, 0.8), BONE_DARK)
            for side in (-1, 1):
                grid.put(grid.limb((x, y, side * 4), (x * 0.95, y - 8, side * 9), 1.6, 0.8), BONE)
    grid.paint(grid.tops() & grid.speckle(0.4, 3), MOSS_DEEP)
    for side in (-1, 1):
        grid.put(grid.box((side * BLOCK, 0), 0, (20, 5, 18)), "#5e6b58")
    _lamps(grid, "#59ffd2", (-72, -48, -24, 24, 48, 72))
    return grid


BANDS = ("#c9693c", "#e8b078", "#b4552f", "#d98350", "#f0c795")


def rock() -> Grid:
    """Canyon: an arch of rock in bands, with four ammonites in it."""
    grid = Grid(LOW, HIGH, seed=21)
    for step in range(60):
        x, y, _ = _arc(math.pi * step / 59, 94, 57)
        r = 9.5 + 2 * math.sin(step * 0.9) + 3 * (abs(x) > 80)
        grid.put(grid.ball((x, y, 0), (r, r * 0.9, 10.5)), BANDS[0])
    for index in range(1, len(BANDS)):
        grid.paint(np.floor(grid.Y / 3) % len(BANDS) == index, BANDS[index])
    for x, y in ((-83, 34), (83, 34), (-46, 57), (46, 57)):
        away = np.hypot(grid.X - x, grid.Y - y)
        coil = (away - np.arctan2(grid.Y - y, grid.X - x) / (2 * np.pi) * 3) % 3
        shell = (away < 7.5) & (abs(grid.Z) < 12)
        grid.put(shell & (coil > 0.9), BONE)
        grid.put(shell & (coil <= 0.9), "#8a5a3e")
    _lamps(grid, "#ffb347", (-72, -48, -24, 24, 48, 72))
    return grid


# What stands on the ground on each side: where its middle is, how wide and how deep.
FEET = {"GateMeadow": (97, 24, 22), "GateSwamp": (97, 20, 18), "GateCanyon": (93.5, 29, 20)}
WAY = Box((0, 6, 0), (150, 12, 26))


def _feet(name: str) -> tuple[Box, ...]:
    middle, wide, deep = FEET[name]
    return tuple(Box((side * middle, 7, 0), (wide, 14, deep)) for side in (-1, 1))


PIECES = tuple(
    Piece(name, "giant", "center", build, solids=_feet(name), passage=WAY)
    for name, build in (("GateMeadow", tusks), ("GateSwamp", backbone), ("GateCanyon", rock))
)
