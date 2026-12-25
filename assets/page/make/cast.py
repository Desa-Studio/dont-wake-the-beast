"""The sheet to pick who plays from: the looks of hero.py on tiptoe beside a sleeping beast and, below, their fright.
From the root: py assets/page/make/cast.py [samples]"""

import sys

import numpy as np
from PIL import Image, ImageDraw

import hero
import kit
from kit import WORK, Scene, at, grade, halo
from thumbs import DAY, biome, sun

NAMES = {
    "pajamas": ("1 · Pijama de estrellas", "Gorro de dormir y zapatillas de conejo"),
    "explorer": ("2 · Explorador", "Mochila, saco de dormir y linterna"),
    "hoodie": ("3 · Sudadera", "Auriculares para no oír los ronquidos"),
    "burglar": ("4 · Ladrón de dibujos", "Antifaz, saco y calcetines"),
    "rancher": ("5 · Ranchero", "Sombrero, estrella y lazo"),
    "beast": ("6 · Disfraz de bestia (la nuestra)", "Se viste como ellas para colarse"),
}
OUT = kit.WORK.parent / "galeria" / "personajes.png"
APART = 210  # studs from one to the next, each on its own meadow
TALL, WIDE = (760, 760), (500, 340)


def station(scene: Scene, made: dict, name: str, x: float, awake: bool) -> dict:
    """One of them, with a beast behind, and the camera that looks at them. The sun of the map comes from +z."""
    around = [("FlowersYellow", -7, -7), ("FlowersWhite", 9, -9), ("GrassTufts", -6, 3), ("FlowersPink", 12, -16), ("FlowersViolet", -12, -15),
              ("OakA", -30, -92), ("OakB", 24, -100), ("Pine", -12, -112), ("Pine", 44, -108), ("OakC", 4, -120)]  # fmt: skip
    scene.pieces(made, [{"mesh": "MeadowFloorNear", "at": (x, 0, 100)}, *({"mesh": n, "at": (x + a, 0, z)} for n, a, z in around)])
    if awake:
        scene.beast("meadow_epic", at(x=x + 2.6, z=-7, yaw=195, scale=1.1), clip=("Idle", 0.4))
        scene.player(at(x=x - 0.6, z=0, yaw=180), hero.SCARED, "panic", name)
        eye, to, lens, size = (x - 0.6, 5.0, 14), (x + 0.1, 4.75, 0), 72, WIDE
    else:
        beast = at(x=x + 3.6, z=-3.6, yaw=150, scale=0.92)
        scene.beast("meadow_epic", beast)
        scene.bubble(scene.snout("meadow_epic", beast) + (0.2, 0.6, 0.5), 0.55)
        scene.player(at(x=x - 1.3, z=0, yaw=168), hero.SHH, "shush", name)
        eye, to, lens, size = (x - 0.6, 3.6, 17), (x + 0.35, 3.5, 0), 72, TALL
    scene.lamp("AREA", (x - 5, 7, 11), 300, "#fff4e6", to=(x - 1, 3.4, 0), size=4)
    return {"size": list(size), "camera": {"eye": eye, "to": to, "lens": lens}}


def sheet(made: dict) -> Image.Image:
    gap, card = 40, (TALL[0] + 32, TALL[1] + WIDE[1] + 170)
    page = Image.new("RGB", (3 * card[0] + 4 * gap, 2 * card[1] + 3 * gap + 150), "#1b1c20")
    pen = ImageDraw.Draw(page)
    pen.text((gap, 40), "¿Quién es el protagonista?", "#ffffff", kit.font(58))
    pen.text((gap, 112), "El mismo cuerpo de Roblox con seis estilos. Será el de los iconos, las miniaturas y el tráiler.", "#a9abb5", kit.font(27))
    for k, (name, (title, line)) in enumerate(NAMES.items()):
        x, y = gap + (k % 3) * (card[0] + gap), 170 + (k // 3) * (card[1] + gap)
        pen.rounded_rectangle((x, y, x + card[0], y + card[1]), 28, "#2a2c33")
        tall, wide = made[name]
        page.paste(tall, (x + 16, y + 16))
        page.paste(wide, (x + 16, y + 32 + TALL[1]))
        # As small as it gets: the whole of it and only its head.
        side = x + 16 + WIDE[0] + 26
        for top, size in ((0, 150), (176, 100), (302, 50)):
            for i, one in enumerate((tall.crop((60, 0, 700, 640)), tall.crop((130, 20, 480, 370)))):
                if size < 150 or i:
                    page.paste(one.resize((size, size), Image.LANCZOS), (side + (0 if size == 150 else i * (size + 16)), y + 32 + TALL[1] + top))
        pen.text((x + 24, y + 54 + TALL[1] + WIDE[1]), title, "#ffffff", kit.font(34))
        pen.text((x + 24, y + 102 + TALL[1] + WIDE[1]), line, "#a9abb5", kit.font(23))
    return page


def main() -> None:
    samples = int(sys.argv[1]) if len(sys.argv) > 1 else 0
    made, _, _, module = biome("meadow")
    scene, shots = Scene(), []
    for k, name in enumerate(NAMES):
        shots += [station(scene, made, name, 2 * k * APART, False), station(scene, made, name, (2 * k + 1) * APART, True)]
    sun(scene, module.LIGHT, 0.95)
    painted = [grade(halo(*one), dim=0.15) for one in scene.shoot("cast", shots, DAY, samples, air=0.9, haze=module.HAZE)]
    for k, one in enumerate(painted):
        one.save(WORK / "cast" / f"{list(NAMES)[k // 2]}-{'panic' if k % 2 else 'shh'}.png")
    page = sheet({name: painted[2 * k : 2 * k + 2] for k, name in enumerate(NAMES)})
    page.save(OUT)
    print(OUT)


if __name__ == "__main__":
    main()
