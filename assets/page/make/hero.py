"""Who plays in the pictures: the R15 body of Roblox, dressed by us. Clothes, hair and faces are all modelled or drawn
here. Everything is a mesh in numpy, so that a look can be checked with `preview` before it takes a turn of Blender.

Axes of the game: x right, y up, the front at -z. `R` is the right hand of the player, at x > 0."""

from __future__ import annotations

import hashlib
import math
import os
from collections import defaultdict
from functools import lru_cache
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

import kit

# Each piece of the R15 body: what it hangs from, where its joint is in that piece, where in its own, and its size, as in
# content/avatar/characterR15.rbxm of Roblox Studio. Only the right side: the left mirrors it.
RIG = (
    ("Chest", "Hips", (0, 0.2, 0), (0, -0.8, 0), (2, 1.6, 1)),
    ("ArmR", "Chest", (1, 0.563, 0), (-0.5, 0.394, 0), (1, 1.169, 1)),
    ("ElbowR", "ArmR", (0, -0.334, 0), (0, 0.259, 0), (1, 1.052, 1)),
    ("HandR", "ElbowR", (0, -0.501, 0), (0, 0.125, 0), (1, 0.3, 1)),
    ("LegR", "Hips", (0.5, -0.2, 0), (0, 0.421, 0), (1, 1.217, 1)),
    ("KneeR", "LegR", (0, -0.401, 0), (0, 0.379, 0), (1, 1.193, 1)),
    ("FootR", "KneeR", (0, -0.547, 0), (0, 0.102, 0), (1, 0.3, 1)),
)
SIDES = (("L", -1), ("R", 1))


def turned(turn) -> np.ndarray:
    a, b, c = (math.radians(v) for v in turn)
    x = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])
    y = np.array([[math.cos(b), 0, math.sin(b)], [0, 1, 0], [-math.sin(b), 0, math.cos(b)]])
    z = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]])
    return x @ y @ z


def place(at=(0, 0, 0), turn=(0, 0, 0)) -> np.ndarray:
    made = np.eye(4)
    made[:3, :3], made[:3, 3] = turned(turn), at
    return made


def skeleton(pose: dict) -> dict[str, np.ndarray]:
    """Where the middle of each piece is, in a pose: degrees by joint, a positive x swings a limb to the front."""
    made = {"Hips": place((0, 2.2, 0), pose.get("Hips", (0, 0, 0)))}
    for name, of, there, own, _ in RIG:
        for side, hand in SIDES if name.endswith("R") else (("", 1),):
            label = name[:-1] + side if side else name
            parent = of[:-1] + side if of.endswith("R") else of
            flip = np.array((hand, 1, 1))
            made[label] = made[parent] @ place(flip * there, pose.get(label, (0, 0, 0))) @ place(-flip * np.array(own))
    made["Head"] = made["Chest"] @ place((0, 0.8, 0), pose.get("Head", (0, 0, 0))) @ place((0, 0.5, 0))
    return made


# --- shapes: points and triangles, closed -----------------------------------------------------------


def grid(rows: int, columns: int, start=0, wrap=False) -> list:
    made, last = [], columns if wrap else columns - 1
    for i in range(rows - 1):
        for j in range(last):
            a, b = start + i * columns + j, start + i * columns + (j + 1) % columns
            made += [(a, b, a + columns), (b, b + columns, a + columns)]
    return made


def box(size, r=0.1, n=3):
    """A box with round edges."""
    half = np.array(size, float) / 2
    r = min(r, half.min() * 0.98)
    points = []
    for up in (1, -1):
        for i in range(n + 1):
            theta = (i if up > 0 else n - i) / n * math.pi / 2
            for quadrant in range(4):
                sx, sz = ((1, 1), (-1, 1), (-1, -1), (1, -1))[quadrant]
                for j in range(n + 1):
                    phi = (quadrant + j / n) * math.pi / 2
                    ball = np.array((math.sin(theta) * math.cos(phi), up * math.cos(theta), math.sin(theta) * math.sin(phi)))
                    points.append(np.array((sx, up, sz)) * (half - r) + r * ball)
    ring, rows = 4 * (n + 1), 2 * (n + 1)
    faces, end = grid(rows, ring, wrap=True), (rows - 1) * ring
    for j in range(1, ring - 1):
        faces += [(0, j + 1, j), (end, end + j, end + j + 1)]
    return np.array(points), np.array(faces)


def ball(size, n=20):
    half = np.array((size,) * 3 if np.isscalar(size) else size, float) / 2
    points, faces = lathe([(math.sin(k / n * math.pi), math.cos(k / n * math.pi)) for k in range(n + 1)], 2 * n)
    return points * half, faces


def lathe(profile, n=36):
    """What a line (radius, height) makes when it turns round y; it closes itself at both ends."""
    rows = [(0, profile[0][1]), *profile, (0, profile[-1][1])]
    turn = np.arange(n) / n * 2 * math.pi
    points = np.concatenate([np.c_[r * np.cos(turn), np.full(n, y), r * np.sin(turn)] for r, y in rows])
    return points, np.array(grid(len(rows), n, wrap=True))


def curve(path, steps=6) -> np.ndarray:
    """A soft line through some points."""
    p = np.array(path, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    made = []
    for k in range(1, len(p) - 2):
        for t in np.arange(steps) / steps:
            a, b, c, d = p[k - 1 : k + 3]
            made.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t**2 + (3 * b - a - 3 * c + d) * t**3))
    return np.array([*made, p[-2]])


def sweep(path, radii, flat=1.0, out=(0, 0, -1), n=14, steps=6, closed=False):
    """A tube along a line. `flat` squeezes it towards `out`, as a lock of hair is."""
    if closed:
        line, wide = np.array(path, float), np.full(len(path), float(radii))
    else:
        both = curve([(*p, r) for p, r in zip(path, np.broadcast_to(radii, len(path)))], steps)
        line, wide = both[:, :3], np.maximum(both[:, 3], 0.004)
    ahead = np.roll(line, -1, 0) - np.roll(line, 1, 0) if closed else np.gradient(line, axis=0)
    ahead /= np.linalg.norm(ahead, axis=1)[:, None]
    turn, points = np.arange(n) / n * 2 * math.pi, []
    for p, r, t in zip(line, wide, ahead):
        o = np.array(out, float)
        o = o - t * (o @ t)
        o = o / np.linalg.norm(o) if np.linalg.norm(o) > 1e-3 else np.cross(t, (1, 0, 0.01))
        side = np.cross(t, o)
        points.append(p + r * (np.cos(turn)[:, None] * side + flat * np.sin(turn)[:, None] * o))
    if closed:
        points.append(points[0])
        return np.concatenate(points), np.array(grid(len(points), n, wrap=True))
    points = [np.repeat(line[:1], n, 0), *points, np.repeat(line[-1:], n, 0)]
    return np.concatenate(points), np.array(grid(len(points), n, wrap=True))


def ring(radius, thick, squeeze=(1, 1), n=40):
    """A ring round y; `squeeze` is what it measures along x and z."""
    turn = np.arange(n) / n * 2 * math.pi
    return sweep(np.c_[radius * squeeze[0] * np.cos(turn), 0 * turn, radius * squeeze[1] * np.sin(turn)], thick, out=(0, 1, 0), closed=True)


def star(size, depth=0.07, points=5, inner=0.5):
    """A star that looks to the front."""
    k = np.arange(2 * points)
    r = np.where(k % 2, inner, 1.0) * size / 2
    flat = np.c_[r * np.sin(k * math.pi / points), r * np.cos(k * math.pi / points)]
    front, back = np.c_[flat, np.full(len(k), -depth / 2)], np.c_[flat, np.full(len(k), depth / 2)]
    n, faces = len(k), []
    for j in range(n):
        a, b = j, (j + 1) % n
        faces += [(2 * n, a, b), (2 * n + 1, n + b, n + a), (a, n + a, b), (b, n + a, n + b)]
    return np.vstack([front, back, (0, 0, -depth / 2), (0, 0, depth / 2)]), np.array(faces)


def head_like(way: np.ndarray, half) -> np.ndarray:
    """The point of a shell of the shape of the head, a short column with round edges, that lies that way."""
    p = 3.2
    long = (np.hypot(way[..., 0], way[..., 2]) ** p + np.abs(way[..., 1]) ** p) ** (1 / p)
    return way / long[..., None] * np.array(half)


def shell(half, look, wide, tall, thick=0.09, n=48, rows=16):
    """What wraps the head and leaves a hole that looks along `look`, `wide` by `tall` degrees to each side."""
    ahead = np.array(look, float) / np.linalg.norm(look)
    side = np.cross((0, 1, 0), ahead)
    side /= np.linalg.norm(side)
    up = np.cross(ahead, side)
    layers = []
    for size in (np.array(half, float), np.array(half, float) - thick):
        for k in range(rows + 1):
            row = []
            for phi in np.arange(n) / n * 2 * math.pi:
                edge = 1 / math.hypot(math.cos(phi) / wide, math.sin(phi) / tall)
                theta = math.radians(edge + (180 - edge) * k / rows)
                row.append(math.cos(theta) * ahead + math.sin(theta) * (math.cos(phi) * side + math.sin(phi) * up))
            layers.append(head_like(np.array(row), size))
    points = np.concatenate(layers)
    faces, inside = grid(rows + 1, n, wrap=True), (rows + 1) * n
    faces += [(b, a, c) for a, b, c in grid(rows + 1, n, inside, wrap=True)]
    for j in range(n):
        a, b = j, (j + 1) % n
        faces += [(b, a, inside + a), (b, inside + a, inside + b)]
    return points, np.array(faces)


def rim(half, look, wide, tall, thick, n=48):
    """The edge of a `shell`."""
    ahead = np.array(look, float) / np.linalg.norm(look)
    side = np.cross((0, 1, 0), ahead)
    side /= np.linalg.norm(side)
    up, line = np.cross(ahead, side), []
    for phi in np.arange(n) / n * 2 * math.pi:
        theta = math.radians(1 / math.hypot(math.cos(phi) / wide, math.sin(phi) / tall))
        line.append(math.cos(theta) * ahead + math.sin(theta) * (math.cos(phi) * side + math.sin(phi) * up))
    return sweep(head_like(np.array(line), half), thick, out=tuple(ahead), closed=True)


# --- a look ----------------------------------------------------------------------------------------


def rgb(color: str) -> np.ndarray:
    return np.array([int(color[i : i + 2], 16) for i in (1, 3, 5)], float)


class Look:
    """The body with its clothes: meshes that hang from its pieces."""

    def __init__(self, skin: str, eyes: str, brows: str, mask: str | None = None) -> None:
        self.skin, self.face = skin, {"iris": eyes, "brows": brows, "mask": mask}
        self.parts: list[tuple[str, np.ndarray, np.ndarray, str, bool]] = []

    def add(self, piece: str, shape, color: str, at=(0, 0, 0), turn=(0, 0, 0), glow=False) -> None:
        points, faces = shape
        self.parts.append((piece, points @ turned(turn).T + np.array(at), faces, color, glow))

    def pair(self, piece: str, shape, color: str, at=(0, 0, 0), turn=(0, 0, 0)) -> None:
        """The same on both sides: `at` and `turn` are those of the right one."""
        self.add(piece + "R", shape, color, at, turn)
        self.add(piece + "L", shape, color, (-at[0], at[1], at[2]), (turn[0], -turn[1], -turn[2]))

    def body(self, top: str, sleeve: str, forearm: str, hips: str, thigh: str, shin: str, foot: str | None) -> None:
        """The pieces themselves. Two that overlap never share a face: each is a little thinner than the one above."""
        self.add("Hips", box((2, 0.4, 1), 0.06), hips)
        colors = {"Chest": top, "Arm": sleeve, "Elbow": forearm, "Hand": self.skin, "Leg": thigh, "Knee": shin, "Foot": foot}
        for name, _, _, _, (x, y, z) in RIG:
            kind = name.removesuffix("R")
            thin = {"Elbow": 0.985, "Knee": 0.985, "Hand": 0.9, "Foot": 0.96}.get(kind, 1)
            if colors[kind]:
                shape = box((x * thin, y, z * thin), 0.09)
                self.pair(kind, shape, colors[kind]) if name.endswith("R") else self.add(name, shape, colors[kind])

    def cuffs(self, color: str, piece="Elbow", y=-0.4, tall=0.2, out=0.08) -> None:
        self.pair(piece, box((1 + out, tall, 1 + out), 0.07), color, (0, y, 0))

    def bands(self, piece: str, heights, tall: float, color: str, wide=1.0) -> None:
        for y in heights:
            self.add(piece, box((wide + 0.035, tall, 1.035), 0.04), color, (0, y, 0))

    def shoes(self, color: str, sole: str, toe: str | None = None) -> None:
        self.pair("Foot", box((1.06, 0.42, 1.36), 0.16), color, (0, 0.03, -0.16))
        self.pair("Foot", box((1.12, 0.15, 1.44), 0.06), sole, (0, -0.13, -0.16))
        if toe:
            self.pair("Foot", box((1.09, 0.24, 0.4), 0.1), toe, (0, -0.02, -0.67))

    def fringe(self, color: str, locks, high=0.62) -> None:
        """Locks over the forehead: where each starts and ends across, how low it gets and how thick it is."""
        for start, end, low, thick in locks:
            path = [(start * 0.5, high + 0.05, -0.1), (start, high + 0.06, -0.52), ((start + end) / 2, (high + low) / 2 + 0.08, -0.7), (end, low, -0.7)]
            if high < 0.5:  # under a hat only their ends show
                path = [(x, y, -math.sqrt(r * r - x * x)) for x, y, r in (
                    (start * 0.85, high + 0.08, 0.46), (start, high, 0.57), ((start + end) / 2, (high + low) / 2, 0.68), (end, low, 0.68))]  # fmt: skip
            self.add("Head", sweep(path, [thick * 0.7, thick, thick * 0.85, 0.02], flat=0.5), color)

    def hair(self, color: str, locks, half=(0.71, 0.73, 0.71), hole=(68, 62), high=0.62) -> None:
        self.add("Head", shell(half, (0, -0.32, -1), *hole, thick=0.1), color)
        self.fringe(color, locks, high)
        for hand in (-1, 1):
            path = [(hand * 0.62, 0.4, -0.3), (hand * 0.7, 0.1, -0.4), (hand * 0.67, -0.24, -0.42)]
            self.add("Head", sweep(path, [0.16, 0.15, 0.02], flat=0.5, out=(hand, 0, 0)), color)


def pajamas() -> Look:
    navy, cream, gold = "#4a5fd6", "#fff3d6", "#ffd23e"
    look = Look("#f6c79b", "#3f7d4f", "#6b3a1e")
    look.body(navy, navy, navy, navy, navy, navy, None)
    look.cuffs(cream), look.cuffs(cream, "Knee", -0.46, 0.2)
    look.add("Chest", box((0.2, 1.5, 0.06), 0.02), cream, (0, 0, -0.51))
    for y in (0.35, -0.05, -0.45):
        look.add("Chest", ball((0.15, 0.15, 0.08)), gold, (0, y, -0.55))
    for hand in (-1, 1):
        look.add("Chest", box((0.62, 0.26, 0.14), 0.06), cream, (hand * 0.33, 0.68, -0.5), (0, 0, hand * 26))
    for x, y, size, spin in ((-0.62, 0.22, 0.42, 10), (0.6, -0.34, 0.4, -14), (-0.55, -0.48, 0.3, 24), (0.62, 0.3, 0.3, 8)):
        look.add("Chest", star(size), gold, (x, y, -0.51), (0, 0, spin)), look.add("Chest", star(size), gold, (-x, y, 0.51), (0, 0, spin))
    for piece, spots in (("Arm", ((0.1, 0.2, 0.42), (-0.2, -0.22, 0.28))), ("Elbow", ((0.12, -0.05, 0.36),)),
                         ("Leg", ((-0.15, 0.2, 0.4), (0.22, -0.3, 0.3))), ("Knee", ((0.05, 0.0, 0.42),))):  # fmt: skip
        for x, y, size in spots:
            look.pair(piece, star(size), gold, (x, y, -0.5), (0, 0, 14)), look.pair(piece, star(size), gold, (-x, y, 0.5), (0, 0, 14))
            look.pair(piece, star(size), gold, (0.5, y - 0.12, x), (0, -90, 10))
    # Bunny slippers, so as to make no noise.
    look.pair("Foot", box((1.14, 0.56, 1.46), 0.27), "#ffffff", (0, 0.08, -0.18))
    look.pair("Foot", box((1.1, 0.12, 1.42), 0.05), "#f5a3b8", (0, -0.16, -0.18))
    for hand in (-1, 1):
        ear = [(hand * 0.26, 0.22, -0.56), (hand * 0.36, 0.6, -0.63), (hand * 0.52, 0.88, -0.63), (hand * 0.68, 1.0, -0.6)]
        look.pair("Foot", sweep(ear, [0.13, 0.19, 0.17, 0.05], flat=0.5), "#ffffff")
        look.pair("Foot", sweep([(x, y, z - 0.07) for x, y, z in ear[:3]], [0.04, 0.11, 0.06], flat=0.5), "#ff9db8")
        look.pair("Foot", ball((0.15, 0.2, 0.1)), "#2b2230", (hand * 0.26, 0.16, -0.89))
        look.pair("Foot", ball((0.2, 0.12, 0.08)), "#ffb3c6", (hand * 0.4, 0.02, -0.86))
    look.pair("Foot", ball((0.16, 0.12, 0.12)), "#ff6f96", (0, 0.06, -0.92))
    look.hair("#8a4b25", [(-0.44, -0.58, 0.3, 0.15), (-0.18, -0.3, 0.4, 0.15), (0.12, 0.02, 0.39, 0.16), (0.42, 0.56, 0.32, 0.15)], half=(0.7, 0.66, 0.7), hole=(68, 72), high=0.49)
    path = [(0, 0.42, 0.02), (0, 0.76, 0.04), (0.06, 1.1, 0.06), (0.42, 1.42, 0.04), (0.9, 1.3, -0.04), (1.16, 0.86, -0.12), (1.2, 0.45, -0.16)]
    look.add("Head", sweep(path, [0.72, 0.68, 0.52, 0.36, 0.25, 0.17, 0.12], n=28, out=(0, 0, -1)), navy)
    look.add("Head", sweep(loop(0.72, 0.55), 0.17, out=(0, 1, 0), closed=True), cream, (0, 0, 0.02))
    look.add("Head", ball(0.46), gold, (1.21, 0.26, -0.17))
    for at, turn, size in (((-0.24, 0.86, -0.63), (-14, 18, 8), 0.34), ((0.3, 0.98, -0.52), (-28, -22, -12), 0.28), ((0.62, 1.36, -0.32), (-10, -10, 20), 0.24)):
        look.add("Head", star(size, 0.08), gold, at, turn)
    return look


def loop(radius, y, n=40):
    turn = np.arange(n) / n * 2 * math.pi
    return np.c_[radius * np.cos(turn), np.full(n, y), radius * np.sin(turn)]


def explorer() -> Look:
    khaki, olive, brown, red = "#e8c078", "#6f7d3a", "#7a4a28", "#e2452f"
    look = Look("#c98a5a", "#7a4a1e", "#2b1a14")
    look.body(khaki, khaki, look.skin, olive, olive, look.skin, None)
    look.cuffs("#c99a50", "Arm", -0.47, 0.22, 0.12), look.cuffs("#56622c", "Leg", -0.5, 0.2, 0.12)
    look.cuffs(red, "Knee", -0.28, 0.16, 0.1)
    look.shoes(brown, "#3a2418", "#5e371c")
    look.pair("Knee", box((1.08, 0.3, 1.08), 0.1), brown, (0, -0.47, 0))
    look.add("Hips", box((2.08, 0.24, 1.08), 0.06), brown, (0, 0.14, 0))
    look.add("Hips", box((0.4, 0.3, 0.1), 0.05), "#ffcf3f", (0, 0.14, -0.55))
    for hand in (-1, 1):
        look.add("Chest", box((0.24, 1.66, 1.1), 0.06), brown, (hand * 0.66, 0, 0.01))
        look.add("Chest", box((0.52, 0.42, 0.1), 0.05), "#d3a559", (hand * 0.3, -0.12, -0.52))
    look.add("Chest", sweep(loop(0.62, 0.62), 0.17, out=(0, 1, 0), closed=True), red)
    look.add("Chest", sweep([(0, 0.6, -0.66), (0, 0.3, -0.66), (0.04, -0.02, -0.6)], [0.3, 0.24, 0.03], flat=0.35), red)
    # The pack, with a bed roll on top: this one means to stay the night.
    look.add("Chest", box((1.9, 1.7, 0.9), 0.24), "#3f8f6b", (0, 0.1, 0.96))
    look.add("Chest", box((1.3, 0.7, 0.3), 0.12), "#2f7354", (0, -0.25, 1.46))
    roll = lathe([(0.3, -1.25), (0.4, -1.2), (0.4, 1.2), (0.3, 1.25)], 28)
    look.add("Chest", roll, "#ff9a3c", (0, 1.22, 0.92), (0, 0, 90))
    for x in (-0.6, 0.6):
        look.add("Chest", lathe([(0.43, -0.08), (0.43, 0.08)], 28), brown, (x, 1.22, 0.92), (0, 0, 90))
    dark = "#2b1a14"
    look.hair(dark, [(-0.46, -0.58, 0.28, 0.15), (-0.2, -0.34, 0.38, 0.17), (0.08, 0.0, 0.4, 0.17), (0.34, 0.38, 0.36, 0.17)], half=(0.73, 0.78, 0.74))
    for x, z, lean in ((-0.4, 0.1, -20), (0, 0.0, 4), (0.4, 0.12, 24), (-0.18, 0.42, -8), (0.24, 0.42, 14)):
        look.add("Head", ball((0.58, 0.5, 0.58), 10), dark, (x, 0.66, z), (0, 0, lean))
    look.add("Head", sweep(loop(0.775, 0.56), 0.09, out=(0, 1, 0), closed=True), "#f2f2f2")
    look.add("Head", lathe([(0.25, -0.12), (0.3, 0.02), (0.3, 0.14), (0.24, 0.18)], 28), "#3a3f4a", (0, 0.62, -0.83), (-90, 0, 0))
    look.add("Head", lathe([(0.23, 0), (0.2, 0.05), (0.1, 0.08)], 28), "#fff2a0", (0, 0.62, -1.0), (-90, 0, 0), glow=True)
    return look


def hoodie() -> Look:
    red, deep, denim, white, cyan = "#ff4d4d", "#c92f3a", "#33508c", "#fbfbff", "#2fd6e8"
    look = Look("#fbd3ae", "#2f7fd0", "#c98a1c")
    look.body(red, red, red, denim, denim, denim, None)
    look.cuffs(deep), look.cuffs("#27407a", "Knee", -0.46, 0.16)
    look.shoes(white, cyan, cyan)
    look.add("Hips", box((2.08, 0.26, 1.08), 0.08), deep, (0, 0.2, 0))
    look.add("Chest", box((1.3, 0.56, 0.16), 0.08), deep, (0, -0.42, -0.5))
    # The hood, down, and its strings.
    line = [(0.72 * math.cos(t), 0.64 + 0.18 * math.sin(t), 0.12 + (0.86 if math.sin(t) > 0 else 0.68) * math.sin(t)) for t in np.arange(40) / 40 * 2 * math.pi]
    look.add("Chest", sweep(line, 0.2, out=(0, 1, 0), closed=True), red)
    look.add("Chest", ball((1.5, 0.95, 0.7)), red, (0, 0.55, 0.72))
    for hand in (-1, 1):
        look.add("Chest", sweep([(hand * 0.24, 0.52, -0.66), (hand * 0.27, 0.26, -0.6), (hand * 0.25, 0.0, -0.56)], 0.05), white)
    # Three Z on the back and one in front: who wears it knows how this game goes.
    for x, y, size in ((-0.6, 0.12, 0.42),):
        for dy, spin, long in ((0.5, 0, 1), (0, -45, 1.15), (-0.5, 0, 1)):
            look.add("Chest", box((size * long, size * 0.24, 0.06), 0.02), white, (x, y + dy * size, -0.52), (0, 0, spin))
    blond = "#ffc23a"
    look.hair(blond, [(-0.42, -0.62, 0.2, 0.18), (-0.16, -0.32, 0.36, 0.2), (0.12, 0.02, 0.38, 0.22), (0.42, 0.6, 0.2, 0.18)], half=(0.73, 0.8, 0.74))
    for at, tip in (((-0.3, 0.62, -0.1), (-0.75, 1.02, -0.3)), ((0, 0.7, -0.1), (-0.2, 1.24, -0.32)), ((0.3, 0.64, 0), (0.42, 1.16, -0.2)), ((0.1, 0.6, 0.4), (0.3, 1.06, 0.62)), ((-0.3, 0.6, 0.4), (-0.5, 1.0, 0.6))):
        middle = (np.array(at) + tip) / 2 + (0, 0.08, 0)
        look.add("Head", sweep([at, middle, tip], [0.34, 0.24, 0.02]), blond)
    arc = [(0.86 * math.cos(t), 0.02 + 0.98 * math.sin(t), 0.06) for t in np.linspace(0, math.pi, 9)]
    look.add("Head", sweep(arc, 0.1, flat=1.5), "#2b2f45")
    for hand in (-1, 1):
        look.add("Head", lathe([(0.3, -0.16), (0.42, -0.1), (0.42, 0.06), (0.32, 0.16)], 30), cyan, (hand * 0.84, -0.02, 0.06), (0, 0, -90 * hand))
        look.add("Head", lathe([(0.2, 0), (0.17, 0.05)], 30), white, (hand * 1.0, -0.02, 0.06), (0, 0, -90 * hand))
    return look


def burglar() -> Look:
    ink, white, violet = "#26263a", "#f6f4ee", "#8a4dff"
    look = Look("#ffd0b0", "#5a3a8a", "#2a1c1c", mask="#26263a")
    look.body(white, white, white, ink, ink, white, None)
    look.bands("Chest", (0.56, 0.19, -0.18, -0.55), 0.19, ink, 2.0)
    for hand in "LR":
        look.bands(f"Arm{hand}", (0.38, 0.02), 0.18, ink), look.bands(f"Elbow{hand}", (0.02, -0.33), 0.18, ink)
        look.bands(f"Knee{hand}", (0.12, -0.2, -0.5), 0.17, violet)
    look.cuffs("#1b1b2c", "Leg", -0.52, 0.2, 0.1)
    # In socks: shoes make noise.
    look.pair("Foot", box((1.04, 0.42, 1.3), 0.2), white, (0, 0.04, -0.14))
    look.pair("Foot", box((1.07, 0.4, 0.46), 0.19), violet, (0, 0.03, -0.6))
    look.add("Hips", box((2.06, 0.2, 1.06), 0.06), "#3b3b55", (0, 0.14, 0))
    look.hair("#5a3320", [(-0.42, -0.54, 0.24, 0.16), (0.42, 0.54, 0.24, 0.16)], half=(0.69, 0.66, 0.69), high=0.46)
    look.add("Head", lathe([(0.71, 0.36), (0.73, 0.5), (0.68, 0.7), (0.5, 0.9), (0.26, 0.99), (0.05, 1.01)], 40), ink)
    look.add("Head", lathe([(0.74, 0.39), (0.78, 0.44), (0.78, 0.6), (0.74, 0.65)], 40), violet)
    look.add("Head", ball(0.3), violet, (0, 1.08, 0))
    for hand in (-1, 1):  # the ends of the mask
        look.add("Head", sweep([(hand * 0.06, 0.08, 0.72), (hand * 0.22, -0.08, 0.98), (hand * 0.34, -0.32, 1.04)], [0.12, 0.16, 0.05], flat=0.4), ink)
    # The sack, over the left shoulder.
    look.add("Chest", ball((1.7, 1.8, 1.5)), "#d6a566", (-0.72, 0.5, 1.12))
    look.add("Chest", sweep([(-0.72, 1.2, 1.1), (-0.76, 1.5, 0.9), (-0.8, 1.75, 0.82)], [0.36, 0.17, 0.32]), "#c4924f")
    look.add("Chest", sweep(loop(0.2, 0, 20), 0.07, out=(0, 1, 0), closed=True), "#8a5a2c", (-0.76, 1.48, 0.92), (24, 0, 0))
    look.add("Chest", box((0.5, 0.46, 0.08), 0.03), violet, (-1.42, 0.7, 0.72), (0, 58, 12))
    return look


def rancher() -> Look:
    teal, leather, jean, red, straw = "#22b3a6", "#9a5a2c", "#3d5fa8", "#e8433a", "#f0c06a"
    look = Look("#eeb283", "#2f6fb0", "#b5532a")
    look.body(teal, teal, teal, jean, jean, jean, None)
    look.cuffs("#178a80")
    look.bands("Chest", (0.3, -0.3), 0.07, "#8ff0e2", 2.0)
    for hand in "LR":
        look.bands(f"Arm{hand}", (0.1,), 0.07, "#8ff0e2"), look.bands(f"Elbow{hand}", (0.0,), 0.07, "#8ff0e2")
    for hand in (-1, 1):
        look.add("Chest", box((0.56, 1.62, 1.12), 0.1), leather, (hand * 0.75, -0.02, 0.0))
        look.add("Chest", box((0.09, 1.5, 0.05), 0.02), straw, (hand * 0.5, -0.02, -0.56))
    look.add("Chest", star(0.44, 0.1), "#ffd23e", (-0.75, 0.3, -0.58))
    look.add("Chest", sweep(loop(0.62, 0.62), 0.17, out=(0, 1, 0), closed=True), red)
    look.add("Chest", sweep([(0, 0.6, -0.68), (0, 0.3, -0.68), (0, -0.06, -0.62)], [0.42, 0.3, 0.03], flat=0.3), red)
    look.add("Hips", box((2.08, 0.24, 1.08), 0.06), "#5e3417", (0, 0.14, 0))
    look.add("Hips", ball((0.56, 0.42, 0.2)), "#ffd23e", (0, 0.14, -0.55))
    look.pair("Knee", box((1.1, 0.62, 1.1), 0.12), leather, (0, -0.32, 0))
    look.cuffs("#c77b3e", "Knee", -0.05, 0.12, 0.16)
    look.shoes(leather, "#4a2912", "#7d4520")
    look.hair("#c8622b", [(-0.4, -0.54, 0.24, 0.18), (-0.12, -0.26, 0.34, 0.18), (0.18, 0.14, 0.32, 0.18), (0.42, 0.54, 0.24, 0.18)], half=(0.7, 0.66, 0.7), high=0.46)
    hat, faces = lathe([(0.72, 0.36), (1.34, 0.4), (1.4, 0.44), (1.34, 0.48), (0.74, 0.5), (0.72, 0.6), (0.68, 1.0), (0.56, 1.18), (0.3, 1.2), (0.1, 1.12)], 48)
    far = np.maximum(np.hypot(hat[:, 0], hat[:, 2]) - 0.74, 0)
    hat[:, 1] += 0.08 + far * (0.5 * hat[:, 0] ** 2 - 0.12 * hat[:, 2] ** 2)  # up at its sides, down before the eyes
    look.add("Head", (hat, faces), straw)
    look.add("Head", lathe([(0.75, 0.58), (0.77, 0.62), (0.76, 0.78), (0.72, 0.82)], 48), red)
    for k in range(4):  # the rope, coiled on the left hand
        look.add("HandL", ring(0.5 + 0.03 * k, 0.065, (1, 1.2)), "#f3dda6", (0.12 * k - 0.18, -0.52, 0.0), (0, 0, 90))
    return look


def beast_suit() -> Look:
    """Ours: who wants to steal a beast goes as one of them, in a suit that is also a pajama."""
    fur, cream, dark, horn = "#ff8a2e", "#fff0cf", "#6a3420", "#fff6e0"
    look = Look("#f6c79b", "#7a4a1e", "#4a2a1a")
    look.body(fur, fur, fur, fur, fur, fur, None)
    look.cuffs(dark, tall=0.16), look.cuffs(dark, "Knee", -0.46, 0.16)
    look.add("Chest", box((1.34, 1.52, 0.14), 0.06), cream, (0, -0.02, -0.5))
    for y in (0.3, -0.1, -0.5):
        look.add("Chest", ball((0.17, 0.17, 0.1)), dark, (0, y, -0.6))
    for hand in (-1, 1):
        for y, long in ((0.4, 0.34), (0.05, 0.44), (-0.3, 0.34)):
            look.add("Chest", sweep([(hand * 1.02, y, 0.4), (hand * 1.02, y - 0.04, 0.4 - long), (hand * 1.02, y, 0.4 - 1.7 * long)], [0.09, 0.08, 0.01], flat=0.3, out=(1, 0, 0)), dark)
    look.pair("Foot", box((1.16, 0.56, 1.46), 0.26), fur, (0, 0.08, -0.18))
    for x in (-0.34, 0, 0.34):
        look.pair("Foot", sweep([(x, 0.02, -0.78), (x, 0.02, -0.95), (x, -0.1, -1.06)], [0.13, 0.11, 0.02]), horn)
    look.fringe("#8a4b25", [(-0.3, -0.44, 0.3, 0.15), (-0.04, -0.12, 0.38, 0.17), (0.24, 0.3, 0.34, 0.15)], high=0.62)
    half, hole, ahead = (0.88, 0.92, 0.88), (52, 48), (0, -0.1, -1)
    look.add("Head", shell(half, ahead, *hole, thick=0.2), fur)
    look.add("Head", rim((0.87, 0.91, 0.87), ahead, *hole, thick=0.1), cream)
    for hand in (-1, 1):
        path = [(hand * 0.66, 0.6, 0.0), (hand * 1.12, 0.78, -0.02), (hand * 1.34, 1.16, -0.08), (hand * 1.2, 1.56, -0.14)]
        look.add("Head", sweep(path, [0.24, 0.21, 0.15, 0.02], n=18), horn)
        look.add("Head", ball((0.5, 0.34, 0.2)), dark, (hand * 0.98, 0.34, 0.16), (0, 0, hand * -24))
        # The eyes of the beast, shut: it sleeps, whoever is inside does not.
        look.add("Head", sweep([(hand * 0.54, 0.88, -0.56), (hand * 0.36, 0.82, -0.68), (hand * 0.18, 0.9, -0.62)], 0.05), dark)
    for z, y, size in ((-0.42, 0.98, 0.34), (-0.05, 1.06, 0.42), (0.35, 0.98, 0.38), (0.7, 0.7, 0.32)):
        look.add("Head", sweep([(0, y - 0.2, z), (0, y + 0.08, z + 0.04), (0, y + size, z + 0.16)], [0.2, 0.14, 0.02], flat=0.55, out=(1, 0, 0)), dark)
    look.add("Hips", sweep([(0, 0.1, 0.4), (0.1, 0.1, 1.0), (0.3, 0.45, 1.4), (0.45, 0.9, 1.45)], [0.22, 0.17, 0.13, 0.1]), fur)
    look.add("Hips", ball((0.5, 0.62, 0.5)), dark, (0.5, 1.12, 1.45))
    return look


CHOSEN = "pajamas"  # the user picked it on 2026-12-24 from the sheet of cast.py
LOOKS = {"pajamas": pajamas, "explorer": explorer, "hoodie": hoodie, "burglar": burglar, "rancher": rancher, "beast": beast_suit}


@lru_cache
def look_of(name: str) -> Look:
    return LOOKS[name]()


# --- the faces -------------------------------------------------------------------------------------


# In this order they go in the files of rig.py: new ones are added at the end.
MOODS = (
    "calm", "shush", "effort", "alert", "panic", "relief", "slowly", "joy",
    "crosseyed", "frozen", "frozen_aside", "squashed", "blowing", "asleep",
)  # fmt: skip


def face_of(name: str, kind: str) -> Path:
    """The face of a look, drawn by us, with one of the MOODS. Its eyes are large: it has to read at 50 pixels."""
    style, out = look_of(name).face, kit.WORK / "faces" / f"{name}-{kind}.png"
    out.parent.mkdir(parents=True, exist_ok=True)
    n, ink, white = 1024, "#22161a", "#ffffff"
    face = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    pen = ImageDraw.Draw(face)

    def oval(x, y, wide, tall, color):
        pen.ellipse((x - wide, y - tall, x + wide, y + tall), color)

    def eye(x, y, wide, tall, look=(0, 0), iris=0.66):
        if style["mask"]:
            oval(x, y, wide + 32, tall + 30, white)
        oval(x, y, wide + 18, tall + 18, ink), oval(x, y, wide, tall, white)
        a, b, r = x + look[0], y + look[1], wide * iris
        oval(a, b, r, r * 1.2, ink), oval(a, b + r * 0.2, r * 0.76, r * 0.86, style["iris"])
        oval(a, b + r * 0.1, r * 0.42, r * 0.5, ink), oval(a - r * 0.3, b - r * 0.5, r * 0.32, r * 0.36, white)

    def brow(x, y, wide, tilt, thick=66):
        pen.line((x - wide, y + tilt, x + wide, y - tilt), style["brows"], thick)
        for s in (-1, 1):
            oval(x + s * wide, y - s * tilt, thick / 2, thick / 2, style["brows"])

    def line(points, thick=40, color=ink):
        """A soft line through three points, with round ends."""
        a, b, c = (np.array(v, float) for v in points)
        b = 2 * b - (a + c) / 2
        for t in np.linspace(0, 1, 90):
            oval(*((1 - t) ** 2 * a + 2 * t * (1 - t) * b + t * t * c), thick / 2, thick / 2, color)

    def shut(x, y, wide, bend):
        line(((x - wide, y), (x, y - bend), (x + wide, y)), 46, white if style["mask"] else ink)

    if style["mask"]:
        pen.rounded_rectangle((-60, 300, n + 60, 660), 60, style["mask"])
    elif kind in ("calm", "shush", "relief", "joy", "asleep"):
        for x in (150, 874):
            oval(x, 676, 82, 46, (255, 110, 100, 110))
    if kind == "calm":
        eye(300, 470, 116, 150), eye(724, 470, 116, 150)
        brow(290, 250, 88, 12), brow(734, 250, 88, -12)
        line(((340, 740), (512, 846), (684, 740)))
    elif kind == "shush":
        eye(300, 470, 122, 158, (34, 14)), eye(724, 470, 122, 158, (34, 14))
        brow(280, 262, 96, 30), brow(744, 262, 96, -30)
        oval(512, 800, 66, 58, ink), oval(512, 818, 38, 30, "#c9484a")
    elif kind == "effort":
        for x, s in ((300, 1), (724, -1)):  # shut tight: > <
            tone = white if style["mask"] else ink
            pen.line((x - s * 104, 372, x + s * 90, 470, x - s * 104, 568), tone, 50, joint="curve")
            for a, b in ((x - s * 104, 372), (x + s * 90, 470), (x - s * 104, 568)):
                oval(a, b, 25, 25, tone)
        brow(290, 268, 96, -34), brow(734, 268, 96, 34)
        pen.rounded_rectangle((300, 716, 724, 882), 70, ink), pen.rounded_rectangle((324, 738, 700, 860), 52, white)
        for x in range(399, 700, 75):
            pen.line((x, 738, x, 860), ink, 14)
        pen.line((324, 799, 700, 799), ink, 14)
    elif kind == "alert":
        eye(296, 460, 128, 160, (0, 56), 0.5), eye(728, 460, 128, 160, (0, 56), 0.5)
        brow(280, 226, 90, 30), brow(744, 226, 90, -30)
        line(((410, 822), (512, 796), (614, 822)))
    elif kind == "panic":
        eye(290, 450, 138, 172, (0, 8), 0.4), eye(734, 450, 138, 172, (0, 8), 0.4)
        brow(270, 236, 96, 40), brow(754, 236, 96, -40)
        pen.rounded_rectangle((306, 690, 718, 960), 122, ink)
        pen.rounded_rectangle((372, 712, 652, 770), 22, white)
        pen.ellipse((394, 838, 630, 950), "#d8504f")
    elif kind == "relief":
        shut(300, 520, 104, 92), shut(724, 520, 104, 92)
        brow(290, 290, 86, 26), brow(734, 290, 86, -26)
        line(((390, 760), (512, 838), (634, 760)))
    elif kind == "slowly":
        eye(300, 470, 122, 144, (56, 0), 0.52), eye(724, 470, 122, 144, (56, 0), 0.52)
        brow(290, 268, 90, 6), brow(734, 242, 90, -22)
        line(((360, 806), (436, 772), (512, 806)), 38), line(((512, 806), (588, 840), (664, 806)), 38)
    elif kind == "crosseyed":  # about to sneeze, both eyes on the tip of its nose
        eye(296, 440, 142, 172, (66, 66), 0.4), eye(728, 440, 142, 172, (-66, 66), 0.4)
        brow(262, 226, 92, 44), brow(762, 226, 92, -44)
        oval(512, 650, 74, 50, "#f58f86")
        for x in (128, 896):
            oval(x, 650, 40, 48, "#7cc9f5"), pen.polygon((x - 37, 632, x + 37, 632, x, 540), "#7cc9f5")
        oval(512, 832, 128, 112, ink), pen.chord((424, 850, 600, 936), 0, 360, "#d8504f")
    elif kind in ("frozen", "frozen_aside"):  # only its eyes move
        look = (62, 0) if kind == "frozen_aside" else (0, 0)
        eye(292, 460, 142, 176, look, 0.34), eye(732, 460, 142, 176, look, 0.34)
        brow(276, 232, 88, 0), brow(748, 232, 88, 0)
        pen.rounded_rectangle((404, 818, 620, 858), 10, ink)
    elif kind == "squashed":  # something round pushes the cheek on the right of the picture
        eye(292, 470, 128, 162, (0, 10), 0.5)
        brow(280, 240, 92, 26), brow(728, 330, 92, 26)
        tone = white if style["mask"] else ink
        pen.line((652, 420, 772, 492, 652, 564), tone, 48, joint="curve")
        for a, b in ((652, 420), (772, 492), (652, 564)):
            oval(a, b, 24, 24, tone)
        oval(812, 690, 112, 92, (255, 110, 100, 130))
        line(((700, 612), (676, 690), (712, 772)), 26)  # the fold it makes
        for a, b, c in (((330, 812), (376, 776), (424, 806)), ((424, 806), (470, 838), (516, 806)), ((516, 806), (560, 776), (600, 800))):
            line((a, b, c), 38)
    elif kind == "blowing":  # the cheeks full, the mouth an o
        shut(290, 480, 100, 74), shut(734, 480, 100, 74)
        brow(280, 268, 92, 30), brow(744, 268, 92, -30)
        for x, s in ((206, 1), (818, -1)):
            oval(x, 726, 148, 124, (255, 110, 100, 120))
            line(((x + s * 104, 620), (x + s * 160, 726), (x + s * 104, 832)), 26)
        oval(512, 772, 74, 78, ink), oval(512, 786, 40, 44, "#c9484a")
    elif kind == "asleep":  # fast asleep: the lids down, the mouth open and what falls from it
        shut(296, 470, 112, -76), shut(728, 470, 112, -76)
        brow(286, 296, 88, 16), brow(738, 296, 88, -16)
        oval(512, 772, 126, 104, ink), pen.chord((420, 772, 604, 872), 0, 360, "#d8504f")
        pen.rounded_rectangle((452, 676, 572, 716), 14, white)
        pen.rounded_rectangle((606, 790, 654, 916), 24, "#9fdcff"), oval(630, 908, 34, 38, "#9fdcff")
    else:
        shut(300, 540, 108, 130), shut(724, 540, 108, 130)
        brow(290, 246, 90, 14), brow(734, 246, 90, -14)
        pen.pieslice((280, 560, 744, 930), 0, 180, ink), pen.pieslice((316, 600, 708, 896), 0, 180, "#d8504f")
        pen.rectangle((340, 745, 684, 790), white)
    # Named after what it shows and written only once: another picture may be reading it.
    out = out.with_name(f"{out.stem}-{hashlib.sha1(face.tobytes()).hexdigest()[:8]}.png")
    if not out.exists():
        fresh = out.with_name(f"{out.stem}-{os.getpid()}.png")
        face.save(fresh)
        try:
            os.replace(fresh, out)
        except PermissionError:  # somebody else has just written the same one
            fresh.unlink()
    return out


# --- all together ------------------------------------------------------------------------------------


def soft(points, faces, crease=44):
    """The corners of a mesh and the normal of each: round where its faces bend little, sharp where they bend much."""
    corner = points[faces]
    flat = np.cross(corner[:, 1] - corner[:, 0], corner[:, 2] - corner[:, 0])
    size = np.linalg.norm(flat, axis=1)
    faces, corner, flat = (v[size > 1e-9] for v in (faces, corner, flat))
    if np.einsum("ij,ij->", corner[:, 0], flat) < 0:
        corner, flat = corner[:, ::-1], -flat
    unit = flat / np.linalg.norm(flat, axis=1)[:, None]
    keys = [tuple(k) for k in np.round(corner.reshape(-1, 3) * 2000).astype(int)]
    near = defaultdict(list)
    for k, key in enumerate(keys):
        near[key].append(k // 3)
    limit, normals = math.cos(math.radians(crease)), np.empty((len(keys), 3))
    for k, key in enumerate(keys):
        others = np.array(near[key])
        others = others[unit[others] @ unit[k // 3] > limit]
        normals[k] = flat[others].sum(0)
    return corner.reshape(-1, 3), normals / np.maximum(np.linalg.norm(normals, axis=1), 1e-12)[:, None]


@lru_cache
def pieces_of(name: str) -> list:
    """Each part of a look, by the piece it hangs from, with its normals: the pose does not change them."""
    look = look_of(name)
    made = [(piece, *soft(points, faces), rgb(color), glow) for piece, points, faces, color, glow in look.parts]
    head = kit.dummy_head()
    points, normals, faces = (head[f"dummy.head/{k}"] for k in ("points", "normals", "triangles"))
    made.append(("Head", points[faces].reshape(-1, 3), normals[faces].reshape(-1, 3), rgb(look.skin), False))
    return made


# What the right hand has only while it asks for silence: its first finger up, thin and clear of the fist, and the other
# three folded.
FINGER = [sweep([(-0.36, 0.02, -0.12), (-0.38, -0.3, -0.19), (-0.42, -0.62, -0.31), (-0.43, -0.76, -0.35)], [0.12, 0.11, 0.1, 0.05])]
for _x in (-0.1, 0.13, 0.35):
    _points, _faces = box((0.21, 0.27, 0.2), 0.08)
    FINGER.append((_points + (_x, 0, 0.42), _faces))


@lru_cache
def finger_of(name: str) -> list:
    return [("HandR", *soft(*part), rgb(look_of(name).skin), False) for part in FINGER]


def dressed(name: str, pose: dict, floats=False) -> dict[str, dict[str, np.ndarray]]:
    """A look in a pose, on the ground: its `cloth`, its `glow` and, with where it goes in its picture, its `face`."""
    bones = skeleton(pose)
    made = {"cloth": ([], [], []), "glow": ([], [], [])}
    parts = pieces_of(name)
    if pose.get("Finger"):
        parts = [*parts, *finger_of(name)]
    for piece, corner, normals, color, glow in parts:
        turn = bones[piece]
        for into, values in zip(made["glow" if glow else "cloth"], (corner @ turn[:3, :3].T + turn[:3, 3], normals @ turn[:3, :3].T, np.tile(color, (len(corner), 1)))):
            into.append(values)
    made = {k: dict(zip(("points", "normals", "colors"), map(np.concatenate, v))) for k, v in made.items() if v[0]}
    head = kit.dummy_head()
    points, normals, faces = (head[f"dummy.head/{k}"] for k in ("points", "normals", "triangles"))
    corner = faces[(normals[faces][:, :, 2] < -0.05).all(1)].reshape(-1)
    turn, half = bones["Head"], 0.6  # half of what the picture of the face covers
    made["face"] = {
        "points": (points + normals * 0.008)[corner] @ turn[:3, :3].T + turn[:3, 3],
        "normals": normals[corner] @ turn[:3, :3].T,
        "colors": np.full((len(corner), 3), 255.0),
        # Its right is at x > 0, which is the left of who looks at it.
        "uvs": np.c_[0.5 - points[corner, 0] / half / 2, 0.5 + points[corner, 1] / half / 2],
    }
    low = 0 if floats else made["cloth"]["points"][:, 1].min()
    for mesh in made.values():
        mesh["points"] = mesh["points"] - (0, low, 0)
        mesh["triangles"] = np.arange(len(mesh["points"])).reshape(-1, 3)
    return made


SHH = {
    "Hips": (-4, 0, 0), "Chest": (-7, 0, 0), "Head": (6, 0, 5),
    "LegL": (54, 0, -6), "KneeL": (-76, 0, 0), "FootL": (-6, 0, 0),
    "LegR": (-4, 0, 3), "KneeR": (-10, 0, 0), "FootR": (-28, 0, 0),
    "ArmL": (24, 0, -46), "ElbowL": (52, 0, 0),
    "ArmR": (47, 55, -29), "ElbowR": (83, 0, 0), "HandR": (51, 55, 23), "Finger": True,
}  # fmt: skip
SCARED = {
    "Hips": (6, 0, 0), "Chest": (8, 0, 0), "Head": (-4, 0, -4),
    "LegL": (30, 0, -10), "KneeL": (-60, 0, 0), "LegR": (-10, 0, 10), "KneeR": (-30, 0, 0),
    "ArmL": (24, 0, -136), "ElbowL": (34, 0, 0), "ArmR": (24, 0, 136), "ElbowR": (34, 0, 0),
}  # fmt: skip


def preview(name: str, pose: dict, face: str, size=460, yaw=0.0, middle=3.0, tall=7.4) -> Image.Image:
    """What a look is like, without Blender: flat light and no shadows."""
    made, picture = dressed(name, pose), np.full((size, size, 3), 200.0)
    depth, turn = np.full((size, size), np.inf), turned((0, yaw, 0))
    drawing = np.asarray(Image.open(face_of(name, face)))
    light = np.array((-0.35, 0.65, -0.68))
    for kind in ("cloth", "glow", "face"):
        if kind not in made:
            continue
        mesh = made[kind]
        p, n = mesh["points"] @ turn.T, mesh["normals"] @ turn.T
        shade = 1.0 if kind == "glow" else (0.62 + 0.45 * np.clip(n @ light, -0.4, 1))[:, None]
        color, unit = np.clip(mesh["colors"] * shade, 0, 255), size / tall
        flat = np.c_[size / 2 - p[:, 0] * unit, size / 2 - (p[:, 1] - middle) * unit]
        for k in range(0, len(p), 3):
            a, b, c = flat[k : k + 3]
            x0, y0 = np.maximum(np.floor(np.minimum(np.minimum(a, b), c)).astype(int), 0)
            x1, y1 = np.minimum(np.ceil(np.maximum(np.maximum(a, b), c)).astype(int) + 1, size)
            area = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
            if x0 >= x1 or y0 >= y1 or abs(area) < 1e-6:
                continue
            y, x = np.mgrid[y0:y1, x0:x1] + 0.5
            v = ((x - a[0]) * (c[1] - a[1]) - (y - a[1]) * (c[0] - a[0])) / area
            w = ((b[0] - a[0]) * (y - a[1]) - (b[1] - a[1]) * (x - a[0])) / area
            u = 1 - v - w
            z = u * p[k, 2] + v * p[k + 1, 2] + w * p[k + 2, 2]
            seen = (u >= -1e-6) & (v >= -1e-6) & (w >= -1e-6) & (z < depth[y0:y1, x0:x1])
            if not seen.any():
                continue
            share = np.stack([u, v, w], -1)[seen]
            paint = share @ color[k : k + 3]
            if kind == "face":
                uv = share @ mesh["uvs"][k : k + 3]
                dot = drawing[np.clip(((1 - uv[:, 1]) * 1024).astype(int), 0, 1023), np.clip((uv[:, 0] * 1024).astype(int), 0, 1023)].astype(float)
                alpha = dot[:, 3:] / 255
                paint = picture[y0:y1, x0:x1][seen] * (1 - alpha) + dot[:, :3] * alpha
            else:
                depth[y0:y1, x0:x1][seen] = z[seen]
            picture[y0:y1, x0:x1][seen] = paint
    return Image.fromarray(np.clip(picture, 0, 255).astype(np.uint8))
