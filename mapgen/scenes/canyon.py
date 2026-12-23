"""Canyon put together for its sheet: the graveyard of the dragon, at sunset."""

from __future__ import annotations

import numpy as np

from ..piece import Piece
from ..pieces import canyon
from ..stage import HALF, LIFT, Layout, ground_at, shifted, way
from ..voxels import Grid
from .common import beasts, holes, player, sleepers

HAZE = ("#ffcf9a", 190, 620, 0.5)
# The sun of the concept, from the other side: the dragon looks at +x now, and the old one left it in the dark.
LIGHT = {"power": 4.0, "color": (1, 0.82, 0.58), "turn": (50, -12, 36), "sky": ("#ffd9a0", "#6f9fe0"), "air": 0.72}
# The game puts these from a seed: they are not in `landmarks`.
BY_GAME = tuple(f"CanyonRock{wide}" for wide in (6, 8, 9, 10, 12))
CLAW_AT, SKULL_AT = (21, -237), (-66, -132)
HIDES = (
    ("#c78a5a", "#e0a878", "#ffe0b0"),
    ("#a9502f", "#c06a45", "#ffd070"),
    ("#7a2f28", "#963f34", "#ff6a2a"),
    ("#3b2c38", "#54404f", "#ffb000"),
)
ROCKS = ((9, -58, -74), (12, 40, -96), (8, -8, -162), (10, 58, -148), (6, 60, -292), (12, -30, -270))
RIM, HOLE = "#b4552f", "#3d2a1e"


def beyond() -> Grid:
    """The beginning of the next stage, all ice, so that the far end does not look like the end of the map."""
    grid = Grid((-190, -1, -520), (190, 60, -400))
    away = abs(grid.X) - HALF
    grid.put(grid.Y < np.where(away > 0, 6 + np.floor(away / 15) * 7, 0), "#a9cfe6")
    grid.paint(np.floor(grid.Y / 3) % 3 == 1, "#8fbcdc")
    grid.paint(grid.tops(), "#e6f1f8")
    return grid


STAND_INS = (
    Piece("CanyonBeyond", "giant", "base", beyond),
    Piece("CanyonHoles", "giant", "base", holes(-180, -220, 4, HOLE, RIM)),
    *beasts("Canyon", HIDES),
    *(Piece(f"CanyonPlayer{i}", "small", "base", player(c)) for i, c in enumerate(("#2fb8a6", "#f5cf3a", "#e5484d"))),
)
# What stands in the margins, from the gate to the far end: piece, x, z, quarter turns.
MARGIN = (
    ("CrystalTurquoise", -88, -26, 0),
    ("HoodooTall", -87, -68, 0),
    ("Cactus", -80, -84, 1),
    ("CanyonNest", -84, -168, 0),
    ("Cactus", -80, -187, 0),
    ("CrystalOrange", -86, -213, 0),
    ("HoodooShort", -87, -238, 1),
    ("CanyonNest", -84, -262, 2),
    ("Cactus", -91, -278, 1),
    ("CrystalOrange", -90, -391, 1),
    ("Cactus", 81, -34, 0),
    ("HoodooTall", 86, -58, 1),
    ("CanyonNest", 85, -78, 3),
    ("HoodooShort", 88, -118, 2),
    ("CrystalTurquoise", 86, -168, 1),
    ("HoodooTall", 87, -200, 2),
    ("Cactus", 81, -213, 1),
    ("Cactus", 86, -244, 2),
    ("CanyonNest", 84, -268, 1),
    ("CrystalTurquoise", 88, -322, 0),
    ("HoodooShort", 87, -342, 3),
    ("Cactus", 80, -356, 0),
    ("CanyonNest", 85, -376, 2),
)
NESTS = ((-1, 26, -78), (-1, 9, -206), (1, 9, -152), (1, 26, -123))  # side, studs into it, z


def _walls(layout: Layout) -> None:
    """The ground, the walls with their fossils, and what stands on the terraces."""
    for name in ("CanyonFloorNear", "CanyonFloorFar"):
        layout.put(name, 0, 0, y=LIFT)
    for name in ("CanyonSideWest", "CanyonSideEast"):
        layout.put(name, 0, 0)
    layout.put("CanyonCave", 0, 0, y=LIFT)
    for hand, z in canyon.FOSSILS:
        layout.put("Ammonite", hand * (HALF + canyon.SUNK), z, turn=0 if hand < 0 else 2)
    built = {piece.name: piece.build for piece in canyon.PIECES}
    tops = {-1: ground_at(built["CanyonSideWest"]()), 1: ground_at(built["CanyonSideEast"]())}
    for hand, away, z in NESTS:
        x = hand * (HALF + away)
        layout.put("CanyonNest", x, z, y=tops[hand](x, z))
    kinds, shares = ("Cactus", "HoodooShort", "CrystalTurquoise", "CrystalOrange"), (0.76, 0.06, 0.1, 0.08)
    near = [(hand * (HALF + a) - 14, hand * (HALF + a) + 14, z - 14, z + 14) for hand, a, z in NESTS]
    layout.forest(kinds, shares, tops, 60, along=(-394, -6), reach=74, skip=((-300, -100, -400, -266), *near))


def _layout() -> Layout:
    layout = Layout(12)
    _walls(layout)
    x, y, z = canyon.DRAGON_AT
    for name in ("DragonHead", "DragonBody", "DragonWing"):
        layout.put(name, x, z, y=y)
    layout.put("GiantClaw", *CLAW_AT)
    for a, b, room in ((-20, 0, 12), (-20, -40, 7), (35, -35, 8), (35, -12, 8), (35, 12, 8), (35, 35, 8)):
        layout.keep(CLAW_AT[0] + a, CLAW_AT[1] + b, room)
    layout.put("HornedSkull", *SKULL_AT)
    layout.keep(SKULL_AT[0], SKULL_AT[1] + 4, 32)
    for name, a, b, turn in MARGIN:
        layout.put(name, a, b, turn=turn, room={"CanyonNest": 12, "Cactus": 5}.get(name, 9))
    for index, b in enumerate((-64, -134, -187, -290, -354)):
        hand = 1 if index % 2 else -1
        layout.put("CanyonLantern", round(float(way(b))) + 11 * hand, b, turn=0 if hand < 0 else 2, room=4)
    for x in range(-94, 0, 12):
        layout.keep(x, canyon.CAVE_AT, 6)  # the branch of the path that goes to the dragon
    for share, along in ((0.46, (-172, -18)), (0.54, (-392, -227))):  # not among the holes
        layout.scatter(round(12 * share), ("BoneHeap",), 9, across=(-74, 74), along=along)
        layout.scatter(round(84 * share), ("DryTufts", "DesertBlooms", "DesertBlooms"), 4, along=along)
    return layout


def landmarks() -> list[dict]:
    return shifted(_layout().places, "canyon")


def scene() -> tuple[list[dict], list[dict]]:
    """The stage in its own coordinates, with rocks, potholes, beasts and players that the game would put."""
    layout = _layout()
    layout.put("GateCanyon", 0, -3)
    layout.put("CanyonBeyond", 0, 0)
    layout.put("CanyonHoles", 0, 0)
    for wide, x, z in ROCKS:
        layout.put(f"CanyonRock{wide}", x, z, room=wide / 2 + 3)
    places = layout.places + sleepers("Canyon", layout)
    for index, (x, z) in enumerate(((-6, -44), (-14, -120), (-58, -346))):
        places.append({"mesh": f"CanyonPlayer{index}", "at": (x, 0, z), "turn": 0})
    shots = [
        {"name": "09-canyon", "title": "Canyon", "eye": (6, 27, -8), "to": (0, 18, -200), "lens": 22},
        {"name": "10-canyon-fondo", "title": "El dragón", "eye": (30, 50, -296), "to": (-160, 26, -337), "lens": 25},
        {"name": "11-canyon-garra", "title": "La garra", "eye": (30, 20, -150), "to": (-2, 14, -262), "lens": 24},
        {"name": "canyon-desde-arriba", "title": "Vista alta", "eye": (70, 150, 40), "to": (-20, 0, -210), "lens": 24},
        {"name": "canyon-a-pie", "title": "A pie", "eye": (0, 9, -340), "to": (-150, 30, -342), "lens": 20},
    ]
    return places, shots
