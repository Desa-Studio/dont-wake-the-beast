"""What each mutation does to any creature: its palette, the tones of its facets and what it grows.

A fiche only says that its creature has a mutation, where on its body the feature of that mutation
grows, and the colours of the recipe that do not suit it (`[mutation.<Name>]`). The rest is here, so
that the next creature gets its three mutations with a few lines.

- Golden: a gilded animal. Old gold with the facets of beaten metal and dark bronze where it was
  dark, under raised plates of a paler gold. It is metal and gives off no light: the gold that glows
  is the one of the Legendary creatures. What glows is what glows in the base.
- Crystal: the animal turned to ice-blue mineral, its facets of several tones, with clusters of six
  sided crystals growing out of it.
- Shadow: an almost black animal, a little lighter where it looks up, trailing tongues of smoke, with
  one cold light: what glows in the base and the eyes, in violet.

This module knows nothing of the fiche: it takes and gives plain values, written as in its TOML.
"""

from __future__ import annotations

import math
from dataclasses import dataclass

import numpy as np

RGB = tuple[int, int, int]


@dataclass(frozen=True)
class Recipe:
    # The colour a material of the base turns into, by how light it was: (lightness, colour), the
    # darkest first, and in between a blend of the two nearest.
    ramp: tuple[tuple[float, RGB], ...]
    # The tones of the facets of a material, the darkest first: how far each is from its colour, to
    # `deep` when it is under zero and to `pale` when it is over.
    steps: tuple[float, ...]
    deep: RGB
    pale: RGB
    # What tells the tone of a facet, from 0, only how much it looks up, to 1, only which way round
    # it looks: a metal and a crystal flash from facet to facet, and smoke does not.
    shimmer: float
    # The colour of all that glows; None keeps the one of the base.
    glow: RGB | None
    # How bright the game draws the glow pieces of the base, when it is not as in the base.
    glow_level: float | None
    # The key of what it grows in a fiche, and the material and the colour of that.
    grows: str
    material: str
    color: RGB


RECIPES: dict[str, Recipe] = {
    "Golden": Recipe(
        ramp=((0.10, (88, 58, 20)), (0.24, (132, 92, 28)), (0.36, (182, 132, 36)), (0.80, (244, 226, 172))),
        steps=(-0.5, -0.18, 0.06, 0.5),
        deep=(84, 54, 8),
        pale=(255, 244, 196),
        shimmer=0.6,
        glow=None,
        glow_level=None,
        grows="plate",
        material="gilt",
        color=(232, 188, 86),
    ),
    "Crystal": Recipe(
        ramp=((0.10, (54, 96, 128)), (0.24, (92, 146, 172)), (0.42, (146, 196, 210)), (0.80, (224, 242, 246))),
        steps=(-0.34, -0.12, 0.12, 0.45),
        deep=(30, 60, 110),
        pale=(236, 252, 255),
        shimmer=0.75,
        glow=(62, 164, 196),
        glow_level=None,
        grows="cluster",
        material="shard",
        color=(66, 166, 214),
    ),
    "Shadow": Recipe(
        ramp=((0.10, (13, 13, 19)), (0.42, (30, 30, 42)), (0.80, (74, 74, 98))),
        steps=(-0.45, -0.1, 0.16, 0.34),
        deep=(5, 5, 9),
        pale=(96, 98, 142),
        shimmer=0.25,
        glow=(132, 92, 255),
        glow_level=0.7,
        grows="wisp",
        material="smoke",
        color=(66, 60, 96),
    ),
}  # fmt: skip

# A cluster of crystals: for each one, how far it leans from the middle one in degrees, on which
# side of it, and how long, how thick and how far from the middle it stands, as shares of the size.
_CRYSTALS = (
    (0.0, 0.0, 1.0, 0.19, 0.0),
    (24.0, 20.0, 0.72, 0.15, 0.2),
    (31.0, 145.0, 0.6, 0.14, 0.22),
    (38.0, 255.0, 0.48, 0.12, 0.24),
)
# How much of a crystal is under the skin it grows from, as a share of the size.
_ROOT = 0.22
# A wisp of smoke: tongues that start on the skin and wave as they thin out. For each one, how far
# from the middle it starts and on which side, and how long it is, as in a cluster.
_TONGUES = ((0.0, 0.0, 1.5), (0.34, 80.0, 0.8), (0.34, 250.0, 1.1))
# Along a tongue: how far each stretch goes, how thick it ends, and how many degrees it leans to the
# back of the creature from the way it grows. It swells, falls back and turns up again at the end.
_STRETCHES = ((0.3, 0.19, 0.0), (0.24, 0.17, 58.0), (0.24, 0.1, 50.0), (0.3, 0.03, -14.0))
_TONGUE = 0.14  # how thick a tongue starts
# How thin smoke may be, in cells of the grid: thinner, its tip is a cell joined to nothing.
_THINNEST = 0.85
_THINNEST_STUDS = 0.03


def lightness(color: RGB) -> float:
    """How light a colour looks, from 0 to 1."""
    return (0.299 * color[0] + 0.587 * color[1] + 0.114 * color[2]) / 255.0


def _mix(a: RGB, b: RGB, share: float) -> RGB:
    red, green, blue = (round(x + (y - x) * share) for x, y in zip(a, b))
    return (red, green, blue)


def turned(name: str, color: RGB, glow: bool) -> RGB:
    """The colour a material of the base has in the mutation `name`."""
    recipe = RECIPES[name]
    if glow:
        return recipe.glow or color
    light, ramp = lightness(color), recipe.ramp
    if light <= ramp[0][0]:
        return ramp[0][1]
    for (low, dark), (high, pale) in zip(ramp, ramp[1:]):
        if light <= high:
            return _mix(dark, pale, (light - low) / (high - low))
    return ramp[-1][1]


def tones(name: str, color: RGB) -> tuple[RGB, ...]:
    """The tones the facets of a material of this colour take in the mutation `name`."""
    recipe = RECIPES[name]
    return tuple(_mix(color, recipe.deep if step < 0 else recipe.pale, abs(step)) for step in recipe.steps)


def _frame(toward: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """Two directions square to `toward` and to each other: the sides something grows to."""
    aside = np.cross(toward, (0.0, 0.0, 1.0) if abs(toward[2]) < 0.9 else (0.0, 1.0, 0.0))
    aside /= np.linalg.norm(aside)
    return aside, np.cross(toward, aside)


def _capsule(name: str, a: np.ndarray, b: np.ndarray, radius: float, tip: float) -> dict:
    return {"name": name, "shape": "capsule", "a": a.tolist(), "b": b.tolist(), "radii": [radius] * 3, "tip": tip}


def _cluster(name: str, at: np.ndarray, toward: np.ndarray, size: float, cell: float) -> list[dict]:
    one, other = _frame(toward)
    found = []
    for index, (lean, side, long, thick, off) in enumerate(_CRYSTALS):
        out = math.cos(math.radians(side)) * one + math.sin(math.radians(side)) * other
        along = math.cos(math.radians(lean)) * toward + math.sin(math.radians(lean)) * out
        foot = at + off * size * out
        found.append({"name": f"{name}_{index}", "shape": "crystal", "radii": [thick * size] * 3,
                      "a": (foot - _ROOT * size * along).tolist(), "b": (foot + long * size * along).tolist()})  # fmt: skip
    return found


def _wisp(name: str, at: np.ndarray, toward: np.ndarray, size: float, cell: float) -> list[dict]:
    thinnest = max(_THINNEST * cell, _THINNEST_STUDS)
    one, other = _frame(toward)
    # It falls to the back of the creature, which is where a thing that moves leaves its smoke. What
    # grows straight back, as at a heel, turns up.
    behind = np.array([0.0, 0.0, 1.0]) if abs(toward[2]) < 0.9 else np.array([0.0, 1.0, 0.0])
    behind -= (behind @ toward) * toward
    behind /= np.linalg.norm(behind)
    found = []
    for index, (off, side, long) in enumerate(_TONGUES):
        out = math.cos(math.radians(side)) * one + math.sin(math.radians(side)) * other
        foot = at + off * size * out - 0.12 * size * toward
        thick = _TONGUE * size * (0.5 + 0.4 * long)
        for part, (share, thins, lean) in enumerate(_STRETCHES):
            along = math.cos(math.radians(lean)) * toward + math.sin(math.radians(lean)) * behind + 0.2 * out
            end = foot + share * long * size * along / np.linalg.norm(along)
            tip = max(thins * size * (0.5 + 0.4 * long), min(thinnest, thick))
            found.append(_capsule(f"{name}_{index}_{part}", foot, end, thick, tip))
            foot, thick = end, tip
    return found


def grown(name: str, label: str, at, toward, size: float, cell: float) -> list[dict]:
    """The volumes, as a fiche writes them, that a mutation grows at a place of the skin.

    `toward` is the way they grow, and `cell` the side of a cell of the creature's grid. They still
    lack their bone, their joint and their material.
    """
    way = np.asarray(toward, dtype=np.float64)
    build = {"cluster": _cluster, "wisp": _wisp}[RECIPES[name].grows]
    return build(label, np.asarray(at, dtype=np.float64), way / np.linalg.norm(way), size, cell)
