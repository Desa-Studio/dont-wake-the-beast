"""From a fiche to everything a creature is: bricks, smooth pieces, far meshes and clips."""

from __future__ import annotations

from concurrent.futures import ProcessPoolExecutor
from dataclasses import dataclass, replace

from . import asleep, bones, clips, mesh, sculpt, smooth
from .fiche import Fiche, mutated
from .grid import Grid, painted

# The far level is sculpted again with bricks this many times bigger (decision D76).
FAR_COARSE = 2


@dataclass(frozen=True)
class Build:
    fiche: Fiche
    grid: Grid  # standing, at rest
    pieces: tuple[bones.Piece, ...]
    # The creature lying asleep, sculpted whole in the posture of its fiche; None for a fiche
    # without a sculpting skeleton, whose creature sleeps with its pieces.
    lying: asleep.Lying | None
    # The whole creature asleep; positions from the fiche's origin. The far mesh of `lying`, or
    # without it the pieces as the first key of the clip Sleep leaves them.
    far_sleep: smooth.Shell
    far_stand: smooth.Shell  # the whole creature, standing
    clips: dict[str, clips.Clip]
    breaths: dict[str, clips.Breath]  # how `lying` breathes, by the name of what it does; empty without it
    removed: int  # loose bricks the sculpt took away


def _far_sleep(fiche: Fiche, sleep: clips.Clip) -> smooth.Shell:
    """The far mesh asleep of a creature that sleeps with its pieces."""
    pose = clips.pose_at(fiche, sleep, 0.0)
    far = painted(fiche, sculpt.sculpt(fiche, pose=pose, coarse=FAR_COARSE))
    return smooth.shell(fiche, far, far.occ, pose=pose)


def build(fiche: Fiche) -> Build:
    made = sculpt.sculpt(fiche)
    grid = painted(fiche, made)
    animations = clips.make(fiche)
    lying = asleep.lie(fiche, FAR_COARSE) if fiche.asleep is not None else None
    far_stand = painted(fiche, sculpt.sculpt(fiche, coarse=FAR_COARSE))
    return Build(
        fiche=fiche,
        grid=grid,
        pieces=bones.pieces(fiche, grid),
        lying=lying,
        far_sleep=lying.far if lying is not None else _far_sleep(fiche, animations["Sleep"]),
        far_stand=smooth.shell(fiche, far_stand, far_stand.occ),
        clips=animations,
        breaths=clips.breaths(fiche) if lying is not None else {},
        removed=made.removed,
    )


def _variant(fiche: Fiche) -> Build:
    """The build of a mutation; what cannot be built of it says which mutation it is."""
    try:
        return build(fiche)
    except mesh.EmptyPiece as error:
        raise mesh.EmptyPiece(f"{fiche.mutation}: {error}") from None


def variants(fiche: Fiche, base: Build, workers: int = 1) -> dict[str, Build]:
    """A build for each mutation of the fiche of `base`, in the order it has them.

    A mutation is another sculpt of the same creature, with a sleeping body of its own. It moves
    and breathes as its creature does: the clips are the ones of the base, which the volumes that
    a mutation adds may not change. With more than one of `workers`, that many processes build at
    once: a build takes minutes.
    """
    made = [mutated(fiche, mutation.name) for mutation in fiche.mutations]
    if workers > 1 and len(made) > 1:
        with ProcessPoolExecutor(min(workers, len(made))) as pool:
            built = list(pool.map(_variant, made))
    else:
        built = [_variant(each) for each in made]
    return {each.fiche.mutation: replace(each, clips=base.clips, breaths=base.breaths) for each in built}
