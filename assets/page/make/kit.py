"""What every picture of the page is made of: the meshes of the game, the faces of the player and the paint
that goes on top. Nothing here is a new model: beasts, maps and carts are the ones the game draws."""

from __future__ import annotations

import json
import math
import os
import sys
from functools import lru_cache
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[3]
# A creature another line still works on: PAGE_CREATURES is the generator that builds it, and PAGE_BEASTS says
# where its meshes are, as `meadow_legendary=<folder with reduced.npz>`, several with a `;`.
sys.path[:0] = [str(ROOT), os.environ.get("PAGE_CREATURES", str(ROOT / "creatures"))]
from gen import asleep, blender, clips, fiche as fiches, reduce  # noqa: E402
from mapgen.sheet import drawn  # noqa: E402
from mapgen.stud import tile  # noqa: E402

WORK = Path("D:/desa-studio-trabajo/tanda1/l1")
HERE = Path(__file__).resolve().parent


# --- places ---------------------------------------------------------------------------------------


def at(x=0.0, y=0.0, z=0.0, yaw=0.0, scale=1.0, pitch=0.0, roll=0.0) -> np.ndarray:
    """Where a thing goes: turned `yaw` degrees to its left, then moved."""
    a, b, c = (math.radians(v) for v in (yaw, pitch, roll))
    turn_y = np.array([[math.cos(a), 0, math.sin(a)], [0, 1, 0], [-math.sin(a), 0, math.cos(a)]])
    turn_x = np.array([[1, 0, 0], [0, math.cos(b), -math.sin(b)], [0, math.sin(b), math.cos(b)]])
    turn_z = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]])
    made = np.eye(4)
    made[:3, :3] = turn_y @ turn_x @ turn_z * scale
    made[:3, 3] = (x, y, z)
    return made


# --- the beasts -----------------------------------------------------------------------------------


FOLDERS = {n: Path(p) for n, _, p in (one.partition("=") for one in os.environ.get("PAGE_BEASTS", "").split(";")) if n}


def folder(name: str) -> Path:
    return FOLDERS.get(name, ROOT / "creatures" / "approved" / name)


@lru_cache
def fiche_of(name: str):
    near = folder(name)
    root = next((p for p in near.parents if p.name == "creatures"), ROOT / "creatures")
    return fiches.load(root / "fichas" / f"{name}.toml")


@lru_cache
def beast_meshes(name: str, mutation: str | None):
    where = folder(name)
    return reduce.load((where / "mutations" / mutation if mutation else where) / reduce.FILE)


class Scene:
    """The things of a picture: what it draws, once each, and where."""

    def __init__(self) -> None:
        self.meshes: dict[str, np.ndarray] = {}
        self.objects: list[dict] = []
        self.people: list[dict] = []
        self.bubbles: list[dict] = []
        self.lamps: list[dict] = []

    def _keep(self, name: str, points, triangles, colors, uvs=None) -> None:
        parts = {"points": points, "triangles": triangles, "colors": colors, "uvs": uvs}
        self.meshes |= {f"{name}/{k}": v for k, v in parts.items() if v is not None}

    def put(self, name: str, kind: str, where: np.ndarray, **more) -> None:
        self.objects.append({"mesh": name, "kind": kind, "matrix": where.reshape(-1).tolist(), **more})

    def beast(self, name: str, where: np.ndarray, mutation: str | None = None, clip: tuple[str, float] | None = None,
              strength: float = 1.6) -> None:  # fmt: skip
        """A beast asleep or, with `clip` (its name and the seconds into it), awake in that pose."""
        made, base = beast_meshes(name, mutation), f"{name}.{mutation}"
        if clip is None:
            parts = [(made.sleep_body, "beast", np.eye(4), "asleep"), (made.sleep_glow, "glow", np.eye(4), "asleep.glow")]
        else:
            fiche = fiche_of(name)
            pose = clips.pose_at(fiche, clips.make(fiche)[clip[0]], clip[1])
            pivots = {bone.name: bone.pivot for bone in fiche.bones}
            glows = {bone.name for bone in fiche.bones if bone.glow}
            parts = []
            for piece, mesh in made.pieces.items():
                shift = np.eye(4)
                shift[:3, 3] = pivots[piece]
                parts.append((mesh, "glow" if piece in glows else "beast", pose[piece] @ shift, piece))
        for mesh, kind, own, label in parts:
            if mesh is None:
                continue
            key = f"{base}.{label}"
            if f"{key}/points" not in self.meshes:
                self._keep(key, mesh.positions, mesh.triangles, mesh.colors)
            self.put(key, kind, where @ own, **({"strength": strength} if kind == "glow" else {}))

    def snout(self, name: str, where: np.ndarray) -> np.ndarray:
        """Where the nose of a sleeping beast is."""
        fiche = fiche_of(name)
        nose = asleep.matrices(fiche)[fiche.points_asleep["snout"]] @ np.append(fiche.points["snout"][1], 1.0)
        return (where @ nose)[:3]

    def bubble(self, where, radius: float, color: str = "#dff4ff") -> None:
        self.bubbles.append({"at": [float(v) for v in where], "radius": radius, "color": color})

    def player(self, where: np.ndarray, face: str, look: dict, pose: dict, **more) -> None:
        self.people.append({"matrix": where.reshape(-1).tolist(), "face": str(face_of(face)), "look": look, "pose": pose, **more})

    def pieces(self, made: dict, places: list[dict], move: np.ndarray | None = None, strength: float = 2.0) -> None:
        """The pieces of the map, as mapgen lays them, all of them moved by `move`."""
        move = np.eye(4) if move is None else move
        for place in places:
            x, y, z = place["at"]
            where = move @ at(x, y, z, yaw=90 * place.get("turn", 0), scale=place.get("scale", 1))
            for name, kind in ((place["mesh"], "studs"), (f"{place['mesh']}/glow", "glow")):
                if name not in made:
                    continue
                key = name.replace("/", ".")
                if f"{key}/points" not in self.meshes:
                    mesh = made[name]
                    self._keep(key, mesh.points, mesh.triangles, mesh.colors, mesh.uvs)
                more = {"strength": strength} if kind == "glow" else {"tint": place.get("tint")}
                self.put(key, kind, where, **more)

    def mesh(self, name: str, made, where: np.ndarray, kind: str = "studs", **more) -> None:
        """A mesh of mapgen or cartgen that is not a piece of the map."""
        self._keep(name, made.points, made.triangles, made.colors, made.uvs)
        self.put(name, kind, where, **more)

    def lamp(self, kind: str, where, power: float, color: str, to=(0, 0, 0), **more) -> None:
        self.lamps.append({"type": kind, "at": list(map(float, where)), "to": list(map(float, to)), "power": power, "color": color, **more})

    def paint(self, name: str, size, camera: dict, sky, samples: int = 0, **more) -> tuple[Image.Image, Image.Image]:
        """The picture and, apart, only what gives light off."""
        out = WORK / name
        out.mkdir(parents=True, exist_ok=True)
        np.savez(out / "meshes.npz", **self.meshes)
        tile().save(out / "stud.png")
        files = [out / "beauty.png", out / "glow.png"]
        spec = {
            "meshes": str(out / "meshes.npz"), "texture": str(out / "stud.png"), "objects": self.objects,
            "people": self.people, "bubbles": self.bubbles, "lamps": self.lamps, "sky": sky, "size": list(size),
            "camera": camera, "samples": samples, "out": str(files[0]), "glow_out": str(files[1]), **more,
        }  # fmt: skip
        (out / "scene.json").write_text(json.dumps(spec), encoding="utf-8")
        blender.run(HERE / "bpy_paint.py", [str(out / "scene.json")], 1800, files)
        return Image.open(files[0]).convert("RGBA"), Image.open(files[1]).convert("RGB")


# --- the player -----------------------------------------------------------------------------------

SUNNY = {"skin": "#eaa67c", "top": "#ffb31a", "trim": "#e8830c", "pants": "#2b3a67", "shoes": "#e5484d", "hair": "#4a2a1c", "cut": "tufts"}
MINT = {"skin": "#b87a50", "top": "#23c4a4", "trim": "#0f8f7a", "pants": "#4b3b78", "shoes": "#ffd23f", "hair": "#1f1a24", "cut": "tail"}
CORAL = {"skin": "#eeb48c", "top": "#f2557a", "trim": "#b92e58", "pants": "#27324a", "shoes": "#38b6ff", "hair": "#c4682a", "cut": "tufts"}


def face_of(kind: str) -> Path:
    """The face of a player, drawn by us: `shh`, `strain`, `panic` or `joy`."""
    out = WORK / "faces" / f"{kind}.png"
    out.parent.mkdir(parents=True, exist_ok=True)
    n = 1024
    face = Image.new("RGBA", (n, n), (0, 0, 0, 0))
    pen, ink, white = ImageDraw.Draw(face), "#22161a", "#ffffff"

    def eye(x, y, wide, tall, look=(0, 0), iris=0.62):
        pen.ellipse((x - wide - 14, y - tall - 14, x + wide + 14, y + tall + 14), ink)
        pen.ellipse((x - wide, y - tall, x + wide, y + tall), white)
        r = wide * iris
        a, b = x + look[0], y + look[1]
        pen.ellipse((a - r, b - r * 1.15, a + r, b + r * 1.15), ink)
        pen.ellipse((a - r * 0.55, b - r * 0.8, a + r * 0.05, b - r * 0.2), white)

    def brow(x, y, wide, tilt, thick=40):
        pen.line((x - wide, y + tilt, x + wide, y - tilt), ink, thick)
        for s in (-1, 1):
            pen.ellipse((x + s * wide - thick / 2, y - s * tilt - thick / 2, x + s * wide + thick / 2, y - s * tilt + thick / 2), ink)

    if kind == "shh":
        eye(310, 470, 108, 150, (46, 24)), eye(714, 470, 108, 150, (46, 24))
        brow(290, 236, 92, 34), brow(734, 236, 92, -34)
        pen.ellipse((462, 740, 562, 836), ink)
        pen.ellipse((486, 770, 538, 822), "#b5413f")
    elif kind == "strain":
        eye(310, 470, 104, 128, (-30, -40), 0.5), eye(714, 470, 104, 128, (-30, -40), 0.5)
        brow(300, 258, 96, 44), brow(724, 258, 96, -44)
        pen.rounded_rectangle((300, 706, 724, 872), 70, ink)
        pen.rounded_rectangle((324, 728, 700, 850), 52, white)
        for x in range(399, 700, 75):
            pen.line((x, 728, x, 850), ink, 14)
        pen.line((324, 789, 700, 789), ink, 14)
    elif kind == "panic":
        eye(300, 440, 124, 164, (0, 10), 0.42), eye(724, 440, 124, 164, (0, 10), 0.42)
        brow(290, 196, 96, 50), brow(734, 196, 96, -50)
        pen.rounded_rectangle((330, 684, 694, 936), 116, ink)
        pen.rounded_rectangle((396, 706, 628, 756), 20, white)
        pen.ellipse((404, 806, 620, 930), "#c9484a")
    else:
        eye(310, 460, 104, 136, (0, 0), 0.7), eye(714, 460, 104, 136, (0, 0), 0.7)
        brow(300, 240, 90, 14), brow(724, 240, 90, -14)
        pen.pieslice((296, 560, 728, 912), 0, 180, ink)
        pen.pieslice((330, 596, 694, 880), 0, 180, "#c9484a")
        pen.rectangle((352, 736, 672, 778), white)
    face.resize((512, 512), Image.LANCZOS).save(out)
    return out


# --- on top of the picture ------------------------------------------------------------------------


def font(size: int) -> ImageFont.FreeTypeFont:
    """The letters of the buttons of the game: Montserrat (SIL OFL), as Roblox Studio brings it."""
    found = sorted(Path.home().glob("AppData/Local/Roblox/Versions/*/content/fonts/Montserrat-Black.ttf"))
    return ImageFont.truetype(str(found[0]), size)


def halo(picture: Image.Image, glow: Image.Image, sizes=((6, 0.5), (22, 0.5), (60, 0.45))) -> Image.Image:
    """The light round what glows, for a picture `sizes` were set at 1024 across."""
    base, unit = np.asarray(picture.convert("RGB"), float) / 255, picture.width / 1024
    for radius, share in sizes:
        soft = np.asarray(glow.filter(ImageFilter.GaussianBlur(radius * unit)), float) / 255
        base = 1 - (1 - base) * (1 - np.clip(soft * share, 0, 1))
    return Image.fromarray((np.clip(base, 0, 1) * 255).astype(np.uint8))


def grade(picture: Image.Image, contrast=1.08, color=1.12, dim=0.25, middle=(0.5, 0.5)) -> Image.Image:
    """More contrast and colour, and darker corners."""
    base = np.asarray(picture.convert("RGB"), float) / 255
    grey = base @ np.array((0.299, 0.587, 0.114))
    base = grey[..., None] + (base - grey[..., None]) * color
    base = (base - 0.5) * contrast + 0.5
    h, w = grey.shape
    y, x = np.mgrid[0:h, 0:w]
    far = np.hypot((x / w - middle[0]) / 0.75, (y / h - middle[1]) / 0.75)
    base *= (1 - dim * np.clip(far - 0.45, 0, 1) ** 1.4 * 2)[..., None]
    return Image.fromarray((np.clip(base, 0, 1) * 255).astype(np.uint8))


def words(picture: Image.Image, text: str, middle, size: int, fill=("#fff3b0", "#ffb31a"), edge="#2a1433", tilt=0.0,
          thick=0.13, accent: str | None = None, spacing=0.0) -> None:  # fmt: skip
    """Text as the game writes it: heavy, with a dark edge, a drop and a light that comes from above."""
    letters, w = font(size), int(size * thick)
    left, top, right, bottom = letters.getbbox(text, stroke_width=w)
    wide, tall, room = right - left, bottom - top, size // 2
    layer = Image.new("RGBA", (wide + 2 * room, tall + 2 * room), (0, 0, 0, 0))
    pen, spot = ImageDraw.Draw(layer), (room - left, room - top)
    drop = int(size * 0.09)
    for step in range(drop, -1, -1):
        pen.text((spot[0], spot[1] + step), text, edge, letters, stroke_width=w, stroke_fill=edge)
    mask = Image.new("L", layer.size, 0)
    ImageDraw.Draw(mask).text(spot, text, 255, letters)
    high, low = (np.array([int(c[i : i + 2], 16) for i in (1, 3, 5)], float) for c in fill)
    share = np.clip((np.arange(layer.height) - room - w) / max(tall - 2 * w, 1), 0, 1)[:, None]
    tones = np.repeat((high + (low - high) * share)[:, None, :], layer.width, 1).astype(np.uint8)
    layer.paste(Image.fromarray(tones), (0, 0), mask)
    # A line of light along the top of each letter.
    lit = np.asarray(mask, float) - np.asarray(mask.transform(mask.size, Image.AFFINE, (1, 0, 0, 0, 1, -size * 0.035)), float)
    layer.alpha_composite(Image.merge("RGBA", [Image.new("L", layer.size, 255)] * 3 + [Image.fromarray(np.clip(lit * 0.8, 0, 255).astype(np.uint8))]))
    layer = layer.rotate(tilt, Image.BICUBIC, expand=True)
    picture.paste(layer, (int(middle[0] - layer.width / 2), int(middle[1] - layer.height / 2)), layer)
