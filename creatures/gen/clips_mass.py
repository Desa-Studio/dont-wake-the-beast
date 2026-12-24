"""How a mass without legs sleeps, gets up, stands and goes: by drawing itself together.

It goes as a slug or a leech does. A lift runs along it from the tail to the head; a piece moves
ahead only while it is lifted, and the rest hold on to the ground. So its pieces come together and
apart, and none slides. Bones it moves, besides the body: a head, on the body or on a neck in as
many pieces as it is written with (`Neck`, `Neck2`…), and a tail likewise (`Tail`, `Tail2`…). A
mass that is the body alone goes in one lurch after another.
"""

from __future__ import annotations

import math

import numpy as np

from .clips_common import RX, RY, RZ, TY, TZ, Add, Move, Put, chain, lowest, step
from .fiche import ROOT, Fiche


def _front(fiche: Fiche) -> tuple[str, ...]:
    """The pieces before the body, from the one on it to the head."""
    return chain(fiche, "Neck") + chain(fiche, "Head")[:1]


def posture(fiche: Fiche, pose: dict[str, np.ndarray], put: Put) -> None:
    """The posture `fiche.sleep` names. It has no legs to stand on: its belly is on the ground in all."""
    front, tail = _front(fiche), chain(fiche, "Tail")
    if fiche.sleep == "curl":
        # Rolled round to its left, flat on the ground, the head and the tail towards each other.
        put(front, ry=min(65.0, 130.0 / max(len(front), 1)))
        put(tail, ry=-min(65.0, 130.0 / max(len(tail), 1)))
    elif fiche.sleep == "belly_up":
        put([ROOT], rz=180.0)
        put([ROOT], ty=-lowest(fiche, pose))
    elif fiche.sleep == "head_on_paws":
        # Stretched out, in a slow curve.
        put(front, ry=12.0)
        put(tail, ry=-12.0)
    else:  # standing
        put(front[-1:], rx=-14.0)


def _creep(fiche: Fiche, turns: np.ndarray, add: Add, planted: float, stride: float, lift: float) -> None:
    """The wave that carries it: `stride` and `lift` in studs, `planted` the share a piece holds on for."""
    pieces = (*reversed(chain(fiche, "Tail")), ROOT, *_front(fiche))
    bones = {bone.name: bone for bone in fiche.bones}
    pivots = np.asarray([bones[name].pivot[1:] for name in pieces])  # (pieces, 2): y and z
    waves = [step(turns - index / max(len(pieces), 2), planted) for index in range(len(pieces))]
    # Where each piece is and how high, and how it tips: along the slope between its neighbours.
    ahead = np.asarray([-stride / 2.0 * forward for forward, _ in waves])
    high = np.asarray([lift * up for _, up in waves])
    if len(pieces) == 1:
        # Alone it rocks: the nose comes up as it lets go of the ground, and goes down as it lands.
        tips = (6.0 * np.sin(2.0 * np.arcsin(np.clip(high[0] / lift, 0.0, 1.0))) * np.sign(waves[0][0]) * -1.0)[None]
    else:
        tips = np.zeros_like(high)
        for index in range(len(pieces)):
            behind, before = max(index - 1, 0), min(index + 1, len(pieces) - 1)
            run = abs(pivots[behind, 1] - pivots[before, 1])
            slope = np.degrees(np.arctan2(high[before] - high[behind], max(run, 1e-6)))
            # Only as far as it is off the ground: what holds on lies flat, or its sole would slide.
            tips[index] = 0.7 * slope * high[index] / lift
    at = {name: index for index, name in enumerate(pieces)}
    for name, index in at.items():
        parent = bones[name].parent
        while parent is not None and parent not in at:
            # A bone between two pieces that is none of them stays still on the one it hangs from.
            parent = bones[parent].parent
        if parent is None:
            add([name], TY, high[index])
            add([name], TZ, ahead[index])
            add([name], RX, tips[index])
            continue
        # Its parent carries it: what is left is the way from where that puts it to where it goes.
        above = at[parent]
        away = pivots[index] - pivots[above]
        y = away[0] + high[index] - high[above]
        z = away[1] + ahead[index] - ahead[above]
        turn = np.radians(tips[above])
        add([name], TY, np.cos(turn) * y + np.sin(turn) * z - away[0])
        add([name], TZ, np.cos(turn) * z - np.sin(turn) * y - away[1])
        add([name], RX, tips[index] - tips[above])


def _sleep(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    breath = np.sin(2 * math.pi * t / 2.0)
    add([ROOT], TY, 0.02 * fiche.size[1] * breath)
    add(_front(fiche)[-1:], RX, 1.5 * breath)


def _stir(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    """Restless: a slow roll, and its two ends feel about."""
    slow = np.sin(2 * math.pi * t / 1.2)
    add([ROOT], RZ, 4.0 * slow)
    add(_front(fiche)[-1:], RY, 8.0 * slow)
    add(chain(fiche, "Tail"), RY, 5.0 * slow)


def _awake(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    """The head rears up off the ground, feels to both sides and comes down."""
    front = _front(fiche)
    rear = np.sin(math.pi * t) ** 2
    if not front:
        # It has no head to raise: the whole of it heaves.
        add([ROOT], TY, 0.08 * fiche.size[1] * rear)
    for name in front:
        add([name], RX, 20.0 / len(front) * rear)
    add(front[-1:], RY, 10.0 * np.sin(4 * math.pi * t) * (1.0 - t))


def _idle(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    """It holds on to the ground and feels the air: the head sways, half raised."""
    turns = t / 3.0
    front = _front(fiche)
    add([ROOT], TY, 0.012 * fiche.size[1] * np.sin(2 * math.pi * turns))
    for name in front:
        add([name], RY, 9.0 / len(front) * np.sin(2 * math.pi * turns))
        add([name], RX, 8.0 / len(front) * np.sin(math.pi * turns) ** 2)
    for index, piece in enumerate(chain(fiche, "Tail")):
        add([piece], RY, 4.0 * np.sin(2 * math.pi * (turns - 0.15 * index)))


def _walk(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    _creep(fiche, t / 1.4, add, planted=0.6, stride=0.1 * fiche.size[2], lift=0.09 * fiche.size[1])


def _run(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    _creep(fiche, t / 0.8, add, planted=0.5, stride=0.13 * fiche.size[2], lift=0.15 * fiche.size[1])


MOVES = {
    "Sleep": Move(4.0, _sleep),
    "Stir": Move(1.2, _stir),
    "Awake": Move(1.0, _awake),
    "Idle": Move(3.0, _idle),
    "Walk": Move(1.4, _walk),
    "Run": Move(0.8, _run),
}
