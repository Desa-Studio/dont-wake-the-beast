"""The three proposals for the icon. From the root: py assets/page/make/icons.py <name> [samples]"""

import sys

import numpy as np
from PIL import Image

from kit import CORAL, MINT, SUNNY, WORK, Scene, at, grade, halo
from mapgen.pieces import meadow
from kit import drawn

TIPTOE = {
    "Hips": (-6, 0, 0), "Chest": (-10, 0, 0), "Head": (6, 0, 0),
    "LegL": (52, 0, 0), "KneeL": (-78, 0, 0), "FootL": (-30, 0, 0),
    "LegR": (-8, 0, 0), "KneeR": (-14, 0, 0), "FootR": (-48, 0, 0),
    "ArmL": (30, 0, -52), "ElbowL": (62, 0, 0), "ArmR": (58, 0, 14), "ElbowR": (100, 0, -30),
}  # fmt: skip


def rgb(color: str) -> np.ndarray:
    return np.array([int(color[i : i + 2], 16) for i in (1, 3, 5)], float)


def backdrop(size, high, low, glow, middle=(0.5, 0.55), wide=(0.42, 0.36), rays=0, share=0.9) -> Image.Image:
    """A flat sky with a light behind the beast, and with `rays` that come out of it."""
    y, x = np.mgrid[0:size, 0:size] / size
    base = rgb(high) + (rgb(low) - rgb(high)) * np.clip(y / 0.8, 0, 1)[..., None]
    if rays:
        turn = np.arctan2(y - middle[1], x - middle[0]) / (2 * np.pi) * rays
        edge = np.clip((np.abs((turn % 1) - 0.5) - 0.25) * size / rays * 0.3, -0.5, 0.5) + 0.5
        far = np.clip(np.hypot(x - middle[0], y - middle[1]) / 0.8, 0, 1)
        base = base + (255 - base) * (edge * 0.26 * (1 - far * 0.5))[..., None]
    near = np.exp(-(((x - middle[0]) / wide[0]) ** 2 + ((y - middle[1]) / wide[1]) ** 2))[..., None]
    base = base + (rgb(glow) - base) * near * share
    return Image.fromarray(np.clip(base, 0, 255).astype(np.uint8)).convert("RGBA")


def meadow_ground(scene: Scene, radius=60) -> None:
    pieces = {p.name: p for p in meadow.PIECES}
    made = drawn([pieces["MeadowFloorNear"]])
    scene.pieces(made, [{"mesh": "MeadowFloorNear", "at": (0, 0, 0)}], at(z=100))


def storm(samples: int, size=1024) -> Image.Image:
    """A: the Thundernap is a mountain in the night, and somebody walks past its nose."""
    scene = Scene()
    meadow_ground(scene)
    beast = at(x=-0.5, z=2.6, yaw=40, scale=2.25)
    scene.beast("meadow_epic", beast, strength=2.6)
    scene.player(at(x=2.95, z=-8.6, yaw=46), "shh", SUNNY, {**TIPTOE, "Head": (2, -34, 0)})
    scene.lamp("SUN", (6, 9, -8), 4.2, "#c3c8ff", size=6)
    scene.lamp("AREA", (-2, 13, 17), 4200, "#ff8fd0", to=(0, 4, 0), size=9)
    scene.lamp("AREA", (10, 7, -14), 900, "#ffd9a0", to=(3.4, 3, -8.6), size=3)
    scene.lamp("AREA", (1, 4, -16), 520, "#fff0e0", to=(3.4, 4, -8.6), size=2)
    scene.lamp("POINT", (2, 9, -7), 700, "#3aa8ff")
    picture, glow = scene.paint(
        "icon-a", (size, size), {"eye": (0.1, 1.7, -21), "to": (0.0, 5.3, 0), "lens": 49},
        [(0, "#2a1a5e"), (0.5, "#4a35a0"), (1, "#20124a")], samples, clear=True, air=0.6,
    )  # fmt: skip
    sky = backdrop(size, "#1b1147", "#6a3fd0", "#ff9ad5", (0.5, 0.6))
    sky.alpha_composite(picture)
    return grade(halo(sky, glow), dim=0.3)


HUG = {
    "Hips": (8, 0, 0), "Chest": (-10, 0, 0), "Head": (8, -30, 6),
    "LegL": (52, 0, 0), "KneeL": (-76, 0, 0), "FootL": (-34, 0, 0),
    "LegR": (-12, 0, 0), "KneeR": (-14, 0, 0), "FootR": (-50, 0, 0),
    "ArmL": (14, 0, -4), "ElbowL": (66, 0, 0), "HandL": (24, 0, 0),
    "ArmR": (14, 0, 4), "ElbowR": (66, 0, 0), "HandR": (24, 0, 0), "Reach": 0.9,
}  # fmt: skip


def armful(samples: int, size=1024) -> Image.Image:
    """B: the trip home on tiptoe, with a beast far too big in the arms."""
    scene = Scene()
    meadow_ground(scene)
    scene.player(at(x=2.3, z=0.6, yaw=62), "strain", CORAL, HUG)
    beast = at(x=-1.0, y=2.95, z=0.9, yaw=-6, scale=0.84, pitch=-5)
    scene.beast("meadow_epic", beast, strength=1.6)
    scene.bubble(scene.snout("meadow_epic", beast) + (-1.75, 0.55, -0.3), 0.6)
    scene.lamp("POINT", (-2.5, 8.8, -1), 200, "#3aa8ff")
    scene.lamp("AREA", (-3.5, 3, -11), 620, "#fff4e4", to=(-1, 4.4, -2), size=3)
    scene.lamp("SUN", (5, 9, -8), 2.9, "#fff0d2", size=5)
    scene.lamp("AREA", (-7, 7, 9), 900, "#fff3a0", to=(0, 3, 0), size=5)
    scene.lamp("AREA", (6, 4, -11), 260, "#ffe6d0", to=(0, 3, 0), size=6)
    picture, glow = scene.paint(
        "icon-b", (size, size), {"eye": (0.6, 1.8, -15), "to": (0.2, 3.85, 0), "lens": 68},
        [(0, "#7fb35a"), (0.5, "#bfe6ff"), (1, "#5aaef0")], samples, clear=True, air=0.8,
    )  # fmt: skip
    sky = backdrop(size, "#ff9a1f", "#ffd23a", "#fffbd6", (0.52, 0.42), (0.4, 0.4), rays=14, share=0.8)
    sky.alpha_composite(picture)
    return grade(halo(sky, glow), dim=0.2)


def hush(samples: int, size=1024) -> Image.Image:
    """C: a face as big as a house, and somebody before it who asks YOU to be quiet."""
    scene = Scene()
    meadow_ground(scene)
    beast = at(x=-1.6, z=12.5, yaw=-6, scale=4.3)
    scene.beast("meadow_rare", beast, strength=0.8)
    pose = {
        "Hips": (-4, 0, 0), "Chest": (-8, 0, 0), "Head": (8, 0, -6),
        "LegL": (40, 0, -4), "KneeL": (-74, 0, 0), "FootL": (-30, 0, 0),
        "LegR": (-4, 0, 4), "KneeR": (-12, 0, 0), "FootR": (-50, 0, 0),
        "ArmL": (10, 0, -66), "ElbowL": (20, 0, -30), "ArmR": (70, 60, 0), "ElbowR": (92, 0, 0), "HandR": (12, 0, 0), "PointR": True,
    }  # fmt: skip
    scene.player(at(x=2.5, z=-8.6, yaw=-8), "shh", MINT, pose)
    nose = scene.snout("meadow_rare", beast)
    scene.bubble(nose + (-6.6, 1.6, 1.0), 1.75)
    scene.lamp("SUN", (7, 9, -9), 2.6, "#ffd6b0", size=5)
    scene.lamp("AREA", (-8, 20, 24), 9000, "#ff6a3a", to=(0, 4, 0), size=8)
    scene.lamp("AREA", (6, 5, -17), 520, "#fff0dc", to=(2.5, 3, -8), size=3)
    scene.lamp("POINT", (nose[0] - 0.5, 12, nose[2] - 3), 1500, "#ff9130", size=1.5)
    scene.lamp("AREA", (-9, 4, -14), 1500, "#ffb0a0", to=(-3, 5, 2), size=5)
    picture, glow = scene.paint(
        "icon-c", (size, size), {"eye": (0.2, 1.7, -21), "to": (-0.3, 5.6, 0), "lens": 46},
        [(0, "#4a2348"), (0.5, "#c0506a"), (1, "#3a1a50")], samples, clear=True, air=0.6,
    )  # fmt: skip
    sky = backdrop(size, "#4a1a6a", "#ff5a4a", "#ffd25a", (0.5, 0.55), (0.5, 0.36))
    sky.alpha_composite(picture)
    return grade(halo(sky, glow), dim=0.28)


ICONS = {"a": storm, "b": armful, "c": hush}


def main(names: str, samples: str = "0") -> None:
    for name in names:
        show(name, ICONS[name](int(samples), *(() if int(samples) else (512,))))


def show(name: str, made: Image.Image) -> None:
    """The icon at its size and, beside it, as small as Roblox shows it."""
    out = WORK / "icons"
    out.mkdir(parents=True, exist_ok=True)
    made.resize((512, 512), Image.LANCZOS).save(out / f"{name}.png")
    small = Image.new("RGB", (512 + 170, 512), "#191b1f")
    small.paste(made.resize((512, 512), Image.LANCZOS), (0, 0))
    for y, side in ((20, 150), (190, 100), (310, 50)):
        small.paste(made.resize((side, side), Image.LANCZOS), (522, y))
    small.save(out / f"{name}-look.png")
    print(out / f"{name}-look.png")


main(*sys.argv[1:])
