"""Pieces more than one cart uses."""

from __future__ import annotations

import math
from typing import Sequence

import numpy as np

from mapgen.voxels import Grid

from ..shape import CELL, Shape, Vec, fill

STRING, GLASS = "#e9d6a4", "#a9d8c4"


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


def jar(shape: Shape, at: Vec, stopper: str, light: str) -> None:
    """A round jar of glass with fireflies in it, a string tied under its lip and a stopper that ends at
    `at`."""
    grid = shape.grid((-0.75, -1.25, -0.75), (0.75, 0.25, 0.75), at)
    x, y, z = abs(grid.X), grid.Y, abs(grid.Z)
    belly = (x < 0.75) & (z < 0.75) & (x + z < 1.05)
    glass = (belly & (y > -1) & (y < -0.25)) | ((x < 0.5) & (z < 0.5) & (y > -1.25) & (y < -1))
    grid.put(glass, GLASS)
    # The fireflies, one cube each and never two together.
    i, j, k = (np.floor(axis / CELL).astype(int) for axis in (grid.X, grid.Y, grid.Z))
    grid.put(glass & ((i + 2 * j + 3 * k) % 7 < 2) & ((i + j + k) % 2 == 0), light, glow=True)
    grid.put((x < 0.5) & (z < 0.5) & (x + z < 0.8) & (y > -0.25) & (y < 0), STRING)
    grid.put((x < 0.25) & (z < 0.25) & (y > 0) & (y < 0.25), stopper)
    # The ends of the string hang down one side, in a loose knot.
    grid.put((grid.X > 0.25) & (grid.X < 0.5) & (grid.Z > 0.5) & (y > -0.75) & (y < -0.25), STRING)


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
