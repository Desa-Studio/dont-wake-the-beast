"""The commands of the generator: py -m gen <command> <creature id>, run from creatures/."""

from __future__ import annotations

import argparse
import json
import re
import shutil
import subprocess
from pathlib import Path

import numpy as np

from . import blender, checks, fiche as fiches, luau, mesh, pipeline, preview, reduce, smooth, stud

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent  # creatures/
GAME = ROOT.parent / "src" / "shared" / "Config" / "Creatures"
ASSETS_FILE = "assets.json"
COMMANDS = ("check", "silhouette", "preview", "export", "approve", "luau")


def format_luau(paths: list[Path]) -> None:
    """Formats the written modules as the repository's gate asks, when stylua is at hand."""
    tool = shutil.which("stylua")
    if tool is None:
        print("stylua was not found: run `stylua src` before the gate")
        return
    subprocess.run([tool, *[str(path) for path in paths]], check=True, cwd=ROOT.parent)


def _versions(folder: Path) -> list[int]:
    if not folder.is_dir():
        return []
    return sorted(int(p.name[1:]) for p in folder.iterdir() if p.is_dir() and p.name[1:].isdigit() and p.name[0] == "v")


def _export(build: pipeline.Build, folder: Path) -> Path:
    """The .glb to upload: every piece where it stands, and the two far meshes beside them."""
    folder.mkdir(parents=True, exist_ok=True)
    creature = build.fiche.id
    aside = np.array([2.0 * build.fiche.size[0], 0.0, 0.0], dtype=np.float32)
    meshes = {
        piece.name: (smooth.as_mesh(piece.shell), np.asarray(piece.pivot, dtype=np.float32)) for piece in build.pieces
    }
    meshes[luau.FAR_SLEEP] = (smooth.as_mesh(build.far_sleep), aside)
    meshes[luau.FAR_STAND] = (smooth.as_mesh(build.far_stand), -aside)
    arrays: dict[str, np.ndarray] = {"names": np.asarray(list(meshes))}
    for name, (built, shift) in meshes.items():
        arrays[f"{name}/positions"] = built.positions + shift
        arrays[f"{name}/normals"] = built.normals
        arrays[f"{name}/colors"] = built.colors
        arrays[f"{name}/uvs"] = built.uvs
        arrays[f"{name}/triangles"] = built.triangles
    npz, glb, tile = folder / f"{creature}.npz", folder / f"{creature}.glb", folder / "stud_512.png"
    np.savez(npz, **arrays)
    stud.make_tile().save(tile)
    blender.run(HERE / "bpy_export.py", [str(npz), str(glb), str(tile)], outputs=[glb])
    npz.unlink()
    return glb


def main(argv: list[str] | None = None, root: Path = ROOT, game: Path = GAME) -> int:
    parser = argparse.ArgumentParser(prog="py -m gen", description="The creature generator.")
    parser.add_argument("command", choices=COMMANDS)
    parser.add_argument("creature", help="the id of a fiche in fichas/, as meadow_common")
    parser.add_argument("--all", action="store_true", help="with check: also every approved creature")
    args = parser.parse_args(argv)
    creature = args.creature
    if not re.fullmatch(r"[a-z][a-z0-9_]*", creature):
        print(f"{creature!r} is not the id of a creature: it is the name of a fiche, as meadow_common")
        return 1
    approved = root / "approved" / creature
    out = root / "out" / creature

    if args.command == "luau":
        assets_path = approved / ASSETS_FILE
        if not assets_path.is_file():
            print(f"{assets_path} is missing: upload the meshes of {creature} and write their ids there")
            return 1

    try:
        build = pipeline.build(fiches.load(root / "fichas" / f"{creature}.toml"))
    except (fiches.FicheError, FileNotFoundError, mesh.EmptyPiece) as error:
        print(f"{creature}: {error}")
        return 1
    try:
        reduced = reduce.reduce(build)
    except blender.BlenderFailed as error:
        print(f"{creature}: {error}")
        return 1
    problems = checks.check(build, reduced)
    for problem in problems:
        print(f"{creature}: {problem.rule}: {problem.message}")

    if args.command == "check":
        # The second list, the creatures approved in the voxel style, does not fail the check.
        changed, _ = checks.regressions(root / "approved", root / "fichas") if args.all else ([], [])
        for other in changed:
            print(f"{other} is no longer what was approved: its fiche or the generator changed")
        if not problems and not changed:
            print(f"{creature}: no problems")
        return 1 if problems or changed else 0
    if problems:
        print(f"{creature}: nothing was made; fix the fiche first")
        return 1
    identity = checks.identity(build)

    if args.command == "luau":
        stored = approved / checks.IDENTITY_FILE
        if not stored.is_file() or json.loads(stored.read_text(encoding="utf-8")).get("identity") != identity:
            print(f"{creature} is no longer what was approved: its fiche or the generator changed. "
                  "Paint it, have it approved and upload it again before writing its modules")  # fmt: skip
            return 1
        assets = json.loads((approved / ASSETS_FILE).read_text(encoding="utf-8"))
        game.mkdir(parents=True, exist_ok=True)
        module = game / f"{luau.module_name(creature)}.luau"
        module.write_text(luau.data_module(build, assets), encoding="utf-8", newline="\n")
        with_assets = [p.parent.name for p in sorted((root / "approved").glob(f"*/{ASSETS_FILE}"))]
        index = game / "init.luau"
        index.write_text(luau.index_module(with_assets), encoding="utf-8", newline="\n")
        format_luau([module, index])
        print(f"wrote {module} and {index}")
        return 0

    if args.command == "approve":
        versions = _versions(out)
        last = out / f"v{versions[-1]:02d}" if versions else None
        if last is None or not (last / "portrait.png").is_file():
            print(f"{creature}: the last version is not a colour preview; run `preview` first")
            return 1
        painted = json.loads((last / checks.IDENTITY_FILE).read_text(encoding="utf-8"))
        if painted.get("identity") != identity:
            print(f"{creature}: the fiche changed since v{versions[-1]:02d} was painted; run `preview` again")
            return 1
        # Only what this version is: an older approval leaves nothing behind.
        if approved.is_dir():
            for path in approved.iterdir():
                if path.name != ASSETS_FILE:
                    path.unlink()
        approved.mkdir(parents=True, exist_ok=True)
        for path in last.iterdir():
            shutil.copy2(path, approved / path.name)
        print(f"approved {creature} v{versions[-1]:02d} in {approved}")
        return 0

    try:
        if args.command == "export":
            print(f"wrote {_export(build, out / 'upload')}")
            return 0

        # silhouette or preview: a new version folder each time, so the one before stays beside it.
        version = (_versions(out) or [0])[-1] + 1
        folder = out / f"v{version:02d}"
        grey = args.command == "silhouette"
        made = preview.render(build, folder, grey=grey, title=f"{build.fiche.name} · v{version:02d}")
    except blender.BlenderFailed as error:
        print(f"{creature}: {error}")
        return 1
    # What was painted, so that `approve` can tell a fiche that changed afterwards.
    painted = {"identity": identity, "version": version, "grey": grey, "style": checks.STYLE}
    (folder / checks.IDENTITY_FILE).write_text(json.dumps(painted, indent=1) + "\n", encoding="utf-8")
    print(f"wrote {made.sheet.parent}")
    return 0
