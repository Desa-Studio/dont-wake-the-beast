"""The second version of the trailer in held poses, to judge its rhythm before anything moves. Each shot is a scene of the game built
with the pieces of L1 (assets/page/make/kit.py): the maps, the beasts and who plays, in pajamas.
py -X utf8 assets/trailer/previs/stage.py [shots...]      writes the scenes; run.sh paints them"""

import json
import math
import os
import sys
from pathlib import Path

import numpy as np

sys.dont_write_bytecode = True
LINE = Path("D:/desa-studio-trabajo/tanda1/v2/previs/l1")  # the commit 6471831f of l1-pagina: that line still changes
sys.path.insert(0, str(LINE / "assets/page/make"))
# The beasts of the other four biomes, copied from their branches (which commit: de-donde.txt there). The user has not approved them yet.
OTHERS = Path("D:/desa-studio-trabajo/tanda1/v2/bestias/creatures/out")
os.environ["PAGE_BEASTS"] = ";".join(f"{n}={OTHERS / n}" for n in ("swamp_rare", "canyon_epic", "frost_rare", "volcano_rare"))
import thumbs  # noqa: E402
from kit import Scene, at, tile  # noqa: E402

from thumbs import CHEER, biome, without  # noqa: E402

OUT = Path("D:/desa-studio-trabajo/tanda1/v2/previs")
SIZE = (640, 360)
SNEAK = {
    "Hips": (-10, 0, 0), "Chest": (-14, 0, 0), "Head": (10, -20, 0),
    "LegL": (58, 0, 0), "KneeL": (-80, 0, 0), "FootL": (-30, 0, 0),
    "LegR": (-10, 0, 0), "KneeR": (-16, 0, 0), "FootR": (-48, 0, 0),
    "ArmL": (28, 0, -48), "ElbowL": (58, 0, 0), "ArmR": (58, 0, 12), "ElbowR": (100, 0, -30),
}  # fmt: skip
SHUSH = {**json.loads(Path("D:/desa-studio-trabajo/tanda1/personajes/players.json").read_text(encoding="utf-8"))["poses"]["shush"], "Finger": True}
SCARED = json.loads(Path("D:/desa-studio-trabajo/tanda1/personajes/players.json").read_text(encoding="utf-8"))["poses"]["scared"]
ARMS = {"ArmL": (62, 0, 12), "ElbowL": (34, 0, 0), "ArmR": (62, 0, -12), "ElbowR": (34, 0, 0)}
CARRY = {**ARMS, "Chest": (6, 0, 0)}
LEGS = ("LegL", "KneeL", "FootL", "LegR", "KneeR", "FootR")
OTHER = {a + s: SNEAK[a + t] for a in ("Leg", "Knee", "Foot") for s, t in (("L", "R"), ("R", "L"))}
TIPTOE = [{**{k: SNEAK[k] for k in LEGS}, **ARMS, "Head": (4, 0, 0)}, {**OTHER, **ARMS, "Head": (4, 0, 0)}]
REACH = {**{k: SNEAK[k] for k in LEGS}, "Hips": (-14, 0, 0), "Chest": (-18, 0, 0), "Head": (18, 0, 0),
         "ArmL": (92, 0, 6), "ElbowL": (8, 0, 0), "ArmR": (92, 0, -6), "ElbowR": (8, 0, 0)}  # fmt: skip
OVER = {"ArmL": (172, 0, 10), "ArmR": (172, 0, -10), "LegL": (26, 0, -14), "KneeL": (-40, 0, 0), "LegR": (26, 0, 14), "KneeR": (-40, 0, 0), "Head": (8, 0, 0)}
RUN = {"Hips": (-10, 0, 0), "Chest": (-6, 0, 0), "Head": (10, 0, 0), "LegL": (62, 0, 0), "KneeL": (-70, 0, 0), "LegR": (-46, 0, 0), "KneeR": (-52, 0, 0), **ARMS}
STEP = {"LegR": (74, 0, 0), "KneeR": (-58, 0, 0), "FootR": (-26, 0, 0), "LegL": (-6, 0, 0), "KneeL": (-8, 0, 0), **ARMS}
PULLED = {**SCARED, "Hips": (-24, 0, 0), "Head": (30, 0, 0)}
DAY = thumbs.DAY
NIGHT = [(0, "#4a4fb0"), (0.35, "#151a4a")]


def toward(dx: float, dz: float) -> float:
    """The turn that makes a thing look to (dx, dz)."""
    return math.degrees(math.atan2(-dx, -dz))


def world(name="meadow", spot=None, room=16, night=False):
    made, places, _, module = biome(name)
    scene = Scene()
    scene.pieces(made, without(places, *spot, room) if spot else places, strength=2.0)
    light = {**(thumbs.NOON if name == "base" else module.LIGHT)}
    if night:
        light |= {"color": (0.5, 0.62, 1.0), "power": 1.5}
    thumbs.sun(scene, light, 0.9)
    scene.sky = NIGHT if night else [(0, light["sky"][0]), (0.4, light["sky"][1])] if "sky" in light else DAY
    scene.more = {"air": 0.4 if night else 0.85, "haze": ("#4a4fb0", 60, 420, 0.75) if night else module.HAZE}
    scene.night = night
    return scene


def key(scene, spot, to, power=320):
    """A light on who acts: the sun of the game leaves faces in the shade."""
    scene.lamp("AREA", spot, power, "#ffc070" if scene.night else "#fff2e0", to=to, size=4)


def held(scene, x, z, yaw, pose, face, up=1.35, scale=0.46, name="meadow_epic", out=1.75, y=0.0, clip=None, look=None, bubble=0.0):
    """Somebody with a beast in the arms, across them."""
    a = math.radians(yaw)
    ahead = (-math.sin(a), -math.cos(a))
    scene.player(at(x=x, y=y, z=z, yaw=yaw), pose, face, look, floats=y > 0)
    where = at(x=x + ahead[0] * out, y=y + up, z=z + ahead[1] * out, yaw=yaw + 90, scale=scale)
    scene.beast(name, where, None, clip)
    if bubble:
        scene.bubble(scene.snout(name, where) + np.array((ahead[0] * 0.3, 0.25, ahead[1] * 0.3)), bubble)


def flat(scene, name, points, color, kind="beast", **more):
    """A flat thing: its corners in order, seen from both sides."""
    points = np.array(points, float)
    fan = [(0, i, i + 1) for i in range(1, len(points) - 1)]
    scene._keep(name, points, np.array(fan + [(a, c, b) for a, b, c in fan]), np.tile(np.array([[int(color[i : i + 2], 16) for i in (1, 3, 5)]]), (len(points), 1)))
    scene.put(name, kind, np.eye(4), **more)


def leaves(scene, middle, spread, count, seed=3, size=0.28):
    rng = np.random.default_rng(seed)
    for i in range(count):
        c = np.array(middle) + rng.uniform(-1, 1, 3) * spread
        u, v = rng.normal(size=3), rng.normal(size=3)
        u /= np.linalg.norm(u)
        v -= u * (u @ v)
        v /= np.linalg.norm(v)
        flat(scene, f"leaf{seed}.{i}", [c - u * size, c + v * size * 0.5, c + u * size, c - v * size * 0.5], ("#6fbf3f", "#a5d348", "#e8b04a")[i % 3])


def orb(scene, name, middle, size, color, kind="beast", **more):
    """A round thing; `size` may be one number for each axis."""
    points = [np.array(v, float) for v in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1))]
    faces = [(0, 2, 4), (2, 1, 4), (1, 3, 4), (3, 0, 4), (2, 0, 5), (1, 2, 5), (3, 1, 5), (0, 3, 5)]
    for _ in range(2):
        finer = []
        for a, b, c in faces:
            n = len(points)
            points += [(points[i] + points[j]) / np.linalg.norm(points[i] + points[j]) for i, j in ((a, b), (b, c), (c, a))]
            finer += [(a, n, n + 2), (n, b, n + 1), (n + 2, n + 1, c), (n, n + 1, n + 2)]
        faces = finer
    scene._keep(name, np.array(points) * size + np.array(middle), np.array(faces), np.tile([[int(color[i : i + 2], 16) for i in (1, 3, 5)]], (len(points), 1)))
    scene.put(name, kind, np.eye(4), **more)


def on_head(y, z, out):
    """Where the front of the Bull's head is, measured on its mesh as an ellipsoid, and `out` before it."""
    left = 1 - ((z + 223) / 19) ** 2 - ((y - 10) / 19) ** 2
    return -140 + 43 * math.sqrt(max(left, 0.05)) + out


def patch(scene, name, y, z, high, wide, color, out, kind="beast", **more):
    """An oval that follows the head of the Bull, as its skin would."""
    rings, turns = np.linspace(0, 1, 6), np.linspace(0, 2 * math.pi, 28, endpoint=False)
    spots = [(y + r * high * math.sin(t), z + r * wide * math.cos(t)) for r in rings for t in turns]
    faces = []
    for r in range(5):
        for t in range(28):
            a, b = r * 28 + t, r * 28 + (t + 1) % 28
            faces += [(a, b, a + 28), (b, b + 28, a + 28), (a, a + 28, b), (b, a + 28, b + 28)]
    scene._keep(name, np.array([(on_head(a, b, out), a, b) for a, b in spots]), np.array(faces), np.tile([[int(color[i : i + 2], 16) for i in (1, 3, 5)]], (len(spots), 1)))
    scene.put(name, kind, np.eye(4), **more)


def giant_eyes(scene, share: float, drape=False):
    """The eyes of the Bull, `share` open, where the game has them (Config/GiantEyes): this map lies 60 studs nearer. The dark holes are its nose.
    Flat, as in the game; from very near or from behind, `drape` lays them on the skin."""
    for n, z in enumerate((-229.5, -214.5)):
        for depth, (a, b, color) in enumerate(((5.7, 5.2, "#17110d"), (5.1, 4.6, "#f3e3c8"), (3.6, 4.0, "#ff7a1a"), (0.9, 3.5, "#120c08"))):
            kind, more = ("glow", {"strength": 1.6}) if depth == 2 else ("beast", {})
            if drape:
                patch(scene, f"giant{n}.{depth}", 20.5, z, b * share, a, color, 1.4 + depth * 0.25, kind, **more)
            else:
                ring = [(-101.5 + depth * 0.12, 20.5 + b * share * math.sin(t), z + a * math.cos(t)) for t in np.linspace(0, 2 * math.pi, 28, endpoint=False)]
                flat(scene, f"giant{n}.{depth}", ring, color, kind, **more)


# --- the shots: each gives its scenes, one per held pose, as (scene, camera) ---------------------------------------------------------
C = (10.0, -118.0)
AWAY = 132


def sleeper(scene, x=C[0], z=C[1], yaw=AWAY, scale=1.25, name="meadow_epic", bubble=0.0, off=(-0.3, 0.55, 0.7)):
    where = at(x=x, z=z, yaw=yaw, scale=scale)
    scene.beast(name, where)
    nose = scene.snout(name, where)
    if bubble:
        scene.bubble(nose + np.array(off) * (0.4 + bubble * 0.7), bubble)
    return nose


def D1(night=False):
    for size, far in ((0.55, 20), (1.1, 15), (1.75, 11)):
        s = world(spot=C, night=night)
        n = sleeper(s, bubble=size)
        s.player(at(x=n[0] - 1.9 + far * 0.1, z=n[2] - far, yaw=toward(0.25, 1)), SNEAK, "slowly")
        key(s, n + (-6, 5, 9), n)
        yield s, {"eye": n + (-2.6, 0.7, 8.4), "to": n + (-0.7, 0.75, 0), "lens": 46}


def D2():
    for k in (0, 1):
        s, x, z = world(spot=C), C[0] - 7, C[1] + 7
        sleeper(s, bubble=0.7)
        s.player(at(x=x + k * 0.7, y=0.55 * (1 - k), z=z, yaw=toward(1, 0.45)), SNEAK, "slowly", floats=k == 0)
        yield s, {"eye": (x - 0.4, 0.75, z + 4.6), "to": (x + 2.6, 1.35, z - 3), "lens": 30}


def D3(night=False):
    s, x, z = world(spot=C, night=night), C[0] - 6, C[1] + 8
    sleeper(s, bubble=0.8)
    s.player(at(x=x, z=z, yaw=180), SHUSH, "shush")
    key(s, (x - 4, 8, z + 8), (x, 4.5, z))
    yield s, {"eye": (x + 0.5, 4.9, z + 6.6), "to": (x + 0.2, 4.9, z), "lens": 40}


def D4():
    for k in range(3):
        s = world(spot=C, room=26)
        for name, x, z, yaw in (("meadow_epic", -13, -7, 60), ("meadow_rare", -1, -8, 200), ("meadow_common", 11, -8, 20), ("meadow_uncommon", -9, 7, 130), ("meadow_epic", 2, 7.5, 280), ("meadow_rare", 13, 6, 100)):
            sleeper(s, C[0] + x, C[1] + z, yaw, 1.5, name, 0.6, (0, 0.9, 0))
        s.player(at(x=C[0] - 9 + k * 7, z=C[1] - 1 + (0, 1.2, -1)[k], yaw=-90), (SNEAK, {**SNEAK, **OTHER}, SNEAK)[k], "alert")
        yield s, {"eye": (C[0], 44, C[1] + 0.6), "to": (C[0], 0, C[1]), "lens": 42}


def D5():
    for k, size in enumerate((0.6, 1.15)):
        s = world(spot=C)
        n = sleeper(s, bubble=size)
        x, z = n[0] - 3.6 + k * 0.5, n[2] + 4.4 - k * 0.6
        s.player(at(x=x, z=z, yaw=toward(n[0] + 1.5 - x, n[2] - 2 - z)), REACH, "alert")
        yield s, {"eye": (x + 1.1, 6.0, z + 5.0), "to": (n[0] + 1.7, 2.7, n[2] - 1), "lens": 31}


def D6():
    for k, up in enumerate((3.4, 6.1)):
        s, x, z = world(spot=C), C[0], C[1] + 2
        pose = OVER if k else {**CARRY, "LegL": (40, 0, -16), "KneeL": (-70, 0, 0), "LegR": (40, 0, 16), "KneeR": (-70, 0, 0)}
        s.player(at(x=x, z=z, yaw=180), pose, "effort")
        s.beast("meadow_epic", at(x=x, y=up if k else 0.15, z=z + (0.2 if k else 2.3), yaw=90, scale=0.95 if k else 0.75))
        key(s, (x - 5, 3, z + 9), (x, 5, z))
        yield s, {"eye": (x - 1.5, (2.4, 0.9)[k], z + 10.5), "to": (x, (3.4, 5.2)[k], z), "lens": 24, "roll": -4 * k}


def D7():
    for k in range(3):
        s, x, z = world(spot=(C[0] - 4, C[1])), C[0] + 2 - k * 3.4, C[1]
        s.player(at(x=x, z=z, yaw=90), TIPTOE[k % 2], "calm")
        where = at(x=x - 1.75, y=2.0, z=z, yaw=90, scale=0.55)
        s.beast("meadow_epic", where)
        s.bubble(s.snout("meadow_epic", where) + (-0.3, 0.3, 0.2), (0.35, 0.7, 0.35)[k])
        key(s, (x - 3, 7, z + 10), (x, 3, z))
        yield s, {"eye": (x - 2.2, 3.4, z + 12), "to": (x - 1.6, 3.3, z), "lens": 34}


def D8():
    for k in (0, 1):
        s, x, z = world(spot=C), C[0], C[1]
        flat(s, "rim", [(x - 6.4, 0.2, z - 2.9), (x + 0.6, 0.2, z - 2.9), (x + 0.6, 0.2, z + 2.9), (x - 6.4, 0.2, z + 2.9)], "#d8b987")
        flat(s, "hole", [(x - 5.9, 0.24, z - 2.4), (x + 0.1, 0.24, z - 2.4), (x + 0.1, 0.24, z + 2.4), (x - 5.9, 0.24, z + 2.4)], "#1c0f09")
        s.player(at(x=x + 1.1, y=0.0, z=z, yaw=90, pitch=0 if k == 0 else -9), STEP, "alert")
        yield s, {"eye": (x - 3.4, 1.5, z + 7.4), "to": (x - 0.4, 1.35, z), "lens": 36, "roll": 4 * k}


def D9(night=False):
    s, x, z = world(spot=C, night=night), C[0], C[1]
    s.player(at(x=x, z=z, yaw=180), {**CARRY, "Head": (-14, 0, 0), "Chest": (-10, 0, 0)}, "panic")
    key(s, (x + 2, 4, z + 7), (x, 4.6, z))
    yield s, {"eye": (x, 3.5, z + 4.6), "to": (x, 4.7, z), "lens": 27}


def D10(night=False):
    s, x, z = world(spot=C, night=night), C[0], C[1]
    held(s, x, z, 180, CARRY, "slowly")
    key(s, (x - 6, 9, z + 12), (x, 3, z), 900)
    yield s, {"eye": (x, 4.2, z + 21), "to": (x, 4.4, z), "lens": 32}


def D11():
    s, x, z = world(spot=C), C[0], C[1]
    held(s, x, z, 180, CARRY, "relief")
    key(s, (x - 4, 7, z + 8), (x, 4.6, z))
    yield s, {"eye": (x - 0.6, 4.4, z + 5.2), "to": (x, 4.9, z), "lens": 46}


def D12(night=False):
    for size in (0.75, 1.0, 0.0):
        s, x, z = world(spot=C, night=night), C[0], C[1]
        s.player(at(x=x, z=z, yaw=180), CARRY, "relief" if size else "alert")
        where = at(x=x, y=1.9, z=z + 1.75, yaw=180 + 62, scale=0.55)
        s.beast("meadow_epic", where)
        n = s.snout("meadow_epic", where)
        if size:
            s.bubble(n + (0.25, 0.45, 0.75), size)
        else:
            rng = np.random.default_rng(4)
            for _ in range(14):
                s.bubble(n + (0.25, 0.45, 0.75) + rng.normal(size=3) * 0.55, float(rng.uniform(0.04, 0.11)))
        key(s, n + (-4, 4, 7), n)
        yield s, {"eye": n + (1.1, 0.9, 5.4), "to": n + (0.1, 0.75, 0), "lens": 44}


def D13():
    for k in (0, 1):
        s, x, z = world(spot=C, room=20), C[0], C[1]
        s.player(at(x=x + 2.6 + k, y=0.6 + 1.5 * k, z=z - 1 - 2 * k, yaw=180 + 8), SCARED, "panic", floats=True)
        s.beast("meadow_epic", at(x=x - 2.6 + k * 0.9, y=0.4 + 1.2 * k, z=z + 1 + 3.4 * k, yaw=180 - 12, scale=1.25, pitch=(18, 6)[k]), None, ("Awake", 0.9) if k == 0 else ("Run", 0.15))
        key(s, (x, 3, z + 13), (x, 4, z), 1100)
        yield s, {"eye": (x + 0.6, 0.8, z + 11), "to": (x + 0.2, 4.4, z), "lens": 19, "roll": (-5, 7)[k]}


def D14():
    """The five places, one beat each: the same frame, and only the world changes. The sixth beat, somebody comes after them."""
    beats = [("meadow", "meadow_common", "effort"), ("swamp", "meadow_uncommon", "alert"), ("canyon", "meadow_rare", "slowly"), ("frost", "meadow_rare", "effort"), ("volcano", "meadow_epic", "panic"), ("volcano", None, "panic")]
    for k, (place, name, face) in enumerate(beats):
        spot = (-14.5, -92.0) if place != "meadow" else (6.0, -96.0)
        s = world(place, spot, 12)
        x, z = spot
        legs = RUN if k % 2 == 0 else {**RUN, "LegL": RUN["LegR"], "KneeL": RUN["KneeR"], "LegR": RUN["LegL"], "KneeR": RUN["KneeL"]}
        if name:
            held(s, x, z, 180, legs, face, scale={"meadow_epic": 0.5, "meadow_rare": 0.6}.get(name, 0.75), name=name, y=0.3)
        else:
            s.player(at(x=x, y=0.4, z=z + 1, yaw=180), {**SCARED, **{j: RUN[j] for j in ("LegL", "KneeL", "LegR", "KneeR")}}, "panic", floats=True)
            s.beast("meadow_epic", at(x=x - 1.5, y=0.6, z=z - 8, yaw=172, scale=1.5), None, ("Run", 0.3))
        if place == "swamp":
            held(s, x + 5.5, z - 6, 176, RUN, "alert", scale=0.7, name="meadow_common", y=0.2, look="explorer")
        key(s, (x - 4, 7, z + 11), (x, 3.5, z), 900)
        yield s, {"eye": (x, 3.1, z + 11.5), "to": (x, 4.1, z), "lens": 27}


def D15():
    x = -23
    for k in (0, 1):
        s = world("base")
        herd = [("meadow_epic", None, "Walk", 0.3, 6.5, 17, 172), ("meadow_rare", "Golden", "Idle", 0.2, 1.4, 11.5, 196), ("meadow_uncommon", None, "Idle", 0.5, 9.6, 8.2, 168),
                ("meadow_common", None, "Walk", 0.4, 5.2, 7.2, 188), ("meadow_rare", None, "Walk", 0.2, -0.6, 19.5, 178), ("meadow_common", "Crystal", "Idle", 0.1, -0.6, 6.0, 205),
                ("meadow_epic", "Crystal", "Idle", 0.3, -9.6, 18, 196), ("meadow_uncommon", "Golden", "Idle", 0.9, -4.6, 13.5, 190)]  # fmt: skip
        for name, kind, clip, seconds, a, z, yaw in herd:
            s.beast(name, at(x=x + a, y=0.1, z=z, yaw=yaw + 180, scale=1.15), kind, (clip, seconds + 0.2 * k), strength=1.2)
        s.player(at(x=x - 6.0, y=1.0 - 0.6 * k, z=4.4, yaw=-14), CHEER, "joy", floats=True)
        s.player(at(x=x + 8.6, y=0.4 + 0.6 * k, z=4.0, yaw=16), CHEER, "joy", "explorer", floats=True)
        key(s, (x - 2, 9, -12), (x - 1, 3, 6), 1100)
        yield s, {"eye": (x + 0.2, (3.2, 9.5)[k], (-10, -14)[k]), "to": (x + 0.4, (4.6, 4.0)[k], 14), "lens": 28}


GIANT = (-88.0, -222.0)


def D16():
    for share in (0.0, 0.45, 1.0):
        s, (x, z) = world(spot=(-75.0, -227.0), room=18), (-75.0, -227.0)
        held(s, x, z, -90, CARRY, "relief", bubble=0.4)
        if share:
            giant_eyes(s, share)
        key(s, (x + 9, 7, z - 5), (x, 4.5, z), 350)
        yield s, {"eye": (-59, 6.5, -221), "to": (-100, 11.5, -222), "lens": 20}


def D17():
    s, (x, z) = world(spot=GIANT, room=9), GIANT
    s.player(at(x=x + 8, z=z, yaw=90), {**SHUSH, "Head": (28, 0, 5)}, "shush")
    key(s, (x - 3, 10, z + 4), (x + 8, 4, z), 700)
    yield s, {"eye": (-95, 16, z - 3), "to": (x + 8, 3.4, z), "lens": 34}


def D18():
    for k in (0, 1):
        s, (x, z) = world(spot=(-72.0, -222.0), room=16), (-74.0, -224.0)
        giant_eyes(s, 0.8 - 0.2 * k)
        s.player(at(x=x + 1 - 1.6 * k, y=0.5 + 1.0 * k, z=z, yaw=-90), PULLED, "panic", floats=True)
        leaves(s, (x + 2, 8, z), (12, 8, 14), 34 + 30 * k, seed=5 + k, size=0.5)
        key(s, (x + 9, 5, z - 5), (x, 4.5, z), 500)
        yield s, {"eye": (x + 15 - 2 * k, 7.0, -219), "to": (-100, 12.5, -222), "lens": 21, "roll": 4 + 5 * k}


def D19():
    s = world()
    giant_eyes(s, 0.12)
    leaves(s, (-66, 20, -212), (32, 15, 30), 220, seed=9, size=0.8)
    yield s, {"eye": (-28, 30, -200), "to": (-108, 13, -223), "lens": 24}


def D20():
    for size in (0.35, 0.65, 0.95):
        s, x, z = world(spot=C), C[0], C[1]
        held(s, x, z, 180, CARRY, "slowly", bubble=size)
        leaves(s, (x, 5.9, z + 0.2), (1.1, 0.5, 0.8), 16, seed=2, size=0.24)
        leaves(s, (x, 3.6, z + 1.0), (1.5, 0.7, 0.4), 14, seed=6, size=0.24)
        key(s, (x - 4, 7, z + 9), (x, 4.6, z))
        yield s, {"eye": (x + 0.4, 3.9, z + 9.4), "to": (x + 0.7, 3.7, z), "lens": 36}


SHOTS = {f"D{n}": globals()[f"D{n}"] for n in range(1, 21)}
NIGHTS = {f"{k}n": (lambda k=k: SHOTS[k](night=True)) for k in ("D3", "D9", "D10", "D12")}


def main(names: list[str], shots: dict) -> None:
    jobs = []
    for name in names or shots:
        for k, (scene, camera) in enumerate(shots[name]()):
            folder = OUT / "scenes" / f"{name}-{k}"
            folder.mkdir(parents=True, exist_ok=True)
            np.savez(folder / "meshes.npz", **scene.meshes)
            tile().save(folder / "stud.png")
            camera = {n: [float(v) for v in m] if n in ("eye", "to") else m for n, m in camera.items()}
            shot = {"size": SIZE, "camera": camera, "out": str(OUT / "stills" / f"{name}-{k}.png"), "glow_out": str(folder / "glow.png")}
            shot |= camera
            spec = {"meshes": str(folder / "meshes.npz"), "texture": str(folder / "stud.png"), "objects": scene.objects, "bubbles": scene.bubbles, "lamps": scene.lamps, "sky": scene.sky, "samples": 0, "size": SIZE, "shots": [shot], **scene.more}
            (folder / "scene.json").write_text(json.dumps(spec), encoding="utf-8")
            jobs.append(str(folder / "scene.json"))
        print(name, "staged", flush=True)
    (OUT / "stills").mkdir(exist_ok=True)
    (OUT / "jobs.json").write_text(json.dumps(jobs))


if __name__ == "__main__":
    main(sys.argv[1:], {**SHOTS, **NIGHTS})
