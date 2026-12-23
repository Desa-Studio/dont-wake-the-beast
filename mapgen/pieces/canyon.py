"""Canyon: the graveyard of the dragon, in walls of coloured rock.

The dragon sleeps in a cave of the west wall and looks at the field. Its three pieces share one middle and
go at the same point, `DRAGON_AT`. The floor, the slopes and the cave use the coordinates of the stage.
"""

from __future__ import annotations

import math
from copy import deepcopy
from functools import lru_cache, partial

import numpy as np

from .. import stage
from ..piece import Box, Piece
from ..voxels import Grid
from .colors import BONE, BONE_DARK, IRON, STRAW, WOOD, WOOD_DARK
from .gates import BANDS
from .land import waves

SAND = ("#dfa468", "#d69a5e", "#e8b078")
PATH = ("#f0cf98", "#e6c28a")
GOUGE, GOUGE_RIM = "#b9743f", "#edc08c"
LEDGE, RISE, FIRST = 17, 13, 12  # how deep a terrace of the walls is, how high, and the lowest one
DRAGON_AT = (-201, 0, -343)
CAVE = (-284, -398, -281)  # its back and its two sides
CAVE_AT = -340  # the middle of its mouth, where a branch of the path ends
FOSSILS = ((-1, -44), (-1, -204), (1, -96), (1, -150), (1, -300))  # the side and the z of each ammonite
CLAWED = ((-46, -84, 1), (40, -58, -1), (-44, -214, -1), (-52, -284, 1), (46, -340, 1), (-46, -372, -1))


# --- the ground and the walls ------------------------------------------------------------------------


def _marks(grid: Grid) -> None:
    """Where giant claws scratched the ground, and the branch of the path that goes to the cave."""
    x, z = grid.X, grid.Z
    branch = abs(z - CAVE_AT - 3 * np.sin(x * 0.09)) - 6 - 0.6 * waves(x, z, 0.16, 8)
    grid.paint((branch < 0) & (x < stage.way(z)), PATH[0])
    for a, b, lean in CLAWED:
        for finger in range(-1, 2):
            along = (z - b) / (11 - 2 * abs(finger))
            off = abs(x - a - finger * 5 - lean * 5 * along - 1.5 * along**2)
            grid.paint((abs(along) < 1.12) & (off < 2.6 * (1.12 - abs(along)) + 0.7), GOUGE_RIM)
            grid.paint((abs(along) < 1) & (off < 1.9 * (1 - abs(along)) + 0.5), GOUGE)


def ground(near: float, far: float) -> Grid:
    return stage.floor(near, far, SAND, PATH, paint=_marks)


def _coarse(axis: np.ndarray, size: int = 2) -> np.ndarray:
    """`axis` in steps of `size` studs: what is modelled with it has far fewer faces along that way."""
    return (np.floor(axis / size) + 0.5) * size


def _steps(_: np.ndarray, x: np.ndarray, z: np.ndarray) -> np.ndarray:
    """The terraces, with an edge that breaks every 4 studs. By a fossil and on some spurs the wall goes up
    two of them at once."""
    side = np.sign(x)
    away = abs(x) - stage.HALF + np.round(waves(_coarse(x, 4), _coarse(z, 4), 0.12, 9)) * 1.5
    away = np.maximum(away, 0.5)
    spur = np.sin(z * 0.043 + side * 1.3) * np.sin(z * 0.017 + side) > 0.42
    for hand, middle in FOSSILS:
        spur = spur | ((side == hand) & (abs(z - middle) < 17))
    level = np.minimum(np.floor((away + LEDGE * spur) / LEDGE), 5)
    return FIRST + level * RISE


def wall(east: bool, near: float, far: float) -> Grid:
    return stage.side(east, near, far, _steps, BANDS, ("#d98350", "#c9693c"), tall=84)


def cave() -> Grid:
    """The west wall from z = -270 on, open to the field, with sand where the dragon lies."""
    back, far, near = CAVE
    grid = Grid((back - 6, -1, -stage.LONG), (-stage.HALF, 84, -270), seed=9)
    x, z = grid.X[:, 0, :], grid.Z[:, 0, :]
    top = _steps(x, x, z)[:, None, :]
    grid.put(grid.Y < top, BANDS[0])
    for index, color in enumerate(BANDS):
        grid.paint(np.floor(grid.Y / 3) % len(BANDS) == index, color)
    grid.paint(grid.tops(), "#d98350")
    rough = np.round(1.8 * np.sin(_coarse(grid.X, 6) * 0.13) + 1.4 * np.sin(_coarse(grid.X, 6) * 0.31))
    mouth = 5 * np.clip((grid.X + 112) / 12, 0, 1)  # it opens towards the field
    deep = grid.X > back + np.round(2 * np.sin(_coarse(grid.Z, 6) * 0.17))
    inside = deep & (grid.Z > far + abs(rough) * 0.6) & (grid.Z < near + rough + mouth)
    grid.cut(inside & (grid.Y > 0))
    grid.paint(inside & (grid.Y < 0), SAND[0])
    grid.paint(inside & (grid.Y < 0) & (waves(grid.X, grid.Z, 0.05, 30) > 0.75), SAND[1])
    return grid


# --- the dragon --------------------------------------------------------------------------------------

SCALE = 1.06  # how much bigger than the numbers below the dragon is
HIDE, PLATE, BELLY, SKIN = "#8f3f34", "#c9583a", "#e6b878", "#e07b3c"
NECK = ((6, 34, -10), (20, 48, -20), (38, 46, -26), (52, 30, -22), (56, 14, -8))
TAIL = ((-44, 10, 24), (-34, 8, 40), (-6, 7, 46), (24, 6, 47), (48, 5, 42), (62, 4, 34))
SPIKES = ((-20, 49, -2), (-8, 48, -5), (4, 49, -10), (16, 60, -18), (30, 62, -24), (44, 53, -26), (54, 40, -22))


def _wing(grid: Grid, side: int) -> np.ndarray:
    """A folded wing: an arm of bone and hide, and the skin under it cut in points."""
    x, y = grid.X, grid.Y
    before = grid.full.copy()
    top = 30 + 38 * np.sin(np.clip((x + 62) / 74, 0, 1) * np.pi) ** 0.7
    off = abs(grid.Z - side * (35 + 0.2 * (2 - x)))
    fold = abs(np.sin((x + 60) * 0.135))
    sheet = (off < 1.5) & (x > -60) & (x < 10) & (y < top)
    grid.put(sheet & (y > 8 + 9 * fold), SKIN)
    grid.put(sheet & (fold < 0.16) & (y > 5), HIDE)
    grid.put((off < 3) & (x > -61) & (x < 11) & (abs(y - top) < 2.6), HIDE)
    grid.put(grid.limb((-25, 66, side * 40), (-25, 76, side * 42), 2.4, 0.8), BONE)
    return grid.full & ~before


def _face(grid: Grid) -> None:
    """The head on the ground, asleep: horns, teeth and the fire that shows in its nose."""
    grid.put(grid.ball((60, 11, 4), (15, 10, 12)), HIDE)
    grid.put(grid.ball((76, 8, 8), (14, 7, 9)), HIDE)
    grid.put(grid.ball((76, 3.5, 8), (13, 4, 8.4)), BELLY)
    grid.put(grid.ball((62, 18, 4), (10, 4, 8)), PLATE)
    for side in (-1, 1):
        grid.paint(grid.ball((68, 14, 5 + side * 9.6), (6.4, 1.5, 4)), "#2a1c1a")
        nose = (grid.X > 82) & (abs(grid.Y - 9.4) < 1) & (abs(grid.Z - 8 - side * 3.6) < 1)
        grid.put(grid.full & nose, "#ff6a18", glow=True)
        horn = [(54, 18, 4 + side * 8), (44, 26, 4 + side * 14), (30, 30, 4 + side * 19), (18, 28, 4 + side * 22)]
        grid.put(grid.curve(horn, 3.6, 0.9), BONE)
        small = [(60, 16, 4 + side * 11), (52, 18, 4 + side * 18), (44, 17, 4 + side * 22)]
        grid.put(grid.curve(small, 2, 0.8), BONE)
        for x in range(66, 88, 4):
            tooth = (abs(grid.X - x) < 1) & (abs(grid.Z - 8 - side * (8.6 - 0.18 * (x - 66))) < 0.6)
            grid.put(tooth & (grid.Y > 4) & (grid.Y < 7), BONE)


@lru_cache(maxsize=1)
def _dragon() -> tuple[Grid, np.ndarray]:
    """The whole dragon, looking at +x, and which cubes of it are its wings."""
    grid = Grid((-68, 0, -56), (98, 86, 62), seed=13)
    grid.X = _coarse(grid.X)
    grid.X, grid.Y, grid.Z = (axis / SCALE for axis in (grid.X, grid.Y, grid.Z))
    x, y, z = grid.X, grid.Y, grid.Z
    grid.put(grid.ball((-12, 16, 0), (42, 32, 34)), HIDE)
    grid.put(grid.ball((8, 10, 0), (26, 17, 26)), BELLY)
    grid.put(grid.curve(NECK, 15, 8), HIDE)
    grid.put(grid.curve([(a + 4, b - 4, c + 1) for a, b, c in NECK[1:]], 8, 5), BELLY)
    grid.put(grid.curve(TAIL, 10, 3), HIDE)
    grid.put(grid.ball((66, 4, 30), (9, 2.6, 7)), PLATE)
    for a, b, c in SPIKES:
        grid.put(grid.limb((a, b - 5, c), (a - 5, b + 6, c), 3.6, 0.7), PLATE)
    for index, (a, b, c) in enumerate(TAIL[1:-1], 1):
        grid.put(grid.limb((a, b + 5, c), (a - 3, b + 14 - index, c), 3, 0.7), PLATE)
    for side in (-1, 1):
        grid.put(grid.ball((30, 5, side * 26), (16, 8, 9)), HIDE)
        for toe in (-5, 0, 5):
            grid.put(grid.limb((42, 3, side * 26 + toe), (50, 0, side * 26 + toe), 2.4, 1), BONE)
    _face(grid)
    grid.cut(x < -16)  # nobody sees its back
    wings = _wing(grid, -1) | _wing(grid, 1)
    grid.cut((x < -34) & (z < 0))  # nor the end of the wing behind its neck
    return grid, wings


def dragon(part: str) -> Grid:
    """One of the pieces of the dragon: its `wing`s, its `head` with the neck, or its `body`."""
    whole, wings = _dragon()
    grid = deepcopy(whole)
    front = whole.X > 36
    grid.cut({"wing": ~wings, "head": wings | ~front, "body": wings | front}[part])
    return grid


# --- the bones ---------------------------------------------------------------------------------------

HORN, HORN_DARK = "#d9a06a", "#3a2a26"


def claw() -> Grid:
    """The bones of a giant hand planted over the path: its wrist at -x and its nails at +x."""
    grid = Grid((-57, 0, -46), (48, 50, 46), seed=17)
    grid.Z = _coarse(grid.Z)
    grid.put(grid.curve([(-48, 0, 0), (-42, 14, 0), (-32, 22, 0)], 8, 6.5), BONE)
    grid.put(grid.ball((-29, 24, 0), (9, 7, 12)), BONE)
    for z in (-33, -11, 11, 33):
        high = 43 - abs(z) * 0.16
        bones = [(-27, 25, z * 0.22), (-10, high - 4, z * 0.55), (12, high, z * 0.85), (29, high - 14, z)]
        bones += [(36, 13, z * 1.04), (35, -1, z * 1.06)]
        for index in range(4):
            grid.put(grid.limb(bones[index], bones[index + 1], 3.1 - 0.25 * index, 2.9 - 0.25 * index), BONE)
        for joint in bones[1:5]:
            grid.put(grid.ball(joint, (4, 4, 4)), BONE_DARK)
        a, b, c = bones[4]
        grid.put(grid.limb((a, b - 2, c), bones[5], 3.9, 1.5), "#5a4038")
    grid.put(grid.curve([(-30, 22, -8), (-24, 26, -26), (-20, 12, -38), (-20, -1, -41)], 3.2, 1.4), BONE)
    return grid


def horned() -> Grid:
    """A skull with three horns and a frill, sunk in the sand. It looks at +z."""
    grid = Grid((-34, 0, -14), (34, 52, 44), seed=16)
    grid.Y, grid.Z = grid.Y + 3, _coarse(grid.Z)
    x, y = grid.X, grid.Y
    frill = grid.ball((0, 22, -4), (27, 24, 4.6))
    grid.put(frill, BONE)
    turn = np.arctan2(y - 22, x)
    grid.paint(frill & (abs(np.sin(turn * 5)) < 0.16) & (np.hypot(x, y - 22) > 12), BONE_DARK)
    for angle in np.linspace(-0.2, 3.34, 11):
        grid.put(grid.ball((27 * math.cos(angle), 22 + 24 * math.sin(angle), -4), (3.2, 3.2, 3)), HORN)
    for side in (-1, 1):
        grid.cut(grid.ball((side * 13, 30, -4), (5, 6, 9)))
    grid.put(grid.ball((0, 13, 6), (12, 12, 14)), BONE)
    grid.put(grid.ball((0, 8, 20), (8, 8, 10)), BONE)
    grid.put(grid.limb((0, 8, 27), (0, 3, 34), 5, 1.6), BONE_DARK)
    grid.put(grid.limb((0, 16, 20), (0, 25, 27), 3.4, 0.9), HORN)
    for side in (-1, 1):
        grid.paint(grid.ball((side * 10, 15, 11), (3.6, 3.6, 4)), HORN_DARK)
        horn = [(side * 8, 21, 8), (side * 12, 29, 18), (side * 13, 40, 26), (side * 12, 48, 30)]
        grid.put(grid.curve(horn, 4, 1), HORN)
    return grid


SUNK = 2  # how far an ammonite goes into the face of the wall


def ammonite() -> Grid:
    """A fossil shell in the face of a wall, towards +x: its first `SUNK` studs are inside the rock. It leans
    back into it, and a lip of rock, in the bands of the wall, still covers a piece of its rim."""
    grid = Grid((0, 0, -15), (4, 25, 15), seed=18)
    x, y, z = grid.X, grid.Y - 13.5, grid.Z
    away, turn = np.hypot(y, z), np.arctan2(y, z)
    out = SUNK + (grid.Y < 15)  # how far the hollows of the shell come: none past the wall in its upper half
    coil = (away - turn / (2 * np.pi) * 4.2) % 4.2
    covered = away > 8.4 + 1.4 * np.cos(_coarse(turn, 0.4) * 5)
    covered = covered & (np.cos(turn + 0.7) > 0.45)
    shell = (away < 11) & ~covered
    grid.put(shell & (x < out), "#b98a5c")
    ridge = shell & (coil > 1.1)
    grid.put(ridge & (x < out + 1), BONE)
    grid.paint(ridge & (abs(np.sin(turn * 4)) < 0.12), BONE_DARK)
    lip = (covered & (away < 12.6)) | ((away > 11) & (away < 12.4) & (np.sin(_coarse(turn, 0.5) * 3) > 0.2))
    grid.put(lip & (x < SUNK + 1 + covered), BANDS[0])
    for index, color in enumerate(BANDS):
        grid.paint(lip & (np.floor(grid.Y / 3) % len(BANDS) == index), color)
    return grid


def bone_heap() -> Grid:
    """What is left of a beast: a row of thin ribs that come out of the sand, and loose bones."""
    grid = Grid((-7, 0, -5), (7, 5, 5), cell=0.5, seed=23)
    grid.put(grid.box((0, 0), 0, (11, 1, 1)), BONE_DARK)
    for index, x in enumerate((-4, -1.5, 1, 3.5)):
        wide, tall = (2.6, 3.4, 3.2, 2.4)[index], (3, 4, 3.5, 2.5)[index]
        ring = np.sqrt((grid.Z / wide) ** 2 + (grid.Y / tall) ** 2)
        grid.put((abs(grid.X - x - 0.25) < 0.3) & (ring < 1) & (ring > 0.72), BONE)
    for a, b in (((-6, 0.5, 3.6), (-1.6, 0.5, 4.4)), ((2, 0.5, -4.2), (6, 0.5, -2.6))):
        grid.put(grid.limb(a, b, 0.5, 0.5) & (grid.Y < 1), BONE)
        for end in (a, b):
            grid.put(grid.box((end[0], end[2]), 0, (1.5, 1, 1.5)), BONE)
    return grid


# --- rocks, crystals and what grows ------------------------------------------------------------------


def hoodoo(seed: int, tall: int) -> Grid:
    """A chimney of rock in bands, with a wide stone on top."""
    grid = Grid((-9, 0, -9), (9, tall, 9), seed=seed)
    x, z = abs(grid.X), abs(grid.Z)
    away = np.maximum(np.maximum(x, z), (x + z) * 0.72)
    for layer in range(-(-tall // 3)):
        share = (layer * 3 + 1.5) / tall
        r = 5 + 1.3 * math.sin(layer * 1.7 + seed) + (2.2 if 0.76 < share < 0.92 else 0) + (1 if layer == 0 else 0)
        r -= 1.2 if 0.55 < share < 0.76 else 0
        grid.put((away < r) & (np.floor(grid.Y / 3) == layer), BANDS[layer % len(BANDS)])
    return grid


def crystal(light: str, deep: str, seed: int) -> Grid:
    """A bunch of crystals that shine."""
    grid = Grid((-6, -1, -6), (6, 15, 6), seed=seed)
    flip = 1 if seed % 2 else -1
    for index, (a, b, h) in enumerate(((0, 0, 13), (3, 1, 8), (-3, 1, 7), (1, -3, 6), (-1, 3, 5))):
        a, b = a * flip, b * flip
        color = light if index % 2 == 0 else deep
        grid.put(grid.limb((a * 0.5, -1, b * 0.5), (a, h, b), 1.8, 0.7), color, glow=True)
    grid.cut(grid.Y < 0)
    return grid


def nest() -> Grid:
    """A nest of dry branches with three giant eggs, one of them orange."""
    grid = Grid((-11, 0, -11), (11, 11, 11), seed=7)
    x, y, z = grid.X, grid.Y, grid.Z
    away, turn = np.hypot(x, z), np.arctan2(z, x)
    grid.put((away < 9 + 0.7 * np.sin(turn * 9)) & (y < 3.4 - abs(away - 7) * 0.5), WOOD_DARK)
    grid.paint(np.sin(turn * 6 + np.floor(y) * 2) > 0.3, WOOD)
    grid.put((away < 6) & (y < 1), STRAW)
    for index, (shell, spot) in enumerate((("#f4e9d2", "#f08a5d"), ("#d9f0ff", "#4aa3df"), ("#ffc987", "#d9583a"))):
        a = index * 2.1 + 0.5
        egg = grid.ball((3.7 * math.cos(a), 4.6, 3.7 * math.sin(a)), (3, 4.6, 3))
        grid.put(egg, shell)
        grid.paint(egg & (np.sin(x * 1.1 + index) * np.sin(y * 1.1) * np.sin(z * 1.1) > 0.35), spot)
    return grid


def cactus() -> Grid:
    grid = Grid((-6, 0, -2), (6, 14, 2))
    green = "#4f9a55"
    grid.put(grid.box((0, 0), 0, (4, 12, 2)) | grid.box((0, 0), 0, (2, 12, 4)), green)
    grid.put(grid.box((3, 0), 5, (4, 2, 2)) | grid.box((4, 0), 5, (2, 6, 2)), green)
    grid.put(grid.box((-3, 0), 7, (4, 2, 2)) | grid.box((-4, 0), 7, (2, 5, 2)), green)
    grid.paint((abs(grid.X) < 1) & (grid.Y < 12), "#458c4c")
    grid.put(grid.box((0, 0), 12, (4, 1, 2)) | grid.box((0, 0), 12, (2, 1, 4)), "#f06aa6")
    grid.put(grid.box((4, 0), 11, (2, 1, 2)), "#f06aa6")
    grid.put(grid.box((0, 0), 13, (2, 1, 2)), "#ffdf4a")
    return grid


STRAWS = ("#a87a3c", "#dcb668")
BLADES = ((0, 0.5, 2.5), (-0.8, 0, 1.5), (0.7, -0.4, 2))


def _tuft(grid: Grid, x: float, z: float, colors: tuple[str, str]) -> None:
    for index, (a, b, high) in enumerate(BLADES):
        grid.put(grid.box((x + a, z + b), 0, (0.5, high, 0.5)), colors[index % 2])


def _spots(seed: int, count: int) -> list[tuple[float, float]]:
    """`count` points of a clump, none on another."""
    rng, found = np.random.default_rng(seed), []
    while len(found) < count:
        x, z = rng.uniform(-4.5, 4.5, 2)
        if all(math.hypot(x - a, z - b) > 2.6 for a, b in found):
            found.append((round(x), round(z)))
    return found


# The twigs of a dry bush, in half studs: which way each leans, and its joints (how far out and to a side of
# the foot, from what height and to what height). The last joints of the long ones fork.
TWIGS = (
    ((1, 0), ((1, 0, 0, 2), (2, 0, 1, 3), (3, 0, 2, 5), (2, 1, 2, 4))),
    ((-1, 0), ((1, 0, 0, 1), (2, 0, 0, 3), (3, 0, 2, 4), (4, 0, 3, 5))),
    ((0, 1), ((1, 0, 0, 2), (2, 0, 1, 4), (3, 0, 3, 6))),
    ((0, -1), ((1, 0, 0, 1), (2, 0, 0, 2), (3, 0, 1, 4), (3, 1, 3, 5))),
)


def _bush(grid: Grid, x: float, z: float, flip: int) -> None:
    """Thin twigs that open out of one foot."""
    grid.put(grid.box((x, z), 0, (0.5, 1, 0.5)), STRAWS[0])
    for index, ((a, b), joints) in enumerate(TWIGS):
        for out, aside, low, high in joints:
            at = (x + (a * out + b * aside) * flip / 2, z + (b * out + a * aside) * flip / 2)
            grid.put(grid.box(at, low / 2, (0.5, (high - low) / 2, 0.5)), STRAWS[index % 2])


def dry_tufts() -> Grid:
    """Low dry bushes, wider than tall."""
    grid = Grid((-7, 0, -7), (7, 4, 7), cell=0.5)
    for index, (x, z) in enumerate(((-3.5, -2.5), (3, -3.5), (0.5, 3.5))):
        _bush(grid, x, z, 1 if index % 2 else -1)
    return grid


def blooms() -> Grid:
    """Green tufts with pink flowers of the desert among them."""
    grid = Grid((-7, 0, -7), (7, 4, 7), cell=0.5)
    for index, (x, z) in enumerate(_spots(8, 6)):
        if index % 2:
            _tuft(grid, x, z, ("#5fb23f", "#8edc5c"))
            continue
        grid.put(grid.box((x, z), 0, (0.5, 1.5, 0.5)), "#4b9a3a")
        grid.put(grid.box((x, z), 1.5, (1.5, 0.5, 0.5)) | grid.box((x, z), 1.5, (0.5, 0.5, 1.5)), "#ff86b4")
        grid.put(grid.box((x, z), 2, (0.5, 0.5, 0.5)), "#ffdf4a")
    return grid


def lantern() -> Grid:
    """A thin bone that holds an amber lamp over the heads, towards +x."""
    grid = Grid((-3, 0, -3), (7, 15, 3))
    grid.put(grid.box((0.5, 0.5), 0, (4, 1, 4)), BANDS[2])
    grid.put(grid.box((0.5, 0.5), 1, (1, 11, 1)), BONE)
    grid.put(grid.box((0, 0.5), 10, (2, 2, 3)), BONE)
    grid.put(grid.box((2, 0.5), 12, (5, 1, 1)) | grid.box((0, 0.5), 12, (2, 2, 1)), BONE)
    grid.put(grid.box((4.5, 0.5), 11, (3, 1, 3)), IRON)
    grid.put(grid.box((4.5, 0.5), 8, (3, 3, 3)), "#ff9a30", glow=True)
    grid.put(grid.box((4.5, 0.5), 7, (5, 1, 5)), IRON)
    return grid


# Tan sandstone, browner and darker than the ground, that nothing else in Canyon has: a rock to walk round is
# told from an ornament.
ROCK_TONES = ("#9c6b4d", "#b07f5c", "#7f553e", "#cda27c")  # body, top, shade and line


def rock(wide: int, tones: tuple[str, str, str, str] = ROCK_TONES) -> Grid:
    """A heap of sandstone in lobes that fills a box of `wide` x 8 x `wide` as high as a player, and never
    goes past it."""
    body, light, dark, line = tones
    half, rng = wide / 2, np.random.default_rng(wide)
    grid = Grid((-half, 0, -half), (half, 8, half), seed=wide)
    x, y, z = grid.X, grid.Y, grid.Z
    top, tall = np.full(np.broadcast(x, z).shape, 5.0), rng.permutation((8, 7, 7, 6))
    chipped, rubble = rng.permutation((0.2, 1.2, 1.6, 2.4)), rng.permutation((0, 0, 1, 3))
    for index, (a, b) in enumerate(((-1, -1), (1, -1), (1, 1), (-1, 1))):
        middle = rng.uniform(0.36, 0.52, 2) * half
        off = np.hypot(x - a * middle[0], z - b * middle[1]) / (half * rng.uniform(0.52, 0.62))
        top = np.maximum(top, tall[index] - np.floor(np.maximum(off - 0.62, 0) * 5))
    rim = np.maximum(abs(x), abs(z)) > half - 1
    chips = rng.uniform(0, 1, (8, 8))[np.floor((x + half) / 2).astype(int), np.floor((z + half) / 2).astype(int)]
    top = np.where(rim, np.minimum(top, 6 - (chips > 0.5)), top)
    grid.put(y < top, body)
    for index, (a, b) in enumerate(((-1, -1), (1, -1), (1, 1), (-1, 1))):  # the corners, each chipped its way
        grid.cut((a * x + b * z > wide - 1.2 - chipped[index] * wide / 10) & (y > rubble[index]))
        if tall[index] == 6:
            grid.paint((a * x > -1) & (b * z > 0) & (y < 6), dark)
    grid.paint(y < 1, dark)
    grid.paint(grid.tops() & (y > 4), light)
    grid.paint((np.floor(y) == 4 - (x + z > 0)) & (y < top - 1), line)
    return grid


# --- the set -----------------------------------------------------------------------------------------


def _claw_feet() -> tuple[Box, ...]:
    nails = tuple(Box((35.5, 6, round(z * 1.05)), (5, 12, 5)) for z in (-33, -11, 11, 33))
    return (Box((-45, 7, 0), (16, 14, 14)), Box((-20, 5, -40), (3, 10, 3)), *nails)


def _post(wide: float, high: float) -> tuple[Box, ...]:
    return (Box((0, high / 2, 0), (wide, high, wide)),)


SKULL = (
    Box((0, 8, -4), (38, 16, 8)),
    Box((0, 8, 9), (20, 16, 20)),
    Box((0, 5, 24), (12, 10, 12)),
)
PIECES = (
    Piece("CanyonFloorNear", "giant", "base", partial(ground, 0, -200), buried=-1),
    Piece("CanyonFloorFar", "giant", "base", partial(ground, -200, -400), buried=-1),
    Piece("CanyonSideWest", "giant", "slope", partial(wall, False, 0, -270)),
    Piece("CanyonSideEast", "giant", "slope", partial(wall, True, 0, -400)),
    Piece("CanyonCave", "giant", "slope", cave, buried=-1),
    Piece("DragonHead", "giant", "slope", partial(dragon, "head")),
    Piece("DragonBody", "giant", "slope", partial(dragon, "body")),
    Piece("DragonWing", "giant", "slope", partial(dragon, "wing")),
    Piece("GiantClaw", "giant", "center", claw, _claw_feet(), Box((4, 6, 0), (40, 12, 92)), quiet=True),
    Piece("HornedSkull", "giant", "margin", horned, SKULL, quiet=True),
    Piece("Ammonite", "medium", "slope", ammonite),
    Piece("HoodooTall", "medium", "margin", partial(hoodoo, 0, 34), _post(9, 14)),
    Piece("HoodooShort", "medium", "margin", partial(hoodoo, 2, 24), _post(9, 14)),
    Piece("CrystalTurquoise", "small", "margin", partial(crystal, "#2ed3ee", "#1a9cc6", 1), _post(5, 10)),
    Piece("CrystalOrange", "small", "margin", partial(crystal, "#ff7a18", "#d9480a", 2), _post(5, 10)),
    Piece("CanyonNest", "small", "margin", nest, _post(15, 6)),
    Piece("Cactus", "small", "margin", cactus, _post(3, 12)),
    Piece("DryTufts", "small", "field", dry_tufts, room=6),
    Piece("DesertBlooms", "small", "field", blooms, room=6),
    Piece("BoneHeap", "small", "field", bone_heap, room=7),
    Piece("CanyonLantern", "small", "field", lantern, room=3),
    *(Piece(f"CanyonRock{wide}", "small", "base", partial(rock, wide)) for wide in (6, 8, 9, 10, 12)),
)
