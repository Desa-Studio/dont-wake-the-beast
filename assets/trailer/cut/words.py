"""The words of the trailer as pictures, with the letters docs/pagina.md gives to all that shows the game: Montserrat Black, its colours and its edge."""

import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

EDGE = "#2a1433"
FILLS = {"gold": ("#fff3b0", "#ffb31a"), "red": ("#ffe0d0", "#ff4a3a"), "title": ("#ffffff", "#ffe27a")}
# The bounce the words come in with, in frames of 1/60 s.
POP = 16


def font(size: int) -> ImageFont.FreeTypeFont:
    """As Roblox Studio brings it (SIL OFL)."""
    return ImageFont.truetype(str(sorted(Path.home().glob("AppData/Local/Roblox/Versions/*/content/fonts/Montserrat-Black.ttf"))[0]), size)


def size_for(text: str, room: float, most: int) -> int:
    return int(min(most, 100 * room / font(100).getbbox(text, stroke_width=13)[2]))


def line(text: str, size: int, tone: str) -> Image.Image:
    letters, thick, room = font(size), int(size * 0.13), size // 4
    left, top, right, bottom = letters.getbbox(text, stroke_width=thick)
    layer = Image.new("RGBA", (right - left + 2 * room, bottom - top + 2 * room), (0, 0, 0, 0))
    pen, spot = ImageDraw.Draw(layer), (room - left, room - top)
    for step in range(int(size * 0.09), -1, -1):
        pen.text((spot[0], spot[1] + step), text, EDGE, letters, stroke_width=thick, stroke_fill=EDGE)
    mask = Image.new("L", layer.size, 0)
    ImageDraw.Draw(mask).text(spot, text, 255, letters)
    high, low = (np.array([int(c[i : i + 2], 16) for i in (1, 3, 5)], float) for c in FILLS[tone])
    share = np.clip((np.arange(layer.height) - room - thick) / max(bottom - top - 2 * thick, 1), 0, 1)[:, None]
    tones = np.repeat((high + (low - high) * share)[:, None, :], layer.width, 1).astype(np.uint8)
    layer.paste(Image.fromarray(tones), (0, 0), mask)
    # A thin line of light along the top of each letter.
    lower = mask.transform(mask.size, Image.AFFINE, (1, 0, 0, 0, 1, -size * 0.035))
    lit = np.clip((np.asarray(mask, float) - np.asarray(lower, float)) * 0.8, 0, 255).astype(np.uint8)
    layer.alpha_composite(Image.merge("RGBA", [Image.new("L", layer.size, 255)] * 3 + [Image.fromarray(lit)]))
    return layer


def block(lines: list[tuple[str, int, str]], tilt: float) -> Image.Image:
    """One line over the other, leaning."""
    drawn = [line(*one) for one in lines]
    steps = [int((one.height - lines[i][1] // 2) * 0.86) for i, one in enumerate(drawn)]
    whole = Image.new("RGBA", (max(d.width for d in drawn), sum(steps[:-1]) + drawn[-1].height), (0, 0, 0, 0))
    y = 0
    for one, step in zip(drawn, steps):
        whole.alpha_composite(one, ((whole.width - one.width) // 2, y))
        y += step
    return whole.rotate(tilt, Image.BICUBIC, expand=True)


def title(lines: list[str], room: float, most: int) -> list[tuple[str, int, str]]:
    """The name of the game: its last line fills the room, and the one before it goes small on top."""
    high, low = lines
    size = size_for(low, room, most)
    return [(high, int(size * 0.62), "title"), (low, size, "gold")]


def bounce(frame: int) -> float:
    """The scale at a frame of the entrance: from less than half, a little past its size, and back."""
    t = frame / POP
    return 1 - 0.6 * math.exp(-5.2 * t) * math.cos(7.2 * t)


def placed(picture: Image.Image, screen: tuple[int, int], middle: tuple[float, float], scale: float = 1, alpha: float = 1) -> Image.Image:
    """`picture` on a screen with nothing else, its middle at a share of it."""
    whole = Image.new("RGBA", screen, (0, 0, 0, 0))
    made = picture if scale == 1 else picture.resize((max(1, round(picture.width * scale)), max(1, round(picture.height * scale))), Image.LANCZOS)
    if alpha < 1:
        made = made.copy()
        made.putalpha(made.getchannel("A").point(lambda a: int(a * alpha)))
    whole.paste(made, (round(middle[0] * screen[0] - made.width / 2), round(middle[1] * screen[1] - made.height / 2)))
    # Windows adds an overlay as if its colours came multiplied by its alpha: without this, what is half there comes out white.
    pixels = np.asarray(whole, np.uint16)
    alpha_of = pixels[..., 3:]
    return Image.fromarray(np.concatenate([pixels[..., :3] * alpha_of // 255, alpha_of], axis=2).astype(np.uint8))
