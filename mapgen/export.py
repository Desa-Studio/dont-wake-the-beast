"""The files that are uploaded to Roblox: ten pieces in each, with the one texture of the map."""

from __future__ import annotations

from pathlib import Path
from typing import Sequence, TypeVar

import numpy as np

from .piece import Piece
from .sheet import HERE, drawn, run
from .stud import tile

T = TypeVar("T")
AT_ONCE = 10
GLOW = "_Glow"  # what the mesh that glows adds to the name of its piece


def batches(pieces: Sequence[T]) -> list[Sequence[T]]:
    return [pieces[i : i + AT_ONCE] for i in range(0, len(pieces), AT_ONCE)]


def write(pieces: Sequence[Piece], out: Path, name: str) -> Path:
    """Write `pieces` to `out/<name>.glb`, where each of them stands at the origin."""
    out.mkdir(parents=True, exist_ok=True)
    made = {key.replace("/glow", GLOW): mesh for key, mesh in drawn(pieces).items()}
    meshes, texture, file = out / f"{name}.npz", out / "stud.png", out / f"{name}.glb"
    arrays = {f"{key}/{part}": value for key, mesh in made.items() for part, value in vars(mesh).items()}
    np.savez(meshes, names=np.array(list(made)), **arrays)
    tile().save(texture)
    run(HERE / "bpy_export.py", [str(meshes), str(texture), str(file)], 120, [file])
    return file
