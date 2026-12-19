"""From cells of the grid to a closed mesh, with its outside brought onto the smooth surface.

The grid says which cells are full; the field of the creature says where its surface is. A shell
has a face for every face of its cells that shows, and the corners of the ones on the skin of the
creature are moved from the grid onto the surface. A cut against another piece stays on the grid,
where the piece on its other side has the same cut.
"""

from __future__ import annotations

from dataclasses import dataclass, replace

import numpy as np

from . import mesh, sculpt
from .fiche import Fiche
from .grid import Grid

# In cells: how near the surface a corner has to be for it to be brought onto it, how many times
# it is moved, and how far at most each time.
NEAR, PASSES, STEP = 1.75, 4, 0.8

# The four corners of the face of a cell that looks along each direction, wound outwards.
_FACES = {
    (1, 0, 0): ((1, 0, 0), (1, 1, 0), (1, 1, 1), (1, 0, 1)),
    (-1, 0, 0): ((0, 0, 0), (0, 0, 1), (0, 1, 1), (0, 1, 0)),
    (0, 1, 0): ((0, 1, 0), (0, 1, 1), (1, 1, 1), (1, 1, 0)),
    (0, -1, 0): ((0, 0, 0), (1, 0, 0), (1, 0, 1), (0, 0, 1)),
    (0, 0, 1): ((0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)),
    (0, 0, -1): ((0, 0, 0), (0, 1, 0), (1, 1, 0), (1, 0, 0)),
}


@dataclass(frozen=True)
class Shell:
    positions: np.ndarray  # (n, 3) float32, studs from the fiche's origin; faces share them
    triangles: np.ndarray  # (m, 3) uint32, wound outwards
    colors: np.ndarray  # (m, 3) uint8, the colour of each face
    outer: np.ndarray  # (m,) bool: the face is of the skin of the creature, not of an inner cut


def _beyond(cells: np.ndarray, normal: tuple[int, int, int]) -> np.ndarray:
    """For every cell, the value of the cell next to it along `normal`; False past the edge."""
    padded = np.pad(cells, 1)
    return padded[
        1 + normal[0] : padded.shape[0] - 1 + normal[0],
        1 + normal[1] : padded.shape[1] - 1 + normal[1],
        1 + normal[2] : padded.shape[2] - 1 + normal[2],
    ]


def _fans(points: np.ndarray, inside: np.ndarray, outside: np.ndarray) -> np.ndarray:
    """Which corners of the faces of a shell are one vertex: a number for each, alike for those.

    `points` is the point of the grid each corner of each face is at, (faces, 4), and `inside`
    and `outside` the cell each face is of and the one it looks at, as numbers.

    Across each of its four sides a face goes on into one other face, and the two share the
    vertices at the ends of that side. Corners at one point of the grid that are not joined so,
    side after side round the point, are apart: the faces of two cells that touch only at a
    corner, or along an edge. So every edge is of two faces and no more.

    Four faces meet along an edge where two cells touch along it and nowhere else. There each
    face goes on into the other face of its own cell, which parts the two cells. That alone
    leaves the four on one edge when the cells are joined round both of its ends; then each face
    goes on into the other face that looks at the same empty cell, which parts the two hollows.
    """
    count = points.size
    start = np.arange(count)  # a side is known by the corner it starts at
    end = np.roll(start.reshape(-1, 4), -1, axis=1).reshape(-1)
    at = points.reshape(-1).astype(np.int64)
    low, high = np.minimum(at, at[end]), np.maximum(at, at[end])
    line = low * (int(at.max()) + 1) + high  # the edge of the grid a side lies on
    of_cell, of_hollow = np.repeat(inside, 4), np.repeat(outside, 4)
    by_hollow = np.zeros(count, dtype=bool)
    while True:
        # Sorted by their edge, and on it by their cell or their hollow, the two sides that go
        # on into each other come one after the other.
        order = np.lexsort((np.where(by_hollow, of_hollow, of_cell), line))
        one, other = order[0::2], order[1::2]
        # They run opposite ways, so the start of one is the end of the other.
        across_start, across_end = np.empty(count, dtype=np.int64), np.empty(count, dtype=np.int64)
        across_start[one], across_start[other] = end[other], end[one]
        across_end[end[one]], across_end[end[other]] = other, one
        # A corner takes the lowest number among those it is joined to, until none changes.
        fan = start
        while True:
            spread = np.minimum(fan, np.minimum(fan[across_start], fan[across_end]))
            spread = spread[spread]
            if np.array_equal(spread, fan):
                break
            fan = spread
        ends = np.sort(np.stack([fan, fan[end]], axis=1), axis=1)
        _, edge_of, faces = np.unique(ends[:, 0] * count + ends[:, 1], return_inverse=True, return_counts=True)
        crowded = faces[edge_of.reshape(-1)] > 2
        if not crowded.any():
            return fan.reshape(points.shape)
        # An edge still of four faces has one fan at each end: its two cells are joined round
        # it, through three more cells. Pairing its faces by hollow parts each of those fans in
        # two. Cells that full leave no room for another edge of four faces at the same point,
        # so the edges turned do not get in each other's way and a second round finds none.
        if by_hollow[crowded].any():
            raise RuntimeError("an edge of four faces stays so whichever way its faces are paired")
        by_hollow |= crowded


def blocks(grid: Grid, mask: np.ndarray) -> Shell:
    """The cells of `mask` as they stand on the grid: two triangles for each face that shows.

    A face shows when the cell beyond it is not of the mask. It is `outer` when that cell is
    empty in the whole grid; the others are the cut against the rest of the creature.

    The mesh is closed, and every edge of it is of two faces: where cells touch only along an
    edge or at a corner, there is a vertex for each of them at the same place (see `_fans`).
    """
    mask = grid.occ & mask
    if not mask.any():
        raise mesh.EmptyPiece("the mask has no cells")
    corners, cells, hollows, tints, outer = [], [], [], [], []
    for normal, offsets in _FACES.items():
        where = np.argwhere(mask & ~_beyond(mask, normal))
        at = tuple(where.T)
        corners.append(where[:, None, :] + np.asarray(offsets)[None, :, :])
        cells.append(where)
        hollows.append(where + np.asarray(normal))
        tints.append(grid.color[at])
        outer.append(~_beyond(grid.occ, normal)[at])
    corners = np.concatenate(corners)  # (faces, 4, 3), in cells
    across = np.asarray(mask.shape) + 1
    keys = (corners[..., 0] * across[1] + corners[..., 1]) * across[2] + corners[..., 2]
    # A cell as a number; the cell a face looks at may be one step off the grid.
    wide = np.asarray(mask.shape) + 2
    cells, hollows = (np.concatenate(found) + 1 for found in (cells, hollows))
    inside, outside = ((found[:, 0] * wide[1] + found[:, 1]) * wide[2] + found[:, 2] for found in (cells, hollows))
    # The corners that are one vertex share it: that is what closes the mesh. They are told by
    # their point of the grid and, where one point holds several vertices, by their fan.
    fans = _fans(keys, inside, outside)
    used, quads = np.unique(keys.astype(np.int64) * keys.size + fans, return_inverse=True)
    quads = quads.reshape(keys.shape)
    used = used // keys.size
    on_grid = np.stack([used // (across[1] * across[2]), used // across[2] % across[1], used % across[2]], axis=1)
    positions = (on_grid - np.asarray(grid.origin)) * grid.studs_per_brick
    palette = np.asarray(grid.palette, dtype=np.uint8)
    return Shell(
        positions=positions.astype(np.float32),
        triangles=quads[:, [0, 1, 2, 0, 2, 3]].reshape(-1, 3).astype(np.uint32),
        colors=np.repeat(palette[np.concatenate(tints)], 2, axis=0),
        outer=np.repeat(np.concatenate(outer), 2),
    )


def shell(fiche: Fiche, grid: Grid, mask: np.ndarray, pose: dict[str, np.ndarray] | None = None) -> Shell:
    """The closed mesh of the cells of `mask`, with its outside on the surface of the creature.

    `pose` is the one the grid was sculpted in. EmptyPiece when the mask holds no cell.

    Only the corners that touch an outer face of the shell and are within NEAR cells of the
    surface move. That takes in the rim of a cut, which is also of the skin; the rest of the cut
    stays where the grid put it, as it does in the piece on its other side.
    """
    made = blocks(grid, mask)
    side = grid.studs_per_brick
    positions = made.positions.astype(np.float64)
    touching = np.unique(made.triangles[made.outer])
    points = positions[touching]
    near = np.abs(sculpt.field(fiche, points, pose)) <= NEAR * side
    positions[touching[near]] = _onto_surface(fiche, points[near], side, pose)
    return replace(made, positions=positions.astype(np.float32))


def _onto_surface(fiche: Fiche, points: np.ndarray, side: float, pose: dict[str, np.ndarray] | None) -> np.ndarray:
    """Where `points` end after PASSES steps down the field towards where it is zero.

    Each step is p -= f grad f / |grad f|^2, cut short at STEP cells: where the field is a true
    distance that lands on the surface at once, and where it is not the next passes close in.
    """
    half = side / 2.0
    # The point itself and half a cell either way along each axis: seven readings of the field
    # in one go, for its value and its slope by central differences.
    around = np.concatenate([np.zeros((1, 3)), np.eye(3) * half, np.eye(3) * -half])
    for _ in range(PASSES):
        read = sculpt.field(fiche, (points[None, :, :] + around[:, None, :]).reshape(-1, 3), pose)
        read = read.reshape(len(around), len(points))
        slope = ((read[1:4] - read[4:7]) / side).T
        shift = (read[0] / np.maximum((slope * slope).sum(axis=1), 1e-6))[:, None] * slope
        length = np.linalg.norm(shift, axis=1)
        shift *= np.minimum(1.0, STEP * side / np.maximum(length, 1e-9))[:, None]
        points = points - shift
    return points


def area(made: Shell) -> float:
    """The surface of the outer faces of a shell, in square studs."""
    a, b, c = (made.positions[made.triangles[made.outer][:, i]].astype(np.float64) for i in range(3))
    return float(np.linalg.norm(np.cross(b - a, c - a), axis=1).sum() / 2.0)


def as_mesh(made: Shell) -> mesh.Mesh:
    """A shell as a mesh of flat faces: every triangle with its own corners, normal and colour."""
    count = len(made.triangles)
    corners = made.positions[made.triangles]  # (m, 3, 3)
    facing = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0]).astype(np.float64)
    facing /= np.maximum(np.linalg.norm(facing, axis=1, keepdims=True), 1e-12)
    return mesh.Mesh(
        positions=corners.reshape(-1, 3).astype(np.float32),
        normals=np.repeat(facing, 3, axis=0).astype(np.float32),
        colors=np.repeat(made.colors, 3, axis=0),
        uvs=np.zeros((3 * count, 2), dtype=np.float32),
        triangles=np.arange(3 * count, dtype=np.uint32).reshape(count, 3),
    )
