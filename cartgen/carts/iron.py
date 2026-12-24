"""Iron Hauler: a truck of plates and rivets, with six fat wheels and a cage of thick bars."""

from __future__ import annotations

import numpy as np

from mapgen.voxels import Grid

from ..cart import Cart, Wheel, rows
from ..shape import Shape, fill
from .common import disc, straight_grip, whole
from .wounds import Cage, wounds

STEEL, STEEL_LIGHT, STEEL_DARK, DEEP = "#7688a0", "#a9bad0", "#53617a", "#333c4e"
RIVET, YELLOW, BLACK, RUBBER = "#d8e2ee", "#ffbe1f", "#262a33", "#2f333d"
LIGHT, TAIL = "#59d4ff", "#ff5a3c"
RADIUS = 1.25


def body() -> Shape:
    made = Shape()
    base = made.grid((-4.5, 0, -5.5), (4.5, 5, 6.5))
    fill(base, (-2, 1.0, -4.5), (2, 1.5, 4.5), DEEP)
    for z in (-3, 0, 3):
        fill(base, (-3.25, 1.0, z - 0.25), (3.25, 1.5, z + 0.25), DEEP)
    fill(base, (-3, 1.5, -4.5), (3, 1.75, 4.5), STEEL_DARK)
    _floor(made)
    for side in (-1, 1):
        _side(base, side)
        _chain(base, side)
        _stack(base, side)
    _front(base)
    _back(base)
    _hook(base)
    return made


def _floor(made: Shape) -> None:
    """Plates with a dark joint between them."""
    for k, (near, far, floor) in enumerate(rows(3)):
        bed = made.grid((-3, -1, near), (3, 0, far), (0, floor, 0))
        fill(bed, (-2.75, -1, near), (2.75, 0, far), STEEL_LIGHT if k else STEEL)
        bed.paint((abs(bed.X) < 0.25) | (bed.Z < near + 0.25), STEEL_DARK)


def _side(grid: Grid, side: int) -> None:
    """A plate with rivets, six bars and a round rail over them; a fender over the wheels."""
    x = side * grid.X
    plate = (x > 2.75) & (x < 3.25) & (abs(grid.Z) < 4.5)
    grid.put(plate & (grid.Y > 1.5) & (grid.Y < 2.5), STEEL)
    grid.put(plate & (grid.Y > 2.25) & (grid.Y < 2.5), STEEL_LIGHT)
    for z in np.arange(-4, 4.1, 1.0):
        bar = (x > 2.75) & (x < 3.25) & (abs(grid.Z - z) < 0.25)
        grid.put(bar & (grid.Y > 2.5) & (grid.Y < 3.5), DEEP)
    grid.put((x > 2.75) & (x < 3.5) & (abs(grid.Z) < 4.5) & (grid.Y > 3.25) & (grid.Y < 3.75), STEEL)
    grid.paint((x > 2.75) & (x < 3.5) & (abs(grid.Z) < 4.5) & (grid.Y > 3.5), STEEL_LIGHT)
    # The fender goes over the three wheels, with yellow and black at its edge.
    grid.put((x > 3.25) & (x < 4.25) & (abs(grid.Z) < 4.5) & (grid.Y > 2.5) & (grid.Y < 2.75), STEEL_DARK)
    edge = (x > 4) & (x < 4.25) & (abs(grid.Z) < 4.5) & (grid.Y > 2.5) & (grid.Y < 2.75)
    grid.paint(edge, YELLOW)
    grid.paint(edge & (np.floor(grid.Z / 0.75) % 2 == 0), BLACK)
    for z in (-4.25, 4.25):
        post = (x > 2.75) & (x < 3.5) & (abs(grid.Z - z) < 0.5) & (grid.Y > 1.5) & (grid.Y < 4)
        grid.put(post, STEEL_DARK)
        grid.paint(post & (grid.Y > 3.75), YELLOW)
        for y in (1.75, 2.75, 3.25):
            spot = (x > 3.25) & (x < 3.5) & (abs(grid.Z - z) < 0.25) & (grid.Y > y) & (grid.Y < y + 0.25)
            grid.paint(spot, RIVET)


def _chain(grid: Grid, side: int) -> None:
    """A thick chain that hangs in two loops from the rail, its links by turns wide and narrow."""
    x = side * grid.X
    for k in range(15):
        z = -3.5 + k * 0.5
        level = round((3.4 - 0.6 * abs(np.sin((z + 3.5) / 3.5 * np.pi))) * 4) / 4
        here = abs(grid.Z - z) < 0.25
        # The narrow ones reach over to their neighbours, whatever the height of each.
        thin = here & (x > 3.5) & (x < 3.75) & (grid.Y > level - 0.25) & (grid.Y < level + 0.25)
        wide = here & (x > 3.5) & (x < 4) & (grid.Y > level - 0.25) & (grid.Y < level + 0.25)
        grid.put(thin if k % 2 else wide, STEEL_DARK if k % 2 else RIVET)


def _stack(grid: Grid, side: int) -> None:
    """The exhaust, a pipe that stands over the front corner and bends back at its mouth."""
    x = side * grid.X
    pipe = (x > 3.5) & (x < 4.0) & (grid.Z > -4.75) & (grid.Z < -4.25)
    grid.put(pipe & (grid.Y > 1.75) & (grid.Y < 4.5), RIVET)
    grid.paint(pipe & (grid.Y > 2.75) & (grid.Y < 3.25), YELLOW)
    mouth = (x > 3.5) & (x < 4.0) & (grid.Z > -4.75) & (grid.Z < -3.75) & (grid.Y > 4.0) & (grid.Y < 4.5)
    grid.put(mouth, RIVET)
    grid.paint(mouth & (grid.Z > -4), BLACK)


def _hook(grid: Grid) -> None:
    """A tow hook that comes out of the gate, under its stripes."""
    for low, high in (
        ((-0.5, 1.0, 4.25), (0.5, 1.5, 5.25)),
        ((-0.25, 0.5, 5.0), (0.25, 1.5, 5.5)),
        ((-0.25, 0.5, 5.5), (0.25, 0.75, 5.75)),
        ((-0.25, 0.5, 5.75), (0.25, 1.0, 6.0)),
    ):
        fill(grid, low, high, YELLOW if high[2] > 5.3 else DEEP)


def _front(grid: Grid) -> None:
    """A bumper, two lamps and a low rail, so that the player shows over it."""
    fill(grid, (-3, 1.5, -4.75), (3, 2.75, -4.25), STEEL)
    fill(grid, (-3, 2.5, -4.75), (3, 2.75, -4.25), STEEL_LIGHT)
    fill(grid, (-3.5, 1, -5), (3.5, 1.5, -4.5), DEEP)
    for side in (-1, 1):
        low, high = sorted((side * 1.5, side * 2.75))
        fill(grid, (low, 1.5, -5), (high, 2.5, -4.75), DEEP)
        fill(grid, (low + 0.25, 1.75, -5.25), (high - 0.25, 2.25, -5), LIGHT, glow=True)
    for x in (-0.75, 0, 0.75):
        fill(grid, (x - 0.25, 1.75, -5), (x, 2.5, -4.75), DEEP)


def _back(grid: Grid) -> None:
    """The gate the player sees all the way: warning stripes, lights and bars over them."""
    fill(grid, (-3, 1.25, 4.25), (3, 2.5, 4.75), STEEL_DARK)
    plate = (abs(grid.X) < 2.5) & (grid.Y > 1.5) & (grid.Y < 2.25) & (grid.Z > 4.5) & (grid.Z < 5)
    grid.put(plate, YELLOW)
    grid.paint(plate & (np.floor((grid.X + grid.Y) / 0.75) % 2 == 0), BLACK)
    for x in np.arange(-2, 2.1, 1.0):
        fill(grid, (x - 0.25, 2.5, 4.25), (x + 0.25, 3.5, 4.75), DEEP)
    fill(grid, (-2.75, 3.25, 4.25), (2.75, 3.75, 4.75), STEEL)
    fill(grid, (-2.75, 3.5, 4.25), (2.75, 3.75, 4.75), STEEL_LIGHT)
    for side in (-1, 1):
        low, high = sorted((side * 2.75, side * 3.25))
        fill(grid, (low, 2.0, 4.75), (high, 3.0, 5), TAIL, glow=True)


def tongue() -> Shape:
    made = Shape()
    made.board((0.5, 0.5, 4.5), DEEP, (0, 0, -2.05))
    for z in (-0.9, -2.0, -3.1):
        made.board((0.75, 0.75, 0.5), YELLOW if z == -2.0 else STEEL, (0, 0, z))
    made.board((1.5, 0.5, 0.75), STEEL_DARK, (0, 0, 0.1))
    return made


def wheel() -> Shape:
    """A fat tyre with grooves and a hub with rivets."""
    grid = disc(RADIUS, 1.0)
    far = np.hypot(grid.Y, grid.Z)
    angle = np.arctan2(grid.Y, grid.Z)
    grid.put(far < RADIUS, RUBBER)
    grid.cut((far > RADIUS - 0.2) & (np.cos(angle * 8) < -0.3) & (abs(grid.X) > 0.25))
    grid.cut((abs(grid.X) > 0.25) & (far < 0.75))
    grid.put((far < 0.72) & (abs(grid.X) < 0.5), STEEL)
    for a in range(4):
        spot = np.hypot(grid.Y - 0.5 * np.cos(a * np.pi / 2), grid.Z - 0.5 * np.sin(a * np.pi / 2)) < 0.2
        grid.paint(spot, RIVET)
    grid.paint(far < 0.3, YELLOW)
    return whole(grid)


CART = Cart(
    3,
    "Iron Hauler",
    body,
    tongue,
    lambda: straight_grip(STEEL_DARK, YELLOW, STEEL_LIGHT),
    {"Wheel": wheel},
    tuple(Wheel("Wheel", (side * 3.8, RADIUS, z), RADIUS) for z in (-3, 0, 3) for side in (-1, 1)),
    wounds(Cage(5, 1.4, 3.6, 2.75, 3.5, 3.75, 4.25, STEEL, RIVET)),
)
