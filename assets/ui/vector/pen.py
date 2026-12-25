"""What every icon of the interface is drawn with: a thick outline, two tones, a shine and some depth, as SVG.
The side is 256; at 32 px, 8 are one pixel. The square a drawing fills is found by export.py."""

import math

INK = "#1a0f24"  # the outline, a plum so dark that it goes with every color of the buttons
EDGE, LINE, DEPTH = 9, 8, 7  # outside, between two pieces, and how far the thickness goes down

# The two tones of a thing and its shade.
GOLD = ("#fff06a", "#ffab10", "#f08a00")
RED = ("#ff7a68", "#f0263c", "#b80f34")
WOOD = ("#ffc56a", "#d9782a", "#a9521a")
STEEL = ("#f4f8ff", "#a9bad2", "#7b8fae")
DARK = ("#6f7896", "#363c58", "#242840")
SKY = ("#8af4ff", "#1fa9f0", "#137ac0")
GREEN = ("#b8ff62", "#36c12f", "#1f9030")
PINK = ("#ff9fd4", "#e8348f", "#a81468")
VIOLET = ("#dcb0ff", "#8f42f2", "#6322bd")
CREAM = ("#fffdf2", "#f0d9ac", "#cfa768")
ORANGE = ("#ffc65a", "#f4731c", "#c14c0a")


class Icon:
    """Pieces from the back to the front. The outline goes round all of them at once, under them."""

    def __init__(self) -> None:
        self.defs, self.outline, self.body, self.count = [], [], [], 0

    def ramp(self, high: str, low: str) -> str:
        self.count += 1
        self.defs.append(f'<linearGradient id="p{self.count}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{high}"/><stop offset="1" stop-color="{low}"/></linearGradient>')
        return f"url(#p{self.count})"

    def piece(self, d: str, high: str, low: str, shade=(), shine=(), line=LINE, move="", edge=True, extra="") -> None:
        """`shade` are pairs of a path and its color, and `shine` pairs of a path in white and how much of it: both
        stay inside the piece."""
        self.count += 1
        name, at = f"p{self.count}", f' transform="{move}"' if move else ""
        self.defs.append(f'<clipPath id="{name}"><path d="{d}"/></clipPath>')
        if edge:
            self.outline.append(f'<path d="{d}"{at}/>')
        inside = "".join(f'<path d="{path}" fill="{color}"/>' for path, color in shade)
        inside += "".join(f'<path d="{path}" fill="#fff" opacity="{light}"/>' for path, light in shine)
        self.body.append(
            f'<g{at}><path d="{d}" fill="{self.ramp(high, low)}"/><g clip-path="url(#{name})">{inside}{extra}</g>'
            + (f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{line}" stroke-linejoin="round"/>' if line else "") + "</g>"
        )  # fmt: skip

    def cord(self, d: str, wide: float, tones, move="", scale=1.0, line=LINE, edge=True) -> None:
        """A thick line in the tones of a thing. With a `move` that makes it smaller, `scale` says how much."""
        at = f' transform="{move}"' if move else ""
        if edge:
            self.outline.append(f'<path d="{d}"{at} fill="none" stroke-width="{wide + 2 * EDGE / scale:.1f}"/>')
        high, low, shade = tones
        for size, tone, up in ((wide + line / scale, INK, 0), (wide, shade, 0), (wide * 0.74, low, -wide * 0.12), (wide * 0.6, high, -wide * 0.17)):
            self.body.append(f'<g{at}><path d="{d}" fill="none" stroke="{tone}" stroke-width="{size:.1f}" stroke-linecap="round" stroke-linejoin="round" transform="translate(0 {up:.1f})"/></g>')

    def raw(self, code: str) -> None:
        self.body.append(code)

    def svg(self, view=(0, 0, 256)) -> str:
        shape = "".join(self.outline)
        around = f'fill="{INK}" stroke="{INK}" stroke-width="{2 * EDGE}" stroke-linejoin="round" stroke-linecap="round"'
        x, y, side = view
        return (
            f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{x} {y} {side} {side}" width="256" height="256">\n<defs>{"".join(self.defs)}</defs>\n'
            f'<g {around} transform="translate(0 {DEPTH})">{shape}</g>\n<g {around}>{shape}</g>\n' + "\n".join(self.body) + "\n</svg>\n"
        )  # fmt: skip


# --- shapes ---------------------------------------------------------------------------------------


def box(x, y, w, h, r=0.0) -> str:
    return f"M{x + r} {y}H{x + w - r}Q{x + w} {y} {x + w} {y + r}V{y + h - r}Q{x + w} {y + h} {x + w - r} {y + h}H{x + r}Q{x} {y + h} {x} {y + h - r}V{y + r}Q{x} {y} {x + r} {y}Z"


def disc(x, y, r, ry=None) -> str:
    ry = ry or r
    return f"M{x - r} {y}A{r} {ry} 0 1 1 {x + r} {y}A{r} {ry} 0 1 1 {x - r} {y}Z"


def star(x, y, r, deep=0.5, turn=0) -> str:
    dots = [(r if k % 2 == 0 else r * deep, math.radians(36 * k - 90 + turn)) for k in range(10)]
    return "M" + "L".join(f"{x + a * math.cos(b):.1f} {y + a * math.sin(b):.1f}" for a, b in dots) + "Z"


def studs(spots, side=12, light=0.32, dark=0.22) -> str:
    """The studs of our world, in relief: a light edge above and a dark one below."""
    return "".join(
        f'<rect x="{x}" y="{y + 3}" width="{side}" height="{side}" rx="3" fill="#000" opacity="{dark}"/>'
        f'<rect x="{x}" y="{y}" width="{side}" height="{side}" rx="3" fill="#fff" opacity="{light}"/>' for x, y in spots)  # fmt: skip


def arc(x, y, r, start, end) -> str:
    """Part of a circle, in degrees from the right and clockwise."""
    a, b = math.radians(start), math.radians(end)
    return f"M{x + r * math.cos(a):.1f} {y + r * math.sin(a):.1f}A{r} {r} 0 {int(abs(end - start) > 180)} {int(end > start)} {x + r * math.cos(b):.1f} {y + r * math.sin(b):.1f}"


def rays(x, y, outer, inner, points, turn=0.0) -> str:
    """A star of so many points."""
    dots = [(outer if k % 2 == 0 else inner, math.radians(180 / points * k - 90 + turn)) for k in range(2 * points)]
    return "M" + "L".join(f"{x + a * math.cos(b):.1f} {y + a * math.sin(b):.1f}" for a, b in dots) + "Z"


def twinkle(x, y, r) -> str:
    """A light of four points."""
    k = r * 0.2
    return f"M{x} {y - r}Q{x + k} {y - k} {x + r} {y}Q{x + k} {y + k} {x} {y + r}Q{x - k} {y + k} {x - r} {y}Q{x - k} {y - k} {x} {y - r}Z"


# --- things that several icons have ---------------------------------------------------------------


def coin(icon: Icon, x, y, r, edge=True, mark=True) -> None:
    high, low, shade = GOLD
    icon.piece(disc(x, y, r), high, low, [(f"M{x} {y - r}A{r} {r} 0 0 1 {x} {y + r}A{r * 1.25} {r * 1.25} 0 0 0 {x} {y - r}Z", shade)], line=7, edge=edge)
    icon.raw(f'<path d="{disc(x, y, r * 0.74)}" fill="{shade}" opacity=".55"/><path d="{disc(x, y + r * 0.04, r * 0.7)}" fill="#ffc62e"/>'
             f'<path d="{arc(x, y, r * 0.87, 190, 262)}" fill="none" stroke="#fff" stroke-width="{r * 0.1:.1f}" stroke-linecap="round" opacity=".95"/>')  # fmt: skip
    if mark:
        icon.piece(star(x, y + r * 0.04, r * 0.52, 0.5), "#fffde0", "#ffe466", [(f"M{x} {y - r}H{x + r}V{y + r}H{x}Z", "#ffc22a")], line=max(5, r * 0.08), edge=False)


def plus(icon: Icon, x, y, r) -> None:
    icon.piece(disc(x, y, r), GREEN[0], GREEN[1], [(f"M{x - r} {y + r * 0.45}H{x + r}V{y + r}H{x - r}Z", GREEN[2])], line=7)
    icon.raw(f'<path d="M{x - r * 0.5} {y}H{x + r * 0.5}M{x} {y - r * 0.5}V{y + r * 0.5}" stroke="{INK}" stroke-width="{r * 0.62:.1f}" stroke-linecap="round"/>'
             f'<path d="M{x - r * 0.5} {y}H{x + r * 0.5}M{x} {y - r * 0.5}V{y + r * 0.5}" stroke="#fff" stroke-width="{r * 0.34:.1f}" stroke-linecap="round"/>')  # fmt: skip


# Letters as thick lines, 100 tall, with how wide each one is.
LETTERS = {
    "x": (54, "M2 44L52 100M52 44L2 100"), "1": (28, "M2 24L26 4V100"), "2": (56, "M4 28Q6 2 30 2Q56 4 54 30Q52 50 4 100H56"),
    "3": (54, "M4 10Q44 -8 48 24Q48 46 20 48Q54 48 54 74Q50 100 26 100Q8 100 2 88"), "4": (62, "M44 100V2L2 70H62"),
    "5": (54, "M50 4H12L8 44Q52 34 54 68Q52 100 26 100Q10 100 2 88"), "6": (56, "M46 4Q4 30 4 68Q4 100 30 100Q56 100 56 72Q56 46 30 46Q8 48 4 68"),
    "8": (54, "M28 48Q4 46 6 24Q8 2 28 2Q50 2 50 24Q50 46 28 48Q2 52 2 76Q4 100 28 100Q54 100 54 76Q54 52 28 48Z"),
    "Z": (56, "M2 2H54L2 98H54"),
}  # fmt: skip


def write(icon: Icon, text: str, x, y, tall, tones, wide=22, gap=30, most=1000.0, edge=True) -> None:
    """`text` with its middle at `x` and its top at `y`, never wider than `most`."""
    long = sum(LETTERS[c][0] for c in text) + gap * (len(text) - 1)
    size = min(tall / 100, most / long)
    left, down = x - long * size / 2, y + (tall - 100 * size) / 2
    for c in text:
        icon.cord(LETTERS[c][1], wide, tones, f"translate({left:.1f} {down:.1f}) scale({size:.3f})", size, edge=edge)
        left += (LETTERS[c][0] + gap) * size


def beast(icon: Icon, x, y, size, turn=0) -> None:
    """The head of a Thundernap asleep: dark, with pale horns and its light."""
    move = f"translate({x} {y}) rotate({turn}) scale({size})"
    for side in (1, -1):
        icon.piece("M26 -30Q66 -26 66 -72Q80 -60 78 -36Q74 -2 32 -2Z", "#fffbe8", "#e2c793", [("M30 -14Q70 -10 74 -60L90 -30L60 10L30 6Z", "#c59f68")],
                   move=f"{move} scale({side} 1)", edge=False, line=LINE / size)  # fmt: skip
    icon.piece("M-40 -22Q-40 -48 0 -50Q40 -48 40 -22L32 20Q26 48 0 50Q-26 48 -32 20Z", "#5b5068", "#2b2436",
               [("M8 -60H60V60H-10Q26 30 8 -60Z", "#1f1928")], [("M-34 -26Q-30 -42 -6 -43L-8 -36Q-24 -36 -28 -22Z", 0.4)], move=move, edge=False, line=LINE / size)  # fmt: skip
    icon.raw(f'<g transform="{move}"><path d="{disc(0, 27, 24, 17)}" fill="#8f7d8c"/><path d="{disc(-9, 25, 4.5, 6)}{disc(9, 25, 4.5, 6)}" fill="{INK}"/>'
             f'<path d="M-31 -14Q-20 4 -8 -12M31 -14Q20 4 8 -12" fill="none" stroke="#6ff4ff" stroke-width="10" stroke-linecap="round"/></g>')  # fmt: skip


def dashes(icon: Icon, lines) -> None:
    for x, y, long in lines:
        icon.cord(f"M{x} {y}H{x + long}", 12, ("#ffffff", "#e2f3ff", "#a9d3f2"))
