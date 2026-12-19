"""Design C in low poly at 3,000 triangles, with three other horns. Exploration.

Usage (from creatures/): py horn_options.py <fiche id> <out folder>
"""

import dataclasses
import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import styles_build as sb  # noqa: E402
import lowpoly_proposals as lp  # noqa: E402
from gen import blender, fiche as fiches, sheet, stud  # noqa: E402

TRIANGLES = 3000

# Each horn: the points of its spine as (y, z, radius), from the root to the tip.
HORNS = [
    ("h1", "1 · De rinoceronte", "Nace sobre el hocico, grueso, y se curva hacia arriba y atrás",
     [(2.3, -2.9, 0.4), (2.95, -3.14, 0.33), (3.5, -3.16, 0.23), (3.95, -3.0, 0.12), (4.22, -2.8, 0.045)]),
    ("h2", "2 · De ariete", "Nace de la frente, apunta hacia delante y sube en la punta",
     [(2.92, -2.5, 0.42), (3.18, -2.98, 0.35), (3.34, -3.4, 0.26), (3.6, -3.72, 0.14), (3.98, -3.92, 0.045)]),
    ("h3", "3 · De íbice", "Nace de la frente y se arquea hacia arriba y atrás, sobre la nuca",
     [(2.92, -2.52, 0.42), (3.5, -2.66, 0.35), (3.98, -2.5, 0.26), (4.24, -2.16, 0.14), (4.3, -1.84, 0.045)]),
]


def with_horn(base, spine):
    volumes = [volume for volume in base.volumes if not volume.name.startswith("horn")]
    for index in range(len(spine) - 1):
        (y0, z0, r0), (y1, z1, r1) = spine[index], spine[index + 1]
        volumes.append(lp.cone(f"horn_{index}", "Horn", (0.0, y0, z0), (0.0, y1, z1), r0, r1, "horn", 0.06))
    return dataclasses.replace(base, volumes=tuple(volumes))


def main():
    creature, out = sys.argv[1], Path(sys.argv[2]).resolve()
    frames = out / "_frames"
    frames.mkdir(parents=True, exist_ok=True)
    fiche = fiches.load(Path("fichas") / f"{creature}.toml")
    main_of = {tone: m.main for m in fiche.materials for tone in (m.light, m.main, m.shade)}
    base = lp.design_c(fiche)
    arrays, finishes, shots = {}, {}, []
    views = (("tq", 38.0, 16.0), ("side", 80.0, 8.0), ("front", 8.0, 10.0))
    for key, _, _, spine in HORNS:
        verts, quads, colors, glow = sb.rounded(with_horn(base, spine), fiche.studs_per_brick * 0.5)
        arrays[f"{key}/verts"] = verts.astype(np.float32)
        arrays[f"{key}/quads"] = quads
        arrays[f"{key}/colors"] = np.asarray([main_of[tuple(int(c) for c in colour)] for colour in colors], np.uint8)
        arrays[f"{key}/glow"] = glow
        finishes[key] = {"roughness": 0.9, "relax": 4, "triangles": TRIANGLES, "shade": "flat"}
        for view, yaw, pitch in views:
            shots.append({"style": key, "out": str(frames / f"{key}_{view}.png"), "yaw": yaw, "pitch": pitch})
    npz, tile = frames / "horns.npz", frames / "stud_512.png"
    np.savez(npz, **arrays)
    stud.make_tile().save(tile)
    job = {"npz": str(npz), "tile": str(tile), "grey": "--grey" in sys.argv, "size": 680,
           "side": fiche.studs_per_brick, "target": [0.0, 2.35, -0.45], "half": 4.3, "shots": shots,
           "stats": str(frames / "stats.json"), "finishes": finishes}
    job_file = frames / "job.json"
    job_file.write_text(json.dumps(job), encoding="utf-8")
    blender.run(Path(__file__).resolve().parent / "styles_bpy.py", [str(job_file)], timeout=1800.0,
                outputs=[Path(s["out"]) for s in shots])
    stats = json.loads(Path(job["stats"]).read_text(encoding="utf-8"))

    cell, gap, head = 680, 14, 78
    row_h = head + cell
    made = Image.new("RGB", (3 * cell + 2 * gap, 70 + len(HORNS) * (row_h + gap)), sheet.BACKGROUND)
    draw = ImageDraw.Draw(made)
    draw.text((gap, 14), f"{fiche.name} · silueta C en low poly · tres cuernos", fill=sheet.INK, font=sheet.font(34))
    for number, (key, name, how, _) in enumerate(HORNS):
        x, y = gap, 70 + number * (row_h + gap)
        draw.rectangle([x, y, x + 3 * cell - 1, y + row_h - 1], outline=(200, 198, 190))
        draw.text((x + 12, y + 8), name, fill=sheet.INK, font=sheet.font(30))
        cost = f"{stats[key]:,}".replace(",", ".")
        draw.text((x + 12, y + 46), f"{how} · {cost} triángulos", fill=sheet.INK, font=sheet.font(20))
        for column, (view, _, _) in enumerate(views):
            with Image.open(frames / f"{key}_{view}.png") as frame:
                made.paste(sheet.on_background(frame), (x + column * cell, y + head))
    path = out / "horn_options.png"
    made.save(path)
    print("wrote", path)


if __name__ == "__main__":
    main()
