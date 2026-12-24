"""What the five stages share: their ground, their sides and how their things are laid out.

A stage is modelled in its own coordinates: x from -100 to 100, z from 0 at its gate to -400 at its far
end, y = 0 where a player walks. `shifted` puts it in its place of the map.
"""

from __future__ import annotations

import math
from typing import Callable, Sequence

import numpy as np

from .pieces.land import waves
from .voxels import Grid

HALF, LONG = 100, 400
FIELD = 76  # from the middle to where the margin begins: no beast sleeps past it
LIFT = 0.02  # how far over the ground of the server the floor is drawn, so that they do not flicker
# Where each stage begins in the map (Rules/WorldLayout).
STARTS = {"meadow": -60, "swamp": -460, "canyon": -860, "frost": -1260, "volcano": -1660}
CALM = 40  # the path straightens over these studs before a gate


def hang(z: float, away: Sequence[float] = ()) -> int:
    """The quarter turn of a lantern by the path at `z`: its lamp hangs along the path, towards home. Over
    the path, at the height of the camera, it hid who walked by its edge. Those of `away` hang the other
    way: towards home there is a pothole or mud under them."""
    return 1 if z in away else 3


def way(z):
    """The x of the middle of the path. It goes through the middle of both gates."""
    near_end = np.clip(np.minimum(-np.asarray(z, float), LONG + np.asarray(z, float)) / CALM, 0, 1)
    return (22 * np.sin(z * 0.021 + 0.6) + 7 * np.sin(z * 0.05)) * near_end


def floor(
    near: float,
    far: float,
    field: Sequence[str],
    path: Sequence[str],
    water: Sequence[str] = (),
    ponds: Sequence[tuple[float, float, float, float]] = (),
    stream: float | None = None,
    bank: str | None = None,
    glow: bool = False,
    paint: Callable[[Grid], None] | None = None,
) -> Grid:
    """The ground from z = `near` down to `far`: blobs of the tones of `field`, the path, and water in
    `ponds` (x, z, half wide, half deep) and along a `stream` that crosses at that z, with a `bank` of
    another tone round it. It is one stud thick and flat on top: a tone is a zone, never a cube.
    """
    grid = Grid((-HALF, -1, far), (HALF, 0, near), seed=round(-near) + 1)
    x, z = grid.X, grid.Z
    rough = waves(x, z, 0.16, 8)
    grid.put(grid.Y < 0, field[0])
    for index, color in enumerate(field[1:]):
        grid.paint(waves(x, z, 0.05, 30 + index) > 0.75, color)
    along = abs(x - way(z)) - 7 - 0.7 * rough
    grid.paint(along < 0, path[0])
    for color in path[1:]:
        grid.paint((along < 0) & grid.speckle(0.16, 3), color)
    deep = np.full(np.broadcast(x, z).shape, np.inf)
    for a, b, wide, long in ponds:
        ring = np.sqrt(((x - a) / wide) ** 2 + ((z - b) / long) ** 2) - 1 - 0.07 * rough
        deep = np.minimum(deep, ring * min(wide, long))
    if stream is not None:
        bed = abs(z - stream - 9 * np.sin(x * 0.035) - 3 * np.sin(x * 0.1)) - 6 - 0.5 * rough
        deep = np.minimum(deep, bed)
    if water:
        if bank:
            grid.paint(deep < 1.6, bank)
        grid.put((deep < 0) & (grid.Y < 0), water[0], glow=glow)
        for index, color in enumerate(water[1:]):
            wet = (deep < 0) & (waves(x, z, 0.22, 50 + index) > 0.6)
            grid.put(wet & (grid.Y < 0), color, glow=glow)
    if paint:
        paint(grid)
    return grid


def side(
    east: bool,
    near: float,
    far: float,
    steps: Callable[[np.ndarray, np.ndarray, np.ndarray], np.ndarray],
    cliff: Sequence[str],
    tops: Sequence[str],
    band: int = 3,
    wide: int = 90,
    tall: int = 60,
    seed: int = 9,
) -> Grid:
    """The slope past one wall, from z = `near` to `far`. `steps(away, x, z)` says how high it is,
    `away` studs past the wall; `cliff` are its strata, `band` studs each, and `tops` what grows on it.
    """
    low, high = (HALF, HALF + wide) if east else (-HALF - wide, -HALF)
    grid = Grid((low, 0, far), (high, tall, near), seed=seed)
    x, z = grid.X[:, 0, :], grid.Z[:, 0, :]
    away = np.maximum(abs(x) - HALF + np.round(waves(x, z, 0.12, seed)) * 1.5, 0.5)
    top = np.round(steps(away, x, z))[:, None, :]
    grid.put(grid.Y < top, cliff[0])
    for index, color in enumerate(cliff):
        grid.paint(np.floor(grid.Y / band) % len(cliff) == index, color)
    grass = grid.tops()
    grid.paint(grass, tops[0])
    for index, color in enumerate(tops[1:]):
        grid.paint(grass & (waves(x, z, 0.05, 5 + index)[:, None, :] > 0.6), color)
    return grid


def ground_at(grid: Grid) -> Callable[[float, float], float]:
    """How high the slope `grid` is over a point, to stand things on it."""
    count = grid.full.sum(axis=1)

    def at(x: float, z: float) -> float:
        i, k = int(math.floor(x - grid.low[0])), int(math.floor(z - grid.low[2]))
        if not (0 <= i < count.shape[0] and 0 <= k < count.shape[1]):
            return 0.0
        return float(count[i, k])

    return at


class Layout:
    """Where the things of a stage go. The same `seed` gives the same places."""

    def __init__(self, seed: int) -> None:
        self.rng = np.random.default_rng(seed)
        self.places: list[dict] = []
        self.taken: list[tuple[float, float, float]] = []

    def put(self, mesh: str, x: float, z: float, y: float = 0.0, turn: int = 0, room: float = 0.0, **more) -> None:
        """Put `mesh` at a point, turned `turn` quarters, and keep `room` studs round it free."""
        self.places.append({"mesh": mesh, "at": (round(x), y, round(z)), "turn": turn, **more})
        if room:
            self.taken.append((x, z, room))

    def keep(self, x: float, z: float, room: float) -> None:
        """Keep a round of the ground free without putting anything in it."""
        self.taken.append((x, z, room))

    def is_free(self, x: float, z: float, room: float) -> bool:
        return all((a - x) ** 2 + (b - z) ** 2 >= (c + room) ** 2 for a, b, c in self.taken)

    def scatter(
        self,
        count: int,
        meshes: Sequence[str],
        room: float,
        across: tuple[float, float] = (-94, 94),
        along: tuple[float, float] = (-392, -18),
        off_path: float = 9.0,
        hold: bool = True,
        dry: Callable[[float, float], bool] | None = None,
    ) -> None:
        """`count` things taken at random from `meshes`, on free ground, off the path and where `dry`
        says it is not water."""
        left, tries = count, count * 30
        while left and tries:
            tries -= 1
            x, z = self.rng.uniform(*across), self.rng.uniform(*along)
            if abs(x - way(z)) < off_path + room or not self.is_free(x, z, room):
                continue
            if dry and not dry(x, z):
                continue
            self.put(str(self.rng.choice(meshes)), x, z, turn=int(self.rng.integers(4)), room=room if hold else 0)
            left -= 1

    def forest(
        self,
        meshes: Sequence[str],
        shares: Sequence[float],
        ground: dict[int, Callable[[float, float], float]],
        count: int,
        apart: float = 15.0,
        along: tuple[float, float] = (-396, -4),
        reach: float = 84.0,
        skip: Sequence[tuple[float, float, float, float]] = (),
    ) -> None:
        """`count` things on the two slopes, more of them near the wall. `ground` is `ground_at` of the
        slope of each side, -1 and 1; `skip` are rectangles (x from, x to, z from, z to) left empty."""
        found: list[tuple[float, float]] = []
        tries = count * 60
        while len(found) < count and tries:
            tries -= 1
            hand = int(self.rng.choice((-1, 1)))
            away, z = 7 + reach * self.rng.random() ** 1.5, self.rng.uniform(*along)
            x = hand * (HALF + away)
            if any(a < x < b and c < z < d for a, b, c, d in skip):
                continue
            if any(math.hypot(x - a, z - b) < apart for a, b in found):
                continue
            x, z = round(x), round(z)
            mesh = str(self.rng.choice(meshes, p=shares))
            scale = float(self.rng.uniform(0.85, 1.15))
            self.put(mesh, x, z, y=ground[hand](x + 0.5, z + 0.5), turn=int(self.rng.integers(4)), scale=scale)
            found.append((x, z))


def shifted(places: Sequence[dict], stage: str) -> list[dict]:
    """`places` of a stage where the map has it."""
    start = STARTS[stage]
    return [{**p, "at": (p["at"][0], p["at"][1], p["at"][2] + start)} for p in places]
