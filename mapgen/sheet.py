"""The sheets the user judges: each piece from near, and a zone put together beside its concept."""

from __future__ import annotations

import json
import sys
from pathlib import Path
from typing import Iterable, Sequence

import numpy as np
from PIL import Image, ImageDraw, ImageFont

from .checks import meshes
from .mesher import Mesh
from .piece import Piece
from .stud import tile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(ROOT / "creatures"))
from gen.blender import run  # noqa: E402

DAY = {"power": 3.6, "color": (1, 0.94, 0.84), "turn": (42, 16, -30), "sky": ("#d9efff", "#4fa8f0"), "air": 0.9}
INK, PAPER = "#f4f4f6", "#1a1b20"
# The pieces whose front is +z, not -z.
LOOK_AT_PLOTS = ("StallFood", "StallPotions", "StallEggs", "StallStraw")


def drawn(pieces: Iterable[Piece]) -> dict[str, Mesh]:
    """The meshes of `pieces` by name; what glows, as `<name>/glow`."""
    found = {}
    for piece in pieces:
        for name, made in zip((piece.name, f"{piece.name}/glow"), meshes(piece, piece.build())):
            if made:
                found[name] = made
    return found


def paint(out: Path, made: dict[str, Mesh], places: Sequence[dict], shots: Sequence[dict], **options) -> list[Path]:
    """Render `shots` of `places` into `out`; a place puts a piece with what glows of it."""
    out.mkdir(parents=True, exist_ok=True)
    tile().save(out / "stud.png")
    np.savez(out / "meshes.npz", **{f"{n}/{k}": v for n, m in made.items() for k, v in vars(m).items()})
    every = []
    for place in places:
        every.append(place)
        if f"{place['mesh']}/glow" in made:
            every.append({**place, "mesh": f"{place['mesh']}/glow", "tint": None})
    every = [p for p in every if p["mesh"] in made]
    files = [out / f"{shot['name']}.png" for shot in shots]
    spec = {
        "meshes": str(out / "meshes.npz"),
        "texture": str(out / "stud.png"),
        "light": options.pop("light", DAY),
        "places": every,
        "shots": [{**shot, "file": str(file)} for shot, file in zip(shots, files)],
        **options,
    }
    scene = out / "scene.json"
    scene.write_text(json.dumps(spec), encoding="utf-8")
    run(HERE / "bpy_render.py", [str(scene)], 300, files)
    return files


def font(size: int) -> ImageFont.FreeTypeFont:
    return ImageFont.truetype("segoeuib.ttf", size)


def pieces_sheet(out: Path, pieces: Sequence[Piece], tints: dict[str, str]) -> Path:
    """One small picture per piece, with its size and its triangles."""
    made = drawn(pieces)
    places, shots, notes = [], [], []
    for piece in pieces:
        points = np.concatenate([made[n].points for n in (piece.name, f"{piece.name}/glow") if n in made])
        low, high = points.min(0), points.max(0)
        middle, size = (low + high) / 2, high - low
        far = float(np.linalg.norm(size)) * 1.35 + 2
        side = 1 if piece.name in LOOK_AT_PLOTS else -1
        eye = middle + np.array((-0.5, 0.45, 0.75 * side)) / np.linalg.norm((0.5, 0.45, 0.75)) * far
        places.append({"mesh": piece.name, "at": (0, 0, 0), "shot": piece.name, "tint": tints.get(piece.name)})
        shots.append({"name": piece.name, "eye": eye.tolist(), "to": middle.tolist(), "lens": 38, "size": (480, 340)})
        count = sum(len(made[n].triangles) for n in (piece.name, f"{piece.name}/glow") if n in made)
        notes.append(f"{size[0]:.0f} x {size[1]:.0f} x {size[2]:.0f} · {count} tri")
    files = paint(out / "near", made, places, shots)
    across, w, h = 5, 480, 340 + 58
    whole = Image.new("RGB", (across * w, -(-len(files) // across) * h), PAPER)
    pen = ImageDraw.Draw(whole)
    for index, (piece, file, note) in enumerate(zip(pieces, files, notes)):
        x, y = index % across * w, index // across * h
        whole.paste(Image.open(file).convert("RGB"), (x, y))
        pen.text((x + 12, y + 340), piece.name, INK, font(22))
        pen.text((x + 12, y + 368), note, "#a9acb8", font(15))
    whole.save(out / "pieces.png")
    return out / "pieces.png"


def beside(concept: Path, new: Path, title: str, out: Path) -> Path:
    """The approved image and the new one, from the same camera."""
    left, right = (Image.open(p).convert("RGB").resize((1280, 720)) for p in (concept, new))
    whole = Image.new("RGB", (2 * 1280 + 20, 720 + 64), PAPER)
    whole.paste(left, (0, 64))
    whole.paste(right, (1300, 64))
    pen = ImageDraw.Draw(whole)
    pen.text((16, 14), f"{title} · diseño aprobado", "#ffd479", font(28))
    pen.text((1316, 14), f"{title} · piezas para el juego", "#8fe388", font(28))
    whole.save(out, quality=92)
    return out


def saved(new: Path, out: Path) -> Path:
    """A picture that has no concept to stand beside."""
    Image.open(new).convert("RGB").save(out, quality=92)
    return out


def column(files: Sequence[Path], shots: Sequence[dict], out: Path) -> Path:
    """Pictures one under the other, each with its title."""
    pictures = [Image.open(file).convert("RGB") for file in files]
    whole = Image.new("RGB", (pictures[0].width, sum(p.height for p in pictures)), PAPER)
    pen, y = ImageDraw.Draw(whole), 0
    for picture, shot in zip(pictures, shots):
        whole.paste(picture, (0, y))
        pen.text((20, y + 14), shot["title"], PAPER, font(30))
        y += picture.height
    whole.save(out, quality=92)
    return out
