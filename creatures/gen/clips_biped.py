"""How a biped sleeps, gets up, stands and goes: a colossus on its knuckles, as a gorilla.

Most of its weight is in front, on two long arms; the legs are short and push from behind. It walks
an arm with the leg across from it, the shoulders rolling onto the arm that holds them, and it
gallops with both arms ahead and then both legs.

Every piece is rigid, so a limb that swings lifts its end off the ground, or digs a toe into it. At
every key the body goes to the height of the limbs that hold it, and each of them slides in its joint
the little that is left, so that what holds it is on the ground (`_settle`).
"""

from __future__ import annotations

import math
from collections.abc import Callable
from dataclasses import replace

import numpy as np

from .clips_common import RX, RY, RZ, TY, Add, Move, Put, belly, ease, lowest, step
from .fiche import MAX_TURN, ROOT, Fiche

ARMS, LEGS = ("ArmL", "ArmR"), ("LegL", "LegR")
# The most a limb turns forward when it lies: as far as any joint may (`clips.MAX_TURN`).
_FOLDED = MAX_TURN
# How thick the end of a limb is, a fist or a foot: the radius of its ball, as a share of its length.
_END = 0.15


def posture(fiche: Fiche, pose: dict[str, np.ndarray], put: Put) -> None:
    """The posture `fiche.sleep` names."""
    if fiche.sleep == "curl":
        # On its left side, the limbs drawn in to the belly.
        put([ROOT], rz=80.0)
        put(["Head"], rx=-25.0)
        put(ARMS, rx=60.0)
        put(LEGS, rx=65.0)
        put([ROOT], ty=-lowest(fiche, pose))
    elif fiche.sleep == "belly_up":
        put([ROOT], rx=90.0)
        put(["Head"], rx=-15.0)
        put([ROOT], ty=-lowest(fiche, pose))
    elif fiche.sleep == "head_on_paws":
        # Down on its belly, the arms ahead under the head and the legs under it, each limb as far
        # forward as leaves its end on the ground.
        down = belly(fiche)
        put([ROOT], ty=-down)
        put(ARMS, rx=_ahead(fiche, ARMS, down))
        put(LEGS, rx=_ahead(fiche, LEGS, down))
        put(["Head"], rx=-10.0)
    else:  # standing, on its knuckles, the head hanging
        put(["Head"], rx=-28.0)


def _length(fiche: Fiche, limbs: tuple[str, ...]) -> float:
    """How long those limbs are: how high they turn."""
    return float(np.mean([bone.pivot[1] for bone in fiche.bones if bone.name in limbs]))


def _ahead(fiche: Fiche, limbs: tuple[str, ...], down: float) -> float:
    """How far forward those limbs turn to reach the ground when the body is `down` studs lower."""
    length = (1.0 - _END) * _length(fiche, limbs)
    return min(math.degrees(math.acos(max(length - down, 0.0) / length)), _FOLDED)


def _lift(fiche: Fiche, add: Add, limb: str, share: np.ndarray) -> None:
    """Draws a limb up into the body by a share of its length: it cannot bend, and has to clear the ground."""
    add([limb], TY, share * _length(fiche, (limb,)))


def _settle(fiche: Fiche, t: np.ndarray, add: Add, play: Callable[[Add], dict[str, np.ndarray]]) -> None:
    """Plays a move that goes on the ground, and brings what holds the creature onto it.

    `play` says how high each limb is lifted, from 0 to 1, at every key: one at 0 holds it whole,
    and one at 1, nothing.
    """
    keys = {bone.name: np.zeros((len(t), 6)) for bone in fiche.bones}

    def noted(bones, channel, values):
        add(bones, channel, values)
        for bone in bones:
            if bone in keys:
                keys[bone][:, channel] += values

    lifted = play(noted)
    off = {}  # how far from the ground the lowest point of each limb is
    for limb in lifted:
        alone = replace(fiche, volumes=tuple(volume for volume in fiche.volumes if volume.bone == limb))
        poses = ({bone: values[at] for bone, values in keys.items()} for at in range(len(t)))
        off[limb] = np.asarray([lowest(alone, pose) for pose in poses]) - lowest(alone, {})
    holds = {limb: 1.0 - high for limb, high in lifted.items()}
    body = sum(holds[limb] * off[limb] for limb in off) / sum(holds.values())
    add([ROOT], TY, -body)
    for limb, height in off.items():
        over = height - body
        # One in the air goes where the move takes it, but never under the ground.
        add([limb], TY, np.maximum(-holds[limb] * over, -over))


def _sleep(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    breath = np.sin(2 * math.pi * t / 2.0)
    add([ROOT], TY, 0.015 * fiche.size[1] * breath)
    add(["Head"], RX, 1.0 * breath)


def _stir(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    """Restless: a slow roll, and one arm that feels for a better place."""
    slow = np.sin(2 * math.pi * t / 1.2)
    add([ROOT], RZ, 3.0 * slow)
    add(["Head"], RY, 6.0 * slow)
    add(["ArmR"], RX, -4.0 * (1.0 + slow))


def _awake(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    """It heaves itself up on one arm and then on the other, and shakes its head."""
    for arm, start in zip(ARMS, (0.1, 0.4)):
        push = np.clip((t - start) / 0.5, 0.0, 1.0)
        add([arm], RX, 9.0 * np.sin(math.pi * push) ** 2)
    add([ROOT], RZ, 5.0 * np.sin(2 * math.pi * t) * (1.0 - t))
    add(["Head"], RY, 10.0 * np.sin(4 * math.pi * t) * (1.0 - ease(t)))


def _idle(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    """On its knuckles: the chest fills, the weight goes from arm to arm, the head looks about.

    The arms turn back by what the body turns, so that the knuckles stay where they are.
    """
    turns = t / 3.0
    slow, breath = np.sin(2 * math.pi * turns), np.sin(4 * math.pi * turns)
    add([ROOT], RX, 1.0 * breath)
    add(ARMS + LEGS, RX, -1.0 * breath)
    add([ROOT], RZ, 1.2 * slow)
    add(ARMS + LEGS, RZ, -1.2 * slow)
    add(["Head"], RY, 9.0 * slow)
    add(["Head"], RX, 2.0 * breath)


def _walk(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    turns = t / 1.2
    reach = 17.0
    # The leg, shorter, swings more, so that its step is nearly as long as the one of the arm.
    stride = min(reach * _length(fiche, ARMS) / _length(fiche, LEGS), 26.0)

    def play(add: Add) -> dict[str, np.ndarray]:
        lifted = {}
        for late, arm, leg in ((0.0, "ArmL", "LegR"), (0.5, "ArmR", "LegL")):
            ahead, high = step(turns - late, 0.6)
            add([arm], RX, reach * ahead + 5.0 * high)
            add([leg], RX, stride * ahead + 6.0 * high)
            _lift(fiche, add, arm, 0.05 * high)
            _lift(fiche, add, leg, 0.05 * high)
            lifted[arm] = lifted[leg] = high
        # The shoulders roll onto the arm that holds them and turn after the one that reaches.
        sway = np.sin(2 * math.pi * (turns - 0.05))
        add([ROOT], RZ, 2.0 * sway)
        add([ROOT], RY, -3.5 * np.cos(2 * math.pi * turns))
        add(["Head"], RZ, -2.0 * sway)
        add(["Head"], RY, 3.0 * np.cos(2 * math.pi * turns))
        add(["Head"], RX, 2.0 * np.sin(4 * math.pi * turns))
        return lifted

    _settle(fiche, t, add, play)


def _run(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    """A gallop: both arms land ahead, the body swings over them and the legs come up behind."""
    turns = t / 0.7

    def play(add: Add) -> dict[str, np.ndarray]:
        lifted = {}
        for limbs, late, reach, lift in ((ARMS, 0.0, 26.0, 0.12), (LEGS, 0.45, 34.0, 0.25)):
            for limb, lag in zip(limbs, (0.0, 0.07)):
                ahead, high = step(turns - late - lag, 0.45)
                add([limb], RX, reach * ahead + 8.0 * high)
                _lift(fiche, add, limb, lift * high)
                lifted[limb] = high
        # Nose down as the arms take the weight, up as the legs push.
        beat = np.sin(2 * math.pi * turns)
        add([ROOT], RX, -6.0 * beat)
        add(["Head"], RX, 5.0 * beat)
        return lifted

    _settle(fiche, t, add, play)
    # A short hop between the push of the legs and the landing of the arms.
    add([ROOT], TY, 0.03 * fiche.size[1] * np.maximum(np.sin(2 * math.pi * (turns - 0.72)), 0.0))


MOVES = {
    "Sleep": Move(4.0, _sleep),
    "Stir": Move(1.2, _stir),
    "Awake": Move(1.0, _awake),
    "Idle": Move(3.0, _idle),
    "Walk": Move(1.2, _walk),
    "Run": Move(0.7, _run),
}
