"""What can be measured of a creature before anybody looks at it, and what makes it the same."""

from __future__ import annotations

import hashlib
import json
from dataclasses import dataclass, replace
from pathlib import Path

import numpy as np

from . import fiche as fiches
from . import clips, mesh, pipeline, reduce, sculpt

# The most triangles of any creature: its near pieces together, and each of its far meshes. Not
# measured on a phone (decision D109 of spec 002). A creature has a ceiling of its own under them.
MAX_TRIS_NEAR, MAX_TRIS_FAR = fiches.MAX_TRIS, reduce.MAX_FAR_TRIS
# Shares of cells of the grid. A big head and big eyes read as cute; the vivid colour is kept
# scarce.
MAX_HEAD_SHARE, MAX_EYE_SHARE, MAX_GLOW_SHARE = 0.45, 0.04, 0.10
# The bones of the heads: one, or three.
HEADS = ("Head", "HeadL", "HeadR")
# How far from the ground, in studs, the lowest cell of a standing creature may be.
GROUND = 0.05
# The same asleep, measured on the far mesh, whose cells are bigger: half of one is the margin,
# so that it passes only when its lowest cell stands on the ground.
GROUND_ASLEEP_BRICKS = 0.5
# A sleeping body settles into the ground, and is not buried in it: the most of its cells that may
# be under it. And it rests on patches, not on points: the least of its footprint that has to
# touch the ground. Both are measured on its far cells (`asleep.Lying`).
MAX_SUNK_SHARE, MIN_REST_SHARE = 0.06, 0.10
# How far past the box of its fiche a mutation may reach with what it grows, as a share of it. The
# size of a creature tells its rarity, so it is little.
MUTATION_ROOM = 0.15
IDENTITY_FILE = "identity.json"
# The mark of the style in an identity.json. One without it is of the voxel style (decision D113).
STYLE = "lowpoly"


@dataclass(frozen=True)
class Problem:
    rule: str
    value: float
    limit: float
    message: str


def _bricks(build: pipeline.Build, bone: str) -> int:
    names = build.grid.bones
    if bone not in names:
        return 0
    return int((build.grid.occ & (build.grid.bone == names.index(bone))).sum())


def check(build: pipeline.Build, reduced: reduce.Reduced) -> list[Problem]:
    """Every measurable rule the creature breaks, with its figure and its limit.

    The triangles are counted on the reduced meshes, which are what the game draws. The rest is
    measured on the grid and on the far shell asleep, and on the creature lying when it has a
    sleeping body.
    """
    found: list[Problem] = []

    def over(rule: str, value: float, limit: float, what: str) -> None:
        if value > limit:
            found.append(Problem(rule, value, limit, f"{what}: {value:g}, and the limit is {limit:g}"))

    fiche, grid = build.fiche, build.grid
    near = sum(mesh.triangle_count(piece) for piece in reduced.pieces.values())
    ceiling, whose = fiche.triangles, "the ceiling of its fiche"
    if MAX_TRIS_NEAR < ceiling:
        ceiling, whose = MAX_TRIS_NEAR, "the cap of every creature"
    over("triangles_near", near, ceiling, f"triangles of the pieces, against {whose}")
    far_ceiling = min(reduce.far_budget(fiche), MAX_TRIS_FAR)
    for name, far in (("asleep", reduced.far_sleep), ("standing", reduced.far_stand)):
        over("triangles_far", mesh.triangle_count(far), far_ceiling, f"triangles of the far mesh {name}")

    where = np.argwhere(grid.occ)
    side = grid.studs_per_brick
    room = 1.0 + (MUTATION_ROOM if fiche.mutation else 0.0)
    spans = (where.max(axis=0) + 1 - where.min(axis=0)) * side
    for axis, name in enumerate(("width", "height", "length")):
        over("fits_size", float(spans[axis]), round(fiche.size[axis] * room, 3) + side, f"{name} in studs")

    # With several heads none of them may be big, and their eyes are measured against them all.
    body, heads = _bricks(build, "Body"), [_bricks(build, name) for name in HEADS]
    eyes = sum(_bricks(build, bone.name) for bone in fiche.bones if fiches.is_eyes(bone.name))
    if max(heads) and body:
        over("head_share", round(max(heads) / body, 3), MAX_HEAD_SHARE, "cells of the head for each one of the body")
    if eyes and sum(heads):
        over("eye_share", round(eyes / sum(heads), 3), MAX_EYE_SHARE, "cells of the eyes for each one of the head")
    glowing = sum(_bricks(build, bone.name) for bone in fiche.bones if bone.glow)
    over("glow_share", round(glowing / len(where), 3), MAX_GLOW_SHARE, "share of cells that glow")

    lowest = float((where[:, 1].min() - grid.origin[1]) * side)
    if abs(lowest) > GROUND:
        found.append(Problem("feet_on_ground", lowest, GROUND, f"the lowest cell is {lowest:g} studs from the ground"))
    resting = float(build.far_sleep.positions[:, 1].min())
    margin = GROUND_ASLEEP_BRICKS * side * pipeline.FAR_COARSE
    if abs(resting) > margin:
        found.append(Problem("sleeps_on_ground", resting, margin,
                             f"asleep, its lowest point is {resting:g} studs from the ground: it floats or sinks"))  # fmt: skip
    if build.lying is not None:
        lying = build.lying
        bodies = [made for made in (reduced.sleep_body, reduced.sleep_glow) if made is not None]
        over("triangles_asleep", sum(mesh.triangle_count(made) for made in bodies), ceiling,
             f"triangles of the sleeping body and its glow, against {whose}")  # fmt: skip
        if lying.adrift:
            found.append(Problem("asleep_floats", lying.adrift, 0,
                                 f"asleep, {lying.adrift} cells float, joined to nothing that touches the ground, "
                                 "and the limit is 0"))  # fmt: skip
        over("asleep_sunk", round(lying.sunk, 3), MAX_SUNK_SHARE, "asleep, share of its cells under the ground")
        wide, long = lying.footprint
        rests = round(lying.rests / (wide * long), 3)
        if rests < MIN_REST_SHARE:
            found.append(Problem("asleep_rests", rests, MIN_REST_SHARE,
                                 "asleep, it hardly rests on the ground: the share of its footprint that touches it "
                                 f"is {rests:g}, and the least is {MIN_REST_SHARE:g}"))  # fmt: skip
    if build.removed:
        found.append(Problem("loose_bricks", build.removed, 0, f"{build.removed} loose cells were taken away"))
    return found


def _middle(points: np.ndarray) -> np.ndarray | None:
    """The middle of the box of those points that are not under the ground; None when all are."""
    shown = points[points[:, 1] >= 0.0]
    return (shown.min(axis=0) + shown.max(axis=0)) / 2.0 if len(shown) else None


def swap(build: pipeline.Build) -> tuple[float, np.ndarray | None]:
    """How far the pieces are from the sleeping body in the frame they take its place, in studs.

    The pieces are where the first key of Awake puts them. First, how much higher their highest
    point is than the one of the sleeping body, on the unreduced shells. Then where the middle of
    their head is, seen from the middle of the head asleep: (x, y, z), or None when there is no
    head over the ground in one of the two. The middle is that of the box of the centres of the
    cells of the bone Head, without the ones under the ground, which nobody sees.
    """
    fiche, lying = build.fiche, build.lying
    moves = clips.pose_at(fiche, build.clips["Awake"], 0.0)

    def moved(bone: str, points: np.ndarray) -> np.ndarray:
        return points @ moves[bone][:3, :3].T + moves[bone][:3, 3]

    top = max(float(moved(piece.name, piece.shell.positions + np.asarray(piece.pivot))[:, 1].max())
              for piece in build.pieces)  # fmt: skip
    slept = max(float(made.positions[:, 1].max()) for made in (lying.body, lying.glow) if made is not None)
    apart = None
    if "Head" in build.grid.bones:
        head = fiche.bone_index("Head")
        rises = _middle(moved("Head", sculpt.centres(build.grid)[build.grid.occ & (build.grid.bone == head)]))
        lies = _middle(sculpt.centres(lying.grid)[lying.grid.occ & (lying.bone == head)])
        if rises is not None and lies is not None:
            apart = rises - lies
    return top - slept, apart


def notices(build: pipeline.Build) -> list[str]:
    """What a person writing the sleep of a creature should know, and is no problem of it."""
    fiche, lying = build.fiche, build.lying
    if lying is None:
        return [f"{fiche.id} has no sleeping body yet: it needs its `[asleep]` before it is approved"]
    found = []
    if not _posture(fiche.asleep):
        found.append(f"{fiche.id}: its `[asleep]` bends no joint, so its sleeping body is the standing one: "
                     "write its posture in `[asleep.pose.<Joint>]`")  # fmt: skip
    glowing = [bone.name for bone in fiche.bones if bone.glow and not fiches.is_eyes(bone.name)]
    if glowing and lying.glow is None:
        found.append(f"{fiche.id}: awake it glows ({', '.join(glowing)}), and nothing of it glows asleep: "
                     "its posture leaves that under the ground or inside the body")  # fmt: skip
    higher, apart = swap(build)
    said = (f"{fiche.id}: when its pieces take the place of the sleeping body, their highest point is "
            f"{abs(higher):.2f} studs {'under' if higher < 0 else 'over'} that of the sleeping body")  # fmt: skip
    if apart is not None:
        x, y, z = apart
        said += (f", and the middle of the head {np.linalg.norm(apart):.2f} studs from where it slept "
                 f"(x {x:+.2f}, y {y:+.2f}, z {z:+.2f})")  # fmt: skip
    found.append(f"{said}; `[sleep_pose]` moves them")
    return found


def _posture(skeleton: fiches.Asleep) -> list[tuple]:
    """What the sleeping posture does to every joint it moves, in the order of their names.

    A turn of no degrees and a joint that is left as it was say nothing: a fiche that writes them
    down is the same creature as one that does not.
    """
    found = []
    for joint, bend in sorted(skeleton.pose.items()):
        turns = tuple(turn for turn in bend.turns if turn[1] != 0.0)
        # Adding zero turns a -0.0 into 0.0, which is written another way.
        shift = tuple(value + 0.0 for value in bend.shift)
        if replace(bend, turns=turns) != fiches.Bend():
            found.append((joint, turns, shift, bend.scale))
    return found


def identity(build: pipeline.Build) -> str:
    """A fingerprint of the sculpted fiche: what «the same creature» means (decision D112).

    Its cells, its bones, its ceiling of triangles and its clips; and with a sleeping body, its
    sculpting skeleton, its posture, its cells asleep and how it breathes. What that posture
    copies and the side it lies on are only told to a person, so they are not in it. The
    triangles of its meshes are not in it either: what another Blender reduces in another way is
    the same creature, with other meshes (`reduce.digest` tells those apart).
    """
    digest = hashlib.sha256()
    grid = build.grid

    def feed(*values) -> None:
        for value in values:
            digest.update(value if isinstance(value, bytes) else repr(value).encode())

    def rounded(values: np.ndarray) -> bytes:
        # Adding zero turns a -0.0 into 0.0, which has other bytes.
        return (np.round(np.asarray(values, dtype=np.float64), 4) + 0.0).tobytes()

    fiche = build.fiche
    feed(fiche.id, fiche.body, fiche.size, fiche.bones, sorted(fiche.points.items()), fiche.triangles)
    feed(sorted(fiche.sleep_pose.items()))
    feed(grid.occ.shape, np.packbits(grid.occ).tobytes(), grid.color[grid.occ].tobytes())
    feed(grid.bone[grid.occ].tobytes(), grid.palette, grid.bones, grid.studs_per_brick, grid.origin)
    for piece in build.pieces:
        feed(piece.name, piece.bricks, piece.glow)
    for name, clip in build.clips.items():
        feed(name, clip.seconds, clip.loop, clip.hidden)
        for bone in sorted(clip.tracks):
            feed(bone, rounded(clip.tracks[bone]))
        if clip.bubble is not None:
            feed(rounded(clip.bubble))
    # All of it apart and at the end: a creature without a sleeping body keeps the identity it had.
    if fiche.asleep is not None and build.lying is not None:
        lying = build.lying.grid
        feed(fiche.asleep.joints, _posture(fiche.asleep))
        feed([volume.asleep for volume in fiche.volumes], sorted(fiche.points_asleep.items()))
        feed(lying.occ.shape, np.packbits(lying.occ).tobytes(), lying.color[lying.occ].tobytes(), lying.palette)
        feed(sorted(build.breaths.items()))
    # And the same for a mutation: the tones of its facets are given to its reduced meshes, so no
    # cell says them. The mutations a base has are not in its identity (decision D97).
    if fiche.mutation:
        feed(fiche.mutation, [(each.name, each.main, each.tones, each.shimmer) for each in fiche.materials])
    return digest.hexdigest()


def regressions(approved: Path, fichas: Path) -> tuple[list[str], list[str]]:
    """The approved creatures whose fiche no longer builds what was approved, and the pending ones.

    A creature approved in the voxel style is pending its low poly version: it is in the second
    list and never in the first, whatever its fiche builds today (decision D113).
    """
    changed, pending = [], []
    for stored in sorted(approved.glob(f"*/{IDENTITY_FILE}")):
        creature = stored.parent.name
        try:
            kept = json.loads(stored.read_text(encoding="utf-8"))
            if not isinstance(kept, dict):
                raise ValueError(f"{stored} does not say what was approved")
            if kept.get("style") != STYLE:
                pending.append(creature)
                continue
            same = identity(pipeline.build(fiches.load(fichas / f"{creature}.toml"))) == kept["identity"]
        except (OSError, ValueError, KeyError):
            # A fiche that is gone or no longer builds is not what was approved either.
            same = False
        if not same:
            changed.append(creature)
    return changed, pending
