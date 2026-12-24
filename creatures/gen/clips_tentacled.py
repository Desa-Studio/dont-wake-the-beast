"""How a mass that walks on tentacles sleeps, gets up, stands and goes: its shell high on six arms.

Three arms to a side: `ArmFL`… `ArmBR`, front, middle and back, and the end of each, `TipFL`…
`TipBR`, that curls. A foot that holds the ground does not move over it: what the body goes up or
down, the arms take back.
"""

from __future__ import annotations

import math

import numpy as np

from .clips_common import RX, RY, RZ, TX, TY, TZ, Add, Move, Put, belly, step
from .fiche import ROOT, Fiche

# The arms that step together, three and three: what is on the ground is always a tripod.
_TRIPODS = (("FL", "MR", "BL"), ("FR", "ML", "BR"))
_ARMS = tuple(row + side for row in "FMB" for side in "LR")


def _side(arm: str) -> float:
    """-1 for an arm of the left side and 1 for one of the right."""
    return -1.0 if arm.endswith("L") else 1.0


def posture(fiche: Fiche, pose: dict[str, np.ndarray], put: Put) -> None:
    """Let down until the shell is on the ground, whatever `fiche.sleep` names: it has no other way."""
    put([ROOT], ty=-belly(fiche))
    put(["Head"], rx=-20.0)
    for arm in _ARMS:
        put(["Arm" + arm], rz=22.0 * _side(arm))
        put(["Tip" + arm], rz=22.0 * _side(arm))


def _heave(add: Add, studs: np.ndarray) -> None:
    """The body goes up and down on feet that stay where they are."""
    add([ROOT], TY, studs)
    add(["Arm" + arm for arm in _ARMS], TY, -studs)


def _ripple(turns: np.ndarray, add: Add, degrees: float, times: int = 1) -> None:
    """A wave goes round the ends of the six arms, one after another."""
    for index, arm in enumerate(_ARMS):
        wave = np.sin(2 * math.pi * (times * turns - index / len(_ARMS)))
        add(["Tip" + arm], RY, degrees * wave)


def _go(fiche: Fiche, turns: np.ndarray, add: Add, planted: float, stride: float, lift: float) -> None:
    """The two tripods take turns: `stride` and `lift` in studs."""
    for late, arms in zip((0.0, 0.5), _TRIPODS):
        ahead, high = step(turns - late, planted)
        for arm in arms:
            add(["Arm" + arm], TZ, -stride / 2.0 * ahead)
            add(["Arm" + arm], TY, lift * high)
            add(["Arm" + arm], TX, 0.25 * lift * _side(arm) * high)
            # In the air the end hangs and curls in; on the ground it lies as it was.
            add(["Tip" + arm], RZ, -24.0 * _side(arm) * high)
            add(["Tip" + arm], RY, 14.0 * _side(arm) * high)
    # The shell leans over the side that carries it, and lags behind the steps.
    add([ROOT], RZ, 2.0 * np.sin(2 * math.pi * turns))
    add(["Head"], RY, 5.0 * np.sin(2 * math.pi * turns))
    _heave(add, 0.012 * fiche.size[1] * np.sin(4 * math.pi * turns))


def _sleep(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    add([ROOT], TY, 0.01 * fiche.size[1] * np.sin(2 * math.pi * t / 2.0))


def _stir(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    _ripple(t / 1.2, add, 7.0)


def _awake(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    """The arms push one after another, and the head comes out looking to both sides."""
    left = np.sin(math.pi * t)
    for index, arm in enumerate(_ARMS):
        add(["Tip" + arm], RY, 16.0 * np.sin(2 * math.pi * (1.5 * t - index / len(_ARMS))) * left)
    add(["Head"], RY, 14.0 * np.sin(4 * math.pi * t) * (1.0 - t))
    add([ROOT], RZ, 3.0 * np.sin(4 * math.pi * t) * left)


def _idle(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    """It breathes on its arms, looks about and feels the ground ahead with one of them."""
    turns = t / 3.0
    _heave(add, 0.014 * fiche.size[1] * np.sin(2 * math.pi * turns))
    _ripple(turns, add, 9.0)
    add(["Head"], RY, 9.0 * np.sin(2 * math.pi * turns))
    add(["Head"], RX, 3.0 * np.sin(4 * math.pi * turns))
    reach = np.sin(math.pi * np.clip((turns - 0.45) / 0.45, 0.0, 1.0)) ** 2
    add(["ArmFL"], RX, 14.0 * reach)
    add(["TipFL"], RX, 22.0 * reach)


def _walk(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    _go(fiche, t / 1.4, add, planted=0.6, stride=0.9, lift=0.7)


def _run(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    _go(fiche, t / 0.8, add, planted=0.5, stride=1.3, lift=1.0)


MOVES = {
    "Sleep": Move(4.0, _sleep),
    "Stir": Move(1.2, _stir),
    "Awake": Move(1.0, _awake),
    "Idle": Move(3.0, _idle),
    "Walk": Move(1.4, _walk),
    "Run": Move(0.8, _run),
}
