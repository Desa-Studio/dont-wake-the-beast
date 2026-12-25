"""The pens after each rebirth in a row, the one of today first: the game puts each on the plot of its owner."""

from __future__ import annotations

from ..pieces import plots
from . import base

HAZE = base.HAZE
BY_GAME = tuple(piece.name for piece in plots.PIECES)
STAND_INS = base.STAND_INS
TITLES = (
    ("Pen", "1 · Hoy"),
    ("PenTimber", "2 · Madera nueva · renacer 1"),
    ("PenBone", "3 · Hueso · renacer 2"),
    ("PenCarved", "4 · Hueso tallado · renacer 4"),
    ("PenCrystal", "5 · Cristal · renacer 6"),
    ("PenGold", "6 · Oro · renacer 9"),
)
APART = 46


def landmarks() -> list[dict]:
    return []


def tints() -> dict[str, str]:
    return {"PenTimberTint": base.OWNERS[1]}


def scene() -> tuple[list[dict], list[dict]]:
    places = [
        {"mesh": "HillBack", "at": (0, 0, 0)},
        {"mesh": "PlazaFloor", "at": (0, -0.98, 0)},
        {"mesh": "Row", "at": (0, 0.95, 0)},
    ]
    shots = [{"name": "todos", "title": "Los seis corrales", "eye": (-24, 40, -150), "to": (2, 9, 20), "lens": 24, "size": (1920, 760)}]
    for index, (look, title) in enumerate(TITLES):
        x, color = (index - 2.5) * APART, base.OWNERS[index]
        parts = [f"{look}{part}" for part, _, _ in plots.CUTS] if look in plots.LOOKS else [look]
        places += [{"mesh": part, "at": (x, 0.02, 0)} for part in parts]
        places.append({"mesh": "PenTint", "at": (x, 0.04, 0), "tint": color})
        places.append({"mesh": "Treadmill", "at": (x, 0, 15)})
        places.append({"mesh": "Player0", "at": (x + 6, 0, 3)})
        if look == "PenTimber":
            places.append({"mesh": "PenTimberTint", "at": (x, 0.02, 0), "tint": color})
        shots.append({"name": look, "title": title, "eye": (x - 32, 25, -44), "to": (x + 1, 11, 26), "lens": 27, "size": (960, 640)})
    return places, shots
