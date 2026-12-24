"""Swamp: the marsh that watches. A crocodile asleep on the shore, a snake's bones and mushrooms that glow."""

from __future__ import annotations

import math
from contextlib import contextmanager
from functools import lru_cache, partial
from typing import Iterator

import numpy as np

from .. import stage
from ..piece import Box, Piece
from ..voxels import Grid
from .colors import BONE, BONE_DARK, DARK, IRON, IVORY, MOSS_DEEP, STONE
from .land import waves

GROUND = ("#6f8c47", "#637f3c", "#7c9a52")
TRACK = ("#a08a62", "#93805a")
WATER, SHORE = ("#40ecd2", "#74fbe8"), "#54603a"
EARTH = ("#5e4a3a", "#54412f", "#6b5543", "#4a3a2c")
TURF = ("#4f6f42", "#5b7d4a")
PONDS = ((-64, -88, 26, 18), (62, -140, 24, 20), (-62, -206, 25, 18), (56, -318, 22, 17), (-62, -350, 24, 20))
SOAKED, SOAKED_DARK, HANGING = "#77675b", "#5f5148", "#7f9a4e"
MUD, MUD_LIGHT, BUBBLE = "#5b3a20", "#6f4a2b", "#a97d55"  # nothing else in the stage has these browns
TEAL = "#59ffd2"
BONE_OLD = "#94815c"  # between two bones


@contextmanager
def _measured(grid: Grid, x: np.ndarray, y: np.ndarray, z: np.ndarray) -> Iterator[None]:
    """Model in `grid` with other coordinates, to make a thing bigger, turned or in larger steps."""
    axes = grid.X, grid.Y, grid.Z
    grid.X, grid.Y, grid.Z = x, y, z
    yield
    grid.X, grid.Y, grid.Z = axes


def _steps_of(axis: np.ndarray, step: int) -> np.ndarray:
    """The middles of blocks of `step` cubes: a round shape seen from far needs no more."""
    return (np.floor(axis / step) + 0.5) * step


def ground(near: float, far: float) -> Grid:
    return stage.floor(near, far, GROUND, TRACK, WATER, PONDS, bank=SHORE)


def is_dry(x: float, z: float) -> bool:
    """Whether a clump may grow at a point: it is not in a pond."""
    return all(((x - a) / (wide + 4)) ** 2 + ((z - b) / (long + 4)) ** 2 > 1 for a, b, wide, long in PONDS)


def _steps(away: np.ndarray, x: np.ndarray, z: np.ndarray) -> np.ndarray:
    """Terraces as high as a stratum, so that both share their edges."""
    return 4 * np.maximum(1, 1 + np.minimum(np.floor(away / 17), 6) + np.round(waves(x, z, 0.03, 3) * 0.4))


@lru_cache(maxsize=2)
def shore(east: bool) -> Grid:
    """The slope of one side; the crocodile lies on the east one."""
    return stage.side(east, 0, -stage.LONG, _steps, EARTH, TURF, band=4, tall=40)


# ---- the crocodile

SIZE = 1.4  # how much bigger than the numbers of `_crocodile` it is
CROCODILE_AT = (148, 6, -254)  # the middle of its body; its head is towards the plots
NECK = 30  # where the two pieces of it meet, in the numbers of `_crocodile`
SKIN, BACK, BELLY, PLATE = "#7fae6a", "#6b9a58", "#dbe3ae", "#3f7a5a"


def _crocodile(head: bool) -> Grid:
    """Half of it. It looks at +z and lies on the slope: only the side of the stage is modelled."""
    low, high = (40, 150) if head else (-150, 40)
    grid = Grid((-54, -4, low), (14, 50, high), seed=12)
    land = shore(True).full.sum(axis=1)
    east, _, south = CROCODILE_AT
    spots = np.clip((grid.Z[0, 0] + south + stage.LONG).astype(int), 0, stage.LONG - 1)
    rows = (grid.X[:, 0, 0] + east - stage.HALF).astype(int)
    sunk = grid.Y + CROCODILE_AT[1] < land[np.ix_(rows, spots)][:, None, :] - 1
    # x is along the body, towards the snout, in steps of some studs; z is across, to the path.
    with _measured(grid, _steps_of(grid.Z, 2 if head else 4) / SIZE, grid.Y / SIZE, -grid.X / SIZE):
        _body(grid)
        if head:
            _snout(grid)
        _plates(grid)
        moss = waves(grid.X, grid.Z, 0.16, 21) > 0.75
        grid.paint(grid.tops() & (grid.Y > 12) & moss, "#a4c45e")
    grid.cut(sunk)
    return grid


def _body(grid: Grid) -> None:
    """The trunk, the tail and the nape, with the two legs of this side."""
    grid.put(grid.ball((0, 8, 0), (48, 14, 21)), SKIN)
    grid.put(grid.curve([(-36, 9, 0), (-56, 8, 3), (-74, 6, 10), (-90, 4, 20), (-99, 3, 28)], 13, 2.5), SKIN)
    grid.put(grid.ball((48, 10, 0), (18, 11, 15)), SKIN)
    widest = int(np.argmin(abs(grid.Y[0, :, 0] - 8)))
    # No belly to be seen: it goes straight down into the slope.
    grid.put(grid.full[:, widest : widest + 1] & (grid.Y < 8), SKIN)
    grid.paint(grid.Y > 15, BACK)
    for at in (28, -26):
        grid.put(grid.ball((at, 5, 22), (13, 7, 9)), "#8cbb74")
        for toe in (-4, 0, 4):
            grid.put(grid.ball((at + 12, 1.5, 26 + toe), (3.4, 2.4, 1.8)), BONE_DARK)


def _plates(grid: Grid) -> None:
    """Plates from the tail to the nape: one row, and two on the back."""
    for at in range(-84, 44, 8):
        tall = 20 if at > -30 else 14 + (at + 30) * 0.12
        middle, wide = (0, 7) if at > -48 else ((abs(at) - 48) * 0.45, 0)
        for hand in (-1, 1) if wide else (1,):
            foot, tip = (at, tall - 3, middle + hand * wide), (at - 2, tall + 5, middle + hand * wide * 1.05)
            grid.put(grid.limb(foot, tip, 3, 0.8), PLATE)


def _snout(grid: Grid) -> None:
    """The long mouth with its teeth, the shut eyes and the nose."""
    x, y, z = grid.X, grid.Y, grid.Z
    wide = 9.5 - 0.09 * (x - 54) + 1.6 * (x > 92)
    snout = (abs(z) < wide) & (x > 50) & (x < 102) & (y < 11 - 0.05 * (x - 54)) & (y > -1)
    grid.put(snout, SKIN)
    grid.paint(snout & (y < 3.6), BELLY)
    grid.paint(snout & (y > 3.6) & (y < 5), "#2f4636")
    for at in range(58, 100, 5):
        side = 9.5 - 0.09 * (at - 54) + 1.6 * (at > 92)
        grid.put((abs(x - at) < 1.1) & (abs(z - side - 0.3) < 0.8) & (y > 2) & (y < 5), BONE)
    for hand in (-1, 1):
        grid.put(grid.ball((56, 20, hand * 8), (6.4, 5.4, 4.6)), "#8cbb74")
        grid.put(grid.ball((97, 9, hand * 4), (3, 3, 2.6)), SKIN)
        grid.paint(grid.ball((99, 10.6, hand * 4), (1.6, 1.5, 1.4)), DARK)
    shut = (abs(y - 19.6 + 0.05 * (x - 56) ** 2) < 0.75) & (abs(x - 56) < 5) & (z > 8)
    grid.paint(shut, DARK)


# ---- the snake

WIDER, TALLER, LONGER = 1.4, 1.25, 1.2  # than the numbers of `skull`, so that a cart goes through its mouth


def skull() -> Grid:
    """The skull of the snake with its mouth open over the path, and its first vertebrae. It looks at +z."""
    grid = Grid((-31, 0, -62), (31, 50, 42), seed=15)
    with _measured(grid, grid.X / WIDER, grid.Y / TALLER, _steps_of(grid.Z, 2) / LONGER):
        _head(grid)
        _neck(grid)
        for hand in (-1, 1):
            _jaw(grid, hand)
    return grid


def _head(grid: Grid) -> None:
    """All of the skull that is over the heads of the players."""
    x, y, z = grid.X, grid.Y, grid.Z
    ahead, back = np.maximum(z, 0), np.clip((-_steps_of(z * LONGER, 4) / LONGER - 4) / 23, 0, 1)
    # `back` goes from 0 to 1, where the neck begins.
    wide = (18 - 0.16 * ahead) * np.sqrt(1 - 0.9 * back**2)
    top = 32 - 0.12 * ahead - 0.14 * np.maximum(z - 12, 0) - 5 * back**2 - (0.016 + 0.03 * back) * x**2
    low = 18 + 0.08 * ahead + 2.5 * back**2
    grid.put((abs(x) < wide) & (z > -28) & (z < 30) & (y > low) & (y < top), BONE)
    grid.paint(y < low + 2.4, BONE_DARK)
    seams = (abs(x) < 0.8) & (z < 8) | (abs(z + 5 + 0.03 * x**2) < 0.9) | (abs(z + 17 - 0.05 * x**2) < 0.9)
    grid.paint(seams & (y > low + 3), BONE_DARK)
    grid.paint(grid.tops() & (y > 21) & (z < 12) & (waves(x, z, 0.22, 4) > 0.15), MOSS_DEEP)
    for hand in (-1, 1):
        grid.paint(grid.ball((hand * 14, 26, 1), (6, 3.8, 5)), DARK)
        grid.paint(grid.ball((hand * 4, 25, 28), (1.8, 2, 4)), DARK)
        grid.put(grid.ball((hand * 11, 31.6, 12), (5.6, 5, 5)), BONE)
        grid.put(grid.ball((hand * 11, 32, 16), (4.8, 4.2, 2.6)), DARK)
        eye = grid.ball((hand * 11, 32, 18), (3.2, 2.7, 1.8))
        grid.put(eye & (abs(x - hand * 11) > 0.6), "#46f0ff", glow=True)
        grid.put(eye & (abs(x - hand * 11) <= 0.6), DARK)
        grid.put(grid.curve([(hand * 10, 28, -10), (hand * 14, 33, -20)], 2.4, 0.8), BONE_DARK)


def _neck(grid: Grid) -> None:
    """Five vertebrae with short ribs, high over the path; they bend to the side where the backbone goes on."""
    grid.paint((grid.Z < -25) & (grid.Y > 15), BONE_OLD)
    before = (0, 23.6, -27)
    for index in range(5):
        x, y, z = spot = (-0.75 * index**2, 23.6 - 0.2 * index**2, -31 - 4.8 * index)
        grid.put(grid.limb(before, spot, 2.4, 2.4), BONE_OLD)
        grid.put(grid.ball(spot, (3.8, 3.8, 1.6)), BONE)
        grid.put(grid.limb((x, y + 3, z), (x, y + 6.5 - index * 0.4, z), 1.2, 1), BONE_DARK)
        for hand in (-1, 1):
            grid.put(grid.limb((x + hand * 3, y - 1, z), (x + hand * 6.5, y - 5, z), 1.2, 1), BONE_DARK)
        before = spot


def _jaw(grid: Grid, hand: int) -> None:
    """The jaw of one side on the ground, its teeth and the long fang."""
    spots = ((13, 23, -8), (16.4, 18, -18), (17.6, 9, -20), (17, 1.4, -12), (16, 1, 10), (13.8, 1, 27))
    jaw = [(hand * a, b, c) for a, b, c in spots]
    grid.put(grid.curve(jaw, 3, 2), BONE_DARK)
    for z in (-10, -2, 6, 14):
        side = hand * (14.6 - 0.1 * z)
        grid.put(grid.limb((side, 19, z), (side, 13, z + 1), 1.5, 0.5), BONE)
    for z in (-4, 4, 12, 20):
        side = hand * (16.4 - 0.06 * z)
        grid.put(grid.limb((side, 2, z), (side, 6, z), 1.2, 0.5), BONE)
    grid.put(grid.curve([(hand * 10.8, 19, 25), (hand * 11, 11, 29), (hand * 10.4, 3, 27)], 2.6, 0.8), IVORY)


ARCH_WIDE, ARCH_HIGH = 31, 17


def arch() -> Grid:
    """A loop of the snake's backbone out of the ground. Below 7 it is one stud thick, to hide no beast."""
    grid = Grid((-20, 0, -4), (20, 25, 5), seed=16)
    count = 23
    for index in range(count):
        turn = math.pi * index / (count - 1)
        x, y = -ARCH_WIDE / 2 * math.cos(turn), ARCH_HIGH * math.sin(turn) - 0.5
        if index % 2:
            grid.put(grid.ball((x, y, 0.5), (1.6, 1.7, 1.9)), BONE_DARK)
            continue
        grid.put(grid.ball((x, y, 0.5), (2, 2.8, 2.8)), BONE)
        if index % 4 == 2 and y > 5:
            tip = (x - 2.5 * math.cos(turn), y + 5, 0.5)
            grid.put(grid.limb((x, y, 0.5), tip, 1.1, 0.7), BONE_DARK)
    grid.cut((grid.Y > 1) & (grid.Y < 7) & (abs(grid.Z - 0.5) > 0.6))
    return grid


def spine() -> Grid:
    """The thick of the same backbone along the wall, three loops lower and lower, and the tip of the tail."""
    grid = Grid((-9, 0, -42), (9, 25, 42), seed=17)
    points = [
        (3 * math.sin(z * 0.09), (19 - 0.1 * (z + 38)) * abs(math.sin((z + 38) / 76 * math.pi * 3)) - 1, z)
        for z in np.arange(-38, 39, 1.8)
    ]
    for index, (x, y, z) in enumerate(points):
        thick = 1 - index / len(points) * 0.3
        if index % 2:
            grid.put(grid.ball((x, y, z), (2.4 * thick, 2.4 * thick, 2)), BONE_DARK)
            continue
        grid.put(grid.ball((x, y, z), (3.6 * thick, 3.6 * thick, 2.2)), BONE)
        if index % 4 == 0 and y > 6:
            grid.put(grid.limb((x, y, z), (x, y + 7 * thick, z), 1.2, 0.8), BONE_DARK)
            for hand in (-1, 1):
                grid.put(grid.limb((x, y, z), (x + hand * 6, y - 5, z), 1.3, 0.9), BONE)
    return grid


# ---- what grows

def mushroom(high: int, wide: int, cap: str, rim: str, dot: str) -> Grid:
    """A giant mushroom with a flat cream underside and dots that glow."""
    side = wide + 2
    grid = Grid((-side, -2, -side), (side, high + wide, side))
    grid.put(grid.box((0, 0), -2, (4, high + 2, 4)), "#e4dbc2")
    grid.put(grid.limb((0, -2, 0), (0, high * 0.35, 0), 3, 3) & (grid.Y < high * 0.35), "#e4dbc2")
    with _measured(grid, grid.X, _steps_of(grid.Y - high, 2) + high, grid.Z):
        dome = grid.ball((0, high, 0), (wide, wide * 0.72, wide))
    dome = dome & (grid.Y > high - 1)
    grid.put(dome, cap)
    grid.paint(dome & (grid.Y > high + wide * 0.34), rim)
    dots = wide - 2
    for index in range(dots):
        turn, away = index * 2.4, wide * (0.2 + 0.7 * index / dots)
        spot = grid.box((round(away * math.cos(turn)), round(away * math.sin(turn))), high, (2, wide, 2))
        grid.put(dome & spot, dot, glow=True)
    grid.put(dome & (grid.Y < high), "#efe6cf")
    return grid


def dead_tree(seed: int) -> Grid:
    """A drowned tree with moss on its boughs and vines that hang from them."""
    rng = np.random.default_rng(seed)
    grid = Grid((-14, -2, -14), (14, 27, 14), seed=seed)
    grid.put(grid.box((0, 0), -2, (4, 17, 4)), SOAKED)
    for k in range(4):
        a = k * 1.57 + seed + 0.4
        grid.put(grid.limb((0, 1, 0), (4.6 * math.cos(a), -1, 4.6 * math.sin(a)), 1.6, 1), SOAKED)
    for k in range(4):
        a = k * 1.6 + seed
        x, y, z = 9 * math.cos(a), round(17 + rng.uniform(0, 6)), 9 * math.sin(a)
        with _measured(grid, *(_steps_of(axis, 2) for axis in (grid.X, grid.Y, grid.Z))):
            grid.put(grid.limb((0, 11 + k, 0), (x, y, z), 1.9, 1.75), SOAKED)
        for wide, up in ((4.4, 0), (2.8, 1)):
            grid.put(((grid.X - x) ** 2 + (grid.Z - z) ** 2 < wide**2) & (abs(grid.Y - y - up - 0.5) < 0.6), "#6f9048")
        for a, b in ((2.5, 1.5), (-2.5, 0.5)):
            long = round(rng.uniform(4, 8))
            grid.put(grid.box((math.floor(x + a) + 0.5, math.floor(z + b) + 0.5), y - long, (1, long, 1)), HANGING)
    return grid


def swamp_oak() -> Grid:
    """A dark round tree with vines, for the slopes: its leaves are in blocks of two studs."""
    grid = Grid((-12, -2, -12), (12, 28, 12), seed=3)
    grid.put(grid.box((0, 0), -2, (4, 16, 4)), SOAKED_DARK)
    with _measured(grid, *(_steps_of(axis, 2) for axis in (grid.X, grid.Y, grid.Z))):
        for (x, y, z), r in (((0, 18, 0), 8), ((-6, 14, 3), 5.4), ((5, 15, 5), 5.4), ((4, 16, -6), 5)):
            ball = grid.ball((x, y, z), (r, r * 0.8, r))
            grid.put(ball, "#56753c")
        grid.paint((grid.Y < 13) & (abs(grid.X) + abs(grid.Z) > 4), "#445f31")
        grid.paint(grid.Y > 19, "#6f9048")
    for x, z, y in ((-9.5, 2.5, 6), (-6.5, 6.5, 5), (6.5, 8.5, 7), (8.5, 3.5, 5), (2.5, -9.5, 7), (6.5, -8.5, 6)):
        grid.put(grid.box((x, z), y, (1, 8, 1)), HANGING)
    return grid


def log() -> Grid:
    """A hollow trunk on the ground with moss and shelf mushrooms."""
    grid = Grid((-10, 0, -4), (10, 9, 4))
    round_ = (grid.Y - 2) ** 2 + grid.Z**2
    grid.put((round_ < 9.5) & (abs(grid.X) < 9), SOAKED_DARK)
    grid.cut((round_ < 4) & (abs(grid.X) > 6))
    grid.paint(abs(abs(grid.X) - 8.5) < 0.6, SOAKED)
    grid.paint(grid.tops() & (grid.Y > 3) & (waves(grid.X, grid.Z, 0.3, 2) > -0.5), "#6f9048")
    grid.put(grid.limb((3, 4, 0), (5, 8, 0), 1.2, 0.8), SOAKED_DARK)
    for x in (-4, 0):
        grid.put(grid.box((x, 3), 2, (3, 1, 2)), TEAL, glow=True)
    return grid


# ---- the small things, in clumps of half cubes

# Where each stands in its clump, how high it is and how wide its cap.
GROUP = (
    (0, 0, 3, 3), (2.5, 2, 1.5, 2), (-2, 2, 2, 2), (-3.5, -3, 2.5, 3), (3, -3.5, 1, 1), (0.5, 4.5, 1, 1),
    (-0.5, -4, 1.5, 1),
)


def small_mushrooms(color: str, light: str, turn: int) -> Grid:
    """Seven that glow. A cap is a cross with arms one stud wide, thin enough to hide nobody."""
    grid = Grid((-6, 0, -6), (6, 5, 6), cell=0.5)
    for x, z, high, wide in GROUP:
        x, z = (x, z) if turn == 0 else (-z, x)
        grid.put(grid.box((x, z), 0, (0.5, high, 0.5)), "#e4dbc2")
        shade = light if wide < 3 else color
        for a, b in ((wide, 1), (1, wide)):
            grid.put(grid.box((x, z), high, (a, 1, b)), shade, glow=True)
        if wide > 1:
            grid.put(grid.box((x, z), high + 1, (1, 0.5, 1)), shade, glow=True)
    return grid


def tufts() -> Grid:
    grid = Grid((-6, 0, -6), (6, 4, 6), cell=0.5)
    blades = ((-0.5, 0, 1.5, "#4c6b35"), (0, 0.5, 2.5, HANGING), (0.5, 0, 2, "#5d7d3e"))
    for x, z, count in ((0, 0, 3), (4, 1.5, 2), (-3.5, 3, 2), (-4, -3, 2), (2, -4, 2), (1.5, 4.5, 2)):
        for a, b, high, color in blades[-count:]:
            grid.put(grid.box((x + a, z + b), 0, (0.5, high, 0.5)), color)
    return grid


def reeds() -> Grid:
    grid = Grid((-6, 0, -4), (6, 7, 4), cell=0.5)
    for x, z, high in ((-4, 0, 5), (-2, 1, 6.5), (-0.5, -1.5, 4), (1.5, 0.5, 6), (3.5, -0.5, 5)):
        grid.put(grid.box((x, z), 0, (0.5, high - 2, 0.5)), "#96a650")
        grid.put(grid.box((x, z), high - 2, (1, 1.5, 1)), "#80522f")
    return grid


def lilies() -> Grid:
    """Three round leaves on the water, two of them in flower."""
    grid = Grid((-7, 0, -6), (7, 2, 6), cell=0.5)
    for x, z, r, bloom in ((-3, -2, 2.8, True), (3, -2.5, 2.2, False), (2, 2.8, 2.8, True)):
        east, south = grid.X - x, grid.Z - z
        leaf = (east**2 + south**2 < r * r) & ~((east > 0) & (abs(south) < east * 0.35))
        grid.put(leaf & (grid.Y < 0.5), "#7ecb59")
        if bloom:
            grid.put(grid.box((x - 0.5, z), 0.5, (1.5, 0.5, 1.5)), "#ff9fcf")
            grid.put(grid.box((x - 0.5, z), 1, (0.5, 0.5, 0.5)), "#ffe45e")
    return grid


def lantern() -> Grid:
    """A bent branch that holds a teal lamp out towards +x."""
    grid = Grid((-3, 0, -3), (7, 16, 3))
    grid.put(grid.box((0, 0), 0, (4, 1, 4)), STONE)
    for x, y, high in ((-0.5, 1, 6), (-1.5, 4, 5), (-0.5, 7, 6), (0.5, 11, 3)):
        grid.put(grid.box((x, 0.5), y, (1, high, 1)), SOAKED)
    grid.put(grid.box((2.5, 0.5), 13, (5, 1, 1)), SOAKED)
    grid.put(grid.box((4.5, 0.5), 11, (1, 2, 1)), IRON)
    grid.put(grid.box((4.5, 0.5), 10, (5, 1, 5)), IRON)
    grid.put(grid.box((4.5, 0.5), 8, (3, 2, 3)), TEAL, glow=True)
    grid.put(grid.box((4.5, 0.5), 7, (5, 1, 5)), IRON)
    return grid


MUD_TONES = (MUD, MUD_LIGHT, BUBBLE, "#d9b48c")


def mud(tones: tuple[str, str, str, str] = MUD_TONES) -> Grid:
    """A pool of mud of 30 x 14 with half-sunk bubbles. Its flat part is y = 0: put it a little over the ground."""
    dark, light, bubble, shine = tones
    grid = Grid((-15, -0.5, -7), (15, 1, 7), cell=0.5)
    x, z = grid.X, grid.Z
    grid.put(((x / 15) ** 2 + (z / 7) ** 2 < 1.02) & (grid.Y < 0), dark)
    grid.paint(((x - 3) / 9) ** 2 + ((z - 1) / 3.6) ** 2 < 1, light)
    for a, b, r in ((-7, 0.5, 2.3), (1.5, -2.5, 1.7), (7.5, 1.5, 2.6), (-1, 3.2, 1.3)):
        away = (x - a) ** 2 + (z - b) ** 2
        grid.paint(away < (r + 1) ** 2, dark)  # the ring it has opened round itself
        grid.put((away < r**2) & (grid.Y > 0) & (grid.Y < 0.5), bubble)
        grid.put((away < (r * 0.68) ** 2) & (grid.Y > 0.5), bubble)
        grid.paint(((x - a + r * 0.3) ** 2 + (z - b - r * 0.3) ** 2 < 0.3) & (grid.Y > 0.5), shine)
    return grid


def _trunk(wide: float, high: float = 14) -> tuple[Box, ...]:
    return (Box((0, high / 2, 0), (wide, high, wide)),)


# The jaws on the ground, where they rise at the back, and the fangs. Each fang is solid up to its jaw: the
# stud and a half between the two looks like a way out of the mouth and nobody fits in it.
SKULL_SOLIDS = tuple(
    Box((hand * x, high / 2, z), (wide, high, long))
    for hand in (-1, 1)
    for x, z, wide, long, high in ((22, 7, 8, 56, 4), (24.5, -18.5, 7, 9, 20), (16, 33, 5, 4, 14))
)

PIECES = (
    Piece("SwampFloorNear", "giant", "base", partial(ground, 0, -200), buried=-1),
    Piece("SwampFloorFar", "giant", "base", partial(ground, -200, -400), buried=-1),
    Piece("SwampSideWest", "giant", "slope", partial(shore, False)),
    Piece("SwampSideEast", "giant", "slope", partial(shore, True)),
    Piece("CrocodileHead", "giant", "slope", partial(_crocodile, True), buried=None),
    Piece("CrocodileBody", "giant", "slope", partial(_crocodile, False), buried=None),
    Piece("SnakeSkull", "giant", "center", skull, SKULL_SOLIDS, passage=Box((0, 6, -10), (20, 12, 104)), quiet=True),
    Piece("SnakeSpine", "medium", "margin", spine),
    Piece("SnakeArch", "small", "center", arch),
    *(
        Piece(
            f"GiantMushroom{name}",
            "medium",
            "margin",
            partial(mushroom, high, *look),
            _trunk(5, high - 3),
            buried=-2,
        )
        for name, high, *look in (
            ("Teal", 18, 9, "#1fae9a", "#35c4ae", "#b6fff0"),
            ("Violet", 24, 11, "#7d49c4", "#965fdc", "#ecc8ff"),
            ("Pink", 11, 6, "#d94f8a", "#ea72a4", "#ffd0e4"),
        )
    ),
    Piece("DeadTreeA", "medium", "margin", partial(dead_tree, 0), _trunk(5), buried=-2),
    Piece("DeadTreeB", "medium", "margin", partial(dead_tree, 1), _trunk(5), buried=-2),
    Piece("SwampOak", "medium", "slope", swamp_oak, buried=-2),
    Piece("SwampLog", "small", "margin", log, solids=(Box((0, 2.5, 0), (18, 5, 6)),)),
    Piece("GlowMushroomsTeal", "small", "field", partial(small_mushrooms, "#1fcdbb", "#5ad4c4", 0), room=5),
    Piece("GlowMushroomsViolet", "small", "field", partial(small_mushrooms, "#8c4ad2", "#a66fdc", 1), room=5),
    Piece("SwampTufts", "small", "field", tufts, room=5),
    Piece("SwampReeds", "small", "field", reeds, room=5),
    Piece("LilyPads", "small", "field", lilies, room=7),
    Piece("SwampLantern", "small", "field", lantern, room=3),
    Piece("MudPool", "small", "field", mud, buried=-0.5, room=15),
)
