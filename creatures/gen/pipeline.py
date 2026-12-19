"""From a fiche to everything a creature is: bricks, smooth pieces, far meshes and clips."""

from __future__ import annotations

from dataclasses import dataclass

from . import bones, clips, paint, sculpt, smooth
from .fiche import Fiche
from .grid import Grid

# The far level is sculpted again with bricks this many times bigger (decision D76).
FAR_COARSE = 2


@dataclass(frozen=True)
class Build:
    fiche: Fiche
    grid: Grid  # standing, at rest
    pieces: tuple[bones.Piece, ...]
    far_sleep: smooth.Shell  # the whole creature asleep; positions from the fiche's origin
    far_stand: smooth.Shell  # the whole creature, standing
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
    far_sleep = _grid(fiche, sculpt.sculpt(fiche, pose=asleep, coarse=FAR_COARSE))
    far_stand = _grid(fiche, sculpt.sculpt(fiche, coarse=FAR_COARSE))
    return Build(
        fiche=fiche,
        grid=grid,
        pieces=bones.pieces(fiche, grid),
        far_sleep=smooth.shell(fiche, far_sleep, far_sleep.occ, pose=asleep),
        far_stand=smooth.shell(fiche, far_stand, far_stand.occ),
        clips=animations,
        removed=made.removed,
    )
