"""The pajamas a player earns (spec 012, AL), from the drawing of the page (assets/page/make/hero.py) with far fewer
triangles. py -X utf8 assets/pajamas/make.py <folder>

It writes `pajamas.glb`, with the cap, its tail and a slipper, and the two flat templates of clothes, `shirt.png` and
`pants.png`, which Roblox fits by itself to any body. Axes of the game: x right, y up, the front at -z. The cap and its
tail are where they go on a head 1.25 studs wide, with its middle at 0; the slipper, on a foot of 1 x 0.3 x 1, with its
sole at 0. Config/Pajamas says those sizes too."""

import json
import math
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "page/make"))
from hero import ball, box, loop, rgb, soft, star, sweep, turned  # noqa: E402

NAVY, CREAM, GOLD = "#4a5fd6", "#fff3d6", "#ffd23e"
WHITE, SOLE, EAR, INK, CHEEK, NOSE = "#ffffff", "#f5a3b8", "#ff9db8", "#2b2230", "#ffb3c6", "#ff6f96"
# Where the tail of the cap hangs from: it swings about this point.
HINGE = (0.42, 1.42, 0.04)


def cap() -> list:
    path = [(0, 0.42, 0.02), (0, 0.76, 0.04), (0.06, 1.1, 0.06), (0.3, 1.36, 0.05), HINGE]
    made = [
        (sweep(path, [0.72, 0.68, 0.52, 0.41, 0.34], n=16, steps=2, out=(0, 0, -1)), NAVY, (0, 0, 0), (0, 0, 0)),
        (sweep(loop(0.72, 0.55, 18), 0.17, n=8, out=(0, 1, 0), closed=True), CREAM, (0, 0, 0.02), (0, 0, 0)),
    ]
    stars = (((-0.24, 0.86, -0.63), (-14, 18, 8), 0.34), ((0.3, 0.98, -0.52), (-28, -22, -12), 0.28))
    behind = (((0.24, 0.86, 0.69), (14, 18, -8), 0.34), ((-0.66, 0.84, 0.1), (0, 90, 8), 0.3))
    return made + [(star(size, 0.08), GOLD, at, turn) for at, turn, size in stars + behind]


def tail() -> list:
    path = [(0.24, 1.33, 0.05), HINGE, (0.9, 1.3, -0.04), (1.16, 0.86, -0.12), (1.2, 0.45, -0.16)]
    return [
        (sweep(path, [0.3, 0.35, 0.25, 0.17, 0.12], n=12, steps=3, out=(0, 0, -1)), NAVY, (0, 0, 0), (0, 0, 0)),
        (ball(0.5, 7), GOLD, (1.21, 0.26, -0.17), (0, 0, 0)),
        (star(0.26, 0.08), GOLD, (0.7, 1.32, -0.3), (-10, -10, 20)),
    ]


def slipper() -> list:
    up = 0.22
    made = [
        (box((1.14, 0.56, 1.46), 0.27, 2), WHITE, (0, 0.08 + up, -0.18), (0, 0, 0)),
        (box((1.1, 0.12, 1.42), 0.05, 1), SOLE, (0, up - 0.16, -0.18), (0, 0, 0)),
        (ball((0.18, 0.14, 0.14), 4), NOSE, (0, 0.06 + up, -0.92), (0, 0, 0)),
    ]
    for hand in (-1, 1):
        ear = [(hand * 0.24, 0.22 + up, -0.56), (hand * 0.29, 0.6 + up, -0.63), (hand * 0.35, 0.88 + up, -0.62), (hand * 0.4, 1.02 + up, -0.58)]
        inside = [(x, y, z - 0.07) for x, y, z in ear[:3]]
        made += [
            (sweep(ear, [0.12, 0.165, 0.15, 0.05], flat=0.5, n=8, steps=2), WHITE, (0, 0, 0), (0, 0, 0)),
            (sweep(inside, [0.04, 0.1, 0.06], flat=0.5, n=6, steps=2), EAR, (0, 0, 0), (0, 0, 0)),
            (ball((0.17, 0.22, 0.12), 4), INK, (hand * 0.26, 0.16 + up, -0.88), (0, 0, 0)),
            (ball((0.22, 0.14, 0.08), 4), CHEEK, (hand * 0.42, 0.02 + up, -0.84), (0, 0, 0)),
        ]
    return made


def mesh(parts: list):
    """Points, normals and colours, three corners for each triangle."""
    rows = [[], [], []]
    for (points, faces), color, at, turn in parts:
        corner, normal = soft(points @ turned(turn).T + np.array(at), faces)
        rows[0].append(corner), rows[1].append(normal), rows[2].append(np.tile(rgb(color) / 255, (len(corner), 1)))
    return [np.concatenate(row).astype("<f4") for row in rows]


def welded(points, normals, colors):
    """The same mesh with each corner written once."""
    whole = np.round(np.concatenate([points, normals, colors], 1), 4)
    once, index = np.unique(whole, axis=0, return_inverse=True)
    once = once.astype("<f4")
    return once[:, :3], once[:, 3:6], once[:, 6:], index.ravel().astype("<u2")


def write(path: Path, meshes: dict[str, list]) -> None:
    """A .glb as the importer of Roblox wants it: half a turn about y, which it undoes, and the colours as they are."""
    data, views, accessors, nodes, made = b"", [], [], [], []

    def add(array, kind: int, shape: str, target: int, bounds=False) -> int:
        nonlocal data
        data += b"\0" * (-len(data) % 4)
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": array.nbytes, "target": target})
        data += array.tobytes()
        one = {"bufferView": len(views) - 1, "componentType": kind, "count": len(array), "type": shape}
        accessors.append(one | ({"min": array.min(0).tolist(), "max": array.max(0).tolist()} if bounds else {}))
        return len(accessors) - 1

    for name, parts in meshes.items():
        points, normals, colors, index = welded(*mesh(parts))
        half = np.array((-1, 1, -1), "<f4")
        primitive = {
            "attributes": {
                "POSITION": add(points * half, 5126, "VEC3", 34962, True),
                "NORMAL": add(normals * half, 5126, "VEC3", 34962),
                "COLOR_0": add(np.c_[colors, np.ones(len(colors), "<f4")].astype("<f4"), 5126, "VEC4", 34962),
            },
            "indices": add(index, 5123, "SCALAR", 34963),
            "material": 0,
        }
        made.append({"name": name, "primitives": [primitive]}), nodes.append({"name": name, "mesh": len(made) - 1})
        low, high = points.min(0), points.max(0)
        print(f"{name}: {len(index) // 3} triangles, size {np.round(high - low, 3)}, middle {np.round((high + low) / 2, 3)}")
    data += b"\0" * (-len(data) % 4)
    tree = {
        "asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": made,
        "materials": [{"name": "Painted", "pbrMetallicRoughness": {"metallicFactor": 0, "roughnessFactor": 0.8}}],
        "accessors": accessors, "bufferViews": views, "buffers": [{"byteLength": len(data)}],
    }  # fmt: skip
    text = json.dumps(tree).encode()
    text += b" " * (-len(text) % 4)
    path.write_bytes(
        struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(data))
        + struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(data), b"BIN\0") + data
    )  # fmt: skip


# --- the clothes ------------------------------------------------------------------------------------

# Each side of each part in the template of clothes of Roblox: left, top, width and height.
TORSO = {"front": (231, 74, 128, 128), "back": (427, 74, 128, 128), "right": (165, 74, 64, 128), "left": (361, 74, 64, 128), "up": (231, 8, 128, 64), "down": (231, 204, 128, 64)}
LIMBS = {
    "right": {"front": (217, 355, 64, 128), "outer": (151, 355, 64, 128), "back": (85, 355, 64, 128), "inner": (19, 355, 64, 128), "up": (217, 289, 64, 64), "down": (217, 485, 64, 64)},
    "left": {"front": (308, 355, 64, 128), "outer": (374, 355, 64, 128), "back": (440, 355, 64, 128), "inner": (506, 355, 64, 128), "up": (308, 289, 64, 64), "down": (308, 485, 64, 64)},
}  # fmt: skip
SIZE, FINE = (585, 559), 4


class Cloth:
    def __init__(self) -> None:
        self.image = Image.new("RGBA", (SIZE[0] * FINE, SIZE[1] * FINE), (0, 0, 0, 0))
        self.pen = ImageDraw.Draw(self.image)

    def box(self, at, color: str, inside=(0, 0, 1, 1)) -> None:
        """Paints a share of a side: from the left, from the top, to the right and to the bottom."""
        x, y, wide, tall = at
        a, b, c, d = inside
        self.pen.rectangle(((x + a * wide) * FINE, (y + b * tall) * FINE, (x + c * wide) * FINE - 1, (y + d * tall) * FINE - 1), color)

    def star(self, at, x: float, y: float, size: float, spin: float) -> None:
        points = []
        for k in range(10):
            r, turn = size / 2 * (0.5 if k % 2 else 1), math.radians(spin) + k * math.pi / 5
            points.append(((at[0] + x + r * math.sin(turn)) * FINE, (at[1] + y - r * math.cos(turn)) * FINE))
        self.pen.polygon(points, GOLD)

    def dot(self, x: float, y: float, r: float) -> None:
        self.pen.ellipse(((x - r) * FINE, (y - r) * FINE, (x + r) * FINE, (y + r) * FINE), GOLD, "#d99a1c", FINE)

    def save(self, path: Path) -> None:
        self.image.resize(SIZE, Image.LANCZOS).save(path)


def limbs(cloth: Cloth, cuff: tuple[float, float], end: float, stars: dict) -> None:
    """Both arms, or both legs: navy down to `end`, with a cuff between two shares of its length."""
    for sides in LIMBS.values():
        for name, at in sides.items():
            if name == "down":
                continue
            cloth.box(at, NAVY, (0, 0, 1, 1 if name == "up" else end))
            if name != "up":
                cloth.box(at, CREAM, (0, cuff[0], 1, cuff[1]))
                for one in stars.get(name, ()):
                    cloth.star(at, *one)


def shirt() -> Cloth:
    cloth = Cloth()
    for at in TORSO.values():
        cloth.box(at, NAVY)
    front, back = TORSO["front"], TORSO["back"]
    for x, y, size, spin in ((25, 36, 30, 10), (103, 88, 28, -14), (28, 98, 22, 24), (104, 34, 21, 8)):
        cloth.star(front, x, y, size, spin), cloth.star(back, 128 - x, y, size, spin)
    cloth.star(back, 64, 66, 36, -8)
    for name in ("right", "left"):
        cloth.star(TORSO[name], 34, 56, 24, 12), cloth.star(TORSO[name], 22, 104, 17, -16)
    # What buttons it up, and a collar with two points.
    x, y = front[0], front[1]
    cloth.box(front, CREAM, (0.445, 0, 0.555, 1))
    for down in (38, 70, 102):
        cloth.dot(x + 64, y + down, 4.6)
    for hand in (-1, 1):
        points = ((64, 2), (64 + hand * 30, 0), (64 + hand * 37, 9), (64 + hand * 14, 25), (64, 9))
        cloth.pen.polygon([((x + a) * FINE, (y + b) * FINE) for a, b in points], CREAM)
    cloth.box(back, CREAM, (0.24, 0, 0.76, 0.06))
    stars = {"front": ((36, 28, 24, 14), (26, 78, 21, -10)), "back": ((28, 34, 22, -12), (36, 82, 22, 10)), "outer": ((30, 22, 25, 8), (36, 66, 20, -14)), "inner": ((32, 58, 20, 6),)}
    limbs(cloth, (0.7, 0.835), 0.835, stars)
    return cloth


def pants() -> Cloth:
    cloth = Cloth()
    for at in TORSO.values():
        cloth.box(at, NAVY)
    stars = {"front": ((24, 30, 25, 14), (40, 72, 21, -10)), "back": ((40, 30, 22, -12), (26, 74, 23, 10)), "outer": ((34, 36, 24, 8), (26, 82, 19, -14)), "inner": ((32, 60, 19, 6),)}
    limbs(cloth, (0.76, 0.88), 1, stars)
    for sides in LIMBS.values():
        cloth.box(sides["down"], CREAM)
    return cloth


def main(out: str) -> None:
    folder = Path(out)
    folder.mkdir(parents=True, exist_ok=True)
    write(folder / "pajamas.glb", {"Cap": cap(), "Tail": tail(), "Slipper": slipper()})
    shirt().save(folder / "shirt.png"), pants().save(folder / "pants.png")


main(sys.argv[1])
