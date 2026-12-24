"""The five thumbnails, each a scene of the game with its own maps, carts and beasts.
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
from cartgen.shape import joined, moved, turn
from mapgen.sheet import DAY as NOON
from kit import CORAL, MINT, SUNNY, WORK, Scene, at, beast_meshes, drawn, grade, halo, words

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

SNEAK = {
    "Hips": (-10, 0, 0), "Chest": (-14, 0, 0), "Head": (10, -20, 0),
    "LegL": (58, 0, 0), "KneeL": (-80, 0, 0), "FootL": (-30, 0, 0),
    "LegR": (-10, 0, 0), "KneeR": (-16, 0, 0), "FootR": (-48, 0, 0),
    "ArmL": (28, 0, -48), "ElbowL": (58, 0, 0), "ArmR": (58, 0, 12), "ElbowR": (100, 0, -30),
}  # fmt: skip
HAUL = {
    "Hips": (-14, 0, 0), "Chest": (-16, 0, 0), "Head": (22, 20, 0),
    "LegL": (66, 0, 0), "KneeL": (-62, 0, 0), "FootL": (10, 0, 0),
    "LegR": (-44, 0, 0), "KneeR": (-40, 0, 0), "FootR": (-30, 0, 0),
    "ArmL": (-26, 0, -6), "ElbowL": (6, 0, 0), "ArmR": (-26, 0, 6), "ElbowR": (6, 0, 0),
}  # fmt: skip
CHEER = {
    "Head": (12, 0, 0), "Chest": (6, 0, 0),
    "LegL": (30, 0, -8), "KneeL": (-60, 0, 0), "FootL": (-20, 0, 0), "LegR": (-14, 0, 8), "KneeR": (-40, 0, 0), "FootR": (-30, 0, 0),
    "ArmL": (0, 0, -158), "ElbowL": (14, 0, 0), "ArmR": (0, 0, 158), "ElbowR": (14, 0, 0),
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
    scene.player(at(x=spot[0] - 7.6, z=spot[1] + 6.8, yaw=-118), "shh", SUNNY, {**SNEAK, "Head": (4, -26, 0)})
    scene.bubble(scene.snout("meadow_epic", beast) + (0.2, 0.7, 0.5), 0.8)
    sun(scene, module.LIGHT, 0.9)
    eye = (spot[0] - 3.4, 3.4, spot[1] + 25)
    scene.lamp("AREA", (spot[0] - 14, 7, spot[1] + 18), 700, "#fff0d8", to=(spot[0] - 6, 3, spot[1] + 6), size=4)
    picture, glow = scene.paint(
        "thumb-a", size, {"eye": eye, "to": (spot[0] - 1.2, 5.2, spot[1]), "lens": 32}, DAY, samples, air=0.85, haze=module.HAZE,
    )  # fmt: skip
    return grade(halo(picture, glow), dim=0.2), label("SHHH...", (0.25, 0.17), 0.17, tilt=5)


def hitched(scene: Scene, index: int, where: np.ndarray, load: list, look: dict, face: str) -> None:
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
    scene.player(where @ at(root[0], 0, root[2]), face, look, {**HAUL, "Head": (20, -34, 0)})


def escape(samples: int, size) -> tuple[Image.Image, dict]:
    """The way home with a full cart, and one of its beasts awake."""
    made, places, _, module = biome("meadow")
    scene, z = Scene(), -196
    places = [p for p in places if p["mesh"] != "Lantern"]
    scene.pieces(made, without(places, 4, z, 15), strength=2.0)
    where = at(x=4, z=z, yaw=180 + 14)
    load = [("meadow_rare", None, None), ("meadow_epic", None, ("Idle", 0.4)), ("meadow_uncommon", "Golden", None), ("meadow_common", None, None)]
    hitched(scene, 3, where, load, CORAL, "panic")
    sun(scene, module.LIGHT, 0.95)
    scene.lamp("AREA", (-4, 8, z + 24), 700, "#fff0d8", to=(2, 3, z + 8), size=4)
    picture, glow = scene.paint(
        "thumb-b", size, {"eye": (-1.5, 3.4, z + 22), "to": (3.0, 4.9, z), "lens": 31, "roll": -4}, DAY, samples, air=0.85, haze=module.HAZE,
    )  # fmt: skip
    return grade(halo(picture, glow), dim=0.2), label("IT WOKE UP!", (0.36, 0.15), 0.14, tilt=4, fill=("#ffe0d0", "#ff4a3a"))


GAPE = {
    "Hips": (6, 0, 0), "Chest": (10, 0, 0), "Head": (26, 0, 0),
    "LegL": (14, 0, -6), "KneeL": (-12, 0, 0), "LegR": (-18, 0, 6), "KneeR": (-14, 0, 0), "FootR": (-20, 0, 0),
    "ArmL": (30, 0, -44), "ElbowL": (66, 0, 0), "ArmR": (30, 0, 44), "ElbowR": (66, 0, 0),
}  # fmt: skip


def legendary(samples: int, size) -> tuple[Image.Image, dict]:
    """The Legendary of Meadow, in the light of its own antlers, and two who have never seen one."""
    made, places, _, module = biome("meadow")
    scene, (x, z) = Scene(), (-6, -318)
    scene.pieces(made, without(places, x, z, 20), strength=2.0)
    scene.beast("meadow_legendary", at(x=x, z=z, yaw=180 - 32), clip=("Idle", 0.5), strength=0.9)
    scene.player(at(x=x - 9.5, z=z + 9.5, yaw=-50), "panic", MINT, GAPE)
    scene.player(at(x=x + 10, z=z + 10.5, yaw=48), "joy", SUNNY, {**GAPE, "ArmR": (0, 0, 150), "ElbowR": (10, 0, 0)})
    dusk = {**module.LIGHT, "color": (1, 0.72, 0.46), "power": 2.4}
    sun(scene, dusk, 1.0)
    scene.lamp("POINT", (x + 1, 14, z + 7), 2600, "#ffc23a", size=2.5)
    scene.lamp("AREA", (x, 16, z - 18), 7000, "#ffd27a", to=(x, 8, z), size=8)
    scene.lamp("AREA", (x, 6, z + 27), 1100, "#ffe6c8", to=(x, 6, z), size=8)
    picture, glow = scene.paint(
        "thumb-c", size, {"eye": (x - 1, 2.8, z + 27), "to": (x + 0.4, 8.2, z), "lens": 27},
        [(0, "#ffb45e"), (0.16, "#f0768a"), (0.5, "#4a3a96")], samples, air=0.6, haze=("#ffb066", 60, 420, 0.75),
    )  # fmt: skip
    return grade(halo(picture, glow, ((8, 0.6), (30, 0.6), (90, 0.55))), dim=0.28), label("LEGENDARY!", (0.5, 0.13), 0.16, tilt=2)


def pen(samples: int, size) -> tuple[Image.Image, dict]:
    """Home: a pen full of beasts awake, each worth something, and somebody who jumps for joy."""
    made, places, _, module = biome("base")
    scene, x = Scene(), -23
    scene.pieces(made, places, strength=2.0)
    herd = [
        ("meadow_epic", None, "Walk", 0.3, -9, 25, 200), ("meadow_rare", "Golden", "Idle", 0.2, 7, 22, 150),
        ("meadow_uncommon", None, "Idle", 0.5, -2, 17, 190), ("meadow_common", None, "Walk", 0.4, 10, 14, 215),
        ("meadow_rare", None, "Walk", 0.2, 1, 30, 165), ("meadow_common", "Crystal", "Idle", 0.1, -11, 15, 160),
        ("meadow_uncommon", "Shadow", "Walk", 0.2, 13, 28, 200), ("meadow_epic", "Crystal", "Idle", 0.3, 12, 36, 180),
    ]  # fmt: skip
    for name, mutation, clip, seconds, a, z, yaw in herd:
        scene.beast(name, at(x=x + a, y=0.1, z=z, yaw=yaw + 180), mutation, (clip, seconds), strength=1.3)
    scene.player(at(x=x - 4.5, y=1.2, z=5.5, yaw=-14), "joy", MINT, CHEER, floats=True)
    sun(scene, NOON, 0.95)
    scene.lamp("AREA", (x - 2, 9, -10), 800, "#fff0d8", to=(x - 3, 3, 8), size=5)
    picture, glow = scene.paint(
        "thumb-d", size, {"eye": (x - 1, 8.6, -14), "to": (x + 1.5, 4.8, 20), "lens": 27}, DAY, samples, air=0.85, haze=module.HAZE,
    )  # fmt: skip
    return grade(halo(picture, glow), dim=0.2), label("FILL YOUR PEN!", (0.5, 0.14), 0.16, tilt=2)


def strip(name: str, samples: int, size) -> Image.Image:
    """One biome from the camera its sheet was approved with."""
    kept = WORK / "strips" / f"{name}-{samples}-{size[1]}.png"
    if not kept.exists():
        made, places, shots, module = biome(name)
        scene = Scene()
        scene.pieces(made, places, strength=2.0)
        sun(scene, module.LIGHT)
        shot, (low, high) = shots[0], module.LIGHT["sky"]
        picture, glow = scene.paint(
            f"strip-{name}", size, {k: shot[k] for k in ("eye", "to", "lens")}, [(0, low), (0.45, high)], samples,
            air=module.LIGHT["air"], haze=module.HAZE,
        )  # fmt: skip
        kept.parent.mkdir(parents=True, exist_ok=True)
        halo(picture, glow).save(kept)
    return Image.open(kept)


BIOMES = ("meadow", "swamp", "canyon", "frost", "volcano")


def biomes(samples: int, size) -> tuple[Image.Image, dict]:
    """The five places to go, side by side."""
    w, h = size
    whole, lean, wide = Image.new("RGB", size), h * 0.16, w / 5
    middles = {"meadow": 0.56, "swamp": 0.5, "canyon": 0.5, "frost": 0.5, "volcano": 0.5}
    for index, name in enumerate(BIOMES):
        picture = grade(strip(name, samples, size), dim=0)
        left = index * wide
        shift = int(left + wide / 2 - middles[name] * w)
        layer, mask = Image.new("RGB", size), Image.new("L", size, 0)
        layer.paste(picture, (shift, 0))
        ends = (left + lean / 2 if index else -lean, left + wide + lean / 2 if index < 4 else w + lean)
        ImageDraw.Draw(mask).polygon([(ends[0], 0), (ends[1], 0), (ends[1] - lean, h), (ends[0] - lean, h)], 255)
        whole.paste(layer, (0, 0), mask)
    pen = ImageDraw.Draw(whole)
    for index in range(1, 5):
        x = index * wide + lean / 2
        pen.line((x, -4, x - lean, h + 4), "#fff6dc", max(4, h // 110))
    return whole, label("5 BIOMES", (0.5, 0.15), 0.19, tilt=2)


THUMBS = {"a": heist, "b": escape, "c": legendary, "d": pen, "e": biomes}


def main(names: str, samples: str = "0") -> None:
    out = WORK / "thumbs"
    out.mkdir(parents=True, exist_ok=True)
    for name in names:
        clean, text = THUMBS[name](int(samples), FULL if int(samples) else DRAFT)
        clean.save(out / f"{name}-clean.png")  # to write it in another language, or for the video
        made = written(clean, **text)
        made.save(out / f"{name}.png")
        made.resize(DRAFT, Image.LANCZOS).save(out / f"{name}-look.png")
        print(out / f"{name}.png")


if __name__ == "__main__":
    main(*sys.argv[1:])
