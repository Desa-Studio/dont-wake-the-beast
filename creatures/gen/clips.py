"""Sleep postures, the animations of the bones and the breath of a sleeping body, as data.

A clip holds, for every bone that moves, one key each 1/15 s: its turn about x, y and z in degrees
and its shift in studs, both from the rest pose of the fiche. A bone turns about its pivot and is
carried by its parent. The game interpolates between keys.
"""

from __future__ import annotations

import math
from dataclasses import dataclass

import numpy as np

from .fiche import MAX_TURN as fiches_max_turn
from .fiche import ROOT, Fiche, FicheError, Vec3, Volume

CLIPS = ("Sleep", "Stir", "Awake", "Idle", "Walk", "Run")
# The ones played lying. A creature with a sleeping body has no clips of bones for them: it
# breathes (`breaths`).
ASLEEP = ("Sleep", "Stir")
FPS = 15
# The pieces are rigid: past this a joint shows its cut.
MAX_TURN = fiches_max_turn
EYES = "Eyes"

RX, RY, RZ, TX, TY, TZ = range(6)
_FRONT_LEGS, _BACK_LEGS = ("LegFL", "LegFR"), ("LegBL", "LegBR")
_SHIFTS = {"tx": TX, "ty": TY, "tz": TZ}
# The snore bubble: its radius for each stud the creature is tall, and the share of the time it
# grows in after which it bursts.
_BUBBLE, _BURST = 0.12, 0.75
# How Awake opens when the pieces take the place of a sleeping body (trial P6, gesture B): a shove
# that in so many seconds lifts the body this share of its height, and the nose these degrees.
_SHOVE_SECONDS, _SHOVE_UP, _SHOVE_NOSE = 0.2, 0.06, 6.0


@dataclass(frozen=True)
class Clip:
    name: str
    seconds: float
    loop: bool
    tracks: dict[str, np.ndarray]  # bone -> (keys, 6)
    hidden: tuple[str, ...]  # pieces not shown while it plays
    bubble: np.ndarray | None  # the snore bubble's radius in studs, one per key


@dataclass(frozen=True)
class Breath:
    """How a sleeping body breathes: it swells and comes back, over and over, and nothing else moves."""

    seconds: float  # the whole breath
    inhale: float  # how much of them it breathes in
    taller: float  # how much its height grows at the top of the breath, as a share of 1
    wider: float  # how much its width and its length do
    bubble: float  # the radius the snore bubble reaches as it breathes out, in studs; 0 is no bubble


def breaths(fiche: Fiche) -> dict[str, Breath]:
    """How the sleeping body of a creature breathes asleep and restless (decision D122)."""
    bubble = _BUBBLE * fiche.size[1] if "snout" in fiche.points else 0.0
    sleep = Breath(seconds=4.0, inhale=1.6, taller=0.025, wider=0.015, bubble=bubble)
    stir = Breath(seconds=1.6, inhale=0.64, taller=0.0125, wider=0.0075, bubble=0.0)
    return dict(zip(ASLEEP, (sleep, stir)))


def swell(breath: Breath, seconds: float) -> float:
    """How far into its growth a breath is, from 0 to 1: up and down again, eased at both ends."""
    at = seconds % breath.seconds
    if at < breath.inhale:
        return (1.0 - math.cos(math.pi * at / breath.inhale)) / 2.0
    return (1.0 + math.cos(math.pi * (at - breath.inhale) / (breath.seconds - breath.inhale))) / 2.0


def snore(breath: Breath, seconds: float) -> float:
    """The radius of the snore bubble, in studs: it grows as the creature breathes out, and bursts."""
    at = seconds % breath.seconds
    burst = breath.inhale + _BURST * (breath.seconds - breath.inhale)
    if not breath.inhale < at <= burst:
        return 0.0
    return breath.bubble * (at - breath.inhale) / (burst - breath.inhale)


def _legs(fiche: Fiche) -> float:
    """How long the legs are: how high their pivots stand."""
    pivots = [bone.pivot[1] for bone in fiche.bones if bone.name in _FRONT_LEGS + _BACK_LEGS]
    return float(np.mean(pivots))


def _balls(capsule: Volume) -> tuple[tuple[Vec3, float], tuple[Vec3, float]]:
    """The ball at each end of a capsule: its centre and its radius. The capsule is what they span."""
    radius = capsule.radii[0]
    return (capsule.a, radius), (capsule.b, radius if capsule.tip is None else capsule.tip)


def _belly(fiche: Fiche) -> float:
    """How far over the ground the underside of the body is: how far it can come down to lie."""
    lows = []
    for volume in fiche.volumes:
        if volume.bone != ROOT or volume.cut or volume.paint:
            continue
        if volume.shape == "capsule":
            lows.append(min(end[1] - radius for end, radius in _balls(volume)))
        else:
            lows.append(volume.a[1] - volume.radii[1])
    return max(min(lows), 0.0) if lows else 0.6 * _legs(fiche)


def posture(fiche: Fiche) -> dict[str, np.ndarray]:
    """The pose the creature sleeps in: six numbers per bone, as a key of a clip.

    One with a sleeping body does not sleep in it: its pieces rise from it, in the first key of
    Awake, when they take the place of that body.
    """
    if fiche.plan != "quadruped":
        raise FicheError("plan", f"a {fiche.plan} has no animations yet")
    pose = {bone.name: np.zeros(6) for bone in fiche.bones}

    def put(bones, **values):
        for bone in bones:
            if bone in pose:
                for key, value in values.items():
                    pose[bone][{"rx": RX, "ry": RY, "rz": RZ, "ty": TY}[key]] = value

    # Lying, the body comes down until its belly is on the ground, and the legs fold beside it.
    lying = -_belly(fiche)
    if fiche.sleep == "curl":
        # It leans on one flank, which would dip under the ground: it comes down that much less.
        lean = 8.0
        dip = math.sin(math.radians(lean)) * fiche.size[0] / 2.0 * 0.8
        put([ROOT], ty=lying + dip, rz=lean)
        put(_FRONT_LEGS + _BACK_LEGS, rx=70.0)
        put(["Head"], ry=55.0, rx=20.0)
        put(["Tail"], ry=-60.0)
    elif fiche.sleep == "belly_up":
        # Rolled right over, its legs in the air and its head back; then let down until whatever
        # ends up lowest, its back or its head, is on the ground.
        put([ROOT], rz=180.0)
        put(_FRONT_LEGS, rx=35.0)
        put(_BACK_LEGS, rx=-35.0)
        put(["Head"], rx=40.0)
        pose[ROOT][TY] = -lowest(fiche, pose)
    elif fiche.sleep == "head_on_paws":
        put([ROOT], ty=lying)
        put(_FRONT_LEGS + _BACK_LEGS, rx=72.0)
        put(["Head"], rx=22.0)
        put(["Tail"], ry=-25.0)
    else:  # standing
        put(["Head"], rx=28.0)
    if fiche.sleep_pose:
        # The fiche turns some bones its own way, and may shift them; the body is then let down,
        # or lifted, until the lowest point of that pose is on the ground.
        for bone, turns in fiche.sleep_pose.items():
            pose[bone][:3] = turns
        for bone, shift in fiche.sleep_shift.items():
            for key, studs in shift.items():
                pose[bone][_SHIFTS[key]] = studs
        # A height the fiche says for the body is kept as it is, whatever it leaves under the
        # ground: the sleeping body it has to match is cut by the ground too.
        if "ty" not in fiche.sleep_shift.get(ROOT, {}):
            pose[ROOT][TY] -= lowest(fiche, pose)
    return pose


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
            ends = _balls(volume)
        elif volume.shape == "box":
            ends = ((volume.a, float(np.abs(up) @ radii)),)
        else:
            ends = ((volume.a, float(np.linalg.norm(up * radii))),)
        for end, reach in ends:
            height = float(up @ np.asarray(end) + matrix[1, 3])
            found = min(found, height - reach)
    return found


def _on_the_ground(fiche: Fiche, keys: dict[str, np.ndarray], rest: dict[str, np.ndarray]) -> None:
    """Lifts the body, key by key, just enough for nothing of the creature to be under the ground.

    For the clips played lying down, which start from the posture `rest`. Whatever a key pushes
    under the ground, a leg that unfolds or the point the creature rests on, lifts the whole
    creature by that much. A key with nothing under the ground is left as it is: the body is
    never let down to touch.

    The ground is where the posture rests. One that a fiche poses rests on its lowest point, at
    zero. One that is under the ground itself is not lifted out of it here, where the check that
    it sleeps on the ground would no longer see it: its keys only go no deeper than it.
    """
    root = keys[ROOT]
    ground = min(lowest(fiche, rest), 0.0)
    for at in range(len(root)):
        under = ground - lowest(fiche, {bone: values[at] for bone, values in keys.items()})
        if under > 0.0:
            root[at, TY] += under


def _ease(share: np.ndarray) -> np.ndarray:
    """From 0 to 1, slow at both ends; still before 0 and after 1."""
    share = np.clip(share, 0.0, 1.0)
    return share * share * (3.0 - 2.0 * share)


def _times(seconds: float) -> np.ndarray:
    return np.arange(round(seconds * FPS) + 1) / FPS


def _clip(fiche: Fiche, name: str, seconds: float, loop: bool, keys: dict[str, np.ndarray],
          asleep: bool, bubble: np.ndarray | None = None) -> Clip:  # fmt: skip
    tracks = {}
    for bone, values in keys.items():
        if loop:
            values[-1] = values[0]
        if np.abs(values).max() > 0:
            tracks[bone] = values
    has_eyes = any(bone.name == EYES for bone in fiche.bones)
    return Clip(name, seconds, loop, tracks, (EYES,) if asleep and has_eyes else (), bubble)


def make(fiche: Fiche) -> dict[str, Clip]:
    """The six clips of a creature; without those of ASLEEP when it has a sleeping body."""
    rest = posture(fiche)
    height = fiche.size[1]

    def start(seconds: float, base: dict[str, np.ndarray] | None = None):
        times = _times(seconds)
        keys = {bone.name: np.zeros((len(times), 6)) for bone in fiche.bones}
        if base is not None:
            for bone, values in base.items():
                keys[bone] += values
        return times, keys

    def add(keys, bones, channel, values):
        for bone in bones:
            if bone in keys:
                keys[bone][:, channel] += values

    made: dict[str, Clip] = {}

    if fiche.asleep is None:
        # Sleep: two slow breaths, a snore bubble on each, and one twitch of a back leg.
        t, keys = start(4.0, rest)
        breath = np.sin(2 * math.pi * t / 2.0)
        add(keys, [ROOT], TY, 0.02 * height * breath)
        add(keys, ["Head"], RX, 1.5 * breath)
        twitch = np.where((t >= 3.0) & (t <= 3.4), np.sin(math.pi * (t - 3.0) / 0.4) ** 2, 0.0)
        add(keys, ["LegBL"], RX, -14.0 * twitch)
        phase = (t % 2.0) / 2.0
        bubble = np.where(phase < _BURST, _BUBBLE * height * phase / _BURST, 0.0)
        bubble[-1] = bubble[0]
        # Breathing in lifts it; breathing out lets it down as far as the ground and no further.
        _on_the_ground(fiche, keys, rest)
        made["Sleep"] = _clip(fiche, "Sleep", 4.0, True, keys, asleep=True, bubble=bubble)

        # Stir: restless, it rolls from side to side without getting up.
        t, keys = start(1.2, rest)
        fast, slow = np.sin(2 * math.pi * t / 0.6), np.sin(2 * math.pi * t / 1.2)
        add(keys, [ROOT], RZ, 5.0 * fast)
        add(keys, [ROOT], RY, 3.0 * slow)
        add(keys, ["Head"], RY, 8.0 * slow)
        add(keys, _FRONT_LEGS + _BACK_LEGS, RX, -5.0 * (1.0 + fast))
        # The legs that unfold against the ground shove the body up.
        _on_the_ground(fiche, keys, rest)
        made["Stir"] = _clip(fiche, "Stir", 1.2, True, keys, asleep=True)

    # Awake: up from the sleep posture, shaking its head, into the first key of Idle.
    t, keys = start(1.0)
    u = t / 1.0
    ease = _ease(u)
    for bone, values in rest.items():
        keys[bone] += np.outer(1.0 - ease, values)
    add(keys, ["Head"], RY, 14.0 * np.sin(4 * math.pi * u) * (1.0 - u))
    if fiche.asleep is not None:
        # Its first key takes the place of the sleeping body, and the change shows: the body and
        # the nose go up at once, and what they went up melts away over the rest of the clip.
        s = np.minimum(t / _SHOVE_SECONDS, 1.0)
        shove = (1.0 - (1.0 - s) ** 2) * (1.0 - _ease((t - _SHOVE_SECONDS) / (1.0 - _SHOVE_SECONDS)))
        add(keys, [ROOT], TY, _SHOVE_UP * height * shove)
        add(keys, ["Head"], RX, _SHOVE_NOSE * shove)
    for values in keys.values():
        values[-1] = 0.0
    made["Awake"] = _clip(fiche, "Awake", 1.0, False, keys, asleep=False)

    # Idle: standing, breathing, looking about.
    t, keys = start(3.0)
    add(keys, [ROOT], TY, 0.012 * height * np.sin(2 * math.pi * t / 3.0))
    add(keys, ["Head"], RY, 6.0 * np.sin(2 * math.pi * t / 3.0))
    add(keys, ["Head"], RX, 2.0 * np.sin(4 * math.pi * t / 3.0))
    add(keys, ["Tail"], RY, 12.0 * np.sin(4 * math.pi * t / 3.0))
    made["Idle"] = _clip(fiche, "Idle", 3.0, True, keys, asleep=False)

    # Walk: the legs of a diagonal swing together.
    t, keys = start(1.0)
    step = np.sin(2 * math.pi * t / 1.0)
    add(keys, ["LegFL", "LegBR"], RX, 24.0 * step)
    add(keys, ["LegFR", "LegBL"], RX, -24.0 * step)
    add(keys, [ROOT], TY, 0.01 * height * np.sin(4 * math.pi * t / 1.0))
    add(keys, ["Head"], RX, 2.0 * np.sin(4 * math.pi * t / 1.0))
    add(keys, ["Tail"], RY, 8.0 * step)
    made["Walk"] = _clip(fiche, "Walk", 1.0, True, keys, asleep=False)

    # Run: a gallop, front legs against back legs, the body pitching with them.
    t, keys = start(0.6)
    angle = 2 * math.pi * t / 0.6
    add(keys, ["LegFL"], RX, 38.0 * np.sin(angle))
    add(keys, ["LegFR"], RX, 38.0 * np.sin(angle - 0.5))
    add(keys, ["LegBL"], RX, -38.0 * np.sin(angle))
    add(keys, ["LegBR"], RX, -38.0 * np.sin(angle - 0.5))
    add(keys, [ROOT], RX, 4.0 * np.sin(angle))
    add(keys, [ROOT], TY, 0.02 * height * np.sin(angle))
    add(keys, ["Tail"], RX, -10.0 * np.sin(angle))
    made["Run"] = _clip(fiche, "Run", 0.6, True, keys, asleep=False)

    return made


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


def pose_at(fiche: Fiche, clip: Clip, seconds: float) -> dict[str, np.ndarray]:
    """The matrix of every bone at `seconds` into the clip. A loop wraps; the rest hold their end."""
    last = round(clip.seconds * FPS)
    at = seconds * FPS
    at = at % last if clip.loop and last > 0 else min(max(at, 0.0), float(last))
    first = min(int(math.floor(at)), max(last - 1, 0))
    share = at - first
    key = {}
    for bone, values in clip.tracks.items():
        following = values[min(first + 1, len(values) - 1)]
        key[bone] = values[first] * (1.0 - share) + following * share
    return key_matrices(fiche, key)
