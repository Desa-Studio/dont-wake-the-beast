"""The sheets of the carts: each with its beasts and its player, from around and from the camera of the game."""

from __future__ import annotations

import math
from pathlib import Path
from typing import Sequence

import numpy as np
from PIL import Image, ImageDraw

from mapgen.mesher import Mesh
from mapgen.sheet import INK, PAPER, font, paint
from mapgen.voxels import Grid

from .cart import HANDS, HITCH_HEIGHT, HITCH_LENGTH, ROOT_HEIGHT, ROOT_HITCH, Cart, seats
from .shape import CELL, Shape, fill, joined, moved, turn

# What Roblox shows: 70 degrees up and down, 16 by 9, as the lens Blender asks for.
GAME_LENS = 18 / (math.tan(math.radians(35)) * 16 / 9)
SKIN, SHIRT, PANTS, HAIR = "#f1c9a0", "#3b82e0", "#2c3350", "#3a2a22"
BEAST = ("#8d8478", "#6fa3c9", "#c98f62", "#9a86c4", "#7fae74", "#c77f8c")
SIZE = (960, 540)


def player() -> Shape:
    """A character of blocks whose root is at the origin, with its hands on the bar behind it."""
    made = Shape()
    grid = made.grid((-2, -3, -1), (2, 2.5, 1))
    fill(grid, (-1, -3, -0.5), (0, -1, 0.5), PANTS)
    fill(grid, (0, -3, -0.5), (1, -1, 0.5), PANTS)
    fill(grid, (-1, -1, -0.5), (1, 1, 0.5), SHIRT)
    fill(grid, (-0.5, 1, -0.5), (0.5, 2.25, 0.5), SKIN)
    fill(grid, (-0.75, 1.75, -0.5), (0.75, 2.5, 0.75), HAIR)
    for side in (-1, 1):
        made.board((0.75, 2.0, 0.75), SKIN, (side * 1.3, 0.3, 0.25), (-22, 0, 0))
    return made


def beasts(index: int) -> Shape:
    """A sleeping lump on each seat, as big as the game would draw a large one there."""
    made = Shape()
    for k, seat in enumerate(seats(index)):
        wide, tall, deep = seat.room[0], 1.9, min(seat.room[2], 5.0)
        half = [math.ceil(v / 2 / CELL) * CELL for v in (wide, deep)]
        grid = Grid((-half[0], 0, -half[1]), (half[0], 2, half[1]), CELL)
        grid.put(grid.ball((0, 0.4, 0), (wide / 2, tall - 0.4, deep / 2)), BEAST[k % len(BEAST)])
        made.parts.append((grid, np.eye(3), np.array(seat.at)))
    return made


def assembled(cart: Cart, damage: int = 0, with_player: bool = True) -> tuple[Mesh, Mesh | None]:
    """The cart put together as the game does, on flat ground: what has the texture and what glows."""
    shapes, solid, light = cart.shapes, [], []
    _, high, long = cart.size
    hitch = np.array((0, high / 2 + HITCH_HEIGHT, -long / 2))
    drop = ROOT_HEIGHT + ROOT_HITCH[1] - hitch[1]
    root = np.array((0, ROOT_HEIGHT, hitch[2] - math.sqrt(HITCH_LENGTH**2 - drop**2) - ROOT_HITCH[2]))
    grip = root + np.array((0, *HANDS[1:]))
    pitch = math.degrees(math.asin((grip - hitch)[1] / np.linalg.norm(grip - hitch))) if with_player else 62
    places = [("Body", np.eye(3), (0, 0, 0)), ("Tongue", turn((pitch, 0, 0)), hitch)]
    end = grip if with_player else hitch + turn((pitch, 0, 0)) @ np.array((0, 0, -4))
    places.append(("Grip", np.eye(3), end))
    places += [(w.mesh, turn((-17 * k, 0, 0)), w.pivot) for k, w in enumerate(cart.wheels)]
    if damage:
        places.append((f"Damage{damage}", np.eye(3), (0, 0, 0)))
    for name, spin, at in places:
        for glow, into in ((False, solid), (True, light)):
            made = shapes[name].mesh(glow)
            if made:
                into.append(moved(made, spin, at))
    if with_player:
        solid.append(moved(player().mesh(), np.eye(3), root))
    return joined(solid), joined(light) if light else None


def triangles(cart: Cart) -> dict[str, int]:
    """How many each mesh has, and `all` for the cart as it is drawn whole."""
    counts = {}
    for name, shape in cart.shapes.items():
        counts[name] = sum(len(m.triangles) for m in (shape.mesh(), shape.mesh(True)) if m)
    counts["all"] = sum(counts[n] for n in ("Body", "Tongue", "Grip")) + sum(counts[w.mesh] for w in cart.wheels)
    return counts


def _ground() -> Mesh:
    grid = Grid((-24, -1, -24), (24, 0, 24), 1.0)
    grid.put(grid.Y < 0, "#83cc4d")
    grid.paint(abs(grid.X) < 7, "#dcbf8a")
    from mapgen.mesher import mesh

    return mesh(grid)


def shots(cart: Cart) -> list[dict]:
    long = cart.size[2]
    root = -long / 2 - 4.5
    head = (0, ROOT_HEIGHT + 1.5, root)
    # The camera of the game rides behind the player, 20 degrees over their head and as far as it goes
    # for a cart.
    def behind(far: float, up: float = 20) -> tuple[float, float, float]:
        a = math.radians(up)
        return (0, head[1] + far * math.sin(a), head[2] + far * math.cos(a))

    return [
        {"name": "front", "title": "De frente", "eye": (-11, 6, -long / 2 - 7.5), "to": (0, 1.9, -1.5), "lens": 34},
        {"name": "back", "title": "De espalda", "eye": (8.5, 7, long / 2 + 9), "to": (0, 1.9, -0.5), "lens": 34},
        {"name": "side", "title": "De lado", "eye": (-15 - long / 5, 3.5, -2), "to": (0, 2, -2), "lens": 34},
        {"name": "game", "title": "Cámara del jugador, cerca", "eye": behind(13), "to": head, "lens": GAME_LENS},
        {"name": "far", "title": "Cámara del jugador, lejos", "eye": behind(22, 28), "to": head, "lens": GAME_LENS},
        {"name": "empty", "title": "Vacía, desde arriba", "eye": (5, 11, long / 2 + 5), "to": (0, 1.6, 0), "lens": 34},
    ]


def sheet(cart: Cart, out: Path, damage: int = 0) -> Path:
    """Six pictures of `cart`: the last one without its beasts."""
    solid, light = assembled(cart, damage)
    made = {"cart": solid, "ground": _ground(), "beasts": beasts(cart.index).mesh()}
    if light:
        made["cart/glow"] = light
    views = shots(cart)
    places = [{"mesh": "cart", "at": (0, 0, 0)}, {"mesh": "ground", "at": (0, 0, 0)}]
    places += [{"mesh": "beasts", "at": (0, 0, 0), "shot": v["name"]} for v in views if v["name"] != "empty"]
    files = paint(out / "shots", made, places, [{**v, "size": SIZE} for v in views])
    count = triangles(cart)
    title = f"{cart.name} · {count['all']} triángulos" + (f" · daño {damage}" if damage else "")
    return grid_of(files, [v["title"] for v in views], title, out / f"{cart.key}{f'-damage{damage}' if damage else ''}.jpg")


def grid_of(files: Sequence[Path], titles: Sequence[str], title: str, out: Path, across: int = 2) -> Path:
    w, h = SIZE
    whole = Image.new("RGB", (across * w, 60 + -(-len(files) // across) * h), PAPER)
    pen = ImageDraw.Draw(whole)
    pen.text((16, 10), title, INK, font(30))
    for k, (file, name) in enumerate(zip(files, titles)):
        x, y = k % across * w, 60 + k // across * h
        whole.paste(Image.open(file).convert("RGB"), (x, y))
        pen.text((x + 14, y + 8), name, "#1a1b20", font(22))
    out.parent.mkdir(parents=True, exist_ok=True)
    whole.save(out, quality=90)
    return out


def lineup(carts: Sequence[Cart], out: Path) -> Path:
    """All the carts in a row, empty and parked, from near and as small as they look across a plaza."""
    made, places, wide = {"ground": _ground()}, [], 11.5
    for at in (-24, 24):
        places.append({"mesh": "ground", "at": (at, 0, 0)})
    for k, cart in enumerate(carts):
        solid, light = assembled(cart, with_player=False)
        made[cart.key] = solid
        if light:
            made[f"{cart.key}/glow"] = light
        places.append({"mesh": cart.key, "at": ((k - (len(carts) - 1) / 2) * wide, 0, 0)})
    views = [
        {"name": "back", "title": "De espalda", "eye": (0, 15, 46), "to": (0, 1.5, 0), "lens": 26},
        {"name": "front", "title": "De frente", "eye": (0, 15, -46), "to": (0, 1.5, 0), "lens": 26},
        {"name": "far", "title": "A 90 studs", "eye": (30, 22, 80), "to": (0, 1.5, 0), "lens": GAME_LENS},
        {"name": "side", "title": "En esquina", "eye": (38, 14, 22), "to": (4, 1.5, 0), "lens": 30},
    ]
    files = paint(out / "shots", made, places, [{**v, "size": SIZE} for v in views])
    return grid_of(files, [v["title"] for v in views], "Las cinco carretas", out / "lineup.jpg")
