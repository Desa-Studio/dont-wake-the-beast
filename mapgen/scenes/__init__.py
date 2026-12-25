"""Every zone put together: where its pieces stand, and the pictures of it.

Each module has `landmarks()`, the places the game reads; `scene()`, those with some stand-ins and the
shots of the sheet; `STAND_INS`, the pieces that only the sheet has; and `HAZE`. It may have `LIGHT`,
`closeups()` for more pictures, `tints()` and `BY_GAME`, the pieces that the game lays where its seed says.
"""

from __future__ import annotations

from . import base, canyon, frost, hazards, meadow, plots, swamp, volcano

SCENES = {
    "base": base,
    "meadow": meadow,
    "swamp": swamp,
    "canyon": canyon,
    "frost": frost,
    "volcano": volcano,
    "hazards": hazards,
    "plots": plots,
}
