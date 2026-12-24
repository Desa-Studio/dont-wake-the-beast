"""The eleven treadmills, from level 0 to 10: a whole beast asleep each. What each one is, in disenos.md.

A design returns its grid and what it is made of: `parts` are (name, mask, pivot in cells, motion, amp,
speed, phase, mirrored) and `belt` is (length of the pattern in cells, base colour, painter).
"""

from shape import *


def chevron(z, X, color, long, wide=3, reach=11, at=0):
    """An arrow that points to where the runner goes."""
    return (((z - X + at) % long) < wide) & (X < reach), color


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


LEVELS = [("Pup", pup)]
