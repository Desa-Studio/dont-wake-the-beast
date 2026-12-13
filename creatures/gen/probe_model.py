"""The test model of the first milestone: a blocky four-legged body, built by hand."""

from __future__ import annotations

import numpy as np

from .grid import Grid

BONES = ("Body", "Head", "LegFL", "LegFR", "LegBL", "LegBR")
PALETTE = ((104, 124, 84), (70, 84, 62), (236, 196, 92))
HIDE, DARK, NOSE = 0, 1, 2


def make() -> Grid:
    shape = (6, 7, 12)
    occ = np.zeros(shape, dtype=bool)
    color = np.zeros(shape, dtype=np.uint8)
    bone = np.zeros(shape, dtype=np.uint8)

    def box(x, y, z, tint, name):
        occ[x[0] : x[1], y[0] : y[1], z[0] : z[1]] = True
        color[x[0] : x[1], y[0] : y[1], z[0] : z[1]] = tint
        bone[x[0] : x[1], y[0] : y[1], z[0] : z[1]] = BONES.index(name)

    box((0, 6), (3, 7), (4, 12), HIDE, "Body")
    box((1, 5), (3, 7), (0, 4), HIDE, "Head")
    box((2, 4), (4, 5), (0, 1), NOSE, "Head")
    # The creature faces -z, so its left is -x.
    box((0, 2), (0, 3), (4, 6), DARK, "LegFL")
    box((4, 6), (0, 3), (4, 6), DARK, "LegFR")
    box((0, 2), (0, 3), (10, 12), DARK, "LegBL")
    box((4, 6), (0, 3), (10, 12), DARK, "LegBR")

    return Grid(
        occ=occ,
        color=color,
        bone=bone,
        palette=PALETTE,
        bones=BONES,
        studs_per_brick=0.5,
        origin=(3.0, 3.5, 6.0),
    )
