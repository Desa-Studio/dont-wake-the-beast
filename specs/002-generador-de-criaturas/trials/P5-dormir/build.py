"""Trial P5: the Snorehorn asleep in postures copied from real animals. Exploration.

Usage (from creatures/):
    py ../specs/002-generador-de-criaturas/trials/P5-dormir/build.py look [posture ...]
    py ../specs/002-generador-de-criaturas/trials/P5-dormir/build.py final

`look` paints six views of each posture into creatures/out/p5/, to judge it while its angles are
tuned. `final` writes sleep_postures.png and a breathing GIF per posture beside this file.
Each posture is sculpted whole (rig.py), smoothed and reduced by the generator's own Blender
script to the fiche's ceiling of triangles, and painted by the generator's own preview script.
"""

from __future__ import annotations

import hashlib
import json
import math
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
sys.path.insert(0, str(Path.cwd()))

import postures  # noqa: E402
import rig as rigs  # noqa: E402
from gen import blender, fiche as fiches, preview, reduce, sheet  # noqa: E402

OUT = Path("out/p5").resolve()
FICHE = Path("fichas/meadow_rare.toml")
# Half the width, in studs, of what every picture shows: the same for all, so sizes compare.
HALF = 4.2
GROUND_RADIUS = 3.9
# The views of `look` come closer: they are to find faults, not to compare sizes.
LOOK_HALF = 3.7
# yaw 0 looks at the face and 90 at the creature's right side, where every posture has its legs.
SHEET_VIEWS = (
    ("tq", "Tres cuartos, de frente", 35.0, 20.0),
    ("side", "De lado (el de las patas)", 90.0, 10.0),
    ("top", "Desde arriba", 0.0, 89.0),
    ("back", "Tres cuartos, de atrás y del otro lado", 215.0, 20.0),
)
LOOK_VIEWS = SHEET_VIEWS + (("left", "Lado izquierdo", 270.0, 10.0), ("front", "Frente", 0.0, 10.0))
BREATH_IN, BREATH_OUT, BREATH_FPS = 1.6, 2.4, 10
BREATH_TALLER, BREATH_WIDER = 0.025, 0.015
# How far the finished mesh is let into the ground, so that its flat underside is never seen
# fighting with the ground of the picture.
SUNK = 0.01


def _key(pose: dict) -> str:
    source = (HERE / "rig.py").read_bytes() + json.dumps(pose, sort_keys=True).encode()
    return hashlib.sha256(source).hexdigest()[:12]


def shells(rig, names: list[str]) -> dict[str, dict[str, np.ndarray]]:
    """The smooth shell of each posture, kept in out/p5/cache by its angles."""
    cache = OUT / "cache"
    cache.mkdir(parents=True, exist_ok=True)
    found = {}
    for name in names:
        pose = postures.POSTURES[name]["pose"]
        kept = cache / f"{name}_{_key(pose)}.npz"
        if not kept.is_file():
            made = rigs.shell(rig, rigs.matrices(rig, pose))
            np.savez(kept, positions=made.positions, triangles=made.triangles, colors=made.colors)
            print(f"SCULPT {name}: {len(made.triangles)} triangles before the reduction", flush=True)
        with np.load(kept) as arrays:
            found[name] = {field: arrays[field] for field in arrays.files}
    return found


def reduced(rig, names: list[str]) -> dict[str, dict[str, np.ndarray]]:
    """Each posture as the game would draw it: flat faces, at most the fiche's triangles."""
    smooth = shells(rig, names)
    given = {f"{name}/{field}": rows for name, shell in smooth.items() for field, rows in shell.items()}
    found = {}
    with tempfile.TemporaryDirectory() as tmp:
        shell_file, job, low = (Path(tmp) / name for name in ("shells.npz", "ceilings.json", "low.npz"))
        np.savez(shell_file, **given)
        job.write_text(json.dumps({name: rig.triangles for name in names}), encoding="utf-8")
        printed = blender.run(reduce.SCRIPT, [str(shell_file), str(job), str(low)], timeout=600.0, outputs=[low])
        print("\n".join(line for line in printed.splitlines() if line.startswith("REDUCE")), flush=True)
        with np.load(low) as arrays:
            for name in names:
                before = reduce._flat(arrays, name)
                mesh = reduce.without_slivers(before)
                positions = mesh.positions.copy()
                positions[:, 1] -= positions[:, 1].min() + SUNK
                low_corner, high_corner = positions.min(axis=0), positions.max(axis=0)
                of_island = reduce.islands(mesh)
                islands = len(np.unique(of_island))
                for number in np.unique(of_island)[1:] if islands > 1 else ():
                    part = mesh.positions[mesh.triangles[of_island == number].reshape(-1)]
                    print(f"  ISLAND of {int((of_island == number).sum())} triangles of {name} round "
                          f"{np.round(part.mean(axis=0), 2).tolist()}, colour {mesh.colors[mesh.triangles[of_island == number][0, 0]].tolist()}")  # fmt: skip
                print(
                    f"MESH {name}: {len(mesh.triangles)} triangles ({len(before.triangles) - len(mesh.triangles)}"
                    f" in slivers taken away), {islands} island(s), box "
                    f"{np.round(high_corner - low_corner, 2).tolist()} from {np.round(low_corner, 2).tolist()}",
                    flush=True,
                )
                found[name] = {"positions": positions, "colors": mesh.colors}
    return found


def _pieces(rig, meshes: dict[str, dict[str, np.ndarray]]) -> tuple[dict[str, np.ndarray], list[str]]:
    """Every posture as two pieces for bpy_preview.py: what glows, by its colour, and the rest."""
    glowing = np.asarray([material.main for material in rig.materials if material.glow], dtype=np.uint8)
    arrays: dict[str, np.ndarray] = {}
    names, glow = [], []
    for name, mesh in meshes.items():
        colors = mesh["colors"]
        lit = (colors[:, None, :] == glowing[None, :, :]).all(axis=2).any(axis=1)
        for part, mask in (("body", ~lit), ("glow", lit)):
            if not mask.any():
                continue
            piece = f"{name}_{part}"
            arrays[f"{piece}/positions"] = mesh["positions"][mask]
            arrays[f"{piece}/colors"] = colors[mask]
            arrays[f"{piece}/triangles"] = np.arange(int(mask.sum()), dtype=np.uint32).reshape(-1, 3)
            names.append(piece)
            if part == "glow":
                glow.append(piece)
    arrays["names"] = np.asarray(names)
    return arrays, glow


def _breath(seconds: float) -> float:
    """From 0 to 1 and back: in over BREATH_IN seconds, out over BREATH_OUT, eased at both ends."""
    if seconds < BREATH_IN:
        return (1.0 - math.cos(math.pi * seconds / BREATH_IN)) / 2.0
    return (1.0 + math.cos(math.pi * (seconds - BREATH_IN) / BREATH_OUT)) / 2.0


def paint(rig, meshes, shots_of, frames: Path, half: float = HALF) -> None:
    """One run of the generator's preview script. `shots_of(name, middle)` lists (file, yaw, pitch,
    size, matrix) for a posture."""
    frames.mkdir(parents=True, exist_ok=True)
    arrays, glow = _pieces(rig, meshes)
    pieces = [str(piece) for piece in arrays["names"]]
    still = np.eye(4).reshape(-1).tolist()
    shots = []
    for name, mesh in meshes.items():
        low, high = mesh["positions"].min(axis=0), mesh["positions"].max(axis=0)
        middle = (low + high) / 2.0
        for file, yaw, pitch, size, matrix in shots_of(name, middle):
            mine = {piece for piece in pieces if piece.startswith(name + "_")}
            shots.append({
                "out": str(frames / file), "size": size, "yaw": yaw, "pitch": pitch,
                "target": [float(v) for v in middle], "half": half,
                "pose": {piece: (matrix if piece in mine else still) for piece in pieces},
                "hidden": [piece for piece in pieces if piece not in mine],
                "bubble": None, "figure": False, "figure_at": [0.0, 0.0, 0.0], "ground": GROUND_RADIUS,
            })  # fmt: skip
    npz, job_file = frames / "pieces.npz", frames / "job.json"
    np.savez(npz, **arrays)
    job = {"npz": str(npz), "grey": False, "glow": glow, "figure_height": preview.FIGURE_HEIGHT, "shots": shots}
    job_file.write_text(json.dumps(job), encoding="utf-8")
    blender.run(preview.HERE / "bpy_preview.py", [str(job_file)], timeout=3600.0,
                outputs=[Path(shot["out"]) for shot in shots])  # fmt: skip


def _frame(path: Path) -> Image.Image:
    with Image.open(path) as image:
        return sheet.on_background(image)


def look(rig, names: list[str]) -> None:
    for name in names:
        joints = rigs.where(rig, rigs.matrices(rig, postures.POSTURES[name]["pose"]))
        print(f"JOINTS {name}: " + "  ".join(f"{bone} {np.round(at, 2).tolist()}" for bone, at in joints.items()))
    meshes = reduced(rig, names)
    frames = OUT / "_look"
    size = 640
    still = np.eye(4).reshape(-1).tolist()
    paint(rig, meshes, lambda name, _: [(f"{name}_{view}.png", yaw, pitch, size, still)
                                        for view, _, yaw, pitch in LOOK_VIEWS], frames, half=LOOK_HALF)  # fmt: skip
    for name in names:
        for strip in range(2):
            made = Image.new("RGB", (3 * size, size), sheet.BACKGROUND)
            draw = ImageDraw.Draw(made)
            for index, (view, caption, _, _) in enumerate(LOOK_VIEWS[3 * strip : 3 * strip + 3]):
                made.paste(_frame(frames / f"{name}_{view}.png"), (index * size, 0))
                draw.text((index * size + 6, 4), f"{name} · {caption}", fill=sheet.INK, font=sheet.font(15))
            made.save(OUT / f"look_{name}_{'ab'[strip]}.png")
            print(f"LOOK {OUT / f'look_{name}_' }{'ab'[strip]}.png")


def final(rig) -> None:
    names = list(postures.FINAL)
    meshes = reduced(rig, names)
    frames = OUT / "_final"
    size, gif_size = 768, 640
    keys = round((BREATH_IN + BREATH_OUT) * BREATH_FPS)
    still = np.eye(4).reshape(-1).tolist()

    def shots_of(name, middle):
        found = [(f"{name}_{view}.png", yaw, pitch, size, still) for view, _, yaw, pitch in SHEET_VIEWS]
        for key in range(keys):
            # Resized about the middle of where it lies: the ground under it does not move.
            breath = _breath(key / BREATH_FPS)
            grow = np.diag([1.0 + BREATH_WIDER * breath, 1.0 + BREATH_TALLER * breath, 1.0 + BREATH_WIDER * breath, 1.0])
            about = np.array([middle[0], 0.0, middle[2]])
            grow[:3, 3] = about - grow[:3, :3] @ about
            found.append((f"{name}_breath_{key:03d}.png", *preview.CLIP_ANGLE, gif_size, grow.reshape(-1).tolist()))
        return found

    paint(rig, meshes, shots_of, frames)

    gap, label = sheet.GAP, 64
    title = 96
    made = Image.new(
        "RGB", (len(SHEET_VIEWS) * (size + gap) + gap, title + len(names) * (label + size + sheet.CAPTION + gap)),
        sheet.BACKGROUND,
    )  # fmt: skip
    draw = ImageDraw.Draw(made)
    draw.text((gap, gap), "Snorehorn · tres posturas para dormir", fill=sheet.INK, font=sheet.font(28))
    draw.text(
        (gap, gap + sheet.TITLE),
        f"Prueba P5 · cada postura es una sola malla de {preview._thousands(rig.triangles)} triángulos como máximo,"
        " sin piezas ni uniones · ojos cerrados · descansa en el suelo sobre zonas planas",
        fill=sheet.INK, font=sheet.font(17),
    )  # fmt: skip
    for row, name in enumerate(names):
        top = title + row * (label + size + sheet.CAPTION + gap)
        entry = postures.POSTURES[name]
        draw.text((gap, top), entry["title"], fill=sheet.INK, font=sheet.font(24))
        draw.text((gap, top + 32), entry["copies"], fill=sheet.INK, font=sheet.font(17))
        for column, (view, caption, _, _) in enumerate(SHEET_VIEWS):
            x = gap + column * (size + gap)
            made.paste(_frame(frames / f"{name}_{view}.png"), (x, top + label))
            draw.text((x + 2, top + label + size + 3), caption, fill=sheet.INK, font=sheet.font(17))
    made.save(HERE / "sleep_postures.png")
    print(f"SHEET {HERE / 'sleep_postures.png'}")
    for number, name in enumerate(names, start=1):
        path = HERE / f"breath_{number}.gif"
        sheet.gif([_frame(frames / f"{name}_breath_{key:03d}.png") for key in range(keys)], path, fps=BREATH_FPS)
        print(f"GIF {path}")


def main() -> None:
    rig = rigs.rigged(fiches.load(FICHE))
    mode, names = sys.argv[1], sys.argv[2:]
    if mode == "look":
        look(rig, names or list(postures.POSTURES))
    elif mode == "final":
        final(rig)
    else:
        raise SystemExit(__doc__)


main()
