"""Builds the test model and exports it: py -m gen.probe <outdir> (run from creatures/)."""

from __future__ import annotations

import sys
from pathlib import Path

import numpy as np

from . import blender, probe_model, smooth, stud

HERE = Path(__file__).resolve().parent
WHOLE = "Whole"


def pack(grid) -> dict[str, np.ndarray]:
    """Every piece of the grid, and the grid as one piece, as the arrays bpy_export reads.

    The test model is cells set by hand, with no fiche and so no surface to bring them onto: its
    pieces are the cells as they stand.
    """
    pieces = {name: smooth.as_mesh(smooth.blocks(grid, grid.bone == index)) for index, name in enumerate(grid.bones)}
    pieces[WHOLE] = smooth.as_mesh(smooth.blocks(grid, grid.occ))
    arrays: dict[str, np.ndarray] = {"names": np.asarray(list(pieces))}
    for name, built in pieces.items():
        arrays[f"{name}/positions"] = built.positions
        arrays[f"{name}/normals"] = built.normals
        arrays[f"{name}/colors"] = built.colors
        arrays[f"{name}/uvs"] = built.uvs
        arrays[f"{name}/triangles"] = built.triangles
    return arrays


def main(outdir: Path) -> None:
    # Blender resolves a relative path against its own folder, not ours.
    outdir = outdir.resolve()
    outdir.mkdir(parents=True, exist_ok=True)
    arrays = pack(probe_model.make())
    npz, glb, tile = outdir / "probe.npz", outdir / "probe.glb", outdir / "stud_512.png"
    np.savez(npz, **arrays)
    stud.make_tile().save(tile)
    printed = blender.run(HERE / "bpy_export.py", [str(npz), str(glb), str(tile)], outputs=[glb])
    for name in arrays["names"]:
        print(f"{name}: {len(arrays[f'{name}/triangles'])} triangles")
    print(next(line for line in printed.splitlines() if line.startswith("PIECES ")))


if __name__ == "__main__":
    main(Path(sys.argv[1]))
