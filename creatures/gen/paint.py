"""The colour of every brick: the one colour of its material."""

from __future__ import annotations

import numpy as np

from .fiche import RGB, Fiche
from .sculpt import Sculpt


def paint(fiche: Fiche, made: Sculpt) -> tuple[np.ndarray, tuple[RGB, ...]]:
    """The palette index of every brick (uint8) and the palette, with only the colours in use.

    A brick takes the material of its volume, or of the last painting volume that holds it,
    unless its own material glows. A material is one colour: there are no tones by how a brick
    is exposed, as the flat faces of the mesh take their shading from the light.
    """
    materials = {material.name: index for index, material in enumerate(fiche.materials)}
    of_volume = np.asarray([materials[volume.material] for volume in fiche.volumes], dtype=np.int16)
    own = of_volume[made.owner]
    glows = np.asarray([entry.glow for entry in fiche.materials])[own]
    # Paint recolours fur and hide; what glows keeps its own colour under it.
    material = np.where((made.paint >= 0) & ~glows, of_volume[made.paint], own)

    palette: list[RGB] = []
    color = np.zeros(made.occ.shape, dtype=np.uint8)
    for index, entry in enumerate(fiche.materials):
        bricks = made.occ & (material == index)
        if not bricks.any():
            continue
        # Two materials of one colour, as a hide that glows and one that does not, share an entry.
        if entry.main not in palette:
            palette.append(entry.main)
        color[bricks] = palette.index(entry.main)
    return color, tuple(palette)
