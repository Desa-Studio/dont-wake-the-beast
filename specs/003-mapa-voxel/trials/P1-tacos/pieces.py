"""Trial P1 (throwaway): an oak and a one-colour roof in 1-stud cubes, with a stud on every top face.

    py pieces.py <out folder>

Writes stud.png (8 x 8 studs, ours), pieces.npz, pieces.glb and preview.png, and prints the
triangles of the oak for three ways of colouring it. Our axes: x, y up, front at -z, 1 = 1 stud.
"""
import math
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
sys.path.insert(0, str(ROOT / "creatures"))
from gen.blender import run  # noqa: E402

TILE = 8  # studs the texture covers, each way
FLAT = (0.5 / 64, 0.5 / 64)  # a texel between studs: what a side face shows
LEAF = ((79, 157, 56), (105, 187, 69), (142, 220, 92))
BARK = ((122, 80, 48), (107, 69, 40))


def stud_tile(size: int = 512) -> Image.Image:
    """White, to multiply a colour by: only the rim and the shade of each stud are darker."""
    image = Image.new("L", (size, size), 255)
    draw, cell = ImageDraw.Draw(image), size // TILE
    for i in range(TILE):
        for j in range(TILE):
            x, y, a, b = i * cell, j * cell, cell // 4, cell - cell // 4
            draw.rectangle((x + a + 4, y + a + 4, x + b + 5, y + b + 5), fill=205)
            draw.rectangle((x + a, y + a, x + b, y + b), fill=255, outline=178, width=3)
    return image.convert("RGB")


def axes(low, high):
    return np.meshgrid(*(np.arange(a, b) + 0.5 for a, b in zip(low, high)), indexing="ij")


def patches(shape, seed: int, step: int) -> np.ndarray:
    """0..1 noise that is the same over blocks of `step` cells."""
    coarse = np.random.default_rng(seed).random([s // step + 2 for s in shape])
    return coarse[np.ix_(*(np.arange(s) // step for s in shape))]


def oak(step: int, by_height: bool):
    """The cells of the oak as palette indices, -1 where empty."""
    low, high = (-13, -1, -13), (13, 28, 13)
    x, y, z = axes(low, high)
    cells = np.full(x.shape, -1)
    noise = patches(x.shape, 7, step)
    radius = 2.6 - 0.07 * np.clip(y, 0, 14)
    trunk = (x**2 + z**2 < radius**2) & (y < 14)
    cells[trunk] = 3 + (noise[trunk] > 0.6)
    balls = [(0, 18, 0, 7.4), (1, 23, -1, 4.6)]
    balls += [(6 * math.cos(a), 15.5 + a % 2, 6 * math.sin(a), 4.8) for a in (0.3, 1.9, 3.4, 5.0)]
    for cx, cy, cz, r in balls:
        inside = (x - cx) ** 2 + ((y - cy) / 0.85) ** 2 + (z - cz) ** 2 < r * r
        lift = (y - cy) / r + (0 if by_height else (noise - 0.5) * 0.9)
        cells[inside] = np.where(lift < -0.2, 0, np.where(lift < 0.35, 1, 2))[inside]
    return cells, low, LEAF + BARK


def roof():
    low, high = (-7, 0, -6), (7, 7, 6)
    x, y, z = axes(low, high)
    shell = (abs(z) < 6.5 - np.floor(y)) & (abs(z) > 3.5 - np.floor(y))
    return np.where(shell, 0, -1), low, ((255, 255, 255),)


def merged(plane: np.ndarray):
    """The rectangles that cover `plane`, a grid of colours with -1 for nothing."""
    left = plane.copy()
    for i in range(left.shape[0]):
        for j in range(left.shape[1]):
            color = left[i, j]
            if color < 0:
                continue
            w = 1
            while j + w < left.shape[1] and left[i, j + w] == color:
                w += 1
            h = 1
            while i + h < left.shape[0] and (left[i + h, j : j + w] == color).all():
                h += 1
            left[i : i + h, j : j + w] = -1
            yield i, j, h, w, color


def mesh(cells: np.ndarray, low, palette):
    padded = np.pad(cells, 1, constant_values=-1)
    points, uvs, colors, triangles = [], [], [], []
    for axis in range(3):
        u, v = [k for k in range(3) if k != axis]
        for side in (1, -1):
            beyond = np.roll(padded, -side, axis)[1:-1, 1:-1, 1:-1]
            shown = np.moveaxis(np.where(beyond < 0, cells, -1), axis, 0)
            for depth, plane in enumerate(shown):
                for i, j, h, w, color in merged(plane):
                    corners = np.zeros((4, 3))
                    corners[:, axis] = depth + (side > 0)
                    corners[:, u] = (i, i + h, i + h, i)
                    corners[:, v] = (j, j, j + w, j + w)
                    corners += low
                    top = axis == 1 and side > 0
                    first = len(points)
                    points.extend(corners)
                    uvs.extend(corners[:, [0, 2]] / TILE if top else [FLAT] * 4)
                    colors.extend([palette[color]] * 4)
                    # u x v points along +axis for x and z, and along -axis for y.
                    out = (side > 0) == (axis != 1)
                    order = (0, 1, 2, 3) if out else (0, 3, 2, 1)
                    a, b, c, d = (first + k for k in order)
                    triangles.extend([(a, b, c), (a, c, d)])
    return np.array(points), np.array(uvs), np.array(colors, np.uint8), np.array(triangles)


def main(out: Path) -> None:
    out.mkdir(parents=True, exist_ok=True)
    stud_tile().save(out / "stud.png")
    for name, step, by_height in (
        ("a tone per cube", 1, False),
        ("tones in blocks of 3", 3, False),
        ("tones by height", 3, True),
    ):
        cells, low, palette = oak(step, by_height)
        print(f"oak, {name}: {len(mesh(cells, low, palette)[3])} triangles, {(cells >= 0).sum()} cubes")
    made = {"Oak": mesh(*oak(3, True)), "Roof": mesh(*roof())}
    arrays = {"names": np.array(list(made))}
    for name, (points, uvs, colors, triangles) in made.items():
        size = np.ptp(points, axis=0)
        print(f"{name}: {len(triangles)} triangles, {size[0]:g} x {size[1]:g} x {size[2]:g} studs")
        arrays |= {f"{name}/positions": points, f"{name}/uvs": uvs}
        arrays |= {f"{name}/colors": colors, f"{name}/triangles": triangles}
    np.savez(out / "pieces.npz", **arrays)
    files = [out / "pieces.glb", out / "preview.png"]
    run(HERE / "bpy_pieces.py", [str(out / n) for n in ("pieces.npz", "stud.png", *files)], 60, files)


main(Path(sys.argv[1]))
