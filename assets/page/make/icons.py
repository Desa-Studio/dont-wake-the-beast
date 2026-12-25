"""The three proposals for the icon. From the root: py assets/page/make/icons.py <name> [samples]"""

import sys

import numpy as np
from PIL import Image

from hero import SHH
from kit import WORK, Scene, at, grade, halo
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
    """A: the Thundernap is a mountain in the night, and before it somebody in pajamas asks YOU to be quiet."""
    scene = Scene()
    meadow_ground(scene)
    beast = at(x=-3.1, z=2.0, yaw=9, scale=1.9)
    scene.beast("meadow_epic", beast, strength=2.6)
    scene.player(at(x=1.55, z=-13.0, yaw=14), {**SHH, "Head": (4, -10, 6), "ArmL": (-14, 0, -5), "ElbowL": (8, 0, 0)})
    scene.snore((-2.3, 8.7, -4), size=0.78)
    scene.lamp("AREA", (-7, 5, -14), 1500, "#ffe2c4", to=(-4.5, 3, -4), size=4)  # on its face
    scene.lamp("SUN", (6, 9, -8), 4.2, "#c3c8ff", size=6)
    scene.lamp("AREA", (-2, 13, 17), 4200, "#ff8fd0", to=(0, 4, 0), size=9)
    scene.lamp("AREA", (6, 8, -7), 900, "#ffb45e", to=(1.3, 5, -13), size=3)  # its edge, warm against the night
    scene.lamp("AREA", (-2, 7, -20), 420, "#fff0e0", to=(1.3, 5, -13), size=3)
    scene.lamp("POINT", (2, 9, -7), 700, "#3aa8ff")
    picture, glow = scene.paint(
        "icon-a", (size, size), {"eye": (0.1, 3.7, -21), "to": (-0.4, 5.9, 0), "lens": 49},
        [(0, "#2a1a5e"), (0.5, "#4a35a0"), (1, "#20124a")], samples, clear=True, air=0.6,
    )  # fmt: skip
    sky = backdrop(size, "#1b1147", "#6a3fd0", "#ff9ad5", (0.5, 0.6))
    sky.alpha_composite(picture)
    return grade(halo(sky, glow), dim=0.3)


HUG = {
    "Hips": (8, 0, 0), "Chest": (-10, 0, 0), "Head": (6, -44, 4),
    "LegL": (52, 0, 0), "KneeL": (-76, 0, 0), "FootL": (-34, 0, 0),
    "LegR": (-12, 0, 0), "KneeR": (-14, 0, 0), "FootR": (-50, 0, 0),
    "ArmL": (14, 0, -4), "ElbowL": (66, 0, 0), "HandL": (24, 0, 0),
    "ArmR": (14, 0, 4), "ElbowR": (66, 0, 0), "HandR": (24, 0, 0),
}  # fmt: skip


def armful(samples: int, size=1024) -> Image.Image:
    """B: the trip home on tiptoe, with a beast far too big in the arms."""
    scene = Scene()
    meadow_ground(scene)
    scene.player(at(x=2.3, z=0.6, yaw=58), HUG, "slowly")
    beast = at(x=-1.0, y=2.95, z=0.9, yaw=-6, scale=0.84, pitch=-5)
    scene.beast("meadow_epic", beast, strength=1.6)
    scene.snore((-2.75, 6.3, -1.5), size=0.36, color="#ffffff")
    scene.lamp("AREA", (-3, 2.5, -9), 500, "#fff4e4", to=(-1, 3.6, -2), size=3)  # on its face
    scene.lamp("POINT", (-2.5, 8.8, -1), 200, "#3aa8ff")
    scene.lamp("AREA", (-3.5, 3, -11), 620, "#fff4e4", to=(-1, 4.4, -2), size=3)
    scene.lamp("SUN", (5, 9, -8), 2.9, "#fff0d2", size=5)
    scene.lamp("AREA", (-7, 7, 9), 900, "#fff3a0", to=(0, 3, 0), size=5)
    scene.lamp("AREA", (6, 5, -12), 800, "#fff2e4", to=(2.3, 3, 0.6), size=7)
    picture, glow = scene.paint(
        "icon-b", (size, size), {"eye": (0.6, 1.8, -15), "to": (0.1, 4.05, 0), "lens": 61},
        [(0, "#7fb35a"), (0.5, "#bfe6ff"), (1, "#5aaef0")], samples, clear=True, air=0.8,
    )  # fmt: skip
    sky = backdrop(size, "#ff9a1f", "#ffd23a", "#fffbd6", (0.52, 0.42), (0.4, 0.4), rays=14, share=0.8)
    sky.alpha_composite(picture)
    return grade(halo(sky, glow), dim=0.2)


def crowd(samples: int, size=1024) -> Image.Image:
    """C: a whole field of beasts asleep, of all colours, and somebody on tiptoe among them."""
    scene = Scene()
    meadow_ground(scene)
    for name, mutation, x, z, yaw, scale in (
        ("meadow_epic", None, -2.0, 7.0, 6, 2.0), ("meadow_rare", "Golden", -2.35, -6.4, 16, 1.3),
        ("meadow_common", "Crystal", 5.0, -5.0, -24, 1.5),
    ):  # fmt: skip
        scene.beast(name, at(x=x, z=z, yaw=yaw, scale=scale), mutation, strength=1.4)
    pose = {
        "Hips": (-6, 0, 0), "Chest": (-8, 0, 0), "Head": (6, 0, -8),
        "LegL": (46, 0, -4), "KneeL": (-70, 0, 0), "FootL": (-4, 0, 0),
        "LegR": (-4, 0, 4), "KneeR": (-12, 0, 0), "FootR": (-26, 0, 0),
        "ArmL": (-6, 0, -34), "ElbowL": (16, 0, 0), "ArmR": (10, 0, 34), "ElbowR": (20, 0, 0),
    }  # fmt: skip
    scene.player(at(x=1.5, z=-10.2, yaw=6), pose, "slowly")
    scene.snore((-3.6, 9.4, 1), size=0.9)
    scene.lamp("SUN", (7, 9, -9), 3.0, "#ffe6cc", size=5)
    scene.lamp("AREA", (-8, 20, 24), 9000, "#ff8a4a", to=(0, 4, 0), size=8)
    scene.lamp("AREA", (5, 7, -20), 900, "#fff0dc", to=(0, 3, -7), size=5)
    scene.lamp("AREA", (6, 9, -4), 700, "#ffc070", to=(1.5, 4, -10.2), size=3)
    picture, glow = scene.paint(
        "icon-c", (size, size), {"eye": (0.2, 3.4, -21), "to": (-0.1, 4.6, 0), "lens": 46},
        [(0, "#6a4a8a"), (0.5, "#ff9a7a"), (1, "#3a3a90")], samples, clear=True, air=0.7,
    )  # fmt: skip
    sky = backdrop(size, "#4a1a8a", "#ff5a6a", "#ffd25a", (0.5, 0.5), (0.5, 0.36))
    sky.alpha_composite(picture)
    return grade(halo(sky, glow), dim=0.22)


ICONS = {"a": storm, "b": armful, "c": crowd}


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


if __name__ == "__main__":
    main(*sys.argv[1:])
