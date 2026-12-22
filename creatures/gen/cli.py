"""The commands of the generator: py -m gen <command> <creature id>, run from creatures/.

`check`, `silhouette` and `preview` reduce the creature in Blender as they run, and the two that
paint keep the meshes they painted beside the pictures. `approve` copies them with the rest, and
`export` and `luau` work with the approved ones: what is uploaded is what was approved, triangle
by triangle (decision D112). The ids `luau` writes are those of the approved meshes and of no
others (decision D117).

A creature is approved with its sleeping body (decision D119): `check` says that a fiche has none
yet, and `approve` refuses it.
"""

from __future__ import annotations

import argparse
import json
import re
import shutil
import subprocess
from pathlib import Path

import numpy as np

from . import asleep, blender, checks, fiche as fiches, luau, mesh, pipeline, preview, reduce

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent  # creatures/
GAME = ROOT.parent / "src" / "shared" / "Config" / "Creatures"
ASSETS_FILE = "assets.json"
COMMANDS = ("check", "silhouette", "preview", "export", "approve", "luau")
# What a command that needs Blender may meet: it is not installed, or its run fails.
BLENDER_ERRORS = (blender.BlenderNotFound, blender.BlenderFailed)


class Refused(Exception):
    """A command that does not go on. What it says is the line to print."""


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


def _stored(path: Path) -> dict:
    """What an identity.json says of what was painted; nothing when it is missing or is not one."""
    try:
        kept = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return {}
    return kept if isinstance(kept, dict) else {}


def _kept(folder: Path, identity: str, missing: str, changed: str, swapped: str) -> reduce.Reduced:
    """The meshes kept in a folder with its pictures, when they are of the creature of `identity`.

    Refused with `missing` when the folder has no meshes, with `changed` when what was painted
    there is not what the fiche builds today, and with `swapped` when the meshes in the file
    are not the ones the folder says were painted.
    """
    file = folder / reduce.FILE
    if not file.is_file():
        raise Refused(missing)
    stored = _stored(folder / checks.IDENTITY_FILE)
    if stored.get("identity") != identity:
        raise Refused(changed)
    try:
        made = reduce.load(file)
    except (OSError, reduce.Unreadable) as error:
        raise Refused(f"{file} does not load: {error}") from None
    if stored.get("meshes") != reduce.digest(made):
        raise Refused(swapped)
    return made


def _assets(path: Path, build: pipeline.Build, identity: str, reduced: str) -> dict:
    """What an assets.json says, when it has the ids of the approved meshes of a creature.

    `approve` keeps the assets.json of an approval before, whose ids are of other meshes. So the
    file says what its ids are of, with the two values of the identity.json of that approval:
    the creature (`identity`) and its meshes (`reduced`, their digest). The same fiche reduced
    another way is the same creature with other meshes, and the ids are used for those of the
    file only.
    """
    creature = build.fiche.id
    try:
        assets = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as error:
        raise Refused(f"{path} is not valid JSON ({error}): write the ids of the meshes of {creature} there") from None
    if not isinstance(assets, dict):
        raise Refused(f"{path} is not a JSON object with the ids of the meshes of {creature}")
    upload = ("upload the approved meshes and write their ids there, with the two values of "
              f'{checks.IDENTITY_FILE}: its "identity", and its "meshes" as "reduced"')  # fmt: skip
    if "identity" not in assets:
        raise Refused(f'{path} has no "identity", so its ids count as of another version of {creature}: {upload}')
    if assets["identity"] != identity:
        raise Refused(f"{path} has the ids of another version of {creature}: {upload}")
    if "reduced" not in assets:
        raise Refused(f'{path} has no "reduced", so its ids count as of other meshes of {creature}: {upload}')
    if assets["reduced"] != reduced:
        raise Refused(f"{path} has the ids of other meshes of {creature}: {upload}")
    # What the assets.json of a creature of the voxel style has, and stays in a file edited in
    # place: it would lay the stud texture over a low poly creature.
    if "texture" in assets:
        raise Refused(f'{path} has a "texture", and a low poly creature has no texture: remove that key')
    meshes = assets.get("meshes")
    wanted = [*(piece.name for piece in build.pieces), luau.FAR_SLEEP, luau.FAR_STAND]
    if build.lying is not None:
        wanted.append(asleep.BODY)
        if build.lying.glow is not None:
            wanted.append(asleep.GLOW)
    missing = [name for name in wanted if not isinstance(meshes, dict) or name not in meshes]
    if missing:
        raise Refused(f"{path} has no mesh id for {', '.join(missing)}: upload them and write their ids there")
    empty = [name for name in wanted if not isinstance(meshes[name], str) or not meshes[name].strip()]
    if empty:
        raise Refused(f"{path} has a mesh id that is not a non-empty string for {', '.join(empty)}: "
                      'write the id Roblox gave each one, as "rbxassetid://123"')  # fmt: skip
    return assets


def _export(build: pipeline.Build, reduced: reduce.Reduced, folder: Path) -> Path:
    """The .glb to upload: every piece where it stands, the two far meshes beside them, and the
    sleeping body with its glow behind them, when there is one.

    The meshes go to Blender as they are, three corners of its own for every triangle, so the
    faces are flat in the file too.
    """
    folder.mkdir(parents=True, exist_ok=True)
    creature = build.fiche.id
    aside = np.array([2.0 * build.fiche.size[0], 0.0, 0.0], dtype=np.float32)
    meshes = {
        piece.name: (reduced.pieces[piece.name], np.asarray(piece.pivot, dtype=np.float32)) for piece in build.pieces
    }
    meshes[luau.FAR_SLEEP] = (reduced.far_sleep, aside)
    meshes[luau.FAR_STAND] = (reduced.far_stand, -aside)
    behind = np.array([0.0, 0.0, 2.0 * build.fiche.size[2]], dtype=np.float32)
    for name, made in ((asleep.BODY, reduced.sleep_body), (asleep.GLOW, reduced.sleep_glow)):
        if made is not None:
            meshes[name] = (made, behind)
    # What bpy_export.py reads of a mesh, and nothing else.
    arrays: dict[str, np.ndarray] = {"names": np.asarray(list(meshes))}
    for name, (built, shift) in meshes.items():
        arrays[f"{name}/positions"] = built.positions + shift
        arrays[f"{name}/colors"] = built.colors
        arrays[f"{name}/triangles"] = built.triangles
    npz, glb = folder / f"{creature}.npz", folder / f"{creature}.glb"
    np.savez(npz, **arrays)
    try:
        blender.run(HERE / "bpy_export.py", [str(npz), str(glb)], outputs=[glb])
    finally:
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
        # Before its fiche is read: the one of a creature of the voxel style no longer loads.
        stored = approved / checks.IDENTITY_FILE
        if stored.is_file() and _stored(stored).get("style") != checks.STYLE:
            print(f"{creature} is approved in the voxel style, and its module stays as it is: "
                  "paint it in low poly, have it approved and upload it before writing its module")  # fmt: skip
            return 1
        assets_path = approved / ASSETS_FILE
        if not assets_path.is_file():
            print(f"{assets_path} is missing: upload the meshes of {creature} and write their ids there")
            return 1

    try:
        build = pipeline.build(fiches.load(root / "fichas" / f"{creature}.toml"))
    except (fiches.FicheError, FileNotFoundError, mesh.EmptyPiece) as error:
        print(f"{creature}: {error}")
        return 1
    identity = checks.identity(build)

    # The meshes of the command: the ones it reduces now, or the ones kept when they were painted.
    last = None
    try:
        if args.command == "approve":
            if build.lying is None:
                raise Refused(f"{creature} has no sleeping body: write its `[asleep]` and paint it again")
            versions = _versions(out)
            last = out / f"v{versions[-1]:02d}" if versions else None
            if last is None or not (last / "portrait.png").is_file():
                raise Refused(f"{creature}: the last version is not a colour preview; run `preview` first")
            reduced = _kept(
                last, identity,
                missing=f"{creature}: {last.name} was painted without keeping its meshes, "
                        f"{reduce.FILE}; run `preview` again",
                changed=f"{creature}: the fiche changed since {last.name} was painted; run `preview` again",
                swapped=f"{creature}: the {reduce.FILE} of {last.name} is not the one its "
                        f"{checks.IDENTITY_FILE} says was painted; run `preview` again",
            )  # fmt: skip
        elif args.command in ("export", "luau"):
            after = "exporting it" if args.command == "export" else "writing its modules"
            reduced = _kept(
                approved, identity,
                missing=f"{approved / reduce.FILE} is missing: {creature} has no approved meshes. "
                        "Paint it with `preview` and have it approved first",
                changed=f"{creature} is no longer what was approved: its fiche or the generator changed. "
                        f"Paint it, have it approved and upload it again before {after}",
                swapped=f"{approved / reduce.FILE} is not the one that was approved, by what "
                        f"{checks.IDENTITY_FILE} says of its meshes. "
                        f"Paint {creature}, have it approved and upload it again before {after}",
            )  # fmt: skip
        else:
            reduced = reduce.reduce(build)
        reduce.match(build, reduced)
        # The ids are of these meshes, or no module is written with them.
        assets = {}
        if args.command == "luau":
            assets = _assets(approved / ASSETS_FILE, build, identity, reduce.digest(reduced))
    except Refused as refusal:
        print(refusal)
        return 1
    except (*BLENDER_ERRORS, reduce.Mismatch) as error:
        print(f"{creature}: {error}")
        return 1
    problems = checks.check(build, reduced)
    for problem in problems:
        print(f"{creature}: {problem.rule}: {problem.message}")

    if args.command == "check":
        if build.lying is None:
            print(f"{creature} has no sleeping body yet: it needs its `[asleep]` before it is approved")
        changed, pending = checks.regressions(root / "approved", root / "fichas") if args.all else ([], [])
        for other in changed:
            print(f"{other} is no longer what was approved: its fiche or the generator changed")
        # A creature approved in the voxel style is named, and does not fail the check (D113).
        for other in pending:
            print(f"{other} is pending its low poly version: it stays in the game as approved, in the voxel style")
        if not problems and not changed:
            print(f"{creature}: no problems")
        return 1 if problems or changed else 0
    if problems:
        print(f"{creature}: nothing was made; fix the fiche first")
        return 1

    if args.command == "luau":
        game.mkdir(parents=True, exist_ok=True)
        module = game / f"{luau.module_name(creature)}.luau"
        module.write_text(luau.data_module(build, reduced, assets), encoding="utf-8", newline="\n")
        # Every creature with uploaded meshes, the ones of the voxel style too (D113).
        with_assets = [p.parent.name for p in sorted((root / "approved").glob(f"*/{ASSETS_FILE}"))]
        index = game / "init.luau"
        index.write_text(luau.index_module(with_assets), encoding="utf-8", newline="\n")
        format_luau([module, index])
        print(f"wrote {module} and {index}")
        return 0

    if args.command == "approve":
        # Only what this version is: an older approval leaves nothing behind.
        if approved.is_dir():
            for path in approved.iterdir():
                if path.name != ASSETS_FILE:
                    path.unlink()
        approved.mkdir(parents=True, exist_ok=True)
        for path in last.iterdir():
            shutil.copy2(path, approved / path.name)
        print(f"approved {creature} {last.name} in {approved}")
        return 0

    try:
        if args.command == "export":
            print(f"wrote {_export(build, reduced, out / 'upload')}")
            return 0

        # silhouette or preview: a new version folder each time, so the one before stays beside it.
        version = (_versions(out) or [0])[-1] + 1
        folder = out / f"v{version:02d}"
        grey = args.command == "silhouette"
        made = preview.render(build, reduced, folder, grey=grey, title=f"{build.fiche.name} · v{version:02d}")
    except BLENDER_ERRORS as error:
        print(f"{creature}: {error}")
        return 1
    # What was painted, so that `approve` can tell a fiche that changed afterwards, and meshes
    # that are not the ones kept here.
    painted = {"identity": identity, "version": version, "grey": grey, "style": checks.STYLE,
               "meshes": reduce.digest(reduced)}  # fmt: skip
    try:
        # The meshes that were painted, for `approve` to keep and `export` to upload.
        reduce.save(reduced, folder / reduce.FILE)
        (folder / checks.IDENTITY_FILE).write_text(json.dumps(painted, indent=1) + "\n", encoding="utf-8")
    except OSError as error:
        # Pictures without their meshes are no version: the one before stays the last. What
        # might be left has no whole identity.json, so `approve` would not take it either.
        shutil.rmtree(folder, ignore_errors=True)
        left = f"; remove {folder} by hand" if folder.exists() else ""
        print(f"{creature}: {folder.name} could not be kept ({error}){left}")
        return 1
    print(f"wrote {made.sheet.parent}")
    return 0
