"""The module the game reads: the meshes of a set, where they go and what of each piece is solid."""

from __future__ import annotations

import hashlib
import re
from typing import Mapping, Sequence

import numpy as np

from .export import GLOW
from .mesher import Mesh
from .piece import Piece
from .sheet import drawn

ID = re.compile(r"rbxassetid://\d+")

HEAD = '''--!strict
-- MapPieces/{name}: the pieces of the set `{set}` of the map. Written by `py -m mapgen luau {set}`: do
-- not edit it, change mapgen/pieces and write it again.
local MapPiece = require(script.Parent.Parent.Parent.Types.MapPiece)
{solid}
local {name}: {{ [string]: MapPiece.MapPiece }} = {{
'''
SOLID = """
local function solid(center: Vector3, size: Vector3): MapPiece.Solid
	return table.freeze({ Center = center, Size = size })
end
"""
TAIL = '''}}
table.freeze({name})

return {name}
'''


PLACES_HEAD = '''--!strict
-- Landmarks/{name}: where the pieces of the set `{set}` stand, as in the sheet the user approved. Written
-- by `py -m mapgen luau {set}`: do not edit it, change mapgen/scenes/ and write it again.
local Landmark = require(script.Parent.Parent.Parent.Types.Landmark)

local {name}: {{ Landmark.Landmark }} = {{
'''


def identity(pieces: Sequence[Piece]) -> str:
    """A print of the meshes of `pieces`, that changes when any of them does."""
    print_ = hashlib.sha256()
    for name, mesh in sorted(drawn(pieces).items()):
        print_.update(name.encode())
        for part, value in vars(mesh).items():
            print_.update(part.encode())
            print_.update(np.round(np.asarray(value, float), 5).astype("<f8").tobytes())
    return print_.hexdigest()[:16]


def _vector(values) -> str:
    return "Vector3.new(" + ", ".join(f"{round(float(v), 3) + 0:g}" for v in values) + ")"


def _box(mesh: Mesh | None) -> tuple[str, str]:
    if mesh is None:
        return "Vector3.zero", "Vector3.zero"
    low, high = mesh.points.min(0), mesh.points.max(0)
    return _vector(high - low), _vector((low + high) / 2)


def _id(ids: Mapping[str, str], name: str) -> str:
    if not ID.fullmatch(ids.get(name, "")):
        raise ValueError(f"{name} has no asset id: {ids.get(name)!r}")
    return ids[name]


def landmarks(name: str, places: Sequence[Mapping]) -> str:
    """The Luau of where the pieces of the set `name` stand: the places of its scene."""
    title, lines = name.capitalize(), []
    for place in places:
        fields = [
            f'Piece = "{place["mesh"]}"',
            f"At = {_vector(place['at'])}",
            f"Turn = {place.get('turn', 0)}",
            f"Scale = {round(place.get('scale', 1), 2):g}",
        ]
        if "tint" in place:
            red, green, blue = (int(place["tint"][i : i + 2], 16) for i in (1, 3, 5))
            fields.append(f"Tint = Color3.fromRGB({red}, {green}, {blue})")
        lines.append("\t{ " + ", ".join(fields) + " },")
    return PLACES_HEAD.format(name=title, set=name) + "\n".join(lines) + "\n" + TAIL.format(name=title)


def _no_mix_up(made: Mapping[str, Mesh], ids: Mapping[str, str]) -> None:
    """Two meshes may share an id only when they are the same one: Roblox keeps it once."""
    first: dict[str, Mesh] = {}
    for key, mesh in made.items():
        other = first.setdefault(ids.get(key.replace("/glow", GLOW), key), mesh)
        if any(not np.array_equal(a, b) for a, b in zip(vars(mesh).values(), vars(other).values())):
            raise ValueError("two meshes have the same asset id")


def module(name: str, pieces: Sequence[Piece], ids: Mapping[str, str], texture: str) -> str:
    """The Luau of the set `name`, whose meshes are `ids` by name and whose texture is `texture`."""
    made, title = drawn(pieces), name.capitalize()
    _no_mix_up(made, ids)
    lines = []
    for piece in sorted(pieces, key=lambda p: p.name):
        glows, plain = f"{piece.name}/glow" in made, piece.name in made
        size, offset = _box(made.get(piece.name))
        glow_size, glow_offset = _box(made.get(f"{piece.name}/glow"))
        lines += [
            f"\t{piece.name} = {{",
            f'\t\tMeshId = "{_id(ids, piece.name) if plain else ""}",',
            f"\t\tSize = {size},",
            f"\t\tOffset = {offset},",
            f'\t\tGlowMeshId = "{_id(ids, piece.name + GLOW) if glows else ""}",',
            f"\t\tGlowSize = {glow_size},",
            f"\t\tGlowOffset = {glow_offset},",
            f'\t\tTextureId = "{texture}",',
            f"\t\tTinted = {str(piece.tint).lower()},",
        ]
        if piece.solids:
            lines.append("\t\tSolids = {")
            for box in piece.solids:
                lines.append(f"\t\t\tsolid({_vector(box.center)}, {_vector(box.size)}),")
            lines.append("\t\t},")
        else:
            lines.append("\t\tSolids = {},")
        room = piece.room if piece.place == "field" else 0
        lines += [f"\t\tRoom = {room:g},", f"\t\tQuiet = {str(piece.quiet).lower()},", "\t},"]
    solid = SOLID if any(piece.solids for piece in pieces) else ""
    return HEAD.format(name=title, set=name, solid=solid) + "\n".join(lines) + "\n" + TAIL.format(name=title)
