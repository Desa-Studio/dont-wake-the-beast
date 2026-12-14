"""From a fiche to everything a creature is: bricks, pieces, far meshes and clips."""

from __future__ import annotations

from dataclasses import dataclass

from . import bones, clips, mesh, paint, sculpt
from .fiche import Fiche
from .grid import Grid

# The far level is sculpted again with bricks this many times bigger (decision D76).
FAR_COARSE = 2


@dataclass(frozen=True)
class Build:
    fiche: Fiche
    grid: Grid  # standing, at rest
    pieces: tuple[bones.Piece, ...]
    far_sleep: mesh.Mesh  # one piece, asleep; positions from the fiche's origin
    far_stand: mesh.Mesh  # one piece, standing
    clips: dict[str, clips.Clip]
    removed: int  # loose bricks the sculpt took away


def _grid(fiche: Fiche, made: sculpt.Sculpt) -> Grid:
    color, palette = paint.paint(fiche, made)
    return Grid(
        occ=made.occ,
        color=color,
        bone=bones.assign(fiche, made),
        palette=palette,
        bones=tuple(bone.name for bone in fiche.bones),
        studs_per_brick=made.studs_per_brick,
        origin=made.origin,
    )


def build(fiche: Fiche) -> Build:
    made = sculpt.sculpt(fiche)
    grid = _grid(fiche, made)
    animations = clips.make(fiche)
    asleep = clips.pose_at(fiche, animations["Sleep"], 0.0)
    return Build(
        fiche=fiche,
        grid=grid,
        pieces=bones.pieces(fiche, grid),
        far_sleep=mesh.build(_grid(fiche, sculpt.sculpt(fiche, pose=asleep, coarse=FAR_COARSE))),
        far_stand=mesh.build(_grid(fiche, sculpt.sculpt(fiche, coarse=FAR_COARSE))),
        clips=animations,
        removed=made.removed,
    )
