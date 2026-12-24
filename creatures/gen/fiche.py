"""The fiche of a creature: the one file that says what it is, in studs.

Axes as in the grid: x to the creature's right, y up, z to its back; its front is -z and its left
side is -x. The origin is on the ground, under the middle of the body.
"""

from __future__ import annotations

import math
import re
import tomllib
import dataclasses
from collections.abc import Callable
from dataclasses import dataclass
from pathlib import Path

from . import recipes

RGB = tuple[int, int, int]
Vec3 = tuple[float, float, float]

# The bones every creature of a body plan must have.
PLANS: dict[str, tuple[str, ...]] = {
    "quadruped": ("Body", "Head", "LegFL", "LegFR", "LegBL", "LegBR"),
    "biped": ("Body", "Head", "ArmL", "ArmR", "LegL", "LegR"),
    "crawler": ("Body", "Head", "Tail"),
    "mass": ("Body",),
    # A mass that walks on six tentacles, three to a side, each with an end that curls.
    "tentacled": ("Body", "Head", *(part + row + side for part in ("Arm", "Tip") for row in "FMB" for side in "LR")),
}
POSTURES = ("curl", "belly_up", "head_on_paws", "standing")
# A crystal is a prism of six flat sides from `a` to `b`, where it ends in a point.
SHAPES = ("ellipsoid", "capsule", "box", "crystal")
# The shapes that go from one end to another.
_LONG = ("capsule", "crystal")
# The mutations a creature may have: the names of Config/Mutations of the game.
MUTATIONS = ("Golden", "Crystal", "Shadow")
ROOT = "Body"
# The bone of the eyes; one with several heads has EyesL and EyesR too (`is_eyes`). Asleep they are
# shut: its volumes are left out of the sleeping body.
EYES = "Eyes"
_EYES = (EYES, EYES + "L", EYES + "R")
# The ground the sleeping body is cut flat at: sculpted, it is a bone and a volume of its own by
# this name, so no joint and no volume of a fiche with a sculpting skeleton may take it.
GROUND = "Ground"
# The sleeping body and what glows of it, outside the generator: they stand among the pieces, which
# have the names of their bones, in the sheet, in the .glb and in assets.json. So no bone may take
# one of the two.
SLEEP_BODY, SLEEP_GLOW = "SleepBody", "SleepGlow"
# The sides a creature may lie on, and the axes a joint of its sleeping posture may turn about.
SIDES = ("left", "right")
AXES = ("x", "y", "z")
# A material is one colour, so the colours of a creature are its materials.
# Five that glow: the eyes, and one feature parted between the bones it runs over (decision D154).
MAX_BONES, MAX_GLOW, MAX_COLORS = 9, 5, 16
# The Legendary creatures have wings, three heads or tentacles, and there is one in a server at most,
# so they may have more of both (decision D150). The id tells them: <biome>_legendary.
LEGENDARY = "_legendary"
MAX_BONES_LEGENDARY, MAX_GLOW_LEGENDARY = 14, 6
# The cells of the grid along the longest side of `size`, whatever the creature measures.
CELLS_LONG = 128
# The ceiling of triangles a fiche may ask for its near pieces. The top is the general cap of
# decision D109; under the floor a creature no longer reads as one.
MIN_TRIS, MAX_TRIS = 500, 8000
# The key that said the side of a brick in the voxel style: a fiche that has it is of that style.
_VOXEL = "studs_per_brick"

_TOP = {"id", "name", "plan", "triangles", "size", "body", "sleep", "sleep_pose",
        "materials", "bone", "volume", "points", "asleep", "mutation"}  # fmt: skip
# How far a rigid piece may turn on its joint, in degrees, before its cut shows.
MAX_TURN = 75.0
_MATERIAL = {"main", "glow"}
_BONE = {"name", "parent", "pivot", "glow", "mirror", "joint", "glow_level"}
_VOLUME = {"name", "bone", "shape", "a", "b", "radii", "material", "blend", "cut", "paint", "mirror", "tip",
           "asleep"}  # fmt: skip
_POINT = {"bone", "at", "asleep"}
_MUTATION = {"materials", "volume", "glow_level"}  # and what its recipe grows
_GROWTH = {"name", "bone", "asleep", "at", "toward", "size", "mirror"}
_PLATE = {"name", "bone", "asleep", "shape", "a", "b", "radii", "tip", "lift", "mirror"}
_ASLEEP = {"copies", "side", "joint", "pose", "glow_level"}
_JOINT = {"name", "parent", "pivot", "mirror"}
_ANGLES, _SHIFTS, _SCALES = ("rx", "ry", "rz"), ("tx", "ty", "tz"), ("sx", "sy", "sz")
_BEND = {*_ANGLES, *_SHIFTS, *_SCALES, "turns"}


def is_eyes(bone: str) -> bool:
    """Whether a bone is the one of the eyes, or that of the eyes of one of several heads."""
    return bone in _EYES


class FicheError(ValueError):
    """A fiche that cannot be built. `field` is the path of the value that is wrong."""

    def __init__(self, field: str, message: str):
        super().__init__(f"{field}: {message}")
        self.field = field


@dataclass(frozen=True)
class Material:
    name: str
    main: RGB  # its one colour: the faces of the mesh are flat and take their shading from the light
    glow: bool
    # The tones its facets take instead of `main`, the darkest first, and what tells which one, as
    # `recipes.Recipe.shimmer` says. Only a mutation has them.
    tones: tuple[RGB, ...] = ()
    shimmer: float = 0.0


@dataclass(frozen=True)
class Bone:
    name: str
    parent: str | None
    pivot: Vec3
    glow: bool
    # The radius, in studs, of the ball joint round the pivot: 0 is none. The piece carries the
    # hidden bricks inside it, so that when it turns it shows a round joint and not a flat cut.
    joint: float = 0.0


@dataclass(frozen=True)
class Volume:
    name: str
    bone: str
    shape: str
    a: Vec3  # the centre, or the first end of a capsule
    b: Vec3 | None  # the second end of a capsule
    radii: Vec3  # half-sizes; a capsule uses the first, its radius at `a`
    material: str
    blend: float  # studs over which it melts into the volumes before it
    cut: bool  # it carves bricks away instead of adding them
    paint: bool  # it only recolours the bricks inside it
    # The radius of a capsule at `b`, when it is not the one at `a`: it tapers, or widens, from
    # one end to the other. None is a capsule as thick all along, and any other shape.
    tip: float | None = None
    # The joint of the sculpting skeleton it hangs from asleep. None in a fiche without that
    # skeleton, and on the bone of the eyes, which the sleeping body leaves out.
    asleep: str | None = None
    # How far, in studs, the skin of the creature stands out inside a volume that paints: a plate,
    # that follows the body under it. Only a mutation has them.
    lift: float = 0.0


@dataclass(frozen=True)
class Joint:
    """A joint of the sculpting skeleton: asleep, the creature is sculpted whole, bent at these."""

    name: str
    parent: str | None  # only the root has none
    pivot: Vec3


@dataclass(frozen=True)
class Bend:
    """How the sleeping posture leaves a joint: turned about its pivot, shifted and scaled."""

    # (axis, degrees), in the order the turns are made, each about an axis of the parent.
    turns: tuple[tuple[str, float], ...] = ()
    shift: Vec3 = (0.0, 0.0, 0.0)  # in studs
    scale: Vec3 = (1.0, 1.0, 1.0)  # a soft part that flattens under its weight


@dataclass(frozen=True)
class Asleep:
    """The creature asleep: a skeleton with more joints than it has bones, and its posture."""

    copies: str  # the animal and the behaviour the posture copies; the sheet shows it
    side: str  # "left" or "right": the side it lies on
    joints: tuple[Joint, ...]  # every parent before its children
    pose: dict[str, Bend]  # only the joints the posture moves
    glow_level: float | None = None  # how bright what glows of it is asleep; None is as awake


@dataclass(frozen=True)
class Mutation:
    """What a mutation changes of its creature. Its bones, its posture and its clips are the same."""

    name: str
    materials: tuple[Material, ...]  # all of them: those of the base, turned, and what it grows
    volumes: tuple[Volume, ...]  # the ones it adds
    glow_level: dict[str, float]  # of all the glow pieces, as in the fiche


@dataclass(frozen=True)
class Fiche:
    id: str
    name: str
    plan: str
    triangles: int  # the most triangles its near pieces may add up to
    # The side of a cell of the grid, in studs. No fiche says it: it is the longest side of `size`
    # over CELLS_LONG. The name is from the voxel style, where a cell was a brick.
    studs_per_brick: float
    size: Vec3  # the box the standing creature fits in: width, height, length
    body: Vec3  # the server's stand-in body
    sleep: str
    materials: tuple[Material, ...]
    bones: tuple[Bone, ...]
    volumes: tuple[Volume, ...]
    points: dict[str, tuple[str, Vec3]]  # a named point: its bone and where it is
    # How a bone is turned in the sleep posture, in degrees about x, y and z, when the posture
    # of the fiche does not suit this creature: long ears, antlers, a heavy tail.
    sleep_pose: dict[str, Vec3] = dataclasses.field(default_factory=dict)
    # How bright the game draws a glow piece, from 0 to 1; a piece that is not here is drawn at
    # 1, and at 0 the game draws it like any other piece, without glow. The meshes do not change
    # with it, so neither does the creature's identity.
    glow_level: dict[str, float] = dataclasses.field(default_factory=dict)
    # The sculpting skeleton and the posture the creature sleeps in. None is a fiche of before
    # there was one: its creature sleeps with its pieces, turned as `sleep` and `sleep_pose` say.
    asleep: Asleep | None = None
    # The joint of that skeleton each point hangs from; empty without `asleep`.
    points_asleep: dict[str, str] = dataclasses.field(default_factory=dict)
    # How far `[sleep_pose.<Bone>]` shifts a bone, in studs: "tx", "ty" and "tz", and only those
    # the fiche says. The pieces of a creature with a sleeping body rise from that posture, and it
    # has to match the body they take the place of; without `asleep` it is empty.
    sleep_shift: dict[str, dict[str, float]] = dataclasses.field(default_factory=dict)
    # The mutations of the creature, in the order of MUTATIONS. The creature is the same with them
    # and without (decision D97).
    mutations: tuple[Mutation, ...] = ()
    # The mutation this is the fiche of (`mutated`); empty in the one of the base.
    mutation: str = ""

    def bone_index(self, name: str) -> int:
        return next(index for index, bone in enumerate(self.bones) if bone.name == name)


def _keys(table: dict, allowed: set[str], where: str) -> None:
    for key in table:
        if key not in allowed:
            raise FicheError(f"{where}{key}", "is not a key of a fiche")


def _need(table: dict, key: str, where: str):
    if key not in table:
        raise FicheError(f"{where}{key}", "is missing")
    return table[key]


def _is_number(value) -> bool:
    return isinstance(value, (int, float)) and not isinstance(value, bool) and math.isfinite(value)


def _level(value, field: str) -> float:
    """A glow level: how bright the game draws a piece that glows."""
    level = _number(value, field)
    if not 0.0 <= level <= 1.0:
        raise FicheError(field, f"must be from 0 to 1, got {level:g}")
    return level


def _number(value, field: str) -> float:
    if not _is_number(value):
        raise FicheError(field, f"must be a number, got {value!r}")
    return float(value)


def _flag(table: dict, key: str, where: str) -> bool:
    value = table.get(key, False)
    if not isinstance(value, bool):
        raise FicheError(where + key, f"must be true or false, got {value!r}")
    return value


def _word(value, field: str) -> str:
    """A name the generator can use as a file name and as a key of a Luau table."""
    if not isinstance(value, str) or not re.fullmatch(r"[A-Za-z][A-Za-z0-9_]*", value):
        raise FicheError(field, f"must be a plain word of letters, digits and _, got {value!r}")
    return value


def _vec3(value, field: str, positive: bool = False) -> Vec3:
    if not isinstance(value, list) or len(value) != 3 or not all(_is_number(n) for n in value):
        raise FicheError(field, f"must be three numbers, got {value!r}")
    if positive and min(value) <= 0:
        raise FicheError(field, f"must be greater than 0, got {value}")
    return (float(value[0]), float(value[1]), float(value[2]))


def _colour(value, field: str) -> RGB:
    if not isinstance(value, str) or not re.fullmatch(r"#[0-9a-fA-F]{6}", value):
        raise FicheError(field, f'must be a colour like "#6B6557", got {value!r}')
    return (int(value[1:3], 16), int(value[3:5], 16), int(value[5:7], 16))


def _materials(tables, field: str) -> tuple[Material, ...]:
    if not isinstance(tables, dict) or not tables:
        raise FicheError(field, "needs at least one material")
    found = []
    for name, table in tables.items():
        where = f"{field}.{name}."
        _word(name, f"{field}.{name}")
        _keys(table, _MATERIAL, where)
        main = _colour(_need(table, "main", where), where + "main")
        found.append(Material(name, main, _flag(table, "glow", where)))
    if len(found) > MAX_COLORS:
        raise FicheError(field, f"{len(found)} materials, and a creature has at most {MAX_COLORS}")
    return tuple(found)


def _mirrored(vec: Vec3) -> Vec3:
    return (-vec[0], vec[1], vec[2])


def _bones(tables, plan: str, legendary: bool = False) -> tuple[tuple[Bone, ...], dict[str, float]]:
    """The bones of the fiche, and how bright each glow piece that says so is drawn."""
    most, most_glow = (MAX_BONES_LEGENDARY, MAX_GLOW_LEGENDARY) if legendary else (MAX_BONES, MAX_GLOW)
    if not isinstance(tables, list) or not tables:
        raise FicheError("bones", "a creature needs bones")
    found: list[Bone] = []
    glow_level: dict[str, float] = {}
    names: set[str] = set()

    def add(bone: Bone, where: str) -> None:
        if bone.name in names:
            raise FicheError(where + "name", f"{bone.name} is there twice")
        if bone.name in (SLEEP_BODY, SLEEP_GLOW):
            raise FicheError(where + "name", f"{bone.name} is the name of a mesh of the sleeping body, not of a bone")
        names.add(bone.name)
        found.append(bone)

    for index, table in enumerate(tables):
        where = f"bone[{index}]."
        _keys(table, _BONE, where)
        name = _word(_need(table, "name", where), where + "name")
        pivot = _vec3(_need(table, "pivot", where), where + "pivot")
        parent = table.get("parent")
        if parent is not None:
            _word(parent, where + "parent")
        glow = _flag(table, "glow", where)
        joint = _number(table.get("joint", 0.0), where + "joint")
        if joint < 0:
            raise FicheError(where + "joint", f"must be 0 or more, got {joint}")
        if joint > 0 and (parent is None or glow):
            raise FicheError(where + "joint", "only a bone that hangs from another and does not glow turns on a joint")
        level = _level(table.get("glow_level", 1.0), where + "glow_level")
        if "glow_level" in table and not glow:
            raise FicheError(where + "glow_level", "only a bone that glows has a glow level")
        sides = ("L", "R") if _flag(table, "mirror", where) else ("",)
        for side in sides:
            # A mirrored bone hangs from the bone of its own side when its parent is mirrored too.
            parent_name = parent + side if parent is not None and parent + side in names else parent
            if parent_name is not None and parent_name not in names:
                raise FicheError(where + "parent", f"{parent_name} is not a bone declared before {name}")
            add(Bone(name + side, parent_name, _mirrored(pivot) if side == "R" else pivot, glow, joint), where)
            if "glow_level" in table:
                glow_level[name + side] = level

    roots = [bone.name for bone in found if bone.parent is None]
    if roots != [ROOT]:
        raise FicheError("bones", f"the one bone without a parent must be {ROOT}, got {roots}")
    for required in PLANS[plan]:
        if required not in names:
            raise FicheError("bones", f"a {plan} needs the bone {required}")
    moving = sum(1 for bone in found if not bone.glow)
    glowing = len(found) - moving
    if moving > most:
        raise FicheError("bones", f"{moving} bones, and this creature has at most {most}")
    if glowing > most_glow:
        raise FicheError("bones", f"{glowing} glow pieces, and this creature has at most {most_glow}")
    return tuple(found), glow_level


def _joints(tables) -> tuple[Joint, ...]:
    """The joints of the sculpting skeleton, every one after its parent."""
    if not isinstance(tables, list) or not tables:
        raise FicheError("asleep.joint", "a sculpting skeleton needs joints")
    found: list[Joint] = []
    names: set[str] = set()
    for index, table in enumerate(tables):
        where = f"asleep.joint[{index}]."
        _keys(table, _JOINT, where)
        name = _word(_need(table, "name", where), where + "name")
        pivot = _vec3(_need(table, "pivot", where), where + "pivot")
        parent = table.get("parent")
        if parent is not None:
            _word(parent, where + "parent")
        sides = ("L", "R") if _flag(table, "mirror", where) else ("",)
        for side in sides:
            # As with the bones: a mirrored joint hangs from the joint of its own side.
            parent_name = parent + side if parent is not None and parent + side in names else parent
            if parent_name is not None and parent_name not in names:
                raise FicheError(where + "parent", f"{parent_name} is not a joint declared before {name}")
            if name + side in names:
                raise FicheError(where + "name", f"{name + side} is there twice")
            if name + side == GROUND:
                raise FicheError(where + "name", f"{GROUND} is the ground the sleeping body lies on, not a joint")
            names.add(name + side)
            found.append(Joint(name + side, parent_name, _mirrored(pivot) if side == "R" else pivot))
    roots = [joint.name for joint in found if joint.parent is None]
    if len(roots) != 1:
        raise FicheError("asleep.joint", f"one joint, the root, has no parent, and these have none: {roots}")
    return tuple(found)


def _three(table: dict, keys: tuple[str, str, str], default: float, where: str) -> Vec3:
    x, y, z = (_number(table.get(key, default), where + key) for key in keys)
    return (x, y, z)


def _bend(table, where: str) -> Bend:
    """How a joint is left in the sleeping posture. It may turn past MAX_TURN: nothing here is rigid."""
    _keys(table, _BEND, where)
    angles = [key for key in _ANGLES if key in table]
    turns: list[tuple[str, float]] = []
    if "turns" in table:
        if angles:
            raise FicheError(where + "turns", f"a joint turns by rx, ry and rz or by `turns`, not by both: {angles[0]}")
        if not isinstance(table["turns"], list):
            raise FicheError(where + "turns", f'must be a list of turns like [["y", 60.0]], got {table["turns"]!r}')
        for turn in table["turns"]:
            if not isinstance(turn, list) or len(turn) != 2 or turn[0] not in AXES or not _is_number(turn[1]):
                raise FicheError(where + "turns", f'a turn is an axis of {AXES} and its degrees, got {turn!r}')
            turns.append((turn[0], float(turn[1])))
    elif angles:
        # The turn of `clips._turn`: about z first, then about y, then about x.
        rx, ry, rz = _three(table, _ANGLES, 0.0, where)
        turns = [("z", rz), ("y", ry), ("x", rx)]
    scale = _three(table, _SCALES, 1.0, where)
    for key, value in zip(_SCALES, scale):
        if value <= 0:
            raise FicheError(where + key, f"must be greater than 0, got {value:g}")
    return Bend(tuple(turns), _three(table, _SHIFTS, 0.0, where), scale)


def _asleep(table) -> Asleep:
    """The sculpting skeleton of the fiche and the posture its creature sleeps in."""
    if not isinstance(table, dict):
        raise FicheError("asleep", f"must be the table [asleep], got {table!r}")
    _keys(table, _ASLEEP, "asleep.")
    copies = _need(table, "copies", "asleep.")
    if not isinstance(copies, str) or not copies.strip():
        raise FicheError("asleep.copies", f"must say the animal and the behaviour the posture copies, got {copies!r}")
    side = _need(table, "side", "asleep.")
    if side not in SIDES:
        raise FicheError("asleep.side", f"must be one of {SIDES}, the side the creature lies on, got {side!r}")
    joints = _joints(table.get("joint"))
    names = {joint.name for joint in joints}
    bends = table.get("pose", {})
    if not isinstance(bends, dict):
        raise FicheError("asleep.pose", f"must be a table for each joint the posture moves, got {bends!r}")
    pose: dict[str, Bend] = {}
    for joint, bend in bends.items():
        if joint not in names:
            # Asleep the two sides seldom lie alike: a mirrored joint has no posture for both.
            sided = f": mirrored, it is {joint}L and {joint}R" if joint + "L" in names else ""
            raise FicheError(f"asleep.pose.{joint}", f"{joint} is not a joint of this fiche{sided}")
        if not isinstance(bend, dict):
            raise FicheError(f"asleep.pose.{joint}", f"must be a table, got {bend!r}")
        pose[joint] = _bend(bend, f"asleep.pose.{joint}.")
    level = _level(table["glow_level"], "asleep.glow_level") if "glow_level" in table else None
    return Asleep(copies, side, joints, pose, level)


def _joint_of(table: dict, where: str, joints: set[str] | None, side: str = "") -> str | None:
    """The joint a volume or a point says it hangs from asleep. `joints` is None without [asleep]."""
    if joints is None:
        if "asleep" in table:
            raise FicheError(where + "asleep", "names a joint, and this fiche has no [asleep] to declare it")
        return None
    if "asleep" not in table:
        raise FicheError(where + "asleep", "is missing: in a fiche with [asleep] it says the joint this hangs from")
    joint = _word(table["asleep"], where + "asleep")
    # As with the bones: what is mirrored hangs from the joint of its own side.
    joint = joint + side if joint + side in joints else joint
    if joint not in joints:
        raise FicheError(where + "asleep", f"{joint} is not a joint of this fiche")
    return joint


def _volumes(
    tables,
    bones: tuple[Bone, ...],
    materials: tuple[Material, ...],
    joints: set[str] | None,
    path: Callable[[int], str] = lambda index: f"volume[{index}].",
) -> tuple[Volume, ...]:
    """The volumes of some tables. `joints` are the names of its sculpting skeleton; None without [asleep].

    `path` gives where in the fiche a table is, to name what is wrong in it.
    """
    bone_names = {bone.name for bone in bones}
    material_names = {material.name for material in materials}
    found = []
    for index, table in enumerate(tables):
        where = path(index)
        _keys(table, _VOLUME, where)
        name = _word(_need(table, "name", where), where + "name")
        shape = _need(table, "shape", where)
        if shape not in SHAPES:
            raise FicheError(where + "shape", f"must be one of {SHAPES}, got {shape!r}")
        a = _vec3(_need(table, "a", where), where + "a")
        b = None
        if shape in _LONG:
            b = _vec3(_need(table, "b", where), where + "b")
            if b == a:
                raise FicheError(where + "b", f"the two ends of a {shape} must be apart")
        radii = _vec3(_need(table, "radii", where), where + "radii", positive=True)
        tip = None
        if "tip" in table:
            tip = _number(table["tip"], where + "tip")
            if shape != "capsule":
                raise FicheError(where + "tip", f"only a capsule has a tip, and this is {shape}")
            if tip <= 0:
                raise FicheError(where + "tip", f"must be greater than 0, got {tip:g}")
            # Past this the ball of one end holds the other: what is left is a ball.
            if abs(radii[0] - tip) >= math.dist(a, b):
                raise FicheError(where + "tip", f"a tip of {tip:g} on a radius of {radii[0]:g} differs by more "
                                 "than the capsule is long: one end would swallow the other")  # fmt: skip
        material = _need(table, "material", where)
        if material not in material_names:
            raise FicheError(where + "material", f"{material} is not a material of this fiche")
        blend = _number(table.get("blend", 0.0), where + "blend")
        if blend < 0:
            raise FicheError(where + "blend", f"must be 0 or more, got {blend}")
        bone = _need(table, "bone", where)
        cut, paint = _flag(table, "cut", where), _flag(table, "paint", where)
        sides = ("L", "R") if _flag(table, "mirror", where) else ("",)
        for side in sides:
            side_bone = bone + side if bone + side in bone_names else bone
            if side_bone not in bone_names:
                raise FicheError(where + "bone", f"{side_bone} is not a bone of this fiche")
            if name + side == GROUND and joints is not None:
                raise FicheError(where + "name", f"{GROUND} is the ground the sleeping body lies on, not a volume: "
                                 "in a fiche with [asleep] it needs another name")  # fmt: skip
            if is_eyes(side_bone) and joints is not None:
                if "asleep" in table:
                    raise FicheError(where + "asleep", f"a volume of the bone {side_bone} takes no joint: asleep the "
                                     "eyes are shut, and the sleeping body leaves it out")  # fmt: skip
                joint = None
            else:
                joint = _joint_of(table, where, joints, side)
            right = side == "R"
            found.append(
                Volume(
                    name=name + side,
                    bone=side_bone,
                    shape=shape,
                    a=_mirrored(a) if right else a,
                    b=_mirrored(b) if right and b is not None else b,
                    radii=radii,
                    material=material,
                    blend=blend,
                    cut=cut,
                    paint=paint,
                    tip=tip,
                    asleep=joint,
                )
            )
    return tuple(found)


def _table(value, field: str) -> dict:
    if not isinstance(value, dict):
        raise FicheError(field, f"must be a table, got {value!r}")
    return value


def _tables(value, field: str) -> list[dict]:
    if not isinstance(value, list) or not all(isinstance(table, dict) for table in value):
        raise FicheError(field, f"must be a list of tables, written [[{field}]], got {value!r}")
    return value


def _mutation_materials(name: str, tables, base: tuple[Material, ...]) -> tuple[Material, ...]:
    """The materials of the base as the recipe of the mutation turns them, or as the fiche says."""
    recipe, field = recipes.RECIPES[name], f"mutation.{name}.materials"
    known = {material.name: material for material in base}
    if recipe.material in known:
        raise FicheError(f"materials.{recipe.material}", f"is the name of what {name} grows, not of a material")
    known[recipe.material] = Material(recipe.material, recipe.color, False)
    for other in _table(tables, field):
        if other not in known:
            raise FicheError(f"{field}.{other}", f"{other} is not a material of this fiche")
    said = {material.name: material for material in _materials(tables, field)} if tables else {}
    found = []
    for material in known.values():
        grown = material.name == recipe.material
        main = material.main if grown else recipes.turned(name, material.main, material.glow)
        if material.name in said:
            main = said[material.name].main
            # Not written, it glows as it did.
            if "glow" in tables[material.name] and said[material.name].glow != material.glow:
                raise FicheError(f"{field}.{material.name}.glow", "a mutation changes what glows of colour, "
                                 "and glows with the same as its creature")  # fmt: skip
        tones = () if material.glow else recipes.tones(name, main)
        found.append(Material(material.name, main, material.glow, tones, 0.0 if material.glow else recipe.shimmer))
    return tuple(found)


def _growths(name: str, tables: list[dict], bones, materials, joints, cell: float) -> tuple[Volume, ...]:
    """What the recipe of a mutation grows at the places the fiche says."""
    recipe = recipes.RECIPES[name]
    found: list[Volume] = []
    for index, table in enumerate(tables):
        where = f"mutation.{name}.{recipe.grows}[{index}]."
        plate = recipe.grows == "plate"
        _keys(table, _PLATE if plate else _GROWTH, where)
        label = _word(_need(table, "name", where), where + "name")
        hangs = {key: table[key] for key in ("bone", "asleep", "mirror") if key in table}
        lift = 0.0
        if plate:
            lift = _number(_need(table, "lift", where), where + "lift")
            if lift <= 0:
                raise FicheError(where + "lift", f"must be greater than 0, got {lift:g}")
            parts = [{key: value for key, value in table.items() if key != "lift"} | {"paint": True}]
        else:
            at = _vec3(_need(table, "at", where), where + "at")
            toward = _vec3(_need(table, "toward", where), where + "toward")
            if not any(toward):
                raise FicheError(where + "toward", "must point somewhere, got [0, 0, 0]")
            size = _number(_need(table, "size", where), where + "size")
            if size <= 0:
                raise FicheError(where + "size", f"must be greater than 0, got {size:g}")
            parts = recipes.grown(name, label, at, toward, size, cell)
        parts = [part | hangs | {"material": recipe.material} for part in parts]
        made = _volumes(parts, bones, materials, joints, path=lambda _, where=where: where)
        found += [dataclasses.replace(volume, lift=lift) for volume in made]
    return tuple(found)


def _mutations(
    tables,
    bones: tuple[Bone, ...],
    materials: tuple[Material, ...],
    joints: set[str] | None,
    glow_level: dict[str, float],
    cell: float,
) -> tuple[Mutation, ...]:
    """The mutations of the fiche: what the recipe of each does to this creature, and its own part."""
    for name in _table(tables, "mutation"):
        if name not in MUTATIONS:
            raise FicheError(f"mutation.{name}", f"must be one of {MUTATIONS}, the mutations of the game")
    found = []
    for name in (name for name in MUTATIONS if name in tables):
        recipe, field = recipes.RECIPES[name], f"mutation.{name}"
        table = _table(tables[name], field)
        _keys(table, _MUTATION | {recipe.grows}, field + ".")
        turned = _mutation_materials(name, table.get("materials", {}), materials)
        own = _volumes(
            _tables(table.get("volume", []), field + ".volume"),
            bones, turned, joints, path=lambda index, field=field: f"{field}.volume[{index}].",
        )  # fmt: skip
        places = _tables(table.get(recipe.grows, []), f"{field}.{recipe.grows}")
        grown = _growths(name, places, bones, turned, joints, cell)
        level, own_level = dict(glow_level), recipe.glow_level
        glowing = [bone.name for bone in bones if bone.glow and not is_eyes(bone.name)]
        if "glow_level" in table:
            own_level = _level(table["glow_level"], field + ".glow_level")
            if not glowing:
                raise FicheError(field + ".glow_level", "only a creature with a bone that glows has a glow level")
        if own_level is not None:
            level |= dict.fromkeys(glowing, own_level)
        found.append(Mutation(name, turned, (*own, *grown), level))
    return tuple(found)


def mutated(fiche: Fiche, name: str) -> Fiche:
    """The fiche of one mutation of a creature: its palette, its volumes and no mutations of its own."""
    for mutation in fiche.mutations:
        if mutation.name == name:
            return dataclasses.replace(
                fiche,
                materials=mutation.materials,
                volumes=(*fiche.volumes, *mutation.volumes),
                glow_level=mutation.glow_level,
                mutations=(),
                mutation=name,
            )
    raise FicheError("mutation", f"{fiche.id} has no mutation {name}")


def load(path: Path) -> Fiche:
    """Read and check a fiche. Anything that cannot be built raises FicheError naming its field."""
    with open(path, "rb") as handle:
        try:
            data = tomllib.load(handle)
        except tomllib.TOMLDecodeError as error:
            raise FicheError("file", f"{Path(path).name} is not valid TOML: {error}") from error
    if _VOXEL in data:
        # Named before the keys are checked, so that it reads as what it is and not as a typo.
        raise FicheError(_VOXEL, "this is a fiche of the voxel style, and the generator builds low poly now: "
                         "a low poly fiche has no brick size and says its `triangles`")  # fmt: skip
    _keys(data, _TOP, "")

    creature_id = _need(data, "id", "")
    if not isinstance(creature_id, str) or not re.fullmatch(r"[a-z][a-z0-9_]*", creature_id):
        raise FicheError("id", f"must be lower case words joined by _, got {creature_id!r}")
    name = _need(data, "name", "")
    if not isinstance(name, str) or not name.strip():
        raise FicheError("name", "must be the creature's name")
    plan = _need(data, "plan", "")
    if plan not in PLANS:
        raise FicheError("plan", f"must be one of {tuple(PLANS)}, got {plan!r}")
    triangles = _need(data, "triangles", "")
    if not isinstance(triangles, int) or isinstance(triangles, bool) or not MIN_TRIS <= triangles <= MAX_TRIS:
        raise FicheError("triangles", f"must be a whole number from {MIN_TRIS} to {MAX_TRIS}, got {triangles!r}")
    size = _vec3(_need(data, "size", ""), "size", positive=True)
    sleep = _need(data, "sleep", "")
    if sleep not in POSTURES:
        raise FicheError("sleep", f"must be one of {POSTURES}, got {sleep!r}")

    materials = _materials(_need(data, "materials", ""), "materials")
    bones, glow_level = _bones(data.get("bone"), plan, creature_id.endswith(LEGENDARY))
    asleep = _asleep(data["asleep"]) if "asleep" in data else None
    if asleep is not None and asleep.glow_level is not None:
        if not any(bone.glow and not is_eyes(bone.name) for bone in bones):
            raise FicheError("asleep.glow_level", "only a creature with a bone that glows has a glow level")
    joints = {joint.name for joint in asleep.joints} if asleep is not None else None
    if not isinstance(data.get("volume"), list) or not data["volume"]:
        raise FicheError("volumes", "a creature needs volumes")
    volumes = _volumes(data["volume"], bones, materials, joints)
    if all(volume.cut or volume.paint for volume in volumes):
        raise FicheError("volume", "a creature needs a volume that is neither a cut nor paint")

    points: dict[str, tuple[str, Vec3]] = {}
    points_asleep: dict[str, str] = {}
    for point, table in data.get("points", {}).items():
        where = f"points.{point}."
        _keys(table, _POINT, where)
        bone = _need(table, "bone", where)
        if bone not in {b.name for b in bones}:
            raise FicheError(where + "bone", f"{bone} is not a bone of this fiche")
        points[point] = (bone, _vec3(_need(table, "at", where), where + "at"))
        joint = _joint_of(table, where, joints)
        if joint is not None:
            points_asleep[point] = joint

    sleep_pose: dict[str, Vec3] = {}
    sleep_shift: dict[str, dict[str, float]] = {}
    for bone, table in data.get("sleep_pose", {}).items():
        if bone not in {b.name for b in bones}:
            raise FicheError(f"sleep_pose.{bone}", f"{bone} is not a bone of this fiche")
        _keys(table, {*_ANGLES, *_SHIFTS}, f"sleep_pose.{bone}.")
        shift = {key: _number(table[key], f"sleep_pose.{bone}.{key}") for key in _SHIFTS if key in table}
        if shift and asleep is None:
            raise FicheError(f"sleep_pose.{bone}.{next(iter(shift))}", "a bone is shifted to match the sleeping body, "
                             "and this fiche has no [asleep] to sculpt one")  # fmt: skip
        if shift:
            sleep_shift[bone] = shift
        turns = []
        for axis in _ANGLES:
            turn = _number(table.get(axis, 0.0), f"sleep_pose.{bone}.{axis}")
            if abs(turn) > MAX_TURN and bone != ROOT:
                raise FicheError(
                    f"sleep_pose.{bone}.{axis}", f"a piece turns at most {MAX_TURN:g} degrees, got {turn:g}"
                )
            turns.append(turn)
        sleep_pose[bone] = (turns[0], turns[1], turns[2])

    cell = max(size) / CELLS_LONG
    return Fiche(
        id=creature_id,
        name=name,
        plan=plan,
        triangles=triangles,
        studs_per_brick=cell,
        size=size,
        body=_vec3(_need(data, "body", ""), "body", positive=True),
        sleep=sleep,
        materials=materials,
        bones=bones,
        volumes=volumes,
        points=points,
        sleep_pose=sleep_pose,
        glow_level=glow_level,
        asleep=asleep,
        points_asleep=points_asleep,
        sleep_shift=sleep_shift,
        mutations=_mutations(data.get("mutation", {}), bones, materials, joints, glow_level, cell),
    )
