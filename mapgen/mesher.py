"""From cubes to a mesh: only the faces that show, joined where they share plane and colour."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Iterator

import numpy as np

from .voxels import Grid

TILE = 8  # cubes the texture covers across, and in each of its two halves


@dataclass(frozen=True)
class Mesh:
    """Four points of its own per face, so that every face is flat. Colours are sRGB bytes."""

    points: np.ndarray
    uvs: np.ndarray
    colors: np.ndarray
    triangles: np.ndarray


def rgb(color: str) -> tuple[int, int, int]:
    return tuple(int(color[i : i + 2], 16) for i in (1, 3, 5))  # type: ignore[return-value]


def _joined(plane: np.ndarray, start: int) -> Iterator[tuple[int, int, int, int, int]]:
    """The rectangles (row, column, rows, columns, colour) that cover `plane`, where -1 is nothing.

    None crosses a multiple of TILE along the columns, counted from `start`: that way of the texture
    is only half of it, and a longer face would run into the other half.
    """
    left = plane.copy()
    for i, j in np.argwhere(plane >= 0):
        color = left[i, j]
        if color < 0:
            continue
        most = min(left.shape[1], j + TILE - (start + j) % TILE)
        w, h = 1, 1
        while j + w < most and left[i, j + w] == color:
            w += 1
        while i + h < left.shape[0] and (left[i + h, j : j + w] == color).all():
            h += 1
        left[i : i + h, j : j + w] = -1
        yield i, j, h, w, color


def mesh(grid: Grid, glow: bool = False, buried: float | None = None) -> Mesh | None:
    """The cubes of `grid` that glow, or those that do not; None if there are none.

    A cube hides the face it touches, whichever of the two it is. With `buried`, the faces that look
    down at that height are left out: they lie on the ground.
    """
    chosen = np.where(grid.full & (grid.glow == glow), grid.color, -1)
    around = np.pad(grid.full, 1)
    origin = np.round(grid.low / grid.cell).astype(int)
    palette = np.array([rgb(color) for color in grid.palette] or [(0, 0, 0)], np.uint8)
    points, uvs, colors, triangles = [], [], [], []
    for axis, u, v in ((0, 2, 1), (1, 0, 2), (2, 0, 1)):  # v is the way that only has half a texture
        for side in (1, -1):
            covered = np.roll(around, -side, axis)[1:-1, 1:-1, 1:-1]
            shown = np.where(covered, -1, chosen).transpose(axis, u, v)
            half = 0.5 if axis == 1 and side > 0 else 0.0
            for depth in np.flatnonzero((shown >= 0).any(axis=(1, 2))):
                level = origin[axis] + depth + (side > 0)
                if axis == 1 and side < 0 and level * grid.cell == buried:
                    continue
                for i, j, h, w, color in _joined(shown[depth], int(origin[v])):
                    corners = np.zeros((4, 3))
                    corners[:, axis] = level
                    corners[:, u] = origin[u] + np.array((i, i + h, i + h, i))
                    corners[:, v] = origin[v] + np.array((j, j, j + w, j + w))
                    low = corners[0, v] % TILE
                    first = len(points) * 4
                    points.append(corners * grid.cell)
                    uvs.append(np.c_[corners[:, u] / TILE, (low + np.array((0, 0, w, w))) / TILE / 2 + half])
                    colors.append(np.repeat(palette[color][None], 4, 0))
                    # u x v points against +x and +y here, and along +z.
                    order = (0, 1, 2, 3) if (side > 0) == (axis == 2) else (0, 3, 2, 1)
                    a, b, c, d = (first + k for k in order)
                    triangles += [(a, b, c), (a, c, d)]
    if not points:
        return None
    return Mesh(*(np.concatenate(part) for part in (points, uvs, colors)), np.array(triangles))
