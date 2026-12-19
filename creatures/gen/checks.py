"""What can be measured of a creature before anybody looks at it, and what makes it the same."""

from __future__ import annotations

import hashlib
import json
from dataclasses import dataclass
from pathlib import Path

import numpy as np

from . import fiche as fiches
from . import mesh, pipeline, smooth

# Starting caps, not measured on a phone (decisions D67 and D91 of spec 002).
MAX_TRIS_NEAR, MAX_TRIS_FAR = 16000, 2500
# The fewest bricks along the longest side: under it a creature reads as a few big blocks.
MIN_BRICKS_LONG = 50
# Shares of bricks. A big head and big eyes read as cute; the vivid colour is kept scarce.
MAX_HEAD_SHARE, MAX_EYE_SHARE, MAX_GLOW_SHARE = 0.45, 0.04, 0.10
# How far from the ground, in studs, the lowest brick of a standing creature may be.
GROUND = 0.05
# The same asleep, measured on the far mesh, whose bricks are bigger: half of one is the margin,
# so that it passes only when its lowest brick stands on the ground.
GROUND_ASLEEP_BRICKS = 0.5
IDENTITY_FILE = "identity.json"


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


def check(build: pipeline.Build) -> list[Problem]:
    """Every measurable rule the creature breaks, with its figure and its limit."""
    found: list[Problem] = []

    def over(rule: str, value: float, limit: float, what: str) -> None:
        if value > limit:
            found.append(Problem(rule, value, limit, f"{what}: {value:g}, and the limit is {limit:g}"))

    fiche, grid = build.fiche, build.grid
    near = sum(mesh.triangle_count(smooth.as_mesh(piece.shell)) for piece in build.pieces)
    over("triangles_near", near, MAX_TRIS_NEAR, "triangles of the pieces")
    for name, far in (("asleep", build.far_sleep), ("standing", build.far_stand)):
        over("triangles_far", mesh.triangle_count(smooth.as_mesh(far)), MAX_TRIS_FAR, f"triangles of the far mesh {name}")

    where = np.argwhere(grid.occ)
    side = grid.studs_per_brick
    spans = (where.max(axis=0) + 1 - where.min(axis=0)) * side
    for axis, name in enumerate(("width", "height", "length")):
        over("fits_size", float(spans[axis]), fiche.size[axis] + side, f"{name} in studs")
    longest = int((where.max(axis=0) + 1 - where.min(axis=0)).max())
    if longest < MIN_BRICKS_LONG:
        found.append(Problem("detail", longest, MIN_BRICKS_LONG,
                             f"{longest} bricks along its longest side, and it needs {MIN_BRICKS_LONG}: use smaller bricks"))  # fmt: skip

    body, head, eyes = _bricks(build, "Body"), _bricks(build, "Head"), _bricks(build, "Eyes")
    if head and body:
        over("head_share", round(head / body, 3), MAX_HEAD_SHARE, "bricks of the head for each one of the body")
    if eyes and head:
        over("eye_share", round(eyes / head, 3), MAX_EYE_SHARE, "bricks of the eyes for each one of the head")
    glowing = sum(_bricks(build, bone.name) for bone in fiche.bones if bone.glow)
    over("glow_share", round(glowing / len(where), 3), MAX_GLOW_SHARE, "share of bricks that glow")

    lowest = float((where[:, 1].min() - grid.origin[1]) * side)
    if abs(lowest) > GROUND:
        found.append(Problem("feet_on_ground", lowest, GROUND, f"the lowest brick is {lowest:g} studs from the ground"))
    resting = float(build.far_sleep.positions[:, 1].min())
    margin = GROUND_ASLEEP_BRICKS * side * pipeline.FAR_COARSE
    if abs(resting) > margin:
        found.append(Problem("sleeps_on_ground", resting, margin,
                             f"asleep, its lowest point is {resting:g} studs from the ground: it floats or sinks"))  # fmt: skip
    if build.removed:
        found.append(Problem("loose_bricks", build.removed, 0, f"{build.removed} loose bricks were taken away"))
    return found


def identity(build: pipeline.Build) -> str:
    """A fingerprint of the bricks and of the clips: what «the same creature» means (decision D60)."""
    digest = hashlib.sha256()
    grid = build.grid

    def feed(*values) -> None:
        for value in values:
            digest.update(value if isinstance(value, bytes) else repr(value).encode())

    def rounded(values: np.ndarray) -> bytes:
        # Adding zero turns a -0.0 into 0.0, which has other bytes.
        return (np.round(np.asarray(values, dtype=np.float64), 4) + 0.0).tobytes()

    fiche = build.fiche
    feed(fiche.id, fiche.body, fiche.size, fiche.bones, sorted(fiche.points.items()))
    if fiche.sleep_pose:
        # Fed only when there is one, so that the creatures approved before it keep their identity.
        feed(sorted(fiche.sleep_pose.items()))
    feed(grid.occ.shape, np.packbits(grid.occ).tobytes(), grid.color[grid.occ].tobytes())
    feed(grid.bone[grid.occ].tobytes(), grid.palette, grid.bones, grid.studs_per_brick, grid.origin)
    for piece in build.pieces:
        feed(piece.name, piece.bricks, piece.glow, len(smooth.as_mesh(piece.shell).triangles))
    for far in (build.far_sleep, build.far_stand):
        feed(len(far.triangles), rounded(far.positions.min(axis=0)), rounded(far.positions.max(axis=0)))
    for name, clip in build.clips.items():
        feed(name, clip.seconds, clip.loop, clip.hidden)
        for bone in sorted(clip.tracks):
            feed(bone, rounded(clip.tracks[bone]))
        if clip.bubble is not None:
            feed(rounded(clip.bubble))
    return digest.hexdigest()


def regressions(approved: Path, fichas: Path) -> list[str]:
    """The approved creatures whose fiche no longer builds what was approved."""
    changed = []
    for stored in sorted(approved.glob(f"*/{IDENTITY_FILE}")):
        creature = stored.parent.name
        try:
            expected = json.loads(stored.read_text(encoding="utf-8"))["identity"]
            same = identity(pipeline.build(fiches.load(fichas / f"{creature}.toml"))) == expected
        except (OSError, ValueError, KeyError):
            # A fiche that is gone or no longer builds is not what was approved either.
            same = False
        if not same:
            changed.append(creature)
    return changed
