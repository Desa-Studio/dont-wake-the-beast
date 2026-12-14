"""The colour of every brick: its material's tone, by how the brick is exposed."""

from __future__ import annotations

import numpy as np

from .fiche import RGB, Fiche
from .sculpt import Sculpt


def paint(fiche: Fiche, made: Sculpt) -> tuple[np.ndarray, tuple[RGB, ...]]:
    """The palette index of every brick (uint8) and the palette, with only the colours in use.

    A brick takes the material of its volume, or of the last painting volume that holds it,
    unless its own material glows. With
    nothing above it shows the material's light, with something above and nothing below its
    shade, and its main colour otherwise. A glowing material has one colour.
    """
    materials = {material.name: index for index, material in enumerate(fiche.materials)}
    of_volume = np.asarray([materials[volume.material] for volume in fiche.volumes], dtype=np.int16)
    own = of_volume[made.owner]
    glows = np.asarray([entry.glow for entry in fiche.materials])[own]
    # Paint recolours fur and hide; what glows keeps its own colour under it.
    material = np.where((made.paint >= 0) & ~glows, of_volume[made.paint], own)

    occ = made.occ
    above = np.zeros_like(occ)
    above[:, :-1, :] = occ[:, 1:, :]
    below = np.zeros_like(occ)
    below[:, 1:, :] = occ[:, :-1, :]
    # 0 light, 1 main, 2 shade.
    tone = np.where(~above, 0, np.where(~below, 2, 1))

    palette: list[RGB] = []
    color = np.zeros(occ.shape, dtype=np.uint8)
    for index, entry in enumerate(fiche.materials):
        for which, rgb in enumerate((entry.light, entry.main, entry.shade)):
            bricks = occ & (material == index) & (tone == which)
            if not bricks.any():
                continue
            if rgb not in palette:
                palette.append(rgb)
            color[bricks] = palette.index(rgb)
    return color, tuple(palette)
