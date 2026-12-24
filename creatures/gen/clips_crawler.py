"""How a crawler sleeps, gets up, stands and goes: low, its body bending from side to side.

The bend is a wave that starts at the shoulders and runs down to the tip of the tail, as in a
lizard. Bones it moves, besides the ones every crawler has: `Hips`, the back half of the body, for
one long enough to bend in the middle; four legs, `LegFL`… `LegBR`; and a tail in as many pieces
as it is written with, `Tail`, `Tail2`, `Tail3`…
"""

from __future__ import annotations

import math

import numpy as np

from .clips_common import BACK_LEGS, FRONT_LEGS, RX, RY, RZ, TY, Add, Move, Put, belly, chain, lowest, step
from .fiche import ROOT, Fiche

_LEGS = FRONT_LEGS + BACK_LEGS
# How far behind the shoulders the bend is at the root of the tail, and how much more at each
# piece after it, in turns of the wave.
_TAIL_LAG, _PIECE_LAG = 0.12, 0.13


def _side(bone: str) -> float:
    """-1 for a bone of the left side and 1 for one of the right."""
    return -1.0 if bone.endswith("L") else 1.0


def posture(fiche: Fiche, pose: dict[str, np.ndarray], put: Put) -> None:
    """The posture `fiche.sleep` names."""
    lying, tail = -belly(fiche), chain(fiche, "Tail")
    if fiche.sleep == "curl":
        # Drawn in, on its belly: the head and the tail round to its left, the legs along the flanks.
        put([ROOT], ty=lying)
        put(["Hips"], ry=-25.0)
        put(["Head"], ry=50.0)
        put(tail, ry=-min(60.0, 120.0 / max(len(tail), 1)))
        put(FRONT_LEGS, rx=-40.0)
        put(BACK_LEGS, rx=40.0)
    elif fiche.sleep == "belly_up":
        put([ROOT], rz=180.0)
        put(FRONT_LEGS, rx=25.0)
        put(BACK_LEGS, rx=-25.0)
        put(["Head"], rx=15.0)
        put([ROOT], ty=-lowest(fiche, pose))
    elif fiche.sleep == "head_on_paws":
        # Flat on its belly, its legs out to the sides and its tail trailing in a slow curve.
        put([ROOT], ty=lying)
        for leg in _LEGS:
            put([leg], rz=35.0 * _side(leg))
        put(tail, ry=-12.0)
    else:  # standing
        put(["Head"], rx=-12.0)


def _wave(fiche: Fiche, turns: np.ndarray, add: Add, bend: float, tail: float) -> None:
    """The body bends: `bend` degrees at the shoulders and `tail` at each piece of the tail.

    At the start of the wave the left front foot comes down ahead, so the left shoulder is ahead
    too and the nose would point right. The hips turn the other way, which carries the right hind
    foot ahead with it, and the head turns back to look where it goes.
    """
    if not any(bone.name in _LEGS for bone in fiche.bones):
        # Without legs the bend is all that carries it.
        bend, tail = 2.0 * bend, 1.6 * tail
    ahead = np.cos(2 * math.pi * turns)
    add([ROOT], RY, -bend * ahead)
    add(["Head"], RY, 0.9 * bend * ahead)
    add(["Hips"], RY, 2.0 * bend * ahead)
    for index, piece in enumerate(chain(fiche, "Tail")):
        lag = _TAIL_LAG + _PIECE_LAG * index
        add([piece], RY, tail * np.cos(2 * math.pi * (turns - lag)))


def _legs(turns: np.ndarray, add: Add, planted: float, swing: float, sweep: float, lift: float) -> None:
    """The legs of a diagonal step together, each swung and swept from the shoulder.

    They stand out to the sides, so a foot goes ahead by the leg swinging under the body (about
    x) and also by its sweeping round like an oar (about y).
    """
    for late, legs in ((0.0, ("LegFL", "LegBR")), (0.5, ("LegFR", "LegBL"))):
        ahead, high = step(turns - late, planted)
        for leg in legs:
            add([leg], RX, swing * ahead)
            add([leg], RY, sweep * _side(leg) * ahead)
            add([leg], RZ, lift * _side(leg) * high)


def _sleep(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    breath = np.sin(2 * math.pi * t / 2.0)
    add([ROOT], TY, 0.02 * fiche.size[1] * breath)
    add(["Head"], RX, 1.0 * breath)


def _stir(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    """Restless: a slow roll, and the tail drags from side to side."""
    slow = np.sin(2 * math.pi * t / 1.2)
    add([ROOT], RZ, 3.0 * slow)
    add(["Head"], RY, 8.0 * slow)
    for index, piece in enumerate(chain(fiche, "Tail")):
        add([piece], RY, 7.0 * np.sin(2 * math.pi * (t / 1.2 - _PIECE_LAG * index)))


def _awake(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    """It lifts its head and its chest first, and lashes its tail once."""
    left = np.sin(math.pi * t)
    add(["Head"], RX, 10.0 * left**2)
    add(["Head"], RY, 9.0 * np.sin(4 * math.pi * t) * (1.0 - t))
    for index, piece in enumerate(chain(fiche, "Tail")):
        add([piece], RY, 14.0 * np.sin(2 * math.pi * (t - 0.08 * index)) * left)


def _idle(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    """Standing low and still: it breathes, looks about, and the tail curls slowly."""
    turns = t / 3.0
    add([ROOT], TY, 0.012 * fiche.size[1] * np.sin(2 * math.pi * turns))
    add(["Head"], RY, 7.0 * np.sin(2 * math.pi * turns))
    add(["Head"], RX, 1.5 * np.sin(4 * math.pi * turns))
    for index, piece in enumerate(chain(fiche, "Tail")):
        add([piece], RY, 6.0 * np.sin(2 * math.pi * (turns - _PIECE_LAG * index)))


def _walk(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    turns = t / 1.2
    _wave(fiche, turns, add, bend=4.0, tail=11.0)
    _legs(turns, add, planted=0.6, swing=16.0, sweep=20.0, lift=16.0)
    add([ROOT], RZ, 1.5 * np.sin(2 * math.pi * turns))


def _run(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    turns = t / 0.6
    _wave(fiche, turns, add, bend=6.5, tail=15.0)
    _legs(turns, add, planted=0.5, swing=26.0, sweep=28.0, lift=22.0)
    add([ROOT], RZ, 2.5 * np.sin(2 * math.pi * turns))
    add([ROOT], TY, 0.02 * fiche.size[1] * (1.0 - np.cos(4 * math.pi * turns)) / 2.0)


MOVES = {
    "Sleep": Move(4.0, _sleep),
    "Stir": Move(1.2, _stir),
    "Awake": Move(1.0, _awake),
    "Idle": Move(3.0, _idle),
    "Walk": Move(1.2, _walk),
    "Run": Move(0.6, _run),
}
