"""Volcano: basalt and lava, a salamander asleep and the bones of a pterosaur. The design is D38."""

from __future__ import annotations

import math
from functools import partial
from typing import Sequence

import numpy as np

from ..piece import Box, Piece
from ..stage import HALF, floor, side, way
from ..voxels import Grid
from .colors import BONE, BONE_DARK, IRON
from .frost import _blocks, _bone, _slab, _solid, _spire, _spots
from .gates import HIGH, LOW, WAY, _lamps
from .land import waves

BASALT, BASALT_LIGHT, BASALT_PALE, BASALT_DARK = "#4c4350", "#5d5262", "#73626f", "#3b3440"
ASH, ASH_LIGHT, ASH_RED, PATH, PATH_LIGHT = "#776468", "#857175", "#805e60", "#c0aeaa", "#ccbbb5"
OBSIDIAN, OBSIDIAN_LIGHT, OBSIDIAN_DARK = "#6a4fa0", "#8f74c9", "#4a3678"
# What glows is drawn brighter than its number, in the sheet and in the game: these are a step deeper.
LAVA, LAVA_LIGHT, EMBER, VIOLET = "#ff5e14", "#ff9a26", "#ff7a1c", "#8a4ae8"
AMBER = "#f59a35"
LEAF, LEAF_LIGHT, LEAF_DEEP = "#c8452e", "#e2683a", "#963340"
CHAR, CHAR_LIGHT = "#3a2d33", "#5a434a"
SKIN, SKIN_LIGHT, CHIN, INK = "#352d3f", "#4b4058", "#9a7f94", "#17131c"

SALAMANDER_AT = (HALF, 5, -228)  # the corner of its terrace: it lies past the wall, 5 studs up
FALLS = {False: (-66, -300), True: (-104, -338)}  # where the lava comes down each side
# Lava on the ground, all of it past |x| = 78: x, z, half wide, half deep.
POOLS = tuple((hand * 101, z, 19, 15) for hand in (-1, 1) for z in FALLS[hand > 0])
CORNERS = ((-101, -398, 20, 18), (101, -398, 20, 18))  # where the falls of the volcano arrive
RIVERS = ((-1, -300, -262), (1, -104, -66), (1, -372, -338))  # side, from z, to z: they run along the wall
# Cracks that glow in the ash: x and z where each begins, the way it goes along x and how many turns it takes.
CRACKS = (
    (-79, -44, 1, 8),
    (80, -44, -1, 7),
    (80, -128, -1, 9),
    (-79, -240, 1, 9),
    (79, -262, -1, 8),
    (-79, -322, 1, 9),
    (79, -358, -1, 9),
    (-76, -374, 1, 7),
)


# The ground and the slopes


def _crack(x: np.ndarray, z: np.ndarray, index: int) -> np.ndarray:
    """A line one cube wide like a lightning, with a branch, that only turns squarely."""
    a, b, onward, turns = CRACKS[index]
    rng = np.random.default_rng(90 + index)
    mask = np.zeros(np.broadcast(x, z).shape, bool)
    ends = [(a, b, turns, 1), (a + onward * 12, b, turns // 2, -1)]
    for a, b, left, drift in ends:
        for _ in range(left):
            c, d = a + onward * int(rng.integers(2, 6)), b + drift * int(rng.integers(-1, 4))
            mask |= (x > min(a, c)) & (x < max(a, c) + 1) & (z > b) & (z < b + 1)
            mask |= (x > c) & (x < c + 1) & (z > min(b, d)) & (z < max(b, d) + 1)
            a, b = c, d
    return mask


def _lava(x: np.ndarray, z: np.ndarray) -> np.ndarray:
    """How far a point of the ground is from the lava; 0 or less in it."""
    a, b = _blocks(x, 2), _blocks(z, 4)
    rough = 1.5 * waves(a, b, 0.12, 8)
    deep = np.full(np.broadcast(x, z).shape, np.inf)
    for u, v, wide, long in (*POOLS, *CORNERS):
        deep = np.minimum(deep, (np.hypot((a - u) / wide, (b - v) / long) - 1) * min(wide, long) + rough)
    for hand, low, high in RIVERS:
        along = np.maximum(low - z, z - high)
        deep = np.minimum(deep, np.maximum(91 - hand * a + rough, along))
    return np.maximum(deep, 80 - abs(x))


def _marks(grid: Grid) -> None:
    """The tones of the ash, the lava of the margins and the cracks that glow."""
    x, z = grid.X, grid.Z
    ash, path = (grid.color == grid.palette.index(color) for color in (ASH, PATH))
    a, b = _blocks(x, 3), _blocks(z, 4)
    grid.paint(ash & (waves(a, b, 0.05, 30) > 0.55), ASH_LIGHT)
    grid.paint(ash & (waves(a, b, 0.05, 31) > 0.8), ASH_RED)
    grid.paint(path & (waves(a, b, 0.11, 32) > 0.5), PATH_LIGHT)
    deep = _lava(x, z)
    grid.paint(deep < 2.5, BASALT_DARK)
    grid.put((deep < 0) & (grid.Y < 0), LAVA, glow=True)
    grid.put((deep < -5) & (waves(a, b, 0.14, 33) > -0.4) & (grid.Y < 0), LAVA_LIGHT, glow=True)
    clear = abs(x - way(z)) > 14
    for index in range(len(CRACKS)):
        grid.put(_crack(x, z, index) & clear & (grid.Y < 0), LAVA, glow=True)


def ground(near: float, far: float) -> Grid:
    return floor(near, far, field=(ASH,), path=(PATH,), paint=_marks)


def _steps(east: bool, away: np.ndarray, x: np.ndarray, z: np.ndarray) -> np.ndarray:
    """A terrace every 15 studs, with edges like columns; on the east side, the bed of the salamander is flat."""
    a, b = _blocks(x, 3), _blocks(z, 5)
    out = abs(x) - HALF + np.round(waves(a, b, 0.09, 19)) * 3
    high = 5 + np.clip(np.floor(out / 15), 0, 5) * 6 + np.round(0.9 * waves(_blocks(x, 15), _blocks(z, 10), 0.03, 4))
    if not east:
        return np.maximum(high, 4)
    bed = ((x - 126) / 42) ** 2 + ((z - SALAMANDER_AT[2]) / 72) ** 4 < 1
    return np.where(bed, SALAMANDER_AT[1], np.maximum(high, 4))


def slope(east: bool) -> Grid:
    """Terraces of basalt with ash on them, and two falls of lava."""
    cliff = (BASALT, BASALT_LIGHT, BASALT_PALE, "#594583")
    grid = side(east, 0, -400, partial(_steps, east), cliff, (ASH_LIGHT,), wide=80, tall=44, seed=19)
    top = grid.tops()
    grid.paint(top & (waves(_blocks(grid.X, 4), _blocks(grid.Z, 5), 0.05, 5) > 0.5), "#8a5b56")
    for middle in FALLS[east]:
        bend = _blocks(3 * np.sin(grid.X * 0.11), 1)
        off = abs(grid.Z - middle - bend)
        grid.paint(off < 9, BASALT_DARK)
        grid.put(grid.full & (off < 6.5), LAVA, glow=True)
        grid.put(grid.full & (off < 2.6), LAVA_LIGHT, glow=True)
    return grid


# The salamander

FLAT = 0.78  # how low it is for its width
# Its spine from the neck to the tip of the tail: x, y before it is flattened, z and how thick.
SPINE = (
    (30, 10, 22, 8.5),
    (38, 12, 8, 13),
    (42, 13, -10, 15),
    (41, 12, -30, 14),
    (34, 11, -47, 11),
    (22, 9, -56, 9),
    (11, 7, -54, 7.5),
    (6.5, 5.5, -43, 6),
    (6, 4, -31, 4.4),
    (8, 3, -23, 2.4),
)
NAPE, AHEAD = (30, 29), (-0.82, 0.57)  # where its head begins and the way it points, in x and z
# The spots that glow: how far along the spine, how far down the flank (0 is the top) and how big.
SPOTS = (
    (0.6, 0.5, 4),
    (1.2, -0.5, 4.5),
    (1.5, 0.8, 5),
    (2.1, 0.1, 6),
    (2.4, 1.1, 4.5),
    (3, -0.4, 5),
    (3.2, 0.7, 5.5),
    (4, 0.3, 5),
    (5.1, 0.6, 4.4),
    (6.6, 0, 3.8),
    (7.5, 0, 3),
)


def _head(grid: Grid) -> None:
    """A long flat wedge with a wide mouth; the closed eyes are low lids at its two sides."""
    x, y, z = grid.X, grid.Y, grid.Z
    ahead = (x - NAPE[0]) * AHEAD[0] + (z - NAPE[1]) * AHEAD[1]
    across = (x - NAPE[0]) * AHEAD[1] - (z - NAPE[1]) * AHEAD[0]
    grid.X, grid.Y, grid.Z = ahead, y / FLAT, across
    head = grid.curve(((1, 9, 0), (10, 10, 0), (18, 8, 0), (26, 6.5, 0)), 9, 8)
    head = head | grid.limb((9, 9.5, 0), (18, 8, 0), 12.5, 10.5)
    grid.put(head, SKIN)
    grid.Y = y
    mouth = np.round(3.6 + 0.016 * np.maximum(26 - ahead, 0) ** 2)
    face = head & (ahead > 8)
    grid.paint(face & (y < mouth), CHIN)
    grid.paint(face & (y > mouth) & (y < mouth + 1), INK)
    for hand in (-1, 1):
        lid = grid.ball((13, 13.5, hand * 9), (6, 4, 4))
        grid.put(lid, AMBER)
        # The line of a closed eye hangs from its two ends and goes round the lid, to be seen from every side.
        turn = np.arctan2(hand * across - 9, (ahead - 13) / 1.5) - 0.9
        grid.paint(lid & (abs(y - 12 - 2.2 * turn**2) < 0.9) & (abs(turn) < 1.2), INK)
        grid.paint(head & grid.ball((32, 8, hand * 3), (4, 1, 1)), INK)
    grid.X, grid.Z = x, z


def _leg(grid: Grid, hip: Sequence[float], foot: tuple[float, float]) -> None:
    """A short leg down to a foot with four round toes, that points to the field."""
    x, z = foot
    grid.put(grid.limb(hip, (x + 2, 3.5, z), 5.4, 3.8), SKIN_LIGHT)
    grid.put(grid.ball((x, 2, z), (5, 3, 5)), SKIN_LIGHT)
    for off in (-4.5, -1.5, 1.5, 4.5):
        grid.put(grid.ball((x - 5.5 + abs(off) * 0.4, 1.2, z + off), (2.6, 1.7, 1.4)), AMBER)


def _spot(along: float, down: float) -> tuple[float, float, float]:
    """The point of its skin at a share of the spine, `down` radians from the top to the outer flank."""
    index = min(int(along), len(SPINE) - 2)
    share = along - index
    (x, y, z, size), after = SPINE[index], SPINE[index + 1]
    dx, dz = after[0] - x, after[2] - z
    x, y, z, size = (a + (b - a) * share for a, b in zip((x, y, z, size), after))
    out = size * math.sin(down) / math.hypot(dx, dz)
    return x + dz * out, (y + size * math.cos(down)) * FLAT, z - dx * out


def salamander() -> Grid:
    """Asleep along its terrace, its head turned to the field and its tail round to the front. x = 0 is the wall."""
    grid = Grid((0, 0, -70), (54, 26, 70), seed=61)
    y = grid.Y
    grid.Y = y / FLAT
    for (*a, ra), (*b, rb) in zip(SPINE, SPINE[1:]):
        grid.put(grid.limb(a, b, ra, rb), SKIN)
    grid.Y = y
    _leg(grid, (33, 9, 13), (18, 9))
    _leg(grid, (34, 9, -24), (20, -13))
    _leg(grid, (44, 9, 14), (45, 32))
    for along, down, size in SPOTS:
        for share, color in ((1, LAVA), (0.6, LAVA_LIGHT)):
            grid.put(grid.ball(_spot(along, down), (size * share,) * 3) & grid.full, color, glow=True)
    _head(grid)
    return grid


# The pterosaur

FINGER = ((31, 70), (41, 56), (46.5, 37), (47, 18), (44, 0))  # the bones of a wing from the wrist to the ground
ARM = ((4, 60), (15, 55), (31, 70))


def _membrane(grid: Grid) -> None:
    """What is left of the skin: a torn sail in the bend of each wing."""
    out, y = abs(grid.X), grid.Y
    hand = np.sign(grid.X)
    top = np.interp(out, [p[0] for p in ARM], [p[1] for p in ARM])
    edge = np.interp(y, [p[1] for p in FINGER[::-1]], [p[0] for p in FINGER[::-1]])
    long = np.round(3 + 0.6 * np.maximum(out - 6, 0) + 2.6 * waves(_blocks(out, 3), hand, 0.5, 14))
    wide = np.round(3 + 0.3 * np.maximum(y - 16, 0) + 2 * waves(_blocks(y, 3), hand, 0.4, 15))
    under = (out > 6) & (out < 32) & (y < top) & (y > top - long)
    beside = (y > 14) & (y < top) & (out < edge) & (out > edge - wide)
    torn = np.hypot(out - 33, y - 50) < 2.6
    sail = (under | beside) & ~torn & (abs(grid.Z - 0.5) < 0.6)
    grid.put(sail, "#b05a5c")
    grid.paint(sail & ~((y > top - long + 3) & under | (out > edge - wide + 3) & beside), "#8a4150")


def wings() -> Grid:
    """Its wings open over the path: each long finger comes down to the ground at one side."""
    grid = Grid((-56, 0, -16), (56, 82, 16), seed=62)
    _membrane(grid)
    for hand in (-1, 1):
        finger, arm = ([(hand * x, y) for x, y in line] for line in (FINGER, ARM))
        grid.put(_bone(grid, finger, 3.6, 2.9) & (abs(grid.Z) < 3), BONE)
        grid.put(_bone(grid, arm, 3.2, 3.2) & (abs(grid.Z) < 3), BONE)
        for (x, y), size in zip((*finger[:4], arm[1]), (6, 5, 4.8, 4.6, 4.8)):
            grid.put(grid.ball((x, y, 0), (size, size * 0.8, size)), BONE_DARK)
        for reach, up in ((3, 10), (9, 8), (13, 3)):
            tip = (hand * (31 + reach), 70 + up, 4)
            grid.put(grid.limb((hand * 32, 71, 3), tip, 2, 0.9), BASALT_DARK)
        for up, half, color in ((0, 9, BASALT), (1, 8, ASH_LIGHT), (2, 6, ASH_LIGHT)):
            grid.put(_slab(grid.X - hand * 44, grid.Z, half) & (grid.Y > up) & (grid.Y < up + 1), color)
    for index, z in enumerate(range(-13, 14, 5)):
        grid.put(grid.box((0, z), 57, (7, 6, 4)), BONE)
        grid.put(grid.box((0, z), 63, (2, 5, 3)), BONE_DARK)
        if 0 < index < 5:
            for hand in (-1, 1):
                rib = [(hand * a, b) for a, b in ((3, 60), (9.5, 57), (11, 51), (8, 45 + index))]
                grid.put(_bone(grid, rib, 1.5, 1.1) & (abs(grid.Z - z) < 1.1), BONE)
    grid.put(grid.box((0, 0), 58, (4, 4, 30)), BONE_DARK)
    return grid


def crested_skull() -> Grid:
    """The skull of the pterosaur, 68 long, half in the ash: its beak goes to +z and its crest, up and back."""
    grid = Grid((-13, 0, -36), (13, 40, 36), seed=63)
    x, y, z = abs(grid.X), grid.Y, grid.Z
    back = 34 - z  # from the tip of the beak
    wide = np.round(1.5 + 0.17 * back)
    low, high = np.round(3 + 0.17 * back), np.round(6 + 0.42 * back)
    beak = (z > 0) & (z < 34)
    grid.put(beak & (x < wide - 1) & (y < low - 2) & (z < 28), BONE_DARK)
    grid.put(beak & (x < wide) & (y > low) & (y < high - np.floor(x / 2)), BONE)
    grid.put((z > -3) & (z < 27) & (x < wide - 2) & (y < low + 1), INK)
    crest = (grid.limb((0, 13, 14), (0, 22, -2), 2.5, 7) | grid.limb((0, 22, -2), (0, 37, -34), 7, 2)) & (x < 2)
    grid.put(crest, "#d9773f")
    grid.put(grid.limb((0, 17.5, -2), (0, 33, -34), 5, 1.4) & (x < 3), BONE)
    grid.put(grid.ball((0, 13, -4), (9.5, 11, 10)), BONE)
    grid.put(grid.box((0, -3), 0, (15, 8, 9)), BONE_DARK)
    grid.paint(grid.ball((-9, 16, -3), (4, 4.4, 4.4)) | grid.ball((9, 16, -3), (4, 4.4, 4.4)), INK)
    hole = ((z - 10) / 5.5) ** 2 + ((y - 12.5 + 0.2 * (z - 10)) / 2.4) ** 2 < 1
    grid.paint(hole & (x > 2), INK)
    grid.paint(beak & (z > 25) & (y > low), "#d9773f")
    for up, half, long, color in ((0, 11, 15, ASH), (1, 10, 12, ASH_LIGHT), (2, 8.6, 10, ASH_LIGHT)):
        heap = (np.floor(x) / half) ** 2 + ((_blocks(z, 2) + 5) / long) ** 2 < 1
        grid.put(heap & (y > up) & (y < up + 1), color)
    return grid


# The gate


def _hex(x: np.ndarray, z: np.ndarray) -> np.ndarray:
    """A hexagon 10 wide and 8 deep round (0, 0)."""
    return (abs(z) < 4) & (abs(x) + abs(z) / 2 < 5)


def _tone(index: int) -> str:
    return (BASALT, BASALT_LIGHT, BASALT_PALE, BASALT_DARK)[index % 4]


def _vein(grid: Grid) -> np.ndarray:
    """The crack along the lintel: runs of 5 studs, joined where one is higher than the next."""
    starts = np.arange(-85, 85, 5)
    highs = np.round(55 + 9 * (1 - (starts / 84) ** 2) + 2.2 * waves(starts, 0 * starts, 0.35, 9))
    mask = np.zeros(grid.full.shape, bool)
    for start, high, after in zip(starts, highs, (*highs[1:], highs[-1])):
        mask |= (grid.X > start) & (grid.X < start + 5) & (abs(grid.Y - high) < 1)
        joint = (grid.X > start + 4) & (grid.X < start + 6)
        mask |= joint & (grid.Y > min(high, after) - 1) & (grid.Y < max(high, after) + 1)
    return mask


def basalt_gate() -> Grid:
    """Columns of basalt at both sides, more that hang, and a lintel of obsidian with cracks of lava."""
    grid = Grid(LOW, HIGH, seed=64)
    x, y, z = grid.X, grid.Y, grid.Z
    tall = ((60, 66, 49, 28), (54, 59, 38), (47, 55, 41, 20))
    for hand in (-1, 1):
        for row, heights in enumerate(tall):
            for index, high in enumerate(heights):
                a, b = 80 + index * 8 + (4 if row == 1 else 0), (row - 1) * 7
                high += 4 if hand > 0 and index % 2 else 0
                column = _hex(x - hand * a, z + b) & (y < high)
                grid.put(column, _tone(index + row * 2))
                grid.paint(column & (y > high - 1), ASH_LIGHT)
    a = _blocks(x, 6)
    low = np.round(50 + 9 * (1 - (a / 84) ** 2) + 1.4 * waves(a, 0 * a, 0.4, 3))
    high = low + 11 + np.round(1.5 * waves(a, 0 * a, 0.5, 6))
    for index in (-9, -8, -7, -6, -5, 5, 6, 7, 8, 9):
        foot = 88 - abs(index) * 7 - 4 * (index % 2)
        grid.put(_hex(x - index * 8, z) & (y > foot) & (y < 60), _tone(index))
    lintel = (abs(x) < 87) & (y > low) & (y < high) & (abs(z) < 8 - (y > high - 3) * 2)
    grid.put(lintel, OBSIDIAN)
    grid.paint(lintel & (np.floor(a / 6) % 3 == 0), OBSIDIAN_DARK)
    grid.paint(lintel & (y > high - 3), OBSIDIAN_LIGHT)
    grid.put(lintel & _vein(grid), LAVA, glow=True)
    for spot, high, lean in ((-66, 13, -3), (-40, 17, -2), (-14, 22, -1), (6, 27, 1), (30, 18, 2), (62, 14, 3)):
        foot = int(np.flatnonzero(grid.full[spot - LOW[0], :, 13])[-1])
        _spire(grid, (spot, 0), high, 9, (lean, 0), (OBSIDIAN_DARK, OBSIDIAN, OBSIDIAN_LIGHT), foot - 1)
    _lamps(grid, EMBER, (-64, -40, -16, 16, 40, 64))
    return grid


# The volcano

PEAK, MOUTH = 104, -506  # how high it is, and the z of the middle of its crater
# Its falls: x at the crater, x at the foot and the z where each ends.
RUNS = ((-15, -90, -400), (4, 25, -435), (19, 92, -400))


def _mountain(x: np.ndarray, z: np.ndarray) -> np.ndarray:
    """How high the volcano is over a point: steps of 7 studs, over two terraces like those of the sides."""
    a, b = _blocks(x, 5), _blocks(z, 5)
    turn = np.arctan2(b - MOUTH, a)
    out = np.hypot(a / 158, (b - MOUTH) / 112) * (1 + 0.07 * np.sin(turn * 7 + 1) + 0.05 * waves(a, b, 0.05, 7))
    share = np.clip((out - 0.15) / 0.85, 0, 1)
    # Each buttress has its steps at a height of its own.
    shift = np.array((0, 4, 2, 6, 1, 5, 3))[(np.floor(turn * 24 / math.pi) % 7).astype(int)]
    cone = np.ceil((PEAK * (1 - share) ** 1.8 - shift) / 7) * 7 + shift
    cone = np.where(out < 0.12, PEAK - 1, cone)
    foot = 6 + np.clip(np.floor((-400 - b) / 14), 0, 2) * 5 + np.round(waves(_blocks(x, 15), 0 * b, 0.04, 2))
    return np.maximum(cone, foot)


def volcano() -> Grid:
    """The volcano that closes the map, in the coordinates of the stage: only the side seen from the field."""
    grid = Grid((-160, 0, -530), (160, PEAK + 4, -400), seed=65)
    x, y, z = grid.X, grid.Y, grid.Z
    top = _mountain(x[:, 0, :], z[:, 0, :])[:, None, :]
    grid.put(y < top, BASALT)
    for low, color in ((14, BASALT_LIGHT), (30, "#594583"), (36, BASALT_PALE), (54, "#75505c"), (74, "#8a4643")):
        grid.paint(y > low + np.round(2.5 * waves(_blocks(x, 8), 0 * x, 0.06, 5)), color)
    grid.paint(grid.tops(), ASH_LIGHT)
    for start, end, last in RUNS:
        share = np.clip((_blocks(z, 5) - MOUTH - 14) / (last - MOUTH - 14), 0, 1)
        off = abs(x - _blocks(start + (end - start) * share**0.9, 2))
        wide = 5 + np.round(4 * share)
        bed = grid.full & (z > MOUTH) & (z < last)
        grid.paint(bed & (off < wide + 3), BASALT_DARK)
        grid.put(bed & (off < wide), LAVA, glow=True)
        grid.put(bed & (off < wide - 3), LAVA_LIGHT, glow=True)
    mouth = np.hypot(_blocks(x, 5) / 158, (_blocks(z, 5) - MOUTH) / 112) < 0.13
    grid.put(grid.full & mouth & (y > PEAK - 12), LAVA_LIGHT, glow=True)
    return grid


def plume() -> Grid:
    """The smoke over the crater, in cubes of 4 studs, that leans to the east with the wind."""
    grid = Grid((-32, 92, -548), (164, 220, -464), seed=66)
    x, y, z = (_blocks(axis, 4) for axis in (grid.X, grid.Y, grid.Z))
    rough = 0.3 * np.sin(x * 0.31 + 1) * np.sin(y * 0.27 + 2) * np.sin(z * 0.3)
    balls = ((0, 104, 15), (3, 122, 20), (16, 142, 25), (42, 160, 29), (78, 172, 27), (112, 181, 21), (138, 188, 13))
    for index, (a, b, size) in enumerate(balls):
        far = ((x - a) / size) ** 2 + ((y - b) / (size * 0.8)) ** 2 + ((z - MOUTH) / size) ** 2 + rough
        color = ("#c25a3c", "#93505a", "#7a5566", "#6f5468", "#6f5468", "#7a5c6d", "#7a5c6d")[index]
        grid.put(far < 1, color)
    return grid


# What stands in the margins


def columns(heights: Sequence[int], seed: int) -> Grid:
    """A clump of basalt columns, the first in the middle and the others round it."""
    grid = Grid((-14, 0, -13), (14, max(heights) + 1, 13), seed=seed)
    spots = ((0, 0), (8, 3), (-8, -3), (3, -8), (-4, 8), (-9, 5), (9, -5))
    for index, ((a, b), high) in enumerate(zip(spots, heights)):
        column = _hex(grid.X - a, grid.Z - b) & (grid.Y < high)
        grid.put(column, _tone(index + 1))
        grid.paint(column & (grid.Y > high - 1), ASH_LIGHT)
    return grid


def smoker() -> Grid:
    """A small cone with lava in its mouth and a bit of smoke."""
    grid = Grid((-11, 0, -11), (11, 27, 11), seed=68)
    for up, (half, color) in enumerate(((10, BASALT_LIGHT), (8, BASALT), (6, BASALT_LIGHT), (4, "#6e3f48"))):
        grid.put(_slab(grid.X, grid.Z, half) & (grid.Y > up * 3) & (grid.Y < up * 3 + 3), color)
    grid.put(grid.full & (abs(grid.X - 1) < 1.1) & (grid.Z < 0), LAVA, glow=True)
    grid.put(grid.box((0, 0), 11, (4, 2, 4)), LAVA_LIGHT, glow=True)
    for (a, b), y, size, color in (
        ((0, 0), 13, 3, "#93505a"),
        ((1, 1), 15, 5, "#7a5c6d"),
        ((3, 1), 19, 6, "#8d7080"),
        ((6, 2), 24, 3, "#8d7080"),
    ):
        grid.put(grid.box((a + size % 2 / 2, b + size % 2 / 2), y, (size, size, size)), color)
    return grid


def fire_nest() -> Grid:
    """A nest of charred branches with three eggs that have fire in them."""
    grid = Grid((-11, 0, -11), (11, 11, 11), seed=69)
    x, z = grid.X, grid.Z
    for up, (half, color) in enumerate(((9, CHAR), (10, CHAR_LIGHT), (10, CHAR), (9, "#7a4a48"))):
        ring = _slab(x, z, half) & ~_slab(x, z, 6)
        grid.put(ring & (grid.Y > up) & (grid.Y < up + 1), color)
    grid.put(_slab(x, z, 6) & (grid.Y < 1), EMBER, glow=True)
    for (a, b), size, shell in (((-3, -1), 4, "#a33a3f"), ((4, -2), 3, "#efd3a4"), ((2, 4), 3.4, "#7657b0")):
        egg = grid.ball((a, size * 1.35, b), (size, size * 1.5, size))
        grid.put(egg, shell)
        for u, v, w in ((0, 2.1, -1), (-1, 1.2, 0), (0.9, 1.1, -0.7), (-0.3, 0.9, 1), (0.8, 1.7, 0.7)):
            spot = grid.ball((a + u * size, v * size, b + w * size), (1.8, 1.8, 1.8))
            grid.put(egg & spot, LAVA_LIGHT, glow=True)
    for hand in (-1, 1):
        for a, b, high in ((9, -4, 8), (8.5, 7, 6)):
            grid.put(grid.box((hand * a, b * hand), 0, (2, high, 2)), OBSIDIAN)
    return grid


def shards() -> Grid:
    """Big splinters of obsidian; one of them glows."""
    grid = Grid((-10, 0, -10), (10, 22, 10), seed=70)
    grid.put(_slab(grid.X, grid.Z, 8) & (grid.Y < 1), BASALT_DARK)
    violet = (OBSIDIAN_DARK, OBSIDIAN, OBSIDIAN, OBSIDIAN_LIGHT)
    _spire(grid, (0, 1), 20, 7, (1, 0), violet)
    _spire(grid, (-5, -2), 13, 5, (-2, 0), violet)
    _spire(grid, (5, -3), 10, 5, (2, -1), violet)
    _spire(grid, (0, -6), 7, 3, (0, -1), (VIOLET,), glow=True)
    _spire(grid, (-4, 5), 6, 3, (-1, 1), (LAVA,), glow=True)
    return grid


def _leaves(grid: Grid, x: float, y: float, z: float, lots: Sequence[Sequence[float]]) -> None:
    """Uneven blocks of leaves round a point: how far from it each is, its size and its tone."""
    for dx, dy, dz, wide, high, deep, tone in lots:
        color = (LEAF_DEEP, LEAF, LEAF_LIGHT)[int(tone)]
        grid.put(grid.box((x + dx, z + dz), y + dy, (wide, high, deep)), color)


# The lots of leaves at the end of a branch: a big one and a small one.
BIG = (
    (0, 0, 0, 7, 4, 6, 1),
    (-3, -1, 2, 4, 3, 5, 0),
    (3, 1, -2, 5, 4, 4, 1),
    (0, 4, 0, 4, 2, 3, 2),
    (3, 5, -2, 2, 1, 2, 2),
)
LITTLE = ((0, 0, 0, 5, 3, 4, 1), (2, -1, 2, 3, 3, 3, 0), (-1, 3, 0, 3, 1, 2, 2))


def ember_tree() -> Grid:
    """A charred tree whose bent branches show between uneven lots of red leaves."""
    grid = Grid((-13, -2, -11), (13, 27, 11), seed=71)
    for (x, z), y, size in (((0, 0), -2, (4, 11, 4)), ((1, 0), 9, (3, 5, 3)), ((2, -1), 14, (2, 4, 2))):
        grid.put(grid.box((x, z), y, size), CHAR)
    for (x, z), y, size in (
        ((-4, 0), 8, (7, 2, 2)),
        ((-8, 1), 9, (2, 4, 2)),
        ((5, 1), 11, (6, 2, 2)),
        ((7, 4), 11, (2, 3, 5)),
        ((1, -4), 6, (2, 1, 6)),
        ((1, -7), 6, (2, 3, 1)),
    ):
        grid.put(grid.box((x, z), y, size), CHAR_LIGHT)
    _leaves(grid, 2, 18, -1, BIG)
    _leaves(grid, -8, 13, 1, LITTLE)
    _leaves(grid, 7, 14, 5, LITTLE[:2])
    grid.put(grid.box((1, -7.5), 9, (3, 2, 3)), LEAF)
    return grid


def small_tree() -> Grid:
    """A young one that leans, with its leaves to one side."""
    grid = Grid((-8, -2, -8), (10, 18, 8), seed=81)
    for (x, z), y, size in (((0, 0), -2, (2, 8, 2)), ((1, 0), 6, (2, 4, 2)), ((2, 1), 9, (2, 3, 2))):
        grid.put(grid.box((x, z), y, size), CHAR)
    grid.put(grid.box((-2, 0), 5, (4, 1, 1)), CHAR_LIGHT)
    grid.put(grid.box((-4, 0), 5, (1, 3, 1)), CHAR_LIGHT)
    crown = ((0, 0, 0, 5, 4, 4, 1), (-2, -1, 2, 3, 3, 3, 0), (3, 1, -1, 3, 3, 3, 1), (0, 4, 0, 3, 1, 2, 2))
    _leaves(grid, 3, 11, 1, crown)
    _leaves(grid, -4, 8, 0, ((0, 0, 0, 3, 2, 4, 1), (0, 2, 0, 2, 1, 2, 2)))
    return grid


def bare_tree() -> Grid:
    """A charred tree without leaves, with embers at the ends of its branches."""
    grid = Grid((-8, -2, -8), (8, 18, 8), seed=72)
    grid.put(grid.box((0, 0), -2, (2, 13, 2)), CHAR)
    for a, b, y, long in ((-1, 0, 7, 5), (1, 0, 9, 6), (0, 1, 8, 5)):
        grid.put(grid.box((a * long / 2, b * long / 2), y, (abs(a) * long + 1, 1, abs(b) * long + 1)), CHAR)
        grid.put(grid.box((a * long, b * long), y, (1, 4, 1)), CHAR_LIGHT)
        grid.put(grid.box((a * long, b * long), y + 4, (1, 1, 1)), LAVA, glow=True)
    grid.put(grid.box((0.5, 0.5), 11, (1, 4, 1)), CHAR_LIGHT)
    grid.put(grid.box((0.5, 0.5), 15, (1, 1, 1)), LAVA, glow=True)
    grid.put(grid.box((0, 0), 2, (2, 1, 2)), LAVA, glow=True)
    return grid


# What lies in the field


def lantern() -> Grid:
    """A bent bone with a lamp of fire, over the heads."""
    grid = Grid((-3, 0, -2), (6, 14, 2), seed=73)
    grid.put(grid.box((0, 0), 0, (4, 1, 4)), BASALT_DARK)
    grid.put(grid.box((0.5, 0.5), 1, (1, 11, 1)), BONE)
    grid.put(grid.box((2, 0.5), 11, (4, 1, 1)), BONE)
    grid.put(grid.box((0.5, 0.5), 12, (1, 1, 1)), OBSIDIAN_LIGHT)
    grid.put(grid.box((3.5, 0.5), 10, (3, 1, 3)), IRON)
    grid.put(grid.box((3.5, 0.5), 7, (3, 3, 3)), EMBER, glow=True)
    return grid


def flowers(petal: str, tip: str, heart: str, seed: int, lift: float) -> Grid:
    """Open flowers of many heights with four long petals, whose tips rise `lift` studs, and some buds."""
    grid = Grid((-7, 0, -7), (7, 4, 7), cell=0.5, seed=seed)
    for index, (x, z) in enumerate(_spots(seed, 6, apart=3.2)):
        high = (1, 2.5, 1.5, 0.5, 2, 1)[index]
        a, b = x + 0.25, z + 0.25
        grid.put(grid.box((a, b), 0, (0.5, high, 0.5)), "#6b5a3c")
        if index > 3:
            grid.put(grid.box((a, b), high, (0.5, 0.5, 0.5)), petal)
            continue
        grid.put(grid.box((a, b), high, (1.5, 0.5, 0.5)), petal)
        grid.put(grid.box((a, b), high, (0.5, 0.5, 1.5)), petal)
        for u, v in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            grid.put(grid.box((a + u, b + v), high, (0.5, 0.5 + lift, 0.5)), tip)
        grid.put(grid.box((a, b), high + 0.5, (0.5, 0.5, 0.5)), heart, glow=True)
    return grid


def red_grass() -> Grid:
    """Tufts of dry red grass."""
    grid = Grid((-6, 0, -6), (6, 3, 6), cell=0.5, seed=76)
    for index, (x, z) in enumerate(_spots(76, 5, apart=3)):
        for a, b, high in ((-0.75, 0.25, 1.5), (-0.25, 0.25, 2.5), (0.25, -0.25, 1.5), (0.75, -0.75, 1)):
            grid.put(grid.box((x + a, z + b), 0, (0.5, high, 0.5)), "#d0563a" if index % 2 else "#a83c3c")
    return grid


def mushrooms() -> Grid:
    """Low mushrooms; the cap of some is an ember."""
    grid = Grid((-6, 0, -6), (6, 2, 6), cell=0.5, seed=77)
    for index, (x, z) in enumerate(_spots(77, 6, apart=3)):
        wide = 2 if index % 2 else 1.5
        a, b = (x, z) if wide == 2 else (x + 0.25, z + 0.25)
        lit = index % 3 == 0
        grid.put(grid.box((a, b), 0, (wide - 1, 1, wide - 1)), BONE)
        grid.put(grid.box((a, b), 1, (wide, 0.5, wide)), LAVA if lit else LEAF, glow=lit)
        grid.put(grid.box((a, b), 1.5, (wide - 1, 0.5, wide - 1)), LAVA_LIGHT if lit else LEAF_LIGHT, glow=lit)
    return grid


def chips() -> Grid:
    """Thin splinters of obsidian that come out of the ash; two of them glow."""
    grid = Grid((-5, 0, -5), (5, 6, 5), seed=78)
    for index, (x, z) in enumerate(_spots(78, 6, 3.6, 2.2)):
        high = (5, 2, 3, 4, 2, 3)[index]
        lit = index in (1, 2)
        grid.put(grid.box((x, z), 0, (1, high, 1)), VIOLET if lit else OBSIDIAN, glow=lit)
    return grid


def old_bones() -> Grid:
    """Small bones half in the ash."""
    grid = Grid((-6, 0, -5), (6, 1.5, 5), cell=0.5, seed=79)
    for (x, z), wide, long in (((-2, -2), 6, 1), ((2.5, 1.5), 1, 5)):
        grid.put(grid.box((x, z), 0, (wide, 1, long)), BONE)
        for hand in (-1, 1):
            end = (x + hand * wide / 2, z) if wide > long else (x, z + hand * long / 2)
            grid.put(grid.box(end, 0, (1.5, 1, 2) if wide > long else (2, 1, 1.5)), BONE_DARK)
    for step in range(3):
        grid.put(grid.box((-4 + step * 1.5, 2.5), 0, (0.5, 1.5, 2)), BONE)
    return grid


def ash_heap() -> Grid:
    """Two small uneven cones of ash, one against the other, with a couple of embers."""
    grid = Grid((-5, 0, -4), (5, 3, 4), cell=0.5, seed=80)
    tones = (BASALT_LIGHT, ASH_LIGHT, ASH_LIGHT, "#a08d8b", "#a08d8b")
    big = ((0, 0, 4.5, 4), (0.25, -0.25, 3.5, 2.5), (0, 0, 2, 2), (0, 0, 1, 1), (0, 0, 1, 1), (0.25, 0.25, 0.5, 0.5))
    little = ((-2.5, 1.5, 3, 2.5), (-2.5, 1.5, 2, 1.5), (-2.25, 1.75, 0.5, 1))
    for cone in (big, little):
        for up, (x, z, wide, deep) in enumerate(cone):
            layer = grid.box((x, z), up / 2, (wide, 0.5, deep))
            if wide > 2:
                layer = layer & ~((abs(grid.X - x) > wide / 2 - 0.6) & (abs(grid.Z - z) > deep / 2 - 0.6))
            grid.put(layer, tones[min(up, 4)])
    for x, y, z in ((0.75, 1, -0.75), (-1.25, 0.5, -1.25), (-2.75, 0.5, 0.75)):
        grid.put(grid.box((x, z), y, (0.5, 0.5, 0.5)), LAVA, glow=True)
    return grid


WING_FEET = tuple(Box((hand * 45, 7, 0), (7, 14, 6)) for hand in (-1, 1))
GATE_FEET = tuple(Box((hand * 93, 7, 0), (34, 14, 20)) for hand in (-1, 1))
SKULL_SOLIDS = (Box((0, 6, -4), (17, 12, 18)), Box((0, 5, 16), (9, 10, 24)))

PIECES = (
    Piece("VolcanoFloorNear", "giant", "base", partial(ground, 0, -200)),
    Piece("VolcanoFloorFar", "giant", "base", partial(ground, -200, -400)),
    Piece("VolcanoSideWest", "giant", "slope", partial(slope, False)),
    Piece("VolcanoSideEast", "giant", "slope", partial(slope, True)),
    Piece("VolcanoCone", "giant", "slope", volcano),
    Piece("VolcanoPlume", "giant", "slope", plume),
    Piece("GateVolcano", "giant", "center", basalt_gate, solids=GATE_FEET, passage=WAY),
    Piece("Salamander", "giant", "slope", salamander),
    Piece("PterosaurWings", "giant", "center", wings, WING_FEET, passage=Box((0, 6, 0), (60, 12, 32)), quiet=True),
    Piece("PterosaurSkull", "giant", "margin", crested_skull, solids=SKULL_SOLIDS, quiet=True),
    Piece("BasaltColumns", "medium", "margin", partial(columns, (24, 18, 14, 10, 6), 67), _solid(22, 14, 18)),
    Piece("BasaltStubs", "small", "margin", partial(columns, (9, 6, 4), 67), _solid(20, 6, 12)),
    Piece("SmokeCone", "medium", "margin", smoker, solids=_solid(18, 10, 18)),
    Piece("FireNest", "medium", "margin", fire_nest, solids=_solid(18, 8, 18)),
    Piece("ObsidianShards", "small", "margin", shards, solids=_solid(13, 10, 12)),
    Piece("EmberTree", "medium", "margin", ember_tree, _solid(4, 14, 4), buried=-2),
    Piece("EmberTreeSmall", "small", "margin", small_tree, _solid(3, 10, 3), buried=-2),
    Piece("CharredTree", "small", "margin", bare_tree, _solid(3, 10, 3), buried=-2),
    Piece("VolcanoLantern", "small", "field", lantern, room=2),
    Piece("FireFlowers", "small", "field", partial(flowers, "#f2622a", "#ffb03a", LAVA_LIGHT, 74, 0.5), room=5),
    Piece("AshBells", "small", "field", partial(flowers, "#a26be0", "#d9b3ff", LAVA_LIGHT, 75, 0), room=5),
    Piece("RedGrass", "small", "field", red_grass, room=5),
    Piece("EmberMushrooms", "small", "field", mushrooms, room=5),
    Piece("ObsidianChips", "small", "field", chips, room=4),
    Piece("VolcanoBones", "small", "field", old_bones, room=5),
    Piece("AshHeap", "small", "field", ash_heap, room=5),
)
