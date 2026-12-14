"""From the fiche's rounded volumes to bricks on a grid.

Each volume is a signed distance in studs. The solid ones melt into each other, the cutting ones
carve, and a brick stands wherever the distance at its centre is under zero.
"""

from __future__ import annotations

import math
from dataclasses import dataclass

import numpy as np

from .fiche import Fiche, Vec3, Volume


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
    removed: int  # loose bricks taken away


def _distance(volume: Volume, points: np.ndarray) -> np.ndarray:
    a = np.asarray(volume.a)
    radii = np.asarray(volume.radii)
    if volume.shape == "capsule":
        along = np.asarray(volume.b) - a
        from_a = points - a
        reach = np.clip(from_a @ along / float(along @ along), 0.0, 1.0)
        return np.linalg.norm(from_a - reach[:, None] * along, axis=1) - radii[0]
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
    radius = float(max(volume.radii)) + volume.blend
    if volume.b is None:
        return a, radius
    b = np.asarray(volume.b, dtype=np.float64)
    return (a + b) / 2.0, radius + float(np.linalg.norm(b - a)) / 2.0


def centres(made: Sculpt) -> np.ndarray:
    """The centre of every cell of the grid, in studs: an array of shape (nx, ny, nz, 3)."""
    shape = made.occ.shape
    axes = [(np.arange(shape[i]) + 0.5 - made.origin[i]) * made.studs_per_brick for i in range(3)]
    return np.stack(np.meshgrid(*axes, indexing="ij"), axis=-1)


def sculpt(fiche: Fiche, pose: dict[str, np.ndarray] | None = None, coarse: int = 1) -> Sculpt:
    """The bricks of a creature.

    `pose` moves each bone's volumes by a 4 x 4 matrix in studs before the bricks are decided.
    `coarse` multiplies the side of a brick: 2 gives the far level.
    """
    pose = pose or {}
    side = fiche.studs_per_brick * coarse
    moves = [np.asarray(pose.get(volume.bone, np.eye(4)), dtype=np.float64) for volume in fiche.volumes]

    low, high = np.full(3, np.inf), np.full(3, -np.inf)
    for volume, move in zip(fiche.volumes, moves):
        centre, radius = _reach(volume)
        centre = (move @ np.append(centre, 1.0))[:3]
        low, high = np.minimum(low, centre - radius), np.maximum(high, centre + radius)
    # Symmetric about x = 0, with a free brick on every side.
    half = math.ceil(max(abs(low[0]), abs(high[0])) / side) + 1
    first = [-half, math.floor(low[1] / side) - 1, math.floor(low[2] / side) - 1]
    shape = (2 * half, math.ceil(high[1] / side) + 1 - first[1], math.ceil(high[2] / side) + 1 - first[2])
    origin = (float(-first[0]), float(-first[1]), float(-first[2]))

    blank = Sculpt(np.zeros(shape, dtype=bool), None, None, origin, side, 0)
    points = centres(blank).reshape(-1, 3)
    homogeneous = np.concatenate([points, np.ones((len(points), 1))], axis=1)

    def distance(index: int) -> np.ndarray:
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
    for index, volume in enumerate(fiche.volumes):
        if volume.cut:
            total = np.maximum(total, -distance(index))

    occ = (total < 0).reshape(shape)
    kept = _largest(occ) if occ.any() else occ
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
