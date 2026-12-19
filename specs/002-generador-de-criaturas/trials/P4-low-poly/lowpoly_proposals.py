"""Three low poly designs of one creature, each at 3,000, 5,000 and 8,000 triangles. Exploration.

Usage (from creatures/): py lowpoly_proposals.py <fiche id> <out folder> [--grey]
"""

import dataclasses
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import styles_build as sb  # noqa: E402
from gen import blender, fiche as fiches, sculpt, sheet, stud  # noqa: E402
from gen.fiche import Volume  # noqa: E402

LEVELS = (3000, 5000, 8000)

# ---------------------------------------------------------------- a capsule that tapers

_plain_distance = sculpt._distance


def _distance(volume, points):
    """As the sculpt's, but a capsule whose second radius differs from the first tapers to it."""
    if volume.shape != "capsule" or volume.radii[1] == volume.radii[0]:
        return _plain_distance(volume, points)
    a, b = np.asarray(volume.a), np.asarray(volume.b)
    r1, r2 = volume.radii[0], volume.radii[1]
    ba = b - a
    l2 = float(ba @ ba)
    rr = r1 - r2
    a2 = l2 - rr * rr
    il2 = 1.0 / l2
    pa = points - a
    y = pa @ ba
    z = y - l2
    x2 = ((pa * l2 - np.outer(y, ba)) ** 2).sum(axis=1)
    y2, z2 = y * y * l2, z * z * l2
    k = np.sign(rr) * rr * rr * x2
    far = np.sqrt(x2 + z2) * il2 - r2
    near = np.sqrt(x2 + y2) * il2 - r1
    side = (np.sqrt(x2 * a2 * il2) + y * rr) * il2 - r1
    return np.where(np.sign(z) * a2 * z2 > k, far, np.where(np.sign(y) * a2 * y2 < k, near, side))


sculpt._distance = _distance


def cone(name, bone, a, b, r1, r2, material, blend=0.0):
    return Volume(name, bone, "capsule", tuple(map(float, a)), tuple(map(float, b)), (r1, r2, r1), material,
                  blend, False, False)


def taper(volume, r1, r2, stretch=1.0):
    a, b = np.asarray(volume.a), np.asarray(volume.b)
    return dataclasses.replace(volume, b=tuple(float(v) for v in a + (b - a) * stretch), radii=(r1, r2, r1))


def edit(fiche, fn, extra=()):
    """`fn(volume)` gives the volume back, changed, or None to drop it."""
    made = [changed for changed in (fn(volume) for volume in fiche.volumes) if changed is not None]
    return dataclasses.replace(fiche, volumes=tuple(made) + tuple(extra))


HORN = {"horn_a": (0.42, 0.38), "horn_b": (0.38, 0.31), "horn_c": (0.31, 0.22), "horn_d": (0.22, 0.12),
        "horn_e": (0.12, 0.045)}


def pointed(volume):
    """What every design shares: spikes, horn, tusks and ears that end in a point."""
    name = volume.name
    if name in HORN:
        return dataclasses.replace(taper(volume, *HORN[name]), blend=0.06)
    if "bristle" in name:
        return taper(volume, volume.radii[0] * 1.35, 0.045, 1.12)
    if name.startswith("tusk_root"):
        return taper(volume, 0.11, 0.09)
    if name.startswith("tusk"):
        return taper(volume, 0.09, 0.04, 1.1)
    if name.startswith("ear"):
        return taper(volume, 0.15, 0.05)
    return volume


# ---------------------------------------------------------------- the three designs


def design_a(fiche):
    """The approved silhouette as it is, with everything that sticks out brought to a point."""
    return edit(fiche, pointed)


def design_b(fiche):
    """Armoured ram: hard planes, a bony plate on the brow, a ringed horn and few thick spikes."""
    keep = ("bristle_b", "bristle_c", "bristle_d", "bristle_e", "bristle_f", "bristle_g")
    grow = sb.about((0, 2.4, -0.95), 1.08)

    def fn(volume):
        name = volume.name
        if "bristle" in name:
            if name not in keep:
                return None
            return taper(volume, 0.24, 0.05, 1.25)
        volume = pointed(volume)
        if name == "boss":
            return dataclasses.replace(volume, shape="box", a=(0.0, 2.94, -2.52), radii=(0.56, 0.24, 0.46), blend=0.05)
        if name == "snout":
            return dataclasses.replace(volume, shape="box", radii=(0.3, 0.26, 0.12), blend=0.04)
        if name.startswith("hoof"):
            return dataclasses.replace(volume, shape="box", radii=(0.27, 0.21, 0.33), blend=0.04)
        if name in ("withers", "brisket", "neck") or name.startswith("shoulder"):
            volume = sb.move(volume, grow, 1.08)
        if volume.bone == "Body" or volume.bone.startswith("Leg"):
            return dataclasses.replace(volume, blend=volume.blend * 0.3)
        return volume

    rings = []
    for volume in fiche.volumes:
        if volume.name in ("horn_a", "horn_b", "horn_c", "horn_d"):
            a, b = np.asarray(volume.a), np.asarray(volume.b)
            along = (b - a) / np.linalg.norm(b - a)
            for share in (0.3, 0.8):
                middle = a + (b - a) * share
                radius = HORN[volume.name][0] + (HORN[volume.name][1] - HORN[volume.name][0]) * share + 0.055
                rings.append(cone(f"ring_{volume.name}_{share}", "Horn", middle - along * 0.035,
                                  middle + along * 0.035, radius, radius, "horn"))
    # A plate of bone down the nose, from the brow to the snout.
    plate = Volume("nose_plate", "Head", "box", (0.0, 2.5, -2.92), None, (0.2, 0.1, 0.3), "dark", 0.04, False, False)
    return edit(fiche, fn, extra=rings + [plate])


def design_c(fiche):
    """Bison hump: a tall, shaggy front, a beard, narrow hindquarters and longer tusks and horn."""
    horn_root = (0.0, 3.0, -2.5)
    shrink = sb.about((0, 2.1, 1.6), 0.88)
    lift = sb.about((0, 2.2, -0.95), 1.1)
    longer = sb.about(horn_root, 1.1)

    def fn(volume):
        name = volume.name
        if "bristle" in name or name == "crest":
            return None
        volume = pointed(volume)
        if name in HORN:
            return sb.move(volume, longer, 1.0)
        if name == "withers":
            return sb.move(volume, lift, 1.1)
        if name == "rump" or name.startswith("haunch"):
            return sb.move(volume, shrink, 0.88)
        if name.startswith("tusk") and not name.startswith("tusk_root"):
            a, b = np.asarray(volume.a), np.asarray(volume.b)
            tip = a + (b - a) * 1.7 + np.asarray([0.0, 0.0, 0.12])
            return dataclasses.replace(volume, b=tuple(float(v) for v in tip), radii=(0.1, 0.04, 0.1))
        return volume

    bare = edit(fiche, fn)

    def top(x, z):
        """How high the body stands over (x, z)."""
        ys = np.arange(4.7, 2.0, -0.02)
        points = np.stack([np.full_like(ys, x), ys, np.full_like(ys, z)], axis=1)
        inside = sb.field(bare, points) < 0
        return float(ys[np.argmax(inside)]) if inside.any() else None

    spikes = []
    rng = np.random.default_rng(7)
    for row, z in enumerate(np.linspace(-1.75, 0.75, 10)):
        for x in ((-0.5, 0.0, 0.5) if row % 2 == 0 else (-0.26, 0.26)):
            y = top(x, z)
            if y is None or y < 3.2:
                continue
            length = 0.42 * (1.0 - 0.45 * abs(z + 0.7) / 1.5) * float(rng.uniform(0.8, 1.15))
            tip = (x * 1.35, min(y + length, 4.5), z + 0.22)
            spikes.append(cone(f"hump_{row}_{x}", "Body", (x, y - 0.12, z), tip, 0.15, 0.045, "dark"))
    # The beard and the tuft of the chest: clumps that hang, pointing down and back.
    for index, (x, y, z, length) in enumerate((
            (0.0, 1.62, -2.75, 0.5), (-0.16, 1.64, -2.55, 0.46), (0.16, 1.64, -2.55, 0.46), (0.0, 1.7, -2.35, 0.55),
            (0.0, 1.55, -1.75, 0.5), (-0.3, 1.6, -1.6, 0.42), (0.3, 1.6, -1.6, 0.42), (0.0, 1.35, -1.45, 0.4))):
        bone = "Head" if z < -2.2 else "Body"
        spikes.append(cone(f"beard_{index}", bone, (x, y, z), (x * 1.2, y - length, z + 0.16), 0.15, 0.045, "dark"))
    return dataclasses.replace(bare, volumes=bare.volumes + tuple(spikes))


DESIGNS = [
    ("a", "A · Fiel a la silueta", "La Snorehorn de la silueta, con cuerno, cerdas y colmillos acabados en punta", design_a),
    ("b", "B · Carnero acorazado", "Planos duros, placa de hueso en la frente y el hocico, cuerno con anillos y seis púas gruesas", design_b),
    ("c", "C · Joroba de bisonte", "Joroba alta y peluda, barba y mechón en el pecho, cuartos traseros estrechos, cuerno y colmillos más largos", design_c),
]


def main():
    creature, out = sys.argv[1], Path(sys.argv[2]).resolve()
    grey = "--grey" in sys.argv
    frames = out / "_frames"
    frames.mkdir(parents=True, exist_ok=True)
    fiche = fiches.load(Path("fichas") / f"{creature}.toml")
    # One flat colour per material: in low poly the light does the shading.
    main_of = {}
    for material in fiche.materials:
        for tone in (material.light, material.main, material.shade):
            main_of[tone] = material.main

    arrays, finishes, shots = {}, {}, []
    for key, _, _, design in DESIGNS:
        verts, quads, colors, glow = sb.rounded(design(fiche), fiche.studs_per_brick * 0.5)
        flat = np.asarray([main_of[tuple(int(c) for c in colour)] for colour in colors], dtype=np.uint8)
        print(key, len(quads), "quads", flush=True)
        for level in LEVELS:
            name = f"{key}{level}"
            arrays[f"{name}/verts"] = verts.astype(np.float32)
            arrays[f"{name}/quads"] = quads
            arrays[f"{name}/colors"] = flat
            arrays[f"{name}/glow"] = glow
            finishes[name] = {"roughness": 0.9, "relax": 4, "triangles": level, "shade": "flat"}
            shots.append({"style": name, "out": str(frames / f"{name}_tq.png"), "yaw": 38.0, "pitch": 16.0})
        shots.append({"style": f"{key}5000", "out": str(frames / f"{key}_side.png"), "yaw": 80.0, "pitch": 8.0})
    npz, tile = frames / "proposals.npz", frames / "stud_512.png"
    np.savez(npz, **arrays)
    stud.make_tile().save(tile)
    job = {"npz": str(npz), "tile": str(tile), "grey": grey, "size": 680, "side": fiche.studs_per_brick,
           "target": [0.0, 2.3, -0.4], "half": 4.2, "shots": shots, "stats": str(frames / "stats.json"),
           "finishes": finishes}
    job_file = frames / "job.json"
    job_file.write_text(json.dumps(job), encoding="utf-8")
    blender.run(Path(__file__).resolve().parent / "styles_bpy.py", [str(job_file)], timeout=1800.0,
                outputs=[Path(s["out"]) for s in shots])
    stats = json.loads(Path(job["stats"]).read_text(encoding="utf-8"))

    cell, gap, head, label = 680, 14, 78, 34
    row_h = head + label + cell
    made = Image.new("RGB", (4 * cell + 2 * gap, 70 + len(DESIGNS) * (row_h + gap)), sheet.BACKGROUND)
    draw = ImageDraw.Draw(made)
    title = f"{fiche.name} · tres propuestas low poly" + (" · silueta" if grey else "")
    draw.text((gap, 14), title, fill=sheet.INK, font=sheet.font(34))
    for number, (key, name, how, _) in enumerate(DESIGNS):
        x, y = gap, 70 + number * (row_h + gap)
        draw.rectangle([x, y, x + 4 * cell - 1, y + row_h - 1], outline=(200, 198, 190))
        draw.text((x + 12, y + 8), name, fill=sheet.INK, font=sheet.font(30))
        draw.text((x + 12, y + 46), how, fill=sheet.INK, font=sheet.font(20))
        cells = [(f"{key}{level}_tq", f"{stats[f'{key}{level}']:,} triángulos".replace(",", ".")) for level in LEVELS]
        cells.append((f"{key}_side", "De lado, a 5.000"))
        for column, (frame_name, caption) in enumerate(cells):
            draw.text((x + column * cell + 12, y + head), caption, fill=sheet.INK, font=sheet.font(22))
            with Image.open(frames / f"{frame_name}.png") as frame:
                made.paste(sheet.on_background(frame), (x + column * cell, y + head + label))
    path = out / ("lowpoly_proposals_silhouette.png" if grey else "lowpoly_proposals.png")
    made.save(path)
    print("wrote", path)


if __name__ == "__main__":
    main()
