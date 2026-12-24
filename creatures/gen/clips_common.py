"""What the clips of every body plan are made with: the keys, the pose they give and the ground.

The gate is `clips`, which has what the rest of the generator uses. A plan has a module of its own
(`clips_quadruped`, `clips_crawler`…), and they all take what they share from here.
"""

from __future__ import annotations

import math
from collections.abc import Callable
from dataclasses import dataclass

import numpy as np

from .fiche import ROOT, Fiche, Vec3, Volume

RX, RY, RZ, TX, TY, TZ = range(6)
CHANNELS = {"rx": RX, "ry": RY, "rz": RZ, "tx": TX, "ty": TY, "tz": TZ}
FRONT_LEGS, BACK_LEGS = ("LegFL", "LegFR"), ("LegBL", "LegBR")

# `add(bones, channel, values)`: adds one value per key to a channel of those bones.
# `put(bones, rx=…, ty=…)`: sets those channels of the posture of those bones.
# Both leave out the bones the creature does not have.
Add = Callable[[object, int, np.ndarray], None]
Put = Callable[..., None]


@dataclass(frozen=True)
class Move:
    """What a plan does in one clip: `play(fiche, t, add)` adds to its keys, at the seconds `t`."""

    seconds: float
    play: Callable[[Fiche, np.ndarray, Add], None]


@dataclass(frozen=True)
class Clip:
    name: str
    seconds: float
    loop: bool
    tracks: dict[str, np.ndarray]  # bone -> (keys, 6)
    hidden: tuple[str, ...]  # pieces not shown while it plays
    bubble: np.ndarray | None  # the snore bubble's radius in studs, one per key


def balls(capsule: Volume) -> tuple[tuple[Vec3, float], tuple[Vec3, float]]:
    """The ball at each end of a capsule: its centre and its radius. The capsule is what they span."""
    radius = capsule.radii[0]
    return (capsule.a, radius), (capsule.b, radius if capsule.tip is None else capsule.tip)


def belly(fiche: Fiche) -> float:
    """How far over the ground the underside of the body is: how far it can come down to lie."""
    lows = []
    for volume in fiche.volumes:
        if volume.bone != ROOT or volume.cut or volume.paint:
            continue
        if volume.shape == "capsule":
            lows.append(min(end[1] - radius for end, radius in balls(volume)))
        else:
            lows.append(volume.a[1] - volume.radii[1])
    return max(min(lows), 0.0) if lows else 0.0


def lowest(fiche: Fiche, pose: dict[str, np.ndarray]) -> float:
    """How high the lowest point of the creature is in `pose`, from its volumes.

    Each solid volume is taken as it is written, without the melting between them: an ellipsoid
    and a box turned with their bone, a capsule by the ball of each end, which for one that
    tapers are of two sizes.
    """
    found = math.inf
    matrices = key_matrices(fiche, pose)
    for volume in fiche.volumes:
        if volume.cut or volume.paint:
            continue
        matrix = matrices[volume.bone]
        up = matrix[1, :3]  # how much each of the volume's own axes points up
        radii = np.asarray(volume.radii)
        if volume.shape == "capsule":
            ends = balls(volume)
        elif volume.shape == "box":
            ends = ((volume.a, float(np.abs(up) @ radii)),)
        else:
            ends = ((volume.a, float(np.linalg.norm(up * radii))),)
        for end, reach in ends:
            height = float(up @ np.asarray(end) + matrix[1, 3])
            found = min(found, height - reach)
    return found


def ease(share: np.ndarray) -> np.ndarray:
    """From 0 to 1, slow at both ends; still before 0 and after 1."""
    share = np.clip(share, 0.0, 1.0)
    return share * share * (3.0 - 2.0 * share)


def chain(fiche: Fiche, first: str) -> tuple[str, ...]:
    """The bones of a limb in pieces, from its root to its tip: `Tail`, `Tail2`, `Tail3`…"""
    names = {bone.name for bone in fiche.bones}
    found = [first] if first in names else []
    while found and f"{first}{len(found) + 1}" in names:
        found.append(f"{first}{len(found) + 1}")
    return tuple(found)


def step(phase: np.ndarray, planted: float) -> tuple[np.ndarray, np.ndarray]:
    """A foot over a stride: how far forward it is, from 1 to -1, and how high, from 0 to 1.

    `phase` counts strides. For the first `planted` of each it is on the ground, and goes back at
    one speed, that of the ground under a creature that does not slide. Then it is lifted and
    brought forward again.
    """
    phase = np.mod(np.round(phase, 9), 1.0)
    air = np.clip((phase - planted) / (1.0 - planted), 0.0, 1.0)
    forward = np.where(phase < planted, 1.0 - 2.0 * phase / planted, 2.0 * ease(air) - 1.0)
    return forward, np.sin(math.pi * air) * (air > 0.0)


def _turn(rx: float, ry: float, rz: float) -> np.ndarray:
    """The matrix Rx . Ry . Rz: the same turn CFrame.Angles(rx, ry, rz) gives in Roblox.

    Read as moves of the piece, that is the turn about z first, then about y, then about x.
    """
    cx, sx = math.cos(math.radians(rx)), math.sin(math.radians(rx))
    cy, sy = math.cos(math.radians(ry)), math.sin(math.radians(ry))
    cz, sz = math.cos(math.radians(rz)), math.sin(math.radians(rz))
    about_x = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
    about_y = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]])
    about_z = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]])
    return about_x @ about_y @ about_z


def key_matrices(fiche: Fiche, key: dict[str, np.ndarray]) -> dict[str, np.ndarray]:
    """The 4 x 4 matrix of every bone, in model space, for one key of six numbers per bone."""
    found: dict[str, np.ndarray] = {}
    for bone in fiche.bones:
        values = key.get(bone.name, np.zeros(6))
        pivot = np.asarray(bone.pivot, dtype=np.float64)
        local = np.eye(4)
        local[:3, :3] = _turn(values[RX], values[RY], values[RZ])
        # Turn about the pivot, then shift.
        local[:3, 3] = pivot + values[TX:] - local[:3, :3] @ pivot
        found[bone.name] = local if bone.parent is None else found[bone.parent] @ local
    return found
