"""Frost put together: the stage in its own coordinates, from its gate at z = 0 to -400."""

from __future__ import annotations

import math
from functools import partial

import numpy as np

from ..piece import Piece
from ..pieces import frost, gates
from ..stage import HOMEWARD, LIFT, Layout, ground_at, shifted, way
from ..voxels import Grid
from .common import beasts, holes, players, sleepers

HAZE = ("#bcc8f7", 170, 560, 0.55)
LIGHT = {"power": 3.3, "color": (1, 0.95, 0.92), "turn": (48, 14, -34), "sky": ("#cad0fb", "#3b68c8"), "air": 0.82}

JAW_AT = (round(float(way(-140))), -140)
SKULL_AT, RIBS_AT = (80, -156), (80, -244)
# What stands at the sides of the field: piece, x, z, quarters it is turned and room round it.
MARGIN = (
    ("SnowPineTall", -88, -26, 0, 8),
    ("IceCrystals", 86, -30, 0, 9),
    ("IceSpires", -87, -50, 0, 13),
    ("Igloo", 86, -92, 1, 15),
    ("SnowPineSmall", 90, -70, 0, 7),
    ("Snowman", 78, -112, 1, 6),
    ("Igloo", -86, -106, 3, 15),
    ("SnowPineSmall", -90, -86, 1, 7),
    ("FrozenFossil", -88, -138, 3, 11),
    ("IceCrystals", -88, -160, 1, 9),
    ("FrostBush", -90, -246, 0, 6),
    ("SnowPineTall", -88, -262, 2, 8),
    ("IceSpires", -86, -290, 1, 13),
    ("IceCrystals", 86, -302, 2, 9),
    ("Igloo", -88, -294, 3, 15),
    ("Snowman", -84, -370, 3, 6),
    ("SnowPineSmall", 90, -318.7, 0, 7),
    ("FrozenFossil", 88, -366, 1, 11),
    ("FrostBush", -92, -361, 1, 6),
    ("IceSpires", 86, -372, 3, 13),
    ("SnowPineTall", -88, -374, 1, 8),
)
HOLES = (-312, -325.3, -338.7, -352)  # the rows of potholes the game lays
# Between two rows of them.
GAPS = (-319, -332, -345)
SMALL = (
    (18, ("SnowHeap",), 6),
    (20, ("FrostFlowersViolet", "FrostFlowersPink"), 6),
    (18, ("FrostBerries",), 6),
    (28, ("FrostTuft",), 5),
    (20, ("IceShards",), 5),
)


def _big(layout: Layout) -> None:
    """The ground, the slopes and the bones, in their fixed places."""
    for name in ("FrostFloorNear", "FrostFloorFar"):
        layout.put(name, 0, 0, y=LIFT)
    for name in ("FrostSideWest", "FrostSideEast"):
        layout.put(name, 0, 0)
    layout.put("GateFrost", 0, -3)
    x, y, z = frost.BEAR_AT
    layout.put("PolarBear", x, z, y=y)
    layout.put("WhaleJaw", *JAW_AT)
    for hand in (-1, 1):
        layout.keep(JAW_AT[0] + hand * 24, JAW_AT[1], 9)
    layout.put("WhaleSkull", *SKULL_AT)
    layout.put("WhaleRibs", *RIBS_AT)
    for z in range(-128, -300, -14):
        layout.keep(80, z, 20)
    for name, x, z, turn, room in MARGIN:
        layout.put(name, x, z, turn=turn, room=room)


def _by_the_path(layout: Layout) -> None:
    """Lanterns and flags by turns at the two sides of the path, and plates of ice round the ponds."""
    for index, z in enumerate(range(-36, -390, -26)):
        if abs(z - JAW_AT[1]) < 14:
            continue
        turn = HOMEWARD
        if HOLES[-1] < z < HOLES[0]:
            z = min(GAPS, key=lambda gap: abs(gap - z))  # between two rows
        hand = 1 if index // 2 % 2 else -1
        if z in GAPS:  # there is a pothole on both sides along the path: its lamp hangs away from it
            turn = 0 if hand > 0 else 2
        name, turn = ("TrailFlag", 0) if index % 2 else ("FrostLantern", turn)
        layout.put(name, float(way(z)) + hand * 12, z, turn=turn, room=3)
    for index, (x, z, wide, long) in enumerate(p for p in frost.PONDS if p[3] < 40):
        for turn in (0.6 + index, 3.4 + index):
            a, b = x + (wide + 2) * math.cos(turn), z + (long + 2) * math.sin(turn)
            if abs(a - way(b)) > 16 and layout.is_free(a, b, 6):
                layout.put("IceSlabs", a, b, turn=index % 4, room=6)
        for share in (-0.5, 0.5):
            layout.keep(x + share * wide, z, long)


def _layout() -> Layout:
    layout = Layout(seed=33)
    _big(layout)
    for z in HOLES:
        for x in range(-70, 71, 10):
            layout.keep(x, z, 3)
    _by_the_path(layout)
    for count, names, room in SMALL:
        layout.scatter(count, names, room)
    slopes = {-1: ground_at(frost.slope(False)), 1: ground_at(frost.slope(True))}
    x, _, z = frost.BEAR_AT
    layout.forest(
        ("SnowPineTall", "SnowPineSmall", "IceSpires", "IceCrystals", "FrostBush"),
        (0.4, 0.4, 0.04, 0.05, 0.11),
        slopes,
        66,
        reach=70.0,
        skip=((x - 90, x, z - 60, z + 54),),
    )
    return layout


def landmarks() -> list[dict]:
    """What the game draws of the stage, where the map has it."""
    return shifted(_layout().places, "frost")


def _next_gate() -> Grid:
    """Something dark where the gate of the next stage goes."""
    grid = Grid(gates.LOW, gates.HIGH)
    for step in range(60):
        x, y, _ = gates._arc(math.pi * step / 59, 94, 57)
        grid.put((abs(grid.X - x) < 8) & (abs(grid.Y - y) < 7) & (abs(grid.Z) < 8), "#4a4458")
    gates._lamps(grid, "#ff9a4a", (-48, -24, 24, 48))
    return grid


def _beyond(rock: str, earth: str) -> Grid:
    """The stage at the other side of a gate: a valley 80 long."""
    grid = Grid((-190, -1, -40), (190, 50, 40))
    away = np.maximum(abs(grid.X) - 100, 0)
    grid.put(grid.Y < np.where(away > 0, 6 + np.floor(away / 15) * 7, 0), rock)
    grid.paint(grid.tops(), earth)
    return grid


STAND_INS = (
    *players("Frost"),
    *beasts(
        "Frost",
        (
            ("#7f95b8", "#dfe9f7", "#4a5f86"),
            ("#5fa7a8", "#c9f0ea", "#2f6f73"),
            ("#8a6fc4", "#d9ccff", "#ffe08a"),
            ("#39455f", "#6b7fa8", "#ff7ac0"),
        ),
    ),
    Piece("FrostHoles", "medium", "base", holes(HOLES[0], HOLES[-1], len(HOLES), "#3f6f9c", "#9cc4e4")),
    Piece("FrostNextGate", "giant", "base", _next_gate),
    Piece("FrostBefore", "giant", "slope", partial(_beyond, "#c9693c", "#dfa468")),
    Piece("FrostAfter", "giant", "slope", partial(_beyond, "#3b3646", "#57505f")),
)


def scene() -> tuple[list[dict], list[dict]]:
    """The places in the coordinates of the stage, with stand-ins, and the shots of the sheet."""
    layout = _layout()
    layout.keep(*JAW_AT, 30)
    for z in range(-20, -400, -20):
        layout.keep(float(way(z)), z, 5)
    asleep = sleepers("Frost", layout)
    places = layout.places + asleep
    places.append({"mesh": "FrostHoles", "at": (0, 2 * LIFT, 0), "turn": 0})
    places.append({"mesh": "FrostNextGate", "at": (0, 0, -403), "turn": 0})
    places.append({"mesh": "FrostBefore", "at": (0, 0, 40), "turn": 0})
    places.append({"mesh": "FrostAfter", "at": (0, 0, -440), "turn": 0})
    for index, z in enumerate((-62, -112, -196)):
        places.append({"mesh": f"FrostPlayer{index}", "at": (float(way(z)) + 3, 0, z), "turn": 0})
    walk, back = float(way(-58)), float(way(-386))
    looks = (
        ("13-frost", "Frost", (4, 24, -28), (-9, 13, -200), 21),
        ("14-frost-desde-arriba", "Frost desde arriba", (78, 68, -190), (-88, 8, -214), 26),
        ("15-frost-ballena", "La ballena", (walk, 12, -58), (14, 19, -158), 21),
        ("16-frost-desde-el-fondo", "Frost desde el fondo", (back, 24, -384), (4, 12, -190), 23),
    )
    shots = [dict(zip(("name", "title", "eye", "to", "lens"), look)) for look in looks]
    return places, shots


def closeups() -> tuple[list[dict], list[dict]]:
    """The gate, the bear and the skull from near, with a player for the size."""
    looks = (
        ("GateFrost", "Portón", (-60, 30, 150), (0, 27, 0), (0, 0, 0), (-6, 22)),
        ("PolarBear", "Oso polar", (92, 26, 46), (-24, 18, 0), (0, 5, 0), (22, 14)),
        ("WhaleSkull", "Cráneo de ballena", (-58, 24, 62), (0, 10, 2), (0, 0, 0), (-24, 22)),
        ("Igloo", "Iglú", (-20, 14, -34), (0, 5, -2), (0, 0, 0), (-14, -14)),
    )
    places, shots = [], []
    for name, title, eye, to, at, (x, z) in looks:
        places.append({"mesh": name, "at": at, "shot": name})
        places.append({"mesh": "FrostPlayer0", "at": (x, 0, z), "shot": name})
        shots.append({"name": name, "title": title, "eye": eye, "to": to, "lens": 28, "size": (1280, 560)})
    return places, shots
