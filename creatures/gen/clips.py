"""Sleep postures, the animations of the bones and the breath of a sleeping body, as data.

A clip holds, for every bone that moves, one key each 1/15 s: its turn about x, y and z in degrees
and its shift in studs, both from the rest pose of the fiche. A bone turns about its pivot and is
carried by its parent. The game interpolates between keys.

How a creature moves is told by its body plan, and each plan has its module: `clips_<plan>.py`,
which this one looks up by its name. A plan without one has no animations yet. A plan module has

- `posture(fiche, pose, put)`: writes the posture `fiche.sleep` names into `pose`, with
  `put(bones, rx=…, ty=…)`. What the fiche says of its own in `[sleep_pose]` comes after.
- `MOVES`: for each of CLIPS, a `Move(seconds, play)`. `play(fiche, t, add)` adds to the keys with
  `add(bones, channel, values)`, over the posture in Sleep and Stir and over the creature standing
  in the rest. The bubble, the way up from the posture and the shove of Awake are put here.

What a creature has beyond its plan (wings, more heads, tentacles) is moved by `clips_extras.py`,
once there is one: `posture(fiche, pose, put)` and `move(fiche, name, t, add)`, called right after
those of the plan for every creature. `put` and `add` leave out the bones a creature does not have.
"""

from __future__ import annotations

import importlib
import math
from dataclasses import dataclass
from types import ModuleType

import numpy as np

from .clips_common import CHANNELS, RX, RY, RZ, TX, TY, TZ, Clip, Move, _turn, ease, key_matrices, lowest
from .fiche import MAX_TURN as fiches_max_turn
from .fiche import ROOT, Fiche, FicheError

# What the rest of the generator, the plans and the tests take from here.
__all__ = ["RX", "RY", "RZ", "TX", "TY", "TZ", "Clip", "Move", "_turn", "key_matrices", "lowest"]

CLIPS = ("Sleep", "Stir", "Awake", "Idle", "Walk", "Run")
# The ones played lying. A creature with a sleeping body has no clips of bones for them: it
# breathes (`breaths`).
ASLEEP = ("Sleep", "Stir")
FPS = 15
# The pieces are rigid: past this a joint shows its cut.
MAX_TURN = fiches_max_turn
EYES = "Eyes"

# The snore bubble: its radius for each stud the creature is tall, and the share of the time it
# grows in after which it bursts.
_BUBBLE, _BURST = 0.12, 0.75
# How Awake opens when the pieces take the place of a sleeping body (trial P6, gesture B): a shove
# that in so many seconds lifts the body this share of its height, and the nose these degrees.
_SHOVE_SECONDS, _SHOVE_UP, _SHOVE_NOSE = 0.2, 0.06, 6.0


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


def _module(name: str) -> ModuleType | None:
    """A module of this package, or None when there is none by that name."""
    full = f"{__package__}.{name}"
    try:
        return importlib.import_module(full)
    except ModuleNotFoundError as error:
        # One that is there and lacks something of its own is broken, not missing.
        if error.name != full:
            raise
        return None


def _plan(fiche: Fiche) -> ModuleType:
    found = _module(f"clips_{fiche.plan}")
    if found is None:
        raise FicheError("plan", f"a {fiche.plan} has no animations yet")
    return found


def posture(fiche: Fiche) -> dict[str, np.ndarray]:
    """The pose the creature sleeps in: six numbers per bone, as a key of a clip.

    One with a sleeping body does not sleep in it: its pieces rise from it, in the first key of
    Awake, when they take the place of that body.
    """
    plan, extras = _plan(fiche), _module("clips_extras")
    pose = {bone.name: np.zeros(6) for bone in fiche.bones}

    def put(bones, **values):
        for bone in bones:
            if bone in pose:
                for key, value in values.items():
                    pose[bone][CHANNELS[key]] = value

    plan.posture(fiche, pose, put)
    if extras is not None:
        extras.posture(fiche, pose, put)
    if fiche.sleep_pose:
        # The fiche turns some bones its own way, and may shift them; the body is then let down,
        # or lifted, until the lowest point of that pose is on the ground.
        for bone, turns in fiche.sleep_pose.items():
            pose[bone][:3] = turns
        for bone, shift in fiche.sleep_shift.items():
            for key, studs in shift.items():
                pose[bone][CHANNELS[key]] = studs
        # A height the fiche says for the body is kept as it is, whatever it leaves under the
        # ground: the sleeping body it has to match is cut by the ground too.
        if "ty" not in fiche.sleep_shift.get(ROOT, {}):
            pose[ROOT][TY] -= lowest(fiche, pose)
    return pose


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


def _bubble(fiche: Fiche, t: np.ndarray) -> np.ndarray:
    """The snore bubble of one that sleeps with its pieces: it grows and bursts with every breath."""
    phase = (t % 2.0) / 2.0
    bubble = np.where(phase < _BURST, _BUBBLE * fiche.size[1] * phase / _BURST, 0.0)
    bubble[-1] = bubble[0]
    return bubble


def _get_up(fiche: Fiche, t: np.ndarray, keys: dict[str, np.ndarray], rest: dict[str, np.ndarray]) -> None:
    """From the posture `rest` to standing, eased at both ends."""
    share = ease(t / t[-1])
    for bone, values in rest.items():
        keys[bone] += np.outer(1.0 - share, values)


def _shove(fiche: Fiche, t: np.ndarray, add) -> None:
    """How the pieces take the place of a sleeping body: the change shows, so the body and the nose
    go up at once, and what they went up melts away over the rest of the clip."""
    s = np.minimum(t / _SHOVE_SECONDS, 1.0)
    shove = (1.0 - (1.0 - s) ** 2) * (1.0 - ease((t - _SHOVE_SECONDS) / (t[-1] - _SHOVE_SECONDS)))
    add([ROOT], TY, _SHOVE_UP * fiche.size[1] * shove)
    add(["Head"], RX, _SHOVE_NOSE * shove)


def make(fiche: Fiche) -> dict[str, Clip]:
    """The six clips of a creature; without those of ASLEEP when it has a sleeping body."""
    plan, extras, rest = _plan(fiche), _module("clips_extras"), posture(fiche)
    made: dict[str, Clip] = {}
    for name in CLIPS:
        lying = name in ASLEEP
        if lying and fiche.asleep is not None:
            continue
        move = plan.MOVES[name]
        t = _times(move.seconds)
        keys = {bone.name: np.zeros((len(t), 6)) for bone in fiche.bones}

        def add(bones, channel, values, keys=keys):
            for bone in bones:
                if bone in keys:
                    keys[bone][:, channel] += values

        if lying:
            for bone, values in rest.items():
                keys[bone] += values
        elif name == "Awake":
            _get_up(fiche, t, keys, rest)
        move.play(fiche, t, add)
        if extras is not None:
            extras.move(fiche, name, t, add)
        if lying:
            # Whatever unfolds against the ground shoves the body up; breathing out lets it down
            # as far as the ground and no further.
            _on_the_ground(fiche, keys, rest)
        elif name == "Awake":
            if fiche.asleep is not None:
                _shove(fiche, t, add)
            for values in keys.values():
                values[-1] = 0.0
        bubble = _bubble(fiche, t) if name == "Sleep" else None
        made[name] = _clip(fiche, name, move.seconds, name != "Awake", keys, asleep=lying, bubble=bubble)
    return made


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
