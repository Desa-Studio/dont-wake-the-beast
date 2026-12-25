"""Where the game puts the face of a creature: each of its eyes, standing and asleep, and the colours round it.

The eyes come from the fiche, and the skin they sit on from the meshes that were approved, so nothing here is
written by hand for a creature. What the faces look like is not here: Config/Expressions says it, in shares of
the size of an eye.
"""

from __future__ import annotations

from dataclasses import dataclass, field, replace

import numpy as np

from . import asleep
from .fiche import Fiche, Volume, is_eyes
from .luau import STUDS, number
from .mesh import Mesh
from .reduce import Reduced

# How far round an eye its skin is looked at, in times the size of the eye.
REACH = 2.2
# The least an eye is drawn at, of the size of its head, and the most, of its own: a small one is made bigger to
# be read from the camera of the game, and never so much that it is another beast.
LEAST, MORE, MOST = 0.1, 1.4, 2.2
TALL = 0.78  # the height of an eye, of its width
# Under this light a skin is dark: what is drawn over it is lighter and not darker.
DARK = 66.0
WHITE = np.array([255.0, 250.0, 240.0])
SHADES = 24  # how close two colours of a skin are taken for the same one

# What follows is in times half the height of an eye. How far over the seat the skin round an eye may be, and how
# far under it: over that it eats the edge of the eye, and under it the eye floats and is brought down to FLOOR.
RIM_MOST, RIM_LEAST, FLOOR = 0.1, -0.5, -0.3
# How high over an eye its brow is, furious and calm (Config/Expressions), how far out its front is, how far over
# the skin that front has to be and the most a brow is brought out for it.
BROWS, BROW_FRONT, BROW_CLEAR, BROW_MOST = (1.0, 1.5), 0.52, 0.25, 0.6


@dataclass(frozen=True)
class Seat:
    """Where an eye is: its middle, the way it looks, and which way the snout is over the skin."""

    at: np.ndarray
    out: np.ndarray
    side: np.ndarray
    brow: float = 0.0  # how much further out its brow is, for the skin there is under it
    awake: Seat | None = None  # of a seat asleep, the one it has standing

    @property
    def turn(self) -> int:
        """1 when up is out by side, and -1 when it is side by out: as it is standing, also asleep."""
        seat = self.awake or self
        return 1 if np.cross(seat.out, seat.side)[1] >= 0 else -1

    @property
    def up(self) -> np.ndarray:
        return np.cross(self.out, self.side) * self.turn


@dataclass
class Eye:
    bone: str  # the bone of the piece it is on
    seat: Seat  # from the pivot of that bone
    lying: Seat | None  # from the origin of the creature; None for one that lies against something
    half: tuple[float, float]
    skin: np.ndarray
    glow: np.ndarray
    weight: float = field(default=0.0, repr=False)


def _unit(vector: np.ndarray) -> np.ndarray:
    return vector / (np.linalg.norm(vector) or 1.0)


def _facets(mesh: Mesh, shift=(0.0, 0.0, 0.0)) -> np.ndarray:
    return mesh.positions[mesh.triangles].astype(float) + np.array(shift, float)


def _normals(facets: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """The way each facet looks, and its area."""
    crossed = np.cross(facets[:, 1] - facets[:, 0], facets[:, 2] - facets[:, 0])
    length = np.linalg.norm(crossed, axis=1)
    return crossed / np.where(length == 0, 1, length)[:, None], length / 2


def _hit(facets: np.ndarray, origin: np.ndarray, way: np.ndarray) -> float | None:
    """How far from `origin` the first facet along `way` is, or None."""
    one, two = facets[:, 1] - facets[:, 0], facets[:, 2] - facets[:, 0]
    across = np.cross(way, two)
    size = (one * across).sum(1)
    met = np.abs(size) > 1e-9
    size = np.where(met, size, 1)
    off = origin - facets[:, 0]
    u = (off * across).sum(1) / size
    turned = np.cross(off, one)
    v, far = (turned * way).sum(1) / size, (two * turned).sum(1) / size
    met &= (u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6) & (far > 1e-6)
    return float(far[met].min()) if met.any() else None


def _looks(facets: np.ndarray, at: np.ndarray, reach: float, away: np.ndarray) -> np.ndarray:
    """The way the skin round `at` looks, of the side that looks `away`."""
    normals, area = _normals(facets)
    near = np.exp(-((np.linalg.norm(facets.mean(1) - at, axis=1) / reach) ** 2))
    weight = area * near * (normals @ away > 0.05)
    return _unit((normals * weight[:, None]).sum(0)) if weight.sum() > 1e-6 else away


def _seated(facets: np.ndarray, at: np.ndarray, reach: float, away: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """The point of the skin over `at`, and the way it looks there."""
    out = _unit(_looks(facets, at, reach, away) + away * 0.35)
    start = at + out * 4 * reach
    far = _hit(facets, start, -out)
    return (at if far is None else start - out * far), out


def _skin(facets: np.ndarray, colors: np.ndarray, at: np.ndarray, reach: float) -> tuple[np.ndarray, float]:
    """The colour most of the skin round `at` has, and how much of it does."""
    area = _normals(facets)[1] * np.exp(-((np.linalg.norm(facets.mean(1) - at, axis=1) / reach) ** 2))
    keys = (colors // SHADES).astype(int)
    shades, which = np.unique(keys, axis=0, return_inverse=True)
    shares = np.bincount(which.ravel(), weights=area, minlength=len(shades))
    most = which.ravel() == shares.argmax()
    return np.average(colors[most], axis=0, weights=area[most] + 1e-9), float(shares.max())


def _standing(volume: Volume, head: np.ndarray, colors: np.ndarray, own: np.ndarray) -> tuple[Seat, np.ndarray, float]:
    """The seat of an eye in the pose of the fiche, with the colour of its skin and how much of it has it."""
    at, radii = np.array(volume.a, float), np.array(volume.radii, float)
    reach = REACH * radii.max()
    away = _looks(head, at, reach, _unit(at - head.reshape(-1, 3).mean(0)))
    point, out = _seated(head, at, reach, away)
    # The eye stands out of the head: the face goes over it.
    near = own[np.linalg.norm(own.mean(1) - at, axis=1) < reach].reshape(-1, 3)
    if len(near):
        point = at + out * max(((near - at) @ out).max(), (point - at) @ out)
    snout = np.array([-0.6 * np.sign(at[0]), 0.0, -1.0])
    up = _unit(np.array([0.0, 1.0, 0.0]) - out * out[1])
    side = np.cross(up, out)
    side = side if side @ snout >= 0 else -side
    skin, weight = _skin(head, colors, point + up * radii.max() * 1.5, reach)
    return Seat(point, out, side), skin, weight


def _asleep(fiche: Fiche, volume: Volume, bone: str, seat: Seat, body: np.ndarray, size: float) -> Seat | None:
    """The seat of the same eye on the sleeping body, or None when it lies against something."""
    at = np.array(volume.a, float)
    mine = [each for each in fiche.volumes if each.bone == bone and each.asleep and not each.cut]
    joint = min(mine, key=lambda each: np.linalg.norm(np.array(each.a) - at)).asleep
    parents = {each.name: each.parent for each in fiche.asleep.joints}
    move = asleep.matrices(fiche)[parents[joint] if joint == "Lids" else joint]
    turn, moved = move[:3, :3], (move @ np.append(seat.at, 1.0))[:3]
    reach = REACH * max(volume.radii)
    point, out = _seated(body, moved, reach, _unit(turn @ seat.out))
    if np.linalg.norm(point - moved) > 4 * reach:
        point, out = moved, _unit(turn @ seat.out)
    side = turn @ seat.side
    side = _unit(side - out * (side @ out))
    over = _hit(body, point + out * max(volume.radii) * 0.6, _unit(out + np.array([0.0, 0.25, 0.0])))
    if out[1] < -0.45 or point[1] < 0.12 * size or (over is not None and over < 1.2 * size):
        return None
    return Seat(point, out, side, awake=seat)


def _height(skin: np.ndarray, seat: Seat, half: tuple[float, float], along: float, tall: float) -> float:
    """How far over `seat` the skin is, `along` the eye and so `tall` over its middle, in shares of `half`."""
    top = 1.6 * half[0]
    start = seat.at + seat.side * along * half[0] + seat.up * tall * half[1] + seat.out * top
    far = _hit(skin, start, -seat.out)
    return -np.inf if far is None else (top - far) / half[1]


def rim(skin: np.ndarray, seat: Seat, half: tuple[float, float]) -> float:
    """How far over `seat` the skin round the eye is, by the second highest of four points: one may be a paw."""
    points = ((-0.7, 0.0), (0.7, 0.0), (0.0, 0.7), (0.0, -0.7))
    return sorted(_height(skin, seat, half, *point) for point in points)[-2]


def over(skin: np.ndarray, seat: Seat, half: tuple[float, float], tall: float) -> float:
    """How far over `seat` the skin under a brow so `tall` over the eye is, by the second highest of three points."""
    return sorted(_height(skin, seat, half, along, tall) for along in (-1.0, 0.0, 1.0))[-2]


def _settled(skin: np.ndarray, seat: Seat, half: tuple[float, float], brows: tuple[float, ...]) -> Seat:
    """`seat` with its eye on the skin, and its brow over it."""
    edge = rim(skin, seat, half)
    rise = edge - RIM_MOST if edge > RIM_MOST else edge - FLOOR if -np.inf < edge < RIM_LEAST else 0.0
    placed = replace(seat, at=seat.at + seat.out * rise * half[1])
    under = max(over(skin, placed, half, tall) for tall in brows)
    lift = min(max(under + BROW_CLEAR - BROW_FRONT, 0.0), BROW_MOST)
    return replace(placed, brow=lift * half[1])


def eyes(fiche: Fiche, reduced: Reduced) -> list[Eye]:
    """Every eye of a creature, in the order of its fiche."""
    pivots = {bone.name: np.array(bone.pivot, float) for bone in fiche.bones}
    parents = {bone.name: bone.parent for bone in fiche.bones}
    body = None if reduced.sleep_body is None else _facets(reduced.sleep_body)
    found: list[Eye] = []
    for volume in fiche.volumes:
        if not is_eyes(volume.bone):
            continue
        bone = parents[volume.bone]
        piece, own = reduced.pieces[bone], reduced.pieces[volume.bone]
        head = _facets(piece, pivots[bone])
        colors = piece.colors[piece.triangles].mean(axis=1)
        seat, skin, weight = _standing(volume, head, colors, _facets(own, pivots[volume.bone]))
        corners = head.reshape(-1, 3)
        size = corners.max(0) - corners.min(0)
        wide = float(np.abs(seat.side) @ np.array(volume.radii))
        half = min(max(wide * MORE, LEAST * float(max(size[0], size[1]))), MOST * wide)
        lying = None if body is None else _asleep(fiche, volume, bone, seat, body, float(size.max()))
        # Its glow is the colour its piece is painted: a creature may have one of each.
        glow = np.median(own.colors.astype(float), axis=0)
        placed = Seat(seat.at - pivots[bone], seat.out, seat.side)
        found.append(Eye(bone, placed, lying, (half, half * TALL), skin, glow, weight))
    for bone in {eye.bone for eye in found}:
        # Two eyes of a head have the same skin round them: that of the one it is plainest on.
        pair = [eye for eye in found if eye.bone == bone]
        skin = max(pair, key=lambda eye: eye.weight).skin
        for eye in pair:
            eye.skin = skin
    # The fiche mirrors them: the second of a pair is as big as the first, however its skin came out.
    for one, other in zip(found[::2], found[1::2]):
        half = (one.half[0] + other.half[0]) / 2
        one.half = other.half = (half, half * TALL)
    for eye in found:
        eye.seat = _settled(_facets(reduced.pieces[eye.bone]), eye.seat, eye.half, BROWS)
        if eye.lying is not None:
            # Asleep no brow comes down.
            eye.lying = _settled(body, eye.lying, eye.half, BROWS[1:])
    for one, other in zip(found[::2], found[1::2]):
        brow = (one.seat.brow + other.seat.brow) / 2
        one.seat, other.seat = replace(one.seat, brow=brow), replace(other.seat, brow=brow)
    return found


def _light(color: np.ndarray) -> float:
    return float(color @ [0.299, 0.587, 0.114])


def lid(skin: np.ndarray) -> np.ndarray:
    """The colour of the lids over `skin`: that of the skin, a little apart from it."""
    return skin * 0.84 if _light(skin) > DARK else skin + (WHITE - skin) * 0.1


def brow(skin: np.ndarray) -> np.ndarray:
    """The colour of the brow over `skin`: one that stands out of it."""
    return skin * 0.42 if _light(skin) > DARK else skin + (WHITE - skin) * 0.4


def _vector(values: np.ndarray) -> str:
    return "Vector3.new(" + ", ".join(number(float(value), STUDS) for value in values) + ")"


def _color(values: np.ndarray) -> str:
    return "Color3.fromRGB(" + ", ".join(str(int(round(float(value)))) for value in np.clip(values, 0, 255)) + ")"


def _seat(seat: Seat) -> str:
    return f"seat({_vector(seat.at)}, {_vector(seat.out)}, {_vector(seat.side)}, {number(float(seat.brow), STUDS)})"


def _tint(eyes: list[Eye]) -> str:
    skin, glow = eyes[0].skin, eyes[0].glow
    return f"tint({_color(lid(skin))}, {_color(brow(skin))}, {_color(glow)})"


def module(creatures: dict[str, list[Eye]], mutations: dict[str, dict[str, list[Eye]]]) -> str:
    """The text of src/shared/Config/Faces.luau: the eyes of every creature, by species, and their colours.

    Of a mutation only the colours are its own: its eyes are where those of its creature are.
    """
    lines = [
        "--!strict",
        "-- Generated by creatures/gen from the fiches and the approved meshes. Do not edit by hand: run",
        "-- `py -m gen faces all` from creatures/.",
        "-- Faces: where each eye of a creature is, standing and asleep, and the colours round it. How the faces",
        "-- look is in Config/Expressions.",
        "local Creature = require(script.Parent.Parent.Types.Creature)",
        "",
        "local function seat(at: Vector3, out: Vector3, side: Vector3, brow: number): Creature.Seat",
        "\treturn table.freeze({ At = at, Out = out, Side = side, Brow = brow })",
        "end",
        "",
        "local function tint(lid: Color3, brow: Color3, glow: Color3): Creature.Tint",
        "\treturn table.freeze({ Lid = lid, Brow = brow, Glow = glow })",
        "end",
        "",
        "-- stylua: ignore start",
        "local Faces: { [string]: Creature.Face } = {",
    ]
    for creature_id in sorted(creatures):
        found = creatures[creature_id]
        lines.append(f"\t{creature_id} = table.freeze({{")
        lines.append(f"\t\tTint = {_tint(found)},")
        lines.append("\t\tTints = table.freeze({")
        for name, eyes_of in sorted(mutations.get(creature_id, {}).items()):
            lines.append(f"\t\t\t{name} = {_tint(eyes_of)},")
        lines.append("\t\t} :: { [string]: Creature.Tint }),")
        lines.append("\t\tEyes = table.freeze({")
        for eye in found:
            half = f"Vector2.new({number(eye.half[0], STUDS)}, {number(eye.half[1], STUDS)})"
            lying = "nil" if eye.lying is None else _seat(eye.lying)
            lines.append(
                f'\t\t\ttable.freeze({{ Piece = "{eye.bone}", Half = {half}, Seat = {_seat(eye.seat)}, '
                f"Lying = {lying} }}),"
            )
        lines.append("\t\t} :: { Creature.Eye }),")
        lines.append("\t}),")
    lines += ["}", "-- stylua: ignore end", "table.freeze(Faces)", "", "return Faces"]
    return "\n".join(lines) + "\n"
