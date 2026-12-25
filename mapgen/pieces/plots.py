"""The pen after each rebirth, to stand instead of `Pen` (spec 007, P1).

Each look is a whole pen, with the same places kept clear as `pen.pen`, and what stands behind it on the
slope, cut in four from front to back: the game builds a pen again piece by piece. What is solid stays that of
`Pen`, and `PenTint`, the colour of the plot, goes over all of them as it does today.
"""

from __future__ import annotations

import math
from dataclasses import dataclass
from typing import Callable

import numpy as np

from ..piece import Piece
from ..voxels import Grid
from . import pen
from .colors import BONE, BONE_DARK, DARK, IRON, IVORY, LAMP, SAND, SAND_LIGHT, SHADE, STONE, STRAW, WHITE, WOOD_DARK

LOW, HIGH = (-24, -1, -8), (24, 38, 72)
HONEY, CLAY, TEAL = "#dba25a", "#96603c", "#35e0cf"
VIOLET, VIOLET_DARK, VIOLET_PALE = "#6d4fc0", "#43307c", "#c9b0ff"
GLOW_VIOLET, GLOW_AQUA = "#b06bff", "#5fe6ff"
GOLD, GOLD_DARK, GOLD_LIGHT, WINE, EMBER = "#f2b32e", "#b87a18", "#ffd76a", "#96281e", "#ff9a3c"


@dataclass(frozen=True)
class Look:
    """The colours of a pen: its rails, its posts and what tops them, its tusks with their rings, its edge."""

    rail: str
    post: str
    top: str
    tusk: str
    ring: str
    edge: str


def _pen(look: Look) -> Grid:
    """The floor, the fence, the stable, the tools and the gate, as in `pen.pen`, in the colours of `look`."""
    grid = Grid(LOW, HIGH, seed=1)
    x, y, z = grid.X, grid.Y, grid.Z
    floor = (abs(x) < 20) & (y < 0) & (z > 0) & (z < 50)
    grid.put(floor, SAND)
    grid.paint(floor & grid.speckle(0.1, 4), SAND_LIGHT)
    grid.paint(floor & (((x / 13.4) ** 6 + ((z - 37.5) / 9.4) ** 6) < 1), STRAW)
    grid.paint(floor & ((abs(x) > 18) | (z < 1)), look.edge)
    side = (abs(x) > 19) & (abs(x) < 20) & (z > 2) & (z < 49)
    back = (abs(x) < 20) & (z > 48) & (z < 49)
    for bottom in (1, 3):
        grid.put((side | back) & (y > bottom) & (y < bottom + 1), look.rail)
    posts = (side & (np.floor(z) % 6 == 1)) | (back & (np.floor(x + 20) % 6 == 0))
    grid.put(posts & (y > 0) & (y < 5), look.post)
    grid.put(posts & (y > 5) & (y < 7), look.top)
    pen._stable(grid)
    pen._tools(grid)
    for hand in (-1, 1):
        points = [(hand * a, b, c) for a, b, c in pen.TUSK]
        grid.put(grid.box((hand * 18.5, 0.5), 0, (3, 3, 3)), STONE)
        tusk = grid.curve(points, 1.7, 0.8)
        grid.put(tusk, look.tusk)
        for up in (4.5, 8.5):
            grid.paint(tusk & (abs(y - up) < 1), look.ring)
        grid.put(grid.box((hand * 7.5, 0.5), 15, (1, 2, 1)), IRON)
    grid.put(grid.box((0, 0.5), 10, (18, 5, 1)), WOOD_DARK)
    return grid


def _lamps(grid: Grid, light: str) -> None:
    """A lamp beside each end of the board: under it, they fill the view of who stands in the pen."""
    for hand in (-1, 1):
        grid.put(grid.box((hand * 10, 0), 14, (2, 1, 2)), IRON)
        grid.put(grid.box((hand * 10, 0), 12, (2, 2, 2)), light, glow=True)


def _posts(every: int = 12):
    """The middles of one post of every `every` studs, at both sides."""
    return [(hand * 19.5, z) for hand in (-1, 1) for z in np.arange(7.5, 46, every)]


def _slab(grid: Grid, points, r0: float, r1: float) -> np.ndarray:
    """A curve through `points` seen from the front, the same at every depth: a round one costs far more."""
    steps, mask = len(points) - 1, False
    for i, (a, b) in enumerate(zip(points, points[1:])):
        dx, dy = b[0] - a[0], b[1] - a[1]
        t = np.clip(((grid.X - a[0]) * dx + (grid.Y - a[1]) * dy) / (dx * dx + dy * dy), 0, 1)
        thick = r0 + (r1 - r0) * (i + t) / steps
        mask = mask | ((grid.X - a[0] - t * dx) ** 2 + (grid.Y - a[1] - t * dy) ** 2 < thick**2)
    return mask


def timber() -> Grid:
    grid = _pen(Look(HONEY, WOOD_DARK, BONE, BONE, HONEY, HONEY))
    grid.put((abs(grid.X) > 19) & (abs(grid.X) < 20) & (grid.Z > 2) & (grid.Z < 49) & (grid.Y > 5) & (grid.Y < 6), HONEY)
    for hand in (-1, 1):
        grid.put(grid.box((hand * 20, 50), 0, (2, 22, 2)), WOOD_DARK)
        grid.put(grid.box((hand * 20, 50), 0, (4, 2, 4)), HONEY)
        grid.put(grid.box((hand * 20, 50), 22, (4, 1, 4)), HONEY)
        grid.put(grid.box((hand * 20, 50), 23, (2, 2, 2)), BONE)
        horn = [(hand * 2.5, 18, 0.5), (hand * 6, 19, 0.5), (hand * 7.5, 22, 0.5), (hand * 6.5, 25, 0.5)]
        grid.put(grid.curve(horn, 1.6, 0.7), BONE)
    grid.put(grid.box((0, 50), 19, (40, 1, 1)), HONEY)
    grid.put(grid.box((0, 0.5), 15, (6, 6, 1)), WOOD_DARK)
    grid.put(grid.box((0, -0.5), 16, (4, 4, 1)), HONEY)
    _lamps(grid, LAMP)
    return grid


def pennants() -> Grid:
    """What takes the colour of the owner on the pen of new wood."""
    grid = Grid(LOW, HIGH, seed=2)
    for index, x in enumerate((-14, -7, 0, 7, 14)):
        long = 6 if index % 2 == 0 else 4
        grid.put(grid.box((x, 50), 19 - long, (4, long, 1)), WHITE)
        grid.put(grid.box((x, 50), 18 - long, (2, 1, 1)), SHADE)
    return grid


def bone() -> Grid:
    grid = _pen(Look(BONE, BONE_DARK, BONE, IVORY, BONE_DARK, BONE_DARK))
    for px, z in _posts():
        hand = math.copysign(1, px)
        rib = [(px, 5, 0), (hand * 21.5, 9, 0), (hand * 21, 13, 0), (hand * 18, 16, 0)]
        grid.put(_slab(grid, rib, 0.9, 0.6) & (abs(grid.Z - z) < 1), BONE)
    for reach, high, z in ((19, 29, 56), (16, 23, 63)):
        for hand in (-1, 1):
            rib = [(hand * reach, 0, 0), (hand * (reach + 1), high * 0.45, 0), (hand * reach * 0.7, high * 0.85, 0), (0, high, 0)]
            grid.put(_slab(grid, rib, 1.5, 1.5) & (abs(grid.Z - z) < 2), BONE)
        grid.put(grid.box((0, z), high - 1, (4, 4, 4)), BONE_DARK)
    # The skull of a mammoth over the gate, that looks at the plaza.
    grid.put(grid.box((0, 1.5), 17, (8, 6, 7)), BONE)
    grid.put(grid.box((0, 1.5), 23, (6, 2, 5)), BONE)
    grid.put(grid.box((0, 0.5), 15, (6, 3, 5)), BONE_DARK)
    grid.paint(grid.box((0, -2), 18, (2, 3, 1.5)), DARK)
    for hand in (-1, 1):
        grid.paint(grid.box((hand * 3, -1), 20, (2, 2, 3)), DARK)
        tusk = [(hand * 2.5, 17, -1), (hand * 4.5, 16, -5), (hand * 5, 18, -7), (hand * 4, 20.5, -7)]
        grid.put(grid.curve(tusk, 1.1, 0.7), IVORY)
    _lamps(grid, LAMP)
    return grid


def carved() -> Grid:
    grid = _pen(Look(BONE_DARK, BONE, CLAY, BONE, CLAY, CLAY))
    side = (abs(grid.X) > 19) & (abs(grid.X) < 20) & (grid.Z > 2) & (grid.Z < 49)
    grid.put(side & (grid.Y > 0) & (grid.Y < 4), BONE_DARK)
    grid.put(side & (grid.Y > 2) & (grid.Y < 3) & (np.floor(grid.Z) % 4 < 3), TEAL, glow=True)
    grid.put(side & (grid.Y > 4) & (grid.Y < 5), BONE)
    for px, z in _posts():
        grid.put(grid.box((px, z), 0, (2, 8, 2)), BONE)
        grid.put(grid.box((px, z), 8, (4, 3, 4)), BONE_DARK)
        grid.put(grid.box((px, z), 11, (2, 1, 2)), CLAY)
        grid.put((abs(grid.X - px) < 2) & (abs(grid.Z - z) < 1) & (abs(grid.Y - 9.5) < 0.6) & grid.full, TEAL, glow=True)
    # The shell over the gate: a coil in relief.
    x, up = grid.X, grid.Y - 21.5
    away, turn = np.hypot(x, up), np.arctan2(up, x)
    face = (grid.Z > 0) & (grid.Z < 2)
    grid.put(face & (away < 7), CLAY)
    coil = (away - turn / math.tau * 3) % 3
    grid.put((grid.Z > -1) & (grid.Z < 2) & (away < 7) & (coil > 1), BONE)
    grid.put(grid.box((0, 0.5), 15, (6, 1, 3)), CLAY)
    # The giant with three horns, that looks over the pen.
    frill = (((x / 14) ** 2 + ((grid.Y - 20) / 12.5) ** 2) < 1) & (grid.Z > 64) & (grid.Z < 67)
    grid.put(frill, BONE)
    for angle in np.linspace(0, math.pi, 7):
        px, py = 13.5 * math.cos(angle), 20 + 12 * math.sin(angle)
        grid.put(grid.box((px, 65.5), round(py) - 1, (4, 3, 4)), CLAY)
    grid.put(grid.box((0, 60), 4, (12, 14, 10)), BONE_DARK)
    grid.put(grid.box((0, 54), 4, (8, 7, 6)), BONE)
    grid.put(grid.limb((0, 11, 53), (0, 15, 51), 1.4, 0.7), CLAY)
    for hand in (-1, 1):
        grid.cut(grid.box((hand * 4, 55.5), 11, (3, 3, 1)))
        grid.put(grid.box((hand * 4, 56.5), 12, (2, 2, 1)), TEAL, glow=True)
        grid.put(grid.curve([(hand * 4, 17, 58), (hand * 6, 24, 55), (hand * 6.5, 31, 54)], 1.9, 0.8), CLAY)
    _lamps(grid, TEAL)
    return grid


def _needle(grid: Grid, foot: tuple[float, float], y: int, high: int, wide: int, lean: float, colors, glow=False) -> None:
    """A crystal of three steps that leans `lean` studs to its side."""
    marks = (0, 0.5, 0.82, 1)
    for index, color in enumerate(colors):
        size = max(wide - index * 2, 1)
        x = round(foot[0] + lean * index / 2) + (size % 2) / 2
        low, top = round(high * marks[index]), round(high * marks[index + 1])
        grid.put(grid.box((x, round(foot[1]) + (size % 2) / 2), y + low, (size, top - low, size)), color, glow=glow)


def crystal() -> Grid:
    grid = _pen(Look(VIOLET, VIOLET_DARK, VIOLET, BONE, VIOLET, VIOLET_DARK))
    for index, (px, z) in enumerate(_posts(6)):
        hand = math.copysign(1, px)
        grid.put(grid.box((px, z), 0, (2, 5, 2)), VIOLET_DARK)
        color = (GLOW_VIOLET, GLOW_AQUA)[index % 2]
        high = (6, 3)[index % 2]
        _needle(grid, (px - 0.5 * hand, z - 0.5), 5, high, 2, hand * 1.0, (color, color), glow=True)
    ice = (VIOLET_DARK, VIOLET, VIOLET_PALE)
    for foot, high, wide, lean in (((-13, 58), 32, 7, -2), ((-5, 61), 20, 5, 1), ((-19, 62), 17, 5, -2), ((13, 59), 25, 6, 2), ((19, 62), 14, 4, 1)):
        _needle(grid, foot, 0, high, wide, lean, ice)
    for foot, high, wide, lean, color in (((-8, 55), 15, 4, -1, GLOW_VIOLET), ((7, 56), 17, 4, 2, GLOW_AQUA), ((18, 56), 11, 3, 1, GLOW_VIOLET)):
        _needle(grid, foot, 0, high, wide, lean, (color,) * 3, glow=True)
    grid.put(grid.box((0, 0.5), 15, (12, 1, 4)), VIOLET_DARK)
    _needle(grid, (0, 0), 16, 12, 5, 0, ice)
    _needle(grid, (-4, 0), 16, 7, 3, -1, (GLOW_VIOLET,) * 2, glow=True)
    _needle(grid, (4, 0), 16, 8, 3, 1, (GLOW_AQUA,) * 2, glow=True)
    _lamps(grid, GLOW_VIOLET)
    return grid


def gold() -> Grid:
    grid = _pen(Look(GOLD, GOLD_DARK, GOLD, IVORY, GOLD, GOLD))
    x, y, z = grid.X, grid.Y, grid.Z
    for px, pz in _posts():
        grid.put(grid.box((px, pz), 0, (2, 7, 2)), GOLD_DARK)
        grid.put(grid.box((px, pz), 7, (4, 1, 4)), GOLD)
        grid.put(grid.box((px, pz), 8, (2, 2, 2)), EMBER, glow=True)
    # The wings: what hangs between the fingers first, then the bones over it.
    ax = abs(x)
    edge = np.interp(ax, (0, 4, 9, 13, 19, 21), (27, 25, 22, 25, 31, 24))
    hem = np.interp(ax, (0, 4, 9, 13, 17, 21), (27, 22, 19, 14, 9, 2)) + 1.5 * (np.floor(ax) % 5 == 0)
    grid.put((y < edge) & (y > hem) & (ax < 20) & (z > 56) & (z < 57), WINE)
    for hand in (-1, 1):
        finger = [(hand * 21, 0, 57), (hand * 22, 12, 57), (hand * 21, 22, 57), (hand * 18, 31, 57)]
        depth = abs(z - 57) < 2
        grid.put(_slab(grid, finger, 1.7, 1.5) & depth, GOLD)
        grid.put(_slab(grid, [(hand * 18, 31), (hand * 9, 22), (0, 27)], 1.6, 1.4) & depth, GOLD)
        grid.put(grid.box((hand * 18, 57), 29, (4, 4, 4)), GOLD_DARK)
        for tip in ((22, 36), (17, 37)):
            grid.put(grid.limb((hand * 18, 32, 57), (hand * tip[0], tip[1], 57), 0.9, 0.6), GOLD_LIGHT)
    grid.put(grid.box((0, 57), 25, (4, 5, 4)), GOLD_DARK)
    # The golden skull over the gate.
    grid.put(grid.box((0, 1), 15, (6, 6, 6)), GOLD)
    grid.put(grid.box((0, -3), 15, (4, 3, 4)), GOLD_DARK)
    for hand in (-1, 1):
        grid.put(grid.box((hand * 2, -2.5), 18, (2, 2, 1)), EMBER, glow=True)
        horn = [(hand * 3, 20, 1), (hand * 7, 21.5, 1), (hand * 9, 25, 1), (hand * 8, 29, 1)]
        grid.put(_slab(grid, horn, 1.5, 0.8) & (abs(z - 1) < 1), GOLD_LIGHT)
        grid.paint(grid.ball((hand * 8, 17, 0.5), (3, 2, 2)), GOLD)
    _lamps(grid, EMBER)
    return grid


# Where a pen is cut, from its gate to what stands behind it: past the skulls of the gate and before the masts,
# so that none of them is built in two halves.
CUTS = (("Gate", LOW[2], 5), ("Front", 5, 26), ("Back", 26, 48), ("Slope", 48, HIGH[2]))
LOOKS = {"PenTimber": timber, "PenBone": bone, "PenCarved": carved, "PenCrystal": crystal, "PenGold": gold}


def _cut(build: Callable[[], Grid], near: float, far: float) -> Callable[[], Grid]:
    def part() -> Grid:
        grid = build()
        grid.cut((grid.Z < near) | (grid.Z > far))
        return grid

    return part


PIECES = tuple(
    Piece(f"{look}{part}", "medium", "slope", _cut(build, near, far), buried=-1)
    for look, build in LOOKS.items()
    for part, near, far in CUTS
) + (Piece("PenTimberTint", "small", "slope", pennants, tint=True),)
