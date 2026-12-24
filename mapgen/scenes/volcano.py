"""Volcano put together: the last stage in its own coordinates, from its gate at z = 0 to -400 and the volcano."""

from __future__ import annotations

import math
from functools import partial

from ..piece import Piece
from ..pieces import volcano
from ..stage import LIFT, Layout, ground_at, hang, shifted, way
from .common import beasts, holes, players, sleepers
from .frost import _beyond

HAZE = ("#eda58f", 200, 620, 0.5)
LIGHT = {"power": 3.8, "color": (1, 0.84, 0.68), "turn": (46, 14, -46), "sky": ("#ffb48c", "#7a5fa8"), "air": 0.95}

WINGS_AT = (round(float(way(-150))), -150)
SKULL_AT = (-85, -158)
# What stands at the sides of the field: piece, x, z, quarters it is turned and room round it.
MARGIN = (
    ("EmberTree", -87, -24, 0, 8),
    ("ObsidianShards", 85, -28, 0, 10),
    ("BasaltStubs", -84, -44, 0, 12),
    ("BasaltColumns", 83, -48, 1, 14),
    ("FireNest", -86, -98, 1, 13),
    ("EmberTreeSmall", 81, -84, 1, 7),
    ("CharredTree", -88, -114, 1, 6),
    ("BasaltColumns", -88, -240, 2, 15),
    ("FireNest", 86, -130, 3, 13),
    ("ObsidianShards", -86, -234, 1, 10),
    ("SmokeCone", -86, -256, 1, 13),
    ("ObsidianShards", 86, -266, 2, 10),
    ("BasaltColumns", 85, -294, 3, 15),
    ("EmberTree", 86, -316, 1, 8),
    ("EmberTree", -87, -326, 2, 8),
    ("BasaltStubs", -84, -344, 3, 12),
    ("SmokeCone", -85, -368, 2, 13),
    ("CharredTree", 80, -374, 0, 6),
)
SMALL = (
    (17, ("FireFlowers",), 6),
    (11, ("AshBells",), 6),
    (24, ("RedGrass",), 5),
    (18, ("EmberMushrooms",), 5),
    (16, ("ObsidianChips",), 5),
    (12, ("AshHeap",), 6),
    (10, ("VolcanoBones",), 6),
)


HOLES = (-224, -176)  # the rows of potholes: nothing of ours lies in them


def _keep_lava(layout: Layout) -> None:
    """No thing stands in the lava of the margins."""
    for x, z, wide, long in (*volcano.POOLS, *volcano.CORNERS):
        for along in (-0.6, 0, 0.6):
            layout.keep(x, z + along * long, wide)
    for hand, low, high in volcano.RIVERS:
        for z in range(low, high + 1, 8):
            layout.keep(hand * 97, z, 8)


def _big(layout: Layout) -> None:
    """The ground, the slopes, the volcano and the bones, in their fixed places."""
    for name in ("VolcanoFloorNear", "VolcanoFloorFar"):
        layout.put(name, 0, 0, y=LIFT)
    for name in ("VolcanoSideWest", "VolcanoSideEast", "VolcanoCone", "VolcanoPlume"):
        layout.put(name, 0, 0)
    layout.put("GateVolcano", 0, -3)
    x, y, z = volcano.SALAMANDER_AT
    layout.put("Salamander", x, z, y=y)
    layout.put("PterosaurWings", *WINGS_AT)
    for hand in (-1, 1):
        layout.keep(WINGS_AT[0] + hand * 45, WINGS_AT[1], 11)
    layout.put("PterosaurSkull", *SKULL_AT)
    for z in range(SKULL_AT[1] - 28, SKULL_AT[1] + 36, 12):
        layout.keep(SKULL_AT[0], z, 14)
    for name, x, z, turn, room in MARGIN:
        layout.put(name, x, z, turn=turn, room=room)
    _keep_lava(layout)


def _lanterns(layout: Layout) -> None:
    """Lanterns at the two sides of the path, by turns."""
    for index, z in enumerate((-40, -74, -108, -168, -232, -266, -300, -334, -368)):
        hand = 1 if index % 2 else -1
        layout.put("VolcanoLantern", float(way(z)) + hand * 12, z, turn=hang(z, away=(-232, -300)), room=3)


def _mix_trees(places: list[dict]) -> None:
    """Change the kind of each tree of the slopes, so that no two of a kind stand side by side."""
    kinds = ("EmberTree", "EmberTreeSmall", "CharredTree")
    done = [place for place in places if place["mesh"] in kinds and abs(place["at"][0]) < 100]
    for place in places:
        if place["mesh"] not in kinds or place in done:
            continue
        x, _, z = place["at"]
        away = {kind: 60.0 for kind in kinds}  # past this, one like it is no longer beside it
        for other in done:
            kind = other["mesh"]
            away[kind] = min(away[kind], math.hypot(other["at"][0] - x, other["at"][2] - z))
        place["mesh"] = max(kinds, key=lambda kind: away[kind])
        done.append(place)


def _layout() -> Layout:
    layout = Layout(seed=61)
    _big(layout)
    _lanterns(layout)
    for count, names, room in SMALL:
        near = round(count * 0.48)
        layout.scatter(near, names, room, along=(HOLES[1] + room, -18))
        layout.scatter(count - near, names, room, along=(-392, HOLES[0] - room))
    slopes = {-1: ground_at(volcano.slope(False)), 1: ground_at(volcano.slope(True))}
    x, _, z = volcano.SALAMANDER_AT
    falls = [
        (min(hand * 100, hand * 180), max(hand * 100, hand * 180), middle - 13, middle + 13)
        for hand, east in ((-1, False), (1, True))
        for middle in volcano.FALLS[east]
    ]
    layout.forest(
        ("EmberTree", "EmberTreeSmall", "CharredTree", "BasaltColumns", "ObsidianShards", "BasaltStubs"),
        (0.38, 0.27, 0.15, 0.07, 0.06, 0.07),
        slopes,
        66,
        reach=70.0,
        skip=((x, x + 80, z - 78, z + 78), *falls),
    )
    _mix_trees(layout.places)
    return layout


def landmarks() -> list[dict]:
    """What the game draws of the stage, where the map has it."""
    return shifted(_layout().places, "volcano")


STAND_INS = (
    *players("Volcano"),
    *beasts(
        "Volcano",
        (
            ("#9a6a5a", "#c99a80", "#4c2f33"),
            ("#b8503a", "#e39a6a", "#ffd07a"),
            ("#3f3a4c", "#6a5f7c", "#ff8a2e"),
            ("#5a3f8c", "#a98ae0", "#ffc23a"),
        ),
    ),
    Piece("VolcanoHoles", "medium", "base", holes(-180, -220, 4, "#3f3034", "#c9a48c")),
    Piece("VolcanoBefore", "giant", "slope", partial(_beyond, "#8fbcdc", "#e6f1f8")),
)


def scene() -> tuple[list[dict], list[dict]]:
    """The places in the coordinates of the stage, with stand-ins, and the shots of the sheet."""
    layout = _layout()
    layout.keep(*WINGS_AT, 30)
    for z in range(-20, -400, -20):
        layout.keep(float(way(z)), z, 5)
    asleep = sleepers("Volcano", layout)
    places = layout.places + asleep
    places.append({"mesh": "VolcanoHoles", "at": (0, 2 * LIFT, 0), "turn": 0})
    places.append({"mesh": "VolcanoBefore", "at": (0, 0, 40), "turn": 0})
    for index, z in enumerate((-62, -128, -236)):
        places.append({"mesh": f"VolcanoPlayer{index}", "at": (float(way(z)) + 3, 0, z), "turn": 0})
    looks = (
        ("16-volcano", "Volcano", (4, 24, -28), (-1, 21, -200), 21),
        ("17-volcano-desde-arriba", "Volcano desde arriba", (-56, 62, -226), (104, 9, -228), 26),
        ("18-volcano-pterosaurio", "Las alas del pterosaurio", (float(way(-66)) - 4, 11, -66), (-14, 34, -150), 20),
        ("volcano-porton", "El portón", (-14, 17, 92), (2, 34, -60), 21),
        ("volcano-fondo", "El volcán", (float(way(-262)), 22, -262), (0, 48, -480), 21),
    )
    shots = [dict(zip(("name", "title", "eye", "to", "lens"), look)) for look in looks]
    return places, shots


def closeups() -> tuple[list[dict], list[dict]]:
    """The gate, the salamander and the skull from near, with a player for the size."""
    looks = (
        ("GateVolcano", "Portón", (-60, 30, 150), (0, 32, 0), (0, 0, 0), (-6, 22)),
        ("Salamander", "Salamandra", (-88, 36, 24), (24, 4, 2), (0, 5, 0), (-22, 14)),
        ("PterosaurSkull", "Cráneo del pterosaurio", (62, 24, 58), (0, 14, 2), (0, 0, 0), (24, 22)),
        ("FireNest", "Nido de fuego", (-20, 18, -30), (0, 4, 0), (0, 0, 0), (-14, -8)),
    )
    places, shots = [], []
    for name, title, eye, to, at, (x, z) in looks:
        places.append({"mesh": name, "at": at, "shot": name})
        places.append({"mesh": "VolcanoPlayer0", "at": (x, 0, z), "shot": name})
        shots.append({"name": name, "title": title, "eye": eye, "to": to, "lens": 28, "size": (1280, 560)})
    return places, shots
