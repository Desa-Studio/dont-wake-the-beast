"""Which bone every brick hangs from, and the rigid piece of each bone."""

from __future__ import annotations

from dataclasses import dataclass

import numpy as np

from . import mesh
from .fiche import Fiche, Vec3
from .grid import Grid
from .sculpt import Sculpt


@dataclass(frozen=True)
class Piece:
    name: str
    mesh: mesh.Mesh  # positions in studs from the bone's pivot
    pivot: Vec3
    glow: bool
    bricks: int


def assign(fiche: Fiche, made: Sculpt) -> np.ndarray:
    """The index in `fiche.bones` of every brick: the bone of the volume it belongs to."""
    of_volume = np.asarray([fiche.bone_index(volume.bone) for volume in fiche.volumes], dtype=np.uint8)
    return of_volume[made.owner]


def _hidden(occ: np.ndarray) -> np.ndarray:
    """The bricks with another brick on every one of their six faces."""
    inside = occ.copy()
    for axis in range(3):
        ahead = [slice(None)] * 3
        behind = [slice(None)] * 3
        ahead[axis], behind[axis] = slice(1, None), slice(None, -1)
        before = np.zeros_like(occ)
        after = np.zeros_like(occ)
        before[tuple(ahead)] = occ[tuple(behind)]
        after[tuple(behind)] = occ[tuple(ahead)]
        inside &= before & after
    return inside


def pieces(fiche: Fiche, grid: Grid) -> tuple[Piece, ...]:
    """One rigid piece per bone, in the order of the fiche.

    A bone with a `joint` also carries the hidden bricks within that many studs of its pivot,
    whatever bone they hang from, but not the ones that glow. At rest they are buried in the creature. When the piece turns
    about its pivot, that ball turns into the gap it leaves, so the joint shows round and not a
    flat cut. A glow piece has no ball: what is round it does not glow.
    """
    hidden = _hidden(grid.occ)
    # What glows stays in its own piece: in a ball of another it would turn into view dull.
    for index, bone in enumerate(fiche.bones):
        if bone.glow:
            hidden &= grid.bone != index
    shape = grid.occ.shape
    axes = [(np.arange(shape[i]) + 0.5 - grid.origin[i]) * grid.studs_per_brick for i in range(3)]
    centres = np.stack(np.meshgrid(*axes, indexing="ij"), axis=-1)
    found = []
    for index, bone in enumerate(fiche.bones):
        own = grid.occ & (grid.bone == index)
        if not own.any():
            raise mesh.EmptyPiece(f"{bone.name} has no bricks")
        mask = own
        if bone.joint > 0 and bone.parent is not None and not bone.glow:
            ball = np.linalg.norm(centres - np.asarray(bone.pivot), axis=-1) <= bone.joint
            mask = own | (hidden & ball)
        built = mesh.build(grid, mask=mask)
        moved = mesh.Mesh(
            positions=(built.positions - np.asarray(bone.pivot, dtype=np.float32)).astype(np.float32),
            normals=built.normals,
            colors=built.colors,
            uvs=built.uvs,
            triangles=built.triangles,
        )
        found.append(Piece(bone.name, moved, bone.pivot, bone.glow, int(mask.sum())))
    return tuple(found)
