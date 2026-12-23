"""What a piece of the map is: how it is modelled, where it may stand and what of it is solid."""

from __future__ import annotations

from dataclasses import dataclass
from typing import Callable, Literal

from .voxels import Grid

Kind = Literal["small", "medium", "giant"]
Place = Literal["field", "margin", "slope", "base", "center"]

# Triangles each kind may have, what glows included (decision D26).
CEILINGS: dict[Kind, int] = {"small": 1_500, "medium": 4_000, "giant": 20_000}


@dataclass(frozen=True)
class Box:
    """A solid, from the middle of the piece on the ground. Characters walk round it."""

    center: tuple[float, float, float]
    size: tuple[float, float, float]


@dataclass(frozen=True)
class Piece:
    name: str
    kind: Kind
    place: Place
    build: Callable[[], Grid]
    solids: tuple[Box, ...] = ()
    passage: Box | None = None  # the way through a piece that stands over the path
    buried: float | None = 0.0  # the height whose undersides nobody sees
    tint: bool = False  # white, for the game to colour
    quiet: bool = False  # a skull or what stands over the path: no beast sleeps close to it
    room: float = 0.0  # how far round its middle a piece of the field keeps off holes, rocks and beasts
