"""The icons of the panels: the shop, the upgrades, the rewards and the settings. Each is named as in UI/Assets.luau."""

import math

from game import LULLABY, WHITE
from pen import (CREAM, DARK, GOLD, GREEN, INK, ORANGE, PINK, RED, SKY, STEEL, VIOLET, WOOD, Icon, arc, box, coin, disc, plus, star, studs,
                 twinkle, write)  # fmt: skip


def feeder() -> Icon:
    """A bowl heaped with berries."""
    icon = Icon()
    for x, y, r, tones in ((84, 92, 34, PINK), (172, 92, 34, VIOLET), (128, 66, 38, RED), (128, 112, 34, ORANGE)):
        high, low, shade = tones
        icon.piece(disc(x, y, r), high, low, [(f"M{x - r} {y + r * 0.4}H{x + r}V{y + r}H{x - r}Z", shade)], [(disc(x - r * 0.3, y - r * 0.42, r * 0.34, r * 0.2), 0.9)])
    icon.piece("M18 122H238Q236 226 170 226H86Q20 226 18 122Z", SKY[0], SKY[1], [("M10 190Q128 214 246 160V240H10Z", SKY[2])], [("M40 146H58Q62 184 80 202L68 206Q44 184 40 146Z", 0.8)])
    icon.piece(box(8, 104, 240, 32, 14), "#d6fbff", "#4cc4f6", [(box(8, 124, 240, 14), SKY[2])], [(box(24, 110, 110, 7, 3), 0.9)])
    return icon


def grip() -> Icon:
    """A padded mitt, which wakes nobody. Its card is pink."""
    icon = Icon()
    icon.piece("M84 184V150Q24 164 20 124Q20 98 48 98Q70 98 84 112V96Q84 24 146 24Q210 24 210 96V184Z", SKY[0], SKY[1], [("M168 20H220V190H168Q196 100 168 20ZM16 132Q50 150 84 134V160H16Z", SKY[2])], [("M100 96Q100 52 128 42L132 52Q112 64 112 98Z", 0.85)])
    icon.piece("M148 146C100 112 104 78 126 78C138 78 146 86 148 94C150 86 158 78 170 78C192 78 196 112 148 146Z", "#ff9fc8", "#f0407e", line=7, edge=False)
    icon.piece(box(68, 172, 158, 60, 22), CREAM[0], CREAM[1], [(box(68, 210, 158, 26), CREAM[2])], [(box(86, 181, 70, 8, 4), 0.95)])
    return icon


def gear() -> Icon:
    icon = Icon()
    dots = []
    for k in range(8):
        for turn, r in ((-15, 84), (-10, 114), (10, 114), (15, 84)):
            a = math.radians(45 * k + turn)
            dots.append(f"{128 + r * math.cos(a):.1f} {128 + r * math.sin(a):.1f}")
    icon.piece("M" + "L".join(dots) + "Z", STEEL[0], STEEL[1], [("M10 168Q128 200 246 150V250H10Z", STEEL[2])], [("M62 104Q74 72 106 60L110 72Q86 82 74 108Z", 1)])
    icon.piece(disc(128, 128, 48), GOLD[0], GOLD[1], [("M70 142H190V190H70Z", GOLD[2])], [(disc(112, 102, 14, 7), 0.8)], edge=False)
    icon.raw(f'<path d="{disc(128, 128, 20)}" fill="{INK}"/>')
    return icon


def sound() -> Icon:
    icon = Icon()
    icon.piece(box(14, 90, 70, 84, 14), DARK[0], DARK[1], [(box(14, 146, 70, 30), DARK[2])])
    icon.piece("M66 96L130 36Q146 24 146 46V218Q146 240 130 228L66 168Z", GOLD[0], GOLD[1], [("M60 150L150 176V240H60Z", GOLD[2])], [("M84 96L128 56V70L92 104Z", 0.9)])
    icon.cord(arc(136, 132, 52, -42, 42), 19, WHITE)
    icon.cord(arc(136, 132, 94, -44, 44), 19, WHITE)
    return icon


def vibration() -> Icon:
    """A phone that shakes."""
    icon = Icon()
    turn = "rotate(-10 128 128)"
    icon.piece(box(72, 22, 112, 212, 22), DARK[0], DARK[1], [(box(72, 176, 112, 62), DARK[2])], [(box(84, 30, 60, 6, 3), 0.5)], move=turn)
    icon.piece(box(86, 48, 84, 146, 8), SKY[0], SKY[1], [(box(86, 146, 84, 50), SKY[2])], [(box(94, 56, 12, 60, 6), 0.7)], line=7, move=turn, edge=False)
    icon.raw(f'<path d="{disc(128, 214, 8)}" fill="#fff" opacity=".8" transform="{turn}"/>')
    for side in (0, 180):
        for r, half in ((92, 24), (124, 28)):
            icon.cord(arc(128, 128, r, side - half - 8, side + half - 8), 17, GOLD)
    return icon


def music() -> Icon:
    """A record with a note on it: the lullaby of Calm has two and no record."""
    icon = Icon()
    icon.piece(disc(116, 128, 104), DARK[0], DARK[1], [("M10 160Q116 200 224 150V240H10Z", DARK[2])])
    for r in (88, 70):
        icon.raw(f'<path d="{disc(116, 128, r)}" fill="none" stroke="#20243c" stroke-width="5"/>')
    icon.raw(f'<path d="{arc(116, 128, 79, 200, 250)}{arc(116, 128, 79, 20, 70)}" fill="none" stroke="#fff" stroke-width="9" stroke-linecap="round" opacity=".45"/>')
    icon.piece(disc(116, 128, 42), PINK[0], PINK[1], [("M70 140H160V180H70Z", PINK[2])], line=7, edge=False)
    icon.raw(f'<path d="{disc(116, 128, 9)}" fill="{INK}"/>')
    icon.piece("M178 190V32Q180 20 190 28Q238 58 236 112Q218 86 204 86V190Z", GOLD[0], GOLD[1], [("M196 60H206V200H196ZM204 74Q226 80 240 116L220 96L204 88Z", GOLD[2])])
    icon.piece(disc(170, 198, 40, 31), GOLD[0], GOLD[1], [("M120 208Q170 220 214 184V240H120Z", GOLD[2])], [(disc(156, 188, 12, 7), 0.9)], move="rotate(-14 170 198)")
    return icon


def sparkles() -> Icon:
    icon = Icon()
    for x, y, r in ((104, 140, 108), (206, 56, 50), (212, 208, 42)):
        icon.piece(twinkle(x, y, r), "#fffbc0", "#ffc21f", [(f"M{x} {y - r}H{x + r}V{y + r}H{x}Q{x + r * 0.4} {y} {x} {y - r}Z", "#ff9d14")], [(twinkle(x - r * 0.08, y - r * 0.1, r * 0.42), 0.95)])
    return icon


def pajamas() -> Icon:
    """The nightcap that comes with the first rebirth."""
    icon = Icon()
    icon.piece("M24 190C28 112 60 34 132 20C204 8 250 62 250 140V158H212V146C212 108 188 84 156 92C166 122 170 154 168 190Z", "#8ea2ff", "#3f51dc",
               [("M20 190Q22 164 28 146Q100 172 164 144Q170 166 168 190Z", "#2c38ae"), ("M206 142Q234 146 256 126V160H206Z", "#2c38ae")],
               [("M52 126Q64 78 112 48Q84 86 78 134Z", 0.55)])  # fmt: skip
    icon.piece(star(112, 116, 34, turn=-10), GOLD[0], GOLD[1])
    icon.piece(disc(231, 182, 33), GOLD[0], GOLD[1], [("M190 194Q230 210 270 178V230H190Z", GOLD[2])], [(disc(221, 170, 10, 7), 0.9)])
    icon.piece(box(4, 174, 184, 56, 28), "#ffffff", "#f3ead2", [("M4 209H188V236H4Z", "#d9c79c")], [(box(28, 184, 54, 9, 4.5), 0.95)])
    return icon


def gift() -> Icon:
    icon = Icon()
    for side in (1, -1):
        icon.piece("M0 4Q54 -56 78 -26Q88 6 0 16Z", GOLD[0], GOLD[1], [("M0 16Q70 10 80 -20V24H0Z", GOLD[2])], move=f"translate(128 66) scale({side} 1)")
    icon.piece(box(34, 112, 188, 122, 12), SKY[0], SKY[1], [("M34 200H224V240H34Z", SKY[2])], [(box(48, 126, 12, 62, 5), 0.7)])
    icon.piece(box(18, 72, 220, 50, 12), "#c4f8ff", "#3fbdf5", [("M18 106H240V124H18Z", SKY[2])], [(box(34, 80, 60, 8, 4), 0.9)])
    icon.piece("M104 72H152V234H104Z", "#ffe75a", "#ffa412", [("M136 60H154V240H136Z", GOLD[2]), ("M100 114H156V124H100Z", GOLD[2])], line=7, edge=False)
    icon.piece(disc(128, 66, 18), GOLD[0], GOLD[1], line=7)
    return icon


def check() -> Icon:
    icon = Icon()
    icon.piece(disc(128, 128, 108), GREEN[0], GREEN[1], [("M10 168Q128 214 246 150V250H10Z", GREEN[2])], [("M44 108Q56 64 98 46L103 58Q68 76 58 112Z", 0.85)])
    icon.cord("M78 134L114 170L182 92", 30, WHITE, edge=False)
    return icon


def sack() -> Icon:
    icon = Icon()
    icon.piece("M92 60Q70 30 78 18Q104 28 128 18Q152 28 178 18Q186 30 164 60Z", WOOD[0], WOOD[1], [("M140 10H190V64H140Z", WOOD[2])])
    icon.piece("M94 70H162Q236 124 232 188Q230 234 184 234H72Q26 234 24 188Q20 124 94 70Z", "#ffd08a", "#d98436", [("M20 190Q128 226 236 170V240H20Z", "#ab5c20")], [("M54 156Q62 122 88 100L96 110Q74 130 68 160Z", 0.7)])
    icon.piece(box(76, 54, 104, 26, 12), RED[0], RED[1], [(box(76, 68, 104, 14), RED[2])])
    coin(icon, 128, 156, 48, edge=False)
    return icon


def chest() -> Icon:
    """A chest that does not close for all the coins in it."""
    icon = Icon()
    icon.piece("M28 88V66Q28 18 76 18H180Q228 18 228 66V88Z", WOOD[0], WOOD[1], [("M28 66H230V92H28Z", "#5a2410")], [("M48 60Q50 36 76 34H110V44H80Q62 46 58 62Z", 0.7)])
    for x in (62, 168):
        icon.piece(f"M{x} 18H{x + 26}V88H{x}Z", GOLD[0], GOLD[1], line=6, edge=False)
    for x, y, r in ((74, 104, 32), (182, 104, 32), (128, 92, 40)):
        coin(icon, x, y, r)
    icon.piece(box(18, 116, 220, 118, 14), WOOD[0], WOOD[1], [("M18 196H240V240H18Z", WOOD[2])], [(box(98, 126, 60, 7, 3), 0.7)])
    for x in (44, 180):
        icon.piece(f"M{x} 116H{x + 32}V234H{x}Z", GOLD[0], GOLD[1], [(f"M{x + 20} 110H{x + 34}V240H{x + 20}Z", GOLD[2])], line=7, edge=False)
    icon.piece(box(100, 130, 56, 58, 12), STEEL[0], STEEL[1], [("M100 172H160V190H100Z", STEEL[2])], line=7, edge=False)
    icon.raw(f'<path d="{disc(128, 154, 9)}M124 156H132L136 176H120Z" fill="{INK}"/>')
    return icon


def vault() -> Icon:
    """A safe with the wheel of its door, and what does not fit in it."""
    icon = Icon()
    icon.piece(box(30, 206, 44, 32, 6), DARK[0], DARK[1])
    for y in (54, 134):
        icon.piece(box(0, y, 26, 44, 8), DARK[0], DARK[1])
    icon.piece(box(14, 14, 214, 206, 22), STEEL[0], STEEL[1], [("M10 188H246V230H10Z", STEEL[2])], [(box(32, 23, 100, 8, 4), 1)])
    icon.piece(box(40, 42, 162, 148, 14), "#7f8ab4", "#485078", [("M40 160H220V194H40Z", "#333a5e")], line=7, edge=False)
    icon.cord(disc(121, 108, 38), 14, GOLD, edge=False)
    icon.cord("M121 56V160M69 108H173", 14, GOLD, edge=False)
    icon.piece(disc(121, 108, 17), RED[0], RED[1], line=7, edge=False)
    for x, y, r in ((214, 164, 34), (152, 206, 34), (214, 214, 36)):
        coin(icon, x, y, r)
    return icon


def refill() -> Icon:
    """One note of the lullaby, and more of it."""
    icon = Icon()
    high, low, shade = LULLABY
    icon.piece("M92 194V28Q94 14 108 20L196 64Q206 70 206 84V124Q190 96 122 78V194Z", high, low, [("M108 60H124V200H108ZM122 70Q190 88 206 124L196 70Z", shade)], [("M102 34H112V120H102Z", 0.7)])
    icon.piece(disc(74, 198, 48, 37), high, low, [("M20 208Q74 224 126 184V240H20Z", shade)], [(disc(58, 184, 15, 8), 0.8)], move="rotate(-14 74 198)")
    plus(icon, 186, 186, 50)
    return icon


def twice() -> Icon:
    """Two coins, and the 2x that it gives."""
    icon = Icon()
    coin(icon, 164, 92, 74)
    coin(icon, 98, 126, 86, mark=False)
    write(icon, "2x", 98, 92, 72, WHITE, 26, 26, edge=False)
    return icon


def magnet() -> Icon:
    icon = Icon()
    coin(icon, 128, 190, 48)
    icon.piece("M18 150V112Q18 12 128 12Q238 12 238 112V150H172V112Q172 74 128 74Q84 74 84 112V150Z", RED[0], RED[1], [("M172 60Q200 84 200 150H240V12H140Q172 30 172 60Z", RED[2])], [("M40 104Q44 54 88 38L93 50Q58 66 54 106Z", 0.8)])
    for x in (18, 172):
        icon.piece(f"M{x} 112H{x + 66}V150H{x}Z", STEEL[0], STEEL[1], [(f"M{x + 40} 106H{x + 68}V156H{x + 40}Z", STEEL[2])], line=7, edge=False)
    return icon


def crown() -> Icon:
    icon = Icon()
    icon.piece("M44 200L20 84L82 128L128 42L174 128L236 84L212 200Z", GOLD[0], GOLD[1], [("M128 42L174 128L236 84L212 210H160Q180 130 128 42Z", GOLD[2])], [("M44 112L60 124L72 184H60Z", 0.8)])
    for x, y, r, tones in ((22, 74, 18, SKY), (128, 32, 21, PINK), (234, 74, 18, SKY)):
        icon.piece(disc(x, y, r), tones[0], tones[1], [(f"M{x - r} {y + 4}H{x + r}V{y + r}H{x - r}Z", tones[2])], line=7)
    icon.piece(box(34, 184, 188, 44, 14), RED[0], RED[1], [("M34 210H224V230H34Z", RED[2])], [(box(48, 191, 60, 6, 3), 0.7)])
    icon.piece("M128 184L150 206L128 228L106 206Z", "#c8fbff", "#25b4f2", [("M128 206H150L128 228Z", SKY[2])], line=7, edge=False)
    return icon


def ladder(text: str, tones):
    """How many times faster: the bolt of Sprint behind its number, a color for each step."""

    def draw() -> Icon:
        icon = Icon()
        d = "M146 0H204L176 62H226L104 226L126 130H70Z"
        icon.piece(d, "#ff8a1a", "#c73d06", move="translate(12 13)", line=7)
        icon.piece(d, "#fff47a", "#ffb400", [("M204 -4L160 78H230L100 230L144 112H60V132H134L104 230H240V-4Z", "#ff9400")], [("M150 10H164L108 98H94Z", 0.9)])
        write(icon, text, 140, 114, 112, tones, 27, 28, most=250)
        return icon

    return draw


STEPS = {
    "2": GREEN, "4": ("#ffffff", "#e4f4ff", "#8fb6dc"), "8": ORANGE, "16": VIOLET, "32": PINK, "64": RED,
    "128": ("#d8fff6", "#22d6b8", "#0c8f80"), "256": ("#ffffff", "#ffe9a0", "#f0a81c"),
}  # fmt: skip

ICONS = {
    "Settings": gear, "Sound": sound, "Vibration": vibration, "Music": music, "Sparkles": sparkles, "Pajamas": pajamas, "Gift": gift, "Check": check, "Feeder": feeder, "SoftGrip": grip,
    **{f"SpeedX{step}": ladder(f"x{step}", tones) for step, tones in STEPS.items()}, "DoubleCoins": twice, "AutoCollect": magnet, "Vip": crown,
    "CoinsSmall": sack, "CoinsMedium": chest, "CoinsLarge": vault, "CalmRefill": refill,
}  # fmt: skip
