"""The orders: check and sheet. See README.md."""

from __future__ import annotations

import argparse
import re
from pathlib import Path

from . import scenes, sheet
from .checks import meshes, problems
from .pieces import SETS, named

OUT = Path(__file__).resolve().parent / "out"
HAZE = ("#bfe3fb", 180, 700, 0.5)


def check(names: list[str]) -> int:
    """Print the triangles of each piece and what is wrong with it; 1 if anything is."""
    pieces = [named(n) for n in names] or [p for every in SETS.values() for p in every]
    failed, total = 0, 0
    for piece in pieces:
        count = sum(len(made.triangles) for made in meshes(piece, piece.build()) if made)
        total += count
        print(f"{piece.name:14}{count:7}")
        for problem in problems(piece):
            failed = 1
            print(f"  {problem}")
    print(f"{len(pieces)} pieces, {total} triangles")
    return failed


def _next(folder: Path) -> Path:
    """The next free vNN of `folder`."""
    used = [int(m[1]) for p in folder.glob("v*") if (m := re.fullmatch(r"v(\d+)", p.name))]
    return folder / f"v{max(used, default=0) + 1:02d}"


def make_sheet(name: str, near: bool) -> int:
    """Paint the set `name` put together beside its concept and, with `near`, each piece of it."""
    if any(problems(piece) for piece in SETS[name]):
        print("some pieces are not ready: run `check`")
        return 1
    out = _next(OUT / name)
    places, shots = getattr(scenes, name)()
    made = sheet.drawn((*SETS[name], *scenes.STAND_INS))
    for shot, file in zip(shots, sheet.paint(out / "scene", made, places, shots, haze=HAZE)):
        concept = sheet.ROOT / scenes.CONCEPT / f"{shot['name']}.jpg"
        if concept.is_file():
            sheet.beside(concept, file, shot["title"], out / f"{shot['name']}.jpg")
        else:
            sheet.saved(file, out / f"{shot['name']}.jpg")
    if near:
        places, shots = scenes.gates()
        sheet.column(sheet.paint(out / "gates", made, places, shots), shots, out / "gates.jpg")
        sheet.pieces_sheet(out, SETS[name], {"PenTint": scenes.OWNERS[0]})
    print(out)
    return 0


def main(arguments: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(prog="mapgen")
    orders = parser.add_subparsers(dest="order", required=True)
    orders.add_parser("check").add_argument("names", nargs="*")
    painted = orders.add_parser("sheet")
    painted.add_argument("name", choices=sorted(SETS))
    painted.add_argument("--near", action="store_true")
    given = parser.parse_args(arguments)
    if given.order == "check":
        return check(given.names)
    return make_sheet(given.name, given.near)
