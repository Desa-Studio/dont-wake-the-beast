"""The orders: check, sheet, approve, export and luau. See README.md."""

from __future__ import annotations

import argparse
import json
import re
import shutil
from pathlib import Path

from . import export, luau, scenes, sheet
from .checks import meshes, problems
from .pieces import SETS, named

OUT = Path(__file__).resolve().parent / "out"
APPROVED = Path(__file__).resolve().parent / "approved"
MODULES = sheet.ROOT / "src" / "shared" / "Config" / "MapPieces"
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
    note = {"identity": luau.identity(SETS[name])}
    (out / "identity.json").write_text(json.dumps(note, indent=1), encoding="utf-8")
    print(out)
    return 0


def approve(name: str) -> int:
    """Keep the last sheet of the set `name`, which the user approved, and what its meshes were."""
    sheets = max((OUT / name).glob("v*"), default=None)
    if sheets is None:
        print("there is no sheet to approve: run `sheet`")
        return 1
    painted = json.loads((sheets / "identity.json").read_text(encoding="utf-8"))["identity"]
    if painted != luau.identity(SETS[name]):
        print(f"the pieces are not those of {sheets.name}: run `sheet` and show it again")
        return 1
    kept = APPROVED / name
    kept.mkdir(parents=True, exist_ok=True)
    for file in (*sheets.glob("*.jpg"), sheets / "identity.json"):
        shutil.copy(file, kept / file.name)
    print(kept)
    return 0


def _approved(name: str) -> bool:
    """Whether the pieces of `name` still are the ones that were approved; says so when not."""
    file = APPROVED / name / "identity.json"
    if file.is_file() and json.loads(file.read_text(encoding="utf-8"))["identity"] == luau.identity(SETS[name]):
        return True
    print(f"the pieces of {name} are not the approved ones")
    return False


def write_files(name: str) -> int:
    """Write the files to upload, ten pieces in each."""
    if not _approved(name):
        return 1
    for index, pieces in enumerate(export.batches(SETS[name]), 1):
        print(export.write(pieces, OUT / name / "upload", f"{name}-{index}"))
    return 0


def write_module(name: str) -> int:
    """Write the module of the set from the ids of approved/<set>/assets.json."""
    if not _approved(name):
        return 1
    assets = json.loads((APPROVED / name / "assets.json").read_text(encoding="utf-8"))
    MODULES.mkdir(parents=True, exist_ok=True)
    file = MODULES / f"{name.capitalize()}.luau"
    text = luau.module(name, SETS[name], assets["meshes"], assets["texture"])
    file.write_text(text, encoding="utf-8", newline="\n")
    print(file)
    return 0


def main(arguments: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(prog="mapgen")
    orders = parser.add_subparsers(dest="order", required=True)
    orders.add_parser("check").add_argument("names", nargs="*")
    painted = orders.add_parser("sheet")
    painted.add_argument("name", choices=sorted(SETS))
    painted.add_argument("--near", action="store_true")
    simple = {"approve": approve, "export": write_files, "luau": write_module}
    for order in simple:
        orders.add_parser(order).add_argument("name", choices=sorted(SETS))
    given = parser.parse_args(arguments)
    if given.order == "check":
        return check(given.names)
    if given.order == "sheet":
        return make_sheet(given.name, given.near)
    return simple[given.order](given.name)
