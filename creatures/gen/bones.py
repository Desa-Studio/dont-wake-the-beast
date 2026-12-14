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


def _touching(bricks: np.ndarray) -> np.ndarray:
    """The cells that share a face with one of `bricks`."""
    near = np.zeros_like(bricks)
    for axis in range(3):
        ahead = [slice(None)] * 3
        behind = [slice(None)] * 3
        ahead[axis], behind[axis] = slice(1, None), slice(None, -1)
        near[tuple(ahead)] |= bricks[tuple(behind)]
        near[tuple(behind)] |= bricks[tuple(ahead)]
    return near


def pieces(fiche: Fiche, grid: Grid) -> tuple[Piece, ...]:
    """One rigid piece per bone, in the order of the fiche.

    With `joint_overlap`, the piece of a bone that hangs from another also carries the bricks of
    its parent that touch its own. At rest they sit exactly on the parent's; when the piece turns
    they cover the joint. A glow piece repeats nothing: its parent does not glow.
    """
    found = []
    for index, bone in enumerate(fiche.bones):
        own = grid.occ & (grid.bone == index)
        if not own.any():
            raise mesh.EmptyPiece(f"{bone.name} has no bricks")
        mask = own
        if fiche.joint_overlap and bone.parent is not None and not bone.glow:
            parent = grid.occ & (grid.bone == fiche.bone_index(bone.parent))
            mask = own | (_touching(own) & parent)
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
