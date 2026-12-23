"""The orders: check, sheet, approve, export and luau. See README.md."""

from __future__ import annotations

import argparse
import json
import re
import shutil
import sys
from pathlib import Path

from . import export, luau, sheet
from .checks import meshes, problems
from .pieces import SETS, named
from .scenes import SCENES
from .scenes.common import CONCEPT

OUT = Path(__file__).resolve().parent / "out"
APPROVED = Path(__file__).resolve().parent / "approved"
MODULES = sheet.ROOT / "src" / "shared" / "Config" / "MapPieces"
# The studs as they were uploaded with the base: every piece wears this one texture.
TEXTURE = "rbxassetid://83717475543933"
PLACES = sheet.ROOT / "src" / "shared" / "Config" / "Landmarks"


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
    out, zone = _next(OUT / name), SCENES[name]
    places, shots = zone.scene()
    lit = {"haze": zone.HAZE, "light": getattr(zone, "LIGHT", sheet.DAY)}
    known = [piece for pieces in SETS.values() for piece in pieces]
    needed = {place["mesh"] for place in places} | {piece.name for piece in SETS[name]}
    made = sheet.drawn(p for p in (*known, *zone.STAND_INS) if p.name in needed)
    for shot, file in zip(shots, sheet.paint(out / "scene", made, places, shots, **lit)):
        concept = sheet.ROOT / CONCEPT / f"{shot['name']}.jpg"
        if concept.is_file():
            sheet.beside(concept, file, shot["title"], out / f"{shot['name']}.jpg")
        else:
            sheet.saved(file, out / f"{shot['name']}.jpg")
    if near:
        if hasattr(zone, "closeups"):
            places, shots = zone.closeups()
            sheet.column(sheet.paint(out / "closeups", made, places, shots), shots, out / "closeups.jpg")
        sheet.pieces_sheet(out, SETS[name], zone.tints() if hasattr(zone, "tints") else {})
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


def keep_ids(name: str, models: list[str], listed: str) -> int:
    """Keep in approved/<set>/assets.json the ids of the meshes in `listed`, one per line as
    `<name> <id> <x> <y> <z>`: the size Roblox gave each, which must be that of its mesh."""
    if not _approved(name):
        return 1
    made = {key.replace("/glow", export.GLOW): mesh for key, mesh in sheet.drawn(SETS[name]).items()}
    ids, wrong = {}, []
    for line in listed.split("\n"):
        mesh, number, *size = line.split() or ("", "")
        if mesh in made:
            ids[mesh] = f"rbxassetid://{number}"
            true = made[mesh].points.max(0) - made[mesh].points.min(0)
            if max(abs(float(a) - b) for a, b in zip(size, true)) > 0.05:
                wrong.append(f"{mesh} arrived as {size}, not {true.tolist()}")
    wrong += [f"{mesh} has no id" for mesh in made if mesh not in ids]
    print(*wrong, sep="\n")
    if wrong:
        return 1
    note = {"models": models, "texture": TEXTURE, "meshes": dict(sorted(ids.items()))}
    (APPROVED / name / "assets.json").write_text(json.dumps(note, indent=1), encoding="utf-8", newline="\n")
    return write_module(name)


def write_module(name: str) -> int:
    """Write the module of the set from the ids of approved/<set>/assets.json."""
    if not _approved(name):
        return 1
    assets = json.loads((APPROVED / name / "assets.json").read_text(encoding="utf-8"))
    MODULES.mkdir(parents=True, exist_ok=True)
    file = MODULES / f"{name.capitalize()}.luau"
    text = luau.module(name, SETS[name], assets["meshes"], assets["texture"])
    file.write_text(text, encoding="utf-8", newline="\n")
    PLACES.mkdir(parents=True, exist_ok=True)
    places = PLACES / file.name
    places.write_text(luau.landmarks(name, SCENES[name].landmarks()), encoding="utf-8", newline="\n")
    print(file, places, sep="\n")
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
    kept = orders.add_parser("ids")
    kept.add_argument("name", choices=sorted(SETS))
    kept.add_argument("models", nargs="+")
    given = parser.parse_args(arguments)
    if given.order == "ids":
        return keep_ids(given.name, given.models, sys.stdin.read())
    if given.order == "check":
        return check(given.names)
    if given.order == "sheet":
        return make_sheet(given.name, given.near)
    return simple[given.order](given.name)
