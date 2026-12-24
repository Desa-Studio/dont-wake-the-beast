"""Pieces more than one cart uses."""

from __future__ import annotations

import math
from typing import Sequence

import numpy as np

from mapgen.voxels import Grid

from ..shape import CELL, Shape, Vec, fill


def disc(radius: float, thick: float) -> Grid:
    """An empty box for a wheel round an axle along x."""
    side = math.ceil(radius / CELL) * CELL
    return Grid((-thick / 2, -side, -side), (thick / 2, side, side), CELL)


def spoked(
    radius: float,
    rim: Sequence[str],
    spoke: str,
    hub: str,
    spokes: int = 8,
    thick: float = 0.5,
    band: float = 0.45,
    tire: str | None = None,
    broad: float = 0.2,
) -> Shape:
    """A cart wheel: a rim in pieces of the tones of `rim`, `spokes` arms, half as wide as `broad`, and a
    hub that stands out. Four arms go along the cubes; more, between them."""
    grid = disc(radius, thick + 0.5)
    far, angle = np.hypot(grid.Y, grid.Z), np.arctan2(grid.Y, grid.Z)
    inside = abs(grid.X) < thick / 2
    for k in range(spokes):
        turn = math.tau * (k + (0.5 if spokes > 4 else 0)) / spokes
        across = abs(grid.Y * math.cos(turn) - grid.Z * math.sin(turn))
        along = grid.Y * math.sin(turn) + grid.Z * math.cos(turn)
        grid.put((abs(grid.X) < CELL) & (across < broad) & (along > 0) & (far < radius), spoke)
    piece = np.floor((angle + math.pi) / math.tau * 8).astype(int) % len(rim)
    for k, color in enumerate(rim):
        grid.put(inside & (far < radius) & (far > radius - band) & (piece == k), color)
    if tire:
        grid.put(inside & (far < radius) & (far > radius - 0.22), tire)
    grid.put(far < max(0.36, radius * 0.24), hub)
    return whole(grid)


def whole(grid: Grid) -> Shape:
    """One box of cubes as a shape."""
    return Shape([(grid, np.eye(3), np.zeros(3))])


def lantern(shape: Shape, at: Vec, metal: str, light: str) -> None:
    """A small lantern between four thin posts, hanging from its top at `at`."""
    grid = shape.grid((-0.5, -1.25, -0.5), (0.5, 0.25, 0.5), at)
    fill(grid, (-0.5, -1, -0.5), (0.5, -0.25, 0.5), light, glow=True)
    for x in (-0.5, 0.25):
        for z in (-0.5, 0.25):
            fill(grid, (x, -1, z), (x + 0.25, -0.25, z + 0.25), metal)
    fill(grid, (-0.5, -1.25, -0.5), (0.5, -1, 0.5), metal)
    fill(grid, (-0.5, -0.25, -0.5), (0.5, 0, 0.5), metal)
    fill(grid, (-0.25, 0, -0.25), (0.25, 0.25, 0.25), metal)


def straight_grip(bar: str, ends: str, ring: str) -> Shape:
    """Two handles that go along the player, one in each hand, and the bar that joins them behind."""
    made = Shape()
    grid = made.grid((-1.5, -0.25, -0.5), (1.5, 0.25, 0.5))
    # Half a stud thick, it would touch the back of the player.
    fill(grid, (-1.5, -0.25, 0), (1.5, 0.25, 0.25), bar)
    for side in (-1, 1):
        low, high = sorted((side * 1, side * 1.5))
        fill(grid, (low, -0.25, -0.5), (high, 0.25, 0.5), ends)
        fill(grid, (low, -0.25, 0.25), (high, 0.25, 0.5), bar)
    fill(grid, (-0.5, -0.25, 0), (0.5, 0.25, 0.25), ring)
    return made
