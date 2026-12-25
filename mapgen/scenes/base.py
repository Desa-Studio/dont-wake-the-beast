"""The base put together for its sheet, with the cameras of the approved concept.

What is not a piece is a stand-in: the field of Meadow, the carts, the treadmills and the players.
"""

from __future__ import annotations

import math

import numpy as np

from ..piece import Piece
from ..pieces import giants, land
from ..voxels import Grid
from .common import player

OWNERS = ("#e5484d", "#f2913d", "#f5cf3a", "#57c04a", "#2fb8a6", "#3f8fe8", "#8a5be0", "#ea62a8")
HAZE = ("#bfe3fb", 180, 700, 0.5)


def way(z):
    """Where the path of Meadow is."""
    return 22 * np.sin(z * 0.021 + 0.6) + 7 * np.sin(z * 0.05)


def field() -> Grid:
    grid = Grid((-100, -1, -340), (100, 1, -60))
    x, z = grid.X, grid.Z
    grid.put(grid.Y < 0, "#83cc4d")
    grid.paint(land.waves(x, z, 0.045, 3) > 0.7, "#78c044")
    grid.paint(abs(x - way(z)) < 8, "#e6cf9c")
    for row in range(8):
        across = (x + 100 + (0 if row % 2 else 8)) % 16 - 8
        grid.paint((abs(across) < 5) & (abs(z + 68 + row * 9) < 2), "#4a3222")
    return grid


def row() -> Grid:
    """The grass between two plots."""
    grid = Grid((-184, -2, 0), (184, -1, 50))
    grid.put(grid.Y < 0, "#83cc4d")
    return grid


def treadmill() -> Grid:
    grid = Grid((-3, 0, -5), (3, 7, 5))
    grid.put(grid.box((0, 0), 0, (6, 1, 10)), "#4a4750")
    grid.put(grid.box((0, 0), 1, (4, 1, 9)), "#23c7e8")
    grid.put(grid.box((0, 4), 1, (6, 5, 1)), "#4a4750")
    return grid


def cart(color: str):
    def build() -> Grid:
        grid = Grid((-5, 0, -7), (5, 9, 7))
        grid.put(grid.box((0, 0), 1, (6, 2, 9)), color)
        grid.put((abs(grid.X) < 3) & (grid.Y > 3) & (grid.Y < 7) & (abs(grid.Z) < 4.5) & ((abs(grid.X) > 2) | (abs(grid.Z) > 3.5)) & (np.floor(grid.X + grid.Z) % 2 == 0), "#4a4750")
        grid.put(grid.box((0, 0), 7, (6, 1, 9)), color)
        for sx in (-3.5, 3.5):
            for sz in (-3, 3):
                grid.put(((grid.Y - 1.5) ** 2 + (grid.Z - sz) ** 2 < 2.6) & (abs(grid.X - sx) < 0.6), "#4a3222")
        return grid

    return build


LIFT = 0.02  # how far over the ground of the server a floor is drawn, so that they do not flicker
CARTS = ("#a9774a", "#5a8f3d", "#3f7fd0", "#8a45c9", "#d9a520")
STAND_INS = (
    Piece("Field", "giant", "base", field),
    Piece("FieldWest", "giant", "slope", lambda: land.slope((-230, -340), (-100, -160))),
    Piece("FieldEast", "giant", "slope", lambda: land.slope((100, -340), (230, -160))),
    Piece("Row", "giant", "base", row),
    Piece("Treadmill", "small", "base", treadmill),
    *(Piece(f"Cart{i}", "medium", "base", cart(c)) for i, c in enumerate(CARTS)),
    *(Piece(f"Player{i}", "small", "base", player(c)) for i, c in enumerate(("#3f8fe8", "#e5484d", "#57c04a"))),
)


def _trees(rng: np.random.Generator, count: int, z: tuple[float, float], x: float) -> list[dict]:
    """`count` trees on the slopes, more of them near, none in front of the tortoise or on another."""
    found: list[dict] = []
    while len(found) < count:
        a, b = rng.uniform(-x, x), rng.uniform(*z)
        away = float(land.outside(np.array(a), np.array(b)))
        if away < 9 or rng.random() < away / 150 or (abs(a + 20) < 66 and b > 46):
            continue
        if any(math.hypot(a - p["at"][0], b - p["at"][2]) < 15 for p in found):
            continue
        a, b = round(a), round(b)
        ground = float(land.height(np.array(a + 0.5), np.array(b + 0.5)))
        kind = rng.choice(("OakA", "OakB", "OakC", "Pine", "BerryBush"), p=(0.2, 0.2, 0.18, 0.32, 0.1))
        found.append({"mesh": str(kind), "at": (a, ground, b), "turn": int(rng.integers(4)), "scale": float(rng.uniform(0.85, 1.15))})
    return found


def _putter(places: list[dict]):
    def put(mesh, x, z, y=0.0, turn=0, **more):
        places.append({"mesh": mesh, "at": (x, y, z), "turn": turn, **more})

    return put


def landmarks() -> list[dict]:
    """What the game draws of the base, and the three gates: `luau` writes it as it is here."""
    places: list[dict] = []
    put = _putter(places)
    for index, color in enumerate(OWNERS):
        x = (index - 3.5) * 46
        put("Pen", x, 0, LIFT)
        put("PenTint", x, 0, 2 * LIFT, tint=color)
    put("PlazaFloor", 0, 0, LIFT - 1)
    for name in ("HillWest", "HillEast", "HillBack"):
        put(name, 0, 0)
    x, y, z = giants.TORTOISE_AT
    put("Tortoise", x, z, y, 1)
    for index, name in enumerate(("GateMeadow", "GateSwamp", "GateCanyon")):
        put(name, 0, -63 - 400 * index)
    for index, name in enumerate(("StallFood", "StallPotions", "StallEggs", "StallStraw")):
        put(name, -172 + index * 20, -56, turn=0)
    # The stalls stand against the wall of the plaza, sacks fill what is left at their sides and what is for
    # sale leans on them: a player who got behind any of it was stuck there.
    for x in (-181.5, -162, -142, -122):
        put("Sacks", x, -54.5, turn=1)
    for x, z in ((-181, -46), (-162, -46), (-142, -46), (-121, -46)):
        put("Barrel", x, z)
    put("HayBale", -108, -47)
    put("HayBale", -152, -45, turn=1)
    put("Sacks", -132, -46)
    put("Sacks", -173, -46, turn=2)
    for index in range(5):
        put("CartStand", 108 + index * 17, -46, turn=2)
    for x in (-176, -134, -92, -50, 50, 92, 134, 176):
        put("Lantern", x, -21, turn=0 if x < 0 else 2)
    for x in (-84, 84):
        put("EggNest", x, -40)
    for x, z in ((-60, -53), (60, -53), (-40, -55), (42, -55)):
        put("BerryBush", x, z)
    places += _trees(np.random.default_rng(4), 70, (-150, 138), 245)
    return places


def scene() -> tuple[list[dict], list[dict]]:
    """The places and the shots of the base, with stand-ins for what the game draws in its own way."""
    places = landmarks()
    put = _putter(places)
    for index in range(len(OWNERS)):
        put("Treadmill", (index - 3.5) * 46, 15)
    for index in range(len(CARTS)):
        put(f"Cart{index}", 108 + index * 17, -46, 3)
    put("Row", 0, 0, 0.95)
    for name in ("Field", "FieldWest", "FieldEast"):
        put(name, 0, 0)
    places += _trees(np.random.default_rng(5), 34, (-330, -165), 220)
    for x, z in ((-86, -112), (88, -134), (86, -238), (-88, -206)):
        put("OakB", x, z)
    for x, z in ((-80, -152), (80, -172), (82, -300)):
        put("EggNest", x, z)
    for index, (x, z) in enumerate(((-20, -26), (26, -16), (-140, -30))):
        put(f"Player{index}", x, z)
    shots = [
        {"name": "01-corrales-y-plaza", "title": "Corrales y plaza", "eye": (70, 62, -168), "to": (-20, 4, 24), "lens": 26},
        {"name": "02-salida-hacia-meadow", "title": "Salida hacia Meadow", "eye": (0, 19, 16), "to": (6, 16, -120), "lens": 20},
        {"name": "03-mercado", "title": "Mercado", "eye": (-70, 17, -6), "to": (-150, 8, -58), "lens": 26},
        {"name": "04-exhibicion-de-carros", "title": "Exhibición de carros", "eye": (86, 17, -8), "to": (150, 7, -54), "lens": 26},
        {"name": "05-un-corral-de-cerca", "title": "Un corral", "eye": (-46, 21, -30), "to": (-68, 4, 22), "lens": 27},
    ]
    return places, shots


def closeups() -> tuple[list[dict], list[dict]]:
    """The three gates, each alone with a player under it."""
    places, shots = [], []
    for index, (name, title) in enumerate((("GateMeadow", "Meadow"), ("GateSwamp", "Swamp"), ("GateCanyon", "Canyon"))):
        shot = {"name": name, "title": title, "eye": (-60, 30, -210), "to": (0, 27, 0), "lens": 28, "size": (1280, 560)}
        for mesh, x, z in ((name, 0, 0), ("Player0", -6, -22), ("Player1", 7, -12)):
            places.append({"mesh": mesh, "at": (x, 0, z), "shot": name})
        shots.append(shot)
    return places, shots



def tints() -> dict[str, str]:
    """The colours of what the game colours, for the sheet of the pieces from near."""
    return {"PenTint": OWNERS[0]}
