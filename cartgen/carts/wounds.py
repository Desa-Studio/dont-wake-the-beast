"""How a cage breaks, in three steps: what is drawn over the cart, each step with all of the ones before.

It goes where the player looks from: the gate behind and the rails of both sides.
"""

from __future__ import annotations

from dataclasses import dataclass
from typing import Callable

import numpy as np

from mapgen.voxels import Grid

from ..shape import CELL, Shape, Vec, fill

GAP = "#241a22"  # what a crack and a hole show
PROUD = 0.05  # how far a crack stands over the board it is on: enough not to flicker


@dataclass(frozen=True)
class Cage:
    """Where the cage of a cart is, in studs from the ground under its middle, and what it is made of."""

    gate: float  # the z of the outer face of the gate
    low: float  # the gate goes from here
    high: float  # to here
    wide: float  # half its width
    side: float  # the x of the outer face of the rails
    rail: float  # the height of their top
    long: float  # half their length
    board: str
    core: str  # what the board shows where it breaks


def crack(shape: Shape, at: Vec, degrees: Vec, long: float, flip: bool = False) -> None:
    """A dark line that goes to and fro along x, thin in z, with its middle `at`."""
    grid = Grid((0, 0, 0), (long, 1, CELL), CELL)
    steps = (1, 2, 1, 0, 1, 2, 3, 2, 1, 2, 1, 0)
    for k in range(grid.full.shape[0]):
        level = steps[(k + 3 * flip) % len(steps)]
        for more in (0, 1) if k % 3 == 1 else (0,):
            y = min(level + more, 3) * CELL
            fill(grid, (k * CELL, y, 0), ((k + 1) * CELL, y + CELL, CELL), GAP)
    shape.lay(grid, at, degrees)


def hole(shape: Shape, at: Vec, wide: float, tall: float, core: str) -> None:
    """A dark hole with torn edges, thin in z."""
    grid = Grid((0, 0, 0), (wide, tall, CELL), CELL)
    x, y = (grid.X - wide / 2) / (wide / 2), (grid.Y - tall / 2) / (tall / 2)
    far = np.hypot(x, y) + 0.22 * np.sin(grid.X * 9) * np.cos(grid.Y * 7)
    grid.put(far < 1.02, core)
    grid.put(far < 0.78, GAP)
    shape.lay(grid, at)


def snapped(shape: Shape, at: Vec, degrees: Vec, tall: float, cage: Cage) -> None:
    """A bar that broke, with its torn end up."""
    grid = Grid((0, 0, 0), (0.5, tall + 0.5, 0.5), CELL)
    fill(grid, (0, 0, 0), (0.5, tall, 0.5), cage.board)
    fill(grid, (0, tall - CELL, 0), (0.5, tall, 0.5), cage.core)
    fill(grid, (0, tall, 0), (CELL, tall + 0.5, CELL), cage.core)
    fill(grid, (CELL, tall, CELL), (0.5, tall + CELL, 0.5), cage.core)
    shape.lay(grid, at, degrees)


def plank(shape: Shape, at: Vec, degrees: Vec, long: float, cage: Cage) -> None:
    """A board torn at both ends that hangs across."""
    grid = Grid((0, 0, 0), (long, 0.5, CELL), CELL)
    fill(grid, (0, 0, 0), (long, 0.5, CELL), cage.board)
    for low, high in ((0, CELL), (long - CELL, long)):
        fill(grid, (low, 0, 0), (high, 0.5, CELL), cage.core)
    grid.cut((grid.X < CELL) & (grid.Y > CELL))
    grid.cut((grid.X > long - CELL) & (grid.Y < CELL))
    shape.lay(grid, at, degrees)


def _first(shape: Shape, c: Cage) -> None:
    middle, back = (c.low + c.high) / 2, c.gate - CELL / 2 + PROUD
    crack(shape, (-0.45 * c.wide, middle, back), (0, 0, 24), 2.25)
    crack(shape, (0.5 * c.wide, middle + 0.2, back), (0, 0, -35), 1.5, flip=True)
    snapped(shape, (c.side + 0.2, c.rail + 0.1, 0.45 * c.long), (8, 0, -34), 1.25, c)
    crack(shape, (c.side - 0.25, c.rail - CELL / 2 + PROUD, -0.2 * c.long), (90, 90, 0), 1.5)


def _second(shape: Shape, c: Cage) -> None:
    middle, back = (c.low + c.high) / 2, c.gate - CELL / 2 + PROUD * 2
    hole(shape, (0.45 * c.wide, middle, back), 1.75, 1.25, c.core)
    plank(shape, (-0.4 * c.wide, c.high - 0.1, c.gate + 0.15), (0, 0, -21), 2.5, c)
    snapped(shape, (-c.side - 0.25, c.rail + 0.05, -0.1 * c.long), (-10, 0, 42), 1.5, c)
    snapped(shape, (-c.side - 0.1, c.rail + 0.1, 0.55 * c.long), (14, 0, 22), 1.0, c)


def _third(shape: Shape, c: Cage) -> None:
    middle, back = (c.low + c.high) / 2, c.gate - CELL / 2 + PROUD * 3
    hole(shape, (-0.4 * c.wide, middle - 0.1, back), 2.25, 1.5, c.core)
    plank(shape, (0.3 * c.wide, c.high - 0.2, c.gate + 0.2), (0, -8, -40), 2.75, c)
    plank(shape, (c.side + 0.3, c.rail - 0.1, -0.25 * c.long), (0, 78, 16), 3.0, c)
    plank(shape, (-c.side - 0.35, c.rail - 0.35, 0.2 * c.long), (0, 98, -19), 3.0, c)
    snapped(shape, (c.side + 0.25, c.rail + 0.15, -0.65 * c.long), (-16, 0, -48), 1.5, c)
    snapped(shape, (0, c.high + 0.3, c.gate - 0.1), (24, 0, 9), 1.0, c)


def wounds(cage: Cage) -> tuple[Callable[[], Shape], ...]:
    """The three steps of `cage`."""

    def step(count: int) -> Callable[[], Shape]:
        def build() -> Shape:
            made = Shape()
            for add in (_first, _second, _third)[:count]:
                add(made, cage)
            return made

        return build

    return tuple(step(k) for k in (1, 2, 3))
