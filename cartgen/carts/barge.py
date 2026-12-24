"""Beast Barge: a ship on wheels, black and gold, with a horned beast asleep at its prow."""

from __future__ import annotations

import numpy as np

from mapgen.voxels import Grid

from ..cart import Cart, Wheel, rows
from ..shape import Shape, fill
from .common import lantern, spoked, straight_grip
from .wounds import Cage, wounds

HULL, HULL_LIGHT, HULL_DARK = "#5a3350", "#77466a", "#3b2238"
GOLD, GOLD_LIGHT, GOLD_DARK = "#ffb829", "#ffe07a", "#c9821a"
DECK, DECK_LIGHT, IVORY = "#b57a45", "#cf9558", "#fff0cf"
RED, TEAL, METAL, LIGHT = "#d63d3d", "#2fb5a5", "#40303c", "#ffc845"
RADIUS = 1.5


def body() -> Shape:
    made = Shape()
    base = made.grid((-5, 0, -8.5), (5, 5, 6.5))
    _hull(base)
    _deck(made)
    for side in (-1, 1):
        _ribs(made, side)
        _shields(base, side)
    _prow(base)
    _stern(base)
    for x in (-3.1, 3.1):
        lantern(made, (x, 4.45, 5.85), GOLD_DARK, LIGHT)
    return made


def _wide(z: np.ndarray) -> np.ndarray:
    """Half the width of the hull along it: it closes towards the prow."""
    return 3.5 - 2.75 * np.clip((-4.75 - z) / 1.75, 0, 1) ** 1.5


def _hull(grid: Grid) -> None:
    """Strakes of three tones that open upwards, a gold line and the rail round the deck."""
    x, y, z = abs(grid.X), grid.Y, grid.Z
    wide = _wide(z) - np.clip((2.0 - y) * 0.55, 0, 1.2)
    along = (z > -6.5) & (z < 5.75)
    hull = along & (y > 0.75) & (y < 3.0) & (x < wide)
    grid.put(hull, HULL)
    grid.paint(hull & (np.floor(y / 0.5) % 2 == 0), HULL_LIGHT)
    grid.paint(hull & (y < 1.25), HULL_DARK)
    grid.cut((x < 3) & (y > 1.75) & (z > -5.5) & (z < 5.5))
    rail = along & (x < _wide(z) + 0.25) & (x > _wide(z) - 0.25)
    grid.put(rail & (y > 2.75) & (y < 3.25), GOLD)
    grid.paint(rail & (y > 3.0) & (y < 3.25), GOLD_LIGHT)
    fill(grid, (-3, 2.75, -5.75), (3, 3.25, -5.25), GOLD)


def _deck(made: Shape) -> None:
    for k, (near, far, floor) in enumerate(rows(5)):
        near, far = round(near * 4) / 4, round(far * 4) / 4
        bed = made.grid((-3.25, -1.25, near), (3.25, 0, far), (0, floor, 0))
        fill(bed, (-3, -1.25, near), (3, 0, far), DECK)
        bed.paint(np.floor(bed.X) % 2 == 0, DECK_LIGHT)
        if k < 2:
            bed.paint(bed.Z > far - 0.25, GOLD_DARK)


def _ribs(made: Shape, side: int) -> None:
    """The cage: ribs of ivory that open outwards, with a gold rail through them."""
    for z in (-4.25, -2.55, -0.85, 0.85, 2.55, 4.25):
        rib = Grid((0, 0, 0), (0.75, 1.5, 0.5), 0.25)
        for y, low in ((0, 0), (0.25, 0), (0.5, 0), (0.75, 0.25), (1.0, 0.25), (1.25, 0.25)):
            fill(rib, (low, y, 0), (low + 0.5, y + 0.25, 0.5), IVORY)
        if side < 0:
            rib.full, rib.color, rib.glow = rib.full[::-1], rib.color[::-1], rib.glow[::-1]
        made.lay(rib, (side * 3.65, 3.8, z))
    made.board((0.25, 0.25, 9.75), GOLD, (side * 3.52, 4.0, 0))


def _shields(grid: Grid, side: int) -> None:
    """Round shields on the hull, between the wheels."""
    for z, color in ((-1.5, RED), (1.75, TEAL)):
        far = np.hypot(grid.Z - z, grid.Y - 2.1)
        face = (side * grid.X > 3.25) & (side * grid.X < 3.75)
        grid.put(face & (far < 0.8), GOLD)
        grid.paint(face & (far < 0.55), color)
        grid.put((side * grid.X > 3.5) & (side * grid.X < 4) & (far < 0.3), GOLD_LIGHT)


def _prow(grid: Grid) -> None:
    """The head of a sleeping beast in gold, on a neck that goes on from the keel, with two horns."""
    x, y, z = grid.X, grid.Y, grid.Z
    across = abs(x)
    neck = (across < 0.75) & (y > 1.75) & (y < 2.75 + (z + 6.75) * 0.2) & (z > -6.75) & (z < -5.75)
    grid.put(neck, GOLD_DARK)
    head = (across < 1) & (y > 2.5) & (y < 4) & (z > -7.5) & (z < -6)
    grid.put(head, GOLD)
    grid.paint(head & (y > 3.75), GOLD_LIGHT)
    snout = (across < 0.75) & (y > 2.5) & (y < 3.25) & (z > -8.25) & (z < -7.5)
    grid.put(snout, GOLD_LIGHT)
    grid.paint(snout & (y < 2.75), GOLD_DARK)
    grid.paint(snout & (z < -8) & (across > 0.25) & (across < 0.5) & (y > 2.75) & (y < 3), HULL_DARK)
    # Asleep: each eye is a dark line, under a heavy brow.
    grid.paint(head & (z < -7.25) & (across > 0.25) & (y > 3.25) & (y < 3.5), HULL_DARK)
    grid.paint(head & (across > 0.75) & (z < -6.75) & (y > 3.25) & (y < 3.5), HULL_DARK)
    grid.put((across > 0.25) & (across < 1.25) & (y > 3.5) & (y < 3.75) & (z > -7.75) & (z < -7), GOLD_LIGHT)
    for side in (-1, 1):
        horn = grid.curve(((side, 3.75, -6.4), (side * 1.7, 3.75, -6.5), (side * 2.1, 4.3, -6.7)), 0.32, 0.2)
        grid.put(horn, IVORY)
        grid.put((side * x > 1) & (side * x < 1.5) & (y > 3) & (y < 3.5) & (z > -6.5) & (z < -6), RED)
    fill(grid, (-0.25, 4, -7), (0.25, 4.25, -6), RED)


def _stern(grid: Grid) -> None:
    """The castle of a ship: a row of lit windows and gold round them, low enough to see over it."""
    fill(grid, (-3.5, 1.25, 5.5), (3.5, 3.5, 6), HULL)
    grid.paint((grid.Z > 5.5) & (grid.Y < 1.75), HULL_DARK)
    fill(grid, (-3.75, 3.25, 5.25), (3.75, 3.75, 6.25), GOLD)
    grid.paint((grid.Z > 5.25) & (grid.Y > 3.5) & (abs(grid.X) < 3.75), GOLD_LIGHT)
    fill(grid, (-3.75, 1.5, 5.5), (3.75, 1.75, 6.25), GOLD_DARK)
    for x in (-2, 0, 2):
        fill(grid, (x - 0.75, 1.75, 6), (x + 0.75, 3.25, 6.25), GOLD_DARK)
        fill(grid, (x - 0.5, 2, 6), (x + 0.5, 3, 6.25), LIGHT, glow=True)
        fill(grid, (x - 0.12, 2, 6), (x + 0.13, 3, 6.25), GOLD_DARK)
    for x in (-3.5, 3):
        fill(grid, (x, 1.75, 5.5), (x + 0.5, 4.25, 6), GOLD)


def tongue() -> Shape:
    made = Shape()
    made.board((0.5, 0.5, 4.5), HULL_LIGHT, (0, 0, -2.05))
    for z in (-1.0, -2.2, -3.4):
        made.board((0.75, 0.75, 0.25), GOLD, (0, 0, z))
    made.board((1.5, 0.5, 0.75), GOLD_DARK, (0, 0, 0.05))
    return made


def wheel() -> Shape:
    return spoked(RADIUS, (GOLD, GOLD_LIGHT), HULL_LIGHT, RED, spokes=8, tire=HULL_DARK, band=0.6)


CART = Cart(
    5,
    "Beast Barge",
    body,
    tongue,
    lambda: straight_grip(HULL_LIGHT, GOLD, GOLD_LIGHT),
    {"Wheel": wheel},
    tuple(Wheel("Wheel", (side * 4.2, RADIUS, z), RADIUS) for z in (-3.1, 0.1, 3.3) for side in (-1, 1)),
    wounds(Cage(6.25, 1.7, 3.5, 3.25, 3.8, 4.1, 4.75, HULL_LIGHT, DECK_LIGHT)),
)
