"""Frost: ice and snow, a polar bear asleep in its den and the bones of a whale. The design is D38."""

from __future__ import annotations

import math
from functools import partial
from typing import Sequence

import numpy as np

from ..piece import Box, Piece
from ..stage import HALF, floor, side, way
from ..voxels import Grid
from .colors import BONE, BONE_DARK, IRON, WOOD_DARK
from .gates import BLOCK, HIGH, LOW, WAY, _arc, _lamps
from .land import waves

SNOW, SNOW_SOFT, SNOW_BLUE = "#f2f8ff", "#e1eefb", "#cfe2f6"
PATH, PATH_WORN, PATH_EDGE = "#d9d3cc", "#c9c2bb", "#b5ada6"  # the snow that has been trodden
ICE_PALE, ICE, ICE_MID, ICE_DEEP = "#d9f3fc", "#bfe6f7", "#8fd0ee", "#5fb0dc"
DEEP, NAVY = "#3f7fb0", "#2b4a72"
VIOLET, VIOLET_PALE, MAGENTA = "#8a7bd8", "#c3b8ff", "#d6459a"
BERRY = "#2f56e8"
PINE, PINE_LIGHT, LEAF = "#2c6670", "#3f8587", "#3f7f86"
GLOW, WARM = "#84b6ff", "#ffb84d"
FUR, FUR_SHADE, FUR_LIGHT, INK = "#f8e9d0", "#dcc6a4", "#fffaf0", "#2a2733"

BEAR_AT = (-HALF, 5, -205)  # the corner of its den: it lies past the wall, 5 studs up
FALLS = {False: (-84, -318), True: (-102, -336)}  # where a frozen fall comes down each side
# x, z, half wide, half deep. The long one is where the whale lies.
PONDS = (
    (40, -92, 22, 14),
    (-62, -76, 19, 13),
    (84, -206, 25, 98),
    (-54, -268, 21, 14),
    (52, -378, 22, 11),
    (-48, -376, 19, 11),
)
# The cracks of a pond, in shares of its size: a long one and two that leave it at different points.
CRACKS = (
    ((-0.9, -0.25), (-0.35, 0.15), (0.05, -0.1), (0.45, 0.25), (0.95, 0.1)),
    ((-0.35, 0.15), (-0.2, 0.5), (0.1, 0.9)),
    ((0.45, 0.25), (0.55, -0.3), (0.3, -0.85)),
)


# The ground and the slopes


def _print(grid: Grid, x: float, z: float) -> np.ndarray:
    """The print of a paw that walks to -x, 9 studs across."""
    mark = ((grid.X - x) / 3.2) ** 2 + ((grid.Z - z) / 4) ** 2 < 1
    for off, wide in ((-5, -4.4), (-1.8, -6.2), (1.8, -6.2), (5, -4.4)):
        mark = mark | ((grid.X - x - wide) ** 2 + (grid.Z - z - off) ** 2 < 2.2)
    return mark


def _marks(grid: Grid) -> None:
    """The cracks of the ponds and the way the bear took to its den."""
    x, z = grid.X, grid.Z
    snow, path = (grid.color == grid.palette.index(color) for color in (SNOW, PATH))
    wet = grid.color == grid.palette.index(ICE_MID)
    a, b = _blocks(x, 2), _blocks(z, 4)
    grid.paint(snow & (waves(a, b, 0.05, 30) > 0.6), SNOW_SOFT)
    grid.paint(snow & (waves(a, b, 0.05, 31) > 0.9), SNOW_BLUE)
    grid.paint(path & (waves(a, b, 0.11, 32) > 0.5), PATH_WORN)
    grid.paint(path & (abs(x - way(z)) > 5.5 + 0.7 * waves(x, z, 0.16, 8)), PATH_EDGE)
    for a, b, wide, long in PONDS:
        for middle in (b,) if long < 40 else (b + 66, b - 66):
            for line in CRACKS:
                bent = [(a + u * wide, -0.5, middle + v * min(long, 30)) for u, v in line]
                grid.paint(wet & grid.curve(bent, 0.75, 0.75), SNOW)
    for index in range(9):
        a, b = 58 - index * 17, -214 + 10 * math.sin(index * 0.8) + (4.5 if index % 2 else -4.5)
        grid.paint(_print(grid, a, b) & ~wet, "#9db9dc")


def ground(near: float, far: float) -> Grid:
    return floor(
        near,
        far,
        field=(SNOW,),
        path=(PATH,),
        water=(ICE_MID,),
        ponds=PONDS,
        bank=ICE_PALE,
        paint=_marks,
    )


def _slab(x: np.ndarray, z: np.ndarray, half: float) -> np.ndarray:
    """A square `half` to each side of the middle, without its corners: round enough, and with few faces."""
    a, b, bite = abs(x), abs(z), max(round(half * 0.3), 1)
    return (a < half) & (b < half) & ((a < half - bite) | (b < half - bite))


def _bone(grid: Grid, points: Sequence[tuple[float, float]], r0: float, r1: float) -> np.ndarray:
    """A bent bone in the plane of x and y, one cube deep, to be made as thick as needed along z."""
    high = (grid.low[0] + grid.full.shape[0], grid.low[1] + grid.full.shape[1], 0.5)
    flat = Grid((grid.low[0], grid.low[1], -0.5), high)
    return flat.curve([(*point, 0) for point in points], r0, r1)


def _blocks(values: np.ndarray, size: int) -> np.ndarray:
    """Coordinates in steps of `size` studs: a border drawn with them has long edges and few faces."""
    return (np.floor(values / size) + 0.5) * size


def _steps(east: bool, away: np.ndarray, x: np.ndarray, z: np.ndarray) -> np.ndarray:
    """A terrace every 15 studs, with edges in blocks; on the west side, the den of the bear is flat."""
    a, b = _blocks(x, 3), _blocks(z, 5)
    out = abs(x) - HALF + np.round(waves(a, b, 0.08, 9)) * 3
    high = 5 + np.clip(np.floor(out / 15), 0, 5) * 6 + np.round(0.8 * waves(_blocks(x, 15), _blocks(z, 10), 0.03, 3))
    if east:
        return np.maximum(high, 4)
    den = ((x + 136) / 50) ** 2 + ((z - BEAR_AT[2]) / 56) ** 2 < 1
    return np.where(den, BEAR_AT[1], np.maximum(high, 4))


def slope(east: bool) -> Grid:
    """Terraces of ice with two studs of snow over their edges, and two frozen falls."""
    cliff = (DEEP, ICE_DEEP, ICE_MID)
    grid = side(east, 0, -400, partial(_steps, east), cliff, (SNOW,), wide=80, tall=44)
    top = grid.tops()
    grid.paint(top & (waves(_blocks(grid.X, 4), _blocks(grid.Z, 5), 0.05, 5) > 0.5), SNOW_SOFT)
    for middle in FALLS[east]:
        bed = abs(grid.Z - middle - 3 * np.sin(grid.X * 0.12)) < 7
        grid.paint(bed, ICE_PALE)
        grid.paint(bed & ~top & (np.floor(grid.Z / 2) % 3 == 0), ICE)
    under = np.zeros_like(top)
    under[:, :-1] = top[:, 1:]
    grid.paint(under & (grid.color != grid.palette.index(ICE_PALE)), SNOW)
    return grid


# The bear


def _bear_head(grid: Grid, z: float) -> None:
    """The head on its chin, with its middle at `z`: closed eyes, round ears and a black nose."""
    grid.paint(grid.ball((-18, 15, z), (19, 17.5, 20)), FUR_SHADE)
    ears = [z + hand * 11 for hand in (-1, 1)]
    for ear in ears:
        grid.paint(grid.ball((-22, 28, ear), (10, 8.5, 8)), FUR_SHADE)
    grid.put(grid.ball((-18, 14, z), (15, 14.5, 17.5)), FUR_LIGHT)
    for ear in ears:
        grid.put(grid.ball((-15, 27, ear), (3.6, 7, 6)), FUR_LIGHT)
        grid.paint(grid.ball((-10, 28.5, ear), (4, 4, 3.4)), "#e0a0b0")
    grid.put(grid.ball((-7, 8, z), (7, 7.5, 9.5)), FUR_LIGHT)
    grid.put(grid.ball((-1.6, 12, z), (2.6, 2.6, 4)), INK)
    off = abs(grid.Z - z)
    grid.paint((off < 1) & (grid.X > -4) & (grid.Y > 6) & (grid.Y < 10), INK)
    grid.paint((abs(grid.Y - 5 - 0.35 * off) < 0.8) & (off < 5) & (grid.X > -6), INK)
    for hand in (-1, 1):
        # A closed eye is an arc that hangs from its two ends.
        off = grid.Z - z - hand * 9
        grid.paint((abs(grid.Y - 15 - 0.2 * off**2) < 1.1) & (abs(off) < 4.5) & (grid.X > -14), INK)
        grid.paint(grid.ball((-6, 10, z + hand * 13), (6, 2, 2.6)), "#f3b9b9")


def _bear_paws(grid: Grid) -> None:
    """The two front paws beside the head, and a hind leg folded before its thigh, with its sole out."""
    for z in (-13, 33):
        grid.put(grid.limb((-34, 8, z), (-12, 5, z), 9, 7), FUR)
        grid.put(grid.ball((-8, 4.5, z), (7.5, 5.5, 8)), FUR_LIGHT)
        for off in (-4.5, 0, 4.5):
            grid.put(grid.box((-1, z + off), 0, (2, 2, 2)), INK)
    knee, heel = (-14, 6, -25), (-9, 5.5, -43)
    grid.paint(grid.limb(knee, heel, 8, 7.5), FUR_SHADE)
    grid.put(grid.limb(knee, heel, 6.5, 5), FUR)
    grid.put(grid.ball((-7.5, 6, -44), (4.5, 6.5, 5.5)), FUR)
    grid.paint(grid.ball((-3, 4.5, -44), (3, 2.4, 3)), "#8d7f96")
    for y, z in ((8, -47), (9.5, -44), (8, -41)):
        grid.paint(grid.ball((-4, y, z), (4, 1.1, 1.1)), "#8d7f96")


def bear() -> Grid:
    """Asleep and curled up, looking at +x, with snow on its back. x = 0 is the wall of the stage."""
    grid = Grid((-80, 0, -54), (0, 52, 54), seed=31)
    x, y, z = grid.X, grid.Y, grid.Z
    body = grid.ball((-50, 12, -2), (35, 33, 46))
    grid.put(body, FUR)
    haunch = grid.ball((-28, 12, -31), (19, 20, 19))
    grid.paint(grid.ball((-28, 12, -31), (21, 22, 21)), FUR_SHADE)
    grid.put(haunch, FUR)
    shoulder = grid.ball((-34, 14, 24), (18, 19, 17))
    grid.paint(grid.ball((-34, 14, 24), (20, 21, 19)), FUR_SHADE)
    grid.put(shoulder, FUR)
    grid.paint(y < 3, FUR_SHADE)
    snow = body & (y > 33 + 2.2 * waves(x, z, 0.09, 12))
    deep = snow.copy()
    deep[:, 2:] |= snow[:, :-2]
    grid.put(deep, SNOW_SOFT)
    _bear_head(grid, 10)
    _bear_paws(grid)
    west = slope(False)
    first = [round(a + b - c) for a, b, c in zip(grid.low, BEAR_AT, west.low)]
    high = west.full.sum(axis=1)[first[0] : first[0] + 80, first[2] : first[2] + 108]
    grid.cut(y + BEAR_AT[1] < high[:, None, :] - 1)
    grid.cut(x < -60)
    return grid


# The whale


def jaw() -> Grid:
    """Two jaw bones planted at the sides of the path, tied together where they meet, with a lamp."""
    grid = Grid((-32, 0, -9), (32, 62, 9), seed=32)
    for hand in (-1, 1):
        points = [(hand * a, b) for a, b in ((23, 0), (25.5, 12), (24, 25), (18, 38), (9, 48), (-1.5, 56))]
        grid.put(_bone(grid, points, 5, 2.4) & (abs(grid.Z) < 3.5), BONE)
        grid.put(_bone(grid, points, 3.5, 1.7) & (abs(grid.Z) < 5), BONE)
        grid.put(grid.ball((hand * 23, 1, 0), (8, 4, 8)), SNOW_SOFT)
    grid.paint((grid.Y > 5) & (grid.Y < 13), BONE_DARK)
    grid.paint((abs(grid.X) < 8) & (grid.Y > 47) & (np.floor(grid.Y) % 3 > 0), WOOD_DARK)
    grid.paint(grid.tops() & (grid.Y > 20) & (abs(grid.X) > 7), SNOW)
    grid.put(grid.box((0.5, 0.5), 33, (1, 22, 1)), IRON)
    grid.put(grid.box((0.5, 0.5), 32, (7, 1, 7)), IRON)
    grid.put(grid.box((0.5, 0.5), 27, (5, 5, 5)), GLOW, glow=True)
    grid.put(grid.box((0.5, 0.5), 26, (7, 1, 7)), IRON)
    return grid


def _hole(grid: Grid, center: tuple[float, float, float], radii: tuple[float, float, float]) -> None:
    """A hollow in a bone, dark inside and with a worn rim."""
    grid.paint(grid.ball(center, [r + 1.3 for r in radii]), BONE_DARK)
    grid.cut(grid.ball(center, radii))
    away = [abs(axis - c) for axis, c in zip((grid.X, grid.Y, grid.Z), center)]
    grid.paint(sum((a / (r + 1.8)) ** 2 for a, r in zip(away, radii)) < 1, BONE_DARK)
    reach = np.pad(grid.ball(center, radii), 1)
    inner = sum(np.roll(reach, step, axis) for axis in range(3) for step in (-1, 1))[1:-1, 1:-1, 1:-1] > 0
    grid.paint(inner, INK)


def skull() -> Grid:
    """The skull of the whale, 66 long: a high brow, a long beak towards +z and, apart from it, the jaw."""
    grid = Grid((-20, 0, -34), (20, 32, 34), seed=33)
    x, y, z = grid.X, grid.Y, grid.Z
    out = np.clip((z + 14) / 46, 0, 1)
    wide, top, low = 13 - 9.5 * out**1.3, 21 - 11 * out**1.2, 10 - 3.5 * out
    beak = (z > -14) & (z < 32) & (abs(x) < wide) & (y > low) & (y < top - 0.05 * x**2)
    grid.put(beak, BONE)
    grid.put(grid.ball((0, 12, -19), (15.5, 16, 13)), BONE)
    for hand in (-1, 1):
        grid.put(grid.limb((hand * 13, 6, -17), (hand * 12, 2, -7), 4, 2.6), BONE)
        grid.put(grid.limb((hand * 12, 2, -7), (hand * 3, 1.6, 31), 2.6, 1.8), BONE)
        _hole(grid, (hand * 14, 14.5, -6), (5, 4.6, 4.8))
    _hole(grid, (0, 19, 4), (2.6, 4, 3.6))
    ridge = abs(x - 1.2 * np.sign(np.sin(z * 0.9))) < 0.6
    grid.paint(ridge & (z > 10) & (y > low + 1), BONE_DARK)
    # Where the bones of the brow meet: a line on each side and one along the crown.
    grid.paint((abs(z + 19 + 1.2 * np.sign(np.sin(y * 0.9))) < 0.6) & (y > 6) & (y < 25), BONE_DARK)
    grid.paint(ridge & (z < -8) & (y > 19), BONE_DARK)
    grid.paint((z < -13) & (y > 23 + 1.6 * waves(_blocks(x, 2), _blocks(z, 2), 0.14, 4)), SNOW)
    return grid


BACK = tuple((46 - 9.2 * i, 5.4 - 0.42 * i, 1 - 0.055 * i) for i in range(11))  # z, y and size of each bone


def ribs() -> Grid:
    """Its backbone flat on the ice, sinking to the tail, with the ribs open upwards like a boat."""
    grid = Grid((-21, 0, -52), (21, 34, 52), seed=34)
    for index, (z, y, size) in enumerate(BACK):
        grid.put(grid.box((0, z), max(y - 2, 0), (15 * size, 2, 4)), BONE_DARK)
        grid.put(grid.ball((0, y, z), (5 * size, 5 * size, 3.6)), BONE)
        high = round(5 + 6 * size)
        grid.put(grid.box((0, z - 1), y, (2, high, 3)), BONE_DARK)
        grid.paint(grid.box((0, z - 1), y + high - 2, (2, 3, 3)), SNOW)
        if index > 5:
            continue
        for hand in (-1, 1):
            points = ((5, 0), (13, -1.5), (18.5, 8), (18, 18), (13.5, 26 - index))
            bent = [(hand * a * size, max(y + b * size, 1)) for a, b in points]
            back = z - np.floor(grid.Y / 8)  # it leans to the tail a stud every 8
            grid.put(_bone(grid, bent, 2.2, 1.4) & (abs(grid.Z - back) < 1.6), BONE)
    grid.put(grid.box((0, 0), 0, (4, 2, 98)), BONE_DARK)
    return grid


# The gate


def ice_arch() -> Grid:
    """An arch of blocks of ice with snow, spikes and icicles."""
    grid = Grid(LOW, HIGH, seed=35)
    for step in range(120):
        x, y, _ = _arc(math.pi * step / 119, 94, 57)
        r = 8 + 3 * (abs(x) > 82)
        disc = (grid.X - x) ** 2 + (grid.Y - y) ** 2 < r**2
        grid.put(disc & (abs(grid.Z) < 8), ICE_MID)
        grid.put(((grid.X - x) ** 2 + (grid.Y - y) ** 2 < (r - 2) ** 2) & (abs(grid.Z) < 9), ICE_MID)
    turn = np.arctan2(grid.Y + 2, grid.X)
    grid.paint(np.floor(turn / math.pi * 17) % 2 == 0, ICE)
    shape = grid.full.copy()
    top = grid.tops() & (grid.Y > 12) & (waves(_blocks(grid.X, 4), _blocks(grid.Z, 4), 0.1, 6) > -0.9)
    for up in range(3):
        cover = np.zeros_like(top)
        cover[:, up:] = top[:, : top.shape[1] - up]
        grid.put(cover, SNOW)
    grid.paint(shape & (grid.Y < 5), DEEP)
    for hand in (-1, 1):
        for x, z, high, wide in ((105, -6, 34, 8), (103, 7, 24, 7), (88, -9, 15, 6), (87, 9, 20, 6)):
            _spire(grid, (hand * x, z), high, wide, (hand * (x - 96) * 0.25, 0), (DEEP, ICE_DEEP, ICE_MID, ICE_PALE))
    for x, high in ((-54, 12), (-32, 17), (-11, 23), (11, 23), (32, 17), (54, 12)):
        foot = int(np.flatnonzero(grid.full[x - LOW[0], :, 13])[-1])
        _spire(grid, (x, 0), high, 8, (x * 0.06, 0), (ICE_MID, ICE, ICE_PALE), foot - 1)
    places = (-72, -48, -24, 24, 48, 72)
    _lamps(grid, GLOW, places)
    _icicles(grid, places)
    return grid


def _icicles(grid: Grid, lamps: Sequence[int]) -> None:
    """Icicles under the arch, none by a lamp."""
    rng = np.random.default_rng(grid.seed)
    for x in range(-78, 79, 4):
        if min(abs(x - lamp) for lamp in lamps) < 5:
            continue
        z, long = int(rng.integers(-5, 6)), int(rng.integers(5, 13))
        y = int(np.flatnonzero(grid.full[x - LOW[0], :, z - LOW[2]])[0])
        half = long // 2
        grid.put(grid.box((x, z), y - half, (2, half + 1, 2)), ICE_PALE)
        grid.put(grid.box((x + 0.5, z + 0.5), y - long, (1, long, 1)), ICE_PALE)


def _spire(
    grid: Grid,
    foot: tuple[float, float],
    high: int,
    wide: float,
    lean: tuple[float, float],
    colors: Sequence[str],
    y: int = 0,
    glow: bool = False,
) -> None:
    """A needle of ice in five steps from `foot`, that leans `lean` studs; `colors` go from the foot up."""
    marks = [round(high * k) for k in (0, 0.3, 0.55, 0.76, 0.9, 1)]
    for index in range(5):
        share = index / 5
        size = max(round(wide * (1 - share * 0.95)), 1)
        x, z = (round(a + b * min(share, 0.6) * 2) + (size % 2) / 2 for a, b in zip(foot, lean))
        block = grid.box((x, z), y + marks[index], (size, marks[index + 1] - marks[index], size))
        if size > 3:
            block = block & _slab(grid.X - x, grid.Z - z, size / 2)
        grid.put(block, colors[min(index * len(colors) // 5, len(colors) - 1)], glow=glow)


# What stands in the margins


def spires() -> Grid:
    """A group of needles, one of them lit from inside."""
    grid = Grid((-12, 0, -12), (12, 32, 12), seed=36)
    blue = (DEEP, ICE_DEEP, ICE_MID, ICE, SNOW)
    grid.put(_slab(grid.X, grid.Z, 10) & (grid.Y < 1), SNOW_SOFT)
    for foot, high, wide, lean in (
        ((-2, 2), 30, 9, (-1, 0)),
        ((5, 4), 20, 7, (2, 1)),
        ((-7, -2), 17, 6, (-2, -1)),
        ((7, -4), 9, 4, (1, -1)),
    ):
        _spire(grid, foot, high, wide, lean, blue)
    _spire(grid, (1, -5), 14, 5, (0, 0), (GLOW,), glow=True)
    return grid


def crystals() -> Grid:
    """A low group of violet needles that glow, among ice."""
    grid = Grid((-9, 0, -9), (9, 18, 9), seed=37)
    grid.put(_slab(grid.X, grid.Z, 7) & (grid.Y < 1), SNOW_SOFT)
    _spire(grid, (0, 1), 16, 6, (1, 0), (VIOLET, VIOLET, VIOLET_PALE))
    _spire(grid, (-4, -1), 10, 5, (-1, 0), (ICE_DEEP, ICE_MID, ICE_PALE))
    _spire(grid, (4, -2), 9, 4, (1, -1), ("#9b7bff",), glow=True)
    _spire(grid, (0, -4), 6, 3, (0, -1), (GLOW,), glow=True)
    return grid


def pine(tiers: Sequence[tuple[int, int]], trunk: int) -> Grid:
    """A pine with snow on each skirt of branches; `tiers` are (height of the skirt, half of its width)."""
    grid = Grid((-9, -2, -9), (9, tiers[-1][0] + 7, 9), seed=38)
    grid.put(grid.box((0, 0), -2, (trunk, tiers[0][0] + 3, trunk)), WOOD_DARK)
    for bottom, half in tiers:
        for up, tall, wide, color in ((0, 2, half, PINE), (2, 1, half - 1, SNOW), (3, 2, half - 3, PINE_LIGHT)):
            layer = (grid.Y > bottom + up) & (grid.Y < bottom + up + tall)
            grid.put(layer & _slab(grid.X, grid.Z, wide), color)
    top = tiers[-1][0]
    grid.put(grid.box((0, 0), top + 3, (2, 4, 2)), SNOW)
    return grid


def _egg(grid: Grid, center: tuple[float, float], size: float, colors: tuple[str, str], seed: int) -> None:
    egg = grid.ball((center[0], size * 1.3, center[1]), (size, size * 1.5, size))
    grid.put(egg, colors[0])
    spots = np.sin(grid.X * 1.3 + seed) * np.sin(grid.Y * 1.2) * np.sin(grid.Z * 1.4)
    grid.paint(egg & (spots > 0.35), colors[1])


def igloo() -> Grid:
    """An igloo with a light in it and three big eggs at one side; its door looks at -z."""
    grid = Grid((-13, 0, -14), (13, 12, 12), seed=39)
    x, y, z = grid.X, grid.Y, grid.Z
    row = np.floor(y / 3)
    around = np.arctan2(z - 2, x) / (2 * math.pi) * 10 + row / 2
    dome = grid.ball((0, 0, 2), (10, 10.5, 9.8))
    grid.put(dome, SNOW)
    grid.paint(dome & (np.floor(around + row) % 2 == 0), ICE)
    porch = (abs(x) < 5) & (z > -11) & (z < -4) & (y < 7 - (abs(x) > 3) * 1.5)
    grid.put(porch, ICE_PALE)
    grid.paint(porch & (y > 5.5), SNOW)
    grid.cut((abs(x) < 3) & (y < 5) & (z < -5))
    grid.put((abs(x) < 3) & (y < 5) & (z > -6) & (z < -5), WARM, glow=True)
    for center, size, colors, seed in (
        ((11, 1), 2.1, ("#ddd2ff", VIOLET), 0),
        ((10.5, -4), 1.8, ("#fff0c2", "#f0a83d"), 1),
        ((9.5, 6), 1.7, ("#ffcfe8", MAGENTA), 2),
    ):
        _egg(grid, center, size, colors, seed)
    return grid


def fossil() -> Grid:
    """A block of ice with a fish of long ago in it; it shows at -z."""
    grid = Grid((-11, 0, -4), (11, 16, 4), seed=40)
    x, y = grid.X, grid.Y
    block = (abs(x) < 10 - 0.25 * abs(y - 6)) & (y < 14 - (x > 4) * 2 - (x < -6) * 3)
    grid.put(block & (abs(grid.Z) < 3), ICE_DEEP)
    grid.paint(block & (abs(x) < 8) & (y > 2) & (y < 11), DEEP)
    grid.paint(grid.tops(), SNOW)
    grid.put((abs(x) < 10) & (y < 1), SNOW_SOFT)
    front = grid.Z < -2
    long = (abs(y - 6.5) < 0.6) & (abs(x) < 6)
    bones = (np.floor(x) % 2 == 0) & (x > -4) & (x < 3) & (abs(y - 6.5) < 3.2 - abs(x) * 0.4)
    head = ((x - 5) / 2.6) ** 2 + ((y - 6.5) / 2.6) ** 2 < 1
    tail = (x < -4) & (x > -7) & (abs(y - 6.5) < (-3.4 - x))
    grid.paint(front & (long | bones | head | tail), BONE)
    grid.paint(front & (abs(x - 5.5) < 0.6) & (abs(y - 7.5) < 0.6), INK)
    return grid


def snowman() -> Grid:
    """A snowman of three balls, with a scarf; it looks at -z."""
    grid = Grid((-7, 0, -6), (7, 17, 6), seed=41)
    grid.put(grid.ball((0, 3, 0), (5, 4.6, 5)), SNOW)
    grid.put(grid.ball((0, 8.4, 0), (3.7, 3.4, 3.7)), SNOW)
    grid.put(grid.ball((0, 12.8, 0), (3, 3, 3)), SNOW)
    grid.put(grid.ball((0, 10.6, 0), (3.6, 1.2, 3.6)), MAGENTA)
    grid.put(grid.box((2, -3), 7, (1, 4, 1)), MAGENTA)
    for hand in (-1, 1):
        grid.put(grid.limb((hand * 3, 8.5, 0), (hand * 6, 10.5, 0), 1, 0.9), WOOD_DARK)
        grid.paint((abs(grid.X - hand * 1.5) < 0.6) & (abs(grid.Y - 13.5) < 0.6) & (grid.Z < 0), INK)
    grid.put(grid.box((0.5, -3), 12, (1, 1, 3)), "#f2913d")
    grid.put(grid.box((0, 0), 15, (6, 1, 6)), NAVY)
    grid.put(grid.box((0, 0), 15, (4, 2, 4)), NAVY)
    return grid


def bush() -> Grid:
    """A round bush under snow, with magenta berries."""
    grid = Grid((-5, 0, -5), (5, 6, 5), seed=42)
    grid.put(grid.ball((-1, 1, 0), (4, 3.6, 3.8)), LEAF)
    grid.put(grid.ball((2, 0.8, 1), (2.9, 2.6, 2.9)), LEAF)
    grid.paint(grid.speckle(0.1) & (grid.Y < 3), MAGENTA)
    grid.paint(grid.tops(), SNOW)
    return grid


# What lies in the field


def lantern() -> Grid:
    """A bone with a lamp of pale light, over the heads."""
    grid = Grid((-3, 0, -2), (6, 14, 2), seed=43)
    grid.put(grid.box((0, 0), 0, (4, 1, 4)), ICE_DEEP)
    grid.put(grid.box((0.5, 0.5), 1, (1, 11, 1)), BONE)
    grid.put(grid.box((2, 0.5), 11, (4, 1, 1)), BONE)
    grid.put(grid.box((0.5, 0.5), 12, (1, 1, 1)), SNOW)
    grid.put(grid.box((3.5, 0.5), 10, (1, 1, 1)), IRON)
    grid.put(grid.box((3.5, 0.5), 7, (3, 3, 3)), GLOW, glow=True)
    return grid


def flag() -> Grid:
    """A pole of those that mark the way in a snowstorm."""
    grid = Grid((-2, 0, -2), (6, 13, 2), seed=44)
    grid.put(grid.box((0, 0), 0, (4, 1, 4)), SNOW_BLUE)
    grid.put(grid.box((0.5, 0.5), 0, (1, 12, 1)), WOOD_DARK)
    for step in range(4):
        grid.put((abs(grid.Y - 10) < 2 - step * 0.5) & grid.box((1.5 + step, 0.5), 8, (1, 4, 1)), MAGENTA)
    return grid


def heap() -> Grid:
    """A heap of snow, too low to hide anything."""
    grid = Grid((-6, 0, -5), (6, 1.5, 5), cell=0.5, seed=45)
    rough = 0.12 * waves(_blocks(grid.X, 2), _blocks(grid.Z, 2), 0.5, 3)
    for up, (wide, long, color) in enumerate(((5.6, 4.2, SNOW_BLUE), (4.4, 3, SNOW), (2.6, 1.6, SNOW))):
        disc = (np.floor(grid.X) / wide) ** 2 + (np.floor(grid.Z) / long) ** 2 + rough < 1
        grid.put(disc & (grid.Y > up / 2) & (grid.Y < up / 2 + 0.5), color)
    return grid


def _spots(seed: int, count: int, half: float = 4.4, apart: float = 2.4) -> list[tuple[float, float]]:
    """Points of a clump, on the lines of the half studs and apart from each other."""
    rng, found = np.random.default_rng(seed), []
    while len(found) < count:
        x, z = (round(float(v) * 2) / 2 for v in rng.uniform(-half, half, 2))
        if all(math.hypot(x - a, z - b) >= apart for a, b in found):
            found.append((x, z))
    return found


def berries() -> Grid:
    """Three low round bushes under snow, full of blue berries."""
    grid = Grid((-6, 0, -6), (6, 2, 6), cell=0.5, seed=46)
    for x, z, half in ((-2.5, -2, 2.5), (2.5, -0.5, 2), (-0.5, 3.5, 2)):
        away = np.hypot(grid.X - x, grid.Z - z)
        grid.put((away < half) & (grid.Y < 1), LEAF)
        grid.put((away < half - 0.7) & (grid.Y < 1.5), SNOW)
        rim = half - 0.6
        for a, b in ((rim, 0.25), (-rim, -0.25), (0.25, -rim), (-0.25, rim)):
            grid.put(grid.box((x + a, z + b), 1, (0.5, 0.5, 0.5)), BERRY)
            grid.paint(grid.box((x + a * 1.4 + b * 0.5, z + b * 1.4 - a * 0.5), 0.5, (0.5, 0.5, 0.5)), BERRY)
    return grid


def flowers(petal: str, heart: str, seed: int) -> Grid:
    """Frost flowers of four petals."""
    grid = Grid((-6, 0, -6), (6, 3, 6), cell=0.5, seed=seed)
    for index, (x, z) in enumerate(_spots(seed, 6)):
        high = 1 + index % 3 * 0.5
        a, b = x + 0.25, z + 0.25
        grid.put(grid.box((a, b), 0, (0.5, high, 0.5)), LEAF)
        grid.put(grid.box((a, b), high, (1.5, 0.5, 0.5)), petal)
        grid.put(grid.box((a, b), high, (0.5, 0.5, 1.5)), petal)
        grid.put(grid.box((a, b), high + 0.5, (0.5, 0.5, 0.5)), heart)
    return grid


def tuft() -> Grid:
    """Tufts of frozen grass."""
    grid = Grid((-6, 0, -6), (6, 3, 6), cell=0.5, seed=49)
    for index, (x, z) in enumerate(_spots(49, 5, apart=3)):
        for a, b, high in ((-0.75, 0.25, 1.5), (-0.25, 0.25, 2.5), (0.25, -0.25, 1.5), (0.75, -0.75, 1)):
            grid.put(grid.box((x + a, z + b), 0, (0.5, high, 0.5)), "#86c5d6" if index % 2 else "#5a9fb8")
    return grid


def shards() -> Grid:
    """Thin splinters of ice that come out of the snow; two of them glow."""
    grid = Grid((-5, 0, -5), (5, 6, 5), seed=50)
    for index, (x, z) in enumerate(_spots(50, 6, 3.6, 2.2)):
        high = (5, 2, 3, 4, 2, 3)[index]
        grid.put(grid.box((x, z), 0, (1, high, 1)), GLOW if index in (1, 2) else ICE_MID, glow=index in (1, 2))
    return grid


def slabs() -> Grid:
    """Broken plates of ice, one over another, for the edge of a pond."""
    grid = Grid((-7, 0, -5), (7, 1.5, 5), cell=0.5, seed=51)
    for x, z, wide, long, y, color in (
        (-3, 0, 6, 5, 0, ICE_DEEP),
        (3, -1, 5, 6, 0, ICE_MID),
        (0, 2, 6, 4, 0.5, ICE),
        (-3, -1.5, 3, 3, 0.5, ICE_PALE),
        (2, 1.5, 3, 2, 1, SNOW),
    ):
        grid.put(grid.box((x, z), y, (wide, 0.5, long)), color)
    return grid


def _solid(wide: float, high: float, deep: float) -> tuple[Box, ...]:
    return (Box((0, high / 2, 0), (wide, high, deep)),)


JAW_FEET = tuple(Box((hand * 24, 7, 0), (10, 14, 9)) for hand in (-1, 1))
SKULL_SOLIDS = (Box((0, 8, -14), (30, 16, 36)), Box((0, 4, 18), (16, 8, 28)))
TALL, SMALL = ((4, 8), (9, 7), (14, 5), (19, 3)), ((3, 6), (7, 5), (11, 3))  # the skirts of the pines
RIB_SOLIDS = (
    Box((0, 4, 0), (9, 8, 96)),
    *(Box((0, 4, z - 2), (30 * size, 8, 4)) for z, _, size in BACK[:6]),
)

PIECES = (
    Piece("FrostFloorNear", "giant", "base", partial(ground, 0, -200)),
    Piece("FrostFloorFar", "giant", "base", partial(ground, -200, -400)),
    Piece("FrostSideWest", "giant", "slope", partial(slope, False)),
    Piece("FrostSideEast", "giant", "slope", partial(slope, True)),
    Piece(
        "GateFrost",
        "giant",
        "center",
        ice_arch,
        solids=tuple(Box((hand * BLOCK, 7, 0), (24, 14, 20)) for hand in (-1, 1)),
        passage=WAY,
    ),
    Piece("PolarBear", "giant", "slope", bear),
    Piece("WhaleJaw", "giant", "center", jaw, solids=JAW_FEET, passage=Box((0, 6, 0), (30, 12, 18)), quiet=True),
    Piece("WhaleSkull", "giant", "margin", skull, solids=SKULL_SOLIDS, quiet=True),
    Piece("WhaleRibs", "giant", "margin", ribs, solids=RIB_SOLIDS),
    Piece("IceSpires", "medium", "margin", spires, solids=_solid(15, 14, 13)),
    Piece("IceCrystals", "small", "margin", crystals, solids=_solid(12, 8, 9)),
    Piece("SnowPineTall", "medium", "margin", partial(pine, TALL, 4), _solid(4, 14, 4), buried=-2),
    Piece("SnowPineSmall", "small", "margin", partial(pine, SMALL, 2), _solid(3, 10, 3), buried=-2),
    Piece("Igloo", "medium", "margin", igloo, solids=(Box((0, 5, 2), (18, 10, 18)), Box((0, 3, -8), (10, 6, 6)))),
    Piece("FrozenFossil", "small", "margin", fossil, solids=_solid(18, 12, 6)),
    Piece("Snowman", "small", "margin", snowman, solids=_solid(8, 14, 8)),
    Piece("FrostBush", "small", "margin", bush, solids=_solid(7, 4, 6)),
    Piece("FrostLantern", "small", "field", lantern, room=2),
    Piece("TrailFlag", "small", "field", flag, room=2),
    Piece("SnowHeap", "small", "field", heap, room=5),
    Piece("FrostBerries", "small", "field", berries, room=5),
    Piece("FrostFlowersViolet", "small", "field", partial(flowers, VIOLET, "#ffe9a8", 47), room=5),
    Piece("FrostFlowersPink", "small", "field", partial(flowers, "#f08cc4", SNOW, 48), room=5),
    Piece("FrostTuft", "small", "field", tuft, room=5),
    Piece("IceShards", "small", "field", shards, room=4),
    Piece("IceSlabs", "small", "field", slabs, room=6),
)
