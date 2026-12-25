"""The other version of the script, to choose between the two: 28 shots tied by one dandelion seed (list `dandelion` of shots.json).
It uses the stage of the first one. py -X utf8 assets/trailer/previs/dandelion.py [shots...]"""

import sys

import numpy as np
from stage import (
    C, CARRY, GIANT, OVER, PULLED, RUN, SCARED, SHUSH, TIPTOE,
    D2, D3, D4, D6, D15, D19, at, flat, giant_eyes, held, key, leaves, main, on_head, orb, patch, toward, world,
)  # fmt: skip
from kit import asleep, fiche_of  # stage.py says where it is

ARMS_UP = {k: v for k, v in OVER.items() if k[:3] in ("Arm", "Elb")}
KNEEL = {"Hips": (-16, 0, 0), "Chest": (-14, 0, 0), "Head": (26, 0, 0), "LegL": (100, 0, -6), "KneeL": (-96, 0, 0), "LegR": (10, 0, 6), "KneeR": (-100, 0, 0), "ArmL": (20, 0, -18), "ArmR": (20, 0, 18)}
UP = {**ARMS_UP, "Head": (0, 0, 0)}


def seed(scene, spot, size=0.5, lean=0.0, name="seed"):
    """The dandelion seed: its fan of hairs, its stalk and the brown grain that hangs from it."""
    spot, side = np.array(spot, float), np.array((np.cos(lean), np.sin(lean), 0))
    up = np.array((-np.sin(lean), np.cos(lean), 0))
    root = spot + up * size * 0.2
    flat(scene, f"{name}.stalk", [root - side * size * 0.02, root + side * size * 0.02, spot - up * size * 0.7 + side * size * 0.02, spot - up * size * 0.7 - side * size * 0.02], "#fffdf2")
    orb(scene, f"{name}.grain", spot - up * size * 0.8, np.array((0.05, 0.14, 0.05)) * size, "#8a5a2c")
    for i in range(15):
        a, b = i * 2.4, 0.35 + 0.95 * (i % 5) / 4
        end = root + (side * np.cos(a) * np.sin(b) + up * np.cos(b) + np.array((0, 0, 1)) * np.sin(a) * np.sin(b)) * size * 0.8
        flat(scene, f"{name}.{i}", [root, end + side * size * 0.05, end + up * size * 0.07, end - side * size * 0.05], "#ffffff")


def puff(scene, start, end, count=7):
    """Breath, white and in sight."""
    start, end = np.array(start, float), np.array(end, float)
    for i in range(count):
        t = i / (count - 1)
        orb(scene, f"puff{i}", start + (end - start) * t + np.array((0, 0.1 * np.sin(5 * i), 0)), 0.06 + 0.17 * t, "#ffffff")


def specks(scene, middle, spread, count, color, long, wide, lean=0.3, seed_=1):
    """Rain, sand, snow or ash."""
    rng = np.random.default_rng(seed_)
    for i in range(count):
        c = np.array(middle) + rng.uniform(-1, 1, 3) * spread
        down, side = np.array((lean, -1, 0)) / np.hypot(lean, 1) * long / 2, np.array((1, lean, 0)) / np.hypot(lean, 1) * wide / 2
        flat(scene, f"speck{i}", [c - down - side, c - down + side, c + down + side, c + down - side], color)


def beast_eye(scene, where, camera, share=1.0, size=0.34, name="meadow_epic"):
    """The eye that the sleeping mesh does not have: on the side of the head that the camera sees."""
    head = where @ asleep.matrices(fiche_of(name))["Head"]
    spots = [(head @ np.array((s * 0.95, 3.29, -3.2, 1.0)))[:3] for s in (-1, 1)]
    spot = min(spots, key=lambda p: np.linalg.norm(p - camera))
    ahead = (camera - spot) / np.linalg.norm(camera - spot)
    right = np.cross((0, 1, 0), ahead)
    right /= np.linalg.norm(right)
    up, scale = np.cross(ahead, right), np.linalg.norm(where[:3, 0]) * size
    for depth, (a, b, color) in enumerate(((1.25, 1.2, "#0b1420"), (1.0, 0.95, "#37d3ff"), (0.24, 0.8, "#06101a"))):
        middle = spot + ahead * (0.35 * scale / size * 0.6 + 0.02 * depth)
        ring = [middle + (right * a * np.cos(t) + up * b * share * np.sin(t)) * scale for t in np.linspace(0, 2 * np.pi, 28, endpoint=False)]
        flat(scene, f"beasteye{depth}", ring, color, "glow" if depth == 1 else "beast", **({"strength": 1.5} if depth == 1 else {}))
    return spot


def overhead(scene, x, z, yaw, legs, face, beast="meadow_epic", scale=0.95, y=0.0, turn=90, more=None):
    scene.player(at(x=x, y=y, z=z, yaw=yaw), {**legs, **UP, **(more or {})}, face, floats=y > 0)
    scene.beast(beast, at(x=x, y=y + 6.0, z=z, yaw=turn, scale=scale))


def nose_to_nose(leafy):
    for size in (0.3, 0.55, 0.8, 0.0) if leafy else (0.3, 0.55, 0.8):
        s = world(spot=C)
        where = at(x=C[0] + 2, y=2.4, z=C[1], yaw=128, scale=1.3)  # up to the face: the picture does not show the ground
        s.beast("meadow_epic", where)
        n = s.snout("meadow_epic", where)
        x, z = n[0] - 2.0, n[2] + 0.2
        s.player(at(x=x, z=z, yaw=toward(0.55, 1)), KNEEL, "slowly" if size < 0.5 else "squashed")
        if size:
            s.bubble(n + (-0.35 - size * 0.55, 0.25, 1.25), size)
        if leafy:
            leaves(s, (x, 5.2, z + 0.9), (0.9, 0.7, 0.5), 18, seed=2, size=0.2)
            leaves(s, (x, 2.6, z + 1.0), (1.2, 0.7, 0.4), 10, seed=6, size=0.2)
        key(s, (x - 3, 6, z + 8), (x, 3, z))
        yield s, {"eye": (x + 1.6, 4.1, z + 8.4), "to": (x + 1.9, 4.1, z), "lens": 37}


def T1():
    yield from nose_to_nose(False)


def T6():
    for k in range(3):
        s, x, z = world(spot=(C[0] - 4, C[1])), C[0] + 2 - k * 2.4, C[1]
        overhead(s, x, z, 90, {**TIPTOE[k % 2]}, "calm", scale=0.8)
        dozer = at(x=C[0] - 8, z=z + 1.0, yaw=150, scale=1.25)
        s.beast("meadow_uncommon", dozer)
        top = s.snout("meadow_uncommon", dozer) + (0.2, 1.6, 0)
        if k:
            seed(s, top + (0.9 * k, 1.4 * k, 0.5), 0.75, -0.3 * k)
        key(s, (x - 3, 7, z + 10), (x, 3, z))
        yield s, {"eye": (C[0] - 4, 3.6, z + 14.5), "to": (C[0] - 3.6, 4.3, z), "lens": 27}


def T7():
    for k in (0, 1):
        s, x, z = world(spot=C), C[0], C[1]
        overhead(s, x, z, 180, {}, "crosseyed" if k else "alert")
        seed(s, (x + 0.5 * (1 - k), 4.72 + 0.75 * (1 - k), z + 0.98), 0.36, 0.5 - 0.4 * k)
        key(s, (x - 3, 5, z + 7), (x, 4.6, z))
        yield s, {"eye": (x, 4.75, z + 4.2), "to": (x, 4.72, z), "lens": 56}


def T8():
    for k, face in enumerate(("crosseyed", "effort", "panic")):
        s, x, z = world(spot=C), C[0], C[1]
        overhead(s, x, z, 180, {}, face, more={"Head": (4 + 6 * k, 0, 0), "Chest": (3 * k, 0, 0)})
        seed(s, (x, 4.68, z + 0.98 - 0.1 * k), 0.32, 0.1)
        key(s, (x - 3, 5, z + 7), (x, 4.6, z))
        yield s, {"eye": (x, 4.7, z + 5.6), "to": (x, 4.85, z), "lens": (32, 44, 60)[k]}


def T9():
    s, x, z = world(spot=C), C[0], C[1]
    s.player(at(x=x, z=z, yaw=180), {**UP, "Head": (12, 0, 0)}, "panic")
    seed(s, (x, 4.7, z + 0.95), 0.32, 0.1)
    key(s, (x + 2, 4, z + 7), (x, 4.6, z))
    yield s, {"eye": (x, 5.6, z + 4.4), "to": (x, 4.75, z), "lens": 34}


def still(face, head, awake):
    s, x, z = world(spot=C), C[0], C[1]
    pose = {**CARRY, "Head": head}
    held(s, x, z, 180, pose, face, up=1.7 if not awake else 1.35)
    eye = np.array((x, 4.2, z + 16.0))
    if awake:
        beast_eye(s, at(x=x, y=1.35, z=z + 1.75, yaw=270, scale=0.46), eye, 1.0, 0.75)
    key(s, (x - 6, 9, z + 12), (x, 3, z), 420)
    return s, {"eye": eye, "to": (x, 4.0, z), "lens": 34}


def T10():
    yield still("slowly", (-22, 0, 0), False)
    yield still("slowly", (-22, 14, 0), False)


def T11():
    for k in (0, 1):
        s, x, z = world(spot=C), C[0], C[1]
        held(s, x, z, 180, {**CARRY, "Head": (4, -18, 0)}, "blowing", up=0.9)
        puff(s, (x + 0.35, 4.45, z + 1.0), (x + 1.5 + 0.5 * k, 4.75 + 0.2 * k, z + 1.5))
        seed(s, (x + 1.9 + 0.7 * k, 5.1 + 0.35 * k, z + 1.3), 0.5, -0.4 - 0.3 * k)
        key(s, (x - 4, 7, z + 8), (x, 4.6, z))
        yield s, {"eye": (x + 0.5, 4.6, z + 6.2), "to": (x + 0.8, 4.9, z), "lens": 42}


def T12():
    for k in range(3):
        s, x, z = world(spot=C), C[0], C[1]
        s.player(at(x=x, z=z, yaw=180), CARRY, "alert")
        where = at(x=x, y=1.9, z=z + 1.75, yaw=242, scale=0.55)
        s.beast("meadow_epic", where)
        n = s.snout("meadow_epic", where)
        middle = n + (0.25, 0.45, 0.75)
        if k < 2:
            s.bubble(middle, (0.75, 0.9)[k])
            seed(s, middle + ((0.9, 1.75, 0.2), (0.45, 1.2, 0.3))[k], 0.5, (-0.6, -0.2)[k])
        else:
            rng = np.random.default_rng(4)
            for _ in range(14):
                s.bubble(middle + rng.normal(size=3) * 0.55, float(rng.uniform(0.04, 0.11)))
            seed(s, middle + (0.3, 0.7, 0.3), 0.5, 0.5)
        key(s, n + (-4, 4, 7), n)
        yield s, {"eye": n + (1.1, 0.9, 5.4), "to": n + (0.1, 1.35, 0), "lens": 36}


def T13():
    for share in (0.12, 1.0):
        s = world(spot=C)
        where = at(x=C[0], z=C[1], yaw=222, scale=1.25)
        s.beast("meadow_epic", where)
        spot = beast_eye(s, where, np.array((C[0] + 3, 4.0, C[1] + 14)), share)
        eye = spot + (np.array((C[0] + 3, 4.0, C[1] + 14)) - spot) * 0.42
        key(s, eye + (-3, 3, 0), spot)
        yield s, {"eye": eye, "to": spot, "lens": 58}


def T14():
    yield still("frozen_aside", (0, 0, 0), True)
    yield still("frozen", (0, 0, 0), True)


def T15():
    for k in range(3):
        s, x, z = world(spot=C, room=20), C[0], C[1]
        if k < 2:
            s.player(at(x=x + 2.6 + k, y=0.8 + 1.7 * k, z=z - 1 - 2 * k, yaw=188, roll=(-25, 50)[k]), SCARED, "panic", floats=True)
            s.beast("meadow_epic", at(x=x - 2.6 + k * 0.9, y=0.4 + 1.2 * k, z=z + 1 + 3.4 * k, yaw=168, scale=1.25, pitch=(18, 6)[k]), None, ("Awake", 0.9) if k == 0 else ("Run", 0.15))
        else:  # a slipper is all that stays
            orb(s, "slipper", (x + 1.4, 0.55, z + 4.2), (0.55, 0.42, 0.95), "#ffffff")
            for i in (-1, 1):
                flat(s, f"ear{i}", [(x + 1.4 + i * 0.25, 0.9, z + 4.6), (x + 1.4 + i * 0.5, 1.5, z + 4.4), (x + 1.4 + i * 0.42, 2.0, z + 4.2), (x + 1.4 + i * 0.12, 1.5, z + 4.5)], "#ff9fc0")
                orb(s, f"look{i}", (x + 1.4 + i * 0.2, 0.65, z + 5.08), 0.07, "#1a1a1a")
        key(s, (x, 3, z + 13), (x, 4, z), 500)
        yield s, {"eye": (x + 0.6, 0.8, z + 11), "to": (x + 0.2, (4.4, 4.4, 2.6)[k], z), "lens": 19, "roll": (-5, 7, 0)[k]}


# As big as each may be over the head without leaving the picture: about seven studs from nose to tail.
HEAVY = {"meadow_common": 1.0, "swamp_rare": 0.95, "canyon_epic": 0.68, "frost_rare": 0.92, "volcano_rare": 0.85}


def world_of(index):
    place, beast, face = (("meadow", "meadow_common", "effort"), ("swamp", "swamp_rare", "alert"), ("canyon", "canyon_epic", "slowly"), ("frost", "frost_rare", "effort"), ("volcano", "volcano_rare", "panic"))[index]
    spot = (6.0, -96.0) if place == "meadow" else (-14.5, -92.0)
    s, (x, z) = world(place, spot, 12), spot
    legs = RUN if index % 2 == 0 else {**RUN, "LegL": RUN["LegR"], "KneeL": RUN["KneeR"], "LegR": RUN["LegL"], "KneeR": RUN["KneeL"]}
    overhead(s, x, z, 180, {**legs, "Hips": (0, 0, 0), "Chest": (0, 0, 0)}, face, beast, HEAVY[beast], y=0.3)
    front = (x, 5, z + 4)
    if place == "swamp":
        s.player(at(x=x - 6, y=0.3, z=z - 6, yaw=184), {**RUN, **UP}, "alert", "explorer", floats=True)
        s.beast("meadow_common", at(x=x - 6, y=6.3, z=z - 6, yaw=90))
        specks(s, front, (9, 5, 4), 90, "#cfe9ff", 1.3, 0.04)
    elif place == "canyon":
        specks(s, front, (9, 5, 4), 110, "#ffd58a", 1.5, 0.07, lean=4)
    elif place == "frost":
        specks(s, front, (9, 5, 4), 130, "#ffffff", 0.16, 0.16)
        flat(s, "icicle", [(x - 0.12, 4.95, z + 0.8), (x + 0.12, 4.95, z + 0.8), (x, 4.35, z + 0.85)], "#bff0ff")
    elif place == "volcano":
        specks(s, front, (9, 5, 4), 90, "#3a3034", 0.16, 0.14)
        for i in range(5):
            orb(s, f"smoke{i}", (x - 1.1 + 0.1 * i, 5.4 + 0.35 * i, z + 0.3), 0.12 + 0.05 * i, "#55505a")
    key(s, (x - 4, 7, z + 11), (x, 3.5, z), 450)
    yield s, {"eye": (x, 3.4, z + 12.5), "to": (x, 4.9, z), "lens": 24 * 1.03**index}


def T21():
    for s, camera in D15():
        rng = np.random.default_rng(3)
        for i in range(16):
            orb(s, f"coin{i}", (-23 + rng.uniform(-9, 9), rng.uniform(3.5, 7.5), rng.uniform(3, 14)), (0.32, 0.32, 0.08), "#ffc928", "glow", strength=0.9)
        yield s, camera


def T22():
    for share in (0.0, 0.5, 1.0):
        s, (x, z) = world(spot=(-75.0, -227.0), room=18), (-75.0, -227.0)
        held(s, x, z, -90, CARRY, "relief", bubble=0.4)
        if share:
            giant_eyes(s, share)
        key(s, (x + 9, 7, z - 5), (x, 4.5, z), 350)
        yield s, {"eye": (-59, 6.5, -221), "to": (-100, 11.5, -222), "lens": 20}


def T23():
    for k in (0, 1):
        s, (x, z) = world(spot=GIANT, room=9), GIANT
        giant_eyes(s, 0.9, True)
        s.player(at(x=x + 10, z=z, yaw=-90 if k == 0 else 90), CARRY if k == 0 else {**SHUSH, "Head": (28, 0, 5)}, "shush")
        if k:
            seed(s, (x + 1, 14, z - 1), 1.5, 0.3)
        key(s, (x - 1, 10, z + 4), (x + 10, 4, z), 600)
        yield s, {"eye": (-107, 30, -241), "to": (x + 7, 5.0, z - 1), "lens": 30}


def T24():
    for k in range(3):
        s, _ = world(spot=GIANT, room=9), 0
        giant_eyes(s, 0.8, True)
        y, z = ((17.5, -213.0), (14.5, -215.5), (12.6, -217.6))[k]
        seed(s, (on_head(y, z, (4, 3, 1.2)[k]), y, z), 2.2, 0)
        key(s, (-80, 16, -215), (-98, 13, -220), 1500)
        yield s, {"eye": (-79, 13.5, -221), "to": (-98, 13.8, -222), "lens": 30}


def T25():
    for k in range(3):
        s, (x, z) = world(spot=(-72.0, -222.0), room=16), (-76.0, -224.0)
        giant_eyes(s, 0.8 - 0.2 * k)
        s.player(at(x=x + 2 - 1.4 * k, y=0.5 + 0.9 * k, z=z, yaw=-90, roll=(0, 8, 18)[k]), PULLED, "panic", floats=True)
        leaves(s, (x + 2, 8, z), (12, 8, 14), 30 + 25 * k, seed=5 + k, size=0.5)
        key(s, (x + 9, 5, z - 5), (x, 4.5, z), 350)
        yield s, {"eye": (x + 16 - k, 7.0, -219), "to": (-100, 12.5, -222), "lens": 21, "roll": 2 + 3 * k}


def T26():
    for k in (0, 1):
        s = world(spot=GIANT, room=30)
        for n, z in enumerate((-229.5, -214.5)):  # its eyes, shut tight: > <
            flat(s, f"lid{n}", [(-101.5, 20.5 + 5.4 * np.sin(t), z + 6.0 * np.cos(t)) for t in np.linspace(0, 2 * np.pi, 28, endpoint=False)], "#b8956e")
            way = 1 if n else -1
            for i, end in enumerate((23.6, 17.4)):
                a, b = np.array((20.5, z - way * 3.4)), np.array((end, z + way * 3.6))
                off = np.array((0.75, 0))
                flat(s, f"shut{n}.{i}", [(-101.2, *p) for p in (a - off, a + off, b + off, b - off)], "#17110d")
        patch(s, "mouth", 6.6, -222, 4.4 + 0.5 * k, 8.4, "#2a0f0d", 3.0)
        patch(s, "tongue", 4.6, -222, 1.9, 5.0, "#d9564a", 3.5)
        spot = ((-80, 9.5, -215), (-70.5, 11.5, -217))[k]
        s.player(at(x=spot[0], y=spot[1] - 3, z=spot[2], yaw=-90, roll=(35, 70)[k], pitch=20), SCARED, "panic", floats=True)
        leaves(s, (-80, 13, -221), (14, 10, 18), 110, seed=11 + k, size=0.55)
        key(s, (-66, 18, -212), (-95, 13, -221), 5000)
        yield s, {"eye": (-61 + 2 * k, 11.5, -222), "to": (-100, 14.0, -222), "lens": (24, 28)[k], "roll": 5 * k}


def T28():
    yield from nose_to_nose(True)


SHOTS = {
    "T1": T1, "T2": D2, "T3": D3, "T4": D4, "T5": D6, "T6": T6, "T7": T7, "T8": T8, "T9": T9, "T10": T10, "T11": T11, "T12": T12, "T13": T13, "T14": T14,
    "T15": T15, **{f"T{16 + i}": (lambda i=i: world_of(i)) for i in range(5)}, "T21": T21, "T22": T22, "T23": T23, "T24": T24, "T25": T25, "T26": T26,
    "T27": D19, "T28": T28,
}  # fmt: skip

if __name__ == "__main__":
    main(sys.argv[1:], SHOTS)
