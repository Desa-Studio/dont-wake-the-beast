"""Neon Cruiser: a sleigh of light, dark as the night, that rolls on four rings."""

from __future__ import annotations

import numpy as np

from mapgen.voxels import Grid

from ..cart import Cart, Wheel, rows
from ..shape import Shape, fill
from .common import disc, straight_grip, whole
from .wounds import Cage, wounds

NIGHT, NIGHT_LIGHT, NIGHT_DARK, CHROME = "#363b78", "#5159a8", "#22264f", "#aeb8f0"
# Dimmer than they could be: they only go along the edges, and shine all the way.
PINK, CYAN = "#e23cbf", "#38c4dc"
RADIUS = 1.5
# Where the runners roll back: further ahead they touch who pulls it in a turn of 90 degrees.
NOSE = -4.75


def body() -> Shape:
    made = Shape()
    base = made.grid((-4.5, 0, -7), (4.5, 5, 6))
    fill(base, (-2.5, 0.75, -4.5), (2.5, 1.25, 4.75), NIGHT_DARK)
    fill(base, (-3, 1.25, -5), (3, 1.75, 5), NIGHT)
    for z in (-3, 3):
        fill(base, (-3.25, 1.25, z - 0.25), (3.25, 1.75, z + 0.25), CHROME)
    # Light under the floor, that shows on the road.
    fill(base, (-2, 0.5, -4), (-1.5, 0.75, 4.25), PINK, glow=True)
    fill(base, (1.5, 0.5, -4), (2, 0.75, 4.25), PINK, glow=True)
    _floor(made)
    for side in (-1, 1):
        _side(base, side)
    _front(base)
    _back(base)
    return made


def _floor(made: Shape) -> None:
    """Three steps with a line of metal at the edge of each."""
    for k, (near, far, floor) in enumerate(rows(4)):
        near, far = round(near * 4) / 4, round(far * 4) / 4
        bed = made.grid((-3, -1.25, near), (3, 0, far), (0, floor, 0))
        fill(bed, (-3, -1.25, near), (3, 0, far), NIGHT_LIGHT if k % 2 else NIGHT)
        if k < 2:
            fill(bed, (-3, -0.25, far - 0.25), (3, 0, far), CHROME)


def _edge(z: np.ndarray) -> np.ndarray:
    """How high the side is at each point: a sleigh, high behind, low in the middle and curled in front."""
    behind = 2.75 + 0.9 * np.clip((z - 1) / 4, 0, 1) ** 1.6
    ahead = 2.75 + 0.75 * np.clip((z + 3) / (NOSE + 3), 0, 1) ** 1.5
    return np.where(z > -1, behind, ahead)


def _side(grid: Grid, side: int) -> None:
    x, z, y = side * grid.X, grid.Z, grid.Y
    top = np.round(_edge(z) * 4) / 4
    low = np.round((1.75 + 1.3 * np.clip((z + 3.5) / (NOSE + 3.5), 0, 1) ** 1.5) * 4) / 4
    panel = (x > 3) & (x < 3.5) & (z > NOSE) & (z < 5.25) & (y > low) & (y < top)
    grid.put(panel, NIGHT)
    grid.paint(panel & (y < low + 0.25), NIGHT_LIGHT)
    grid.paint(panel & (y > 2.25) & (y < 2.5) & (abs(z) < 4), CHROME)
    # The edge is a tube of light from the curl in front to the wing behind.
    grid.put((x > 3) & (x < 3.5) & (z > NOSE) & (z < 5.25) & (y > top - 0.01) & (y < top + 0.25), PINK, glow=True)
    # In front it rises and rolls back over itself, as the runner of a sleigh.
    curl = np.hypot(z - NOSE, y - 4)
    grid.put((x > 3) & (x < 3.5) & (curl < 0.85) & (curl > 0.5) & ((z < NOSE) | (y > 4)), PINK, glow=True)
    grid.put((x > 3) & (x < 3.5) & (z > NOSE) & (z < NOSE + 0.5) & (y > 3.25) & (y < 3.5), PINK, glow=True)
    # Posts and a rail of metal stand over the side: the cage.
    for at in (-4, -2.5, -1, 0.5, 2, 3.5):
        edge = float(np.round(_edge(np.array(at)) * 4) / 4)
        post = (x > 3) & (x < 3.25) & (abs(z - at) < 0.13)
        grid.put(post & (y > edge) & (y < 3.75), CHROME)
    grid.put((x > 3) & (x < 3.25) & (z > -4.25) & (z < 4) & (y > 3.75) & (y < 4), CHROME)


def _front(grid: Grid) -> None:
    fill(grid, (-3, 1.75, -5.25), (3, 3, -4.75), NIGHT)
    fill(grid, (-2.5, 2.25, -5.5), (2.5, 2.5, -5.25), CYAN, glow=True)
    fill(grid, (-3, 2.75, -5.25), (3, 3, -4.75), NIGHT_LIGHT)
    fill(grid, (-2, 1.5, -5.75), (2, 2, -5.25), NIGHT_DARK)


def _back(grid: Grid) -> None:
    """Two engines and a band of light: what the player sees all the way."""
    fill(grid, (-3, 1.5, 4.75), (3, 3.0, 5.25), NIGHT)
    fill(grid, (-3, 2.75, 4.75), (3, 3.0, 5.25), NIGHT_LIGHT)
    for side in (-1, 1):
        far = np.hypot(grid.X - side * 1.5, grid.Y - 2.0)
        grid.put((far < 1.05) & (grid.Z > 5) & (grid.Z < 5.75), NIGHT_DARK)
        grid.put((far < 1.05) & (far > 0.75) & (grid.Z > 5.5) & (grid.Z < 5.75), CHROME)
        grid.cut((far < 0.75) & (grid.Z > 5.5))
        grid.put((far < 0.75) & (grid.Z > 5.25) & (grid.Z < 5.5), CYAN, glow=True)
    for x in (-2, -1, 0, 1, 2):
        fill(grid, (x - 0.12, 3.0, 4.75), (x + 0.13, 3.75, 5), CHROME)
    fill(grid, (-3, 3.5, 4.75), (3, 3.75, 5), PINK, glow=True)


def tongue() -> Shape:
    made = Shape()
    made.board((0.5, 0.5, 4.5), NIGHT, (0, 0, -2.05))
    made.board((0.25, 0.25, 3.5), PINK, (0, 0.2, -2.0))
    made.board((1.25, 0.5, 0.75), CHROME, (0, 0, 0.05))
    return made


def wheel() -> Shape:
    """A dark tyre round a ring of light with four arms."""
    grid = disc(RADIUS, 1.0)
    far, thin = np.hypot(grid.Y, grid.Z), abs(grid.X) < 0.25
    grid.put((far < RADIUS) & (far > RADIUS - 0.35) & (abs(grid.X) < 0.5), NIGHT_DARK)
    grid.put((far < RADIUS - 0.3) & (far > RADIUS - 0.75) & thin, CYAN, glow=True)
    grid.put((far < RADIUS - 0.6) & ((abs(grid.Y) < 0.25) | (abs(grid.Z) < 0.25)) & thin, CHROME)
    grid.put((far < 0.4) & (abs(grid.X) < 0.5), CHROME)
    return whole(grid)


CART = Cart(
    4,
    "Neon Cruiser",
    body,
    tongue,
    lambda: straight_grip(NIGHT_LIGHT, CHROME, CHROME),
    {"Wheel": wheel},
    tuple(Wheel("Wheel", (side * 4.05, RADIUS, z), RADIUS) for z in (-3, 3) for side in (-1, 1)),
    wounds(Cage(5.75, 1.6, 3.4, 2.9, 3.4, 3.9, 4, NIGHT_LIGHT, CHROME)),
)
