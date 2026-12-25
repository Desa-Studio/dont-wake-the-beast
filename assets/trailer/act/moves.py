"""How everybody moves in the trailer, in numbers: no Blender here, so that it can be checked at once (check.py) and shot from as many
cameras as wanted (play.py takes it to Blender). Time goes in beats of the music, from the start of each take. Axes of the game: x right, y up,
the front at -z. A positive x swings a limb to the front and tips the head back. L is their own left, at -x.
The joints and the numbers of the step on tiptoe come from inv-herramientas (tanda1/inv/make/hero.py and act.py)."""

import math
from dataclasses import dataclass, field

import numpy as np

BPM, FPS = 132, 24
BEAT = 60 / BPM
GROUND = 0.16  # the top of the studs
JOINTS = ("Hips", "Chest", "Head", *(f"{part}{s}" for s in "LR" for part in ("Arm", "Elbow", "Hand", "Leg", "Knee", "Foot")))
RIG = {  # what each piece hangs from, where its joint is in that piece, and where in its own; the left mirrors the right
    "Chest": ("Hips", (0, 0.2, 0), (0, -0.8, 0)), "Head": ("Chest", (0, 0.8, 0), (0, -0.5, 0)),
    "Arm": ("Chest", (1, 0.563, 0), (-0.5, 0.394, 0)), "Elbow": ("Arm", (0, -0.334, 0), (0, 0.259, 0)), "Hand": ("Elbow", (0, -0.501, 0), (0, 0.125, 0)),
    "Leg": ("Hips", (0.5, -0.2, 0), (0, 0.421, 0)), "Knee": ("Leg", (0, -0.401, 0), (0, 0.379, 0)), "Foot": ("Knee", (0, -0.547, 0), (0, 0.102, 0)),
}  # fmt: skip
WAIST = 2.2  # how high the hips are over the root
TOE, HEEL = np.array((0, -0.2, -0.8)), np.array((0, -0.2, 0.45))


# --- where each piece is ------------------------------------------------------------------------------
def turned(degrees) -> np.ndarray:
    """x @ y @ z, as Roblox and the poses of L1 do. In Blender that is the order ZYX, and not the one it brings, XYZ.
    Many at once: (..., 3) to (..., 3, 3)."""
    a = np.radians(np.asarray(degrees, float))
    (sx, sy, sz), (cx, cy, cz) = np.moveaxis(np.sin(a), -1, 0), np.moveaxis(np.cos(a), -1, 0)
    rows = [cy * cz, -cy * sz, sy, cx * sz + sx * sy * cz, cx * cz - sx * sy * sz, -sx * cy, sx * sz - cx * sy * cz, sx * cz + cx * sy * sz, cx * cy]
    return np.stack(rows, -1).reshape(*a.shape[:-1], 3, 3)


def pieces(rows: np.ndarray, root=None, spin=None) -> dict[str, tuple[np.ndarray, np.ndarray]]:
    """The turn and the middle of each piece in every frame. `rows` is (frames, joints, 3)."""
    n = len(rows)
    base, whole = np.zeros((n, 3)) if root is None else root, turned(np.zeros((n, 3)) if spin is None else spin)
    made = {"Hips": (whole @ turned(rows[:, 0]), base + whole @ np.array((0, WAIST, 0)))}
    for i, joint in enumerate(JOINTS[1:], 1):
        left, kind = joint[-1] == "L" and joint not in RIG, joint if joint in RIG else joint[:-1]
        parent, there, own = RIG[kind]
        flip = np.array((-1, 1, 1)) if left else np.ones(3)
        hold = made[parent if parent in ("Hips", "Chest") else parent + joint[-1]]
        turn = hold[0] @ turned(rows[:, i])
        made[joint] = turn, hold[1] + hold[0] @ (there * flip) - turn @ (own * flip)
    return made


def soles(made) -> np.ndarray:
    """Toe and heel of the left, then of the right: (frames, 4, 3)."""
    return np.stack([made[f"Foot{s}"][1] + made[f"Foot{s}"][0] @ end for s in "LR" for end in (TOE, HEEL)], 1)


# --- poses and what goes between them -------------------------------------------------------------------
def flat(pose: dict) -> np.ndarray:
    return np.array([pose.get(j, (0, 0, 0)) for j in JOINTS], float)


def stance(hips, chest, head, left, right, sole=(0, 0), **arms) -> dict:
    """A pose by its thighs and knees; the feet turn so that each sole points down `sole` degrees in the world."""
    out = {"Hips": hips, "Chest": chest, "Head": head, **arms}
    for s, side, (thigh, knee, open_), down in (("L", -1, left, sole[0]), ("R", 1, right, sole[1])):
        out[f"Leg{s}"], out[f"Knee{s}"], out[f"Foot{s}"] = (thigh, 0, side * open_), (knee, 0, 0), (-down - hips[0] - thigh - knee, 0, -side * open_)
    return out


def both(arm, elbow, hand=(0, 0, 0)) -> dict:
    """The same with the two arms: the numbers are those of the right one."""
    return {f"{k}{s}": (v[0], v[1] * w, v[2] * w) for s, w in (("L", -1), ("R", 1)) for k, v in (("Arm", arm), ("Elbow", elbow), ("Hand", hand))}


def _soft(u):
    return u * u * (3 - 2 * u)


WAYS = {
    "soft": _soft,
    "out": lambda u: 1 - (1 - u) ** 3,  # arrives slowly: what was thrown
    "in": lambda u: u**2.4,  # leaves slowly: what is heavy
    "back": lambda u: np.where(u < 0.7, 1.07 * _soft(np.minimum(u / 0.7, 1)), 1.07 - 0.07 * _soft(np.maximum(u - 0.7, 0) / 0.3)),  # goes past and returns
    "cut": lambda u: (u >= 1).astype(float),
}


def between(keys, t: np.ndarray) -> np.ndarray:
    """Through `keys` [(beat, value, way in)], each a pose, a number or a few."""
    at = np.array([k[0] for k in keys], float)
    values = np.stack([flat(k[1]) if isinstance(k[1], dict) else np.asarray(k[1], float) for k in keys])
    i = np.clip(np.searchsorted(at, t, "right") - 1, 0, len(at) - 2)
    u = np.clip((t - at[i]) / (at[i + 1] - at[i]), 0, 1)
    eased = np.array([WAYS[keys[k + 1][2] if len(keys[k + 1]) > 2 else "soft"](v) for k, v in zip(i, u)])
    eased = eased.reshape(-1, *[1] * (values.ndim - 1))
    return values[i] + (values[i + 1] - values[i]) * eased


@dataclass
class Take:
    """One performance. Everything has one row for each frame."""

    beats: float
    t: np.ndarray
    rows: np.ndarray
    root: np.ndarray
    spin: np.ndarray
    face: list[str]
    finger: np.ndarray
    load: np.ndarray | None = None  # where the belly of the beast is, and how it is turned: (frames, 6)
    legs: list = field(default_factory=list)  # [(beat, foot that carries, or "" in the air)]
    marks: dict = field(default_factory=dict)  # what sound and cameras wait for

    def pieces(self):
        return pieces(self.rows, self.root, self.spin)


def clock(beats: float) -> np.ndarray:
    return np.arange(round(beats * BEAT * FPS) + 1) / FPS / BEAT


def feet_apart(rows: np.ndarray, wide: float) -> np.ndarray:
    """Opens the thighs of each frame as much as it takes for the two toes to stay `wide` apart: folding the knees would bring them together."""
    i = {j: JOINTS.index(j) for j in ("LegL", "LegR", "FootL", "FootR")}
    low, high = np.zeros(len(rows)), np.full(len(rows), 60.0)
    for _ in range(24):
        half = (low + high) / 2
        rows[:, i["LegL"], 2], rows[:, i["LegR"], 2], rows[:, i["FootL"], 2], rows[:, i["FootR"], 2] = -half, half, half, -half
        ends = soles(pieces(rows))
        near = ends[:, 2, 0] - ends[:, 0, 0] < wide
        low, high = np.where(near, half, low), np.where(near, high, half)
    return rows


def said(t, keys) -> list:
    """What holds from each key to the next: `keys` [(beat, value)]."""
    return [next(v for at, v in reversed(keys) if b >= at - 1e-6) for b in t]


def planted(rows, t, legs, start=(0, 0), hop=None) -> np.ndarray:
    """Where the root goes so that the toe that carries does not slide and the lowest sole is on the ground."""
    ends = soles(pieces(rows))
    low = ends[:, :, 1].min(1)
    root = np.zeros((len(t), 3))
    root[:, 1] = GROUND - low + (0 if hop is None else hop)
    carrying = [0 if leg == "L" else 2 for leg in said(t, legs)]
    toe = ends[np.arange(len(t)), carrying][:, [0, 2]]
    spot = np.array(start, float)
    for i, foot in enumerate(carrying):
        if i and foot != carrying[i - 1]:
            spot = root[i - 1][[0, 2]] + ends[i - 1, foot][[0, 2]]
        root[i, [0, 2]] = spot - toe[i]
    return root


def tremble(rows, t, joints, size, start=0.0, speed=5.3):
    """A shake that never repeats itself the same way."""
    grow = np.clip((t - start) / 0.4, 0, 1)
    for k, joint in enumerate(joints):
        i = JOINTS.index(joint)
        for axis, share in ((0, 1.0), (2, 0.6)):
            rows[:, i, axis] += size * share * grow * (np.sin(2 * math.pi * speed * t * (1 + 0.13 * k) + 1.7 * k + axis) + 0.5 * np.sin(2 * math.pi * speed * 1.62 * t + k))
    return rows


# --- the arms, by what they do --------------------------------------------------------------------------
NEAR = both((4, 0, 19), (74, 0, -8), (-48, 0, 0))  # hands before the chest and hanging: who does not want to touch anything
UP = both((172, 0, -10), (0, 0, 0), (0, 0, 0))  # over the head, with the beast on them
WIDE = both((166, 0, 14), (6, 0, -10), (0, 0, 0))  # the same, but the arms leave the face in sight
CRADLE = both((62, 0, -12), (34, 0, 0))  # in front, with the beast across them
CALM = both((6, 0, 8), (12, 0, 0))
AFRAID = both((24, 0, 136), (34, 0, 0))
OVER = {"UP": (0, 0.42, 0), "WIDE": (0, 0.42, 0.5), "CRADLE": (0, 0.1, -0.35)}  # from the middle of the hands to the belly of the beast


def on_hands(take: Take, off, tilt=(0, 90, 0), lag=0.0) -> np.ndarray:
    """The beast goes where the hands go; `lag` is how many beats late its weight tips."""
    made = take.pieces()
    a, b = made["HandL"][1], made["HandR"][1]
    turn = made["Chest"][0]
    late = np.interp(take.t - lag, take.t, np.degrees(np.arcsin(np.clip((b - a)[:, 1] / np.linalg.norm(b - a, axis=1), -1, 1))))
    out = np.zeros((len(take.t), 6))
    out[:, :3] = (a + b) / 2 + turn @ np.array(off, float)
    out[:, 3:] = np.array(tilt, float)
    out[:, 5] += late
    return out


# --- the takes ------------------------------------------------------------------------------------------
STEP = {  # A is the leg that carries: thigh, knee, and how much its sole points down in the world
    "contact": ((-5, 9, 0), (-9, -7, 2), (6, -4, 0), (46, -36, 34), (-22, -28, 66), 0.0),
    "down": ((-9, 6, -2), (-15, -4, 3), (14, -4, 0), (54, -68, 28), (18, -76, 92), 0.22),
    "up": ((3, 0, 3), (-3, 0, -4), (-2, 0, 2), (2, -7, 47), (80, -108, 62), 0.5),
    "hold": ((0, -2, 3), (-5, 2, -4), (0, 0, 2), (-3, -7, 50), (84, -98, 52), 0.64),
    "reach": ((-8, -7, 1), (-9, 6, -1), (5, 3, 0), (-15, -11, 58), (64, -44, 26), 0.84),
}


def step(name: str, leg: str, arms: dict, stiff=1.0) -> dict:
    hips, chest, head, a, b, _ = STEP[name]
    w = 1 if leg == "R" else -1
    side = lambda v, k=1.0: (v[0] * k, v[1] * w * k, v[2] * w * k)  # noqa: E731
    carry, free = (*a[:2], 0), (*b[:2], 0)
    left, right = (carry, free) if leg == "L" else (free, carry)
    soles_ = (a[2], b[2]) if leg == "L" else (b[2], a[2])
    return stance(side(hips), side(chest, stiff), side(head), left, right, soles_, **arms)


def sneak(count=3, first="L", arms="NEAR", look=(), face="alert", wait=(99.0, 0.0)) -> Take:
    """On tiptoe, a step for each beat; `look` is where the head turns, [(beat, (x, y, z))], and
    `wait` (beat, how many) holds it there, on the foot that has just come down. With a load the chest stays upright, or the beast would swing like a flag."""
    t, held = clock(count + wait[1]), {"NEAR": NEAR, "UP": UP, "WIDE": WIDE, "CRADLE": CRADLE}[arms]
    slow = 0.08 * wait[1]  # it never stops dead
    steps = np.interp(t, (0, wait[0], wait[0] + wait[1] + slow, 99 + wait[1]), (0, wait[0], wait[0] + slow, 99)) if wait[1] else t
    keys, legs, leg = [], [], first
    for n in range(count + 1):
        for name in STEP if n < count else ("contact",):
            keys.append((n + STEP[name][5], step(name, leg, held, 1.0 if arms == "NEAR" else 0.3)))
        legs.append((n if n <= wait[0] else n + wait[1], leg))
        leg = "R" if leg == "L" else "L"
    rows = between(keys, steps)
    rows[:, JOINTS.index("Head")] += between([(b, turn) for b, turn in look], t) if look else 0
    if arms == "NEAR":  # the hands go up and down with the steps, one against the other
        for s, w in (("L", 1), ("R", -1)):
            rows[:, JOINTS.index(f"Arm{s}"), 0] += 6 * w * np.sin(math.pi * steps)
    take = Take(count + wait[1], t, rows, planted(rows, t, legs), np.zeros((len(t), 3)), [face] * len(t), np.zeros(len(t), bool), None, legs, {"steps": list(range(count + 1))})
    if arms != "NEAR":
        take.load = on_hands(take, OVER[arms], (0, 90, 0) if arms == "CRADLE" else (0, 0, 0), 0.15)  # over the head it points where they go
    return take


ONE_LEG = dict(left=(54, -82, 6), right=(-4, -10, 3), sole=(54, 64))


def shush(beats=3.0, up=0.0) -> Take:
    """On one leg: it scolds its slipper with its eyes, puts a finger to its mouth in five frames, and asks us too, or whoever is `up` degrees higher."""
    t, b = clock(beats), min(1.0, beats * 0.34)
    quiet = {"ArmR": (47, 55, -29), "ElbowR": (83, 0, 0), "HandR": (51, 55, 23), "ArmL": (24, 0, -46), "ElbowL": (52, 0, 0)}
    open_ = {"ArmR": (30, 0, 58), "ElbowR": (30, 0, 0), "ArmL": (30, 0, -58), "ElbowL": (30, 0, 0)}
    keys = [
        (0, stance((-6, 0, 2), (-12, 6, 2), (-24, 14, 0), **ONE_LEG, **open_)),
        (b * 0.75, stance((-6, 0, 2), (-14, 6, 2), (-28, 16, 0), **ONE_LEG, **open_)),
        (b, stance((-5, 0, 1), (-10, 0, 1), (-12, 6, 2), **ONE_LEG, **open_)),
        (b + 0.6, stance((-4, 0, 0), (-7, 0, 0), (6, 0, 5), **ONE_LEG, **quiet), "back"),
        (beats, stance((-4, 0, 0), (-8, 0, 0), (4, 0, 7), **ONE_LEG, **quiet)),
    ]
    rows = between(keys, t)
    rows[:, 2, 0] += up * np.clip((t - b) / 0.5, 0, 1)
    sway = 2.2 * np.exp(-0.5 * t) * np.sin(2 * math.pi * 0.9 * t)  # it keeps its balance, a little better each time
    rows[:, 0, 2] += sway
    rows[:, 1, 2] -= 1.5 * sway
    rows[:, JOINTS.index("ArmL"), 2] -= 3 * sway
    legs = [(0, "R")]
    face = said(t, [(0, "alert"), (b, "shush")])
    return Take(beats, t, rows, planted(rows, t, legs), np.zeros((len(t), 3)), face, t >= b + 0.24, None, legs, {"finger": b + 0.42})


def lift(beats=3.0) -> Take:
    """It weighs three times what they do: down, a pull that hardly moves it, up to the chest, and over the head, shaking."""
    t = clock(beats)
    low, half = both((74, 0, -6), (14, 0, 0)), both((84, 0, -6), (70, 0, 0), (-20, 0, 0))
    keys = [
        (0, stance((-26, 0, 0), (-22, 0, 0), (30, 0, 0), (84, -96, 16), (84, -96, 16), **low)),
        (0.45, stance((-32, 0, 0), (-26, 0, 0), (34, 0, 0), (98, -112, 16), (98, -112, 16), **low)),
        (0.8, stance((-30, 0, 0), (-18, 0, 0), (26, 0, 0), (90, -104, 16), (90, -104, 16), **low), "in"),
        (1.62, stance((4, 0, 0), (8, 0, 0), (2, 0, 0), (40, -66, 16), (40, -66, 16), **half)),
        (1.85, stance((2, 0, 0), (4, 0, 0), (4, 0, 0), (50, -84, 16), (50, -84, 16), **half)),
        (2.42, stance((0, 0, 0), (2, 0, 0), (6, 0, 0), (14, -24, 16), (14, -24, 16), **UP), "back"),
        (beats, stance((0, 0, 0), (0, 0, 0), (6, 0, 0), (22, -38, 16), (22, -38, 16), **UP)),
    ]
    rows = between(keys, t)
    shake = np.clip((t - 2.42) / 0.25, 0, 1) * np.sin(2 * math.pi * 4.6 * t)
    for s in "LR":  # the two knees together, and the feet undo it, so that the soles stay on the ground
        rows[:, JOINTS.index(f"Knee{s}"), 0] -= 3.0 * shake
        rows[:, JOINTS.index(f"Leg{s}"), 0] += 1.5 * shake
        rows[:, JOINTS.index(f"Foot{s}"), 0] += 1.5 * shake
    tremble(rows, t, ("ArmL", "ArmR"), 1.4, 2.42)
    feet_apart(rows, 2.0)
    legs = [(0, "R")]
    take = Take(beats, t, rows, planted(rows, t, legs), np.zeros((len(t), 3)), said(t, [(0, "effort")]), np.zeros(len(t), bool), None, legs, {"pull": 0.9, "up": 2.25})
    held = on_hands(take, OVER["UP"], lag=0.2)
    low_hands = held[:, :3] - np.array((0, 0, 0)) + between([(0, (0, -0.55, -0.95)), (1.62, (0, -0.3, -0.8)), (2.3, (0, 0, 0)), (beats, (0, 0, 0))], t)
    rest = np.array((low_hands[0, 0], GROUND, low_hands[0, 2]))
    grip = WAYS["soft"](np.clip((t - 0.7) / 0.9, 0, 1))[:, None]
    take.load = held.copy()
    take.load[:, :3] = rest + (np.maximum(low_hands, (-99, GROUND, -99)) - rest) * grip
    take.load[:, 5] = held[:, 5] * grip[:, 0]
    return take


def heave(beats=4.5) -> Take:
    """One, two... and up, in two times. She lies along, with her rump to them: they pull from it, her nose stays on the ground; then up to
    the chest, a breath there, and a swing that puts her over the head. It looks at us before it starts."""
    t = clock(beats)
    low, half = both((74, 0, -6), (14, 0, 0)), both((84, 0, -6), (62, 0, 0), (-20, 0, 0))

    def bent(hips, chest, head, thigh, knee, arms):
        return stance((hips, 0, 0), (chest, 0, 0), head, (thigh, knee, 16), (thigh, knee, 16), **arms)

    down, deep, tug = bent(-26, -22, (30, 0, 0), 84, -96, low), bent(-32, -26, (34, 0, 0), 98, -112, low), bent(-20, -12, (16, 0, 0), 76, -90, low)
    keys = [
        (0, bent(-26, -22, (26, 44, 0), 86, -98, low)), (0.4, bent(-28, -24, (26, 44, 0), 90, -102, low)), (0.68, deep), (0.9, tug), (1.16, deep), (1.44, tug), (1.72, deep),
        (1.95, down, "in"), (2.65, bent(4, 8, (2, 0, 0), 40, -66, half)), (2.95, bent(-2, 0, (6, 0, 0), 54, -88, half)),
        (3.75, bent(0, 2, (6, 12, 0), 14, -24, WIDE), "back"), (beats, bent(0, 0, (6, 34, 0), 22, -38, WIDE)),
    ]  # fmt: skip
    rows = between(keys, t)
    shake = np.clip((t - 3.6) / 0.25, 0, 1) * np.sin(2 * math.pi * 4.6 * t)
    for s in "LR":
        for joint, size in (("Knee", -3.0), ("Leg", 1.5), ("Foot", 1.5)):
            rows[:, JOINTS.index(joint + s), 0] += size * shake
    tremble(rows, t, ("ArmL", "ArmR"), 1.4, 3.6)
    feet_apart(rows, 2.0)
    legs = [(0, "R")]
    face = said(t, [(0, "alert"), (0.55, "effort")])
    take = Take(beats, t, rows, planted(rows, t, legs), np.zeros((len(t), 3)), face, np.zeros(len(t), bool), None, legs, {"one": 0.9, "two": 1.44, "pull": 2.0, "up": 3.55, "held": 3.85})
    held, long = on_hands(take, OVER["WIDE"], (0, 0, 0), 0.2), 4.2
    made = take.pieces()
    hands = (made["HandL"][1] + made["HandR"][1]) / 2
    # On the ground her rump goes where the hands go, and her nose stays down and slides a little after it: `under` is how far below them her belly is.
    under = GROUND - hands[0, 1]
    nose = np.array((hands[0, 0], GROUND, hands[0, 2] - 2 * long + 0.2))
    way = hands + (0, under, 0) - nose
    way[:, 1] = np.maximum(way[:, 1], 0)
    way[:, 0] = 0
    lean = np.arctan2(way[:, 1], way[:, 2])
    ground = nose + way - way / np.linalg.norm(way, axis=1, keepdims=True) * (long - 0.2)
    # Then they push her along over the head: the hands never leave her belly, they only slide from the rump to the middle.
    slide, level = WAYS["soft"](np.clip((t - 3.0) / 0.75, 0, 1)), WAYS["soft"](np.clip((t - 2.8) / 0.6, 0, 1))
    pitch = lean * (1 - level)
    grip = (long - 0.2) * (1 - slide) - OVER["WIDE"][2] * slide
    below = under + (OVER["WIDE"][1] - under) * level
    along = np.stack([np.zeros(len(t)), below * np.cos(pitch) - grip * np.sin(pitch), -grip * np.cos(pitch) - below * np.sin(pitch)], 1)
    mix = WAYS["soft"](np.clip((t - 2.5) / 0.35, 0, 1))[:, None]
    take.load = held.copy()
    take.load[:, :3] = ground * (1 - mix) + (hands + along) * mix
    take.load[:, 1] = np.maximum(take.load[:, 1], GROUND)
    take.load[:, 3], take.load[:, 5] = -np.degrees(pitch), held[:, 5] * slide
    return take


def rest(beats=4.0) -> Take:
    """They have put her down and get their breath back, hands on their knees. When the hill opens its eyes, not a finger moves: only theirs."""
    t = clock(beats)

    def lean(chest, head, bend, arm=46):
        return stance((-14, 0, 0), (chest, 0, 0), head, (bend + 14, -2 * bend - 14, 10), (bend + 14, -2 * bend - 14, 10), **both((arm, 0, 6), (8, 0, 0)))

    still = lean(-17, (30, 6, 5), 15)
    keys = [(0, lean(-22, (20, 0, 0), 18, 50)), (0.55, lean(-13, (24, 0, 0), 13, 42)), (1.1, lean(-22, (22, 0, 3), 18, 50)), (1.65, lean(-12, (30, 4, 5), 13, 41)), (2.2, still), (beats, still)]
    rows = between(keys, t)
    feet_apart(rows, 1.5)
    legs = [(0, "R")]
    face = said(t, [(0, "effort"), (0.55, "blowing"), (1.4, "relief"), (beats * 0.72, "frozen_aside")])
    return Take(beats, t, rows, planted(rows, t, legs), np.zeros((len(t), 3)), face, np.zeros(len(t), bool), None, legs, {"sees it": beats * 0.72})


def frozen(beats=2.0, arms="CRADLE", turns=None, tilt=90) -> Take:
    """Nothing moves but the eyes: at her, and at us. The breath is held, so not even the chest."""
    t, held = clock(beats), {"UP": UP, "CRADLE": CRADLE}[arms]
    rows = between([(0, stance((0, 0, 0), (3, 0, 0), (4, 0, 0), (0, 0, 0), (0, 0, 0), **held)), (beats, stance((0, 0, 0), (3, 0, 0), (4, 0, 0), (0, 0, 0), (0, 0, 0), **held))], t)
    legs = [(0, "R")]
    take = Take(beats, t, rows, planted(rows, t, legs), np.zeros((len(t), 3)), said(t, [(0, "frozen_aside"), (turns or beats / 2, "frozen")]), np.zeros(len(t), bool), None, legs, {"at us": turns or beats / 2})
    take.load = on_hands(take, OVER[arms], (0, tilt, 0))
    return take


RUNS = 2  # steps in a beat


def stride(leg, name, arms=None):
    """A step of a run, on the foot `leg`; without `arms`, they go up in fright."""
    far, near_ = {"hit": ((44, -34, 0), (-38, -58, 0)), "pass": ((-2, -28, 0), (58, -104, 0))}[name]
    left, right = (far, near_) if leg == "L" else (near_, far)
    w, held = (1 if leg == "L" else -1), arms or both((150, 0, 34), (24, 0, 0))
    down = {"hit": (6, 80), "pass": (18, 60)}[name]
    k = 0.35 if arms else 1.0  # with a load the back stays straight
    return stance((-12 * k, 7 * w, 0), (-10 * k, -9 * w * k, 0), (16 * k, 2 * w, 0), left, right, down if leg == "L" else down[::-1], **held)


def run(beats=1.0, arms="WIDE", face="effort") -> Take:
    """Towards us, two steps in a beat: it ends on the foot it starts with, so that a cut to the same beat elsewhere does not show."""
    t, legs, keys, leg = clock(beats), [], [], "L"
    held = {"WIDE": WIDE, "FREE": None}[arms]
    for n in range(-1, round(beats * RUNS) + 2):
        side = leg if n % 2 == 0 else "R"
        keys += [(n / RUNS, stride(side, "hit", held)), ((n + 0.5) / RUNS, stride(side, "pass", held))]
        if n >= 0:
            legs.append((n / RUNS, side))
    rows = between(keys, t)
    hop = 0.22 * np.sin(math.pi * ((t * RUNS) % 1)) ** 2
    take = Take(beats, t, rows, planted(rows, t, legs, hop=hop), np.zeros((len(t), 3)), [face] * len(t), np.zeros(len(t), bool), None, legs)
    if held:
        take.load = on_hands(take, OVER[arms], (0, 90, 0), 0.12)  # across: from the front one sees all of it
    return take


def flee(beats=4.0, thrown=True, arms="CRADLE") -> Take:
    """The fright folds them, they fly turning over themselves and, as soon as they touch the ground, they run. The yaw is of who looks at -z."""
    t, off, land = clock(beats), 0.3, 1.5
    crouch = stance((-10, 0, 0), (-16, 0, 0), (20, 0, 0), (48, -78, 8), (48, -78, 8), **both((60, 0, 20), (90, 0, 0)))
    star = stance((8, 0, 0), (12, 0, 0), (-10, 0, 0), (34, -30, 34), (-10, -50, 34), (40, 40), **AFRAID)
    tuck = stance((-14, 0, 0), (-10, 0, 0), (12, 0, 0), (70, -80, 6), (10, -70, 6), (10, 40), **both((70, 0, 60), (40, 0, 0)))

    keys = [(0, stance((0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0), (0, 0, 0), **{"UP": UP, "CRADLE": CRADLE}[arms])), (off, crouch), (off + 0.42, star), (1.0, star), (land - 0.12, tuck)]
    legs, leg, at = [(0, "R"), (off, ""), (land, "L")], "L", land
    while at < beats + 1e-6:
        keys += [(at, stride(leg, "hit")), (at + 0.5 / RUNS, stride(leg, "pass"))]
        at, leg = at + 1 / RUNS, "R" if leg == "L" else "L"
        legs.append((at, leg))
    keys.append((at, stride(leg, "hit")))
    rows = between(keys, t)
    air, ground = (t >= off) & (t < land), t >= land
    phase = np.clip((t - land) * RUNS, 0, None) % 1
    hop = np.where(ground, 0.22 * np.sin(math.pi * phase) ** 2, 0)
    root, spin = np.zeros((len(t), 3)), np.zeros((len(t), 3))
    before = t < off
    root[before] = planted(rows[before], t[before], [(0, "R")])
    run = planted(rows[ground], t[ground], [(b, side) for b, side in legs if b >= land], hop=hop[ground])
    pace = (run[-1] - run[0]) / (t[ground][-1] - t[ground][0])
    # In the air the hips follow a parabola, and the body turns once round them.
    u = np.clip((t - off) / (land - off), 0, 1)
    start, far = root[before][-1] + (0, WAIST, 0), 5.2 if thrown else 2.6
    end = start * (1, 0, 1) + (0, run[0, 1] + WAIST, -far)
    hips = start + (end - start) * u[:, None] + np.outer(4 * (3.4 if thrown else 1.6) * u * (1 - u), (0, 1, 0))
    if thrown:
        spin[:, 0] = np.where(air, -360 * (0.6 * u + 0.4 * WAYS["soft"](u)), 0)
        spin[:, 2] = np.where(air, 24 * np.sin(math.pi * u), 0)
    root[air] = (hips - turned(spin) @ np.array((0, WAIST, 0)))[air]
    root[ground] = run - run[0] * (1, 0, 1) + (end[0], 0, end[2])
    face = said(t, [(0, "alert"), (off * 0.75, "panic")])
    return Take(beats, t, rows, root, spin, face, np.zeros(len(t), bool), None, legs, {"jump": off, "land": land, "pace": float(np.linalg.norm(pace))})


# --- who does not walk ------------------------------------------------------------------------------------
def giant(which: str, beats: float) -> dict[str, np.ndarray]:
    """The eyes of the Giant: how open (1 is awake), where they look (-1 to 1: across, up), and how far its head leans back."""
    t = clock(beats)
    still = [(0, (0, 0)), (beats, (0, 0))]
    if which == "wake":  # half the shot asleep; then one lid, the other, and it looks down for who leans on it
        half = beats / 2
        lids = [(0, 0), (half, 0), (half + 0.37, 0.55, "out"), (half + 0.8, 0.45), (half + 1.1, 1.0, "back"), (beats + 1, 1.0)]
        look = [(0, (0, 0)), (half + 1.1, (0, 0)), (half + 1.35, (0.3, -0.7), "out"), (beats + 1, (0.3, -0.7))]
        lean = [(0, 0), (beats, 0)]
    elif which == "stare":  # it blinks once, on purpose, after they ask it to be quiet
        middle = beats * 0.62
        lids = [(0, 0.9), (middle, 0.9), (middle + 0.14, 0.0, "in"), (middle + 0.24, 0.0), (middle + 0.45, 0.95, "out"), (beats + 1, 0.95)]
        look, lean = [(0, (0.2, -0.8)), (beats, (0.2, -0.8))], [(0, 0), (beats, 0)]
    elif which == "inhale":  # in three pulls, one for each beat: the lids fall as the head goes back
        n = max(int(beats), 1)
        lids = [(0, 0.9), *((k + 0.5, 0.9 - 0.62 * (k + 1) / n, "out") for k in range(n)), (beats + 1, 0.2)]
        lean = [(0, 0), *((k + 0.5, 14 * (k + 1) / n, "out") for k in range(n)), (beats + 1, 15)]
        look = [(0, (0, -0.6)), (beats, (0, 0.7))]
    else:  # sneeze: shut tight, and forward at once
        lids, look, lean = [(0, 0), (beats, 0)], still, [(0, 15), (0.25, -16, "out"), (1.0, -8), (beats + 1, -4)]
    return {"t": t, "open": np.clip(between(lids, t), 0, 1.1), "look": between(look, t), "lean": between(lean, t)}


def snore(t: np.ndarray, every=4.0, late=0.0) -> dict[str, np.ndarray]:
    """Who sleeps: `breath` swells the body from 0 to 1, and the bubble grows as the air goes out and shrinks as it comes in."""
    phase = ((t + late) / every) % 1
    breath = 0.5 - 0.5 * np.cos(2 * math.pi * phase)
    return {"breath": breath, "bubble": 0.35 + 0.65 * (0.5 - 0.5 * np.cos(2 * math.pi * (phase - 0.45)))}


TAKES = {
    "sneak": sneak, "sneak_far": lambda: sneak(4, look=((0, (12, -36, 0)), (5, (12, -36, 0))), wait=(3.24, 1.0)),
    "sneak_up": lambda: sneak(3, "R", "WIDE", look=((0, (6, 30, 0)), (3, (6, 30, 0))), face="slowly"), "sneak_cradle": lambda: sneak(3, "L", "CRADLE", face="calm"),
    "shush": shush, "shush_short": lambda: shush(2.0), "shush_up": lambda: shush(2.0, 20), "lift": lift, "heave": heave, "rest": rest, "frozen": frozen, "caught": lambda: frozen(4.0, "UP", 2.7, -90), "frozen_long": lambda: frozen(4.0), "run": run, "chased": lambda: run(1.0, "FREE", "panic"), "flee": flee, "flee_up": lambda: flee(arms="UP"),
}  # fmt: skip
