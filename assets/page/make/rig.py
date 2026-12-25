"""Leaves each look of hero.py as a .blend with bones, its clothes on them and all its faces, for the trailer or for
whoever makes pictures. From the root: py assets/page/make/rig.py  How to use them: players.py, which goes with them."""

import json
import os
import shutil

import numpy as np
from PIL import Image

import hero
import kit
from gen import blender

HOME = kit.WORK.parent / "personajes"
FOLDER = HOME / "make" / "new"  # built and tried here: the ones in use change only if it goes well
CALM = {"ArmL": (6, 0, -8), "ArmR": (6, 0, 8)}
POSES = {"calm": CALM, "shush": {k: v for k, v in hero.SHH.items() if k != "Finger"}, "scared": hero.SCARED}


def bones() -> list:
    """Each joint of the body at rest: its name, what it hangs from and where it is."""
    rest = hero.skeleton({})
    made = [("Hips", None, (0, 2.2, 0))]
    for name, of, _, own, _ in hero.RIG:
        for side, hand in hero.SIDES if name.endswith("R") else (("", 1),):
            label, parent = (name[:-1] + side, of[:-1] + side if of.endswith("R") else of) if side else (name, of)
            made.append((label, parent, (rest[label] @ (hand * own[0], *own[1:], 1))[:3].tolist()))
    return [*made, ("Head", "Chest", (rest["Chest"] @ (0, 0.8, 0, 1))[:3].tolist())]


def main() -> None:
    work, joints, rest = FOLDER / "make", bones(), hero.skeleton({})
    work.mkdir(parents=True, exist_ok=True)
    order, looks = [name for name, _, _ in joints], {}
    for look in hero.LOOKS:
        parts: dict[str, list] = {}
        groups = [("glow" if one[4] else "body", one) for one in hero.pieces_of(look)] + [("finger", one) for one in hero.finger_of(look)]
        for part, (piece, corner, normals, color, _) in groups:
            turn = rest[piece]
            parts.setdefault(part, []).append((corner @ turn[:3, :3].T + turn[:3, 3], normals @ turn[:3, :3].T, np.tile(color, (len(corner), 1)), np.full(len(corner), order.index(piece))))
        arrays = {f"{part}/{k}": np.concatenate([one[i] for one in all_]) for part, all_ in parts.items() for i, k in enumerate(("points", "normals", "colors", "bones"))}
        mask = hero.dressed(look, {}, floats=True)["face"]
        arrays |= {f"face/{k}": mask[k] for k in ("points", "normals", "colors", "uvs")} | {"face/bones": np.full(len(mask["points"]), order.index("Head"))}
        np.savez(work / f"{look}.npz", **arrays)
        atlas = Image.new("RGBA", (4096, 4096), (0, 0, 0, 0))
        for k, mood in enumerate(hero.MOODS):
            atlas.paste(Image.open(hero.face_of(look, mood)), (k % 4 * 1024, k // 4 * 1024))
        atlas.save(work / f"{look}-faces.png")
        looks[look] = {"parts": [*parts, "face"], "atlas": str(work / f"{look}-faces.png")}
    (work / "rig.json").write_text(json.dumps({"bones": joints, "faces": hero.MOODS, "looks": looks}), encoding="utf-8")
    (FOLDER / "players.json").write_text(json.dumps({"faces": hero.MOODS, "poses": POSES, "looks": list(looks)}), encoding="utf-8")
    shutil.copy(kit.HERE / "players.py", FOLDER / "players.py")
    frames = [work / f"frame-{k + 1:02d}.png" for k in range(len(hero.MOODS) * len(looks))]
    blender.run(kit.HERE / "bpy_rig.py", [str(FOLDER)], 900, [*(FOLDER / f"{look}.blend" for look in looks), work / "tried.npz", *frames])
    check(looks, work)
    wide = len(hero.MOODS)
    sheet = Image.new("RGB", (wide * 300, len(looks) * 300))
    for k, frame in enumerate(frames):
        sheet.paste(Image.open(frame).convert("RGB"), (k % wide * 300, k // wide * 300))
    sheet.save(HOME / "caras.png")
    for name in (*(f"{look}.blend" for look in looks), "players.json", "players.py"):
        os.replace(FOLDER / name, HOME / name)
    print(HOME)


def check(looks: dict, work) -> None:
    """The bones have to leave every corner where hero.py puts it."""
    tried, worst = np.load(work / "tried.npz"), 0.0
    for look in looks:
        for name, pose in POSES.items():
            mine = hero.dressed(look, {**pose, "Finger": name == "shush"})
            theirs = {k: tried[f"{look}/{name}/{k}"][:, [0, 2, 1]] * (1, 1, -1) for k in looks[look]["parts"] if k != "finger" or name == "shush"}
            theirs["cloth"] = np.concatenate([theirs.pop("body"), *([theirs.pop("finger")] if "finger" in theirs else [])])
            far = {k: float(np.abs(theirs[k] - mine[k]["points"]).max()) for k in mine}
            worst = max(worst, *far.values())
            if max(far.values()) > 0.01:
                print("DIFFERS", look, name, far)
    halfway = hero.MOODS[int(tried["between"])]
    print(f"halfway from calm to joy the face is {halfway}; the farthest corner is {worst:.4f} studs from its place")
    if halfway != "calm" or worst > 0.01:
        raise SystemExit("the players in use stay as they were")


if __name__ == "__main__":
    main()
