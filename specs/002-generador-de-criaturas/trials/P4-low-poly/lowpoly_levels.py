"""The low poly proposal at several triangle counts, side by side.

Usage (from creatures/): py lowpoly_levels.py <fiche id> <out folder> [--color]
"""

import json
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import styles_build as sb  # noqa: E402
from gen import blender, fiche as fiches, sheet, stud  # noqa: E402

LEVELS = (1500, 3000, 5000, 8000, 12000, 16000)


def main():
    creature, out = sys.argv[1], Path(sys.argv[2]).resolve()
    color = "--color" in sys.argv
    frames = out / "_frames"
    frames.mkdir(parents=True, exist_ok=True)
    fiche = fiches.load(Path("fichas") / f"{creature}.toml")
    verts, quads, colors, glow = sb.rounded(fiche, fiche.studs_per_brick * 0.6)
    arrays, finishes, shots = {}, {}, []
    for level in LEVELS:
        key = f"lp{level}"
        arrays[f"{key}/verts"] = verts.astype(np.float32)
        arrays[f"{key}/quads"] = quads
        arrays[f"{key}/colors"] = colors
        arrays[f"{key}/glow"] = glow
        finishes[key] = {"roughness": 0.9, "relax": 6, "triangles": level, "shade": "flat"}
        shots.append({"style": key, "out": str(frames / f"{key}_tq.png"), "yaw": 38.0, "pitch": 16.0})
        shots.append({"style": key, "out": str(frames / f"{key}_side.png"), "yaw": 76.0, "pitch": 9.0})
    npz, tile = frames / "levels.npz", frames / "stud_512.png"
    np.savez(npz, **arrays)
    stud.make_tile().save(tile)
    job = {"npz": str(npz), "tile": str(tile), "grey": not color, "size": 720, "side": fiche.studs_per_brick,
           "target": [0.0, 2.3, -0.35], "half": 4.3, "shots": shots, "stats": str(frames / "stats.json"),
           "finishes": finishes}
    job_file = frames / "job.json"
    job_file.write_text(json.dumps(job), encoding="utf-8")
    blender.run(Path(__file__).resolve().parent / "styles_bpy.py", [str(job_file)], timeout=1800.0,
                outputs=[Path(s["out"]) for s in shots])
    stats = json.loads(Path(job["stats"]).read_text(encoding="utf-8"))
    cell, gap, head = 720, 14, 56
    card_w, card_h = 2 * cell, head + cell
    made = Image.new("RGB", (2 * card_w + 3 * gap, 70 + 3 * (card_h + gap)), sheet.BACKGROUND)
    draw = ImageDraw.Draw(made)
    draw.text((gap, 14), f"{fiche.name} · low poly, de 1.500 a 16.000 triángulos", fill=sheet.INK, font=sheet.font(34))
    for number, level in enumerate(LEVELS):
        key = f"lp{level}"
        x = gap + (number % 2) * (card_w + gap)
        y = 70 + (number // 2) * (card_h + gap)
        draw.rectangle([x, y, x + card_w - 1, y + card_h - 1], outline=(200, 198, 190))
        draw.text((x + 12, y + 10), f"{stats[key]:,} triángulos".replace(",", "."), fill=sheet.INK, font=sheet.font(28))
        for column, view in enumerate(("tq", "side")):
            with Image.open(frames / f"{key}_{view}.png") as frame:
                made.paste(sheet.on_background(frame), (x + column * cell, y + head))
    path = out / ("lowpoly_levels_color.png" if color else "lowpoly_levels.png")
    made.save(path)
    print("wrote", path)


main()
