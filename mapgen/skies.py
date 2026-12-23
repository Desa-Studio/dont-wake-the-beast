"""The sky of each stage: a gradient with flat voxel clouds, as six faces of a box. The clouds repeat every
quarter of a turn and in a mirror, so one picture does for the four sides and the seams always meet. None is overhead.

`py -m mapgen.skies` writes out/skies/<name>-{side,up,down}.png."""

from __future__ import annotations

from pathlib import Path

import numpy as np
from PIL import Image

from .mesher import rgb

OUT = Path(__file__).parent / "out" / "skies"
SIZE = 1024
# How high the clouds are, in cubes of theirs, and how wide the pattern is before it repeats.
HIGH, WIDE = 15.0, 64
# Name: horizon, middle, top, cloud, its shade and how much of the sky it covers.
SKIES = {
    "day": ("#d6eefc", "#86c4f4", "#4a92e4", "#ffffff", "#e2eefa", 0.17),
    "swamp": ("#b4dcb8", "#74ab9c", "#3a7078", "#a5d0b4", "#8dbca6", 0.15),
    "canyon": ("#ffdca6", "#e3bd9f", "#7699d2", "#fff0d2", "#f6d3a6", 0.13),
    "frost": ("#d5dafc", "#8fa6ea", "#33559f", "#eef2ff", "#cdd8fb", 0.14),
    "volcano": ("#ffbd92", "#cf7f86", "#5d437f", "#8a5664", "#74485c", 0.2),
}


def _pattern(cover: float) -> np.ndarray:
    """Which cubes of the layer of clouds are there: blobs, the same in the eight parts of the plane."""
    rng = np.random.default_rng(11)
    rough = rng.random((WIDE, WIDE))
    smooth = rough.copy()
    for _ in range(2):
        smooth = sum(np.roll(smooth, (a, b), (0, 1)) for a in (-1, 0, 1) for b in (-1, 0, 1)) / 9
    smooth = smooth + smooth.T  # the mirror along the diagonal is the quarter of a turn
    there = smooth > np.quantile(smooth, 1 - cover)
    there[:2] = there[:, :2] = False  # none across the mirrors, where it would show
    return there


def _colors(x: np.ndarray, y: np.ndarray, z: np.ndarray, name: str) -> np.ndarray:
    """The colour of the sky looking along (x, y, z), of length 1."""
    low, middle, top, cloud, shade, cover = SKIES[name]
    share = np.clip(y, 0, 1)[..., None]
    low, middle, top = (np.array(rgb(c), float) for c in (low, middle, top))
    near, far = np.clip(share / 0.32, 0, 1), np.clip((share - 0.32) / 0.68, 0, 1)
    out = (low + (middle - low) * near) * (share <= 0.32) + (middle + (top - middle) * far) * (share > 0.32)
    if name == "frost":
        cells = np.floor(np.stack([abs(x), abs(z)], -1) / np.maximum(y, 0.05)[..., None] * 60)
        spark = np.sin(cells.min(-1) * 12.9898 + cells.max(-1) * 78.233) * 43758.5453
        stars = ((spark - np.floor(spark)) > 0.997) & (y > 0.4)
        out[stars] = 255
    pattern = _pattern(cover)
    reach = HIGH / np.maximum(y, 0.02)
    a, b = np.floor(abs(x) * reach).astype(int), np.floor(abs(z) * reach).astype(int)
    seen = pattern[a % WIDE, b % WIDE] & (y > 0.12) & (y < 0.6)
    # The side of a cloud shows where the next cube towards the eye is empty.
    side = HIGH * 0.965 / np.maximum(y, 0.02)
    a2, b2 = np.floor(abs(x) * side).astype(int), np.floor(abs(z) * side).astype(int)
    edge = pattern[a2 % WIDE, b2 % WIDE] & ~seen & (y > 0.12) & (y < 0.6)
    thin = np.clip((y - 0.12) / 0.16, 0, 1)[..., None] * 0.85  # they melt into the haze
    for mask, color in ((seen, cloud), (edge, shade)):
        paint = np.array(rgb(color), float)
        out = np.where(mask[..., None], out + (paint - out) * thin, out)
    return out


def faces(name: str) -> dict[str, Image.Image]:
    steps = (np.arange(SIZE) + 0.5) / SIZE * 2 - 1
    across, down = np.meshgrid(steps, steps)
    one = np.ones_like(across)

    def picture(x: np.ndarray, y: np.ndarray, z: np.ndarray) -> Image.Image:
        length = np.sqrt(x * x + y * y + z * z)
        colors = _colors(x / length, y / length, z / length, name)
        return Image.fromarray(np.clip(colors, 0, 255).astype(np.uint8))

    return {
        "side": picture(across, -down, one),
        "up": picture(across, one, down),
        "down": Image.new("RGB", (64, 64), SKIES[name][0]),
    }


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for name in SKIES:
        for face, image in faces(name).items():
            image.save(OUT / f"{name}-{face}.png")
    print(OUT)


if __name__ == "__main__":
    main()
