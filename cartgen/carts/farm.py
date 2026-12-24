"""Farm Cart: a clean barn on two big wheels, red with white braces, full of hay."""

from __future__ import annotations

import numpy as np

from mapgen.voxels import Grid

from ..cart import Cart, Wheel, rows
from ..shape import Shape, fill
from .common import lantern, spoked, straight_grip
from .wounds import Cage, wounds

RED, RED_DARK, WHITE, CREAM = "#d2402f", "#a52d24", "#fff6e2", "#ecd9b0"
WOOD, WOOD_DARK = "#b98149", "#7d5230"
HAY, HAY_LIGHT, HAY_DARK = "#f0c53f", "#ffe072", "#d19f2c"
YELLOW, METAL, LIGHT = "#f6b62c", "#4a4148", "#ffd24a"
RADIUS = 2.0


def body() -> Shape:
    made = Shape()
    frame = made.grid((-4, 0, -4.5), (4, 4, 4.5))
    for x in (-1.75, 1.25):
        fill(frame, (x, 1.25, -4), (x + 0.5, 1.5, 4), WOOD_DARK)
    fill(frame, (-3, 1.75, 0.25), (3, 2.0, 0.75), WOOD_DARK)
    fill(frame, (-2.75, 1.5, -4), (2.75, 1.75, 4), WOOD)
    # The leg it stands on when nobody pulls it.
    fill(frame, (-0.25, 0, -3), (0.25, 1.5, -2.5), WOOD_DARK)
    fill(frame, (-0.75, 0, -3.25), (0.75, 0.25, -2.25), METAL)
    _hay(made)
    for side in (-1, 1):
        _side(made, side)
    _ends(made)
    _sunflower(made, (2.5, 2.9, -4.75))
    for x in (-2.9, 2.9):
        lantern(made, (x, 3.6, 4.4), METAL, LIGHT)
    return made


def _hay(made: Shape) -> None:
    """The floor of each row is hay, and it heaps up against the sides."""
    for k, (near, far, floor) in enumerate(rows(2)):
        bed = made.grid((-3, -0.75, near), (3, 1, far), (0, floor, 0))
        fill(bed, (-2.75, -0.75, near), (2.75, 0, far), HAY)
        rough = np.sin(bed.X * 2.1 + k) + np.sin(bed.Z * 2.7 + 2 * k)
        bed.paint(rough > 0.9, HAY_LIGHT)
        bed.paint(rough < -1.1, HAY_DARK)
        heap = 0.45 + 0.4 * np.sin(bed.Z * 1.9 + bed.X)
        bed.put((bed.Y > 0) & (bed.Y < heap) & (abs(bed.X) > 2.5) & (abs(bed.X) < 3), HAY_LIGHT)
    # What hangs over the front board and out of the door.
    for x, y, wide, high in ((-1.5, 2.5, 1.5, 0.5), (0.75, 2.5, 1.0, 0.25)):
        heap = made.grid((-3, 2, -4.75), (3, 3.5, -3.5))
        fill(heap, (x, 2.25, -4.75), (x + wide, y + high, -3.75), HAY_LIGHT)
        fill(heap, (x + 0.25, 2, -4.75), (x + wide - 0.25, 2.25, -4.5), HAY)


def _sunflower(made: Shape, at: tuple[float, float, float]) -> None:
    grid = Grid((0, 0, 0), (1.5, 1.5, 0.5), 0.25)
    far = np.hypot(grid.X - 0.75, grid.Y - 0.75)
    grid.put((far < 0.85) & (grid.Z > 0.25), YELLOW)
    grid.put(far < 0.45, WOOD_DARK)
    made.lay(grid, at, (-14, 0, 12))


def _side(made: Shape, side: int) -> None:
    """A red board with a white rail over it on short posts: a fence that leans outwards."""
    wall = Shape()
    low = wall.grid((-0.25, 0, -4), (0.25, 2, 4))
    fill(low, (-0.25, 0, -4), (0, 1, 4), RED)
    fill(low, (-0.25, 0.5, -4), (0, 0.75, 4), RED_DARK)
    fill(low, (-0.25, 1.5, -4), (0, 1.75, 4), WHITE)
    for z in (-4, -2, 1.5, 3.5):
        fill(low, (0, 0, z), (0.25, 1.75, z + 0.5), WHITE)
    for z in (-3, 0, 2.5):
        fill(low, (-0.25, 1, z - 0.25), (0, 1.5, z + 0.25), RED)
    wall_at, lean = (side * 2.85, 1.5, 0), -side * 9
    if side < 0:
        for grid, _, _ in wall.parts:
            grid.full, grid.color, grid.glow = grid.full[::-1], grid.color[::-1], grid.glow[::-1]
    made.add(wall, wall_at, (0, 0, lean))


def _ends(made: Shape) -> None:
    """The door of a barn at the back, with its white cross, and a low board in front."""
    back = made.grid((-3, 1.5, 3.75), (3, 3.5, 4.5))
    fill(back, (-2.75, 1.5, 4), (2.75, 3, 4.25), RED)
    for low, high in (
        ((-2.75, 1.5, 4), (2.75, 1.75, 4.5)),
        ((-2.75, 2.75, 4), (2.75, 3, 4.5)),
        ((-2.75, 1.5, 4), (-2.25, 3.25, 4.5)),
        ((2.25, 1.5, 4), (2.75, 3.25, 4.5)),
        ((-0.25, 1.5, 4), (0.25, 3, 4.5)),
    ):
        fill(back, low, high, WHITE)
    for x in (-1.25, 1.25):
        for lean in (28, -28):
            made.board((2.0, 0.25, 0.25), WHITE, (x, 2.25, 4.3 if lean > 0 else 4.27), (0, 0, lean))
    front = made.grid((-3, 1.5, -4.5), (3, 3.5, -3.75))
    fill(front, (-2.75, 1.5, -4.25), (2.75, 2.5, -4), RED)
    fill(front, (-2.75, 2.25, -4.5), (2.75, 2.5, -4), WHITE)
    for x in (-2.75, 2.25):
        fill(front, (x, 1.5, -4.5), (x + 0.5, 3, -4), WHITE)


def tongue() -> Shape:
    made = Shape()
    made.board((0.5, 0.5, 4.5), WOOD, (0, 0, -2.05))
    made.board((0.75, 0.75, 0.25), WHITE, (0, 0, -1.2))
    made.board((0.75, 0.75, 0.25), WHITE, (0, 0, -2.8))
    made.board((1.75, 0.25, 0.75), RED_DARK, (0, 0, -0.1))
    return made


def wheel() -> Shape:
    return spoked(RADIUS, (YELLOW,), YELLOW, RED, spokes=8, tire=WOOD_DARK, band=0.6)


CART = Cart(
    2,
    "Farm Cart",
    body,
    tongue,
    lambda: straight_grip(WOOD, RED, WHITE),
    {"Wheel": wheel},
    (Wheel("Wheel", (-3.6, RADIUS, 0.5), RADIUS), Wheel("Wheel", (3.6, RADIUS, 0.5), RADIUS)),
    wounds(Cage(4.5, 1.6, 3.0, 2.75, 3.05, 3.25, 4, RED, HAY_LIGHT)),
)
