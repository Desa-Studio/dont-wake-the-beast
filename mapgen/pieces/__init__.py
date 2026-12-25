"""Every piece of the map, by set. A set is what the user approves and what is uploaded together."""

from __future__ import annotations

from ..piece import Piece
from . import canyon, frost, gates, giants, hazards, land, meadow, nature, pen, plaza, plots, swamp, volcano

SETS: dict[str, tuple[Piece, ...]] = {
    "base": (*pen.PIECES, *plaza.PIECES, *nature.PIECES, *land.PIECES, *giants.PIECES, *gates.PIECES),
    "meadow": meadow.PIECES,
    "swamp": swamp.PIECES,
    "canyon": canyon.PIECES,
    "frost": frost.PIECES,
    "volcano": volcano.PIECES,
    "hazards": hazards.PIECES,
    "plots": plots.PIECES,
}


def named(name: str) -> Piece:
    for pieces in SETS.values():
        for piece in pieces:
            if piece.name == name:
                return piece
    raise KeyError(f"there is no piece called {name}")
