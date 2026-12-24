"""How a quadruped sleeps, gets up, stands, walks and gallops."""

from __future__ import annotations

import math

import numpy as np

from .clips_common import BACK_LEGS, FRONT_LEGS, RX, RY, RZ, TY, Add, Move, Put, belly, lowest
from .fiche import ROOT, Fiche

_LEGS = FRONT_LEGS + BACK_LEGS


def posture(fiche: Fiche, pose: dict[str, np.ndarray], put: Put) -> None:
    """The posture `fiche.sleep` names."""
    # Lying, the body comes down until its belly is on the ground, and the legs fold beside it.
    lying = -belly(fiche)
    if fiche.sleep == "curl":
        # It leans on one flank, which would dip under the ground: it comes down that much less.
        lean = 8.0
        dip = math.sin(math.radians(lean)) * fiche.size[0] / 2.0 * 0.8
        put([ROOT], ty=lying + dip, rz=lean)
        put(_LEGS, rx=70.0)
        put(["Head"], ry=55.0, rx=20.0)
        put(["Tail"], ry=-60.0)
    elif fiche.sleep == "belly_up":
        # Rolled right over, its legs in the air and its head back; then let down until whatever
        # ends up lowest, its back or its head, is on the ground.
        put([ROOT], rz=180.0)
        put(FRONT_LEGS, rx=35.0)
        put(BACK_LEGS, rx=-35.0)
        put(["Head"], rx=40.0)
        put([ROOT], ty=-lowest(fiche, pose))
    elif fiche.sleep == "head_on_paws":
        put([ROOT], ty=lying)
        put(_LEGS, rx=72.0)
        put(["Head"], rx=22.0)
        put(["Tail"], ry=-25.0)
    else:  # standing
        put(["Head"], rx=28.0)


def _sleep(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    """Two slow breaths and one twitch of a back leg."""
    breath = np.sin(2 * math.pi * t / 2.0)
    add([ROOT], TY, 0.02 * fiche.size[1] * breath)
    add(["Head"], RX, 1.5 * breath)
    twitch = np.where((t >= 3.0) & (t <= 3.4), np.sin(math.pi * (t - 3.0) / 0.4) ** 2, 0.0)
    add(["LegBL"], RX, -14.0 * twitch)


def _stir(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    """Restless, it rolls from side to side without getting up. The legs that unfold shove it up."""
    fast, slow = np.sin(2 * math.pi * t / 0.6), np.sin(2 * math.pi * t / 1.2)
    add([ROOT], RZ, 5.0 * fast)
    add([ROOT], RY, 3.0 * slow)
    add(["Head"], RY, 8.0 * slow)
    add(_LEGS, RX, -5.0 * (1.0 + fast))


def _awake(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    """It shakes its head as it gets up."""
    u = t / 1.0
    add(["Head"], RY, 14.0 * np.sin(4 * math.pi * u) * (1.0 - u))


def _idle(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    """Standing, breathing, looking about."""
    add([ROOT], TY, 0.012 * fiche.size[1] * np.sin(2 * math.pi * t / 3.0))
    add(["Head"], RY, 6.0 * np.sin(2 * math.pi * t / 3.0))
    add(["Head"], RX, 2.0 * np.sin(4 * math.pi * t / 3.0))
    add(["Tail"], RY, 12.0 * np.sin(4 * math.pi * t / 3.0))


def _walk(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    """The legs of a diagonal swing together."""
    swing = np.sin(2 * math.pi * t / 1.0)
    add(["LegFL", "LegBR"], RX, 24.0 * swing)
    add(["LegFR", "LegBL"], RX, -24.0 * swing)
    add([ROOT], TY, 0.01 * fiche.size[1] * np.sin(4 * math.pi * t / 1.0))
    add(["Head"], RX, 2.0 * np.sin(4 * math.pi * t / 1.0))
    add(["Tail"], RY, 8.0 * swing)


def _run(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    """A gallop, front legs against back legs, the body pitching with them."""
    angle = 2 * math.pi * t / 0.6
    add(["LegFL"], RX, 38.0 * np.sin(angle))
    add(["LegFR"], RX, 38.0 * np.sin(angle - 0.5))
    add(["LegBL"], RX, -38.0 * np.sin(angle))
    add(["LegBR"], RX, -38.0 * np.sin(angle - 0.5))
    add([ROOT], RX, 4.0 * np.sin(angle))
    add([ROOT], TY, 0.02 * fiche.size[1] * np.sin(angle))
    add(["Tail"], RX, -10.0 * np.sin(angle))


MOVES = {
    "Sleep": Move(4.0, _sleep),
    "Stir": Move(1.2, _stir),
    "Awake": Move(1.0, _awake),
    "Idle": Move(3.0, _idle),
    "Walk": Move(1.0, _walk),
    "Run": Move(0.6, _run),
}
