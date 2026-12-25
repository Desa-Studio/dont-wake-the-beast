"""What a creature has beyond its body plan: wings that open and long necks, one or three.

`clips` calls it right after the plan of every creature, and `add` leaves out the bones it does not
have: one without any of these moves as its plan says and no more.

- Wings, folded back along the flanks: `WingL` and `WingR` from the shoulder, and `PinionL` and
  `PinionR`, the long feathers, from the wrist. They open as it wakes and fold again.
- Necks: `Neck`, with the `Head` that the plan moves, and to the sides `NeckL` with `HeadL` and
  `NeckR` with `HeadR`. No two of them do the same at the same time. A `Neck` alone is moved here
  in a quadruped only: a mass moves its own, and in the other plans it goes with the body.
"""

from __future__ import annotations

import math

import numpy as np

from .clips_common import CHANNELS, RX, RY, RZ, Add, Put, ease
from .fiche import Fiche

# The bones of a wing and which way its feathers go out: turned about y, the left ones by less than 0.
_WINGS = (("WingL", "PinionL", -1.0), ("WingR", "PinionR", 1.0))
# Each neck with its head, how late it is behind the middle one, in turns of a clip that goes round,
# and in seconds as it wakes.
_NECKS = (("Neck", "Head", 0.0, 0.0), ("NeckL", "HeadL", 0.37, 0.16), ("NeckR", "HeadR", 0.71, 0.3))
_SIDE_HEADS = ("HeadL", "HeadR")


def posture(fiche: Fiche, pose: dict[str, np.ndarray], put: Put) -> None:
    """Nothing of its own: the fiche says in `[sleep_pose]` where its wings and its necks lie."""


def _necks(fiche: Fiche) -> tuple[tuple[str, str, float, float], ...]:
    """The necks of `_NECKS` that are moved here."""
    names = {bone.name for bone in fiche.bones}
    if fiche.plan != "quadruped" and not names & set(_SIDE_HEADS):
        return ()
    return tuple(each for each in _NECKS if each[0] in names)


def _spread(t: np.ndarray, add: Add, share: np.ndarray, beat: np.ndarray | float = 0.0) -> None:
    """The wings open, from 0 (folded) to 1, and `beat` degrees up from there."""
    for wing, pinion, out in _WINGS:
        add([wing], RY, out * 44.0 * share)
        add([wing], RX, -22.0 * share)
        # Rolled, it carries the open pinion up.
        add([wing], RZ, out * (36.0 * share + beat))
        add([pinion], RY, out * 48.0 * share)
        add([pinion], RX, -12.0 * share)


def _late(fiche: Fiche, t: np.ndarray, add: Add) -> None:
    """The side necks stay lying a little longer: the three heads come up one after another."""
    for neck, head, _, seconds in _necks(fiche):
        if seconds == 0.0:
            continue
        stays = ease(t / t[-1]) - ease((t - seconds) / (t[-1] - seconds))
        for bone in (neck, head):
            for channel, degrees in enumerate(fiche.sleep_pose.get(bone, ())):
                add([bone], channel, degrees * stays)
            for key, studs in fiche.sleep_shift.get(bone, {}).items():
                add([bone], CHANNELS[key], studs * stays)


def move(fiche: Fiche, name: str, t: np.ndarray, add: Add) -> None:
    """Adds to the keys of the clip `name`, at the seconds `t`."""
    turns = t / t[-1]
    necks = _necks(fiche)
    several = len(necks) > 1  # three necks go each its own way; one alone goes with its body

    def wave(late: float, times: int = 1) -> np.ndarray:
        return np.sin(2 * math.pi * times * (turns - late))

    if name == "Awake":
        _late(fiche, t, add)
        # Open by the middle of the clip, still for a moment, and folded at its end.
        _spread(t, add, ease((turns - 0.12) / 0.38) * (1.0 - ease((turns - 0.62) / 0.36)))
        return
    if name == "Idle":
        # The wings settle with the breath; the pinions a little after.
        for wing, pinion, out in _WINGS:
            add([wing], RY, out * 2.5 * (1.0 + wave(0.0)))
            add([pinion], RY, out * 2.5 * (1.0 + wave(0.08)))
        sway, nod, still = 7.0, 3.0, 4.0
    elif name == "Walk":
        for wing, _, out in _WINGS:
            add([wing], RZ, out * 2.0 * (1.0 + wave(0.1, 2)))
        sway, nod, still = 4.5 if several else 3.0, 2.5, 3.0
    elif name == "Run":
        # Half open and beating with the gallop.
        _spread(t, add, 0.42 + 0.14 * wave(0.0), 9.0 * wave(0.15))
        sway, nod, still = 6.0 if several else 3.0, 4.5, 3.0
        # The necks stretch ahead, and the heads stay level.
        for neck, head, _, _ in necks:
            add([neck], RX, np.full_like(t, -9.0))
            add([head], RX, np.full_like(t, 8.0))
    else:  # lying: only a breath, each at its own time
        for neck, _, late, _ in necks:
            add([neck], RX, 1.0 * wave(late, 2))
        return
    if not several:
        # A single neck follows its body, and carries a head that the plan already moves.
        sway *= 0.5
    for neck, head, late, _ in necks:
        add([neck], RY, sway * wave(late))
        add([neck], RX, nod * wave(late + 0.2, 2))
        add([neck], RZ, 0.4 * sway * wave(late + 0.3))
        if head in _SIDE_HEADS:
            add([head], RY, (sway + still) * wave(late + 0.12))
        # The head stays level while the neck nods.
        add([head], RX, -0.8 * nod * wave(late + 0.2, 2))
