"""What our treadmills share: their colours, the room they have and the forms of a sleeping beast.

It paints on the cell grid of the FOLK kit (`vg.VG`), which is not in the repository: `build.py` finds it.
Several forms derive from those of the kit (`oval`, `eye`, `paw`, `limb`, `ball`, `mark`); its author lets us publish them.
A cell is 0.15 studs and the shape is made of blocks of two cells. x is mirrored about 0, y is up and the
face of the beast looks to +z, where the runner comes from; its back looks to -z.
"""

import math

import numpy as np
from vg import VG

CELL = 0.15
HALF, TALL, LONG = 30, 100, 46  # 9 studs wide, up to 15 tall and 13.8 long
BELT_HALF, BELT_TOP, BELT_FAR, BELT_NEAR = 16, 6, -16, 42

# Every colour goes from dark to light; a design names one as its ramp and a step from 0 to 5.
RAMPS = {
    "white": ("#9aa4b4", "#e6ebf2", "#ffffff"),
    "wood": ("#4a2c18", "#8a5a34", "#d6a86c"),
    "honey": ("#8a5220", "#d99a4a", "#ffe0a0"),
    "cream": ("#b89c78", "#f4e2c0", "#fffaf0"),
    "ink": ("#0c0c14", "#2a2a38", "#5c5c74"),
    "stone": ("#3c404c", "#7c8494", "#c8d0dc"),
    "moss": ("#1e4a1c", "#4c9434", "#b0e060"),
    "leaf": ("#0e4434", "#1f8f62", "#84e0a0"),
    "sand": ("#8a5a34", "#dca868", "#ffe4b0"),
    "clay": ("#5e2414", "#b85430", "#f4a070"),
    "ice": ("#2c5c94", "#78bcec", "#e0f6ff"),
    "navy": ("#10183c", "#2c4488", "#7c9ce0"),
    "plum": ("#24103c", "#5c34a0", "#b088ec"),
    "red": ("#5c0c14", "#cc2c30", "#ff8c78"),
    "gold": ("#8a4a08", "#eca820", "#fff0a0"),
    "pink": ("#8c2858", "#ec78a8", "#ffd0e0"),
}
GLOWS = {
    "warm": "#ffd070", "lime": "#a0ff40", "cyan": "#40e8ff", "lava": "#ff5a18", "violet": "#b060ff",
    "gold": "#ffc830", "white": "#fff8e8", "pink": "#ff70c8",
}


def grid():
    g = VG(HALF, TALL, -LONG, LONG, list(RAMPS), list(GLOWS))
    g.tags, g.eyes = {}, []
    return g


def floor(a):
    return np.floor(a).astype(int)


def box(g, x0, x1, y0, y1, z0, z1, c):
    return g.put(g.box(x0, x1, y0, y1, z0, z1), c)


def ball(g, at, r, c, p=2.5, low=0, one=False):
    """A rounded form around `at`; the greater `p`, the squarer. `one` leaves it on one side only."""
    ways = (g.X0 if one else g.X, g.Y, g.Z)
    far = sum(np.abs((way - middle) / reach) ** p for way, middle, reach in zip(ways, at, r))
    inside = (far <= 1) & (g.Y >= low)
    return g.put(inside, c) if c else inside


def rod(g, a, b, ra, rb, one=False):
    """Everything closer to the line from `a` to `b` than a width that goes from `ra` to `rb`."""
    a, along = np.asarray(a, float), np.subtract(b, a)
    here = np.stack((g.X0 if one else g.X, g.Y, g.Z), -1) - a
    share = np.clip(here @ along / max(1e-6, along @ along), 0, 1)
    away = np.linalg.norm(here - share[..., None] * along, axis=-1)
    return away <= ra + (rb - ra) * share


def limb(g, points, r0, r1, c, n=10, low=0, one=False, bands=None):
    """A limb that leaves the first point, bends towards the second and ends in the third, from `r0` to `r1`
    wide; `bands` are the colours it takes in turns."""
    start, bend, end = (np.array(p, float) for p in points)
    steps = np.linspace(0, 1, n + 1)
    joints = [start * (1 - t) ** 2 + bend * 2 * t * (1 - t) + end * t * t for t in steps]
    widths = r0 + (r1 - r0) * steps
    whole = np.zeros(g.m.shape, bool)
    for i in range(n):
        piece = rod(g, joints[i], joints[i + 1], widths[i], widths[i + 1], one) & (g.Y >= low)
        whole |= g.put(piece, bands[i % len(bands)] if bands else c)
    return whole


def flat(g):
    """x and y of the grid seen from the front."""
    return g.X[:, :, 0], g.Y[:, :, 0]


def oval(g, x, y, rx, ry=None, p=2.0):
    X, Y = flat(g)
    return np.abs((X - x) / rx) ** p + np.abs((Y - y) / (ry or rx)) ** p <= 1


def _front(g, z0, z1):
    solid = (g.m > 0) & (g.Z > z0) & (g.Z < z1)
    n = solid.shape[2]
    return np.where(solid.any(2), n - 1 - np.argmax(solid[:, :, ::-1], 2), -1)


def mark(g, m, c, z0=-99, z1=99, deep=2):
    """Paint the outline `m`, seen from the front, on whatever is foremost there."""
    front, k = _front(g, z0, z1), np.arange(g.m.shape[2])[None, None]
    on = (m & (front >= 0))[:, :, None] & (k <= front[:, :, None]) & (k > front[:, :, None] - deep)
    return g.put(on, c)


def eye(g, x, y, r, iris, skin, z0=-99, z1=99, glow=False, lash="ink0", rim="ink0", sleepy=0.6, brow=None):
    """An open eye on a plate one block thick, flat on the face, and the lid that shuts it.

    `build.py` makes a part of the lid. `sleepy` is how high the upper lid stays, from the middle of the eye
    (0) to its top (1): they have just woken up. The plate stands where most of the face under it reaches."""
    x, y = 2 * round(x / 2), 2 * round(y / 2)
    X, Y = flat(g)
    face, layer = _front(g, z0, z1), np.arange(g.m.shape[2])
    outline = oval(g, x, y, r + 1, r + 1, 2.6) & (face >= 0)
    plate = int(np.percentile(face[outline], 60)) // 2 * 2 + 1
    column = lambda shape, near, far: shape[:, :, None] & (layer > near) & (layer <= far)
    g.cut(column(outline, plate, plate + 13) & (g.Z < z1))
    hollow = layer > (np.minimum(face, plate) - 4)[:, :, None]
    g.put(column(outline, -1, plate - 2) & hollow, skin)

    ball_ = oval(g, x, y, r, r, 2.6)
    if glow:
        inside = [((np.abs(X - x + 0.5) < 1.2) & (np.abs(Y - y) < r * 0.72), "ink0")]
    else:
        inside = [(oval(g, x - 0.6, y - 0.4, r * 0.78, r * 0.8), iris), (oval(g, x - 0.6, y - 0.4, r * 0.5, r * 0.56), "ink0"),
                  (np.maximum(np.abs(X - x - r * 0.3), np.abs(Y - y - r * 0.36)) < 1.1, "white5")]
    for shape, color in [(outline, rim), (ball_, iris if glow else "white5"), *inside]:
        g.put(column(shape & outline, plate - 2, plate) & hollow, color)

    # Lower at its ends, and most at the outer one: straight, it looks cross.
    edge = y + r * (sleepy - 0.35 * ((X - x) / r) ** 2 - 0.22 * (X - x) / r)
    g.put(column(outline & (Y > edge), plate - 2, plate) & hollow, skin)
    g.put(column(outline & (np.abs(Y - edge) < 0.9), plate - 2, plate) & hollow, brow or lash)

    across = (X - x) / r
    curve = y - r * 0.55 + across**2 * r * 0.55
    lashes = (np.abs(Y - curve) < 1.1) & (np.abs(across) < 1)
    lid = column(outline, plate, plate + 2)
    g.eyes.append((lid, skin, lid & lashes[:, :, None], lash))


def paw(g, x, z, r, c, claw="cream5", line=None):
    """A paw of three toes that rests on the ground and points to +z."""
    pad = ball(g, (x, r * 0.55, z), (r, r * 0.95, r * 1.15), c, 3)
    tip, wide = z + r * 1.15, r * 0.66
    for toe in (-1, 0, 1):
        nail = np.abs(g.X - x - toe * wide) < 1.1
        g.put(nail & (g.Y < 3) & (g.Z >= z + r * 0.9) & (g.Z < tip + 3), claw)
    if line:
        between = np.abs(np.abs(g.X - x) - wide / 2) < 0.8
        g.re(pad & between & (g.Z > z + r * 0.3) & (g.Y > 2), line)


def spike(g, at, tip, r, c, end=None, one=False):
    """A cone from `at` to `tip`; its last third takes the colour `end`."""
    a, d = np.array(at, float), np.array(tip, float) - np.array(at, float)
    x = g.X0 if one else g.X
    s = ((x - a[0]) * d[0] + (g.Y - a[1]) * d[1] + (g.Z - a[2]) * d[2]) / (d @ d)
    q = (x - a[0] - s * d[0]) ** 2 + (g.Y - a[1] - s * d[1]) ** 2 + (g.Z - a[2] - s * d[2]) ** 2
    m = (s >= 0) & (s <= 1) & (np.sqrt(q) <= np.maximum(r * (1 - s), 1.35))
    g.put(m, c)
    if end:
        g.put(m & (s > 0.62), end)
    return m


def deck(g, base, side, trim, half=30, far=-44):
    """The low bed of the belt: a step to get on, two flanks and the frame the belt runs in."""
    box(g, 0, half, 0, 2, far, 46, base)
    box(g, 0, half - 1, 2, 4, far, 44, side)
    box(g, 16, 20, 4, 6, -18, 44, trim)
    box(g, 0, 20, 4, 6, 42, 44, trim)


def mouth(g, dark, rim, half=16, top=30, ring=None):
    """The hollow under the chest where the belt goes in. Call it after the body: it cuts."""
    arch = lambda w, h: (g.X / w) ** 3 + np.maximum((g.Y - 10) / (h - 10), 0) ** 3 <= 1
    hole, near = arch(half, top), arch(half + 3, top + 3)
    g.cut(hole & (g.Y >= 6) & (g.Z > -26))
    g.put(hole & (g.Y >= 4) & (g.Z >= -30) & (g.Z < -26), dark)
    edge = near & ~hole & (g.Y >= 6) & (g.m > 0) & (g.Z > -26) & (g.Z < -12)
    g.re(edge, rim)
    if ring:
        g.re(edge & (floor(g.Y + g.X) % 6 < 2), ring)


def coat(g, m, dark, plain, light, wide=8, tall=6):
    """Rows of scales, feathers or locks painted on whatever of `m` is in sight."""
    g.scales(m & (g.m > 0) & (g.m < 2000), wide, tall, dark, plain, light)


def spots(g, m, places, c):
    for x, y, z, r in places:
        g.re(m & ((g.X - x) ** 2 + (g.Y - y) ** 2 + (g.Z - z) ** 2 < r * r), c)


def turn(g, x, y):
    """The angle round (x, y) seen from the front, from 0 at the top to 1 after a whole turn."""
    return (np.arctan2(g.X0 - x, g.Y - y) / math.tau) % 1
