"""The obstacles of Frost and Volcano: the rocks of Canyon and the mud of Swamp in tones of their own, which
no ornament of those stages repeats."""

from __future__ import annotations

from functools import partial

from ..piece import Piece
from . import canyon, swamp

SIZES = (6, 8, 9, 10, 12)
# Slate under a cap of snow, and basalt with a line of ember.
FROST = ("#566685", "#e6f0fb", "#434f6b", "#8496b8")
VOLCANO = ("#40353f", "#8f7c8a", "#2a222c", "#ff8b3d")
ASH = ("#4c3b40", "#5f4a4e", "#96604c", "#d98a5a")

PIECES = (
    *(Piece(f"FrostRock{wide}", "small", "base", partial(canyon.rock, wide, FROST)) for wide in SIZES),
    *(Piece(f"VolcanoRock{wide}", "small", "base", partial(canyon.rock, wide, VOLCANO)) for wide in SIZES),
    Piece("AshPool", "small", "field", partial(swamp.mud, ASH), buried=-0.5, room=15),
)
