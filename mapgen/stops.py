"""What keeps the camera from going behind the first terraces of the slope: boxes round them, never drawn.

The camera of Roblox only comes closer for what is opaque and solid, and the meshes of the map are only seen.
`py -m mapgen.stops` writes them for the game, from the same heights as the slope (`pieces/land.py`).
"""

from __future__ import annotations

import numpy as np

from .cli import MODULES
from .pieces import land

FILE = MODULES.parent / "CameraStops.luau"
# How far back they go: past the first terrace of the slope. Seen from a pen, what lies beyond is behind them.
FAR = 78
# The side of the squares the slope is measured in, how much their heights may differ in one box, and how much
# higher than the grass a box is, all in studs: as high as it, the camera looks at the player through its edge.
CELL, SLACK, OVER = 4, 1, 0.5

HEAD = """--!strict
-- CameraStops: what keeps the camera from going behind a piece of the map, by piece: boxes round it, that
-- LandmarkView does not draw. The camera of Roblox only comes closer for what is opaque and solid, and the
-- pieces are only seen. Written by `py -m mapgen.stops`: do not edit it.
local MapPiece = require(script.Parent.Parent.Types.MapPiece)

local function stop(center: Vector3, size: Vector3): MapPiece.Solid
	return table.freeze({ Center = center, Size = size })
end

local HillBack: { MapPiece.Solid } = {
"""
TAIL = """}
table.freeze(HillBack)

local CameraStops: { [string]: { MapPiece.Solid } } = { HillBack = HillBack }
table.freeze(CameraStops)

return CameraStops
"""


def heights() -> np.ndarray:
    """The highest of the slope behind the pens in each square of CELL studs: across, then back."""
    x = np.arange(-land.BASE_HALF + 0.5, land.BASE_HALF)[:, None]
    z = np.arange(land.BACK + 0.5, FAR)[None, :]
    high = land.height(x, z).astype(int)
    return high.reshape(len(high) // CELL, CELL, -1, CELL).max(axis=(1, 3))


def boxes(high: np.ndarray) -> list[tuple[int, int, int, int, int]]:
    """Rectangles (across, back, width, depth) of squares of about one height, each as high as its highest."""
    free, found = np.ones_like(high, bool), []

    def fits(i: int, j: int, w: int, d: int) -> bool:
        part = high[i : i + w, j : j + d]
        return part.shape == (w, d) and free[i : i + w, j : j + d].all() and part.max() - part.min() <= SLACK

    for j, i in np.argwhere(free.T):
        if not free[i, j]:
            continue
        tried = []
        for wide_first in (True, False):
            size = [1, 1]
            for axis in (0, 1) if wide_first else (1, 0):
                while fits(i, j, size[0] + (axis == 0), size[1] + (axis == 1)):
                    size[axis] += 1
            tried.append(size)
        w, d = max(tried, key=lambda s: s[0] * s[1])
        free[i : i + w, j : j + d] = False
        found.append((int(i), int(j), w, d, int(high[i : i + w, j : j + d].max())))
    return found


def text() -> str:
    lines = []
    for i, j, w, d, h in boxes(heights()):
        x, z, up = (i + w / 2) * CELL - land.BASE_HALF, (j + d / 2) * CELL + land.BACK, h + OVER
        lines.append(f"\tstop(Vector3.new({x:g}, {up / 2:g}, {z:g}), Vector3.new({w * CELL}, {up:g}, {d * CELL})),")
    return HEAD + "\n".join(lines) + "\n" + TAIL


if __name__ == "__main__":
    FILE.write_text(text(), encoding="utf-8", newline="\n")
    print(FILE)
