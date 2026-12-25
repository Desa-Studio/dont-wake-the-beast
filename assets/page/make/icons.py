"""The icon. From the root: py assets/page/make/icons.py a [samples]
The user picked A on 2026-12-24; B and C, which lost, are in 6471831f."""

import sys

import numpy as np
from PIL import Image

from hero import SHH
from kit import WORK, Scene, at, grade, halo
from mapgen.pieces import meadow
from kit import drawn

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
    """The Thundernap is a mountain in the night, and before it somebody in pajamas asks YOU to be quiet."""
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


ICONS = {"a": storm}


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
