"""The icons of the screen of the game: its buttons, its counters and its notices. Each is named as in UI/Assets.luau."""

import math

from pen import (CREAM, DARK, GOLD, GREEN, INK, ORANGE, PINK, RED, SKY, STEEL, VIOLET, WOOD, Icon, arc, beast, box, coin, dashes, disc, plus, rays,
                 star, studs, twinkle, write)  # fmt: skip

WHITE = ("#ffffff", "#eef5ff", "#b9cbe6")


def stall() -> Icon:
    """A stall of the market of our square: its awning, a coin on show and the counter."""
    icon = Icon()
    icon.piece(box(40, 110, 176, 90), "#3a1430", "#6b2440", line=0)
    for x in (40, 200):
        icon.piece(box(x, 116, 16, 80), "#ffb95e", "#d9782a", line=0)
    icon.piece(disc(128, 168, 37), "#fff06a", "#ffab10", [("M132 120H180V216H110Q164 192 132 120Z", "#f08a00")], [("M100 166Q103 148 118 141L120 149Q109 154 107 168Z", 0.9)], line=7, edge=False)
    icon.raw(f'<path d="{star(127, 171, 20)}" fill="#c96400"/>')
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


def album() -> Icon:
    """A fat album, with a beast asleep on its cover."""
    icon = Icon()
    icon.piece(box(38, 48, 186, 182, 16), "#d86a10", "#9a3d08")
    icon.piece(box(50, 40, 164, 176, 6), "#fffdf0", "#e6d3a6", [(f"M50 {y}H220V{y + 4}H50Z", "#b89a68") for y in (200, 208)] + [(f"M{x} 40H{x + 3}V220H{x}Z", "#b89a68") for x in (206, 211)])
    icon.piece("M176 196H200V246L188 236L176 246Z", "#ff6a7a", "#d8123a", [("M189 190H204V250H189Z", "#a30a34")])
    icon.piece(box(34, 22, 168, 174, 16), "#ffe465", "#ffa91a", [("M34 178H210V204H34Z", "#e07c08")],
               [("M76 30H176L150 40H76Z", 0.75), ("M150 20H168L96 200H78Z", 0.22)], extra=studs([(172, 40), (172, 164), (74, 164)], 14))  # fmt: skip
    icon.piece(box(34, 22, 32, 174, 14), "#ff9d2e", "#dd5f0a", [("M54 20H70V200H54Z", "#b84505")], [("M41 34H47V180H41Z", 0.6)], extra=studs([(42, 50), (42, 150)], 14, 0.2))
    beast(icon, 134, 118, 0.93)
    return icon


def bolt() -> Icon:
    """A thick bolt of our world, with its sides."""
    icon = Icon()
    dashes(icon, ((6, 80, 50), (-14, 122, 50), (6, 164, 44)))
    d = "M146 14H204L172 88H226L104 236L126 146H70Z"
    icon.piece(d, "#ff8a1a", "#c73d06", move="translate(13 15)", line=7)
    icon.piece(d, "#fff47a", "#ffb400", [("M204 10L158 100H230L100 240L144 128H60V150H134L104 240H240V10Z", "#ff9400")], [("M150 24H164L104 124H90Z", 0.9)])
    return icon


def more() -> Icon:
    """Four tiles, the last one round."""
    icon = Icon()
    for x, y, tones, r in ((22, 22, SKY, 20), (138, 22, PINK, 20), (22, 138, GREEN, 20), (138, 138, VIOLET, 48)):
        high, low, shade = tones
        icon.piece(box(x, y, 96, 96, r), high, low, [(f"M{x} {y + 72}H{x + 96}V{y + 96}H{x}Z", shade)], [(box(x + 20, y + 12, 44, 12, 6), 0.8)])
    return icon


def money() -> Icon:
    icon = Icon()
    coin(icon, 128, 128, 108)
    return icon


def speed() -> Icon:
    """A speedometer with its needle near the top."""
    icon = Icon()
    icon.piece("M14 178V164A114 114 0 0 1 242 164V178Q242 204 216 204H40Q14 204 14 178Z", SKY[0], SKY[1], [("M10 182H246V210H10Z", SKY[2])], [("M34 130Q48 86 84 68L90 78Q58 96 46 132Z", 0.8)])
    icon.piece("M42 170A86 86 0 0 1 214 170Z", "#ffffff", "#e3eefb", line=7, edge=False)
    for start, end, color in ((188, 236, "#3ed13a"), (240, 296, "#ffc51f"), (300, 352, "#ff3b3f")):
        icon.raw(f'<path d="{arc(128, 170, 66, start, end)}" fill="none" stroke="{color}" stroke-width="22"/>')
    icon.cord("M128 168L176 104", 13, RED, edge=False)
    icon.piece(disc(128, 170, 20), DARK[0], DARK[1], line=7, edge=False)
    return icon


def rebirth() -> Icon:
    """Two arrows that go round a star."""
    icon = Icon()
    for turn, tones in ((0, SKY), (180, GREEN)):
        a = math.radians(326 + turn)
        x, y, along = 128 + 84 * math.cos(a), 128 + 84 * math.sin(a), 326 + turn + 90
        icon.cord(arc(128, 128, 84, 196 + turn, 318 + turn), 32, tones)
        icon.piece("M-8 -40L46 0L-8 40Z", tones[0], tones[1], move=f"translate({x:.1f} {y:.1f}) rotate({along})")
    icon.piece(star(128, 132, 44), "#fffde0", "#ffd22e", [("M128 60H190V200H128Z", "#ffab10")], line=7)
    return icon


def sleep() -> Icon:
    """The moon asleep."""
    icon = Icon()
    icon.piece("M124 26A104 104 0 1 0 232 172A92 92 0 0 1 124 26Z", "#fff7a8", "#ffc42e", [("M20 150Q90 236 236 170V250H20Z", "#f09a18")], [("M50 116Q56 76 88 54L92 64Q68 82 62 118Z", 0.95)])
    icon.raw(f'<path d="M66 146Q80 160 94 146" fill="none" stroke="{INK}" stroke-width="9" stroke-linecap="round"/><path d="{disc(62, 168, 12, 8)}" fill="#ff9a6a"/>')
    write(icon, "Z", 164, 78, 62, WHITE, 26)
    write(icon, "Z", 222, 24, 40, WHITE, 28)
    return icon


LULLABY = ("#d8fbff", "#35c0f5", "#1583c8")  # it goes on green, on a button, and on violet, on its card


def notes(tones=LULLABY) -> Icon:
    """Two notes of a lullaby."""
    icon = Icon()
    high, low, shade = tones
    for x, y in ((68, 196), (190, 170)):
        icon.piece(disc(x, y, 42, 32), high, low, [(f"M{x - 50} {y + 10}Q{x} {y + 22} {x + 50} {y - 14}V{y + 50}H{x - 50}Z", shade)], [(disc(x - 14, y - 10, 13, 7), 0.8)], move=f"rotate(-16 {x} {y})")
    icon.piece("M86 194V58Q86 48 96 46L216 18Q230 16 230 30V168H204V84L112 106V194Z", high, low, [("M204 60H214V170H204ZM86 100H96V200H86Z", shade), ("M112 92L206 70V86L112 108Z", shade)], [("M98 60L212 33V44L98 72Z", 0.75)])
    for x, y in ((68, 196), (190, 170)):  # the head goes over the foot of its stem
        icon.raw(f'<path d="{disc(x, y, 34, 24)}" fill="{low}" transform="rotate(-16 {x} {y})"/><path d="{disc(x - 12, y - 9, 13, 7)}" fill="#fff" opacity=".8" transform="rotate(-16 {x} {y})"/>')
    return icon


def cart() -> Icon:
    """The cart that pulls the beasts home."""
    icon = Icon()
    icon.cord("M46 128L6 104", 16, WOOD)
    icon.piece("M34 74H236L218 168H52Z", WOOD[0], WOOD[1], [("M40 146H230V172H40Z", WOOD[2])], [(box(52, 96, 40, 8, 4), 0.6)],
               extra="".join(f'<path d="M{x} 70V172" stroke="{INK}" stroke-width="6"/>' for x in (96, 136, 176)))  # fmt: skip
    icon.piece(box(20, 54, 228, 34, 10), "#ffe08a", "#eb9434", [(box(20, 76, 228, 14), "#c46a1c")], [(box(32, 60, 120, 7, 3), 0.8)], extra=studs([(48 + 44 * k, 64) for k in range(5)], 13))
    for x in (84, 188):
        icon.piece(disc(x, 184, 44), SKY[0], SKY[1], [(f"M{x - 50} 200H{x + 50}V240H{x - 50}Z", SKY[2])])
        icon.piece(disc(x, 184, 24), CREAM[0], CREAM[1], line=7, edge=False)
        icon.raw(f'<path d="{disc(x, 184, 8)}" fill="{INK}"/>')
    return icon


def paw() -> Icon:
    """The print of a beast."""
    icon = Icon()
    high, low, shade = ORANGE
    for x, y, a, b, turn in ((34, 122, 27, 37, -24), (92, 58, 30, 42, -8), (164, 58, 30, 42, 8), (222, 122, 27, 37, 24)):
        icon.piece(disc(x, y, a, b), high, low, [(f"M{x - a} {y + b * 0.35}H{x + a}V{y + b}H{x - a}Z", shade)], [(disc(x - a * 0.25, y - b * 0.45, a * 0.4, b * 0.22), 0.8)], move=f"rotate({turn} {x} {y})")
    icon.piece("M128 118Q176 118 204 172Q224 236 172 236Q146 236 128 226Q110 236 84 236Q32 236 52 172Q80 118 128 118Z", high, low, [("M30 206Q128 226 226 196V250H30Z", shade)], [("M84 162Q98 138 122 134L124 146Q104 150 94 168Z", 0.8)])
    return icon


def treadmill() -> Icon:
    icon = Icon()
    icon.cord("M206 176L182 66", 24, STEEL)
    icon.piece(box(94, 24, 112, 50, 16), SKY[0], SKY[1], [("M90 58H210V80H90Z", SKY[2])], [(box(108, 32, 52, 8, 4), 0.85)])
    icon.piece(box(8, 168, 240, 62, 30), RED[0], RED[1], [("M8 208H250V234H8Z", RED[2])], [(box(34, 174, 70, 7, 3), 0.7)])
    icon.piece(box(32, 178, 192, 32, 16), DARK[0], DARK[1], line=7, edge=False, extra="".join(f'<path d="M{x} 214L{x + 22} 174" stroke="#aebbe0" stroke-width="10"/>' for x in (56, 94, 132, 170)))
    return icon


def drink() -> Icon:
    icon = Icon()
    icon.piece(box(74, 14, 108, 40, 14), STEEL[0], STEEL[1], [("M70 36H190V60H70Z", STEEL[2])])
    icon.piece("M60 60Q60 42 78 42H178Q196 42 196 60V206Q196 224 178 224H78Q60 224 60 206Z", "#6fa8ff", "#2348e0", [("M160 40H200V230H160Z", "#1a2fa8")], [("M74 58H92V206H74Z", 0.55)])
    icon.piece(box(70, 214, 116, 26, 10), STEEL[0], STEEL[1], [("M66 228H190V244H66Z", STEEL[2])])
    icon.piece("M146 66H176L156 112H184L108 206L122 144H86Z", "#fff79a", "#ffb400", [("M184 60L148 122H176L104 210H200Z", "#ff9400")], edge=False)
    return icon


def wrench() -> Icon:
    icon = Icon()
    turn = "rotate(45 128 128)"
    icon.piece("M108 86H148V170H108Z", STEEL[0], STEEL[1], [("M130 80H150V176H130Z", STEEL[2])], move=turn)
    icon.piece("M98 -4V44L128 62L158 44V-4A60 60 0 0 1 152 106H104A60 60 0 0 1 98 -4Z", STEEL[0], STEEL[1], [("M136 -10H200V120H136V58L160 44Z", STEEL[2])], [("M80 20Q70 46 82 70L90 64Q82 44 88 24Z", 1)], move=turn)
    icon.piece(box(98, 148, 60, 116, 26), RED[0], RED[1], [("M132 140H160V270H132Z", RED[2])], [(box(108, 164, 10, 70, 5), 0.7)], move=turn)
    return icon


HEART = "M116 222C18 150 2 102 18 62C36 22 90 20 116 64C142 20 196 22 214 62C230 102 214 150 116 222Z"


def chance() -> Icon:
    """A heart that goes on asleep, and one more."""
    icon = Icon()
    icon.piece(HEART, "#ff8a9c", "#f0204e", [("M10 120Q60 200 116 200Q190 180 226 90V240H10Z", "#b80a3c")], [("M34 92Q34 58 64 50L66 62Q48 70 46 94Z", 0.95)])
    write(icon, "Z", 114, 76, 72, WHITE, 26, edge=False)
    plus(icon, 200, 192, 46)
    return icon


def lock() -> Icon:
    icon = Icon()
    icon.cord("M78 112V82A50 50 0 0 1 178 82V112", 28, STEEL)
    icon.piece(box(34, 100, 188, 134, 26), GOLD[0], GOLD[1], [("M30 200H226V240H30Z", GOLD[2])], [(box(52, 112, 92, 10, 5), 0.85)])
    icon.raw(f'<path d="{disc(128, 154, 21)}M116 160H140L148 206H108Z" fill="{INK}"/>')
    return icon


def easy() -> Icon:
    """It gets home asleep."""
    icon = Icon()
    icon.cord("M40 138L100 198L218 62", 48, ("#ffffff", "#eaffd8", "#8fdc6a"))
    return icon


def tight() -> Icon:
    """Just in time."""
    icon = Icon()
    icon.piece("M64 48H192Q194 104 148 130Q194 156 192 212H64Q62 156 108 130Q62 104 64 48Z", "#e8fbff", "#9fdcf5",
               [("M78 80H178Q168 106 128 126Q88 106 78 80Z", "#ffb31a"), ("M122 120H134V190H122Z", "#ffb31a"), ("M60 214Q90 164 128 160Q166 164 196 214Z", "#ff9410")], [("M76 58H90Q92 92 104 106L96 110Q76 92 76 58Z", 0.9)])  # fmt: skip
    for y in (18, 200):
        icon.piece(box(42, y, 172, 38, 14), WOOD[0], WOOD[1], [(f"M40 {y + 24}H220V{y + 40}H40Z", WOOD[2])], [(box(56, y + 7, 84, 7, 3), 0.8)])
    return icon


def heavy() -> Icon:
    icon = Icon()
    icon.cord(disc(128, 58, 30), 24, STEEL)
    icon.piece("M76 92H180Q190 92 193 102L228 216Q232 232 216 232H40Q24 232 28 216L63 102Q66 92 76 92Z", "#8d97ba", "#414867", [("M20 198H240V240H20Z", "#2a2f4a")], [("M82 104H112L78 206H50Z", 0.35)])
    icon.piece(star(132, 164, 40, 0.52), "#ffffff", "#ffd04a", [("M132 110H190V220H132Z", "#ffab10")], line=7, edge=False)
    return icon


def legendary() -> Icon:
    """A medal of eight points round a gem."""
    icon = Icon()
    icon.piece(rays(128, 128, 116, 78, 8), GOLD[0], GOLD[1], [("M128 0H256V256H128Q190 128 128 0Z", GOLD[2])], [("M56 96Q72 60 108 48L112 60Q84 72 70 102Z", 0.9)])
    icon.piece(disc(128, 128, 60), "#6a2a9e", "#3c1266", line=7, edge=False)
    icon.piece("M128 80L172 116L128 180L84 116Z", "#ffb0f0", "#d636d8", [("M128 116H176L128 184Z", "#9c1ab8"), ("M84 116H128L128 184Z", "#e65ae6")], [("M128 84L106 112H128Z", 0.8)], line=7, edge=False)
    return icon


def upgrades() -> Icon:
    icon = Icon()
    icon.piece("M128 172L212 214V246L128 208L44 246V214Z", ORANGE[0], ORANGE[1], [("M128 208L212 246V226L128 190L44 226V246Z", ORANGE[2])])
    icon.piece("M128 10L232 118H176V172H80V118H24Z", GOLD[0], GOLD[1], [("M128 0H240V118H176V180H128Z", GOLD[2])], [("M124 32L58 100H76L124 52Z", 0.9)])
    return icon


def meadow() -> Icon:
    icon = Icon()
    icon.cord("M128 130V236", 18, GREEN)
    icon.piece("M132 218Q150 168 216 176Q204 232 132 226Z", GREEN[0], GREEN[1], [("M132 224Q180 214 216 176V240H132Z", GREEN[2])])
    for k in range(5):
        a = math.radians(72 * k - 90)
        x, y = 128 + 54 * math.cos(a), 92 + 54 * math.sin(a)
        icon.piece(disc(x, y, 38), PINK[0], PINK[1], [(f"M{x - 40} {y + 14}H{x + 40}V{y + 40}H{x - 40}Z", PINK[2])], [(disc(x - 10, y - 18, 12, 7), 0.75)])
    icon.piece(disc(128, 92, 33), GOLD[0], GOLD[1], [("M90 100H170V130H90Z", GOLD[2])], [(disc(118, 78, 11, 7), 0.9)], edge=False)
    return icon


def swamp() -> Icon:
    """Two cattails over a pool."""
    icon = Icon()
    icon.cord("M84 210V60", 13, GREEN)
    icon.cord("M168 210V90", 13, GREEN)
    icon.piece("M112 214Q116 130 146 40Q160 130 138 214Z", GREEN[0], GREEN[1], [("M130 220Q148 130 146 40L170 220Z", GREEN[2])])
    for x, y in ((84, 24), (168, 62)):
        icon.piece(box(x - 24, y, 48, 92, 24), "#d98b4a", "#8a4418", [(f"M{x + 4} {y}H{x + 26}V{y + 92}H{x + 4}Z", "#642c0c")], [(box(x - 14, y + 14, 9, 46, 4), 0.55)])
    icon.piece(disc(128, 212, 116, 34), "#6af0d8", "#0f9a9c", [("M10 218Q128 240 246 218V250H10Z", "#0a6f78")], [(box(54, 196, 74, 9, 4), 0.8), (box(150, 210, 44, 8, 4), 0.8)])
    return icon


def canyon() -> Icon:
    """A table of rock in its layers, worn by the wind, and a cactus before it."""
    icon = Icon()
    layers = [("M0 74Q60 66 120 76T256 70V92Q180 98 120 94T0 96Z", "#ffb46a"), ("M0 126Q70 118 130 128T256 122V140Q180 148 120 144T0 146Z", "#ffb46a"),
              ("M134 20H200V130L250 220H160L140 140Z", "#b03c12"), ("M134 74Q170 80 200 74V92H134ZM138 126Q170 132 214 124L224 144H142Z", "#d9702c")]  # fmt: skip
    icon.piece("M8 214L34 136L52 126L48 62L62 34L92 26L150 30L176 42L184 70L178 124L204 138L236 214Z", "#ff9d4c", "#d64f1a", layers, [("M66 44L92 34H128V42L96 44L70 56Z", 0.75)])
    icon.piece(box(2, 200, 252, 40, 18), "#ffe09a", "#e8a03c", [("M2 224H254V244H2Z", "#bf7420")], [(box(24, 208, 60, 6, 3), 0.8)])
    icon.cord("M196 214V96M196 180H160V140M196 160H232V118", 32, GREEN)
    icon.piece(disc(196, 76, 15), PINK[0], PINK[1], line=7)
    return icon


def frost() -> Icon:
    icon = Icon()
    arms = "".join(f"M128 128L{128 + 100 * math.cos(a):.1f} {128 + 100 * math.sin(a):.1f}" for a in (math.radians(60 * k - 90) for k in range(6)))
    for k in range(6):
        a = math.radians(60 * k - 90)
        for side in (-1, 1):
            b = a + side * math.radians(48)
            x, y = 128 + 62 * math.cos(a), 128 + 62 * math.sin(a)
            arms += f"M{x:.1f} {y:.1f}L{x + 36 * math.cos(b):.1f} {y + 36 * math.sin(b):.1f}"
    icon.cord(arms, 20, ("#f2feff", "#8fe6ff", "#2f9fe6"))
    icon.piece(rays(128, 128, 36, 31, 6), "#ffffff", "#7fdcff", [("M128 80H180V180H128Z", "#3fb0ee")], line=7, edge=False)
    return icon


def volcano() -> Icon:
    icon = Icon()
    for x, y, r in ((160, 40, 26), (118, 48, 32), (142, 66, 24)):
        icon.piece(disc(x, y, r), "#fbf3ff", "#b9a6cc", [(f"M{x - r} {y + r * 0.4}H{x + r}V{y + r}H{x - r}Z", "#8d78a6")], line=6)
    icon.piece("M92 96H164L240 222Q246 236 230 236H26Q10 236 16 222Z", "#a0586e", "#4c2440", [("M140 90H170L250 240H176Z", "#331530")], [("M92 108L104 108L56 200H42Z", 0.25)])
    icon.piece("M78 118L94 90H162L178 118Q176 150 164 150Q154 150 154 136Q150 126 144 136V184Q142 198 130 198Q118 198 118 184V146Q114 134 108 144Q104 162 92 160Q80 156 78 118Z", "#fff27a", "#ff4a1a", [("M144 90H180V160H150Z", "#ff7a1a")], [("M100 98H138V106H98Z", 0.8)], line=7, edge=False)
    return icon


ICONS = {
    "Shop": stall, "Index": album, "Sprint": bolt, "More": more, "Coin": money, "Speed": speed, "Rebirth": rebirth, "Sleep": sleep, "Calm": notes,
    "Cart": cart, "Paw": paw, "Treadmill": treadmill, "EnergyDrink": drink, "InstantRepair": wrench, "SecondChance": chance, "Lock": lock,
    "Reach": easy, "Tight": tight, "Heavy": heavy, "Legendary": legendary, "Upgrades": upgrades, "Meadow": meadow, "Swamp": swamp,
    "Canyon": canyon, "Frost": frost, "Volcano": volcano,
}  # fmt: skip
