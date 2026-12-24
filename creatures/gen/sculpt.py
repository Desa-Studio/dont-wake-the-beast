"""From the fiche's rounded volumes to bricks on a grid.

Each volume is a signed distance in studs. The solid ones melt into each other and the cutting
ones carve: that is the field of the creature, under zero inside it. A brick stands wherever the
field at its centre is under zero.
"""

from __future__ import annotations

import math
from dataclasses import dataclass
from typing import TYPE_CHECKING

import numpy as np

from .fiche import Fiche, Vec3, Volume

if TYPE_CHECKING:
    from .grid import Grid


# How long the point of a crystal is, for each stud from its axis to one of its sides.
CRYSTAL_POINT = 1.9
# What is left of that at its end, as a share: sharper, the end would be cells joined to nothing.
CRYSTAL_END = 0.33

# How many points are measured at once: their numbers stay near the processor, and a big creature of
# many volumes does not fill the memory.
AT_ONCE = 1 << 16
# How many the field is measured at together: points near each other, which most volumes of a big
# creature are far from as a whole.
RUN = 4096


@dataclass(frozen=True)
class Sculpt:
    # All three have the shape (nx, ny, nz).
    occ: np.ndarray  # bool: a brick is here
    # int16: the index in `fiche.volumes` of the solid volume a brick belongs to, for the cells that
    # hold one: the last one of the fiche that holds its centre, or the nearest when only the
    # melting put a brick there.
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
    """The distance to a crystal: six flat sides, `radius` from its axis, and six more to its end.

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
    drop = radius * (1.0 - CRYSTAL_END)
    at_point = ((out - radius) * point + (up - length + point) * drop) / math.hypot(point, drop)
    return np.maximum(np.maximum(out - radius, at_point), np.maximum(-up, up - length))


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
    # The square of how far from the axis. There are shorter ways to it, and they round otherwise: a
    # cell where two capsules share an end is as near to both, and the last digit says whose it is.
    # The approved creatures were sculpted with this one.
    x2 = ((from_a * length2 - np.outer(y, along)) ** 2).sum(axis=1)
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


class _Shape:
    """The volumes of a fiche in a pose, to measure points against."""

    def __init__(self, fiche: Fiche, moves: list[np.ndarray]):
        self.volumes = fiche.volumes
        self.moves = moves
        self.solid = [index for index, volume in enumerate(fiche.volumes) if not volume.cut and not volume.paint]
        if not self.solid:
            raise ValueError(f"{fiche.id} has no solid volume")
        self._still = [np.array_equal(move, np.eye(4)) for move in moves]
        # What a plate lifts the skin of: all but what glows.
        glows = {material.name for material in fiche.materials if material.glow}
        self._dull = [volume.material not in glows for volume in fiche.volumes]
        self._lifts = any(volume.lift > 0.0 for volume in fiche.volumes)
        self._back = [np.linalg.inv(move).T for move in moves]
        centres, self._scale, self._radius, self._slope = zip(*(_bound(*each) for each in zip(fiche.volumes, moves)))
        self._centre = np.asarray(centres)

    def distance(self, index: int, points: np.ndarray) -> np.ndarray:
        """How far each point is from one volume."""
        if len(points) == 1:
            # One row alone is multiplied another way, that rounds otherwise: it goes with a copy of itself.
            return self.distance(index, np.repeat(points, 2, axis=0))[:1]
        if not self._still[index]:
            # The points go to where the volume was written, which is the same as moving the volume.
            homogeneous = np.concatenate([points, np.ones((len(points), 1))], axis=1)
            points = (homogeneous @ self._back[index])[:, :3]
        return _distance(self.volumes[index], points)

    def _joined(self, before: np.ndarray | None, index: int, points: np.ndarray) -> np.ndarray:
        """The field `before` with one more solid volume, measured only where it may count."""
        volume = self.volumes[index]
        if before is None:
            return self.distance(index, points)
        if volume.shape != "capsule":
            return _melt(before, self.distance(index, points), volume.blend)
        # A capsule is no nearer than the ball that holds it, and one farther than its blend from
        # what is there already changes nothing. A move that scales it stretches that distance.
        away = points - self._centre[index]
        apart = np.sqrt((away * away).sum(axis=1)) / self._scale[index] - self._radius[index]
        # Twice the blend, where once would do: melting in what is not seen rounds the last digit all
        # the same, and the approved creatures were made with these.
        near = np.flatnonzero(apart - volume.blend < before + volume.blend)
        if len(near):
            before = before.copy()
            before[near] = _melt(before[near], self.distance(index, points[near]), volume.blend)
        return before

    def field(self, points: np.ndarray) -> np.ndarray:
        """The field of the creature at some points."""
        total = skin = None
        least = self._least(points)
        for index in self.solid:
            if self._counts(total, index, least[index]):
                total = self._joined(total, index, points)
            if self._lifts and self._dull[index] and self._counts(skin, index, least[index]):
                skin = self._joined(skin, index, points)
        if skin is not None:
            # A plate lifts the skin as it is without any plate: two that overlap do not pile up.
            # Its own shape says where it ends.
            for index, volume in enumerate(self.volumes):
                if volume.lift > 0.0:
                    total = np.minimum(total, np.maximum(skin - volume.lift, self.distance(index, points)))
        for index, volume in enumerate(self.volumes):
            if volume.cut and -least[index] > total.min():
                total = np.maximum(total, -self.distance(index, points))
        return total

    def _counts(self, before: np.ndarray | None, index: int, least: float) -> bool:
        """Whether joining one more solid volume, that measures `least` or more, may change a digit.

        One farther than its blend from what is there already is not seen, but melting it in rounds
        the last digit of all the same, and with one digit Blender reduces a mesh otherwise. So only
        what `_joined` leaves out as well is left out, and what does not melt.
        """
        volume = self.volumes[index]
        if before is None or (volume.shape != "capsule" and volume.blend > 0.0):
            return True
        return least < before.max() + 2.0 * volume.blend + 1e-9

    def _least(self, points: np.ndarray) -> list[float]:
        """For each volume, the least it may measure at any point of the box of these."""
        beyond = np.maximum(np.maximum(points.min(axis=0) - self._centre, self._centre - points.max(axis=0)), 0.0)
        return (self._slope * (np.sqrt((beyond * beyond).sum(axis=1)) / self._scale - self._radius)).tolist()

    def lifts(self, index: int, points: np.ndarray) -> bool:
        """Whether a plate raises the skin at any of some points."""
        points = points[self.distance(index, points) < 0]
        skin = None
        for other in self.solid:
            if self._dull[other]:
                skin = self._joined(skin, other, points)
        return skin is not None and bool(((skin >= 0.0) & (skin < self.volumes[index].lift)).any())

    def owners(self, points: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
        """For each point, the solid volume it belongs to and the last painting one that holds it, or -1."""
        owner = np.full(len(points), self.solid[0], dtype=np.int16)
        held = np.zeros(len(points), dtype=bool)
        nearest = np.full(len(points), np.inf)
        for index in self.solid:
            d = self.distance(index, points)
            inside = d < 0
            owner[inside | (~held & (d < nearest))] = index
            held |= inside
            nearest = np.minimum(nearest, d)
        paint = np.full(len(points), -1, dtype=np.int16)
        for index, volume in enumerate(self.volumes):
            if volume.paint:
                paint[self.distance(index, points) < 0] = index
        return owner, paint


def _bound(volume: Volume, move: np.ndarray) -> tuple[np.ndarray, float, float, float]:
    """What says how far a volume is at the least: its centre, the scale of its move, a radius and a slope.

    At a point that is `away` studs from the centre, over the scale, the volume measures no less than
    slope * (away - radius).
    """
    a, radii = np.asarray(volume.a, dtype=np.float64), np.asarray(volume.radii, dtype=np.float64)
    radius, slope = float(radii[0]), 1.0
    if volume.b is not None:
        b = np.asarray(volume.b, dtype=np.float64)
        a, radius = (a + b) / 2.0, max(radius, volume.tip or 0.0) + float(np.linalg.norm(b - a)) / 2.0
    elif volume.shape == "box":
        radius = float(np.linalg.norm(radii))
    else:
        # The estimate of an ellipsoid may fall short of the distance: as k0 / k1 is at least its
        # least half size, it is at least that times k0 - 1, and k0 is at least away / the greatest.
        radius, slope = float(radii.max()), float(radii.min() / radii.max())
    if volume.shape == "crystal":
        slope = 0.0  # past its edges it measures less than the distance: it is never left out
    centre = (move @ np.append(a, 1.0))[:3]
    return centre, float(np.linalg.norm(move[:3, :3], ord=2)), radius, slope


def _runs(points: np.ndarray) -> list[np.ndarray]:
    """The indices of the points in runs of about RUN that are near each other: along a curve that
    goes through a cube of cells before it goes on to the next one."""
    if len(points) <= RUN:
        return [np.arange(len(points))]
    low = points.min(axis=0)
    side = max(float((points.max(axis=0) - low).max()), 1e-9) / 127.0
    cells = ((points - low) / side).astype(np.int64)
    curve = np.zeros(len(points), dtype=np.int64)
    for bit in range(7):
        for axis in range(3):
            curve |= ((cells[:, axis] >> bit) & 1) << (3 * bit + axis)
    return np.array_split(np.argsort(curve, kind="stable"), math.ceil(len(points) / RUN))


def _field(shape: _Shape, points: np.ndarray) -> np.ndarray:
    """The field at any number of points, in their order."""
    found = np.empty(len(points))
    for run in _runs(points):
        if len(run):
            found[run] = shape.field(points[run])
    return found


def _parts(points: np.ndarray) -> list[np.ndarray]:
    """The points in runs of at most AT_ONCE: every volume is measured on one before the next."""
    return np.array_split(points, max(1, math.ceil(len(points) / AT_ONCE)))


def field(fiche: Fiche, points: np.ndarray, pose: dict[str, np.ndarray] | None = None) -> np.ndarray:
    """How far each of `points`, an array (n, 3) in studs, is from the surface of the creature.

    Under zero inside it and over zero outside: its surface is where the field is zero. Paint
    volumes do not count, as they add nothing, unless they lift the skin. `pose` moves each bone's
    volumes as in `sculpt`.
    """
    points = np.asarray(points, dtype=np.float64)
    return _field(_Shape(fiche, _moves(fiche, pose)), points)


def idle_plates(fiche: Fiche) -> list[str]:
    """The names of the plates that raise nothing: they miss the skin, or are whole under it."""
    shape, side, found = _Shape(fiche, _moves(fiche, None)), fiche.studs_per_brick, []
    for index, volume in enumerate(fiche.volumes):
        if volume.lift <= 0.0:
            continue
        # The centres of the cells round the plate.
        centre, radius = _reach(volume)
        low, high = np.floor((centre - radius) / side), np.ceil((centre + radius) / side)
        axes = [(np.arange(first, last) + 0.5) * side for first, last in zip(low, high)]
        points = np.stack(np.meshgrid(*axes, indexing="ij"), axis=-1).reshape(-1, 3)
        if not any(shape.lifts(index, part) for part in _parts(points)):
            found.append(volume.name)
    return found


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
        if volume.name == ground or volume.lift > 0.0:
            continue
        centre, radius = _reach(volume)
        centre = (move @ np.append(centre, 1.0))[:3]
        # A move that scales the volume stretches its ball by at most the greatest of its scales.
        radius *= float(np.linalg.norm(move[:3, :3], ord=2))
        low, high = np.minimum(low, centre - radius), np.maximum(high, centre + radius)
    # A plate adds nothing past the skin it lifts, however far its shape reaches.
    lifted = max(volume.lift for volume in fiche.volumes)
    low, high = low - lifted, high + lifted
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
    measured = _Shape(fiche, moves)
    full = _field(measured, points) < 0

    occ = full.reshape(shape)
    kept = _largest(occ) if occ.any() and ground is None else occ
    removed = int(occ.sum() - kept.sum())

    # Only a cell that is there has an owner and a paint.
    owner = np.full(len(points), measured.solid[0], dtype=np.int16)
    paint = np.full(len(points), -1, dtype=np.int16)
    if full.any():
        found = [measured.owners(part) for part in _parts(points[full])]
        owner[full] = np.concatenate([each for each, _ in found])
        paint[full] = np.concatenate([each for _, each in found])

    return Sculpt(
        occ=kept,
        owner=owner.reshape(shape),
        paint=paint.reshape(shape),
        origin=origin,
        studs_per_brick=side,
        removed=removed,
    )
