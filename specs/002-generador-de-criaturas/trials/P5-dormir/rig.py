"""Trial P5: the Snorehorn with more joints than its fiche has, sculpted whole in one posture.

The fiche is not touched. `rigged` builds a copy of it in which the volumes hang from more bones,
each with its own pivot: a spine of three parts, a neck, and every leg in three. `matrices` turns
a posture (angles per joint) into a matrix per bone, and `shell` sculpts the whole creature in
that posture as one closed mesh that rests on the ground: what is under it is cut away.

Axes as in the fiche: x to the creature's right, y up, z to its back. A turn is in degrees, about
x, y and z, as `gen.clips._turn` has it: rx < 0 tips the nose down, rx > 0 swings a leg forward,
ry > 0 turns the nose to the creature's left, rz > 0 rolls the creature onto its left side.
"""

from __future__ import annotations

import dataclasses
import math

import numpy as np

from gen import clips, paint, sculpt, smooth
from gen.fiche import Bone, Fiche, Volume
from gen.grid import Grid

GROUND = "Ground"

# name, parent, pivot (of the left side when it is mirrored), mirrored
JOINTS = (
    ("Chest", None, (0.0, 2.3, -0.6), False),
    # The spine bends behind the hump and again in front of the hips.
    ("Belly", "Chest", (0.0, 2.35, -0.15), False),
    # The soft underside, on its own so that it can sag and spread under its weight.
    ("Paunch", "Belly", (0.0, 1.75, 0.3), False),
    ("Hips", "Belly", (0.0, 2.3, 0.95), False),
    ("Haunch", "Hips", (-0.67, 1.97, 1.5), True),
    ("Tail", "Hips", (0.0, 2.55, 2.1), False),
    # The neck turns inside the hump; the head on the ball of its skull, as in the fiche.
    ("Neck", "Chest", (0.0, 2.75, -1.3), False),
    ("Head", "Neck", (0.0, 2.4, -2.35), False),
    ("Horn", "Head", (0.0, 2.92, -2.5), False),
    ("Beard", "Head", (0.0, 1.66, -2.55), False),
    ("Tuft", "Chest", (0.0, 1.55, -1.6), False),
    # Front leg: shoulder, elbow, wrist. The points are the ends of the fiche's capsules.
    ("Arm", "Chest", (-0.86, 1.68, -0.98), True),
    ("Forearm", "Arm", (-0.9, 1.15, -0.76), True),
    ("HoofF", "Forearm", (-0.9, 0.5, -0.98), True),
    # Hind leg: hip, knee, hock.
    ("Thigh", "Hips", (-0.76, 1.65, 1.42), True),
    ("Shank", "Thigh", (-0.8, 1.15, 1.18), True),
    ("HoofB", "Shank", (-0.8, 0.55, 1.62), True),
)

# The bone of every volume of the fiche, by its name without the L or R of its side.
OF_VOLUME = {
    "belly": "Paunch", "brisket": "Chest", "barrel": "Belly", "withers": "Chest", "rump": "Hips",
    "neck": "Neck", "shoulder": "Chest", "haunch": "Haunch",
    "tuft_a": "Tuft", "tuft_b": "Tuft", "tuft_c": "Tuft",
    "beard_a": "Beard", "beard_b": "Beard", "beard_c": "Beard",
    "arm": "Arm", "forearm": "Forearm", "hoof_f": "HoofF",
    "shank": "Thigh", "hock": "Shank", "hoof_b": "HoofB",
    "tail": "Tail", "tail_tuft": "Tail",
}  # fmt: skip
SIDED = {name for name, _, _, mirrored in JOINTS if mirrored}
# Asleep the eyes are shut: the volume that glows in the socket is left out.
LEFT_OUT = {"eye"}
# The spikes of the hump in front of this z follow the chest; the rest, the middle of the back.
SPINE_SPLIT = -0.2


def _side(name: str) -> tuple[str, str]:
    return (name[:-1], name[-1]) if name[-1] in "LR" else (name, "")


def rigged(fiche: Fiche) -> Fiche:
    """A copy of the fiche with the joints of JOINTS, and the ground as a volume that cuts."""
    bones = []
    for name, parent, pivot, mirrored in JOINTS:
        for side in ("L", "R") if mirrored else ("",):
            at = (-pivot[0], pivot[1], pivot[2]) if side == "R" else pivot
            above = parent + side if parent in SIDED else parent
            bones.append(Bone(name + side, above, at, False))
    bones.append(Bone(GROUND, None, (0.0, 0.0, 0.0), False))

    volumes = []
    for volume in fiche.volumes:
        base, side = _side(volume.name)
        if base in LEFT_OUT:
            continue
        if base in OF_VOLUME:
            bone = OF_VOLUME[base]
            bone = bone + side if bone in SIDED else bone
        elif base.startswith("hump_"):
            bone = "Chest" if volume.a[2] < SPINE_SPLIT else "Belly"
        else:
            bone = volume.bone  # the head and the horn, as they are
        if bone == "Body":
            raise KeyError(f"{volume.name} has no bone in the rig")
        volumes.append(dataclasses.replace(volume, bone=bone))
    # Everything under y = 0 is cut away: the creature rests on flat patches, not on points.
    volumes.append(
        Volume(GROUND, GROUND, "box", (0.0, -50.0, 0.0), None, (100.0, 50.0, 100.0),
               fiche.materials[0].name, 0.0, True, False)  # fmt: skip
    )
    return dataclasses.replace(fiche, bones=tuple(bones), volumes=tuple(volumes))


def matrices(rig: Fiche, pose: dict[str, dict[str, float]]) -> dict[str, np.ndarray]:
    """The 4 x 4 matrix of every bone for a posture.

    A posture gives, for the bones it moves, rx, ry, rz in degrees (or `turns`, a list of turns
    in the order they are made), tx, ty, tz in studs and, for a soft part that spreads, sx, sy,
    sz. A bone turns about its pivot and is carried by its parent.
    """
    unknown = set(pose) - {bone.name for bone in rig.bones}
    if unknown:
        raise KeyError(f"not bones of the rig: {sorted(unknown)}")
    found: dict[str, np.ndarray] = {}
    for bone in rig.bones:
        v = pose.get(bone.name, {})
        pivot = np.asarray(bone.pivot, dtype=np.float64)
        if "turns" in v:
            # One turn after another, each about an axis of the parent: [("y", -65), ("z", -12)]
            # is the neck swung to the side and then let down. The ball of a shoulder or a hip
            # turns a limb about its own length first ("y") and then swings it.
            turn = np.eye(3)
            for axis, degrees in v["turns"]:
                turn = clips._turn(*[degrees if axis == name else 0.0 for name in "xyz"]) @ turn
        else:
            turn = clips._turn(v.get("rx", 0.0), v.get("ry", 0.0), v.get("rz", 0.0))
        turn = turn @ np.diag([v.get("sx", 1.0), v.get("sy", 1.0), v.get("sz", 1.0)])
        local = np.eye(4)
        local[:3, :3] = turn
        local[:3, 3] = pivot + [v.get("tx", 0.0), v.get("ty", 0.0), v.get("tz", 0.0)] - turn @ pivot
        found[bone.name] = local if bone.parent is None else found[bone.parent] @ local
    return found


def where(rig: Fiche, moves: dict[str, np.ndarray]) -> dict[str, np.ndarray]:
    """Where the pivot of every bone ends up in a posture: the joints, in studs."""
    return {
        bone.name: (moves[bone.name] @ np.append(bone.pivot, 1.0))[:3] for bone in rig.bones if bone.name != GROUND
    }


def shell(rig: Fiche, moves: dict[str, np.ndarray], coarse: int = 1) -> smooth.Shell:
    """The whole creature in a posture as one closed mesh, cut flat where it meets the ground.

    As `gen.sculpt.sculpt` and `gen.smooth.shell` make the far mesh, but nothing loose is taken
    away: a hoof whose leg is under the ground still lies there.
    """
    side = rig.studs_per_brick * coarse
    of_volume = [moves.get(volume.bone, np.eye(4)) for volume in rig.volumes]
    low, high = np.full(3, np.inf), np.full(3, -np.inf)
    for volume, move in zip(rig.volumes, of_volume):
        if volume.name == GROUND:
            continue
        centre, radius = sculpt._reach(volume)
        centre = (move @ np.append(centre, 1.0))[:3]
        radius *= float(np.linalg.norm(move[:3, :3], axis=0).max())
        low, high = np.minimum(low, centre - radius), np.maximum(high, centre + radius)
    low[1] = max(low[1], 0.0)
    first = [math.floor(v / side) - 2 for v in low]
    shape = tuple(math.ceil(high[i] / side) + 2 - first[i] for i in range(3))
    origin = (float(-first[0]), float(-first[1]), float(-first[2]))

    blank = sculpt.Sculpt(np.zeros(shape, dtype=bool), None, None, origin, side, 0)
    points = sculpt.centres(blank).reshape(-1, 3)
    total, solid, distance = sculpt._shape(rig, points, of_volume)
    occ = (total < 0).reshape(shape)
    # The nearest solid volume owns a cell; the last one that holds its centre wins over it.
    owner, best = np.zeros(len(points), dtype=np.int16), np.full(len(points), np.inf)
    for index, d in solid:
        nearer = d < best
        owner[nearer], best[nearer] = index, d[nearer]
    for index, d in solid:
        owner[d < 0] = index
    tint = np.full(len(points), -1, dtype=np.int16)
    for index, volume in enumerate(rig.volumes):
        if volume.paint:
            tint[distance(index) < 0] = index
    made = sculpt.Sculpt(occ, owner.reshape(shape), tint.reshape(shape), origin, side, 0)
    color, palette = paint.paint(rig, made)
    grid = Grid(occ, color, np.zeros(shape, dtype=np.uint8), palette, ("Whole",), side, origin)
    return smooth.shell(rig, grid, occ, pose=moves)
