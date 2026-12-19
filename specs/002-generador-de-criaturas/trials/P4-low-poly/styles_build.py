"""The same creature in six design styles, for the user to compare. Exploration, outside the generator.

Usage (from creatures/): py styles_build.py <fiche id> <out folder> [--color]
"""

import dataclasses
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path.cwd()))
from gen import blender, fiche as fiches, paint, sculpt, sheet, stud  # noqa: E402

HERE = Path(__file__).resolve().parent
HEAD = ("Head", "Horn", "Eyes")
LEGS = ("LegFL", "LegFR", "LegBL", "LegBR")

# ---------------------------------------------------------------- variants of the fiche


def move(volume, fn, radius=1.0):
    return dataclasses.replace(
        volume, a=fn(volume.a), b=fn(volume.b) if volume.b is not None else None,
        radii=tuple(r * radius for r in volume.radii))


def about(centre, s, axes=(1, 1, 1)):
    c = np.asarray(centre, dtype=float)
    k = np.asarray([s if on else 1.0 for on in axes])
    return lambda p: tuple(float(v) for v in c + (np.asarray(p) - c) * k)


def variant(fiche, rules, drop=()):
    """`rules`: a list of (test(volume), point function, radius scale), applied in order."""
    made = []
    for volume in fiche.volumes:
        if any(volume.name.startswith(prefix) for prefix in drop):
            continue
        for test, fn, radius in rules:
            if test(volume):
                volume = move(volume, fn, radius)
        made.append(volume)
    return dataclasses.replace(fiche, volumes=tuple(made))


def pivot(fiche, name):
    return next(bone.pivot for bone in fiche.bones if bone.name == name)


def cartoon(fiche):
    head = pivot(fiche, "Head")
    rules = [
        # A big head and a short, round body on stubby legs.
        (lambda v: v.bone in HEAD, about(head, 1.3), 1.3),
        (lambda v: v.bone not in HEAD, about((0, 0, head[2]), 0.78, (0, 0, 1)), 1.0),
        (lambda v: v.bone in LEGS, about((0, 1.95, 0), 0.7, (0, 1, 0)), 1.3),
        (lambda v: v.name.startswith("bristle"), about((0, 3.6, -0.6), 1.0), 1.7),
        (lambda v: v.name.startswith("crest"), about((0, 3.6, -0.6), 1.0), 1.5),
        (lambda v: v.name.startswith("tusk"), about((0, 1.9, -2.9), 1.0), 1.5),
        (lambda v: v.name.startswith("horn"), about(pivot(fiche, "Horn"), 0.85), 1.25),
    ]
    made = variant(fiche, rules, drop=("socket", "side_bristle"))
    # Big round eyes on the surface instead of small sunk ones.
    volumes = []
    for volume in made.volumes:
        if volume.name.startswith("eye"):
            at = (volume.a[0] * 1.08, volume.a[1], volume.a[2] - 0.38)
            volume = dataclasses.replace(volume, shape="ellipsoid", a=at, radii=(0.2, 0.3, 0.2))
        volumes.append(volume)
    return dataclasses.replace(made, volumes=tuple(volumes))


def stylized(fiche):
    horn = (0.0, 3.0, -2.5)

    def longer(s):
        def fn(volume_point, _s=s):
            return volume_point
        return fn

    rules = [
        # Heroic: more shoulder and horn, less hindquarter.
        (lambda v: v.name in ("withers", "brisket", "neck") or v.name.startswith("shoulder"),
         about((0, 2.3, -0.95), 1.14), 1.14),
        (lambda v: v.name in ("rump",) or v.name.startswith("haunch"), about((0, 2.1, 1.6), 0.9), 0.9),
        (lambda v: v.name.startswith("horn"), about(horn, 1.2), 1.25),
        (lambda v: v.name.startswith("tusk"), about((0, 1.9, -2.9), 1.5), 1.4),
        (lambda v: "bristle" in v.name or v.name == "crest", about((0, 3.35, -0.6), 1.22), 1.15),
    ]
    return variant(fiche, rules)


def realistic(fiche):
    rules = [
        (lambda v: v.name.startswith("horn"), about((0.0, 3.0, -2.5), 0.9), 0.9),
        (lambda v: v.bone in LEGS and v.name[:4] in ("fore", "hock"), about((0, 0, 0), 1.0), 0.88),
    ]
    return variant(fiche, rules)


# ---------------------------------------------------------------- meshes

# The four corners of the face of a brick that looks along each direction, wound outwards.
FACES = {
    (1, 0, 0): ((1, 0, 0), (1, 1, 0), (1, 1, 1), (1, 0, 1)),
    (-1, 0, 0): ((0, 0, 0), (0, 0, 1), (0, 1, 1), (0, 1, 0)),
    (0, 1, 0): ((0, 1, 0), (0, 1, 1), (1, 1, 1), (1, 1, 0)),
    (0, -1, 0): ((0, 0, 0), (1, 0, 0), (1, 0, 1), (0, 0, 1)),
    (0, 0, 1): ((0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)),
    (0, 0, -1): ((0, 0, 0), (0, 1, 0), (1, 1, 0), (1, 0, 0)),
}


def brick_faces(fiche, side):
    """Every face of a brick that shows, as quads that share their corners."""
    made = sculpt.sculpt(dataclasses.replace(fiche, studs_per_brick=side))
    color, palette = paint.paint(fiche, made)
    glow_materials = {m.main for m in fiche.materials if m.glow}
    occ = made.occ
    padded = np.pad(occ, 1)
    corners, colors = [], []
    for normal, offsets in FACES.items():
        beyond = padded[1 + normal[0]:padded.shape[0] - 1 + normal[0],
                        1 + normal[1]:padded.shape[1] - 1 + normal[1],
                        1 + normal[2]:padded.shape[2] - 1 + normal[2]]
        where = np.argwhere(occ & ~beyond)
        corners.append(where[:, None, :] + np.asarray(offsets)[None, :, :])
        colors.append(np.asarray(palette, dtype=np.uint8)[color[tuple(where.T)]])
    corners = np.concatenate(corners)  # (faces, 4, 3) grid corners
    colors = np.concatenate(colors)
    dims = np.asarray(occ.shape) + 1
    keys = (corners[..., 0] * dims[1] + corners[..., 1]) * dims[2] + corners[..., 2]
    unique, quads = np.unique(keys, return_inverse=True)
    quads = quads.reshape(keys.shape)
    grid = np.stack([unique // (dims[1] * dims[2]), unique // dims[2] % dims[1], unique % dims[2]], axis=1)
    verts = (grid - np.asarray(made.origin)) * side
    glow = np.asarray([tuple(c) in glow_materials for c in colors])
    return verts.astype(np.float64), quads.astype(np.int32), colors, glow


def field(fiche, points):
    """The signed distance of the sculpt, at any points."""
    total = None
    for volume in fiche.volumes:
        if volume.cut or volume.paint:
            continue
        d = sculpt._distance(volume, points)
        total = d if total is None else sculpt._melt(total, d, volume.blend)
    for volume in fiche.volumes:
        if volume.cut:
            total = np.maximum(total, -sculpt._distance(volume, points))
    return total


def rounded(fiche, side):
    """The same quads, with every corner brought onto the smooth surface the bricks come from."""
    verts, quads, colors, glow = brick_faces(fiche, side)
    h = side * 0.5
    for _ in range(4):
        f = field(fiche, verts)
        g = np.zeros_like(verts)
        for axis in range(3):
            step = np.zeros(3)
            step[axis] = h
            g[:, axis] = (field(fiche, verts + step) - field(fiche, verts - step)) / (2 * h)
        norm = np.maximum((g * g).sum(axis=1), 1e-6)
        shift = (f / norm)[:, None] * g
        length = np.linalg.norm(shift, axis=1)
        shift *= np.minimum(1.0, side * 0.8 / np.maximum(length, 1e-9))[:, None]
        verts = verts - shift
    return verts, quads, colors, glow


def boxes(fiche):
    """One block per volume: how a creature built of parts in Studio would look."""
    colours = {m.name: (m.main, m.glow) for m in fiche.materials}
    verts, quads, colors, glow = [], [], [], []
    unit = np.asarray([(x, y, z) for x in (0, 1) for y in (0, 1) for z in (0, 1)], dtype=float) * 2 - 1
    index = {tuple(int(v) for v in (corner + 1) // 2): i for i, corner in enumerate(unit)}
    for volume in fiche.volumes:
        if volume.cut or volume.paint:
            continue
        a = np.asarray(volume.a)
        if volume.shape == "capsule":
            b = np.asarray(volume.b)
            along = b - a
            length = np.linalg.norm(along)
            z = along / length
            x = np.cross([0.0, 1.0, 0.0], z)
            x = x / np.linalg.norm(x) if np.linalg.norm(x) > 1e-6 else np.asarray([1.0, 0.0, 0.0])
            y = np.cross(z, x)
            r = volume.radii[0]
            half = np.asarray([r * 0.9, r * 0.9, length / 2 + r * 0.6])
            basis, centre = np.stack([x, y, z], axis=1), (a + b) / 2
        else:
            scale = 0.82 if volume.shape == "ellipsoid" else 1.0
            half, basis, centre = np.asarray(volume.radii) * scale, np.eye(3), a
        base = len(verts) * 8
        verts.append(centre + (unit * half) @ basis.T)
        for offsets in FACES.values():
            quads.append([base + index[o] for o in offsets])
            main, glows = colours[volume.material]
            colors.append(main)
            glow.append(glows)
    return (np.concatenate(verts), np.asarray(quads, dtype=np.int32),
            np.asarray(colors, dtype=np.uint8), np.asarray(glow))


# ---------------------------------------------------------------- the six styles

STYLES = [
    # key, title, how it is built, what it costs or breaks
    ("blocks", "1 · Bloques clásicos", "Piezas cuadradas lisas, como armadas con Parts en Studio"),
    ("voxel", "2 · Vóxel de tacos (el actual)", "Ladrillos de 0,1 studs con taco: lo que hace hoy el generador"),
    ("lowpoly", "3 · Low poly", "Malla de pocas caras planas, sin textura"),
    ("cartoon", "4 · Cartoon suave", "Formas redondas, cabeza y ojos grandes, patas cortas"),
    ("stylized", "5 · Estilizado", "Malla lisa de formas exageradas, para pintar a mano"),
    ("realistic", "6 · Realista", "Proporciones de animal real, pelo en relieve y materiales PBR"),
]


def main():
    creature, out = sys.argv[1], Path(sys.argv[2]).resolve()
    color = "--color" in sys.argv
    out.mkdir(parents=True, exist_ok=True)
    frames = out / "_frames"
    frames.mkdir(exist_ok=True)
    fiche = fiches.load(Path("fichas") / f"{creature}.toml")
    side = fiche.studs_per_brick

    meshes = {
        "blocks": boxes(fiche),
        "voxel": brick_faces(fiche, side),
        "lowpoly": rounded(fiche, side),
        "cartoon": rounded(cartoon(fiche), side * 0.75),
        "stylized": rounded(stylized(fiche), side * 0.75),
        "realistic": rounded(realistic(fiche), side * 0.5),
    }
    arrays = {}
    for key, (verts, quads, colors, glow) in meshes.items():
        arrays[f"{key}/verts"] = verts.astype(np.float32)
        arrays[f"{key}/quads"] = quads
        arrays[f"{key}/colors"] = colors
        arrays[f"{key}/glow"] = glow
        print(key, len(verts), "verts", len(quads), "quads", flush=True)
    npz = frames / "styles.npz"
    np.savez(npz, **arrays)
    tile = frames / "stud_512.png"
    stud.make_tile().save(tile)

    shots = []
    for key, _, _ in STYLES:
        shots.append({"style": key, "out": str(frames / f"{key}_tq.png"), "yaw": 38.0, "pitch": 16.0})
        shots.append({"style": key, "out": str(frames / f"{key}_side.png"), "yaw": 76.0, "pitch": 9.0})
    job = {"npz": str(npz), "tile": str(tile), "grey": not color, "size": 720, "side": side,
           "target": [0.0, 2.3, -0.35], "half": 4.3, "shots": shots, "stats": str(frames / "stats.json")}
    job_file = frames / "job.json"
    job_file.write_text(json.dumps(job), encoding="utf-8")
    printed = blender.run(HERE / "styles_bpy.py", [str(job_file)], timeout=1800.0,
                          outputs=[Path(s["out"]) for s in shots])
    stats = json.loads(Path(job["stats"]).read_text(encoding="utf-8"))
    # The real count of the generator, whose mesh merges the faces of neighbouring bricks.
    from gen import mesh, pipeline
    stats["voxel"] = sum(mesh.triangle_count(piece.mesh) for piece in pipeline.build(fiche).pieces)

    # The sheet: two styles per row, each with its three-quarter view and its side.
    cell, gap, head = 720, 14, 74
    card_w, card_h = 2 * cell, head + cell
    made = Image.new("RGB", (2 * card_w + 3 * gap, 70 + 3 * (card_h + gap)), sheet.BACKGROUND)
    draw = ImageDraw.Draw(made)
    title = f"{fiche.name} · una propuesta por estilo" + (" · a color (orientativo)" if color else " · silueta")
    draw.text((gap, 14), title, fill=sheet.INK, font=sheet.font(34))
    for number, (key, name, how) in enumerate(STYLES):
        x = gap + (number % 2) * (card_w + gap)
        y = 70 + (number // 2) * (card_h + gap)
        draw.rectangle([x, y, x + card_w - 1, y + card_h - 1], outline=(200, 198, 190))
        draw.text((x + 12, y + 8), name, fill=sheet.INK, font=sheet.font(28))
        cost = f"{stats[key]:,}".replace(",", ".") + " triángulos"
        if key == "blocks":
            cost = f"{len(meshes[key][1]) // 6} piezas"
        draw.text((x + 12, y + 44), f"{how} · {cost}", fill=sheet.INK, font=sheet.font(19))
        for column, view in enumerate(("tq", "side")):
            with Image.open(frames / f"{key}_{view}.png") as frame:
                made.paste(sheet.on_background(frame), (x + column * cell, y + head))
    path = out / ("styles_color.png" if color else "styles_silhouette.png")
    made.save(path)
    print("wrote", path)


if __name__ == "__main__":
    main()
