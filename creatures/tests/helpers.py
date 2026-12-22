"""What the generator tests share: a small quadruped that loads, and fiches built in code."""

from __future__ import annotations

import json
import struct
import tempfile
from pathlib import Path

import numpy as np

from gen import fiche, mesh, pipeline, reduce, sculpt, smooth
from gen.fiche import Bone, Fiche, Material, Volume
from gen.grid import painted

# The creatures of the tests are small on purpose: a few bricks are quick to build and easy to
# reason about. A fiche that is loaded gets this many cells along its longest side, and not the
# 128 of a real creature: the test quadruped, 3 studs long, has cells of 0.1875.
fiche.CELLS_LONG = 16

# A small quadruped that loads: the tests below break one thing of it at a time.
VALID = """
id = "test_beast"
name = "Test Beast"
plan = "quadruped"
triangles = 800
size = [2.0, 2.0, 3.0]
body = [1.5, 1.5, 2.5]
sleep = "curl"

[materials.fur]
main = "#646464"

[[bone]]
name = "Body"
pivot = [0.0, 1.2, 0.0]

[[bone]]
name = "Head"
parent = "Body"
pivot = [0.0, 1.3, -1.0]

[[bone]]
name = "LegF"
parent = "Body"
pivot = [-0.5, 0.8, -0.7]
mirror = true

[[bone]]
name = "LegB"
parent = "Body"
pivot = [-0.5, 0.8, 0.7]
mirror = true

[[volume]]
name = "torso"
bone = "Body"
shape = "ellipsoid"
a = [0.0, 1.2, 0.0]
radii = [0.7, 0.6, 1.1]
material = "fur"
blend = 0.2

[[volume]]
name = "head"
bone = "Head"
shape = "ellipsoid"
a = [0.0, 1.3, -1.3]
radii = [0.45, 0.4, 0.45]
material = "fur"

[[volume]]
name = "leg_f"
bone = "LegF"
shape = "capsule"
a = [-0.5, 0.8, -0.7]
b = [-0.5, 0.2, -0.7]
radii = [0.25, 0.25, 0.25]
material = "fur"
mirror = true

[[volume]]
name = "leg_b"
bone = "LegB"
shape = "capsule"
a = [-0.5, 0.8, 0.7]
b = [-0.5, 0.2, 0.7]
radii = [0.25, 0.25, 0.25]
material = "fur"
mirror = true
"""


# `text` with a glowing spark on its head; `bone` goes into the table of that bone. On a fiche with
# a sculpting skeleton the spark hangs from the joint of the head.
def glowing(bone: str = "", text: str = VALID) -> str:
    joint = 'asleep = "Head"\n' if "[asleep]" in text else ""
    material = '\n[materials.spark]\nmain = "#FFCC00"\nglow = true\n'
    spark = f'\n[[bone]]\nname = "Spark"\nparent = "Head"\npivot = [0.0, 1.8, -1.3]\nglow = true\n{bone}\n'
    volume = (
        f'\n[[volume]]\nname = "spark"\nbone = "Spark"\n{joint}shape = "ellipsoid"\na = [0.0, 1.9, -1.3]\n'
        'radii = [0.25, 0.25, 0.25]\nmaterial = "spark"\n'
    )
    text = text.replace("\n[[bone]]", material + "\n[[bone]]", 1)
    return text.replace("\n[[volume]]", spark + "\n[[volume]]", 1) + volume


# VALID asleep face down: lying, its head tipped nose down until the point of a horn on it is on
# the ground. That point is the lowest of the pose, and the folded legs lie just over the ground.
FACE_DOWN = (
    VALID.replace('sleep = "curl"', 'sleep = "head_on_paws"')
    + '\n[[volume]]\nname = "horn"\nbone = "Head"\nshape = "capsule"\na = [0.0, 1.5, -1.6]\n'
    'b = [0.0, 1.7, -2.6]\nradii = [0.15, 0.15, 0.15]\ntip = 0.05\nmaterial = "fur"\n'
    "\n[sleep_pose.Head]\nrx = -48.0\n"
)


def _hung(text: str, joints: dict[str, str]) -> str:
    """`text` with each of these volumes hanging from its joint of the sculpting skeleton."""
    for volume, joint in joints.items():
        text = text.replace(f'name = "{volume}"\n', f'name = "{volume}"\nasleep = "{joint}"\n', 1)
    return text


# VALID with a hoof on each hand, a snout and a sculpting skeleton, which has one joint more than
# the creature has bones: the wrist. Asleep it lies on its belly: the hands stretched forward with
# their hooves bent back down, into the ground, and the hind legs drawn forward along the belly.
ASLEEP = (
    _hung(VALID, {"torso": "Trunk", "head": "Head", "leg_f": "Arm", "leg_b": "Thigh"})
    + """
[[volume]]
name = "hoof_f"
bone = "LegF"
asleep = "Hoof"
shape = "capsule"
a = [-0.5, 0.3, -0.7]
b = [-0.5, 0.15, -0.95]
radii = [0.2, 0.2, 0.2]
material = "fur"
mirror = true

[points.snout]
bone = "Head"
asleep = "Head"
at = [0.0, 1.3, -1.75]

[asleep]
copies = "A dog asleep on its belly, its hands stretched forward"
side = "left"

[[asleep.joint]]
name = "Trunk"
pivot = [0.0, 1.2, 0.0]

[[asleep.joint]]
name = "Head"
parent = "Trunk"
pivot = [0.0, 1.3, -1.0]

[[asleep.joint]]
name = "Arm"
parent = "Trunk"
pivot = [-0.5, 0.8, -0.7]
mirror = true

[[asleep.joint]]
name = "Hoof"
parent = "Arm"
pivot = [-0.5, 0.3, -0.7]
mirror = true

[[asleep.joint]]
name = "Thigh"
parent = "Trunk"
pivot = [-0.5, 0.8, 0.7]
mirror = true

[asleep.pose.Trunk]
ty = -0.65

[asleep.pose.ArmL]
rx = 80.0

[asleep.pose.ArmR]
rx = 80.0

[asleep.pose.HoofL]
rx = -80.0

[asleep.pose.HoofR]
rx = -80.0

[asleep.pose.ThighL]
rx = 80.0

[asleep.pose.ThighR]
rx = 80.0
"""
)


def quadruped(text: str = VALID) -> Fiche:
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "test_beast.toml"
        path.write_text(text, encoding="utf-8")
        return fiche.load(path)


def as_mesh(made: smooth.Shell) -> mesh.Mesh:
    """A shell as a mesh of flat faces: every triangle with its own corners, normal and colour.

    What Blender gives back of a shell, but with every triangle it went in with.
    """
    count = len(made.triangles)
    corners = made.positions[made.triangles]  # (m, 3, 3)
    facing = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0]).astype(np.float64)
    facing /= np.maximum(np.linalg.norm(facing, axis=1, keepdims=True), 1e-12)
    return mesh.Mesh(
        positions=corners.reshape(-1, 3).astype(np.float32),
        normals=np.repeat(facing, 3, axis=0).astype(np.float32),
        colors=np.repeat(made.colors, 3, axis=0),
        triangles=np.arange(3 * count, dtype=np.uint32).reshape(count, 3),
    )


def fake_reduce(build: pipeline.Build) -> reduce.Reduced:
    """What `reduce.reduce` gives, without Blender: every shell with flat faces, cut to its budget.

    The cut keeps the first triangles and drops the rest, so the meshes are open: they are good
    to count and to measure, not to look at.
    """

    def cut(shell: smooth.Shell, most: int) -> mesh.Mesh:
        built = as_mesh(shell)
        return mesh.Mesh(
            positions=built.positions[: 3 * most],
            normals=built.normals[: 3 * most],
            colors=built.colors[: 3 * most],
            triangles=built.triangles[:most],
        )

    budgets, far = reduce.budgets(build), reduce.far_budget(build.fiche)
    # The sleeping body and its glow, of a build that has them: `sleep_budgets` names those.
    lying, asleep = build.lying, reduce.sleep_budgets(build)
    return reduce.Reduced(
        pieces={piece.name: cut(piece.shell, budgets[piece.name]) for piece in build.pieces},
        far_sleep=cut(build.far_sleep, far),
        far_stand=cut(build.far_stand, far),
        sleep_body=cut(lying.body, asleep[reduce.SLEEP_BODY]) if reduce.SLEEP_BODY in asleep else None,
        sleep_glow=cut(lying.glow, asleep[reduce.SLEEP_GLOW]) if reduce.SLEEP_GLOW in asleep else None,
    )


def read_glb(path: Path) -> tuple[dict, dict[str, dict[str, np.ndarray]], dict[str, np.ndarray]]:
    """The JSON of a .glb, and what every mesh of it has, by mesh name.

    For each mesh, the rows of every attribute, and the three vertices of each of its triangles.
    """
    data = path.read_bytes()
    json_length = struct.unpack_from("<I", data, 12)[0]
    document = json.loads(data[20 : 20 + json_length])
    binary = data[20 + json_length + 8 :]
    kinds = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
    widths = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}

    def accessor(index: int) -> np.ndarray:
        spec = document["accessors"][index]
        view = document["bufferViews"][spec["bufferView"]]
        kind, width = kinds[spec["componentType"]], widths[spec["type"]]
        start = view.get("byteOffset", 0) + spec.get("byteOffset", 0)
        stride = view.get("byteStride") or np.dtype(kind).itemsize * width
        rows = [np.frombuffer(binary, dtype=kind, count=width, offset=start + i * stride) for i in range(spec["count"])]
        values = np.asarray(rows, dtype=np.float64)
        if spec.get("normalized"):
            values /= np.iinfo(kind).max
        return values

    meshes = {
        entry["name"]: {name: accessor(index) for name, index in entry["primitives"][0]["attributes"].items()}
        for entry in document["meshes"]
    }
    triangles = {
        entry["name"]: accessor(entry["primitives"][0]["indices"]).astype(np.int64).reshape(-1, 3)
        for entry in document["meshes"]
    }
    return document, meshes, triangles


FUR = Material("fur", (100, 100, 100), False)
SPARK = Material("spark", (255, 204, 0), True)


def vol(name, bone="Body", shape="ellipsoid", a=(0.0, 1.0, 0.0), b=None, radii=(1.0, 1.0, 1.0),
        material="fur", blend=0.0, cut=False, paint=False, tip=None, lift=0.0) -> Volume:  # fmt: skip
    return Volume(name, bone, shape, a, b, radii, material, blend, cut, paint, tip, lift=lift)


def fiche_of(volumes, bones=(Bone("Body", None, (0.0, 1.0, 0.0), False),), studs_per_brick=0.125,
             materials=(FUR, SPARK), plan="mass", sleep="standing", size=(4.0, 4.0, 4.0),
             ) -> Fiche:  # fmt: skip
    """A fiche made in code, without the checks of `fiche.load`: it says the side of its cells."""
    return Fiche(
        id="test_beast", name="Test Beast", plan=plan, triangles=800, studs_per_brick=studs_per_brick,
        size=size, body=(1.0, 1.0, 1.0), sleep=sleep, materials=tuple(materials), bones=tuple(bones),
        volumes=tuple(volumes), points={},
    )  # fmt: skip


def groups(occ: np.ndarray) -> int:
    """How many groups of bricks joined by faces there are."""
    left = occ.copy()
    count = 0
    while left.any():
        count += 1
        stack = [tuple(np.argwhere(left)[0])]
        left[stack[0]] = False
        while stack:
            at = stack.pop()
            for axis in range(3):
                for step in (-1, 1):
                    near = list(at)
                    near[axis] += step
                    if 0 <= near[axis] < left.shape[axis] and left[tuple(near)]:
                        left[tuple(near)] = False
                        stack.append(tuple(near))
    return count


def grid_from(made_fiche: Fiche, pose=None):
    """The painted grid of a fiche, with every brick on its bone; in a pose, if one is given."""
    made = sculpt.sculpt(made_fiche, pose=pose)
    return painted(made_fiche, made), made
