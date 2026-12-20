"""Trial P6: the Snorehorn asleep as one body, with its standing pieces beside it, for Roblox.

Usage (from creatures/):
    py ../specs/002-generador-de-criaturas/trials/P6-respirar-y-despertar/export.py look
    py ../specs/002-generador-de-criaturas/trials/P6-respirar-y-despertar/export.py glb
    py ../specs/002-generador-de-criaturas/trials/P6-respirar-y-despertar/export.py read <file.glb>

`look` paints the sleeping body, the pieces in the posture they rise from, and both at once, into
creatures/out/p6/: the rising posture is tuned by eye against the body with it.
`glb` writes creatures/out/upload/p6_snorehorn.glb and prints what the Studio script needs: the
box of every mesh, the pivots and the keys of `Awake` for three opening gestures. The same numbers
go to creatures/out/p6/data.luau, which is the DATA block of harness.luau.
`read` reads a .glb back before it is uploaded: its meshes, their triangles and their colours.

The sleeping body is posture 1 of trial P5, «sobre el vientre», sculpted and reduced as P5 does
(its rig.py, postures.py and the steps of `reduced` in its build.py). It goes into the file
twice: whole, as SleepBody, and in two meshes for the fallback of the trial, the trunk
(SleepTrunk), which is then all that breathes, and the rest (SleepStill). An upload is for ever,
so the one file carries both.
"""

from __future__ import annotations

import dataclasses
import hashlib
import json
import math
import struct
import sys
import tempfile
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
P5 = HERE.parent / "P5-dormir"
sys.path.insert(0, str(P5))
sys.path.insert(0, str(Path.cwd()))

import postures  # noqa: E402
import rig as rigs  # noqa: E402
from gen import blender, clips, fiche as fiches, preview, reduce, sculpt, sheet  # noqa: E402

OUT = Path("out/p6").resolve()
UPLOAD = Path("out/upload").resolve()
FICHE = Path("fichas/meadow_rare.toml")
STANDING = Path("out/meadow_rare/v08") / reduce.FILE
POSTURE = "vientre"
BODY, GLOW, TRUNK, STILL = "SleepBody", "SleepGlow", "SleepTrunk", "SleepStill"
# The trunk: the volumes that hang from these joints of the rig of P5.
OF_TRUNK = ("Chest", "Belly", "Paunch", "Hips", "HaunchL", "HaunchR")

# Decision D122: the breath of a sleeping beast.
BREATH = {"seconds": 4.0, "inhale": 1.6, "taller": 0.025, "wider": 0.015}

# The posture the rigid pieces rise from, as the fiche would say it: `sleep` and the turns of
# `sleep_pose`, in degrees. The nearest to posture 1 that nine rigid pieces give, tuned by eye
# against the sleeping body with `look`.
RISING_SLEEP = "head_on_paws"
RISING_TURNS = {
    "Body": (-6.0, 0.0, 4.0),
    "Head": (21.0, -8.0, 0.0),
    "LegFL": (75.0, 0.0, 0.0),
    "LegFR": (75.0, 0.0, 0.0),
    "LegBL": (70.0, 0.0, 40.0),
    "LegBR": (65.0, 0.0, -12.0),
    "Tail": (0.0, 0.0, 0.0),
}
# How far the body comes down, in studs. None is what `clips.posture` gives for those turns:
# down until the lowest point of the pieces is on the ground.
RISING_DROP: float | None = 1.03

# The opening gestures of Awake, all from the rising posture and all 1.0 s long.
AWAKE_SECONDS = 1.0
SHAKE = 14.0  # degrees the head shakes, in all three: what Awake does today
SHOVE_SECONDS, SHOVE_UP, SHOVE_NOSE = 0.2, 0.06, 6.0  # B: of the fiche's height, and degrees
START_KEYS, START_NOSE = 2, 20.0  # C: keys that hold the posture, and degrees
GESTURES = ("A", "B", "C")

LOOK_VIEWS = (
    ("tq", "Tres cuartos, de frente", 35.0, 20.0),
    ("side", "Lado derecho", 90.0, 10.0),
    ("top", "Desde arriba", 0.0, 89.0),
    ("back", "Tres cuartos, de atrás", 215.0, 20.0),
    ("left", "Lado izquierdo", 270.0, 10.0),
    ("front", "Frente", 0.0, 10.0),
)
LOOK_HALF, LOOK_SIZE, GROUND_RADIUS = 3.7, 512, 3.9


# ---------------------------------------------------------------- the sleeping body


def _shell(rig) -> dict[str, np.ndarray]:
    """The smooth shell of the posture: the one trial P5 kept, or sculpted again as it does."""
    pose = postures.POSTURES[POSTURE]["pose"]
    source = (P5 / "rig.py").read_bytes() + json.dumps(pose, sort_keys=True).encode()
    name = f"{POSTURE}_{hashlib.sha256(source).hexdigest()[:12]}.npz"
    for kept in (Path("out/p5/cache") / name, OUT / "cache" / name):
        if kept.is_file():
            print(f"SHELL from {kept}")
            with np.load(kept) as arrays:
                return {field: arrays[field] for field in arrays.files}
    made = rigs.shell(rig, rigs.matrices(rig, pose))
    kept = OUT / "cache" / name
    kept.parent.mkdir(parents=True, exist_ok=True)
    np.savez(kept, positions=made.positions, triangles=made.triangles, colors=made.colors)
    print(f"SHELL sculpted: {len(made.triangles)} triangles before the reduction")
    return {"positions": made.positions, "triangles": made.triangles, "colors": made.colors}


def sleeping(rig) -> tuple[np.ndarray, np.ndarray, float]:
    """The posture as the game would draw it, with its lowest point at y = 0.

    Rows per corner, three for every triangle: positions and colours. And how far it was moved
    up or down to rest at zero.
    """
    shell = _shell(rig)
    with tempfile.TemporaryDirectory() as tmp:
        shell_file, job, low = (Path(tmp) / name for name in ("shells.npz", "ceilings.json", "low.npz"))
        np.savez(shell_file, **{f"{POSTURE}/{field}": rows for field, rows in shell.items()})
        job.write_text(json.dumps({POSTURE: rig.triangles}), encoding="utf-8")
        printed = blender.run(reduce.SCRIPT, [str(shell_file), str(job), str(low)], timeout=600.0, outputs=[low])
        print("\n".join(line for line in printed.splitlines() if line.startswith("REDUCE")))
        with np.load(low) as arrays:
            before = reduce._flat(arrays, POSTURE)
    mesh = reduce.without_slivers(before)
    positions = mesh.positions.astype(np.float64)
    shift = -float(positions[:, 1].min())
    positions[:, 1] += shift
    islands = len(np.unique(reduce.islands(mesh)))
    print(f"SLEEPING {len(mesh.triangles)} triangles ({len(before.triangles) - len(mesh.triangles)} in slivers "
          f"taken away), {islands} island(s), moved {shift:+.4f} studs to rest at y = 0")  # fmt: skip
    return positions, mesh.colors, shift


def _of_trunk(rig, positions: np.ndarray, shift: float) -> np.ndarray:
    """For every triangle, whether it is skin of the trunk: its middle is nearest a volume of TRUNK."""
    moves = rigs.matrices(rig, postures.POSTURES[POSTURE]["pose"])
    of_volume = [moves.get(volume.bone, np.eye(4)) for volume in rig.volumes]
    middles = positions.reshape(-1, 3, 3).mean(axis=1)
    middles[:, 1] -= shift
    _, solid, _ = sculpt._shape(rig, middles, of_volume)
    owner, best = np.zeros(len(middles), dtype=np.int32), np.full(len(middles), np.inf)
    for index, distance in solid:
        if rig.volumes[index].name == rigs.GROUND:
            continue
        nearer = distance < best
        owner[nearer], best[nearer] = index, distance[nearer]
    trunk = np.asarray([volume.bone in OF_TRUNK for volume in rig.volumes])
    return trunk[owner]


def sleep_meshes(rig) -> dict[str, dict[str, np.ndarray]]:
    """The sleeping body as the meshes Roblox gets: what glows, by its colour, and the rest; and
    the rest again in two, the trunk and what is not trunk."""
    positions, colors, shift = sleeping(rig)
    glowing = np.asarray([material.main for material in rig.materials if material.glow], dtype=np.uint8)
    lit = (colors[:, None, :] == glowing[None, :, :]).all(axis=2).any(axis=1)
    trunk = np.repeat(_of_trunk(rig, positions, shift), 3)
    masks = {BODY: ~lit, GLOW: lit, TRUNK: ~lit & trunk, STILL: ~lit & ~trunk}
    found = {}
    for name, mask in masks.items():
        found[name] = {
            "positions": positions[mask].astype(np.float32),
            "colors": colors[mask],
            "triangles": np.arange(int(mask.sum()), dtype=np.uint32).reshape(-1, 3),
        }
    return found


# ---------------------------------------------------------------- the pieces and their clip


def rising(fiche) -> dict[str, np.ndarray]:
    """The posture the pieces rise from: six numbers per bone, as a key of a clip."""
    posed = dataclasses.replace(fiche, sleep=RISING_SLEEP, sleep_pose=dict(RISING_TURNS))
    rest = clips.posture(posed)
    given = float(rest[fiches.ROOT][clips.TY])
    if RISING_DROP is not None:
        rest[fiches.ROOT][clips.TY] = -RISING_DROP
    print(f"RISING the body comes down {-rest[fiches.ROOT][clips.TY]:.3f} studs; `clips.posture` gives "
          f"{-given:.3f} for these turns; its lowest point is then at {clips.lowest(posed, rest):+.3f}")  # fmt: skip
    return rest


def _ease(u: np.ndarray) -> np.ndarray:
    u = np.clip(u, 0.0, 1.0)
    return u * u * (3.0 - 2.0 * u)


def awake(fiche, rest: dict[str, np.ndarray], gesture: str) -> dict[str, np.ndarray]:
    """The keys of Awake, bone by bone, with one of the three opening gestures.

    A is what `clips.make` writes today: up from the posture in a second, shaking its head.
    B adds a shove: in the first 0.2 s the body goes up 0.06 of the fiche's height and the nose
    6 degrees, and both melt away over the rest of the clip.
    C is a start: its first two keys hold the posture with the head 20 degrees up, and the rise
    of A takes what is left of the second.
    """
    t = clips._times(AWAKE_SECONDS)
    held = (START_KEYS - 1) / clips.FPS if gesture == "C" else 0.0
    u = np.clip((t - held) / (AWAKE_SECONDS - held), 0.0, 1.0)
    ease = _ease(u)
    keys = {bone.name: np.outer(1.0 - ease, rest[bone.name]) for bone in fiche.bones}
    keys["Head"][:, clips.RY] += SHAKE * np.sin(4 * math.pi * u) * (1.0 - u)
    if gesture == "B":
        s = np.clip(t / SHOVE_SECONDS, 0.0, 1.0)
        shove = (1.0 - (1.0 - s) ** 2) * (1.0 - _ease((t - SHOVE_SECONDS) / (AWAKE_SECONDS - SHOVE_SECONDS)))
        keys[fiches.ROOT][:, clips.TY] += SHOVE_UP * fiche.size[1] * shove
        keys["Head"][:, clips.RX] += SHOVE_NOSE * shove
    elif gesture == "C":
        keys["Head"][:, clips.RX] += START_NOSE * (1.0 - ease)
    for values in keys.values():
        values[-1] = 0.0
    return keys


def pieces(fiche) -> dict[str, dict[str, np.ndarray]]:
    """The reduced pieces of the standing creature, each in studs from its pivot."""
    kept = reduce.load(STANDING)
    return {
        name: {"positions": built.positions, "colors": built.colors, "triangles": built.triangles}
        for name, built in kept.pieces.items()
    }


# ---------------------------------------------------------------- what the Studio script reads


def _box(positions: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    low, high = positions.min(axis=0), positions.max(axis=0)
    return (low + high) / 2.0, high - low


def _number(value: float, places: int = 4) -> str:
    """A number as short as it can be written: 75, -1.03, 0."""
    text = f"{float(value):.{places}f}".rstrip("0").rstrip(".")
    return "0" if text in ("-0", "") else text


def _vector(values) -> str:
    return "Vector3.new(" + ", ".join(_number(v) for v in values) + ")"


def data_block(fiche, asleep, standing, rest, gestures) -> str:
    """The DATA table of harness.luau. Studs and degrees, in the creature's space: x to its
    right, y up, its front at -z, the origin on the ground under the middle of its body."""
    lines = ["local DATA = {"]
    lines.append(f"\tHeight = {fiche.size[1]:g},")
    lines.append(f"\tFps = {clips.FPS},")
    lines.append("\tBreath = { " + ", ".join(f"{key.capitalize()} = {value:g}" for key, value in BREATH.items()) + " },")
    lines.append("\t-- The meshes of the sleeping body: the middle of the box of each, and its size.")
    lines.append("\tAsleep = {")
    for name, mesh in asleep.items():
        centre, size = _box(mesh["positions"])
        lines.append(f"\t\t{name} = {{ Centre = {_vector(centre)}, Size = {_vector(size)} }},")
    lines.append("\t},")
    whole, _ = _box(np.concatenate([asleep[BODY]["positions"], asleep[GLOW]["positions"]]))
    lines.append("\t-- The point the body swells about: the middle of the box of the whole body, on the ground.")
    lines.append(f"\tAbout = {_vector((whole[0], 0.0, whole[2]))},")
    lines.append("\t-- The pieces, parents first: the pivot of the bone and, from it, the middle of the mesh.")
    lines.append("\tPieces = {")
    for bone in fiche.bones:
        centre, size = _box(standing[bone.name]["positions"])
        parent = f'"{bone.parent}"' if bone.parent else "nil"
        lines.append(
            f'\t\t{{ Name = "{bone.name}", Parent = {parent}, Pivot = {_vector(bone.pivot)}, '
            f"Offset = {_vector(centre)}, Size = {_vector(size)}, Glow = {str(bone.glow).lower()} }},"
        )
    lines.append("\t},")
    lines.append("\t-- The posture the pieces rise from: rx, ry, rz in degrees, then tx, ty, tz in studs.")
    lines.append("\tRising = {")
    for bone in fiche.bones:
        if np.abs(rest[bone.name]).max() > 0:
            lines.append(f"\t\t{bone.name} = {{ " + ", ".join(_number(v) for v in rest[bone.name]) + " },")
    lines.append("\t},")
    lines.append(f"\t-- Awake with each opening gesture: {round(AWAKE_SECONDS * clips.FPS) + 1} keys of six numbers per bone that moves.")
    lines.append("\tAwake = {")
    for gesture, keys in gestures.items():
        lines.append(f"\t\t{gesture} = {{")
        for bone in fiche.bones:
            values = keys[bone.name]
            if np.abs(values).max() > 0:
                lines.append(f"\t\t\t{bone.name} = {{ " + ", ".join(_number(v, 3) for v in values.reshape(-1)) + " },")
        lines.append("\t\t},")
    lines.append("\t},")
    lines.append("}")
    return "\n".join(lines) + "\n"


def glb(fiche, rig) -> None:
    asleep = sleep_meshes(rig)
    standing = pieces(fiche)
    rest = rising(fiche)
    gestures = {gesture: awake(fiche, rest, gesture) for gesture in GESTURES}
    today = clips.make(dataclasses.replace(fiche, sleep=RISING_SLEEP, sleep_pose=dict(RISING_TURNS)))["Awake"]
    if RISING_DROP is None:
        # Gesture A is the clip of today, key by key.
        for bone, track in today.tracks.items():
            assert np.allclose(track, gestures["A"][bone]), bone

    # What bpy_export.py reads of a mesh: the body where it lies and every piece where it stands.
    arrays: dict[str, np.ndarray] = {"names": np.asarray(list(asleep) + [bone.name for bone in fiche.bones])}
    for name, mesh in asleep.items():
        for field, rows in mesh.items():
            arrays[f"{name}/{field}"] = rows
    for bone in fiche.bones:
        mesh = standing[bone.name]
        arrays[f"{bone.name}/positions"] = mesh["positions"] + np.asarray(bone.pivot, dtype=np.float32)
        arrays[f"{bone.name}/colors"] = mesh["colors"]
        arrays[f"{bone.name}/triangles"] = mesh["triangles"]
    UPLOAD.mkdir(parents=True, exist_ok=True)
    OUT.mkdir(parents=True, exist_ok=True)
    npz, out = OUT / "p6_snorehorn.npz", UPLOAD / "p6_snorehorn.glb"
    np.savez(npz, **arrays)
    blender.run(preview.HERE / "bpy_export.py", [str(npz), str(out)], outputs=[out])
    print(f"GLB {out} ({out.stat().st_size} bytes)")
    for name in (str(n) for n in arrays["names"]):
        centre, size = _box(arrays[f"{name}/positions"])
        print(f"MESH {name}: {len(arrays[f'{name}/triangles'])} triangles, box {np.round(size, 3).tolist()} "
              f"round {np.round(centre, 3).tolist()}")  # fmt: skip
    block = data_block(fiche, asleep, standing, rest, gestures)
    (OUT / "data.luau").write_text(block, encoding="utf-8")
    print(block)


# ---------------------------------------------------------------- tuning the rising posture by eye


def look(fiche, rig) -> None:
    """Six views of the sleeping body, of the pieces in the rising posture, and of both at once."""
    asleep = sleep_meshes(rig)
    standing = pieces(fiche)
    rest = rising(fiche)
    bones = clips.key_matrices(fiche, rest)
    arrays: dict[str, np.ndarray] = {"names": np.asarray(list(asleep) + list(standing))}
    for name, mesh in {**asleep, **standing}.items():
        for field, rows in mesh.items():
            arrays[f"{name}/{field}"] = rows
    pose = {name: np.eye(4).reshape(-1).tolist() for name in asleep}
    for bone in fiche.bones:
        at_pivot = np.eye(4)
        at_pivot[:3, 3] = bone.pivot
        pose[bone.name] = (bones[bone.name] @ at_pivot).reshape(-1).tolist()
    centre, _ = _box(asleep[BODY]["positions"])
    split = [TRUNK, STILL]
    rows = (
        ("asleep", split + list(standing)),
        ("rising", list(asleep) + ["Eyes"]),
        ("both", split + ["Eyes"]),
        ("trunk", [BODY, GLOW, STILL] + list(standing)),
    )
    frames = OUT / "_look"
    frames.mkdir(parents=True, exist_ok=True)
    shots = []
    for row, hidden in rows:
        for view, _, yaw, pitch in LOOK_VIEWS:
            shots.append({
                "out": str(frames / f"{row}_{view}.png"), "size": LOOK_SIZE, "yaw": yaw, "pitch": pitch,
                "target": [float(v) for v in centre], "half": LOOK_HALF, "pose": pose, "hidden": hidden,
                "bubble": None, "figure": False, "figure_at": [0.0, 0.0, 0.0], "ground": GROUND_RADIUS,
            })  # fmt: skip
    npz, job_file = frames / "pieces.npz", frames / "job.json"
    np.savez(npz, **arrays)
    glow = [GLOW] + [bone.name for bone in fiche.bones if bone.glow]
    job = {"npz": str(npz), "grey": False, "glow": glow, "figure_height": preview.FIGURE_HEIGHT, "shots": shots}
    job_file.write_text(json.dumps(job), encoding="utf-8")
    blender.run(preview.HERE / "bpy_preview.py", [str(job_file)], timeout=3600.0,
                outputs=[Path(shot["out"]) for shot in shots])  # fmt: skip
    for strip in range(2):
        views = LOOK_VIEWS[3 * strip : 3 * strip + 3]
        made = Image.new("RGB", (len(views) * LOOK_SIZE, len(rows) * LOOK_SIZE), sheet.BACKGROUND)
        draw = ImageDraw.Draw(made)
        for r, (row, _) in enumerate(rows):
            for c, (view, caption, _, _) in enumerate(views):
                with Image.open(frames / f"{row}_{view}.png") as image:
                    made.paste(sheet.on_background(image), (c * LOOK_SIZE, r * LOOK_SIZE))
                draw.text((c * LOOK_SIZE + 6, r * LOOK_SIZE + 4), f"{row} · {caption}", fill=sheet.INK, font=sheet.font(15))
        made.save(OUT / f"look_{'ab'[strip]}.png")
        print(f"LOOK {OUT / f'look_{chr(97 + strip)}.png'}")


def read(path: Path) -> None:
    """What a .glb holds, from its own bytes: every mesh, as Roblox will get it."""
    raw = path.read_bytes()
    assert raw[:4] == b"glTF", "not a .glb"
    json_length = struct.unpack_from("<I", raw, 12)[0]
    document = json.loads(raw[20 : 20 + json_length])
    binary = raw[20 + json_length + 8 :]
    kinds = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
    widths = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}

    def rows(index: int) -> np.ndarray:
        accessor = document["accessors"][index]
        view = document["bufferViews"][accessor["bufferView"]]
        kind, width = np.dtype(kinds[accessor["componentType"]]), widths[accessor["type"]]
        assert view.get("byteStride", kind.itemsize * width) == kind.itemsize * width, "interleaved"
        start = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
        return np.frombuffer(binary, dtype=kind, count=accessor["count"] * width, offset=start).reshape(-1, width)

    print(f"READ {path.name}: {len(raw)} bytes, {len(document['meshes'])} meshes, "
          f"{len(document.get('images', []))} images, {len(document.get('textures', []))} textures, "
          f"{len(document.get('materials', []))} material(s)")  # fmt: skip
    of_mesh = {node["mesh"]: node for node in document["nodes"] if "mesh" in node}
    for number, mesh in enumerate(document["meshes"]):
        assert len(mesh["primitives"]) == 1, f"{mesh['name']} has more than one primitive"
        primitive = mesh["primitives"][0]
        attributes = primitive["attributes"]
        positions = rows(attributes["POSITION"]).astype(np.float64)
        normals = rows(attributes["NORMAL"]).astype(np.float64)
        colors = rows(attributes["COLOR_0"])[:, :3]
        if colors.dtype != np.uint8:
            colors = np.round(colors.astype(np.float64) * (255.0 if colors.dtype.kind == "f" else 255.0 / 65535.0))
        indices = rows(primitive["indices"]).reshape(-1, 3)
        corners = positions[indices]
        face = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
        face /= np.maximum(np.linalg.norm(face, axis=1, keepdims=True), 1e-12)
        flat = float((normals[indices] * face[:, None, :]).sum(axis=2).min())
        volume = float((corners[:, 0] * np.cross(corners[:, 1], corners[:, 2])).sum() / 6.0)
        one = bool((colors[indices] == colors[indices][:, :1]).all())
        shared = len(positions) - len(np.unique(indices))
        palette = sorted({tuple(int(v) for v in rgb) for rgb in colors})
        node = of_mesh[number]
        print(f"  {node['name']} (mesh {mesh['name']}): {sorted(attributes)} | {len(positions)} vertices, "
              f"{len(indices)} triangles, used by one triangle each: {len(positions) == 3 * len(indices) and shared == 0}"
              f" | normal . face, lowest {flat:.5f} | one colour per triangle: {one} | signed volume {volume:.3f}"
              f" | node at {node.get('translation', [0, 0, 0])} | colours {palette}")  # fmt: skip


def main() -> None:
    mode, options = sys.argv[1], sys.argv[2:]
    if mode == "read":
        read(Path(options[0]))
        return
    fiche = fiches.load(FICHE)
    rig = rigs.rigged(fiche)
    if mode == "look":
        look(fiche, rig)
    elif mode == "glb":
        glb(fiche, rig)
    else:
        raise SystemExit(__doc__)


main()
