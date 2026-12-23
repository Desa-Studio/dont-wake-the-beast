"""A box of cubes to model in: x to the east, y up, z towards the plots; one stud per unit."""

from __future__ import annotations

import math
from typing import Sequence

import numpy as np

Point = Sequence[float]


class Grid:
    """Cubes of `cell` studs from `low` to `high`, empty at first. X, Y and Z are their middles."""

    def __init__(self, low: Point, high: Point, cell: float = 1.0, seed: int = 0) -> None:
        self.low, self.cell, self.seed = np.array(low, float), cell, seed
        shape = [round((b - a) / cell) for a, b in zip(low, high)]
        axes = [a + (np.arange(n) + 0.5) * cell for a, n in zip(self.low, shape)]
        self.X, self.Y, self.Z = np.meshgrid(*axes, indexing="ij", sparse=True)
        self.full = np.zeros(shape, bool)
        self.glow = np.zeros(shape, bool)
        self.color = np.zeros(shape, np.int16)
        self.palette: list[str] = []
        self._speckles = 0

    def _index(self, color: str) -> int:
        if color not in self.palette:
            self.palette.append(color)
        return self.palette.index(color)

    def put(self, mask: np.ndarray, color: str, glow: bool = False) -> None:
        """Fill the cubes of `mask`, over what was there."""
        mask = np.broadcast_to(mask, self.full.shape)
        self.full[mask], self.glow[mask], self.color[mask] = True, glow, self._index(color)

    def paint(self, mask: np.ndarray, color: str) -> None:
        """Change the colour of the cubes of `mask` that are already there."""
        self.color[self.full & mask] = self._index(color)

    def cut(self, mask: np.ndarray) -> None:
        self.full[np.broadcast_to(mask, self.full.shape)] = False

    def box(self, center: tuple[float, float], y: float, size: Point) -> np.ndarray:
        """`size` studs that stand on `y` around (x, z) = `center`, one cube wide at least."""
        mask = (self.Y > y) & (self.Y < y + max(size[1], self.cell))
        for axis, middle, width in ((self.X, center[0], size[0]), (self.Z, center[1], size[2])):
            if width <= self.cell:
                middle, width = (math.floor(middle / self.cell) + 0.5) * self.cell, self.cell
            mask = mask & (abs(axis - middle) < width / 2)
        return mask

    def ball(self, center: Point, radii: Point, bumps: float = 0.0, pitch: float = 0.35) -> np.ndarray:
        """An ellipsoid; `bumps` makes its surface uneven, with waves of `pitch` radians a stud."""
        parts = ((a - c) / r for a, c, r in zip((self.X, self.Y, self.Z), center, radii))
        far = sum(p**2 for p in parts)
        if bumps:
            wave = np.sin(self.X * pitch + 1) * np.sin(self.Y * pitch * 1.2 + 2)
            far = far + bumps * wave * np.sin(self.Z * pitch * 0.9 + 0.5)
        return far < 1

    def limb(self, a: Point, b: Point, ra: float, rb: float) -> np.ndarray:
        """A rod with round ends from `a`, `ra` thick, to `b`, `rb` thick."""
        start, along = np.array(a, float), np.array(b, float) - np.array(a, float)
        off = [axis - s for axis, s in zip((self.X, self.Y, self.Z), start)]
        t = np.clip(sum(o * k for o, k in zip(off, along)) / max(along @ along, 1e-9), 0, 1)
        return sum((o - k * t) ** 2 for o, k in zip(off, along)) < (ra + (rb - ra) * t) ** 2

    def curve(self, points: Sequence[Point], r0: float, r1: float) -> np.ndarray:
        """Limbs end to end through `points`, from `r0` to `r1` thick."""
        steps = len(points) - 1
        thick = [r0 + (r1 - r0) * i / steps for i in range(steps + 1)]
        mask = np.zeros(self.full.shape, bool)
        for i in range(steps):
            mask |= self.limb(points[i], points[i + 1], thick[i], thick[i + 1])
        return mask

    def tops(self) -> np.ndarray:
        """The cubes with nothing right above them."""
        above = np.zeros_like(self.full)
        above[:, :-1] = self.full[:, 1:]
        return self.full & ~above

    def speckle(self, share: float, size: int = 1) -> np.ndarray:
        """About `share` of the cubes at random, in blocks of `size`: the same ones for a seed."""
        self._speckles += 1
        shape = [n // size + 1 for n in self.full.shape]
        rough = np.random.default_rng((self.seed, self._speckles)).random(shape) < share
        return rough[np.ix_(*(np.arange(n) // size for n in self.full.shape))]
