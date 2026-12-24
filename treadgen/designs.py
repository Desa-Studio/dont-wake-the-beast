"""The eleven treadmills, from level 0 to 10: a whole beast asleep each. What each one is, in disenos.md.

A design returns its grid and what it is made of: `parts` are (name, mask, pivot in cells, motion, amp,
speed, phase, mirrored) and `belt` is (length of the pattern in cells, base colour, painter).
"""

from shape import *


def chevron(z, X, color, long, wide=3, reach=11, at=0):
    """An arrow that points to where the runner goes."""
    behind_tip = (z + at - X) % long
    return (behind_tip < wide) & (X < reach), color


def pup():
    g = grid()
    deck(g, "wood1", "wood2", "wood3")
    g.re(g.box(0, 30, 2, 4, -44, 44) & (floor(g.Z) % 10 < 1), "wood0")
    fur = "honey3"
    ball(g, (0, 22, -32), (24, 24, 14), fur, 2.6)
    ball(g, (22, 10, -34), (8, 12, 11), fur, 2.4)
    limb(g, ((21, 22, -28), (24, 14, -14), (23, 8, 8)), 8, 6, fur)
    limb(g, ((23, 8, 6), (23, 8, 18), (23, 7, 32)), 6, 5.6, fur)
    paw(g, 23, 34, 7, "cream3", "honey1", line="honey1")
    chest = g.box(0, 20, 6, 42, -22, -16)
    g.put(chest & (g.X + np.maximum(0, g.Y - 34) < 20), "cream3")
    head = ball(g, (0, 52, -26), (24, 18, 13), fur, 3)
    patch = head & (np.hypot(g.X0 + 12, g.Y - 55) < 9.5) & (g.Z > -22)
    g.re(patch, "wood3")
    head |= ball(g, (0, 45, -12), (12, 8, 6), "cream3", 2.6)
    head |= ball(g, (0, 50, -8), (4.5, 3.2, 3), "ink1", 3)
    mark(g, oval(g, 0, 43, 1.2, 3), "wood1", -20)
    mark(g, oval(g, 4, 41, 4, 1.2), "wood1", -20)
    mark(g, oval(g, 19, 46, 3.4, 2.4), "pink3", -20)
    eye(g, 13, 54, 5, "wood2", fur, -24, -10)
    ear = limb(g, ((20, 62, -27), (27, 62, -26), (26, 44, -24)), 4.2, 5.6, "wood3")
    ear &= g.X > 19
    spots(g, (g.Z < -30) & ~head, [(9, 30, -46, 9), (22, 18, -46, 6)], "wood3")
    tail = limb(g, ((0, 16, -42), (2, 24, -44), (8, 34, -43)), 3.4, 3.4, "honey4", one=True)
    tail |= ball(g, (9, 38, -43), (5, 6, 3.2), "cream3", one=True)
    mouth(g, "wood0", "cream4")
    whole = (head | ear | (g.Y > 36) & (g.X > 16)) & (g.Y > 34) & ~tail & (g.Z > -42)
    parts = [
        ("Head", whole & ~ear, (0, 40, -28), "rockZ", 3, 0.5, 0, False),
        ("Ear", ear, (20, 64, -26), "rockZ", 9, 1, 0, True),
        ("Tail", tail, (0, 16, -42), "rockZ", 16, 2, 0, False),
    ]
    paint = lambda z, X: [(z % 12 < 1, "wood1"), (X > 13, "wood2"), chevron(z, X, "cream4", 24)]
    return g, parts, (24, "honey2", paint), "warm"


def tortoise():
    g = grid()
    deck(g, "stone1", "stone2", "moss3")
    skin = "leaf4"
    shell = ball(g, (0, 12, -26.5), (30, 56, 19.5), "clay3", 2.2, 4)
    row = floor((g.Y - 14) / 14)
    along = np.where(g.facing() == 0, g.Z, g.X0) + 60 + row % 2 * 8
    a, b = along % 16, (g.Y - 14) % 14
    g.re(shell & ((a < 2) | (b < 2)), "sand4")
    g.re(shell & (np.abs(a - 9) < 3) & (np.abs(b - 8) < 2.5), "clay4")
    lawn = shell & (g.Y > 56 + 3 * np.sin(g.X0 * 0.5) + 2 * np.sin(g.Z * 0.7))
    g.re(lawn, "moss3")
    g.re(lawn & (floor(g.X0 / 2 + 60) * 7 % 5 + floor(g.Z / 2 + 60) * 3 % 5 < 2), "moss4")
    rim = shell & (g.Y >= 8) & (g.Y < 14)
    g.re(rim, "sand3")
    for x, z in ((25, -36), (23, -2)):
        ball(g, (x, 8, z), (6.5, 10, 9), skin, 2.8)
    limb(g, ((22, 22, -16), (24, 16, -8), (23, 8, 0)), 7, 6, skin)
    paw(g, 23, 4, 7, skin, "cream4")
    for z, r, tall in ((18, 6, 5), (29, 5, 8), (39, 6, 4)):
        ball(g, (23, 4, z), (6, tall + 2, r), "stone3", 3)
        g.re((g.X > 17) & (np.abs(g.Z - z) < r) & (g.Y > tall) & (g.m > 0), "moss3")
    for x, z, h, cap in ((22, 30, 18, "red3"), (26, 16, 14, "gold3")):
        box(g, x - 2, x + 2, 6, h, z - 2, z + 2, "cream4")
        ball(g, (x, h, z), (5, 4.5, 5), cap, 2.4, h - 2)
    limb(g, ((0, 36, -24), (0, 48, -23), (0, 56, -16)), 10, 9, skin)
    head = ball(g, (0, 57, -10), (17, 13, 12), skin, 2.8)
    head |= ball(g, (0, 52, -1), (11, 7, 6), "cream5", 2.6)
    g.re(head & (g.Y > 62) & (floor(g.X + g.Z + 60) % 7 < 3), "leaf3")
    mark(g, oval(g, 3, 55, 1.2), "leaf1", -4)
    mark(g, (np.abs(flat(g)[1] - 49 - (flat(g)[0] / 9) ** 2 * 2) < 1.1) & (flat(g)[0] < 9), "leaf1", -4)
    mark(g, oval(g, 14, 52, 2.6, 2), "pink3", -12)
    eye(g, 10, 60, 5, "wood2", skin, -10, 4)
    stem = limb(g, ((0, 66, -26), (2, 74, -26), (0, 78, -26)), 1.6, 1.6, "moss3", one=True)
    for side in (-1, 1):
        stem |= ball(g, (side * 5, 75, -26), (5, 2.4, 3.6), "moss4", 2, one=True)
    stem |= ball(g, (0, 82, -26), (6, 6, 3), "pink4", 2.2)
    stem |= ball(g, (0, 82, -24), (2.4, 2.4, 3), "gold4", 2.2)
    tail = limb(g, ((0, 12, -40), (0, 12, -44), (0, 9, -45)), 5, 3, skin)
    mouth(g, "wood0", "sand3")
    parts = [
        ("Head", head & (g.Y > 43), (0, 50, -16), "rockX", 4, 0.5, 0, False),
        ("Flower", stem & (g.Y > 69), (0, 68, -26), "rockZ", 12, 1, 0, False),
    ]
    paint = lambda z, X: [(((z // 6) * 5 + X // 5) % 4 == 0, "moss2"), (z % 6 < 1, "moss1"), chevron(z, X, "cream4", 24)]
    return g, parts, (24, "moss3", paint), "lime"


def gator():
    g = grid()
    deck(g, "moss0", "moss1", "moss2")
    skin = "moss3"
    ball(g, (0, 24, -32), (29, 30, 14), skin, 3)
    ball(g, (24, 10, -28), (6, 10, 14), "moss2", 3)
    box(g, 17, 26, 4, 12, -30, 40, skin)
    ball(g, (0, 6, 40), (26, 6, 6), skin, 3)
    g.cut((g.X < 17) & (g.Z > 34) & (g.Y >= 6))
    box(g, 17, 20, 10, 12, -24, 40, "pink2")
    for z in range(-8, 42, 8):
        spike(g, (21, 11, z), (21, 21, z), 3.6, "cream5")
    limb(g, ((26, 22, -26), (28, 14, -14), (27, 9, 0)), 5, 4, "moss2")
    ball(g, (27, 9, 4), (3, 5, 6), "moss2", 2.6)
    top = ball(g, (0, 54, -20), (22, 9, 22), skin, 4)
    top |= ball(g, (0, 56, -4), (15, 8, 9), skin, 3.4)
    top |= ball(g, (6, 62, -1), (4, 2.6, 4), "moss4", 2.4)
    mark(g, oval(g, 6, 61, 1.4), "moss0", -4)
    g.re(top & (g.Y < 48), "pink2")
    top |= ball(g, (13, 67, -24), (8.5, 9, 7), "moss4", 2.6)
    for x, z in ((9, 2), (15, -3)):
        top |= spike(g, (x, 49, z), (x, 41, z), 3.4, "cream5")
    for z in (-10, -18):
        top |= spike(g, (20, 47, z), (20, 38, z), 3.2, "cream5")
    eye(g, 13, 68, 5.4, "gold3", "moss4", -30, -10)
    coat(g, (g.Z < -30) & (g.Y > 6), "moss2", skin, "moss4", 8, 8)
    for y, z in ((58, -40), (46, -44), (34, -44), (22, -44)):
        spike(g, (0, y - 4, z), (0, y + 8, z - 2), 5, "gold3")
    tail = limb(g, ((-6, 10, -42), (-22, 6, -44), (-25, 30, -43)), 6, 4.4, skin, one=True)
    tail |= limb(g, ((-25, 30, -43), (-27, 46, -43), (-18, 54, -43)), 4.4, 2, skin, one=True)
    for y in (20, 30, 40):
        tail |= spike(g, (-26, y, -43), (-30, y + 5, -43), 3, "gold3", one=True)
    mouth(g, "red0", "pink2", 17, 44)
    parts = [
        ("Jaw", top & (g.Y > 37) & (g.Z > -42), (0, 48, -38), "rockX", 4, 0.5, 0, False),
        ("Tail", tail & (g.Y > 24) & (g.X > 14), (-25, 24, -43), "rockZ", 7, 1, 0, False),
    ]
    paint = lambda z, X: [(X < 1, "pink1"), ((np.hypot(X % 8 - 4, z % 8 - 4) < 1.5) & (X > 3), "pink4"), chevron(z, X, "cream5", 24)]
    return g, parts, (24, "pink3", paint), "lime"


def ram():
    g = grid()
    deck(g, "clay1", "clay2", "gold3")
    wool, face = "cream4", "ink2"
    ball(g, (0, 30, -30), (25, 30, 13), wool, 2.4)
    for row, y in enumerate(range(8, 58, 8)):
        wide = 24 * math.sqrt(max(0, 1 - ((y - 26) / 36) ** 2))
        for i in range(-4, 5):
            turned = (i + row % 2 / 2) * math.pi / 4.5
            at = (wide * math.sin(turned), y, -31 - 9 * math.cos(turned))
            ball(g, at, (6.4, 5.6, 5), ("cream5", wool)[(i + row) % 2], 2.2, one=True)
    for z, r in ((-16, 9), (-7, 9), (3, 8.4), (12, 7.6)):
        ball(g, (22.5, r * 0.9, z), (7, r * 1.1, 6), wool if z % 2 else "cream5", 2.3)
    ball(g, (23, 9, 20), (5.6, 8.4, 5), face, 2.8)
    sole = ball(g, (23, 10, 26), (6.8, 10.5, 3.4), "gold3", 3)
    g.re(sole & (np.abs(g.X - 23) < 1.1) & (g.Y > 3), "gold1")
    for x in (20, 26):
        g.re(sole & (np.hypot(g.X - x, g.Y - 11) < 1.8) & (g.Z > 26), "gold5")
    ball(g, (23, 3, 37), (6, 4, 5), "cream5", 2.4)
    limb(g, ((22, 40, -20), (24, 30, -14), (17, 34, -12)), 5, 4.4, wool, bands=(wool, "cream5"))
    ball(g, (16, 34, -11), (3.6, 4, 3.6), face, 2.6)
    head = ball(g, (0, 52, -20), (13, 15, 11), face, 3)
    head |= ball(g, (0, 47, -9), (9, 7, 6), "ink3", 2.8)
    for x, y in ((0, 69), (9, 66), (5, 72)):
        head |= ball(g, (x, y, -19), (7.5, 6, 8), "cream5", 2.3)
    horn = np.zeros(g.m.shape, bool)
    for i in range(60):
        t = i / 59
        a, r = 2.5 - t * 5.6, 8.6 - t * 1.2
        at = (20.5 + math.cos(a) * r, 56 + math.sin(a) * r, -22 + t * 9)
        horn |= ball(g, at, (4.4 - t * 2.8,) * 3, "gold4" if i // 4 % 2 else "gold2", 2.4)
    ear = limb(g, ((12, 47, -20), (17, 43, -19), (22, 40, -18)), 3, 2.6, face)
    mark(g, oval(g, 3, 49, 1.4, 1), "pink3", -10)
    mark(g, (np.abs(flat(g)[1] - 43 - (flat(g)[0] / 6) ** 2 * 2) < 1) & (flat(g)[0] < 6), "pink2", -10)
    eye(g, 7, 57, 4.4, "gold4", "ink3", -16, -6, lash="cream4")
    bell = ball(g, (0, 36, -10), (4.6, 4.6, 4), "gold4", 2.6)
    bell |= box(g, 0, 6, 32, 34, -14, -6, "gold2")
    bell |= box(g, 0, 2, 30, 32, -12, -8, "gold1")
    ball(g, (0, 40, -46), (7, 7, 5), "cream5", 2.2)
    tail = ball(g, (0, 24, -44), (7, 7, 4), "cream5", 2.2)
    mouth(g, "clay0", "red3", 16, 28, "gold3")
    parts = [
        ("Bell", bell, (0, 41, -14), "rockZ", 16, 1, 0, False),
        ("Head", (head | horn | ear) & (g.Y > 36), (0, 46, -24), "rockX", 4, 0.5, 0, False),
    ]
    paint = lambda z, X: [((X > 12) & (z % 8 < 4), "gold3"), (np.abs(X % 12 - 6) + np.abs(z % 24 - 12) < 4, "clay4"), chevron(z, X, "cream4", 24)]
    return g, parts, (24, "red2", paint), "gold"


def owl():
    g = grid()
    deck(g, "wood0", "navy1", "gold3")
    ball(g, (0, 36, -30), (25, 40, 15), "navy3", 2.8)
    belly = (g.X < 18) & (g.Y > 6) & (g.Y < 46) & (g.Z > -19) & (g.m > 0)
    g.re(belly, "cream3")
    row = floor(g.Y / 5)
    g.re(belly & ((floor(g.X0 + 60 + row % 2 * 4) % 8 - 3.5) ** 2 / 6 + (g.Y % 5 - 4) ** 2 / 6 < 1), "sand3")
    head = ball(g, (0, 60, -24), (25, 17, 14), "navy3", 3)
    disc_ = oval(g, 11, 60, 11.5, 12, 2.3)
    mark(g, disc_, "cream4", -30)
    mark(g, disc_ & ~oval(g, 11, 60, 9.5, 10, 2.3), "gold3", -30)
    tuft = limb(g, ((17, 70, -24), (22, 80, -25), (27, 90, -27)), 6, 1.6, "navy2")
    tuft |= limb(g, ((17, 71, -20), (20, 77, -21), (23, 83, -22)), 3, 1.2, "pink3")
    beak = spike(g, (0, 56, -12), (0, 47, -4), 5.5, "gold3")
    beak |= ball(g, (0, 57, -11), (4.5, 4, 4), "gold4", 2.4)
    for y, x in ((71, 0), (68, 5), (72, 9)):
        mark(g, oval(g, x, y, 1.9), "*gold", -30)
    eye(g, 11, 60, 7, "gold3", "cream3", -30, -5)
    wing = np.zeros(g.m.shape, bool)
    for i, (z1, tall) in enumerate(((0, 48), (12, 36), (23, 25), (32, 15))):
        z0, x0, x1 = -24, 21 + i % 2, 28 + i % 2 * 1.9
        arc = 6 + (tall - 6) * np.clip(1 - np.clip((g.Z - z0) / (z1 - z0), 0, 1) ** 2.6, 0, 1)
        feather = (g.X > x0) & (g.X < x1) & (g.Y >= 6) & (g.Z > z0) & (g.Z < z1) & (g.Y < arc) & ~wing
        g.put(feather, ("navy3", "navy2", "navy3", "navy2")[i])
        g.put(feather & (g.Y > arc - 3), ("ice3", "navy4", "ice3", "navy4")[i])
        coat(g, feather & (g.Y < arc - 3), "navy1", ("navy3", "navy2", "navy3", "navy2")[i], "ice3", 10, 7)
        g.put(feather & (np.hypot(g.Z - z1 + 7, g.Y - tall * 0.5) < 1.9), "*gold")
        wing |= feather
    for dx in (-4, 0, 4):
        limb(g, ((23 + dx, 6, 32), (23 + dx, 9, 38), (23 + dx, 5, 42)), 2.2, 1.8, "gold3")
    ball(g, (23, 8, 32), (7, 5, 5), "gold2", 2.6)
    for i, x in enumerate((-10, 0, 10)):
        f = (np.abs(g.X0 - x) < 4.5) & (g.Y < 30 - abs(i - 1) * 5) & (g.Y > 2) & (g.Z < -42)
        g.put(f, ("navy2", "ice2", "navy2")[i])
        g.put(f & (g.Y < 7), "gold3")
    coat(g, (g.Z < -26) & (g.Y > 24) & ~wing & ~tuft, "navy2", "navy3", "ice3", 10, 8)
    for x, y in ((0, 58), (10, 50), (17, 60)):
        g.put((np.hypot(g.X - x, g.Y - y) < 2.2) & (g.Z < -34) & (g.m > 0), "*gold")
    mouth(g, "navy0", "gold3", 16, 30)
    parts = [
        ("Head", (g.Y > 47) & (head | tuft | beak | (g.Z > -40)), (0, 48, -26), "rockZ", 5, 0.5, 0, False),
        ("Wing", wing, (25, 8, -10), "rockZ", 5, 1, 0, True),
    ]
    paint = lambda z, X: [((X * 7 + z * 5) % 23 < 1, "gold4"), (X > 13, "navy3"), chevron(z, X, "gold3", 23)]
    return g, parts, (23, "navy1", paint), "gold"


def mammoth():
    g = grid()
    deck(g, "navy1", "ice1", "ice4")
    fur = "wood2"
    body = ball(g, (0, 34, -32), (29, 40, 14), fur, 2.8)
    limb(g, ((22, 26, -24), (24, 14, -14), (23, 6, -4)), 8, 7.4, fur)
    ball(g, (23, 7, 2), (7, 9, 7), "wood3", 3.4)
    for dx in (-4, 0, 4):
        ball(g, (23 + dx, 3, 9), (1.9, 3, 2), "cream4", 3)
    head = ball(g, (0, 62, -24), (21, 19, 14), "wood3", 3)
    head |= ball(g, (0, 80, -26), (12, 9, 10), "wood2", 2.6)
    ear = ball(g, (24, 60, -25), (6, 17, 6), "wood1", 2.6)
    ear |= ball(g, (24.6, 59, -20), (4.4, 13, 2.6), "pink3", 2.6)
    cut = floor(np.abs(g.X0) + g.Z) % 6
    for m, y in ((body, 12), (head, 50)):
        g.re(m & (g.Y < y + cut) & (g.Z < 0), "wood1")
    coat(g, (body | head) & (g.Z < -26), "wood1", fur, "wood3", 8, 10)
    lock = 73 - 5 * np.abs(((flat(g)[0] + 3) % 6) - 3) / 3 + (flat(g)[0] > 9) * 4
    mark(g, (flat(g)[1] > lock) & (flat(g)[0] < 20), "wood0", -26, deep=3)
    mark(g, (flat(g)[1] > lock + 3) & (flat(g)[0] < 20), "wood1", -26, deep=3)
    g.re((body | head) & (g.Z > -30) & (g.Z < -14) & (g.X > 22) & (g.Y < 44) & (floor(g.Y + g.Z) % 6 < 2), "wood3")
    snow = (g.Y > 84 + 1.5 * np.sin(g.X0)) | (body & ~head & (g.Y > 62))
    g.re(snow & (g.m > 0), "white4")
    for x, y, z, tip, r in ((5, 82, -26, (5, 98, -26), 4.6), (13, 76, -27, (13, 92, -27), 4.4), (20, 58, -38, (20, 80, -38), 5)):
        head |= spike(g, (x, y, z), tip, r, "*cyan") & (y > 70)
    trunk = np.zeros(g.m.shape, bool)
    for way, a, b, n in (
        (((0, 58, -11), (-1, 57, 6), (-12, 51, 9)), 7, 5.8, 9),
        (((-12, 51, 9), (-22, 45, 11), (-23, 31, 13)), 5.8, 4.8, 9),
        (((-23, 31, 13), (-23, 22, 15), (-25, 25, 25)), 4.8, 3.6, 6),
    ):
        trunk |= limb(g, way, a, b, "wood4", n=n, bands=("wood4", "wood4", "wood2"), one=True)
    tusk = limb(g, ((13, 50, -12), (22, 22, 8), (23, 20, 30)), 4.4, 2.6, "cream5", n=16)
    tusk |= limb(g, ((23, 20, 28), (23, 22, 36), (21, 32, 40)), 2.8, 1.4, "cream5")
    g.re(tusk & (g.Z > 4) & (g.Z < 9), "gold3")
    g.re(tusk & (g.Z > 13) & (g.Z < 16), "gold3")
    eye(g, 12, 64, 4.8, "ice3", "wood3", -26, -4)
    mark(g, (np.abs(flat(g)[0] - 12) < 6) & (np.abs(flat(g)[1] - 73) < 1.6), "wood1", -26)
    for z, tall in ((18, 10), (30, 8), (40, 7)):
        ball(g, (24, 4, z), (6, tall - 3, 6), "white4", 2.6)
    for x, z, tall in ((26, 24, 18), (22, 38, 14)):
        spike(g, (x, 4, z), (x, tall + 2, z), 4, "*cyan")
    for x, y, h in ((0, 52, 22), (11, 44, 18), (21, 30, 14), (6, 28, 12)):
        spike(g, (x, y, -43), (x, y + h, -44), 5, "*cyan")
    tail = limb(g, ((0, 28, -45), (0, 20, -46), (2, 12, -45)), 2.2, 2.2, "wood1", one=True)
    tail |= ball(g, (2, 11, -45), (3.6, 5, 2.4), "wood0", one=True)
    mouth(g, "navy0", "ice4", 16, 30)
    parts = [
        ("Head", (head | ear) & (g.Y > 44) & ~trunk & ~tusk, (0, 50, -28), "rockZ", 2.5, 0.5, 0, False),
        ("Trunk", trunk, (0, 58, -10), "rockY", 5, 0.75, 0, False),
        ("Tail", tail, (0, 28, -45), "rockZ", 14, 1, 0, False),
    ]
    paint = lambda z, X: [((z * 2 + X * 5) % 17 < 1, "white5"), ((z + X * 3) % 24 < 2, "ice4"), chevron(z, X, "navy2", 24)]
    return g, parts, (24, "ice3", paint), "cyan"


def scorpion():
    g = grid()
    deck(g, "ink0", "red1", "gold3")
    hide, dark = "red3", "red1"
    ball(g, (0, 24, -30), (26, 26, 15), hide, 2.8)
    g.re((g.Y > 8) & (g.Z < -24) & (floor(g.Y) % 10 < 2) & (g.m > 0), dark)
    for z in (-40, -30, -20):
        limb(g, ((22, 22, z), (30, 30, z - 2), (28, 4, z - 3)), 2.8, 2.2, dark)
    head = ball(g, (0, 48, -22), (20, 14, 12), hide, 3)
    head |= ball(g, (0, 58, -24), (15, 7, 10), dark, 2.6)
    for x, y in ((4, 62), (10, 62)):
        mark(g, oval(g, x, y, 2, 2, 8), "*lime", -30)
    eye(g, 9, 50, 5, "gold4", hide, -20, -4)
    jaw = limb(g, ((8, 41, -12), (8, 38, -9), (3, 37, -9)), 3, 1.8, "gold3")
    mark(g, oval(g, 16, 44, 2.6, 2), "pink3", -22)
    links = [
        ((2, 38, -40), 9), ((6, 48, -40), 8.4), ((10, 58, -40), 7.7), ((14, 68, -40), 7), ((15, 78, -38), 6.3),
        ((12, 87, -34), 5.6), ((5, 92, -28), 5), ((-3, 91, -21), 4.4),
    ]
    tail = np.zeros(g.m.shape, bool)
    for (a, wide), (b, narrow) in zip(links, links[1:]):
        joint = rod(g, a, b, wide * 0.62, narrow * 0.62, one=True)
        tail |= g.put(joint, "gold3")
    for at, wide in links:
        tail |= ball(g, at, (wide, 4.4, min(wide, 5.8)), hide, 3, one=True)
        g.re(tail & (g.Y > at[1] + 1.6) & (g.Y < at[1] + 4.4) & (np.abs(g.X0 - at[0]) < wide) & (g.Z < at[2]), "red4")
    tail |= ball(g, (-9, 87, -15), (4.4, 4.6, 4.4), dark, 2.4, one=True)
    tail |= limb(g, ((-10, 85, -13), (-17, 80, -8), (-13, 69, -3)), 2.6, 1.1, "*lime", one=True)
    limb(g, ((22, 24, -20), (26, 18, -8), (24, 10, 6)), 6, 5, dark)
    ball(g, (24, 10, 8), (5.6, 6, 5), "gold3", 2.6)
    claw = ball(g, (23.5, 13, 17), (6.4, 8.6, 9), hide, 2.6)
    for way, r, c in ((((27, 13, 18), (32, 13, 32), (24, 12, 45)), 3.6, hide), (((20, 13, 18), (15, 13, 27), (20, 12, 37)), 3, dark)):
        for y in (-4, 0, 4):
            up = ((way[0][0], 13 + y, way[0][2]), (way[1][0], 13 + y, way[1][2]), (way[2][0], 12 + y / 4, way[2][2]))
            claw |= limb(g, up, r, 1.4, c) & (g.X > 16.5)
    g.re(claw & (g.Z > 40), "gold4")
    g.cut((g.X <= 16.5) & (g.Y > 6) & (g.Z > 12))
    g.re(claw & (np.hypot(g.Z - 16, g.X - 23.5) < 3) & (g.Y > 18), "*lime")
    coat(g, (g.Z < -34) & (g.Y > 8) & ~tail, dark, hide, "red4", 12, 8)
    mouth(g, "ink0", "gold3", 16, 30)
    parts = [
        ("Tail", tail & (g.Y > 63), (12, 63, -40), "rockX", 5, 0.75, 0, False),
        ("Head", (head | jaw) & (g.Y > 33) & (g.Z > -36), (0, 42, -26), "rockZ", 3, 0.5, 0, False),
        ("Claw", claw & (g.Z > 12), (24, 10, 12), "rockY", 6, 1, 0, True),
    ]
    paint = lambda z, X: [(np.abs(X - 14) < 1, "*lime"), ((z // 4 + X // 4) % 5 == 0, "ink2"), chevron(z, X, "*lime", 20, 3, 11), ]
    return g, parts, (20, "ink1", paint), "lime"


def stag():
    g = grid()
    deck(g, "navy1", "ice2", "white4")
    hair = "ice3"
    ball(g, (0, 26, -32), (26, 28, 13), hair, 2.8)
    ball(g, (0, 38, -20), (18, 14, 8), "white5", 2.4)
    for x, y in ((0, 30), (8, 32), (15, 28)):
        spike(g, (x, y + 8, -18), (x, y - 4, -12), 5, "white5")
    coat(g, (g.Z < -30) & (g.Y > 6), "ice2", "ice3", "ice4", 8, 8)
    for x, y, z, r in ((14, 48, -40, 2.5), (8, 40, -44, 2.6), (20, 34, -42, 2.6), (12, 26, -44, 2.4)):
        g.put((np.hypot(g.X - x, g.Y - y) < r) & (g.Z < -34) & (g.m > 0), "white5")
    flank = limb(g, ((-20, 24, -26), (-26, 16, -10), (-23, 11, 8)), 10, 8.6, hair, one=True)
    flank |= ball(g, (-22, 11, 19), (8, 15, 15), hair, 2.2, one=True)
    coat(g, flank, "ice2", "ice3", "ice4", 8, 8)
    for z, y in ((-8, 22), (2, 15), (12, 19), (20, 22), (18, 10), (27, 14)):
        g.re(flank & (np.hypot(g.Z - z, g.Y - y) < 2.4), "white5")
    limb(g, ((-22, 7, 22), (-26, 5, 36), (-22, 5, 38)), 5.4, 4, "white4", one=True)
    limb(g, ((-22, 5, 38), (-20, 4, 34), (-20, 4, 26)), 3.6, 3, "white4", one=True)
    ball(g, (-22, 5, 40), (5, 4.4, 4), "navy2", 3, one=True)
    spike(g, (-24, 17, 29), (-25, 27, 37), 5.4, "white5", one=True)
    limb(g, ((22, 24, -24), (25, 18, -8), (24, 10, 6)), 7.4, 5, hair, one=True)
    for y, end in ((11, 24), (4, 32)):
        limb(g, ((23, y, 4), (23, y, end / 2), (23, y, end)), 4, 3.4, "white4", one=True, low=2)
        ball(g, (23, y, end + 3), (4.4, 4, 4.4), "navy2", 3.4, low=2, one=True)
        g.put((np.abs(g.Z - end + 4) < 1.6) & (np.hypot(g.X0 - 23, g.Y - y) < 4.8) & (g.Y > 2), "*cyan")
    limb(g, ((0, 36, -28), (0, 48, -26), (0, 56, -22)), 11, 9, hair)
    head = ball(g, (0, 60, -20), (14, 13, 11), hair, 2.8)
    head |= ball(g, (0, 53, -6), (6.4, 6.4, 9), "white5", 2.8)
    head |= ball(g, (0, 56, 2), (3.6, 3, 2.6), "navy1", 2.8)
    ear = limb(g, ((11, 62, -22), (19, 64, -22), (26, 60, -22)), 3.8, 1.8, hair)
    ear |= limb(g, ((13, 62, -20), (18, 63, -20), (22, 61, -20)), 1.8, 1.2, "pink4")
    horn = limb(g, ((7, 68, -24), (24, 74, -28), (25, 96, -28)), 3.2, 2, "white5", n=14)
    tips = np.zeros(g.m.shape, bool)
    for a, b in (((16, 74, -26), (11, 88, -24)), ((22, 80, -28), (15, 96, -28)), ((23, 78, -28), (29, 86, -26)), ((25, 88, -28), (29, 97, -27)), ((12, 70, -24), (10, 78, -16))):
        c = tuple((a[i] + b[i]) / 2 for i in range(3))
        horn |= limb(g, (a, c, b), 2.2, 1.4, "white5", n=5)
        tips |= ball(g, b, (2.6, 3.6, 2.6), "*cyan", 2)
    tips |= ball(g, (25, 97, -28), (2.4, 3, 2.4), "*cyan", 2)
    diamond = np.abs(flat(g)[0]) + np.abs(flat(g)[1] - 66) * 0.7 < 3.4
    mark(g, diamond, "*cyan", -30)
    eye(g, 8, 62, 4.4, "navy2", hair, -20, -6, lash="navy1", rim="ice1")
    tail = spike(g, (0, 34, -42), (0, 52, -45), 7, "white5")
    wisp = ball(g, (23, 28, 26), (3, 4, 3), "*cyan", 1.5, one=True)
    wisp |= ball(g, (-23, 38, 20), (3, 4, 3), "*cyan", 1.5, one=True)
    mouth(g, "navy0", "white4", 16, 28)
    parts = [
        ("Head", (head | ear | horn | tips) & (g.Y > 44), (0, 52, -24), "rockZ", 3, 0.5, 0, False),
        ("Tail", tail, (0, 36, -42), "rockZ", 14, 1.5, 0, False),
        ("Wisp", wisp, (23, 28, 26), "bob", 0.6, 0.5, 0, True),
    ]
    paint = lambda z, X: [((X + z // 3) % 9 < 1, "ice3"), (np.abs(X - 14) < 1, "*cyan"), chevron(z, X, "white5", 24), chevron(z, X, "*cyan", 24, 1, 11, 21)]
    return g, parts, (24, "navy2", paint), "cyan"


def horned():
    g = grid()
    deck(g, "ink0", "ink1", "clay2")
    hide = "stone1"
    ball(g, (0, 28, -32), (29, 32, 14), hide, 2.8)
    rng = np.random.default_rng(8)
    for z, r, tall in ((-20, 10, 34), (-10, 9, 26), (-1, 8, 19), (8, 8, 15), (17, 8, 18), (26, 7, 12), (35, 8, 15)):
        x = 24 + rng.integers(-1, 2)
        rock = (np.maximum(np.abs(g.X - x) / 7, np.abs(g.Z - z) / r) + np.maximum(0, g.Y - tall * 0.55) / tall < 1) & (g.Y < tall) & (g.X > 17)
        g.put(rock, ("stone1", "ink2")[int(rng.integers(2))])
        g.re(rock & (g.Y > tall - 3), "stone2")
        g.put((np.hypot(g.X - x, g.Z - z) < 2.6) & (g.Y >= tall - 2) & (g.Y < tall + (2 if tall < 18 else 0)), "*lava")
    for dx in (-4, 0, 4):
        limb(g, ((22 + dx, 34, -16), (22 + dx, 37, -8), (22 + dx, 29, -4)), 2.6, 2, "clay3")
        spike(g, (22 + dx, 30, -4), (22 + dx, 23, -2), 2.2, "cream4")
    ball(g, (22, 35, -18), (7.4, 5, 6), "clay2", 2.6)
    q = np.hypot(g.X0, (g.Y - 50) * 0.86)
    frill = (q < 28.5) & (g.Y > 42) & (np.abs(g.Z + 30) < 4)
    g.put(frill, "red2")
    g.put(frill & (q < 23), "red3")
    g.put(frill & (q < 23) & (turn(g, 0, 50) * 22 % 1 < 0.22) & (q > 10), "*lava")
    crest = frill.copy()
    for a in (0, 26, 52):
        s, c = math.sin(math.radians(a)), math.cos(math.radians(a))
        x, y = 25 * s, 50 + 29 * c
        crest |= spike(g, (x, y, -30), (min(29, x + 9 * s), y + 9 * c, -30), 5, "*lava" if a % 52 == 0 else "gold4")
    head = ball(g, (0, 55, -18), (18, 14, 12), "clay2", 2.8)
    head |= ball(g, (0, 53, -7), (11, 7, 7), "clay3", 2.8)
    g.re(head & (g.Y > 64), "clay1")
    for x, y in ((14, 64), (17, 60), (4, 66)):
        mark(g, oval(g, x, y, 1.6), "clay4", -20)
    beak = spike(g, (0, 56, -4), (0, 45, -1.5), 7.4, "cream2") & (g.Z > -8)
    beak |= g.re(beak & (g.Y > 50), "cream3")
    horn = limb(g, ((11, 67, -18), (16, 78, -12), (14, 92, 2)), 4.4, 1.4, "gold4", n=12, bands=("gold4", "gold4", "gold2"))
    horn |= spike(g, (0, 56, -3), (0, 65, 0), 4.4, "gold4")
    head |= beak
    mark(g, oval(g, 6, 55, 1.3), "clay0", -14)
    mark(g, oval(g, 15, 50, 2.4, 1.8), "red4", -20)
    eye(g, 10, 60, 4.8, "*gold", "clay3", -16, -4, glow=True)
    crack = lambda a, b, s: np.abs(np.sin(a * 0.33 + s) * 5 + np.sin(a * 0.8) * 2 - b)
    shell = (g.m > 0) & (g.m < 2000)
    body = shell & ~frill & ~head & ~horn & (g.Y > 6)
    g.re(body & (g.Z < -36) & (crack(g.Y, g.X - 14, 1) < 1.2), "*lava")
    g.re(body & (g.X > 25) & (crack(g.Z, g.Y - 14, 0.5) < 1.1), "*lava")
    g.re(body & (g.Z > -8) & (g.Y > 12) & (crack(g.Z, g.X - 23, 2) < 1.1), "*lava")
    coat(g, (g.Z < -34) & (g.Y > 6) & ~frill, "ink2", "stone1", "stone2", 10, 8)
    g.re(body & (g.Z < -36) & (crack(g.Y, g.X - 14, 1) < 1.2), "*lava")
    tail = limb(g, ((0, 20, -43), (10, 14, -45), (20, 24, -43)), 5, 3, hide, one=True)
    tail |= spike(g, (20, 24, -43), (25, 36, -43), 4, "*lava", one=True)
    for y in (28, 40, 52):
        spike(g, (0, y, -40), (0, y + 9, -46), 5, "gold3")
    mouth(g, "*lava", "red1", 16, 29)
    parts = [
        ("Head", (head | horn) & (g.Y > 38) & (g.Z > -26), (0, 52, -26), "rockX", 4, 0.5, 0, False),
        ("Crest", crest & (g.Y > 42), (0, 46, -30), "rockZ", 2.5, 0.5, 0.25, False),
        ("Tail", tail, (0, 20, -43), "rockZ", 8, 1, 0, False),
    ]
    flow = lambda z, X: np.abs(np.sin((z + X) * math.tau / 24) * 3 + 8 - X) < 1.2
    paint = lambda z, X: [(flow(z, X), "*lava"), (X > 14, "red2"), chevron(z, X, "*gold", 24)]
    return g, parts, (24, "ink1", paint), "lava"


def pack():
    g = grid()
    deck(g, "ink0", "plum1", "plum3")
    fur, pale = "plum2", "plum4"
    ball(g, (0, 30, -33), (28, 34, 13), fur, 2.8)
    limb(g, ((22, 26, -24), (26, 18, -10), (23, 10, 8)), 8, 6.4, fur)
    limb(g, ((23, 10, 6), (23, 8, 18), (23, 7, 28)), 6.4, 5.6, fur)
    paw(g, 23, 31, 7, "ink2", line="ink0")
    for dx in (-4.6, 0, 4.6):
        spike(g, (23 + dx, 4, 36), (23 + dx, 2, 44), 2.6, "*violet")
    for z in (-8, 2, 12):
        spike(g, (27, 14 - z * 0.25, z), (30, 23 - z * 0.25, z - 6), 3.6, pale)

    def wolf(x, y, z, s, one):
        m = limb(g, ((x * 0.7, y - 24, -32), (x, y - 14, -30), (x, y - 4, z - 2)), 11 * s, 10 * s, fur, one=one)
        ring = ball(g, (x, y - 14 * s, z - 3), (12.5 * s, 2.6, 11 * s), "ink1", 3, one=one)
        gem = ball(g, (x, y - 14 * s, z + 8 * s), (2.6, 2.6, 2.4), "*violet", 2.2, one=one)
        h = ball(g, (x, y, z), (13 * s, 11 * s, 10 * s), "plum3", 2.8, one=one)
        for side in (-1, 1) if x else (1,):
            for up, out in ((-1, 17), (-7, 15)):
                h |= spike(g, (x + side * 8 * s, y + up * s, z + 1), (x + side * out * s, y + (up - 6) * s, z - 1), 5 * s, "plum5")
        h |= ball(g, (x, y - 5 * s, z + 6 * s), (10.6 * s, 6 * s, 6 * s), "plum5", 2.8, one=one)
        h |= ball(g, (x, y - 5 * s, z + 16 * s), (6 * s, 4.8 * s, 13 * s), "plum5", 3, one=one)
        h |= ball(g, (x, y - 1.6 * s, z + 15 * s), (3.4 * s, 2.6 * s, 12 * s), "plum3", 3, one=one)
        h |= ball(g, (x, y - 2 * s, z + 28.6 * s), (3.6 * s, 2.8 * s, 2.4), "ink0", 2.8, one=one)
        X = np.abs((g.X0 if one else g.X) - x)
        for i in (-1, 1) if x else (1,):
            h |= spike(g, (x + i * 8 * s, y + 6 * s, z - 3), (x + i * 11 * s, y + 24 * s, z - 5), 6 * s, "plum3", "ink1")
            h |= spike(g, (x + i * 8 * s, y + 7 * s, z), (x + i * 10 * s, y + 18 * s, z - 1), 3 * s, "pink2")
        h |= ball(g, (x, y + 8 * s, z + 5 * s), (2.4, 4, 3.4), "*violet", 2)
        return h | gem | ring | (m & (g.Y > y - 14 * s))

    side = wolf(18, 50, -20, 0.84, False)
    side &= g.X > 6
    middle = wolf(0, 74, -26, 1.05, False)
    eye(g, 7.4, 78, 4.6, "*gold", "plum3", -26, -12, glow=True, lash="white4", brow="ink0")
    for x in (12, 24):
        eye(g, x, 54, 3.6, "*gold", "plum3", -20, -8, glow=True, lash="white4", brow="ink0")
    coat(g, (g.Z < -30) & (g.Y > 6) & (g.Y < 60), "plum1", fur, "plum3", 8, 8)
    mane = np.zeros(g.m.shape, bool)
    for y, z in ((30, -44), (42, -44), (54, -43), (66, -41)):
        mane |= spike(g, (0, y, z), (0, y + 12, z - 4), 6, "*violet")
    tail = limb(g, ((14, 14, -43), (26, 20, -44), (24, 40, -43)), 4, 5, fur)
    tail |= spike(g, (24, 38, -43), (22, 58, -43), 6, "*violet")
    mouth(g, "ink0", "plum3", 16, 29, "*violet")
    parts = [
        ("Head", middle & (g.Y > 58) & ~mane, (0, 60, -30), "rockZ", 5, 0.5, 0, False),
        ("Side", side & (g.Y > 38) & (g.Z > -34) & ~tail, (18, 40, -26), "rockX", 5, 0.5, 0.2, True),
        ("Tail", tail & (g.Y > 24), (25, 24, -43), "rockZ", 9, 1, 0, True),
    ]
    paint = lambda z, X: [((z * 3 + X * 5) % 24 < 1, "plum3"), (np.abs(X - 14) < 1, "*violet"), chevron(z, X, "*violet", 24, 4), chevron(z, X, "white5", 24, 1, 11, 23)]
    return g, parts, (24, "ink1", paint), "violet"


def back(x):
    """How far back a wing is at `x`: it leaves the shoulder and bends away from the runner."""
    return -35 - 8 * (np.clip(x - 8, 0, 22) / 22) ** 1.4


def fan(g, root, wrist, tips):
    """The skin of a wing: it hangs from `wrist` to each of its `tips` and is hollowed between one and the next."""
    X, Y = g.X[:, :, 0], g.Y[:, :, 0]
    outline = [root, wrist, tips[0]]
    for a, b in zip(tips, (*tips[1:], root)):
        middle = [(p + q) / 2 + 0.5 * (w - (p + q) / 2) for p, q, w in zip(a, b, wrist if b != root else (14, 60))]
        for t in np.linspace(0, 1, 9)[1:]:
            outline.append(tuple(p * (1 - t) ** 2 + m * 2 * t * (1 - t) + q * t * t for p, m, q in zip(a, middle, b)))
    inside = np.zeros(X.shape, bool)
    for (x0, y0), (x1, y1) in zip(outline, outline[1:] + outline[:1]):
        if y0 != y1:
            inside ^= ((y0 > Y) != (y1 > Y)) & (X < (x1 - x0) * (Y - y0) / (y1 - y0) + x0)
    return inside[:, :, None] & (np.abs(g.Z - back(g.X)) < 2.1)


def dragon():
    g = grid()
    deck(g, "gold1", "white4", "gold3")
    scale = "white4"
    body = ball(g, (0, 30, -32), (26, 34, 14), scale, 2.8)
    coil = limb(g, ((26, 22, -30), (23, 16, -12), (23, 9, 10)), 11, 7.6, scale, one=True)
    coil |= limb(g, ((23, 9, 8), (24, 7, 26), (23, 9, 36)), 7.6, 5, scale, one=True)
    coil |= limb(g, ((23, 9, 35), (25, 16, 43), (24, 28, 37)), 5, 3, scale, one=True)
    coil &= g.X0 > 16
    g.cut((g.X0 <= 16) & (g.X0 > 0) & (g.Y >= 6) & (g.Z > -14))
    coat(g, coil, "ice2", scale, "white5", 8, 6)
    g.re(coil & (floor(g.Z) % 10 < 2) & (g.Y > 8), "gold3")
    for z, y in ((-14, 29), (-4, 23), (6, 19), (16, 17), (26, 15)):
        spike(g, (24, y - 4, z), (25, y + 6, z - 3), 4, "gold3", "*cyan", one=True)
    tuft = np.zeros(g.m.shape, bool)
    for tip, c in (((24, 40, 33), "*pink"), ((28, 36, 39), "*violet"), ((20, 36, 30), "*gold")):
        tuft |= spike(g, (24, 27, 37), tip, 5, c, one=True)
    limb(g, ((-22, 26, -24), (-26, 18, -10), (-23, 10, 8)), 8, 6.6, scale, one=True)
    arm = limb(g, ((-23, 10, 6), (-23, 9, 14), (-23, 9, 22)), 6.6, 6, scale, one=True)
    g.re(arm & (floor(g.Z) % 8 < 2) & (g.Y > 9), "gold3")
    ball(g, (-23, 5, 34), (7, 5.4, 7), "gold2", 3, one=True)
    for dx in (-4.6, 0, 4.6):
        limb(g, ((-23 + dx, 13, 22), (-23 + dx, 16, 30), (-23 + dx, 9, 36)), 2.6, 2, scale, one=True)
        spike(g, (-23 + dx, 10, 36), (-23 + dx, 4, 41), 2.4, "gold4", one=True)
    neck = limb(g, ((0, 36, -30), (0, 50, -32), (0, 62, -26)), 15, 11, scale)
    coat(g, (body | neck) & (g.Y > 6), "ice2", scale, "white5", 8, 6)
    chest = (g.X < 9) & (g.Z > -27) & (g.Y > 28) & (g.Y < 60) & (g.m > 0)
    g.re(chest, "gold2")
    g.re(chest & (floor(g.Y) % 6 < 2), "plum1")
    head = ball(g, (0, 68, -20), (15, 12, 12), scale, 2.8)
    head |= ball(g, (0, 63, -5), (8.6, 7, 10), scale, 3)
    head |= ball(g, (0, 58, -5), (9.4, 2.6, 10), "gold2", 3)
    mark(g, oval(g, 4, 66, 1.3), "ink1", -4)
    head |= limb(g, ((6, 78, -9), (12, 79, -10), (17, 76, -14)), 2.4, 1.6, "gold4")
    horn = limb(g, ((9, 77, -24), (13, 88, -30), (9, 95, -24)), 4.4, 1.6, "plum1", n=12, bands=("plum1",) * 9 + ("gold3",) * 3)
    horn |= limb(g, ((13, 70, -25), (18, 72, -28), (19, 77, -30)), 2.8, 1.4, "plum1", n=8)
    horn |= spike(g, (0, 76, -22), (0, 92, -26), 4.4, "*pink")
    cheek = spike(g, (14, 62, -20), (22, 58, -24), 4, "gold4")
    eye(g, 9, 71, 5.2, "ice2", scale, -18, -6, rim="ice4", lash="plum0", brow="plum0")
    gem = np.abs(g.X) / 5 + np.abs(g.Y - 44) / 7 < 1
    g.put(gem & (g.Z > -26) & (g.Z < -14) & (g.m > 0), "*cyan")
    X, Y = g.X, g.Y
    shoulder, wrist = (8, 42), (12, 80)
    tips = ((19, 99), (29.6, 95), (29.6, 77), (28, 58))
    wing = fan(g, shoulder, wrist, tips) & ~(body | neck)
    reach = np.hypot(X - 8, Y - 50)
    for far, c in ((0, "*gold"), (23, "*pink"), (37, "*violet")):
        g.put(wing & (reach > far), c)
    for a, b in ((shoulder, wrist), *((wrist, tip) for tip in tips)):
        bone = rod(g, (*a, back(a[0]) + 1), (*b, back(b[0]) + 1), 2, 1.3) & ~(body | neck)
        wing |= g.put(bone, "white5")
    for y, z in ((28, -45), (40, -46), (52, -44), (64, -38)):
        spike(g, (0, y - 5, z + 4), (0, y + 9, z), 6, "gold3", "*cyan")
    orb = ball(g, (-23, 27, 30), (5.4, 8, 5.4), "*cyan", 1.3, one=True)
    orb |= ball(g, (-23, 27, 30), (6.4, 1.6, 6.4), "gold4", 2, one=True)
    mouth(g, "plum0", "gold3", 16, 29, "*cyan")
    parts = [
        ("Head", (head | horn | cheek) & (Y > 50) & ~wing, (0, 60, -26), "rockZ", 4, 0.5, 0, False),
        ("Wing", wing & (X > 7) & (g.Z < -32) & ((g.Y > 62) | (X > 20)), (10, 42, -36), "rockY", 10, 0.75, 0, True),
        ("Tail", tuft & (Y > 24), (24, 26, 37), "rockZ", 12, 1, 0, False),
        ("Orb", orb, (-23, 27, 30), "spinY", 90, 1, 0, False),
    ]
    bands = lambda z, X: ((z - X) % 32) // 8
    paint = lambda z, X: [(X < 32, "plum1"), ((z * 5 + X * 7) % 32 < 1, "white5"), ((X > 13), "gold3")] + [
        ((bands(z, X) == i) & ((z - X) % 8 < 3) & (X < 11), c) for i, c in enumerate(("*cyan", "*violet", "*pink", "*gold"))
    ]
    return g, parts, (32, "plum1", paint), "gold"


LEVELS = [
    ("Pup", pup), ("Tortoise", tortoise), ("Gator", gator), ("Ram", ram), ("Owl", owl), ("Mammoth", mammoth),
    ("Scorpion", scorpion), ("Stag", stag), ("Horned", horned), ("Pack", pack), ("Dragon", dragon),
]
