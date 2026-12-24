"""A mesh made of several boxes of cubes, each turned and moved its own way: crooked boards and all."""

from __future__ import annotations

import math
from dataclasses import dataclass, field
from typing import Sequence

import numpy as np

from mapgen.mesher import TILE, Mesh
from mapgen.mesher import mesh as cubes_to_mesh
from mapgen.voxels import Grid

Vec = Sequence[float]
CELL = 0.25  # studs a cube of a cart takes
STUD = 2  # cubes a stud of the texture takes: half a stud of the game
# The ways of the texture on a face that looks along each axis, as mapgen.mesher lays them.
WAYS = {0: (2, 1), 1: (0, 2), 2: (0, 1)}


def turn(degrees: Vec) -> np.ndarray:
    """The rotation about x, then y, then z."""
    a, b, c = (math.radians(d) for d in degrees)
    x = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])
    y = np.array([[math.cos(b), 0, math.sin(b)], [0, 1, 0], [-math.sin(b), 0, math.cos(b)]])
    z = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]])
    return z @ y @ x


def fill(grid: Grid, low: Vec, high: Vec, color: str, glow: bool = False) -> None:
    """Fill the cubes between two corners, in studs."""
    mask = np.ones(grid.full.shape, bool)
    for axis, a, b in zip((grid.X, grid.Y, grid.Z), low, high):
        mask = mask & (axis > a) & (axis < b)
    grid.put(mask, color, glow)


def _studded(made: Mesh) -> np.ndarray:
    """The texture of `made` with a stud every STUD cubes instead of every one."""
    uvs, wide = made.uvs.copy(), TILE * STUD
    for first in range(0, len(made.points), 4):
        cubes = made.points[first : first + 4] / CELL
        axis = int(np.argmin(np.ptp(cubes, axis=0)))
        u, v = WAYS[axis]
        half = 0.5 if uvs[first : first + 4, 1].min() >= 0.5 else 0.0
        low = cubes[:, v].min()
        uvs[first : first + 4, 0] = cubes[:, u] / wide
        uvs[first : first + 4, 1] = (low % wide + cubes[:, v] - low) / wide / 2 + half
    return uvs


@dataclass
class Shape:
    """Boxes of cubes with the turn and the shift of each."""

    parts: list[tuple[Grid, np.ndarray, np.ndarray]] = field(default_factory=list)
    _made: dict[bool, Mesh | None] = field(default_factory=dict)

    def grid(self, low: Vec, high: Vec, shift: Vec = (0, 0, 0)) -> Grid:
        """An empty box to fill, moved by `shift`."""
        made = Grid(low, high, CELL)
        self.parts.append((made, np.eye(3), np.array(shift, float)))
        return made

    def board(self, size: Vec, color: str, at: Vec, degrees: Vec = (0, 0, 0), glow: bool = False) -> Grid:
        """A box of `size` studs, a whole number of cubes, with its middle `at` and turned round it."""
        made = Grid((0, 0, 0), size, CELL)
        made.put(np.ones(made.full.shape, bool), color, glow)
        self.lay(made, at, degrees)
        return made

    def lay(self, made: Grid, at: Vec, degrees: Vec = (0, 0, 0)) -> None:
        """Put a grid that begins at the origin with its middle `at`, turned round it."""
        spin = turn(degrees)
        middle = np.array(made.full.shape) * CELL / 2
        self.parts.append((made, spin, np.array(at, float) - spin @ middle))

    def add(self, other: "Shape", shift: Vec = (0, 0, 0), degrees: Vec = (0, 0, 0)) -> None:
        spin = turn(degrees)
        for made, own, at in other.parts:
            self.parts.append((made, spin @ own, spin @ at + np.array(shift, float)))

    def mesh(self, glow: bool = False) -> Mesh | None:
        """What of it glows, or what does not; None when there is nothing. Made once: fill it before."""
        if glow not in self._made:
            self._made[glow] = self._mesh(glow)
        return self._made[glow]

    def _mesh(self, glow: bool) -> Mesh | None:
        points, uvs, colors, triangles, first = [], [], [], [], 0
        for made, spin, at in self.parts:
            part = cubes_to_mesh(made, glow)
            if part is None:
                continue
            points.append(part.points @ spin.T + at)
            uvs.append(_studded(part))
            colors.append(part.colors)
            triangles.append(part.triangles + first)
            first += len(part.points)
        if not points:
            return None
        return Mesh(*(np.concatenate(p) for p in (points, uvs, colors, triangles)))


def moved(made: Mesh, spin: np.ndarray, at: Vec) -> Mesh:
    return Mesh(made.points @ spin.T + np.array(at, float), made.uvs, made.colors, made.triangles)


def joined(meshes: Sequence[Mesh]) -> Mesh:
    counts = np.cumsum([0] + [len(m.points) for m in meshes])
    return Mesh(
        *(np.concatenate([getattr(m, k) for m in meshes]) for k in ("points", "uvs", "colors")),
        np.concatenate([m.triangles + n for m, n in zip(meshes, counts)]),
    )
