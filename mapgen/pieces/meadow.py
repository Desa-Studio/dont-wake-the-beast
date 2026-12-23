"""Meadow: the pasture of a giant that never woke. Its floor and its slopes are in stage coordinates."""

from __future__ import annotations

import math
from functools import partial

import numpy as np

from .. import stage
from ..piece import Box, Piece
from ..voxels import Grid
from .colors import BONE, BONE_DARK, DARK, GRASS, GRASS_DEEP, GRASS_LIGHT, IVORY, MOSS, SAND, SAND_LIGHT, WOOD_DARK, WOOD_DEEP
from .land import EARTH

# The paw full of water: its palm and its toes. And where the stream crosses.
PAW = ((-58, -300, 17, 12), (-70, -283, 5, 5), (-58, -279, 5, 5), (-46, -282, 5, 5))
STREAM = -205
SLOPE_FROM = -100  # the slopes of the base reach this far into the stage
SKULL = 1.25  # how much bigger than its numbers the skull of the mammoth is
HIDE, HIDE_LIGHT, HORN = "#8a6a4c", "#a5835f", "#e9d9b4"


def _floor(near: float, far: float) -> Grid:
    return stage.floor(
        near,
        far,
        (GRASS, "#78c044", GRASS_LIGHT),
        (SAND, SAND_LIGHT),
        ("#46b8e0", "#7fd8f0"),
        PAW,
        STREAM,
        "#d8bf88",
    )


def is_dry(x: float, z: float) -> bool:
    """Whether a clump of flowers around a point keeps out of the water."""
    stream = abs(z - STREAM - 9 * math.sin(x * 0.035) - 3 * math.sin(x * 0.1)) > 13
    return stream and all(((x - a) / (w + 6)) ** 2 + ((z - b) / (d + 6)) ** 2 > 1 for a, b, w, d in PAW)


def _steps(away, x, z):
    return np.maximum(5 + np.minimum(np.floor(away / 15), 6) * 5 + np.round(stage.waves(x, z, 0.03, 3)), 4)


def slope(east: bool) -> Grid:
    return stage.side(east, SLOPE_FROM, -stage.LONG, _steps, EARTH, (GRASS_DEEP, "#74bd4e"), tall=42)


def _flower(grid: Grid, x: float, z: float, color: str) -> None:
    grid.put(grid.box((x, z), 0, (0.5, 1.5, 0.5)), "#4b9a3a")
    grid.put(grid.box((x, z), 1.5, (1.5, 0.5, 0.5)), color)
    grid.put(grid.box((x, z), 1.5, (0.5, 0.5, 1.5)), color)
    grid.put(grid.box((x, z), 2, (0.5, 0.5, 0.5)), "#ffdf4a")


def _blades(grid: Grid, x: float, z: float, tall: float) -> None:
    grid.put(grid.box((x, z), 0, (0.5, tall, 0.5)), "#5fb23f")
    grid.put(grid.box((x + 0.6, z - 0.6), 0, (0.5, tall * 0.6, 0.5)), "#8edc5c")


def _spots(seed: int, count: int, reach: float, apart: float) -> list[tuple[float, float]]:
    rng, found = np.random.default_rng(seed), []
    while len(found) < count:
        x, z = np.clip(rng.normal(0, reach / 2, 2), -reach, reach)
        if all(math.hypot(x - a, z - b) > apart for a, b in found):
            found.append((round(x * 2) / 2, round(z * 2) / 2))
    return found


def flowers(color: str, seed: int) -> Grid:
    """A clump of eight flowers of one colour with some grass between them."""
    grid = Grid((-7, 0, -7), (7, 4, 7), cell=0.5)
    spots = _spots(seed, 12, 5.5, 1.8)
    for x, z in spots[:8]:
        _flower(grid, x, z, color)
    for index, (x, z) in enumerate(spots[8:]):
        _blades(grid, x, z, 1.5 + index % 2)
    return grid


def tufts(seed: int = 5) -> Grid:
    grid = Grid((-6, 0, -6), (6, 4, 6), cell=0.5)
    for index, (x, z) in enumerate(_spots(seed, 9, 4.5, 1.6)):
        _blades(grid, x, z, 1.5 + index % 3 * 0.5)
    return grid


def mushrooms() -> Grid:
    """Red caps with white dots, in two rounds."""
    grid = Grid((-5, 0, -5), (5, 4, 5), cell=0.5)
    for x, z, tall, wide in ((-2, -1, 1.5, 0.7), (0, -2, 1, 0.6), (2, 1.5, 1.5, 0.7), (0.5, 2.5, 0.5, 0.5), (-2.5, 2, 0.5, 0.5)):
        grid.put(grid.box((x, z), 0, (0.5, tall, 0.5)), "#e4dbc2")
        low = (abs(grid.X - x) < wide) & (abs(grid.Z - z) < wide) & (grid.Y > tall) & (grid.Y < tall + 0.5)
        grid.put(low, "#e5484d")
        grid.put(grid.box((x, z), tall + 0.5, (0.5, 0.5, 0.5)), "#e5484d")
        grid.paint(low & ((grid.X - x) * (grid.Z - z) > 0.1), "#fff4e0")
    return grid


def big_mushrooms() -> Grid:
    """Three red caps as tall as a player, for the margin."""
    grid = Grid((-7, 0, -6), (7, 9, 6), cell=0.5)
    for x, z, tall, wide in ((-1.5, 0, 3.5, 3.4), (3, 1.5, 2, 2.2), (1, -3, 1.5, 1.8)):
        grid.put(grid.limb((x, 0, z), (x, tall, z), wide * 0.32, wide * 0.24), "#f0e6d0")
        cap = grid.ball((x, tall, z), (wide, wide * 0.72, wide)) & (grid.Y > tall - 0.4)
        grid.put(cap, "#e5484d")
        for turn in range(5):
            a = turn * 1.26 + x
            dot = (x + math.cos(a) * wide * 0.6, tall + wide * 0.5, z + math.sin(a) * wide * 0.6)
            grid.paint(cap & grid.ball(dot, (wide * 0.2,) * 3), "#fff4e0")
        grid.paint(cap & grid.ball((x, tall + wide * 0.7, z), (wide * 0.24,) * 3), "#fff4e0")
    return grid


def cloud(balls: tuple) -> Grid:
    """A flat-bottomed cloud."""
    grid = Grid((-26, 0, -12), (26, 16, 12))
    for x, z, r in balls:
        grid.put(grid.ball((x, 2, z), (r * 1.5, r * 0.8, r)) & (grid.Y > 1), "#ffffff")
    return grid


def log() -> Grid:
    """A fallen trunk, hollow, with moss on it."""
    grid = Grid((-8, 0, -3), (8, 4, 3))
    far = (grid.Y - 1.5) ** 2 + (grid.Z - 0.5) ** 2
    ragged = 7.5 - (np.floor(grid.Y + grid.Z) % 3 == 0)
    grid.put((far < 4.6) & (abs(grid.X) < ragged), WOOD_DARK)
    grid.paint((far < 1.2) & (abs(grid.X) > 4), WOOD_DEEP)
    grid.cut((far < 0.6) & (abs(grid.X) > 5))
    grid.put(grid.limb((2, 2, 1), (4, 4.4, 2.6), 0.9, 0.6), WOOD_DARK)
    grid.paint(grid.tops() & (stage.waves(grid.X, grid.Z, 0.5, 4) > 0.1), MOSS)
    return grid


def rock(seed: int, balls: tuple) -> Grid:
    """Boulders grown together under a cap of moss."""
    grid = Grid((-10, 0, -9), (10, 12, 9), seed=seed)
    for index, (x, y, z, r) in enumerate(balls):
        grid.put(grid.ball((x, y, z), (r, r * 0.95, r * 0.85), 0.3, 0.6), "#9aa0a6" if index % 2 else "#878d95")
    grid.paint(grid.tops() & (grid.Y > 3) & (stage.waves(grid.X, grid.Z, 0.3, seed) > -0.4), MOSS)
    return grid


ROCKS = {
    "MossRockA": (1, ((0, 2, 0, 6.2), (5, 1, 2, 4), (-4.5, 1, -2, 4.4))),
    "MossRockB": (2, ((-2, 1.5, 0, 5.2), (4, 3, -1, 5), (1, 0.5, 4, 3.6))),
}


def ribs() -> Grid:
    """A pair of ribs of a mammoth that arch over the path, and the spine on top."""
    half, high = 21, 26
    grid = Grid((-28, 0, -7), (28, 36, 7), seed=20)
    for hand in (-1, 1):
        turns = np.linspace(0, math.pi / 2, 14)
        points = [(hand * half * math.cos(t) ** 0.75, -2 + (high + 2) * math.sin(t) ** 0.9, 0) for t in turns]
        grid.put(grid.curve(points, 2.4, 1.7), BONE)
        grid.paint(abs(grid.Y - 9.5) < 1, BONE_DARK)
    grid.put(grid.ball((0, high, 0), (5, 3.6, 4)), BONE)
    grid.put(grid.limb((0, high + 1, 0), (0, high + 5, 0), 2, 1), BONE_DARK)
    grid.paint(grid.tops() & (grid.Y > 14) & (np.sin(grid.X * 1.3) > 0.5), MOSS)
    return grid


def mammoth() -> Grid:
    """The skull of a mammoth: one big nose hole and long curled tusks. It looks at the plots."""
    grid = Grid((-34, 0, -28), (34, 48, 60), seed=14)
    studs = grid.X, grid.Y, grid.Z
    grid.X, grid.Y, grid.Z = (axis / SKULL for axis in studs)
    grid.put(grid.ball((0, 17, 0), (13, 15, 12), 0.12, 0.2), BONE)
    grid.put(grid.ball((0, 25, -2), (10, 9, 9)), BONE)
    grid.put(grid.ball((0, 7, 6), (9, 9, 8)), BONE)
    grid.paint(grid.ball((0, 19, 11), (4.6, 4, 5)), DARK)
    grid.cut(grid.ball((0, 19, 14), (4, 3.4, 4)))
    for hand in (-1, 1):
        grid.paint(grid.ball((hand * 10, 14, 7), (3.2, 3.6, 4)), DARK)
        tusk = ((6, 7, 10), (12, 3, 18), (18, 2, 27), (20, 6, 36), (16, 14, 42), (10, 20, 41))
        grid.put(grid.curve([(hand * x, y, z) for x, y, z in tusk], 3.6, 0.8), IVORY)
        grid.put(grid.ball((hand * 6.4, 6.6, 11), (4.4, 4.4, 4)), BONE_DARK)
    # Its back, which is what whoever goes home sees: a ridge, the hole of the nape and the neck bones.
    grid.paint(grid.ball((0, 26, -10), (1.6, 9, 4)), BONE_DARK)
    grid.paint(abs(grid.Y - 17 - abs(grid.X) * 0.25) < 0.8, BONE_DARK)
    grid.paint(grid.ball((0, 11, -12), (3.6, 3, 5)), DARK)
    grid.put(grid.limb((0, 9, -8), (0, 1, -20), 2.2, 1.6), BONE_DARK)
    for step, (y, z) in enumerate(((7, -11), (4, -15), (1.5, -19))):
        grid.put(grid.ball((0, y, z), (4.4 - step * 0.5, 3.4 - step * 0.4, 2)), BONE)
        grid.put(grid.limb((0, y + 2, z), (0, y + 5 - step, z - 1), 1.3, 0.8), BONE_DARK)
    crown = grid.tops() & (grid.Y > 14) & (grid.Z < 13)
    grid.paint(crown & (stage.waves(grid.X, grid.Z, 0.2, 6) > 0.2), MOSS)
    grid.X, grid.Y, grid.Z = studs
    return grid


BULL_AT = (-166, 3, -232)  # where it sleeps, its face to the stage


def bull() -> Grid:
    """A horned bull asleep, part of the hill: its face to +x. What the hill covers is cut away."""
    grid = Grid((-66, -3, -52), (72, 66, 52), seed=5)
    grid.put(grid.ball((-12, 10, -4), (50, 44, 42), 0.12, 0.13), HIDE)
    grid.put(grid.ball((-34, 6, 16), (28, 27, 30), 0.1, 0.15), HIDE)
    grid.put(grid.ball((24, 10, 6), (22, 20, 20), 0.08, 0.2), HIDE)
    grid.put(grid.ball((46, 9, 10), (20, 14, 16), 0.06, 0.25), HIDE_LIGHT)
    grid.put(grid.ball((58, 6, 10), (11, 9, 12)), "#b8956f")
    for z in (-12, 32):
        grid.put(grid.ball((40, 6, z), (22, 7, 8)), HIDE)
        for toe in (-4, 0, 4):
            grid.put(grid.ball((62, 5.5, z + toe), (4, 4, 2.3)), HORN)
    for hand in (-1, 1):
        grid.paint(grid.ball((53, 14, 10 + hand * 11), (7, 1.6, 4)), DARK)
        grid.paint(grid.ball((67, 8.5, 10 + hand * 4), (2.4, 1.8, 1.6)), DARK)
        horn = [(35 - 4 * q, 21 + 21 * q, 10 + hand * (12 + 10 * math.sin(q * 2.3))) for q in np.linspace(0, 1, 9)]
        grid.put(grid.curve(horn, 4.6, 1.1), BONE)
        grid.put(grid.ball((29, 23, 10 + hand * 15), (4, 7, 3.4)), HIDE_LIGHT)
    for index in range(8):
        x, y = 18 - 9.5 * index, 51 - abs(index - 3.2) ** 2 * 1.7
        grid.put(grid.limb((x, y - 10, -3), (x - 3, y + 7 - abs(index - 3), -3), 4.2, 1), BONE)
    grass = grid.tops() & (grid.Y > 20) & (grid.X < 30)
    bones = np.isin(grid.color, [grid.palette.index(BONE)])
    grid.paint(grass & ~bones, GRASS)
    _sink(grid)
    return grid


def _sink(grid: Grid) -> None:
    """Cut what the hill hides, a cube inside it, and the half that nobody sees."""
    x, z = grid.X[:, 0, :] + BULL_AT[0], grid.Z[:, 0, :] + BULL_AT[2]
    away = np.maximum(-stage.HALF - x + np.round(stage.waves(x, z, 0.12, 9)) * 1.5, 0.5)
    ground = _steps(away, x, z)[:, None, :] - BULL_AT[1]
    grid.cut(grid.Y < ground - 1)
    grid.cut(grid.X < -40)


def _legs(half: float, wide: float) -> tuple[Box, ...]:
    return tuple(Box((hand * half, 5, 0), (wide, 10, 4)) for hand in (-1, 1))


# Its head and, on each side, a tusk that goes out and forward.
SKULL_FEET = (
    Box((0, 8, 5), (22, 16, 20)),
    *(Box((hand * x, 3, z), (wide, 6, 10)) for hand in (-1, 1) for x, z, wide in ((17, 26, 13), (21, 36, 9))),
)
COLORS = {"Yellow": "#ffe45e", "White": "#ffffff", "Pink": "#ff86b4", "Violet": "#c58bff"}
PIECES = (
    Piece("MeadowFloorNear", "giant", "base", partial(_floor, 0, -200), buried=0),
    Piece("MeadowFloorFar", "giant", "base", partial(_floor, -200, -400), buried=0),
    Piece("MeadowSideWest", "giant", "slope", partial(slope, False)),
    Piece("MeadowSideEast", "giant", "slope", partial(slope, True)),
    Piece("Bull", "giant", "slope", bull),
    Piece("MammothRibs", "medium", "center", ribs, _legs(20.5, 5), Box((0, 8, 0), (32, 16, 8)), quiet=True),
    Piece("MammothSkull", "giant", "margin", mammoth, SKULL_FEET, quiet=True),
    *(
        Piece(f"Flowers{name}", "small", "field", partial(flowers, color, 40 + i), room=6)
        for i, (name, color) in enumerate(COLORS.items())
    ),
    Piece("GrassTufts", "small", "field", tufts, room=5),
    Piece("RedMushrooms", "small", "field", mushrooms, room=4),
    Piece("BigMushrooms", "medium", "margin", big_mushrooms, (Box((-1.5, 2, 0), (2, 4, 2)),)),
    Piece("CloudA", "medium", "slope", partial(cloud, ((-9, 0, 8), (4, 1, 10), (14, -1, 6)))),
    Piece("CloudB", "medium", "slope", partial(cloud, ((-5, 0, 9), (8, 0, 6)))),
    Piece("MossLog", "small", "margin", log, (Box((0, 1.5, 0.5), (15, 3, 4)),)),
    *(
        Piece(name, "medium", "margin", partial(rock, seed, balls), (Box((0, 3, 0), (12, 6, 9)),))
        for name, (seed, balls) in ROCKS.items()
    ),
)
