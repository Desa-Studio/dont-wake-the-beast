"""What a piece must meet before anyone looks at it."""

from __future__ import annotations

import math

import numpy as np

from .mesher import Mesh, mesh, rgb
from .piece import CEILINGS, Box, Piece
from .voxels import Grid

# Rule 2 of the spec for what stands in the field: low, thin or over the heads.
LOW, THIN, OVER = 1.3, 1.5, 7.0
SLACK = 1.0  # how far a solid may reach past what is drawn, in studs
HEAD = 6.0  # what is higher does not stop a player, so a solid may not stand for it alone


def meshes(piece: Piece, grid: Grid) -> tuple[Mesh | None, Mesh | None]:
    """What `piece` is drawn with: the mesh with the texture and the one that glows."""
    return mesh(grid, buried=piece.buried), mesh(grid, glow=True)


def _bounds(grid: Grid) -> tuple[np.ndarray, np.ndarray]:
    spots = np.argwhere(grid.full)
    return grid.low + spots.min(0) * grid.cell, grid.low + (spots.max(0) + 1) * grid.cell


def _inside(grid: Grid, box: Box) -> np.ndarray:
    axes = zip((grid.X, grid.Y, grid.Z), box.center, box.size)
    x, y, z = (abs(a - c) < s / 2 for a, c, s in axes)
    return grid.full & x & y & z


def _hides(grid: Grid) -> bool:
    """Whether something of it is thick and stands between the ground and the head of a beast."""
    tall = grid.full & (grid.Y > LOW) & (grid.Y < OVER)
    reach = math.ceil(THIN / grid.cell) - 1  # cubes past the first that are still thin
    thick = tall.any(axis=1)
    for axis in (0, 1):
        run = thick
        for _ in range(reach):
            run = run & np.roll(run, 1, axis)
        thick = run
    return bool(thick.any())


def _floating(grid: Grid) -> int:
    """How many cubes hang on nothing: no way of cubes takes them to the ground of the piece."""
    held = np.zeros_like(grid.full)
    ground = int(np.flatnonzero(grid.full.any(axis=(0, 2)))[0])
    held[:, ground] = grid.full[:, ground]
    count = 0
    while (now := int(held.sum())) != count:
        count = now
        for axis in range(3):
            for way in (slice(1, None), slice(None, -1)):
                back = slice(None, -1) if way.start else slice(1, None)
                into, outof = [slice(None)] * 3, [slice(None)] * 3
                into[axis], outof[axis] = way, back
                held[tuple(into)] |= held[tuple(outof)] & grid.full[tuple(into)]
    return int(grid.full.sum()) - count


def _unseen(grid: Grid, solid: Box) -> bool:
    """Whether `solid` reaches, at the height of a player, farther than what is drawn in it."""
    seen = np.argwhere(_inside(grid, solid) & (grid.Y < HEAD))
    if not len(seen):
        return True
    low, high = grid.low + seen.min(0) * grid.cell, grid.low + (seen.max(0) + 1) * grid.cell
    middle, half = np.array(solid.center), np.array(solid.size) / 2
    past = np.maximum(low - (middle - half), (middle + half) - high)
    return bool(max(past[0], past[2]) > SLACK)


def problems(piece: Piece) -> list[str]:
    grid = piece.build()
    if not grid.full.any():
        return [f"{piece.name} is empty"]
    found = []
    count = sum(len(made.triangles) for made in meshes(piece, grid) if made)
    if count > CEILINGS[piece.kind]:
        found.append(f"{piece.name} has {count} triangles, over the {CEILINGS[piece.kind]} of a {piece.kind} piece")
    if piece.place == "field" and _hides(grid):
        found.append(f"{piece.name} stands in the field and hides who sleeps behind it")
    # What the game colours lies on another piece, and a giant in a slope is cut by it.
    if not piece.tint and piece.place != "slope" and (loose := _floating(grid)):
        found.append(f"{piece.name} floats: {loose} of its cubes hang on nothing")
    low, high = _bounds(grid)
    if not piece.tint and piece.place != "slope" and low[1] > 0:
        found.append(f"{piece.name} does not reach the ground")
    for solid in piece.solids:
        middle, half = np.array(solid.center), np.array(solid.size) / 2
        if (middle - half < low - SLACK).any() or (middle + half > high + SLACK).any():
            found.append(f"{piece.name} has a solid past its sides, at {solid.center}")
        elif _unseen(grid, solid):
            found.append(f"{piece.name} has a solid that nobody sees, at {solid.center}")
    if piece.passage and _inside(grid, piece.passage).any():
        found.append(f"{piece.name} blocks the way it should leave open")
    if piece.tint and any(len(set(rgb(color))) > 1 for color in grid.palette):
        found.append(f"{piece.name} is for the game to colour and is not white or grey")
    return found
