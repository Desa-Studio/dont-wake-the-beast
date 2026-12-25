"""The six thumbnails, each a scene of the game with its own maps, carts and beasts.
From the root: py assets/page/make/thumbs.py <letters> [samples]"""

import math
import pickle
import sys
from importlib import import_module

import numpy as np
from PIL import Image, ImageDraw

import kit  # noqa: F401  it says where the generators are
from cartgen.cart import HANDS, HITCH_HEIGHT, HITCH_LENGTH, ROOT_HEIGHT, ROOT_HITCH, seats
from cartgen.carts import CARTS
from hero import SHH, lathe, rgb, soft, star
from cartgen.shape import joined, moved, turn
from mapgen.sheet import DAY as NOON
from kit import WORK, Scene, at, beast_meshes, drawn, grade, halo, words

FULL, DRAFT = (1920, 1080), (960, 540)
DAY = [(0, "#d9efff"), (0.4, "#4fa8f0")]  # from the horizon up


# --- the maps -------------------------------------------------------------------------------------


def biome(name: str):
    """The pieces of a zone, their places as the game has them, and its light. Built once: it is slow."""
    kept = WORK / "maps" / f"{name}.pickle"
    module = import_module(f"mapgen.scenes.{name}")
    if not kept.exists():
        places, shots = module.scene()
        stand_ins = {piece.name for piece in module.STAND_INS}
        if name == "base":
            stand_ins -= {"Field", "FieldWest", "FieldEast", "Row"}
        else:
            stand_ins = {n for n in stand_ins if "Player" in n or "Beast" in n}
        places = [p for p in places if p["mesh"] not in stand_ins]
        wanted = {p["mesh"] for p in places}
        every = {}
        for part in ("canyon", "frost", "gates", "giants", "hazards", "land", "meadow", "nature", "pen", "plaza", "swamp", "volcano"):
            every |= {p.name: p for p in getattr(import_module(f"mapgen.pieces.{part}"), "PIECES", ())}
        every |= {p.name: p for p in module.STAND_INS}
        lost = wanted - set(every)
        if lost:
            print("not found:", sorted(lost))
        made = drawn([every[n] for n in sorted(wanted & set(every))])
        kept.parent.mkdir(parents=True, exist_ok=True)
        kept.write_bytes(pickle.dumps((made, places, shots)))
    made, places, shots = pickle.loads(kept.read_bytes())
    return made, places, shots, module


def near(places, eye, reach, skip=()):
    return [p for p in places if p["mesh"] not in skip and math.hypot(p["at"][0] - eye[0], p["at"][2] - eye[2]) < reach
            or "Floor" in p["mesh"] or "Side" in p["mesh"] or "Hill" in p["mesh"]]  # fmt: skip


def without(places, x, z, room):
    """The places but the small things round a point, so that nothing grows through a beast."""
    big = ("Floor", "Side", "Hill", "Holes", "Gate", "Field", "Row", "Pen", "Plaza")
    return [p for p in places if any(b in p["mesh"] for b in big) or math.hypot(p["at"][0] - x, p["at"][2] - z) > room]


def sun(scene: Scene, light: dict, power=1.0) -> None:
    """The sun of the sheets of the map; its `turn` is already in the axes of Blender."""
    color = "#" + "".join(f"{round(255 * v):02x}" for v in light["color"])
    scene.lamp("SUN", (0, 0, 0), light["power"] * power, color, euler=light["turn"], size=2)


# --- the poses ------------------------------------------------------------------------------------

HAUL = {
    "Hips": (-14, 0, 0), "Chest": (-16, 0, 0), "Head": (22, 20, 0),
    "LegL": (66, 0, 0), "KneeL": (-62, 0, 0), "FootL": (10, 0, 0),
    "LegR": (-44, 0, 0), "KneeR": (-40, 0, 0), "FootR": (-30, 0, 0),
    "ArmL": (-26, 0, -6), "ElbowL": (6, 0, 0), "ArmR": (-26, 0, 6), "ElbowR": (6, 0, 0),
}  # fmt: skip
CHEER = {
    "Head": (12, 0, 0), "Chest": (6, 0, 0),
    "LegL": (30, 0, -8), "KneeL": (-60, 0, 0), "FootL": (-20, 0, 0), "LegR": (-14, 0, 8), "KneeR": (-40, 0, 0), "FootR": (-30, 0, 0),
    "ArmL": (0, 0, -122), "ElbowL": (14, 0, 0), "ArmR": (0, 0, 122), "ElbowR": (14, 0, 0),
}  # fmt: skip


# --- the pictures ---------------------------------------------------------------------------------


def label(text: str, spot, size: float, **more) -> dict:
    """What a picture says: `spot` and `size` as shares of it. Nothing goes in its lowest part: Roblox covers it."""
    return {"text": text, "spot": spot, "size": size, **more}


def written(picture: Image.Image, text: str, spot, size: float, **more) -> Image.Image:
    made = picture.copy()
    words(made, text, (spot[0] * made.width, spot[1] * made.height), int(size * made.height), **more)
    return made


def heist(samples: int, size) -> tuple[Image.Image, dict]:
    """The Thundernap asleep in Meadow, and somebody who comes for it on tiptoe."""
    made, places, _, module = biome("meadow")
    scene, spot = Scene(), (10, -118)
    scene.pieces(made, without(places, spot[0], spot[1], 17), strength=2.0)
    beast = at(x=spot[0], z=spot[1], yaw=132, scale=1.25)
    scene.beast("meadow_epic", beast, strength=1.6)
    scene.player(at(x=spot[0] - 6.5, z=spot[1] + 8.2, yaw=-158), {**SHH, "Head": (4, -8, 6), "ArmL": (20, 0, -30)})
    scene.lamp("AREA", (spot[0] - 11, 9, spot[1] + 3), 900, "#ffc070", to=(spot[0] - 6.8, 5, spot[1] + 9.3), size=3)
    scene.bubble(scene.snout("meadow_epic", beast) + (0.2, 0.7, 0.5), 0.8)
    scene.snore((spot[0] + 1.5, 6.9, spot[1] + 4), yaw=180, size=0.72, color="#ffffff")
    sun(scene, module.LIGHT, 0.9)
    eye = (spot[0] - 3.4, 3.4, spot[1] + 25)
    scene.lamp("AREA", (spot[0] - 11, 7, spot[1] + 19), 700, "#fff4e6", to=(spot[0] - 6.8, 4, spot[1] + 9.3), size=4)
    picture, glow = scene.paint(
        "thumb-a", size, {"eye": eye, "to": (spot[0] - 1.4, 4.9, spot[1]), "lens": 37}, DAY, samples, air=0.85, haze=module.HAZE,
    )  # fmt: skip
    return grade(halo(picture, glow), dim=0.2), label("SHHH...", (0.455, 0.135), 0.15, tilt=4)


def hitched(scene: Scene, index: int, where: np.ndarray, load: list) -> None:
    """A cart as the game puts it together, its beasts on their seats and who pulls it, running."""
    cart = CARTS[index - 1]
    shapes, solid, light = cart.shapes, [], []
    _, high, long = cart.size
    hitch = np.array((0, high / 2 + HITCH_HEIGHT, -long / 2))
    drop = ROOT_HEIGHT + ROOT_HITCH[1] - hitch[1]
    root = np.array((0, ROOT_HEIGHT, hitch[2] - math.sqrt(HITCH_LENGTH**2 - drop**2) - ROOT_HITCH[2]))
    grip = root + np.array((0, *HANDS[1:]))
    pitch = math.degrees(math.asin((grip - hitch)[1] / np.linalg.norm(grip - hitch)))
    parts = [("Body", np.eye(3), (0, 0, 0)), ("Tongue", turn((pitch, 0, 0)), hitch), ("Grip", np.eye(3), grip)]
    parts += [(w.mesh, turn((-17 * k, 0, 0)), w.pivot) for k, w in enumerate(cart.wheels)]
    for name, spin, spot in parts:
        for glows, into in ((False, solid), (True, light)):
            made = shapes[name].mesh(glows)
            if made:
                into.append(moved(made, spin, spot))
    scene.mesh(f"cart{index}", joined(solid), where)
    if light:
        scene.mesh(f"cart{index}.glow", joined(light), where, "glow", strength=2.0)
    for seat, (name, mutation, clip) in zip(seats(index), load):
        body = beast_meshes(name, mutation).sleep_body.positions
        wide, _, deep = np.ptp(body, axis=0)
        scale = min(seat.room[0] / wide, seat.room[2] / deep, 1.0)
        scene.beast(name, where @ at(*seat.at, scale=scale), mutation, clip, strength=1.4)
    scene.player(where @ at(root[0], 0, root[2]), {**HAUL, "Head": (22, -30, 0)}, "panic")


def escape(samples: int, size) -> tuple[Image.Image, dict]:
    """The way home with a full cart, and one of its beasts awake."""
    made, places, _, module = biome("meadow")
    scene, z = Scene(), -196
    places = [p for p in places if p["mesh"] != "Lantern"]
    scene.pieces(made, without(places, 4, z, 15), strength=2.0)
    where = at(x=4, z=z, yaw=180 + 14)
    load = [("meadow_rare", None, None), ("meadow_epic", None, ("Idle", 0.4)), ("meadow_uncommon", "Golden", None), ("meadow_common", None, None)]
    hitched(scene, 3, where, load)
    sun(scene, module.LIGHT, 0.95)
    scene.lamp("AREA", (-4, 8, z + 24), 700, "#fff0d8", to=(2, 3, z + 8), size=4)
    picture, glow = scene.paint(
        "thumb-b", size, {"eye": (-1.5, 3.4, z + 22), "to": (3.9, 4.8, z), "lens": 33, "roll": -4}, DAY, samples, air=0.85, haze=module.HAZE,
    )  # fmt: skip
    return grade(halo(picture, glow), dim=0.2), label("IT WOKE UP!", (0.36, 0.15), 0.14, tilt=4, fill=("#ffe0d0", "#ff4a3a"))


LOOK_AT_IT = {
    "Hips": (0, 0, 4), "Chest": (4, 0, 6), "Head": (4, -10, -6), "LegL": (26, 0, -8), "KneeL": (-60, 0, 0), "FootL": (-20, 0, 0),
    "LegR": (-6, 0, 6), "KneeR": (-8, 0, 0), "ArmL": (18, 0, -112), "ElbowL": (6, 0, 0), "ArmR": (-8, 0, 30), "ElbowR": (30, 0, 0),
}  # fmt: skip


def legendary(samples: int, size) -> tuple[Image.Image, dict]:
    """The Legendary of Meadow, in the light of its own antlers, and somebody who has never seen one."""
    made, places, _, module = biome("meadow")
    scene, (x, z) = Scene(), (-6, -318)
    scene.pieces(made, without(places, x, z, 20), strength=2.0)
    scene.beast("meadow_legendary", at(x=x, y=-0.16, z=z, yaw=180 - 20), clip=("Idle", 0.5), strength=0.9)
    scene.player(at(x=x - 6.4, z=z + 10.8, yaw=-172), LOOK_AT_IT, "joy")
    scene.lamp("AREA", (x - 11, 9, z + 3), 1100, "#ffc070", to=(x - 6.4, 5, z + 10.8), size=3)
    dusk = {**module.LIGHT, "color": (1, 0.72, 0.46), "power": 2.4}
    sun(scene, dusk, 1.0)
    scene.lamp("POINT", (x + 1, 14, z + 7), 2600, "#ffc23a", size=2.5)
    scene.lamp("AREA", (x, 16, z - 18), 7000, "#ffd27a", to=(x, 8, z), size=8)
    scene.lamp("AREA", (x - 3, 12, z + 21), 2600, "#fff0d8", to=(x, 10, z + 3), size=5)
    scene.lamp("AREA", (x, 5, z + 27), 900, "#ffe6c8", to=(x, 5, z), size=8)
    picture, glow = scene.paint(
        "thumb-c", size, {"eye": (x - 2.2, 5.0, z + 28), "to": (x - 1.4, 7.0, z), "lens": 27.5},
        [(0, "#ffb45e"), (0.16, "#f0768a"), (0.5, "#4a3a96")], samples, air=0.6, haze=("#ffb066", 60, 420, 0.75),
    )  # fmt: skip
    return grade(halo(picture, glow, ((8, 0.6), (30, 0.6), (90, 0.55))), dim=0.28), label("LEGENDARY!", (0.5, 0.115), 0.14, tilt=2)


def pen(samples: int, size) -> tuple[Image.Image, dict]:
    """Home: a pen full of beasts awake, each worth something, and somebody who jumps for joy."""
    made, places, _, module = biome("base")
    scene, x = Scene(), -23
    scene.pieces(made, places, strength=2.0)
    herd = [
        ("meadow_epic", None, "Walk", 0.3, 6.5, 17, 172), ("meadow_rare", "Golden", "Idle", 0.2, 1.4, 11.5, 196),
        ("meadow_uncommon", None, "Idle", 0.5, 9.6, 8.2, 168), ("meadow_common", None, "Walk", 0.4, 5.2, 7.2, 188),
        ("meadow_rare", None, "Walk", 0.2, -0.6, 19.5, 178), ("meadow_common", "Crystal", "Idle", 0.1, -0.6, 6.0, 205),
        ("meadow_uncommon", "Shadow", "Walk", 0.2, 12.2, 14, 160), ("meadow_epic", "Crystal", "Idle", 0.3, -9.6, 18, 196),
        ("meadow_epic", "Golden", "Walk", 0.6, 3.0, 27, 180), ("meadow_common", "Golden", "Idle", 0.7, -9.8, 9.5, 212),
        ("meadow_rare", "Shadow", "Idle", 0.4, 12.5, 24, 166), ("meadow_uncommon", "Golden", "Idle", 0.9, -4.6, 13.5, 190),
    ]  # fmt: skip
    for name, mutation, clip, seconds, a, z, yaw in herd:
        scene.beast(name, at(x=x + a, y=0.1, z=z, yaw=yaw + 180, scale=1.15), mutation, (clip, seconds), strength=1.2)
    scene.player(at(x=x - 4.7, y=2.1, z=0.9, yaw=-8), CHEER, "joy", floats=True)
    sun(scene, NOON, 0.95)
    scene.lamp("AREA", (x - 2, 9, -12), 1100, "#fff0d8", to=(x - 1, 3, 6), size=6)
    picture, glow = scene.paint(
        "thumb-d", size, {"eye": (x + 0.2, 6.6, -12.5), "to": (x + 0.4, 5.0, 14), "lens": 30}, DAY, samples, air=0.85, haze=module.HAZE,
    )  # fmt: skip
    return grade(halo(picture, glow), dim=0.2), label("FILL YOUR PEN!", (0.39, 0.13), 0.14, tilt=2)


# Flat out on his back, as nobody sleeps on purpose.
SPRAWL = {
    "Hips": (54, 0, 0), "Chest": (4, 0, 0), "Head": (-24, 0, 16),
    "ArmL": (-6, 0, -118), "ElbowL": (34, 0, 0), "ArmR": (4, 0, 74), "ElbowR": (22, 0, 0),
    "LegL": (-4, 0, -30), "KneeL": (-26, 0, 0), "FootL": (-6, 0, 0), "LegR": (22, 0, 24), "KneeR": (-64, 0, 0), "FootR": (-10, 0, 0),
}  # fmt: skip


def coins(scene: Scene, places: list[np.ndarray], lit: float | None = None) -> None:
    """The coin of the game, with its star, a stud across and looking to -z. With `lit` it gives light off."""
    disc, faces = lathe([(0.4, -0.05), (0.42, -0.08), (0.47, -0.09), (0.5, -0.06), (0.5, 0.06), (0.47, 0.09), (0.42, 0.08), (0.4, 0.05)], 28)
    disc = disc[:, [0, 2, 1]] * (1, 1, -1)
    parts = [(disc, faces, "#ffd02a")]
    parts += [(p * (1, 1, side) + (0, 0, side * 0.055), f if side > 0 else f[:, ::-1], "#fff6c4") for p, f in [star(0.52, 0.07)] for side in (1, -1)]
    made = [(*soft(p, f), color) for p, f, color in parts]
    corner, normals = (np.concatenate([one[k] for one in made]) for k in (0, 1))
    tones = np.concatenate([np.tile(rgb(color), (len(c), 1)) for c, _, color in made])
    scene._keep("coin", corner, np.arange(len(corner)).reshape(-1, 3), tones, None, normals)
    for where in places:
        scene.put("coin", "cloth" if lit is None else "glow", where, **({"rough": 0.25} if lit is None else {"strength": lit}))


def hoard(scene: Scene, x: float, z: float, wide: float, high: float, count: int, seed: int) -> None:
    """A heap of coins, `wide` studs from its middle to its edge."""
    rng, places = np.random.default_rng(seed), []
    under, faces = lathe([(wide * k / 12, high * math.cos(math.pi / 2 * k / 12) - 0.12) for k in range(13)], 40)
    corner, normals = soft(under + (0, 0, 0), faces)
    scene._keep(f"heap{seed}", corner, np.arange(len(corner)).reshape(-1, 3), np.tile(rgb("#e8a81a"), (len(corner), 1)), None, normals)
    scene.put(f"heap{seed}", "cloth", at(x, 0, z), rough=0.35)
    for _ in range(count):
        way, r = rng.uniform(0, 2 * math.pi), wide * 1.12 * math.sqrt(rng.uniform())
        inside = min(r / wide, 1)
        steep = high * math.pi / 2 / wide * math.sin(math.pi / 2 * inside) if r < wide else 0
        up = np.array((steep * math.cos(way), 1, steep * math.sin(way))) + rng.normal(0, 0.28, 3)
        up /= np.linalg.norm(up)
        side = np.cross(up, rng.normal(size=3))
        side /= np.linalg.norm(side)
        where = np.eye(4)
        where[:3, :3] = np.c_[side, np.cross(-up, side), -up] * rng.uniform(0.95, 1.15)
        where[:3, 3] = (x + r * math.cos(way), high * math.cos(math.pi / 2 * inside) + 0.06, z + r * math.sin(way))
        places.append(where)
    coins(scene, places)


def asleep(samples: int, size) -> tuple[Image.Image, dict]:
    """The pen by night: its owner flat out on a heap of coins, and the beasts that go on making them."""
    made, places, _, module = biome("base")
    scene, x = Scene(), -23
    scene.pieces(made, places, strength=2.0)
    herd = [
        ("meadow_epic", None, "Idle", 0.3, 6.6, 15, 172), ("meadow_rare", "Golden", "Idle", 0.2, -8.4, 15, 200),
        ("meadow_common", "Crystal", "Idle", 0.1, 8.6, 6.8, 208), ("meadow_uncommon", "Golden", "Idle", 0.5, -9.7, 6.6, 152),
    ]  # fmt: skip
    for name, mutation, clip, seconds, a, z, yaw in herd:
        scene.beast(name, at(x=x + a, y=0.1, z=z, yaw=yaw + 180, scale=1.15), mutation, (clip, seconds), strength=1.2)
        hoard(scene, x + a, z - 2.6, 2.2, 0.35, 46, 10 + int(z * 10))
    # What they have just made, on its way up: beside each one, off the faces and the label.
    up = [(10.7, 6.7), (9.2, 5.8), (10.4, 4.6), (2.4, 5.9), (1.5, 5.0), (-5.7, 6.3), (-7.2, 5.6), (-10.3, 6.5), (-10.4, 5.1)]
    coins(scene, [at(x + a, y, 6, yaw=k * 67 % 60 - 30, roll=k * 41 % 40 - 20, scale=1.2) for k, (a, y) in enumerate(up)], 0.55)
    hoard(scene, x, 4.4, 5.4, 3.1, 620, 1)
    where = at(x=x, y=0.35, z=1.7, yaw=0, roll=10)
    scene.player(where, SPRAWL, "asleep", floats=True)
    scene.bubble((x - 1.7, 4.65, 2.1), 0.42)
    scene.snore((x - 2.8, 4.8, 3.2), yaw=0, size=0.46, color="#ffffff")
    moon = {**NOON, "color": (0.55, 0.62, 1.0), "power": 1.5}
    sun(scene, moon, 1.0)
    scene.lamp("AREA", (x + 6, 9, -9), 1700, "#fff0d8", to=(x, 3, 3), size=5)
    scene.lamp("POINT", (x + 8, 7, 4), 1500, "#ffdc9a", size=2)
    scene.lamp("POINT", (x - 8, 7, 4), 1600, "#ffdc9a", size=2)
    camera = {"eye": (x + 0.3, 6.0, -14.6), "to": (x + 0.1, 4.2, 14), "lens": 32}
    picture, glow = scene.paint(
        "thumb-f", size, camera, [(0, "#6d5bd0"), (0.4, "#1c1b57")], samples, air=0.5, haze=("#4a3f9a", 40, 300, 0.6),
    )  # fmt: skip
    text = [label("THEY EARN", (0.5, 0.1), 0.125, tilt=2), label("WHILE YOU SLEEP!", (0.5, 0.235), 0.125, tilt=2, fill=("#ffffff", "#bcd0ff"))]
    return grade(halo(picture, glow), dim=0.25), text


# Of each biome: the camera of its sheet, how far across that picture its giant is, and how much nearer to look.
BIOMES = {
    "meadow": ("meadow-craneo", 0.46, 1.0), "swamp": ("07-swamp", 0.526, 1.25), "canyon": ("09-canyon", 0.18, 0.86),
    "frost": ("13-frost", 0.17, 1.25), "volcano": ("16-volcano", 0.5, 1.0),
}  # fmt: skip
SHARE = 0.32  # of the width of the whole, what each one paints: its strip and what its lean takes


def strip(name: str, samples: int, size) -> Image.Image:
    """One biome, with its giant in the middle. Kept: it only changes with its line of BIOMES."""
    kept = WORK / "strips" / f"{name}-{'-'.join(map(str, BIOMES[name]))}-{samples}-{size[1]}.png"
    if not kept.exists():
        kept.parent.mkdir(parents=True, exist_ok=True)
        painted(name, samples, size).save(kept)
    return Image.open(kept)


def painted(name: str, samples: int, size) -> Image.Image:
    made, places, shots, module = biome(name)
    scene = Scene()
    scene.pieces(made, [p for p in places if p["mesh"] != "Lantern"], strength=2.0)
    sun(scene, module.LIGHT)
    wanted, middle, near = BIOMES[name]
    shot, (low, high) = next(s for s in shots if s["name"] == wanted), module.LIGHT["sky"]
    camera = {"eye": shot["eye"], "to": shot["to"], "lens": shot["lens"] * near / SHARE, "shift": (middle - 0.5) * near / SHARE}
    picture, glow = scene.paint(
        f"strip-{name}", (round(size[0] * SHARE), size[1]), camera, [(0, low), (0.45, high)], samples,
        air=module.LIGHT["air"] * 1.15, haze=module.HAZE,
    )  # fmt: skip
    return halo(picture, glow, ((2, 0.5), (8, 0.45), (22, 0.4)))


def biomes(samples: int, size) -> tuple[Image.Image, dict]:
    """The five places to go, side by side."""
    w, h = size
    whole, lean, wide = Image.new("RGB", size), h * 0.16, w / 5
    for index, name in enumerate(BIOMES):
        picture = grade(strip(name, samples, size), dim=0)
        left = index * wide
        layer, mask = Image.new("RGB", size), Image.new("L", size, 0)
        layer.paste(picture, (int(left + wide / 2 - picture.width / 2), 0))
        ends = (left + lean / 2 if index else -lean, left + wide + lean / 2 if index < 4 else w + lean)
        ImageDraw.Draw(mask).polygon([(ends[0], 0), (ends[1], 0), (ends[1] - lean, h), (ends[0] - lean, h)], 255)
        whole.paste(layer, (0, 0), mask)
    pen = ImageDraw.Draw(whole)
    for index in range(1, 5):
        x = index * wide + lean / 2
        pen.line((x, -4, x - lean, h + 4), "#fff6dc", max(4, h // 110))
    return whole, label("5 BIOMES", (0.5, 0.15), 0.17, tilt=2)


THUMBS = {"a": heist, "b": escape, "c": legendary, "d": pen, "e": biomes, "f": asleep}


def main(names: str, samples: str = "0") -> None:
    out = WORK / "thumbs"
    out.mkdir(parents=True, exist_ok=True)
    for name in names:
        clean, text = THUMBS[name](int(samples), FULL if int(samples) else DRAFT)
        clean.save(out / f"{name}-clean.png")  # to write it in another language, or for the video
        made = clean
        for line in text if isinstance(text, list) else [text]:
            made = written(made, **line)
        made.save(out / f"{name}.png")
        made.resize(DRAFT, Image.LANCZOS).save(out / f"{name}-look.png")
        print(out / f"{name}.png")


if __name__ == "__main__":
    main(*sys.argv[1:])
