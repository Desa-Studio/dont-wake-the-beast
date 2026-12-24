"""Draws the twelve badge icons, 512 px, from the sheets of the approved beasts, with Pillow. From the root of
the repository: python -X utf8 assets/badges/make-badges.py"""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
OUT = Path(__file__).resolve().parent
SIDE = 512
# Drawn at twice the size and brought down, so that every edge is smooth.
BIG = SIDE * 2
# The colour behind the beasts in the sheets, and how far from it a pixel stops being background.
PAPER = (232, 230, 224)
FORMS = {"Base": 0, "Golden": 1, "Crystal": 2, "Shadow": 3}
POSES = {"awake": 0, "asleep": 1}
# Where the pictures are in mutations.png: the first cell, the step to the next one and its size.
CELL = {"x": 12, "y": 90, "dx": 732, "dy": 758, "w": 722, "h": 700}


def cut(beast: str, form: str = "Base", pose: str = "awake") -> Image.Image:
    """The beast alone, without the paper behind it, cropped to what there is of it."""
    sheet = Image.open(ROOT / f"creatures/approved/{beast}/mutations/mutations.png").convert("RGB")
    left = CELL["x"] + FORMS[form] * CELL["dx"]
    top = CELL["y"] + POSES[pose] * CELL["dy"]
    picture = sheet.crop((left, top, left + CELL["w"], top + CELL["h"]))
    paper = Image.new("RGB", picture.size, PAPER)
    apart = ImageChops.difference(picture, paper).convert("L").point(lambda v: 255 if v > 9 else 0)
    # Only the paper that touches the border goes: a pale facet inside the beast stays.
    walls = Image.new("L", (picture.width + 2, picture.height + 2), 0)
    walls.paste(apart, (1, 1))
    ImageDraw.floodfill(walls, (0, 0), 128)
    mask = walls.point(lambda v: 0 if v == 128 else 255).crop((1, 1, 1 + picture.width, 1 + picture.height))
    mask = mask.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.8))
    beast_only = picture.convert("RGBA")
    beast_only.putalpha(mask)
    return beast_only.crop(mask.getbbox())


def mix(a: tuple[int, int, int], b: tuple[int, int, int], t: float) -> tuple[int, int, int]:
    return tuple(round(p + (q - p) * t) for p, q in zip(a, b))


def disc(radius: float) -> Image.Image:
    mask = Image.new("L", (BIG, BIG), 0)
    middle = BIG / 2
    ImageDraw.Draw(mask).ellipse((middle - radius, middle - radius, middle + radius, middle + radius), fill=255)
    return mask


def field(top: tuple[int, int, int], low: tuple[int, int, int]) -> Image.Image:
    """The background: a gradient, rays from the middle and the studs of the game."""
    image = Image.new("RGB", (BIG, BIG))
    draw = ImageDraw.Draw(image)
    for y in range(BIG):
        draw.line((0, y, BIG, y), fill=mix(top, low, y / BIG))
    rays = Image.new("L", (BIG, BIG), 0)
    pen = ImageDraw.Draw(rays)
    for index in range(12):
        a = math.radians(index * 30 + 6)
        b = a + math.radians(15)
        points = [(BIG / 2, BIG * 0.56)] + [(BIG / 2 + BIG * math.cos(t), BIG * 0.56 + BIG * math.sin(t)) for t in (a, b)]
        pen.polygon(points, fill=46)
    image.paste((255, 255, 255), (0, 0), rays)
    studs = Image.new("L", (BIG, BIG), 0)
    pen = ImageDraw.Draw(studs)
    for x in range(48, BIG, 96):
        for y in range(48, BIG, 96):
            pen.ellipse((x - 25, y - 25, x + 25, y + 25), fill=26)
    image.paste((255, 255, 255), (0, 0), studs)
    return image


def shadow_of(layer: Image.Image, blur: int, dy: int, strength: float) -> Image.Image:
    alpha = ImageChops.offset(layer.getchannel("A"), 0, dy).filter(ImageFilter.GaussianBlur(blur))
    dark = Image.new("RGBA", layer.size, (10, 8, 20, 0))
    dark.putalpha(alpha.point(lambda v: round(v * strength)))
    return dark


def outlined(layer: Image.Image, colour: tuple[int, int, int], width: int) -> Image.Image:
    """`layer` with an outline, so that a dark beast is read at the size of a thumbnail."""
    alpha = layer.getchannel("A")
    fat = alpha.filter(ImageFilter.GaussianBlur(width / 2)).point(lambda v: 255 if v > 24 else 0)
    fat = fat.filter(ImageFilter.GaussianBlur(1.4))
    edge = Image.new("RGBA", layer.size, colour + (0,))
    edge.putalpha(fat)
    return Image.alpha_composite(edge, layer)


def place(picture: Image.Image, width: float, at: tuple[float, float], flip: bool = False) -> Image.Image:
    """`picture`, `width` of the badge wide, with its middle at `at`, on an empty layer."""
    if flip:
        picture = picture.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    scale = BIG * width / picture.width
    size = (round(picture.width * scale), round(picture.height * scale))
    picture = picture.resize(size, Image.Resampling.LANCZOS)
    layer = Image.new("RGBA", (BIG, BIG), (0, 0, 0, 0))
    layer.paste(picture, (round(BIG * at[0] - size[0] / 2), round(BIG * at[1] - size[1] / 2)), picture)
    return layer


def star(at: tuple[float, float], radius: float, fill: tuple[int, int, int], spikes: int = 5, inner: float = 0.46) -> Image.Image:
    layer = Image.new("RGBA", (BIG, BIG), (0, 0, 0, 0))
    points = []
    for index in range(spikes * 2):
        r = BIG * radius * (1 if index % 2 == 0 else inner)
        a = math.radians(-90 + index * 180 / spikes)
        points.append((BIG * at[0] + r * math.cos(a), BIG * at[1] + r * math.sin(a)))
    ImageDraw.Draw(layer).polygon(points, fill=fill + (255,))
    return layer


def badge(name: str, colours: tuple, layers: list[Image.Image], rim: tuple, edge: tuple = (18, 14, 30)) -> None:
    image = field(*colours).convert("RGBA")
    for layer in layers:
        image = Image.alpha_composite(image, shadow_of(layer, 16, 18, 0.55))
        image = Image.alpha_composite(image, outlined(layer, edge, 14))
    # The rim: dark, bright and dark again, inside the circle Roblox cuts.
    ring = Image.new("RGBA", (BIG, BIG), (0, 0, 0, 0))
    middle = BIG / 2
    for radius, colour in ((middle, edge), (middle - 12, rim[1]), (middle - 24, rim[0]), (middle - 46, edge)):
        box = (middle - radius, middle - radius, middle + radius, middle + radius)
        ImageDraw.Draw(ring).ellipse(box, fill=colour + (255,))
    hole = disc(middle - 56)
    ring.putalpha(ImageChops.subtract(ring.getchannel("A"), hole))
    image = Image.alpha_composite(image, ring)
    image.putalpha(disc(middle))
    image.resize((SIDE, SIDE), Image.Resampling.LANCZOS).save(OUT / f"{name}.png", optimize=True)


def facets(points: list[tuple[float, float]], light: tuple, dark: tuple, seed: int) -> Image.Image:
    """A rock of flat facets, lit from the left: a fan of triangles from a point inside `points`."""
    layer = Image.new("RGBA", (BIG, BIG), (0, 0, 0, 0))
    pen = ImageDraw.Draw(layer)
    cx = sum(x for x, _ in points) / len(points) + 0.02
    cy = sum(y for _, y in points) / len(points) - 0.03
    for index, a in enumerate(points):
        b = points[(index + 1) % len(points)]
        side = ((a[0] + b[0]) / 2 - cx) * 2.4 + ((a[1] + b[1]) / 2 - cy) * 1.2
        t = min(1, max(0, 0.5 + side + (((index * 7 + seed) % 5) - 2) * 0.05))
        pen.polygon([(BIG * x, BIG * y) for x, y in (a, b, (cx, cy))], fill=mix(light, dark, t) + (255,))
    return layer


def moon(at: tuple[float, float], radius: float, fill: tuple[int, int, int]) -> Image.Image:
    layer = Image.new("RGBA", (BIG, BIG), (0, 0, 0, 0))
    mask = Image.new("L", (BIG, BIG), 0)
    pen = ImageDraw.Draw(mask)
    x, y, r = BIG * at[0], BIG * at[1], BIG * radius
    pen.ellipse((x - r, y - r, x + r, y + r), fill=255)
    pen.ellipse((x - r * 0.45, y - r * 1.15, x + r * 1.45, y + r * 0.75), fill=0)
    layer.paste(fill + (255,), (0, 0), mask)
    return layer


def ground(top: float, light: tuple, dark: tuple) -> Image.Image:
    return facets([(-0.1, top + 0.05), (0.2, top), (0.45, top + 0.03), (0.75, top - 0.01), (1.1, top + 0.05), (1.1, 1.1), (0.5, 1.15), (-0.1, 1.1)], light, dark, 2)


def tree(x: float, y: float, size: float, light: tuple, dark: tuple) -> Image.Image:
    layer = facets([(x - size * 0.1, y), (x + size * 0.1, y), (x + size * 0.1, y - size * 0.3), (x - size * 0.1, y - size * 0.3)], (150, 100, 62), (92, 58, 34), 1)
    for step in range(2):
        low = y - size * (0.25 + step * 0.42)
        wide = size * (0.46 - step * 0.12)
        cone = facets([(x - wide, low), (x + wide, low), (x, low - size * 0.68)], light, dark, step)
        layer = Image.alpha_composite(layer, cone)
    return layer


def mushroom(x: float, y: float, size: float) -> Image.Image:
    stem = facets([(x - size * 0.14, y), (x + size * 0.14, y), (x + size * 0.1, y - size * 0.6), (x - size * 0.1, y - size * 0.6)], (240, 232, 206), (176, 160, 128), 0)
    cap = facets([(x - size * 0.55, y - size * 0.5), (x + size * 0.55, y - size * 0.5), (x + size * 0.36, y - size * 0.86), (x, y - size), (x - size * 0.36, y - size * 0.86)], (222, 120, 236), (112, 44, 156), 1)
    return Image.alpha_composite(stem, cap)


def mesa(x: float, y: float, wide: float, tall: float) -> Image.Image:
    rock = facets([(x - wide * 0.6, y), (x + wide * 0.6, y), (x + wide * 0.42, y - tall * 0.5), (x + wide * 0.44, y - tall), (x - wide * 0.4, y - tall), (x - wide * 0.44, y - tall * 0.5)], (246, 158, 92), (158, 72, 42), 3)
    band = facets([(x - wide * 0.44, y - tall * 0.62), (x + wide * 0.43, y - tall * 0.62), (x + wide * 0.43, y - tall * 0.74), (x - wide * 0.43, y - tall * 0.74)], (255, 214, 150), (214, 140, 92), 0)
    return Image.alpha_composite(rock, band)


def peak(x: float, y: float, wide: float, tall: float, light: tuple, dark: tuple, cap: tuple | None) -> Image.Image:
    rock = facets([(x - wide, y), (x + wide, y), (x + wide * 0.3, y - tall * 0.66), (x, y - tall), (x - wide * 0.34, y - tall * 0.62)], light, dark, 4)
    if cap is None:
        return rock
    snow = facets([(x - wide * 0.34, y - tall * 0.62), (x - wide * 0.1, y - tall * 0.52), (x + wide * 0.06, y - tall * 0.66), (x + wide * 0.3, y - tall * 0.66), (x, y - tall)], cap[0], cap[1], 1)
    return Image.alpha_composite(rock, snow)


def lava(x: float, y: float, size: float) -> Image.Image:
    layer = Image.new("RGBA", (BIG, BIG), (0, 0, 0, 0))
    for dx, dy, r in ((-0.3, -0.25, 0.16), (0.02, -0.5, 0.2), (0.34, -0.22, 0.14), (-0.12, -0.72, 0.1), (0.24, -0.62, 0.09)):
        cx, cy, radius = x + dx * size, y + dy * size, r * size
        points = [(cx + radius * math.cos(math.radians(a)), cy + radius * math.sin(math.radians(a))) for a in range(0, 360, 60)]
        layer = Image.alpha_composite(layer, facets(points, (255, 236, 120), (255, 96, 24), round(r * 100)))
    return layer


def crown(at: tuple[float, float], size: float) -> Image.Image:
    x, y = at
    points = [(-0.5, 0.3), (-0.56, -0.3), (-0.24, 0.02), (0, -0.46), (0.24, 0.02), (0.56, -0.3), (0.5, 0.3)]
    layer = facets([(x + px * size, y + py * size) for px, py in points], (255, 240, 130), (232, 140, 20), 0)
    pen = ImageDraw.Draw(layer)
    for px, colour in ((-0.28, (255, 70, 110)), (0, (70, 190, 255)), (0.28, (255, 70, 110))):
        cx, cy, r = BIG * (x + px * size), BIG * (y + 0.16 * size), BIG * size * 0.075
        pen.polygon([(cx, cy - r), (cx + r, cy), (cx, cy + r), (cx - r, cy)], fill=colour + (255,))
    return layer


def letters(at: tuple[float, float], size: float, turn: float) -> Image.Image:
    """A Z made of three strokes: somebody sleeps."""
    layer = Image.new("RGBA", (BIG, BIG), (0, 0, 0, 0))
    x, y, s = BIG * at[0], BIG * at[1], BIG * size
    pen = ImageDraw.Draw(layer)
    path = [(x - s / 2, y - s / 2), (x + s / 2, y - s / 2), (x - s / 2, y + s / 2), (x + s / 2, y + s / 2)]
    pen.line(path, fill=(255, 255, 255, 255), width=round(s * 0.24), joint="curve")
    return layer.rotate(turn, center=(x, y), resample=Image.Resampling.BICUBIC)


GOLD = ((255, 222, 92), (222, 140, 22))
SILVER = ((232, 240, 250), (138, 156, 184))


def main() -> None:
    snoozer, dozer, horn, thunder = "meadow_common", "meadow_uncommon", "meadow_rare", "meadow_epic"
    badge("FirstBeast", ((150, 226, 104), (44, 132, 62)), [place(cut(snoozer, pose="asleep"), 0.72, (0.5, 0.55))], SILVER)
    badge("FirstRebirth", ((255, 176, 72), (214, 62, 40)), [place(cut(horn), 0.74, (0.5, 0.53))], GOLD)
    badge("FullPen", ((120, 206, 255), (30, 104, 214)), [
        place(cut(horn), 0.46, (0.5, 0.33)),
        place(cut(dozer), 0.42, (0.29, 0.53), flip=True),
        place(cut(thunder), 0.44, (0.72, 0.55)),
        place(cut(snoozer), 0.44, (0.5, 0.72)),
    ], GOLD)
    badge("FirstCrystal", ((196, 246, 255), (48, 150, 224)), [place(cut(snoozer, "Crystal"), 0.76, (0.5, 0.54))], SILVER)
    badge("FirstShadow", ((186, 128, 255), (62, 26, 128)), [place(cut(thunder, "Shadow"), 0.76, (0.5, 0.53))], SILVER, (232, 214, 255))
    badge("AllBeasts", ((255, 240, 140), (240, 150, 24)), [
        place(cut(thunder, "Golden"), 0.44, (0.5, 0.36)),
        place(cut(dozer, "Crystal"), 0.4, (0.29, 0.58), flip=True),
        place(cut(horn, "Shadow"), 0.42, (0.71, 0.6)),
        star((0.5, 0.79), 0.12, (255, 255, 255)),
    ], GOLD)
    # The biomes: the way in, and a beast of ours that looks at it.
    green, deep = (120, 176, 84), (44, 84, 52)
    badge("OpenSwamp", ((176, 226, 160), (54, 116, 104)), [
        mushroom(0.26, 0.68, 0.46), mushroom(0.77, 0.64, 0.34), ground(0.68, green, deep),
        place(cut(dozer), 0.42, (0.56, 0.66)),
    ], SILVER)
    badge("OpenCanyon", ((255, 222, 140), (250, 146, 74)), [
        mesa(0.27, 0.72, 0.32, 0.46), mesa(0.76, 0.72, 0.28, 0.34), ground(0.7, (240, 170, 104), (176, 92, 54)),
        place(cut(horn), 0.42, (0.52, 0.67)),
    ], SILVER)
    badge("OpenFrost", ((206, 236, 255), (84, 152, 226)), [
        peak(0.3, 0.74, 0.3, 0.52, (150, 190, 232), (70, 104, 164), ((255, 255, 255), (204, 226, 246))),
        peak(0.74, 0.74, 0.26, 0.4, (150, 190, 232), (70, 104, 164), ((255, 255, 255), (204, 226, 246))),
        ground(0.7, (255, 255, 255), (176, 206, 238)), place(cut(thunder), 0.42, (0.52, 0.67)),
    ], SILVER)
    badge("OpenVolcano", ((255, 150, 70), (120, 28, 40)), [
        lava(0.5, 0.42, 0.36), facets([(0.08, 0.76), (0.92, 0.76), (0.62, 0.34), (0.38, 0.34)], (122, 92, 100), (52, 34, 44), 2),
        facets([(0.4, 0.34), (0.6, 0.34), (0.57, 0.46), (0.53, 0.6), (0.5, 0.44), (0.45, 0.52)], (255, 226, 96), (255, 98, 26), 1),
        ground(0.72, (108, 84, 92), (48, 34, 44)), place(cut(snoozer), 0.42, (0.5, 0.7)),
    ], GOLD)
    badge("FirstLegendary", ((255, 226, 104), (236, 118, 24)), [
        place(cut(horn, "Golden"), 0.7, (0.5, 0.57)), crown((0.6, 0.33), 0.22),
    ], GOLD)
    badge("GiantCalmed", ((92, 88, 190), (26, 24, 78)), [
        moon((0.27, 0.25), 0.11, (255, 240, 176)), place(cut(snoozer, pose="asleep"), 0.8, (0.52, 0.56)),
        ground(0.76, (92, 150, 96), (34, 74, 70)), tree(0.23, 0.84, 0.2, (110, 190, 104), (36, 98, 72)),
        tree(0.79, 0.85, 0.24, (110, 190, 104), (36, 98, 72)), tree(0.62, 0.89, 0.16, (110, 190, 104), (36, 98, 72)),
        letters((0.6, 0.21), 0.1, -10), letters((0.71, 0.15), 0.06, 8),
    ], GOLD)


if __name__ == "__main__":
    main()
