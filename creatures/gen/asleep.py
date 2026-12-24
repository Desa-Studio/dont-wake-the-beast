"""From a fiche to its creature lying asleep: sculpted whole in its real posture, on the ground.

Asleep a creature is not its rigid pieces turned (decision D121). It is sculpted again in one
piece, bent at the joints of the sculpting skeleton of its fiche as the posture there says, and
whatever ends up under the ground is cut away: it rests on flat patches, not on points. Its eyes
are shut, so the volumes of that bone are left out, and what glows is a mesh apart.

Axes as in the fiche. A turn is in degrees, the same way round as in a clip: about x it swings a
leg forward and tips a nose up, about y it turns a nose to the creature's left, and about z it
rolls the creature onto its left side.
"""

from __future__ import annotations

import math
from dataclasses import dataclass, replace

import numpy as np

from . import mesh, sculpt, smooth
from .fiche import AXES, Asleep, Bend, Bone, Fiche, Vec3, Volume, is_eyes
from .fiche import GROUND as fiches_ground
from .fiche import SLEEP_BODY, SLEEP_GLOW
from .grid import Grid, painted

# The bone and the volume of the ground in the rig. No joint and no volume of a fiche with a
# sculpting skeleton has this name: `fiche.load` refuses it.
GROUND = fiches_ground
# The names of the sleeping body and of what glows of it outside the generator: among the pieces
# of a sheet, in the .glb and in assets.json. No bone has one of them: `fiche.load` refuses it.
BODY, GLOW = SLEEP_BODY, SLEEP_GLOW
# The ground is a box with its top at y = 0. Half its sides, in studs: more than any creature.
_GROUND_HALF = (100.0, 50.0, 100.0)
_SNOUT = "snout"


@dataclass(frozen=True)
class Lying:
    """The creature asleep. Positions are in studs from the fiche's origin: the ground is y = 0."""

    body: smooth.Shell  # what does not glow
    glow: smooth.Shell | None  # what glows, apart; None when nothing does
    far: smooth.Shell  # the whole of it, with cells `coarse` times bigger
    grid: Grid  # its cells of the near level; its bones are the joints
    bone: np.ndarray  # for every cell of `grid`, the index in `fiche.bones` of what it hangs from awake
    snout: Vec3 | None  # where the posture leaves the point `snout` of the fiche
    sunk: float  # the share of its cells the ground cut away, from 0 to 1, counted on far cells
    adrift: int  # cells of the near level in the groups that do not reach the ground
    rests: float  # square studs of the cells that touch the ground, counted on far cells as `sunk`
    footprint: tuple[float, float]  # how wide and how long its box is, in studs


def _skeleton(fiche: Fiche) -> Asleep:
    if fiche.asleep is None:
        raise ValueError(f"{fiche.id} has no [asleep]: there is no skeleton to sculpt it asleep with")
    return fiche.asleep


def _shown(fiche: Fiche) -> list[Volume]:
    """The volumes the sleeping body is made of: all but those of the eyes, which are shut."""
    return [volume for volume in fiche.volumes if not is_eyes(volume.bone)]


def rig(fiche: Fiche) -> Fiche:
    """A copy of the fiche to sculpt it asleep with, and good for nothing else.

    Its bones are the joints of the sculpting skeleton, and its volumes hang from them. The
    volumes of the eyes are left out. One more bone, which nothing moves, carries one more
    volume, the last: the ground, a cut that takes away everything under y = 0.
    """
    skeleton = _skeleton(fiche)
    bones = [Bone(joint.name, joint.parent, joint.pivot, False) for joint in skeleton.joints]
    bones.append(Bone(GROUND, None, (0.0, 0.0, 0.0), False))
    volumes = [replace(volume, bone=volume.asleep) for volume in _shown(fiche)]
    ground = Volume(
        name=GROUND,
        bone=GROUND,
        shape="box",
        a=(0.0, -_GROUND_HALF[1], 0.0),
        b=None,
        radii=_GROUND_HALF,
        material=fiche.materials[0].name,
        blend=0.0,
        cut=True,
        paint=False,
    )
    return replace(fiche, bones=tuple(bones), volumes=(*volumes, ground))


def _about(axis: str, degrees: float) -> np.ndarray:
    """The turn of so many degrees about one axis, the way round `clips._turn` makes it."""
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
    # The two axes the turn mixes: about x, y goes towards z; about y, z to x; about z, x to y.
    i, j = ((1, 2), (2, 0), (0, 1))[AXES.index(axis)]
    turn = np.eye(3)
    turn[i, i], turn[i, j], turn[j, i], turn[j, j] = c, -s, s, c
    return turn


def matrices(fiche: Fiche) -> dict[str, np.ndarray]:
    """The 4 x 4 matrix, in studs, of every joint in the sleeping posture of the fiche.

    A joint is scaled and turned about its pivot, one turn after another in the order they are
    written and each about an axis of its parent; then it is shifted, and its parent carries it.
    """
    skeleton = _skeleton(fiche)
    still = Bend()
    found: dict[str, np.ndarray] = {}
    for joint in skeleton.joints:
        bend = skeleton.pose.get(joint.name, still)
        turn = np.eye(3)
        for axis, degrees in bend.turns:
            turn = _about(axis, degrees) @ turn
        turn = turn @ np.diag(bend.scale)
        pivot = np.asarray(joint.pivot, dtype=np.float64)
        local = np.eye(4)
        local[:3, :3] = turn
        local[:3, 3] = pivot + bend.shift - turn @ pivot
        found[joint.name] = local if joint.parent is None else found[joint.parent] @ local
    return found


def _grounded(occ: np.ndarray) -> np.ndarray:
    """The cells joined by faces, cell after cell, to one of the lowest layer: the ones that rest."""
    reached = np.zeros_like(occ)
    reached[:, 0, :] = occ[:, 0, :]
    while True:
        grown = reached.copy()
        for axis in range(3):
            ahead, behind = [slice(None)] * 3, [slice(None)] * 3
            ahead[axis], behind[axis] = slice(1, None), slice(None, -1)
            grown[tuple(ahead)] |= reached[tuple(behind)]
            grown[tuple(behind)] |= reached[tuple(ahead)]
        grown &= occ
        if np.array_equal(grown, reached):
            return reached
        reached = grown


def _shell(rigged: Fiche, grid: Grid, mask: np.ndarray, moves: dict[str, np.ndarray]) -> smooth.Shell:
    """The smooth shell of some cells of the creature lying, with no corner of it under the ground.

    Where the skin meets the ground the field has an edge, and a corner brought onto the surface
    there may overshoot and end a little under y = 0: it is put back on the ground.
    """
    made = smooth.shell(rigged, grid, mask, pose=moves)
    positions = made.positions.copy()
    positions[:, 1] = np.maximum(positions[:, 1], 0.0)
    return replace(made, positions=positions)


def lie(fiche: Fiche, coarse: int) -> Lying:
    """The creature of a fiche lying asleep, near and far; the far cells are `coarse` times bigger.

    `mesh.EmptyPiece`, which says what to raise, when the posture leaves nothing of it over the
    ground, or nothing that does not glow.
    """
    rigged, moves = rig(fiche), matrices(fiche)
    made = sculpt.sculpt(rigged, pose=moves, ground=GROUND)
    grid = painted(rigged, made)
    # What glows is told by the bone each volume hangs from awake: the joints do not say it. The
    # ground, which cuts, owns no cell.
    awake = np.asarray([fiche.bone_index(volume.bone) for volume in _shown(fiche)], dtype=np.uint8)[made.owner]
    glows = grid.occ & np.asarray([bone.glow for bone in fiche.bones])[awake]
    far_grid = painted(rigged, sculpt.sculpt(rigged, pose=moves, coarse=coarse, ground=GROUND))
    if not (grid.occ & ~glows).any() or not far_grid.occ.any():
        root = next(joint.name for joint in _skeleton(fiche).joints if joint.parent is None)
        left = "only what glows of it" if glows.any() else "nothing of it"
        raise mesh.EmptyPiece(f"[asleep] leaves {left} over the ground: raise the `ty` of its root joint, {root}")
    body = _shell(rigged, grid, grid.occ & ~glows, moves)
    glow = _shell(rigged, grid, glows, moves) if glows.any() else None

    far = _shell(rigged, far_grid, far_grid.occ, moves)

    # What the ground cut is counted on the creature sculpted once more without it, with far
    # cells: those whose centre is under y = 0.
    afloat = replace(rigged, volumes=rigged.volumes[:-1])
    whole = sculpt.sculpt(afloat, pose=moves, coarse=coarse)
    under = whole.occ & (sculpt.centres(whole)[..., 1] < 0.0)

    snout = None
    if _SNOUT in fiche.points:
        x, y, z = (moves[fiche.points_asleep[_SNOUT]] @ np.append(fiche.points[_SNOUT][1], 1.0))[:3]
        snout = (float(x), float(y), float(z))
    corners = body.positions if glow is None else np.concatenate([body.positions, glow.positions])
    spans = (corners.max(axis=0) - corners.min(axis=0)).astype(np.float64)
    return Lying(
        body=body,
        glow=glow,
        far=far,
        grid=grid,
        bone=awake,
        snout=snout,
        sunk=float(under.sum() / whole.occ.sum()),
        adrift=int(grid.occ.sum() - _grounded(grid.occ).sum()),
        # The grid starts on the ground: its lowest layer is the cells that touch it. The far
        # one, as for `sunk`: the two are measured on the same cells.
        rests=float(far_grid.occ[:, 0, :].sum() * far_grid.studs_per_brick**2),
        footprint=(float(spans[0]), float(spans[2])),
    )
