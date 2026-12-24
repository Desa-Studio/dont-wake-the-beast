"""How a biped sleeps, gets up, stands and goes: a colossus on its knuckles, as a gorilla.

Most of its weight is in front, on two long arms; the legs are short and push from behind. It walks
an arm with the leg across from it, the shoulders rolling onto the arm that holds them, and it
gallops with both arms ahead and then both legs.

Every piece is rigid, so a limb that swings lifts its end off the ground: the body comes down by
what the limbs that hold it lose (`_settle`), and the knuckles stay where they lean.
"""

from __future__ import annotations

import math

import numpy as np

from .clips_common import RX, RY, RZ, TY, Add, Move, Put, belly, lowest, step
from .fiche import ROOT, Fiche

ARMS, LEGS = ("ArmL", "ArmR"), ("LegL", "LegR")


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
        # Down on its belly, the arms ahead under the head and the legs under it.
        put([ROOT], ty=-belly(fiche))
        put(ARMS, rx=72.0)
        put(LEGS, rx=65.0)
        put(["Head"], rx=-10.0)
    else:  # standing, on its knuckles, the head hanging
        put(["Head"], rx=-28.0)


def _length(fiche: Fiche, limbs: tuple[str, ...]) -> float:
    """How long those limbs are: how high they turn."""
    return float(np.mean([bone.pivot[1] for bone in fiche.bones if bone.name in limbs]))


def _settle(fiche: Fiche, limbs: tuple[str, ...], swing: np.ndarray) -> np.ndarray:
    """How far the body comes down for limbs `swing` degrees from upright to reach the ground."""
    return -_length(fiche, limbs) * (1.0 - np.cos(np.radians(swing)))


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
    """It heaves itself up on its arms, one after the other, and shakes its head."""
    left = np.sin(math.pi * t)
    add([ROOT], RZ, 5.0 * np.sin(2 * math.pi * t) * (1.0 - t))
    add(["Head"], RY, 10.0 * np.sin(4 * math.pi * t) * left)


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
    # A stride is as long for a leg as for an arm: the leg, shorter, swings more.
    stride = min(reach * _length(fiche, ARMS) / _length(fiche, LEGS), 34.0)
    held = np.zeros_like(t)
    for late, arm, leg in ((0.0, "ArmL", "LegR"), (0.5, "ArmR", "LegL")):
        ahead, high = step(turns - late, 0.6)
        add([arm], RX, reach * ahead + 5.0 * high)
        add([leg], RX, stride * ahead + 6.0 * high)
        # The body is on the arms that are down; the one that is lifted holds nothing.
        held += np.where(high > 0.0, 0.0, _settle(fiche, ARMS, reach * ahead))
    down = sum(np.where(step(turns - late, 0.6)[1] > 0.0, 0.0, 1.0) for late in (0.0, 0.5))
    add([ROOT], TY, held / np.maximum(down, 1.0))
    # The shoulders roll onto the arm that holds them and turn after the one that reaches.
    sway = np.sin(2 * math.pi * (turns - 0.05))
    add([ROOT], RZ, 3.0 * sway)
    add([ROOT], RY, -3.5 * np.cos(2 * math.pi * turns))
    add(["Head"], RZ, -2.0 * sway)
    add(["Head"], RY, 3.0 * np.cos(2 * math.pi * turns))
    add(["Head"], RX, 2.0 * np.sin(4 * math.pi * turns))


def _run(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    """A gallop: both arms land ahead, the body swings over them and the legs come up behind."""
    turns = t / 0.7
    for limbs, late, reach in ((ARMS, 0.0, 30.0), (LEGS, 0.45, 40.0)):
        for limb, lag in zip(limbs, (0.0, 0.07)):
            ahead, high = step(turns - late - lag, 0.45)
            add([limb], RX, reach * ahead + 8.0 * high)
    beat = np.sin(2 * math.pi * turns)
    # Nose down as the arms take the weight, up as the legs push.
    add([ROOT], RX, -6.0 * beat)
    add([ROOT], TY, -0.035 * fiche.size[1] * (1.0 + np.cos(4 * math.pi * turns)) / 2.0)
    add(["Head"], RX, 5.0 * beat)


MOVES = {
    "Sleep": Move(4.0, _sleep),
    "Stir": Move(1.2, _stir),
    "Awake": Move(1.0, _awake),
    "Idle": Move(3.0, _idle),
    "Walk": Move(1.2, _walk),
    "Run": Move(0.7, _run),
}
