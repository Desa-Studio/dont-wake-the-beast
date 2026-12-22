"""From the fiche's rounded volumes to bricks on a grid.

Each volume is a signed distance in studs. The solid ones melt into each other and the cutting
ones carve: that is the field of the creature, under zero inside it. A brick stands wherever the
field at its centre is under zero.
"""

from __future__ import annotations

import math
from collections.abc import Callable
from dataclasses import dataclass
from typing import TYPE_CHECKING

import numpy as np

from .fiche import Fiche, Vec3, Volume

if TYPE_CHECKING:
    from .grid import Grid


# How long the point of a crystal is, for each stud from its axis to one of its sides.
CRYSTAL_POINT = 1.9


@dataclass(frozen=True)
class Sculpt:
    # All three have the shape (nx, ny, nz).
    occ: np.ndarray  # bool: a brick is here
    # int16: the index in `fiche.volumes` of the solid volume a brick belongs to: the last one of
    # the fiche that holds its centre, or the nearest when only the melting put a brick there.
    owner: np.ndarray
    paint: np.ndarray  # int16: the last painting volume that holds its centre, or -1
    origin: Vec3  # the point of the grid, in bricks, that is the fiche's origin
    studs_per_brick: float
    removed: int  # loose bricks taken away; always 0 over a ground, where nothing is loose


def _distance(volume: Volume, points: np.ndarray) -> np.ndarray:
    a = np.asarray(volume.a)
    radii = np.asarray(volume.radii)
    if volume.shape == "capsule":
        along = np.asarray(volume.b) - a
        from_a = points - a
        if volume.tip is not None and volume.tip != radii[0]:
            return _tapered(from_a, along, float(radii[0]), volume.tip)
        reach = np.clip(from_a @ along / float(along @ along), 0.0, 1.0)
        return np.linalg.norm(from_a - reach[:, None] * along, axis=1) - radii[0]
    if volume.shape == "crystal":
        return _crystal(points - a, np.asarray(volume.b) - a, float(radii[0]))
    if volume.shape == "box":
        rounding = min(volume.blend, float(radii.min()))
        over = np.abs(points - a) - (radii - rounding)
        outside = np.linalg.norm(np.maximum(over, 0.0), axis=1)
        return outside + np.minimum(over.max(axis=1), 0.0) - rounding
    # An ellipsoid has no exact distance; this estimate is right at the surface, which is where
    # bricks are decided.
    scaled = (points - a) / radii
    k0 = np.linalg.norm(scaled, axis=1)
    k1 = np.linalg.norm(scaled / radii, axis=1)
    return np.where(k1 > 1e-9, k0 * (k0 - 1.0) / np.maximum(k1, 1e-9), -float(radii.min()))


def _crystal(from_a: np.ndarray, along: np.ndarray, radius: float) -> np.ndarray:
    """The distance to a crystal: six flat sides, `radius` from its axis, and six more to its point.

    It is the greatest of the distances to its planes: right inside and at the surface, and short
    of it outside past an edge.
    """
    length = float(np.linalg.norm(along))
    axis = along / length
    aside = np.cross(axis, (0.0, 0.0, 1.0) if abs(axis[2]) < 0.9 else (1.0, 0.0, 0.0))
    aside /= np.linalg.norm(aside)
    other = np.cross(axis, aside)
    up = from_a @ axis
    turns = np.radians(np.arange(6) * 60.0)
    # How far a point is along the direction each side looks to; the one it is farthest along counts.
    out = (from_a @ np.outer(aside, np.cos(turns)) + from_a @ np.outer(other, np.sin(turns))).reshape(len(from_a), 6)
    out = out.max(axis=1)
    point = min(CRYSTAL_POINT * radius, length)  # how long the point is
    slant = math.hypot(point, radius)
    at_point = (out * point + (up - length) * radius) / slant
    return np.maximum(np.maximum(out - radius, at_point), -up)


def _tapered(from_a: np.ndarray, along: np.ndarray, radius: float, tip: float) -> np.ndarray:
    """The distance to a capsule of `radius` at its first end and `tip` at its second.

    It is a rounded cone: the ball of each end and the cone that touches both. A point is nearest
    to the ball of the tip, to the ball of the first end or to the side of the cone, by where it
    falls along the axis once the slope of the side is taken into account. The lengths are kept
    multiplied by the squared length of the axis until the end, which spares making it a unit.
    """
    length2 = float(along @ along)
    drop = radius - tip
    # The squared length of the side of the cone, from one ball to the other.
    side2 = length2 - drop * drop
    y = from_a @ along  # how far along the axis, times its length
    z = y - length2  # the same, from the second end
    x2 = ((from_a * length2 - np.outer(y, along)) ** 2).sum(axis=1)  # the square of how far from the axis
    y2, z2 = y * y * length2, z * z * length2
    slope = np.sign(drop) * drop * drop * x2
    at_tip = np.sqrt(x2 + z2) / length2 - tip
    at_root = np.sqrt(x2 + y2) / length2 - radius
    on_side = (np.sqrt(x2 * side2 / length2) + y * drop) / length2 - radius
    below_the_tip = np.where(np.sign(y) * side2 * y2 < slope, at_root, on_side)
    return np.where(np.sign(z) * side2 * z2 > slope, at_tip, below_the_tip)


def _melt(a: np.ndarray, b: np.ndarray, k: float) -> np.ndarray:
    """The union of two distances, rounded over `k` studs where they meet."""
    if k <= 0:
        return np.minimum(a, b)
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
    return b + (a - b) * h - k * h * (1.0 - h)


def _largest(occ: np.ndarray) -> np.ndarray:
    """The biggest group of bricks joined by faces."""
    left = occ.copy()
    best = np.zeros_like(occ)
    best_size = 0
    while left.any():
        seed = tuple(int(i) for i in np.argwhere(left)[0])
        group = np.zeros_like(occ)
        group[seed] = True
        left[seed] = False
        stack = [seed]
        size = 1
        while stack:
            at = stack.pop()
            for axis in range(3):
                for step in (-1, 1):
                    near = list(at)
                    near[axis] += step
                    spot = tuple(near)
                    if 0 <= near[axis] < occ.shape[axis] and left[spot]:
                        left[spot] = False
                        group[spot] = True
                        stack.append(spot)
                        size += 1
        if size > best_size:
            best, best_size = group, size
    return best


def _reach(volume: Volume) -> tuple[np.ndarray, float]:
    """A ball that holds the volume: its centre and its radius."""
    a = np.asarray(volume.a, dtype=np.float64)
    radius = float(max(*volume.radii, volume.tip or 0.0)) + volume.blend
    if volume.shape == "crystal":
        radius *= 2.0 / math.sqrt(3.0)  # its edges are farther from the axis than its sides
    if volume.b is None:
        return a, radius
    b = np.asarray(volume.b, dtype=np.float64)
    return (a + b) / 2.0, radius + float(np.linalg.norm(b - a)) / 2.0


def centres(made: Sculpt | Grid) -> np.ndarray:
    """The centre of every cell of a sculpt or of its grid, in studs: an array of shape (nx, ny, nz, 3)."""
    shape = made.occ.shape
    axes = [(np.arange(shape[i]) + 0.5 - made.origin[i]) * made.studs_per_brick for i in range(3)]
    return np.stack(np.meshgrid(*axes, indexing="ij"), axis=-1)


def _moves(fiche: Fiche, pose: dict[str, np.ndarray] | None) -> list[np.ndarray]:
    """The 4 x 4 matrix, in studs, that moves each volume of the fiche: the one of its bone."""
    pose = pose or {}
    return [np.asarray(pose.get(volume.bone, np.eye(4)), dtype=np.float64) for volume in fiche.volumes]


def _shape(
    fiche: Fiche, points: np.ndarray, moves: list[np.ndarray]
) -> tuple[np.ndarray, list[tuple[int, np.ndarray]], Callable[[int], np.ndarray]]:
    """The field of the creature at `points`, and what the bricks need to know besides it.

    Gives the field, the distance to each solid volume as (index in `fiche.volumes`, distances),
    and a function that gives the distance to any one volume by its index. `sculpt` takes all
    three from here and not from `field`, which would have it measure every solid volume twice.
    """
    homogeneous = np.concatenate([points, np.ones((len(points), 1))], axis=1)

    def distance(index: int) -> np.ndarray:
        # The points go to where the volume was written, which is the same as moving the volume.
        local = (homogeneous @ np.linalg.inv(moves[index]).T)[:, :3]
        return _distance(fiche.volumes[index], local)

    total = None
    solid: list[tuple[int, np.ndarray]] = []
    for index, volume in enumerate(fiche.volumes):
        if volume.cut or volume.paint:
            continue
        d = distance(index)
        solid.append((index, d))
        total = d if total is None else _melt(total, d, volume.blend)
    if total is None:
        raise ValueError(f"{fiche.id} has no solid volume")
    if any(volume.lift > 0.0 for volume in fiche.volumes):
        # A plate lifts the skin of what does not glow, as it is without any plate: two that
        # overlap do not pile up. Its own shape says where it ends.
        glows = {material.name for material in fiche.materials if material.glow}
        skin = None
        for index, d in solid:
            volume = fiche.volumes[index]
            if volume.material not in glows:
                skin = d if skin is None else _melt(skin, d, volume.blend)
        for index, volume in enumerate(fiche.volumes):
            if volume.lift > 0.0 and skin is not None:
                total = np.minimum(total, np.maximum(skin - volume.lift, distance(index)))
    for index, volume in enumerate(fiche.volumes):
        if volume.cut:
            total = np.maximum(total, -distance(index))
    return total, solid, distance


def field(fiche: Fiche, points: np.ndarray, pose: dict[str, np.ndarray] | None = None) -> np.ndarray:
    """How far each of `points`, an array (n, 3) in studs, is from the surface of the creature.

    Under zero inside it and over zero outside: its surface is where the field is zero. Paint
    volumes do not count, as they add nothing, unless they lift the skin. `pose` moves each bone's volumes as in `sculpt`.
    """
    points = np.asarray(points, dtype=np.float64)
    return _shape(fiche, points, _moves(fiche, pose))[0]


def sculpt(
    fiche: Fiche, pose: dict[str, np.ndarray] | None = None, coarse: int = 1, ground: str | None = None
) -> Sculpt:
    """The bricks of a creature.

    `pose` moves each bone's volumes by a 4 x 4 matrix in studs before the bricks are decided; it
    may also scale them. `coarse` multiplies the side of a brick: 2 gives the far level.

    `ground` names the volume that cuts and is the ground the creature lies on. It does not count
    for the box of the grid, which then starts at y = 0: its lowest layer is the bricks that touch
    the ground. And nothing loose is taken away: a hoof whose leg is under the ground still lies
    there.
    """
    side = fiche.studs_per_brick * coarse
    moves = _moves(fiche, pose)
    if ground is not None and all(volume.name != ground for volume in fiche.volumes):
        raise ValueError(f"{fiche.id} has no volume {ground} to be its ground")

    low, high = np.full(3, np.inf), np.full(3, -np.inf)
    for volume, move in zip(fiche.volumes, moves):
        if volume.name == ground:
            continue
        centre, radius = _reach(volume)
        centre = (move @ np.append(centre, 1.0))[:3]
        # A move that scales the volume stretches its ball by at most the greatest of its scales.
        radius *= float(np.linalg.norm(move[:3, :3], ord=2))
        low, high = np.minimum(low, centre - radius), np.maximum(high, centre + radius)
    # Symmetric about x = 0, with a free brick on every side.
    half = math.ceil(max(abs(low[0]), abs(high[0])) / side) + 1
    first = [-half, math.floor(low[1] / side) - 1, math.floor(low[2] / side) - 1]
    top = math.ceil(high[1] / side) + 1
    if ground is not None:
        # Under the ground there is nothing: the grid starts on it, and has a layer at the least.
        first[1], top = 0, max(top, 1)
    shape = (2 * half, top - first[1], math.ceil(high[2] / side) + 1 - first[2])
    origin = (float(-first[0]), float(-first[1]), float(-first[2]))

    blank = Sculpt(np.zeros(shape, dtype=bool), None, None, origin, side, 0)
    points = centres(blank).reshape(-1, 3)
    # The field that `field` gives, with its parts: who owns each brick comes from them.
    total, solid, distance = _shape(fiche, points, moves)

    occ = (total < 0).reshape(shape)
    kept = _largest(occ) if occ.any() and ground is None else occ
    removed = int(occ.sum() - kept.sum())

    nearest = np.argmin(np.stack([d for _, d in solid]), axis=0)
    owner = np.asarray([index for index, _ in solid], dtype=np.int16)[nearest]
    for index, d in solid:
        owner[d < 0] = index
    paint = np.full(len(points), -1, dtype=np.int16)
    for index, volume in enumerate(fiche.volumes):
        if volume.paint:
            paint[distance(index) < 0] = index

    return Sculpt(
        occ=kept,
        owner=owner.reshape(shape),
        paint=paint.reshape(shape),
        origin=origin,
        studs_per_brick=side,
        removed=removed,
    )
