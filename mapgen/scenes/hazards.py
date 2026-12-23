"""The obstacles of Frost and Volcano in a row, on the ground of their stage: the game lays them all."""

from __future__ import annotations

from ..pieces import hazards
from ..pieces.volcano import ASH
from ..piece import Piece
from ..voxels import Grid
from .common import player

HAZE = ("#bfe3fb", 170, 560, 0.55)
BY_GAME = tuple(piece.name for piece in hazards.PIECES)


def _floor(color: str):
    def build() -> Grid:
        grid = Grid((-45, -1, -16), (45, 0, 16))
        grid.put(grid.Y < 0, color)
        return grid

    return build


STAND_INS = (
    Piece("SnowGround", "giant", "base", _floor("#e9f1fb")),
    Piece("AshGround", "giant", "base", _floor(ASH)),
    Piece("Player", "small", "base", player("#e04848")),
)


def landmarks() -> list[dict]:
    return []


def scene() -> tuple[list[dict], list[dict]]:
    places = [{"mesh": "SnowGround", "at": (0, 0, 0)}, {"mesh": "AshGround", "at": (0, 0, -32)}]
    for index, wide in enumerate(hazards.SIZES):
        x = -34 + index * 16
        places.append({"mesh": f"FrostRock{wide}", "at": (x, 0, 2)})
        places.append({"mesh": f"VolcanoRock{wide}", "at": (x, 0, -24)})
    places.append({"mesh": "AshPool", "at": (12, 0.1, -40)})
    places.append({"mesh": "Player", "at": (40, 0, 4)})
    shots = [{"name": "19-obstaculos", "title": "Obstáculos de Frost y Volcano", "eye": (0, 34, 52), "to": (0, 0, -16), "lens": 30}]
    return places, shots
