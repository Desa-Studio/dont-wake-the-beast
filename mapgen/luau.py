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

local {name}: {{ [string]: MapPiece.MapPiece }} = {{
'''
TAIL = '''}}
table.freeze({name})

return {name}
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


def module(name: str, pieces: Sequence[Piece], ids: Mapping[str, str], texture: str) -> str:
    """The Luau of the set `name`, whose meshes are `ids` by name and whose texture is `texture`."""
    if len(set(ids.values())) != len(ids):
        raise ValueError("two meshes have the same asset id")
    made, title = drawn(pieces), name.capitalize()
    lines = []
    for piece in sorted(pieces, key=lambda p: p.name):
        glows = f"{piece.name}/glow" in made
        size, offset = _box(made[piece.name])
        glow_size, glow_offset = _box(made.get(f"{piece.name}/glow"))
        lines += [
            f"\t{piece.name} = table.freeze({{",
            f'\t\tMeshId = "{_id(ids, piece.name)}",',
            f"\t\tSize = {size},",
            f"\t\tOffset = {offset},",
            f'\t\tGlowMeshId = "{_id(ids, piece.name + GLOW) if glows else ""}",',
            f"\t\tGlowSize = {glow_size},",
            f"\t\tGlowOffset = {glow_offset},",
            f'\t\tTexture = "{texture}",' if piece.tint else '\t\tTexture = "",',
            f"\t\tTinted = {str(piece.tint).lower()},",
        ]
        if piece.solids:
            lines.append("\t\tSolids = table.freeze({")
            for box in piece.solids:
                lines.append(f"\t\t\t{{ Center = {_vector(box.center)}, Size = {_vector(box.size)} }},")
            lines.append("\t\t}),")
        else:
            lines.append("\t\tSolids = table.freeze({}),")
        lines.append("\t}),")
    return HEAD.format(name=title, set=name) + "\n".join(lines) + "\n" + TAIL.format(name=title)
