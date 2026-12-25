"""What every picture of the page is made of: the meshes of the game, who plays (hero.py) and the paint that goes on
top. Beasts, maps and carts are the ones the game draws."""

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
        self.players = 0
        self.bubbles: list[dict] = []
        self.lamps: list[dict] = []

    def _keep(self, name: str, points, triangles, colors, uvs=None, normals=None) -> None:
        parts = {"points": points, "triangles": triangles, "colors": colors, "uvs": uvs, "normals": normals}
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

    def snore(self, where, yaw=0.0, size=1.0, color="#fff6c8") -> None:
        """Three Z that go up from a nose, each larger: from far, a beast that sleeps is a dark heap without them.
        They look to -z, or where `yaw` turns them."""
        import hero

        up = 0.0
        for k, big in enumerate((0.7, 1.0, 1.4)):
            for n, (dy, spin, long) in enumerate(((0.5, 0, 1.12), (0, -45, 1.2), (-0.5, 0, 1.12))):
                name = f"z{n}{color}"
                corner, normals = hero.soft(*hero.box((long, 0.27, 0.3), 0.06))
                self._keep(name, corner, np.arange(len(corner)).reshape(-1, 3), np.tile(hero.rgb(color), (len(corner), 1)), None, normals)
                side = -1.05 * k * size
                place = at(*where, yaw=yaw) @ at(x=side, y=up, roll=8 - 7 * k, scale=big * size) @ at(y=dy, roll=spin)
                self.put(name, "glow", place, strength=0.9, shadow=False)
            up += 1.75 * big * size

    def player(self, where: np.ndarray, pose: dict, face="shush", look: str | None = None, floats=False) -> None:
        """Who plays, dressed as `look` says and with its lowest point on the ground."""
        import hero

        look, self.players = look or hero.CHOSEN, self.players + 1
        for part, mesh in hero.dressed(look, pose, floats).items():
            name = f"player{self.players}.{part}"
            self._keep(name, **mesh)
            self.put(name, part, where, **({"image": str(hero.face_of(look, face))} if part == "face" else {}))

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
        return self.shoot(name, [{"size": list(size), "camera": camera}], sky, samples, **more)[0]

    def shoot(self, name: str, shots: list[dict], sky, samples: int = 0, **more) -> list[tuple[Image.Image, Image.Image]]:
        """Several pictures of the same things, each with its `size` and its `camera`."""
        out = WORK / name
        out.mkdir(parents=True, exist_ok=True)
        np.savez(out / "meshes.npz", **self.meshes)
        tile().save(out / "stud.png")
        ends = [""] if len(shots) == 1 else [f"-{k}" for k in range(len(shots))]
        files = [(out / f"beauty{end}.png", out / f"glow{end}.png") for end in ends]
        shots = [{**shot, "out": str(a), "glow_out": str(b)} for shot, (a, b) in zip(shots, files)]
        spec = {
            "meshes": str(out / "meshes.npz"), "texture": str(out / "stud.png"), "objects": self.objects,
            "bubbles": self.bubbles, "lamps": self.lamps, "sky": sky,
            "shots": shots, "samples": samples, **more,
        }  # fmt: skip
        (out / "scene.json").write_text(json.dumps(spec), encoding="utf-8")
        blender.run(HERE / "bpy_paint.py", [str(out / "scene.json")], 1800, [f for pair in files for f in pair])
        return [(Image.open(a).convert("RGBA"), Image.open(b).convert("RGB")) for a, b in files]


# --- the player -----------------------------------------------------------------------------------


def studio(file: str) -> Path:
    """A file of the content folder that Roblox Studio brings."""
    return sorted(Path.home().glob(f"AppData/Local/Roblox/Versions/*/content/{file}"))[0]


@lru_cache
def dummy_head() -> dict[str, np.ndarray]:
    """The head of the R15 body as it is in Studio, a mesh of version 2.00, a stud and a quarter tall as its character has it."""
    raw = studio("avatar/heads/head.mesh").read_bytes()
    assert raw.startswith(b"version 2.00\n"), raw[:16]
    start = raw.index(b"\n") + 1
    header, wide = int.from_bytes(raw[start : start + 2], "little"), raw[start + 2]
    points, faces = (int.from_bytes(raw[start + k : start + k + 4], "little") for k in (4, 8))
    at = start + header
    table = np.frombuffer(raw, np.uint8, points * wide, at).reshape(points, wide)
    values = table[:, :32].copy().view("<f4").reshape(points, 8)
    triangles = np.frombuffer(raw, "<u4", faces * 3, at + points * wide).reshape(faces, 3)
    return {"dummy.head/points": values[:, :3] * 1.04, "dummy.head/normals": values[:, 3:6], "dummy.head/triangles": triangles}


# --- on top of the picture ------------------------------------------------------------------------


def font(size: int) -> ImageFont.FreeTypeFont:
    """The letters of the buttons of the game: Montserrat (SIL OFL), as Roblox Studio brings it."""
    return ImageFont.truetype(str(studio("fonts/Montserrat-Black.ttf")), size)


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
    # The edges of an O nearly meet in its middle: what is left between them is filled.
    closed = layer.getchannel("A").filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MinFilter(9))
    whole = Image.new("RGBA", layer.size, edge)
    whole.putalpha(closed)
    whole.alpha_composite(layer)
    layer = whole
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
