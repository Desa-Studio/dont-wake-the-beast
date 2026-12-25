"""Takes from the game what night.py needs: the eyes of the Bull, cube by cube (Config/GiantEyes and Rules/GiantEyeRules), and the Thundernap
awake and running, frame by frame. Writes giant.npz and awake.npz in v2/escena. py -B -X utf8 assets/trailer/act/prep.py"""

import re
import sys
from pathlib import Path

import numpy as np

OUT, ROOT = Path("D:/desa-studio-trabajo/tanda1/v2/escena"), Path(__file__).resolve().parents[3]
sys.path.insert(0, "D:/desa-studio-trabajo/tanda1/v2/previs/l1/assets/page/make")
from kit import beast_meshes, clips, fiche_of  # noqa: E402

DIGITS, MARKED = "0123456789abcdef", "ghijklmnopqrstuv"
ROLES = ("none", "White", "Iris", "Slit", "Glint", "Rim", "Skin")
NEARER = 60  # the map of this set lies so many studs nearer than the one of the game


def back(rows, i, j):
    letter = rows[i][j] if 0 <= i < len(rows) and 0 <= j < len(rows[i]) else "."
    for kind, letters in enumerate((DIGITS, MARKED)):
        if letter in letters:
            return letters.index(letter), bool(kind)
    return None, False


def role(across, up, marked, half, opened):
    """GiantEyeRules.roleOf, as it is."""
    if opened <= 0:
        return 0
    tall = half[1] * opened
    v = up + (half[1] - tall) * 0.25
    if (across / half[0]) ** 2 + (v / max(tall, 0.6)) ** 2 <= 1:
        iris = half[1] * 0.72
        if across**2 + v**2 > iris**2:
            return 1
        if abs(across) <= 0.6 and abs(v) <= iris * 0.9:
            return 3
        return 4 if -2.1 <= across <= -0.9 and 0.9 <= v <= 2.1 and opened > 0.6 else 2
    if (across / (half[0] + 1.1)) ** 2 + (v / (tall + 1.1)) ** 2 <= 1:
        return 5
    return 6 if marked else 0


def giant():
    text = (ROOT / "src/shared/Config/GiantEyes.luau").read_text(encoding="utf8")
    text = text[text.index("\tBull = {") :]
    text = text[: text.index("\n\t},")]
    spots, sizes, roles = [], [], []
    for part in text.split("Front = ")[1:]:
        number = lambda name: float(re.search(name + r" = (-?[\d.]+)", part)[1])  # noqa: E731, B023
        pair = lambda name: tuple(map(float, re.search(name + r" = Vector2.new\((-?[\d.]+), (-?[\d.]+)\)", part).groups()))  # noqa: E731, B023
        middle, half, rows = pair("Middle"), pair("Half"), re.findall(r'"([.0-9a-v]{17})"', part)
        for i, row in enumerate(rows):
            for j in range(len(row)):
                far, marked = back(rows, i, j)
                if far is None:
                    continue
                sides = [back(rows, a, b)[0] for a, b in ((i - 1, j), (i + 1, j), (i, j - 1), (i, j + 1))]
                deep = min(7, max(0, *((far + 3 if s is None else s) - far for s in sides)) + 1)
                across, up = number("Across") + j - middle[0], number("Up") - i - middle[1]
                spots.append((number("Near") - far + 0.5 + 0.3 - deep / 2, middle[1] + up, middle[0] + across + NEARER))
                sizes.append((deep, 1.04, 1.04))
                roles.append([role(across, up, marked, half, step / (half[1] * 2)) for step in range(int(half[1] * 2) + 2)])
    print("eyes", len(spots), "cubes", np.min(spots, 0), np.max(spots, 0), "steps", len(roles[0]))
    np.savez(OUT / "giant.npz", spots=spots, sizes=sizes, roles=roles)


def awake(rear=1.2, frames=48):
    """She rears for `rear` beats and then runs; four frames to go from one to the other."""
    fiche, beat = fiche_of("meadow_epic"), 60 / 132
    made, whole = beast_meshes("meadow_epic", None).pieces, clips.make(fiche)
    pivots, glows = {b.name: b.pivot for b in fiche.bones}, {b.name for b in fiche.bones if b.glow}
    print("clips", {n: (c.seconds, c.loop) for n, c in whole.items()}, "pieces", list(made))
    rows = []
    for f in range(frames):
        t = f / 24
        a, b = clips.pose_at(fiche, whole["Awake"], 0.1 + t), clips.pose_at(fiche, whole["Run"], t)
        mix = min(max((t - rear * beat) * 24 / 4, 0), 1)
        row = []
        for name in made:
            m = a[name] * (1 - mix) + b[name] * mix
            u, _, v = np.linalg.svd(m[:3, :3])
            m[:3, :3] = u @ v
            m[:3, 3] += m[:3, :3] @ np.array(pivots[name])
            row.append(m)
        rows.append(row)
    np.savez(OUT / "awake.npz", names=list(made), glows=[n in glows for n in made], poses=np.array(rows))


giant(), awake()
