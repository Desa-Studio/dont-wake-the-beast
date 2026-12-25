"""Checks the acting with numbers and draws it with boxes: no Blender. py -B -X utf8 assets/trailer/act/check.py [sheet.png]"""

import json
import sys
from pathlib import Path

import moves as m
import numpy as np

L1 = Path("D:/desa-studio-trabajo/tanda1/v2/previs/l1/assets/page/make")
bad = []


def expect(name, value, limit, what):
    ok = value <= limit
    print(f"  {'ok ' if ok else 'BAD'} {what}: {value:.3f} (at most {limit})")
    if not ok:
        bad.append(f"{name}: {what}")


def same_bones():
    """The pieces are where the players of L1 have theirs."""
    sys.path.insert(0, str(L1))
    import hero

    print("skeleton of L1")
    rng, worst = np.random.default_rng(2), 0.0
    for _ in range(12):
        pose = {j: tuple(rng.uniform(-70, 70, 3)) for j in m.JOINTS}
        theirs, ours = hero.skeleton(pose), m.pieces(m.flat(pose)[None])
        zero = theirs["Hips"][:3, 3] - ours["Hips"][1][0]
        for j in m.JOINTS:
            worst = max(worst, np.abs(theirs[j][:3, 3] - ours[j][1][0] - zero).max(), np.abs(theirs[j][:3, :3] - ours[j][0][0]).max())
    expect("skeleton", worst, 0.001, "farthest piece, in studs")


def judge(name, take):
    print(name)
    ends = m.soles(take.pieces())
    n, air = len(take.t), np.array([leg == "" for leg in m.said(take.t, take.legs)])
    expect(name, abs((n - 1) / m.FPS / m.BEAT - take.beats), 0.05, "beats out of its length")
    expect(name, m.GROUND - ends[:, :, 1].min(), 0.02, "deepest sole under the ground")
    expect(name, (ends[~air][:, :, 1].min(1) - m.GROUND).max(), 0.25, "highest the lowest sole gets while on foot")
    slide, carrying = 0.0, m.said(take.t, take.legs)
    for i in range(1, n):
        if carrying[i] and carrying[i] == carrying[i - 1]:
            k = 0 if carrying[i] == "L" else 2
            slide = max(slide, np.linalg.norm((ends[i, k] - ends[i - 1, k])[[0, 2]]))
    expect(name, slide, 0.01, "slide of the toe that carries, in a frame")
    if name in ("lift", "heave"):
        expect(name, np.ptp(ends[:, [0, 2]][:, :, [0, 2]], axis=0).max(), 0.35, "either foot out of its place")
    made = take.pieces()
    whole = np.stack([made[j][1] for j in ("Hips", "Head")], 1)
    fast = 1.6 if name.startswith("flee") else 1.0 if name in ("run", "chased") else 0.8
    expect(name, np.linalg.norm(np.diff(whole, axis=0), axis=2).max(), fast, "biggest jump of the body in a frame")
    limit = {"run": 75, "chased": 75, "flee": 75, "flee_up": 75, "lift": 45, "heave": 45, "shush": 45, "shush_short": 45, "shush_up": 45}.get(name, 34)  # a knee on tiptoe goes this fast, and it looked well moving
    expect(name, np.abs(np.diff(take.rows, axis=0)).max(), limit, "fastest joint, degrees in a frame")
    if take.load is not None:
        hands = (made["HandL"][1] + made["HandR"][1]) / 2
        since = take.t > take.marks.get("held", take.marks.get("pull", -1) + 0.7)
        expect(name, np.linalg.norm(take.load[since, :3] - hands[since], axis=1).max(), 1.35, "from the hands to the beast")
        expect(name, np.abs(np.diff(take.load[:, :3], axis=0)).max(), 1.3 if name == "heave" else 0.95, "biggest jump of the beast in a frame")
    if name == "heave":  # from the first tug on, the hands are on her: on the side of her rump, or under her belly
        since = take.t > 0.72
        local = np.einsum("nji,nj->ni", m.turned(take.load[:, 3:]), hands - take.load[:, :3])[since]
        expect(name, np.abs(np.clip(local[:, 2], -4.1, 4.1) - local[:, 2]).max(), 0.35, "from the hands to the end of the beast")
        expect(name, np.maximum(-local[:, 1] - 0.6, local[:, 1] - 1.7).max(), 0, "from the hands to her side or belly")
        expect(name, np.abs(np.diff(take.load[:, 3])).max(), 14, "quickest turn of the beast, in degrees")
    if name in ("run", "chased"):
        expect(name, np.abs(take.rows[0] - take.rows[-1]).max(), 0.5, "degrees between its first pose and its last")
    if take.finger.any():
        turn, middle = made["Head"][0][-1], made["Head"][1][-1]
        mouth = middle + turn @ np.array((0, -0.25, -0.62))
        tip = made["HandR"][1][-1] + made["HandR"][0][-1] @ np.array((-0.43, -0.76, -0.35))
        expect(name, np.linalg.norm(tip - mouth), 0.75, "from the tip of the finger to the mouth")
    if name.startswith("frozen") or name == "caught":
        expect(name, np.abs(np.diff(take.rows, axis=0)).max(), 0, "movement of who must not move")


def beats_of_the_plan():
    plan = json.loads((Path(__file__).parents[1] / "shots.json").read_text(encoding="utf8"))
    print("against shots.json")
    length = {s["id"]: s["beats"] for part in ("second", "dandelion") for s in plan[part]}
    for shots, name in ((("D3",), "shush"), (("T3",), "shush_short"), (("D6", "T5"), "lift"), (("D7",), "sneak_cradle"), (("T6",), "sneak_up"), (("T14",), "frozen"), (("D10",), "frozen_long"), (("D13", "T15"), "flee"), (("T16", "T17", "T18", "T19", "T20"), "run")):
        for shot in shots:
            expect(name, abs(m.TAKES[name]().beats - length[shot]), 0, f"beats of difference with {shot}")


def eyes():
    print("the Giant")
    for which, beats in (("wake", 4), ("wake", 3), ("stare", 2), ("inhale", 3), ("sneeze", 2)):
        g = m.giant(which, beats)
        o = g["open"]
        print(f"   {which:7}{beats} open", " ".join(f"{v:.1f}" for v in o[::4]))
        if which == "wake":
            expect(which, o[g["t"] < beats / 2].max(), 0, "open before its time")
            expect(which, 1 - o[-1], 0.05, "short of wide open at the end")


SIZE = {"Hips": (2, 0.4, 1), "Chest": (2, 1.6, 1), "Head": (1.2, 1.2, 1.2), "Arm": (1, 1.17, 1), "Elbow": (1, 1.05, 1), "Hand": (1, 0.3, 1), "Leg": (1, 1.2, 1), "Knee": (1, 1.2, 1), "Foot": (1, 0.35, 1.3)}
TONE = {"Hips": "#4a5fd6", "Chest": "#4a5fd6", "Head": "#f6c79b", "Arm": "#6f82ea", "Elbow": "#6f82ea", "Hand": "#f6c79b", "Leg": "#3a4cb4", "Knee": "#3a4cb4", "Foot": "#ffffff"}


def sheet(out):
    from PIL import Image, ImageColor, ImageDraw

    many, w, h, unit = 10, 190, 190, 17
    picture = Image.new("RGB", (many * w, len(m.TAKES) * h), "#dfe6ee")
    pen = ImageDraw.Draw(picture)
    view = np.array(((0.45, 0, -0.893), (-0.16, 0.984, -0.08), (0.879, 0.179, 0.443)))  # from its left and a little before it
    for row, (name, make) in enumerate(m.TAKES.items()):
        take = make()
        made = take.pieces()
        for column, i in enumerate(np.linspace(0, len(take.t) - 1, many).round().astype(int)):
            center = np.array((take.root[i, 0], 0, take.root[i, 2]))
            boxes = [(made[j][0][i], made[j][1][i], SIZE[j if j in SIZE else j[:-1]], TONE[j if j in TONE else j[:-1]]) for j in m.JOINTS]
            if take.load is not None:
                turn = m.turned(take.load[i, 3:])
                boxes.append((turn, take.load[i, :3] + turn @ np.array((0, 1.5, 0)), (2.8, 3.0, 5.6), "#3b3b42"))
            head = made["Head"]
            boxes.append((head[0][i], head[1][i] + head[0][i] @ np.array((0, 0, -0.62)), (0.8, 0.5, 0.05), "#222222"))
            sides = []
            for turn, middle, size, tone in boxes:
                for axis in range(3):
                    for sign in (-1, 1):
                        a, b = [k for k in range(3) if k != axis]
                        ring = []
                        for p, q in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                            c = np.zeros(3)
                            c[axis], c[a], c[b] = sign * size[axis] / 2, p * size[a] / 2, q * size[b] / 2
                            ring.append(view @ (middle + turn @ c - center))
                        normal = view @ turn[:, axis] * sign
                        if normal[2] > 0:
                            light = 0.62 + 0.38 * max(normal[1] * 0.7 + normal[2] * 0.5, 0)
                            sides.append((np.mean([v[2] for v in ring]), ring, tuple(int(v * light) for v in ImageColor.getrgb(tone))))
            x0, y0 = column * w + w * 0.5, row * h + h * 0.86
            pen.line((column * w, y0, column * w + w, y0), fill="#9fb58f", width=2)
            for _, ring, color in sorted(sides, key=lambda s: s[0]):
                pen.polygon([(x0 + v[0] * unit, y0 - v[1] * unit) for v in ring], fill=color, outline="#20242c")
            pen.text((column * w + 5, row * h + 4), f"{name} {take.t[i]:.1f} {take.face[i]}{' +dedo' if take.finger[i] else ''}", fill="#20242c")
    picture.save(out)


same_bones()
for name, make in m.TAKES.items():
    judge(name, make())
beats_of_the_plan()
eyes()
if len(sys.argv) > 1:
    sheet(sys.argv[1])
print("ALL OK" if not bad else "BAD: " + "; ".join(bad))
sys.exit(bool(bad))
