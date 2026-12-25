"""Draws the icons of the buttons as SVG: thick outline, two tones, a shine and some depth. Two ideas for each.
From the root: py -X utf8 assets/ui/vector/make.py  It writes <name>.svg beside it. The side is 256; at 32 px, 8 are one pixel."""

import math
from pathlib import Path

HERE = Path(__file__).resolve().parent
INK = "#1a0f24"  # the outline, a plum so dark that it goes with the purple, the blue and the orange
EDGE, LINE, DEPTH = 9, 8, 7  # outside, between two pieces, and how far the thickness goes down


# The square each drawing fills: x, y and side. A drawing that grows needs its line here again (measure.py finds it).
VIEWS: dict[str, tuple[float, float, float]] = {
    "shop-1": (8.0, 10.5, 240.0),
    "shop-2": (10.0, 17.0, 232.0),
    "index-1": (3.5, 12.0, 251.0),
    "index-2": (4.0, 6.5, 255.0),
    "sprint-1": (-22.0, -24.5, 286.0),
    "sprint-2": (-16.0, 3.5, 265.0),
}


class Icon:
    """Pieces from the back to the front. The outline goes round all of them at once, under them."""

    def __init__(self) -> None:
        self.defs, self.outline, self.body, self.count = [], [], [], 0

    def _id(self) -> str:
        self.count += 1
        return f"p{self.count}"

    def ramp(self, high: str, low: str, turn=0) -> str:
        name = self._id()
        end = 'x1="0" y1="0" x2="1" y2="0"' if turn else 'x1="0" y1="0" x2="0" y2="1"'
        self.defs.append(f'<linearGradient id="{name}" {end}><stop offset="0" stop-color="{high}"/><stop offset="1" stop-color="{low}"/></linearGradient>')
        return f"url(#{name})"

    def piece(self, d: str, high: str, low: str, shade=(), shine=(), line=LINE, move="", edge=True, extra="") -> None:
        """`shade` are pairs of a path and its color, and `shine` paths in white: both stay inside the piece."""
        name = self._id()
        self.defs.append(f'<clipPath id="{name}"><path d="{d}"/></clipPath>')
        at = f' transform="{move}"' if move else ""
        if edge:
            self.outline.append(f'<path d="{d}"{at}/>')
        inside = "".join(f'<path d="{path}" fill="{color}"/>' for path, color in shade)
        inside += "".join(f'<path d="{path}" fill="#fff" opacity="{light}"/>' for path, light in shine)
        self.body.append(
            f'<g{at}><path d="{d}" fill="{self.ramp(high, low)}"/><g clip-path="url(#{name})">{inside}{extra}</g>'
            + (f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{line}" stroke-linejoin="round"/>' if line else "") + "</g>"
        )  # fmt: skip

    def cord(self, d: str, wide: float, color: str, light: str, back=False) -> None:
        self.outline.append(f'<path d="{d}" fill="none" stroke-width="{wide + 2 * EDGE}"/>')
        for size, tone, up in ((wide + LINE, INK, 0), (wide, color, 0), (wide * 0.35, light, -wide * 0.18)):
            self.body.append(f'<path d="{d}" fill="none" stroke="{tone}" stroke-width="{size}" stroke-linecap="round" transform="translate(0 {up})"/>')

    def raw(self, code: str) -> None:
        self.body.append(code)

    def save(self, name: str) -> None:
        x, y, side = VIEWS.get(name, (0, 0, 256))
        shape = "".join(self.outline)
        around = f'fill="{INK}" stroke="{INK}" stroke-width="{2 * EDGE}" stroke-linejoin="round" stroke-linecap="round"'
        text = (
            f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{x} {y} {side} {side}" width="256" height="256">\n<defs>{"".join(self.defs)}</defs>\n'
            f'<g {around} transform="translate(0 {DEPTH})">{shape}</g>\n<g {around}>{shape}</g>\n' + "\n".join(self.body) + "\n</svg>\n"
        )  # fmt: skip
        (HERE / f"{name}.svg").write_text(text, encoding="utf-8", newline="\n")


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


def beast(icon: Icon, x, y, size, turn=0) -> None:
    """The head of a Thundernap asleep: dark, with pale horns and its light."""
    move = f"translate({x} {y}) rotate({turn}) scale({size})"
    for side in (1, -1):
        icon.piece("M26 -30Q66 -26 66 -72Q80 -60 78 -36Q74 -2 32 -2Z", "#fffbe8", "#e2c793", [("M30 -14Q70 -10 74 -60L90 -30L60 10L30 6Z", "#c59f68")],
                   move=f"{move} scale({side} 1)", edge=False, line=LINE / size)  # fmt: skip
    icon.piece("M-40 -22Q-40 -48 0 -50Q40 -48 40 -22L32 20Q26 48 0 50Q-26 48 -32 20Z", "#5b5068", "#2b2436",
               [("M8 -60H60V60H-10Q26 30 8 -60Z", "#1f1928")], [("M-34 -26Q-30 -42 -6 -43L-8 -36Q-24 -36 -28 -22Z", 0.4)], move=move, edge=False, line=LINE / size)  # fmt: skip
    icon.raw(f'<g transform="{move}"><path d="{disc(0, 27, 21, 15)}" fill="#8a7480"/><path d="{disc(-7, 25, 3.5, 5)}{disc(7, 25, 3.5, 5)}" fill="{INK}"/>'
             f'<path d="M-28 -7Q-19 5 -9 -5M28 -7Q19 5 9 -5" fill="none" stroke="#5ff0ff" stroke-width="7.5" stroke-linecap="round"/>'
             f'<path d="M4 -46L-5 -30H4L-3 -16" fill="none" stroke="#5ff0ff" stroke-width="6" stroke-linejoin="round" stroke-linecap="round"/></g>')  # fmt: skip


def dashes(icon: Icon, lines) -> None:
    for x, y, long in lines:
        icon.cord(f"M{x} {y}H{x + long}", 12, "#bfe4ff", "#ffffff")


# --- the shop -------------------------------------------------------------------------------------


def stall() -> Icon:
    """A stall of the market of our square: its awning, a coin on show and the counter."""
    icon = Icon()
    icon.piece(box(46, 110, 164, 90), "#6e2d2a", "#b5562a", line=0)
    for x in (40, 200):
        icon.piece(box(x, 116, 16, 80), "#d98a3d", "#a65a22")
    icon.piece("M66 196V166Q66 158 73 156V140H89V156Q96 158 96 166V196Z", "#7ff3ff", "#1fa9e8", [("M82 130H100V200H82Z", "#1583c4")], [("M70 158H76V184H70Z", 0.8)], line=7, edge=False)
    icon.piece(disc(148, 166, 31), "#fff06a", "#ffab10", [("M150 120H190V210H132Q180 190 150 120Z", "#f08a00")], [("M126 160Q130 146 144 143L144 150Q134 153 132 163Z", 0.9)], line=7, edge=False)
    icon.raw(f'<path d="{star(148, 168, 17)}" fill="#c96400"/>')
    top, low = [58 + 28 * k for k in range(6)], [18 + 44 * k for k in range(6)]
    for k in range(5):
        red = k % 2 == 0
        d = f"M{top[k]} 40H{top[k + 1]}L{low[k + 1]} 118V124A22 22 0 0 1 {low[k]} 124V118Z"
        hang = f"M{low[k] - 4} 116H{low[k + 1] + 4}V160H{low[k] - 4}Z"
        icon.piece(d, "#ff6a5c" if red else "#ffffff", "#f0263c" if red else "#ffe9c4", [(hang, "#b80f34" if red else "#e2b98a")],
                   [(f"M{top[k] + 5} 46H{top[k] + 13}L{low[k] + 17} 108H{low[k] + 7}Z", 0.5 if red else 0.0)], line=7)  # fmt: skip
    icon.piece(box(50, 24, 156, 22, 8), "#ffd97a", "#e08a2c", shine=[(box(58, 28, 90, 5, 2), 0.8)])
    icon.piece(box(24, 188, 208, 42, 8), "#ffc56a", "#d9782a", [(box(20, 214, 220, 20), "#a9521a")], [(box(32, 193, 130, 6, 3), 0.75)],
               extra=studs([(46 + 34 * k, 200) for k in range(6)], 13))  # fmt: skip
    return icon


def bag() -> Icon:
    """A bag so full that things stick out of it."""
    icon = Icon()
    icon.piece("M118 100V40Q118 30 128 30H164Q174 30 174 40V100Z", "#ffe95e", "#ff9d1a", [("M152 20H180V110H152Z", "#e07400"), ("M110 52H180V68H110Z", "#ff4a5e")], [("M126 36H134V96H126Z", 0.8)], move="rotate(10 146 60)")
    icon.piece(disc(80, 74, 32), "#fff27a", "#ffae12", [("M80 30H130V120H64Q116 96 80 30Z", "#ef8a00")], [("M56 66Q60 52 74 48L75 55Q66 58 63 68Z", 0.9)])
    icon.raw(f'<path d="{star(80, 74, 16)}" fill="#c96400"/>')
    icon.piece("M178 92L220 76L226 208L188 232Z", "#12a994", "#0a7670", [("M200 70H240V240H206Z", "#075b5c")])
    icon.piece("M38 92H178L190 222Q190 232 180 232H36Q26 232 26 222Z", "#5dfadb", "#16c4a8", [("M24 206H200V240H24Z", "#0c9a8c"), ("M30 92H184V106H30Z", "#0c9a8c")],
               [("M46 114H60L54 200H40Z", 0.65)], extra=studs([(70 + 30 * k, 212) for k in range(4)], 11))  # fmt: skip
    icon.piece(star(110, 164, 44, 0.52), "#fff79a", "#ffb81c", [("M110 100L170 130V220H110V164Z", "#ff9a0a")], [("M100 142L107 128L111 142L98 148Z", 0.9)], line=8, edge=False)
    return icon


# --- the index ------------------------------------------------------------------------------------


def album() -> Icon:
    """A fat album, with a beast asleep on its cover."""
    icon = Icon()
    icon.piece(box(38, 48, 186, 182, 16), "#d86a10", "#9a3d08")
    icon.piece(box(50, 40, 164, 176, 6), "#fffdf0", "#e6d3a6", [(f"M50 {y}H220V{y + 4}H50Z", "#b89a68") for y in (200, 208)] + [(f"M{x} 40H{x + 3}V220H{x}Z", "#b89a68") for x in (206, 211)])
    icon.piece("M176 196H200V246L188 236L176 246Z", "#ff6a7a", "#d8123a", [("M189 190H204V250H189Z", "#a30a34")])
    icon.piece(box(34, 22, 168, 174, 16), "#ffe465", "#ffa91a", [("M34 178H210V204H34Z", "#e07c08")],
               [("M76 30H176L150 40H76Z", 0.75), ("M150 20H168L96 200H78Z", 0.22)], extra=studs([(172, 40), (172, 164), (74, 164)], 14))  # fmt: skip
    icon.piece(box(34, 22, 32, 174, 14), "#ff9d2e", "#dd5f0a", [("M54 20H70V200H54Z", "#b84505")], [("M41 34H47V180H41Z", 0.6)], extra=studs([(42, 50), (42, 150)], 14, 0.2))
    beast(icon, 134, 116, 0.83)
    return icon


def cards() -> Icon:
    """Two cards of a collection: a beast that was found and, behind, one that was not. The key of the button covers
    the upper left corner on a PC, so the question goes at the right."""
    icon = Icon()
    back = "rotate(14 172 130)"
    mark = '<path d="M166 92Q168 68 190 68Q212 70 211 92Q209 108 194 114V126M194 148V149"'
    icon.piece(box(116, 40, 116, 164, 16), "#ff8ad0", "#d42a92", [("M110 180H240V210H110Z", "#9c1470")], [(box(166, 50, 54, 7, 3), 0.7)], move=back)
    for tone, wide in ((INK, 28), ("#ffe84a", 15)):
        icon.raw(f'<g transform="{back}">{mark} fill="none" stroke="{tone}" stroke-width="{wide}" stroke-linecap="round" stroke-linejoin="round"/></g>')
    front = "rotate(-6 90 134)"
    icon.piece(box(22, 38, 136, 186, 18), "#fff6b8", "#ffb52a", [("M22 200H170V230H22Z", "#e07c08")], [(box(34, 45, 80, 7, 3), 0.9)], move=front)
    icon.piece(box(38, 58, 104, 130, 10), "#a8f56a", "#35b53c", [("M38 150Q90 126 142 152V200H38Z", "#1f8f3a")], [("M106 50H126L80 200H60Z", 0.25)], move=front, edge=False)
    beast(icon, 89, 126, 0.72, -6)
    icon.raw(f'<g transform="{front}">' + "".join(f'<path d="{star(x, 206, 9)}" fill="{INK}"/>' for x in (66, 90, 114)) + "</g>")
    return icon


# --- the sprint -----------------------------------------------------------------------------------


def slipper() -> Icon:
    """The bunny slipper of who plays in our pictures, at full speed."""
    icon = Icon()
    dashes(icon, ((8, 164, 26), (-6, 196, 34)))
    icon.piece("M42 24L108 6L134 132L62 140Z", "#8fa6ff", "#3f55e0", [("M96 0H140V140H112Z", "#2c3cb8")], [("M54 26L66 23L80 124H70Z", 0.35)])
    icon.raw(f'<path d="{star(84, 56, 17, turn=-12)}" fill="#ffe14a"/>')
    for d, inner in (("M160 132Q112 112 104 62Q158 62 186 122Z", "M166 126Q128 106 118 74Q152 80 176 120Z"), ("M190 126Q160 88 178 42Q222 66 216 124Z", "M196 120Q174 88 184 60Q208 78 208 118Z")):
        icon.piece(d, "#ffffff", "#d5def5", [(inner, "#ff86b4")])
    icon.piece("M48 200Q46 224 70 224H222Q250 224 252 198Z", "#ff9cc4", "#d64a86", [("M40 214H260V230H40Z", "#b03370")])
    icon.piece("M50 204V160Q50 134 74 132H132Q160 112 200 118Q252 128 254 178Q254 206 228 206H52Z", "#ffffff", "#e6ecfb",
               [("M40 186Q120 204 180 188Q230 174 258 140V214H40Z", "#b4c3ee")], [("M160 128Q182 120 204 126L200 134Q182 128 164 138Z", 1)])  # fmt: skip
    icon.piece(box(44, 116, 100, 32, 15), "#fffdf2", "#f0d9ac", [("M40 136H150V152H40Z", "#d3ae74")])
    icon.raw(f'<path d="{disc(202, 160, 9, 13)}" fill="{INK}"/><path d="{disc(205, 155, 3.5)}" fill="#fff"/><path d="{disc(242, 170, 11, 9)}" fill="#ff5f98" stroke="{INK}" stroke-width="5"/>'
             f'<path d="{disc(180, 180, 13, 7)}" fill="#ffb0cd"/>')  # fmt: skip
    return icon


def bolt() -> Icon:
    """A thick bolt of our world, with its sides."""
    icon = Icon()
    dashes(icon, ((26, 62, 44), (0, 102, 50), (24, 196, 40)))
    d = "M146 14H204L172 88H226L104 236L126 146H70Z"
    icon.piece(d, "#ff8a1a", "#c73d06", move="translate(13 15)", line=7)
    icon.piece(d, "#fff47a", "#ffb400", [("M204 10L158 100H230L100 240L144 128H60V150H134L104 240H240V10Z", "#ff9400")], [("M150 24H164L104 124H90Z", 0.9)])
    return icon


ICONS = {"shop-1": stall, "shop-2": bag, "index-1": album, "index-2": cards, "sprint-1": slipper, "sprint-2": bolt}

if __name__ == "__main__":
    for name, draw in ICONS.items():
        draw().save(name)
    print(*ICONS)
