"""Swamp put together: the snake over the path, the crocodile on the east shore and five ponds."""

from __future__ import annotations

import math
from functools import partial

from ..piece import Piece
from ..pieces import swamp
from ..stage import LIFT, Layout, ground_at, hang, shifted, way
from .common import beasts, holes, player, players, sleepers

HAZE = ("#8cc4ac", 120, 560, 0.55)
LIGHT = {"power": 3.0, "color": (0.86, 1, 0.82), "turn": (48, -14, 24), "sky": ("#a9d6b4", "#3f7f86"), "air": 0.62}
BY_GAME = ("MudPool",)  # the obstacles of the stage: the game lays them, `landmarks` does not

LOOKS = (
    ("#6f8f57", "#8fae74", "#c6e08a"),
    ("#4c8f86", "#66aaa0", "#a6fff0"),
    ("#7a4fb0", "#9468c8", "#e3b8ff"),
    ("#39434f", "#4e5a68", "#59ffd2"),
)
STAND_INS = (
    *beasts("Swamp", LOOKS),
    *players("Swamp"),
    Piece("SwampPlayer3", "small", "base", player("#f2913d")),
    Piece("SwampHoles", "giant", "base", holes(-180, -220, 4, "#4a3324", "#93805a")),
)

SKULL_AT = (18, -258)
MUD_AT = ((-14, -62), (28, -104), (-24, -176), (66, -214), (-20, -330), (8, -376), (-66, -262))
# What stands by the walls: piece, x, z, quarters, studs it keeps free.
MARGIN = (
    ("GiantMushroomViolet", -88, -48, 0, 8),
    ("DeadTreeA", -88, -114, 0, 9),
    ("GiantMushroomTeal", -86, -152, 0, 8),
    ("GiantMushroomPink", -80, -161, 1, 6),
    ("SwampLog", -88, -166, 1, 8),
    ("GiantMushroomViolet", -88, -236, 1, 8),
    ("DeadTreeB", -88, -285, 0, 9),
    ("GiantMushroomTeal", -87, -318, 2, 8),
    ("SwampLog", -86, -384, 0, 9),
    ("GiantMushroomPink", 88, -54, 0, 6),
    ("DeadTreeA", 88, -28, 0, 9),
    ("GiantMushroomViolet", 86, -98, 2, 8),
    ("GiantMushroomTeal", 80, -106, 1, 8),
    ("GiantMushroomPink", 91, -128, 1, 6),
    ("SwampLog", 87, -166, 1, 9),
    ("SwampLog", 87, -240, 1, 9),
    ("GiantMushroomPink", 88, -262, 2, 6),
    ("SnakeSpine", 89, -322, 0, 10),
    ("GiantMushroomViolet", 86, -376, 3, 8),
)
ARCHES = ((-80, -132, 0), (-47, -132, 0), (-60, -306, 0), (-22, -306, 0), (44, -354, 0))
# z and how far from the middle of the path; the fourth is past the jaw of the snake, off the rows of holes.
LANTERNS = ((-70, 11), (-115, -11), (-160, -11), (-232, 27), (-325, 11), (-345, -11), (-380, 11))


def _landscape(layout: Layout) -> None:
    """The ground, the slopes, the two giants and the bones."""
    layout.put("SwampFloorNear", 0, 0, LIFT)
    layout.put("SwampFloorFar", 0, 0, LIFT)
    layout.put("SwampSideWest", 0, 0)
    layout.put("SwampSideEast", 0, 0)
    x, y, z = swamp.CROCODILE_AT
    layout.put("CrocodileHead", x, z, y)
    layout.put("CrocodileBody", x, z, y)
    layout.put("SnakeSkull", *SKULL_AT, room=44)
    for x, z, turn in ARCHES:
        layout.put("SnakeArch", x, z, turn=turn, room=16)
    for mesh, x, z, turn, room in MARGIN:
        layout.put(mesh, x, z, turn=turn, room=room)
    for near, room in ((-20, 14), (20, 14)):  # the ends of the backbone by the wall
        layout.keep(89, -322 + near, room)


def _ponds(layout: Layout) -> None:
    """Leaves on the water and reeds round it."""
    for x, z, wide, long in swamp.PONDS:
        for a, b in ((-9, -4), (8, 5), (6, -8)):
            layout.put("LilyPads", x + a, z + b, LIFT, turn=int(layout.rng.integers(4)))
        for step in range(6):
            turn = step * math.tau / 6 + layout.rng.uniform(0, 0.4)
            a, b = x + math.cos(turn) * (wide + 3), z + math.sin(turn) * (long + 3)
            if abs(a) < 93 and abs(a - way(b)) > 15 and layout.is_free(a, b, 2):
                layout.put("SwampReeds", a, b, turn=int(layout.rng.integers(2)) * 2, room=4)
        layout.keep(x, z, (wide + long) / 2)


def _open() -> Layout:
    """What takes no other place, before the small things grow round it."""
    layout = Layout(12)
    _landscape(layout)
    for z, off in LANTERNS:
        layout.put("SwampLantern", float(way(z)) + off, z, turn=hang(z, away=(-325,)), room=4)
    for x, z in MUD_AT:
        layout.keep(x, z, 11)
    return layout


def _layout() -> Layout:
    layout = _open()
    _ponds(layout)
    layout.scatter(26, ("GlowMushroomsTeal",), 5, dry=swamp.is_dry)
    layout.scatter(26, ("GlowMushroomsViolet",), 5, dry=swamp.is_dry)
    layout.scatter(50, ("SwampTufts",), 4.5, dry=swamp.is_dry)
    ground = {hand: ground_at(swamp.shore(hand > 0)) for hand in (-1, 1)}
    trees = ("SwampOak", "DeadTreeA", "DeadTreeB", "GiantMushroomTeal", "GiantMushroomViolet")
    layout.forest(trees, (0.52, 0.06, 0.06, 0.22, 0.14), ground, 60, skip=((94, 176, -410, -92),))
    return layout


def landmarks() -> list[dict]:
    """What the game draws of the stage, where the map has it."""
    return shifted(_layout().places, "swamp")


def _asleep() -> list[dict]:
    """Some beasts, off the path, out of the water and away from the skull."""
    layout = _open()
    for x, z, wide, long in swamp.PONDS:
        layout.keep(x, z, (wide + long) / 2)
    for z in range(-20, -390, -10):
        layout.keep(float(way(z)), z, 6)
    for along in (-40, 40):
        layout.keep(SKULL_AT[0], SKULL_AT[1] + along, 30)
    return sleepers("Swamp", layout)


def _grown(beasts_at: list[dict]) -> list[dict]:
    """The places without the small things a beast sleeps on: the game leaves those out too."""
    small = {piece.name: piece.room for piece in swamp.PIECES if piece.place == "field"}
    return [
        place
        for place in _layout().places
        if place["mesh"] not in small
        or all(math.dist(place["at"][::2], b["at"][::2]) > small[place["mesh"]] + 5 * b["scale"] for b in beasts_at)
    ]


def scene() -> tuple[list[dict], list[dict]]:
    asleep = _asleep()
    places = [*_grown(asleep), *asleep]
    for x, z in MUD_AT:
        places.append({"mesh": "MudPool", "at": (x, 0.1, z)})
    for mesh, x, y, z in (
        ("GateSwamp", 0, 0, -3),
        ("GateCanyon", 0, 0, -403),
        ("SwampHoles", 0, -0.4, 0),
        ("SwampPlayer3", 4, 0, -40),
        ("SwampPlayer1", -8, 0, -104),
        ("SwampPlayer0", 20, 0, -206),
        ("SwampPlayer2", -4, 0, -366),
    ):
        places.append({"mesh": mesh, "at": (x, y, z)})
    shots = [
        ("07-swamp", "Swamp", (2, 22, -6), (6, 11, -190), 23),
        ("08-swamp-desde-arriba", "Swamp desde arriba", (-90, 62, -120), (78, 2, -236), 22),
        ("swamp-serpiente", "La serpiente", (-2, 9, -174), (18, 20, -258), 24),
        ("swamp-desde-el-fondo", "Desde el final", (-4, 20, -388), (6, 9, -200), 23),
    ]
    return places, [dict(zip(("name", "title", "eye", "to", "lens"), shot)) for shot in shots]
