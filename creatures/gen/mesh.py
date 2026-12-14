"""From the brick grid to meshes: only the faces that show, merged into rectangles."""

from __future__ import annotations

from dataclasses import dataclass

import numpy as np

from .grid import Grid


class EmptyPiece(ValueError):
    pass


@dataclass(frozen=True)
class Mesh:
    positions: np.ndarray  # (n, 3) float32, studs from the grid's origin
    normals: np.ndarray  # (n, 3) float32
    colors: np.ndarray  # (n, 3) uint8
    uvs: np.ndarray  # (n, 2) float32, bricks along the face, so one brick is one stud tile
    triangles: np.ndarray  # (m, 3) uint32


def triangle_count(mesh: Mesh) -> int:
    return int(len(mesh.triangles))


def _rectangles(cells: np.ndarray) -> list[tuple[int, int, int, int]]:
    """Cover the true cells of a 2D mask with rectangles (u0, v0, u1, v1), greedily."""
    left = cells.copy()
    found = []
    for u0, v0 in zip(*np.nonzero(left)):
        if not left[u0, v0]:
            continue
        v1 = v0 + 1
        while v1 < left.shape[1] and left[u0, v1]:
            v1 += 1
        u1 = u0 + 1
        while u1 < left.shape[0] and left[u1, v0:v1].all():
            u1 += 1
        left[u0:u1, v0:v1] = False
        found.append((int(u0), int(v0), int(u1), int(v1)))
    return found


def _faces(mask: np.ndarray, color: np.ndarray):
    """Every rectangle of exposed face: (axis, sign, layer, colour index, u0, v0, u1, v1)."""
    for axis in range(3):
        solid = np.moveaxis(mask, axis, 0)
        tint = np.moveaxis(color, axis, 0)
        empty = np.zeros((1, *solid.shape[1:]), dtype=bool)
        for sign in (1, -1):
            if sign == 1:
                beyond = np.concatenate([solid[1:], empty])
            else:
                beyond = np.concatenate([empty, solid[:-1]])
            exposed = solid & ~beyond
            for layer in np.unique(np.nonzero(exposed)[0]):
                for index in np.unique(tint[layer][exposed[layer]]):
                    cells = exposed[layer] & (tint[layer] == index)
                    for u0, v0, u1, v1 in _rectangles(cells):
                        yield axis, sign, int(layer), int(index), u0, v0, u1, v1


def build(grid: Grid, bone: int | None = None, mask: np.ndarray | None = None) -> Mesh:
    """The mesh of one bone, closed on every side, or of the whole grid as one piece.

    `mask` picks the bricks instead of `bone`: any set of them, closed the same way.
    """
    if mask is not None:
        mask = grid.occ & mask
        name = "the mask"
    elif bone is None:
        mask, name = grid.occ, "the grid"
    else:
        mask, name = grid.occ & (grid.bone == bone), grid.bones[bone]
    if not mask.any():
        raise EmptyPiece(f"{name} has no bricks")

    positions, normals, colors, uvs, triangles = [], [], [], [], []
    origin = np.asarray(grid.origin, dtype=np.float64)
    for axis, sign, layer, index, u0, v0, u1, v1 in _faces(mask, grid.color):
        # The other two axes, in the order that keeps u x v pointing along `axis`.
        u_axis, v_axis = (axis + 1) % 3, (axis + 2) % 3
        if u_axis > v_axis:
            # np.moveaxis kept the remaining axes in ascending order: swap to match.
            u_axis, v_axis = v_axis, u_axis
            flip = True
        else:
            flip = False
        corners = [(u0, v0), (u1, v0), (u1, v1), (u0, v1)]
        # u x v points along +axis when (u_axis, v_axis) is a cyclic pair.
        if (sign == 1) == flip:
            corners.reverse()
        first = len(positions)
        normal = np.zeros(3)
        normal[axis] = sign
        for u, v in corners:
            point = np.zeros(3)
            point[axis] = layer + (1 if sign == 1 else 0)
            point[u_axis] = u
            point[v_axis] = v
            studs = (point - origin) * grid.studs_per_brick
            positions.append(studs)
            normals.append(normal)
            colors.append(grid.palette[index])
            uvs.append((point[u_axis], point[v_axis]))
        triangles.append((first, first + 1, first + 2))
        triangles.append((first, first + 2, first + 3))

    return Mesh(
        positions=np.asarray(positions, dtype=np.float32),
        normals=np.asarray(normals, dtype=np.float32),
        colors=np.asarray(colors, dtype=np.uint8),
        uvs=np.asarray(uvs, dtype=np.float32),
        triangles=np.asarray(triangles, dtype=np.uint32),
    )
