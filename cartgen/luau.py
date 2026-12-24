"""What goes to Roblox and what comes back: the files to upload, the ids and the modules the game reads."""

from __future__ import annotations

import hashlib
import json
import re
import subprocess
from pathlib import Path
from typing import Mapping, Sequence

import numpy as np

from mapgen import sheet as mapsheet
from mapgen.cli import TEXTURE
from mapgen.export import GLOW
from mapgen.mesher import Mesh
from mapgen.stud import tile

from .cart import Cart

ROOT = Path(__file__).resolve().parent.parent
APPROVED = Path(__file__).resolve().parent / "approved"
MODULES = ROOT / "src" / "shared" / "Config" / "CartModels"
ID = re.compile(r"rbxassetid://\d+")

HEAD = '''--!strict
-- CartModels/{key}: the meshes of {name} (spec 005). Written by `py -m cartgen luau`: do
-- not edit it, change cartgen/carts and write it again.
local CartModel = require(script.Parent.Parent.Parent.Types.CartModel)
local ModelMesh = require(script.Parent.Parent.Parent.Types.ModelMesh)

local STUDS = "{texture}"

local function mesh(id: string, texture: string, size: Vector3, offset: Vector3): ModelMesh.ModelMesh
	return table.freeze({{ MeshId = id, TextureId = texture, Size = size, Offset = offset }})
end

local function wheel(of: ModelMesh.ModelMesh, pivot: Vector3, radius: number, glow: boolean): CartModel.Wheel
	return table.freeze({{ Mesh = of, Pivot = pivot, Radius = radius, Glow = glow }})
end

'''
INDEX = '''--!strict
-- CartModels: the model of each cart, by its number in Config/Carts (spec 005). A cart that is not here is
-- drawn with blocks. Written by `py -m cartgen luau`.
local CartModel = require(script.Parent.Parent.Types.CartModel)
{requires}
local CartModels: {{ [number]: CartModel.CartModel }} = {{
{rows}
}}
table.freeze(CartModels)

return CartModels
'''


def meshes(cart: Cart) -> dict[str, Mesh]:
    """The meshes of `cart` as they are uploaded, by name; the origin of the body is the middle of the
    server's one."""
    found = {}
    for name, shape in cart.shapes.items():
        for glow, end in ((False, ""), (True, GLOW)):
            made = shape.mesh(glow)
            if made is None:
                continue
            if name == "Body" or name.startswith("Damage"):
                made = Mesh(made.points - (0, cart.size[1] / 2, 0), made.uvs, made.colors, made.triangles)
            found[f"{cart.key}_{name}{end}"] = made
    return found


def print_of(made: Mesh) -> str:
    """What changes when a mesh does."""
    found = hashlib.sha256()
    for part, value in vars(made).items():
        found.update(part.encode())
        found.update((np.round(np.asarray(value, float), 4) + 0.0).astype("<f8").tobytes())
    return found.hexdigest()[:16]


def assets(cart: Cart) -> dict:
    file = APPROVED / cart.key / "assets.json"
    return json.loads(file.read_text(encoding="utf-8")) if file.is_file() else {"models": [], "meshes": {}}


def pending(cart: Cart) -> dict[str, Mesh]:
    """The meshes of `cart` that are not in Roblox as they are now."""
    known = {row["print"] for row in assets(cart)["meshes"].values()}
    return {name: made for name, made in meshes(cart).items() if print_of(made) not in known}


def write_file(cart: Cart, out: Path) -> Path | None:
    """The .glb with what is left to upload of `cart`; None when nothing is."""
    made = pending(cart)
    if not made:
        return None
    out.mkdir(parents=True, exist_ok=True)
    source, texture, file = out / "upload.npz", out / "stud.png", out / f"{cart.key}.glb"
    arrays = {f"{name}/{part}": value for name, mesh in made.items() for part, value in vars(mesh).items()}
    np.savez(source, names=np.array(list(made)), **arrays)
    tile().save(texture)
    mapsheet.run(mapsheet.HERE / "bpy_export.py", [str(source), str(texture), str(file)], 120, [file])
    return file


def keep_ids(cart: Cart, model: str, listed: str) -> list[str]:
    """Keep the ids of the meshes in `listed`, one per line as `<name> <id> <x> <y> <z>`, the size Roblox
    gave each. Returns what is wrong; with anything wrong nothing is kept."""
    made, note, wrong, seen = pending(cart), assets(cart), [], set()
    for line in filter(str.strip, listed.split("\n")):
        name, number, *size = line.split()
        if name not in made:
            wrong.append(f"{name} is not waiting for an id")
            continue
        true = np.ptp(made[name].points, axis=0)
        if len(size) != 3 or max(abs(float(a) - b) for a, b in zip(size, true)) > 0.05:
            wrong.append(f"{name} arrived as {size}, not {true.tolist()}")
        seen.add(name)
        note["meshes"][name] = {"id": f"rbxassetid://{int(number)}", "print": print_of(made[name])}
    wrong += [f"{name} has no id" for name in made if name not in seen]
    if not wrong:
        note["models"].append(model)
        note["meshes"] = {name: note["meshes"][name] for name in sorted(meshes(cart))}
        file = APPROVED / cart.key / "assets.json"
        file.parent.mkdir(parents=True, exist_ok=True)
        file.write_text(json.dumps(note, indent=1) + "\n", encoding="utf-8", newline="\n")
    return wrong


def _vector(values: Sequence[float]) -> str:
    return "Vector3.new(" + ", ".join(f"{round(float(v), 3) + 0:g}" for v in values) + ")"


def module(cart: Cart, ids: Mapping[str, str]) -> str:
    """The Luau of `cart`, whose meshes are `ids` by name."""
    made = meshes(cart)

    def row(name: str, shift: Sequence[float] = (0, 0, 0)) -> str:
        if not ID.fullmatch(ids.get(name, "")):
            raise ValueError(f"{name} has no asset id: {ids.get(name)!r}")
        low, high = made[name].points.min(0), made[name].points.max(0)
        texture = '""' if name.endswith(GLOW) else "STUDS"
        middle = (low + high) / 2 + np.array(shift)
        return f'mesh("{ids[name]}", {texture}, {_vector(high - low)}, {_vector(middle)})'

    def listed(field: str, names: Sequence[str]) -> list[str]:
        if not names:
            return [f"\t{field} = {{}},"]
        return [f"\t{field} = {{", *(f"\t\t{row(n)}," for n in names), "\t},"]

    key = cart.key
    lines = [f"local {key}: CartModel.CartModel = table.freeze({{"]
    lines += listed("Body", [f"{key}_Body"])
    lines += listed("Glow", [n for n in (f"{key}_Body{GLOW}",) if n in made])
    lines.append("\tWheels = {")
    for wheel in cart.wheels:
        x, y, z = wheel.pivot
        pivot = (x, y - cart.size[1] / 2, z)
        for end in ("", GLOW):
            if (name := f"{key}_{wheel.mesh}{end}") in made:
                spin = f"{_vector(pivot)}, {wheel.radius:g}, {str(bool(end)).lower()}"
                lines.append(f"\t\twheel({row(name, pivot)}, {spin}),")
    lines.append("\t},")
    lines.append(f"\tTongue = {row(f'{key}_Tongue')},")
    lines.append(f"\tGrip = {row(f'{key}_Grip')},")
    lines += listed("Damage", [f"{key}_Damage{k + 1}" for k in range(len(cart.damage))])
    lines += ["})", "", f"return {key}", ""]
    return HEAD.format(key=key, name=cart.name, texture=TEXTURE) + "\n".join(lines)


def write_modules(carts: Sequence[Cart]) -> list[Path]:
    """Write the module of every cart that is whole in Roblox, and the list of them all."""
    MODULES.mkdir(parents=True, exist_ok=True)
    files, ready = [], []
    for cart in carts:
        if pending(cart):
            continue
        file = MODULES / f"{cart.key}.luau"
        ids = {name: row["id"] for name, row in assets(cart)["meshes"].items()}
        file.write_text(module(cart, ids), encoding="utf-8", newline="\n")
        files.append(file)
        ready.append(cart)
    names = "".join(f"local {k} = require(script.{k})\n" for k in sorted(c.key for c in ready))
    rows = "\n".join(f"\t[{c.index}] = {c.key}," for c in ready)
    index = MODULES / "init.luau"
    index.write_text(INDEX.format(requires=names, rows=rows), encoding="utf-8", newline="\n")
    subprocess.run(["stylua", str(MODULES)], check=True, cwd=ROOT)
    return [*files, index]
