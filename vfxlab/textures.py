"""Draws the textures of our effects, white on transparent, so that `Color` paints them, and puts them on a page.

    py vfxlab/textures.py <folder>

Everything is made of distances and noise with a fixed seed: the same file comes out every time, and nothing is
taken from anybody. Alone they are 256 px; the sheets have 4 x 4 frames in 512 px, with air round each one.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

SIZE, FRAMES, OVER = 256, 4, 2


def grid(size):
    axis = (np.arange(size) + 0.5) / size * 2 - 1
    return np.meshgrid(axis, axis)


def step(low, high, value):
    way = np.clip((value - low) / (high - low), 0, 1)
    return way * way * (3 - 2 * way)


def noise(size, cells, seed):
    """Smooth noise from 0 to 1 that repeats at its edges, in three octaves."""
    total, weight = np.zeros((size, size)), 0
    for octave in range(3):
        count, share = cells * 2**octave, 0.5**octave
        knots = np.random.default_rng(seed + octave).random((count, count))
        place = np.arange(size) / size * count
        whole = place.astype(int)
        part = place - whole
        part = part * part * (3 - 2 * part)
        after = (whole + 1) % count
        top = knots[whole][:, whole] * (1 - part) + knots[whole][:, after] * part
        low = knots[after][:, whole] * (1 - part) + knots[after][:, after] * part
        total += share * (top * (1 - part[:, None]) + low * part[:, None])
        weight += share
    return total / weight


def edge(size):
    """Fades to nothing before the border: a texture that touches it shows a straight cut."""
    x, y = grid(size)
    return 1 - step(0.86, 0.97, np.maximum(abs(x), abs(y)))


def glow(size, t=0.0):
    x, y = grid(size)
    r = np.hypot(x, y)
    return np.exp(-((r / 0.38) ** 2)) * (1 - step(0.6, 0.94, r)), None


def spark(size, t=0.0):
    """A needle that points up: fat near the tip, a long thin tail, its heart brighter than its skin."""
    x, y = grid(size)
    way = np.clip((y + 0.9) / 1.8, 0, 1)
    wide = 0.15 * np.sin(np.pi * way**0.45) ** 1.3 + 1e-4
    off = abs(x) / wide
    inside = (way > 0) & (way < 1)
    halo = np.exp(-((off / 2.2) ** 2)) * 0.35 * np.sin(np.pi * way) * inside
    return np.maximum((1 - step(0.55, 1, off)) * inside, halo), 1 - 0.4 * step(0.25, 0.7, off) * (1 - step(0.9, 1.1, off))


def ring(size, t=0.0):
    """Three strokes of a dry brush, fat where they start and frayed where they end; with `t` they thin out and
    let go one after another."""
    x, y = grid(size)
    r, turn = np.hypot(x, y), (np.arctan2(y, x) / (2 * np.pi)) % 1
    alpha, shade = np.zeros((size, size)), np.zeros((size, size))
    # The hairs of the brush run along the stroke: noise that changes across it and hardly along it.
    hairs = np.random.default_rng(9).random(64)
    for start, share, fat, late in ((0.02, 0.4, 0.2, 0.0), (0.37, 0.36, 0.15, 0.16), (0.7, 0.33, 0.175, 0.3)):
        way = ((turn - start) % 1) / share
        gone = np.clip((t - 0.28 - late) / 0.42, 0, 1)
        left = np.clip((way - gone) / (1 - gone + 1e-6), 0, 1)
        inside = (way > gone) & (way < 1)
        # It starts round, is at its fattest soon and ends in a thread.
        body = np.minimum(1, (left / 0.09) ** 0.5) * (1 - left) ** 0.7
        wide = fat * body * (1 - 0.55 * t) + 1e-4
        middle = 0.72 + 0.08 * way
        off = (r - middle) / wide
        hair = hairs[np.clip(((off + 1) / 2 * 14), 0, 63).astype(int)]
        frayed = 1 - step(hair * 0.55 + 0.42, hair * 0.55 + 0.5, left)
        stroke = (1 - step(0.8, 1, abs(off))) * inside * frayed
        tone = 0.66 + 0.34 * (1 - step(0.1, 0.75, abs(off + 0.25)))
        shade = np.where(stroke > alpha, tone, shade)
        alpha = np.maximum(alpha, stroke)
    return alpha, np.where(alpha > 0, shade, 1)


def smoke(size, t=0.0):
    """A puff with lumps only on its skin, lit from above; with `t` it opens and is eaten from inside."""
    x, y = grid(size)
    open_ = 1 + 0.22 * t
    lumps = []
    for index in range(11):
        angle = index * 2 * np.pi / 11 + 0.25 * np.sin(index * 5)
        away = (0.4 + 0.07 * np.sin(index * 3.7)) * open_
        lumps.append((away * np.cos(angle), away * 0.86 * np.sin(angle), (0.27 + 0.05 * np.sin(index * 2.3)) * open_))
    lumps += [(0, 0, 0.46 * open_), (-0.16, -0.14, 0.3 * open_), (0.18, 0.08, 0.28 * open_)]
    # The height of the puff at each point, melted together: its slope is what the light sees.
    height = np.zeros((size, size))
    for cx, cy, wide in lumps:
        dome = np.sqrt(np.clip(1 - ((x - cx) ** 2 + (y - cy) ** 2) / wide**2, 0, 1)) * wide
        height = np.log(np.exp(height * 12) + np.exp(dome * 12) - 1) / 12
    alpha = step(0.02, 0.1, height)
    down, across = np.gradient(height, 2 / size)
    lit = np.clip(0.5 - 0.42 * -down - 0.16 * -across, 0, 1)
    billow = noise(size, 5, 31)
    tone = 0.5 + 0.5 * np.clip(lit * 0.7 + 0.42 * (0.45 - y / 1.5) + 0.25 * (billow - 0.5), 0, 1)
    if t > 0:
        eaten = noise(size, 4, 11)
        low = t * 1.05 - 0.2
        alpha *= step(low, low + 0.07, eaten)
    return alpha, np.clip(tone, 0, 1)


def bolt(size, t=0.0):
    """A broken line from top to bottom with two branches: every frame is another one."""
    seed = 21 + int(round(t * 16))
    big = size * 2
    image = Image.new("L", (big, big))
    draw = ImageDraw.Draw(image)
    random = np.random.default_rng(seed)

    def line(points, wide):
        for index in range(len(points) - 1):
            share = 1 - 0.55 * index / len(points)
            draw.line([tuple(points[index]), tuple(points[index + 1])], fill=255, width=max(2, int(wide * share)))
            half = wide * share / 2
            px, py = points[index + 1]
            draw.ellipse([px - half, py - half, px + half, py + half], fill=255)

    def walk(start, end, count, reach):
        ways = np.linspace(0, 1, count)[:, None]
        points = np.array(start) * (1 - ways) + np.array(end) * ways
        points[1:-1, 0] += random.uniform(-reach, reach, count - 2) * big
        return points

    trunk = walk((0.5 * big, 0.06 * big), (0.5 * big, 0.94 * big), 8, 0.13)
    line(trunk, big * 0.05)
    for start, side in ((2, -1), (4, 1)):
        x, y = trunk[start]
        end = (np.clip(x + side * 0.3 * big, 0.08 * big, 0.92 * big), min(y + 0.26 * big, 0.92 * big))
        line(walk((x, y), end, 4, 0.05), big * 0.026)
    alpha = np.asarray(image.resize((size, size), Image.LANCZOS), float) / 255
    # Its heart is the line; round it, light that takes less of the colour.
    halo = np.asarray(image.filter(ImageFilter.GaussianBlur(big * 0.022)).resize((size, size)), float) / 255
    fade = 1 - 0.75 * max(0, t - 0.6) / 0.4
    return np.maximum(alpha, np.clip(halo * 1.1, 0, 0.6)) * fade, 0.62 + 0.38 * alpha


def shard(size, t=0.0):
    """A splinter of ice with three flat faces; every frame shows it turned a little more."""
    turn = t * 2 * np.pi
    half = 0.2 + 0.16 * abs(np.cos(turn))
    top, right, low, left = (0.05, -0.88), (half, -0.18), (-0.04, 0.86), (-half * 0.8, 0.05)
    ridge = (0.12 * np.sin(turn), -0.12)
    big = size * 2
    image = Image.new("LA", (big, big))
    draw = ImageDraw.Draw(image)
    lit = 0.5 + 0.5 * np.cos(turn)
    for face, tone in (((top, ridge, left), 1.0), ((top, right, ridge), 0.62 + 0.3 * lit),
                       ((left, ridge, low), 0.82 - 0.2 * lit), ((ridge, right, low), 0.42 + 0.2 * lit)):
        draw.polygon([((px + 1) / 2 * big, (py + 1) / 2 * big) for px, py in face], fill=(int(tone * 255), 255))
    pixels = np.asarray(image.resize((size, size), Image.LANCZOS), float) / 255
    return pixels[..., 1], pixels[..., 0]


def star(size, t=0.0):
    """Four long points and four short ones, with a round heart; it opens, turns a little and shuts."""
    x, y = grid(size)
    big = np.sin(np.pi * (0.3 + 0.7 * t)) if t > 0 else 0.92
    turn = 0.35 * t
    a, b = x * np.cos(turn) + y * np.sin(turn), y * np.cos(turn) - x * np.sin(turn)
    c, d = (a + b) / np.sqrt(2), (a - b) / np.sqrt(2)

    def points(u, v, reach, thin):
        u, v = abs(u) / max(reach * big, 1e-3), abs(v) / max(reach * big, 1e-3)
        return np.sqrt(u) + np.sqrt(v) - 1 + thin

    value = np.minimum(points(a, b, 0.92, 0.0), points(c, d, 0.5, 0.0))
    heart = np.hypot(a, b) / max(0.2 * big, 1e-3) - 1
    alpha = np.maximum(1 - step(-0.03, 0.03, value), 1 - step(-0.08, 0.08, heart))
    r = np.hypot(x, y)
    halo = 0.4 * np.exp(-((r / (0.34 * big + 1e-3)) ** 2))
    # A bright heart, and along each point a ridge between a light side and a dark one.
    ridge = np.where((a > 0) == (b > 0), 1.0, 0.76)
    tone = np.maximum(ridge, np.exp(-((r / (0.22 * big + 1e-3)) ** 4)))
    return np.maximum(alpha, halo), np.where(alpha > 0.5, tone, 0.8)


DRAWINGS = {
    "glow": (glow, False, "Brillo"), "spark": (spark, False, "Chispa"), "ring": (ring, True, "Anillo"),
    "smoke": (smoke, True, "Humo"), "bolt": (bolt, True, "Rayo"), "shard": (shard, True, "Esquirla de hielo"),
    "star": (star, True, "Estrella"),
}


def paint(draw, size, t):
    """A frame, drawn at twice its size."""
    alpha, shade = draw(size * OVER, t)
    alpha = np.clip(alpha, 0, 1) * edge(size * OVER)
    shade = np.ones_like(alpha) if shade is None else np.clip(shade, 0, 1)
    # The colour goes on under the transparent part, or the edges come out dark.
    pixels = np.dstack([shade, shade, shade, alpha]) * 255
    planes = [Image.fromarray(pixels[..., i].astype(np.uint8)).resize((size, size), Image.LANCZOS) for i in range(4)]
    return Image.merge("RGBA", planes)


def sheet(draw):
    side = SIZE * 2 // FRAMES
    page = Image.new("RGBA", (SIZE * 2, SIZE * 2), (255, 255, 255, 0))
    for index in range(FRAMES * FRAMES):
        frame = paint(draw, side - 8, index / (FRAMES * FRAMES))
        page.paste(frame, (index % FRAMES * side + 4, index // FRAMES * side + 4))
    return page


def tint(image, color):
    alpha = image.getchannel("A")
    planes = [image.getchannel("R").point(lambda v, c=c: v * c // 255) for c in color]
    return Image.merge("RGBA", [*planes, alpha])


def page(made, out):
    """What the user judges: each drawing over dark, over grass and over snow, and its frames."""
    colors = {"glow": (255, 190, 60), "spark": (255, 200, 80), "ring": (120, 230, 255), "smoke": (150, 90, 220),
              "bolt": (206, 160, 255), "shard": (150, 232, 255), "star": (255, 200, 60)}
    cell, gap, left = 190, 10, 230
    high = 90 + len(made) * (cell + gap)
    image = Image.new("RGB", (left + 3 * (cell + gap) + 8 * (cell // 2 + 4) + 30, high), (30, 32, 40))
    draw = ImageDraw.Draw(image)
    bold, small = ImageFont.truetype("arialbd.ttf", 26), ImageFont.truetype("arial.ttf", 17)
    draw.text((20, 18), "Texturas propias de efectos", font=ImageFont.truetype("arialbd.ttf", 34), fill="white")
    for index, word in enumerate(("de noche", "sobre hierba", "sobre nieve")):
        draw.text((left + index * (cell + gap), 62), word, font=small, fill=(190, 196, 210))
    draw.text((left + 3 * (cell + gap) + 8, 62), "sus fotogramas", font=small, fill=(190, 196, 210))
    for row, (name, (alone, frames)) in enumerate(made.items()):
        y = 90 + row * (cell + gap)
        draw.text((20, y + 70), DRAWINGS[name][2], font=bold, fill="white")
        draw.text((20, y + 104), f"{name}.png", font=small, fill=(150, 156, 172))
        shown = tint(alone, colors[name])
        for index, floor in enumerate(((26, 28, 52), (92, 158, 74), (226, 236, 248))):
            box = Image.new("RGBA", (cell, cell), (*floor, 255))
            box.alpha_composite(shown.resize((cell, cell), Image.LANCZOS))
            image.paste(box.convert("RGB"), (left + index * (cell + gap), y))
        if frames is None:
            continue
        side, half = frames.width // FRAMES, cell // 2
        for index in range(16):
            one = frames.crop((index % 4 * side, index // 4 * side, index % 4 * side + side, index // 4 * side + side))
            box = Image.new("RGBA", (half, half), (26, 28, 52, 255))
            box.alpha_composite(tint(one, colors[name]).resize((half, half), Image.LANCZOS))
            image.paste(box.convert("RGB"), (left + 3 * (cell + gap) + 8 + index % 8 * (half + 4), y + index // 8 * (half + 4)))
    image.save(out)


def main(folder):
    folder.mkdir(parents=True, exist_ok=True)
    made = {}
    for name, (draw, has_frames, _) in DRAWINGS.items():
        alone = paint(draw, SIZE, 0.0)
        alone.save(folder / f"{name}.png", optimize=True)
        frames = sheet(draw) if has_frames else None
        if frames:
            frames.save(folder / f"{name}_4x4.png", optimize=True)
        made[name] = (alone, frames)
        border = np.asarray(alone.getchannel("A"))
        assert max(border[0].max(), border[-1].max(), border[:, 0].max(), border[:, -1].max()) == 0, name
    page(made, folder / "lamina.png")
    print(len(made), "textures in", folder)


if __name__ == "__main__":
    main(Path(sys.argv[1]))
