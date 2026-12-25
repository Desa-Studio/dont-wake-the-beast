"""The commands of the generator: py -m gen <command> <creature id>, run from creatures/.

`check`, `silhouette` and `preview` reduce the creature in Blender as they run, and the two that
paint keep the meshes they painted beside the pictures. `approve` copies them with the rest, and
`export` and `luau` work with the approved ones: what is uploaded is what was approved, triangle
by triangle (decision D112). The ids `luau` writes are those of the approved meshes and of no
others (decision D117).

A creature is approved with its sleeping body (decision D119): `check` says that a fiche has none
yet, and `approve` refuses it.

`mutations` paints those of a creature, which are approved and exported apart from it, with
`--mutations`.

`faces all` writes where the eyes of every approved creature are, for the game to draw its faces.
"""

from __future__ import annotations

import argparse
import json
import re
import shutil
import subprocess
from concurrent.futures.process import BrokenProcessPool
from pathlib import Path

import numpy as np

from PIL import Image

from . import asleep, blender, checks, faces, fiche as fiches, luau, mesh, pipeline, preview, reduce, sculpt, sheet

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent  # creatures/
GAME = ROOT.parent / "src" / "shared" / "Config" / "Creatures"
ASSETS_FILE = "assets.json"
# The id Roblox gives a mesh that is uploaded.
MESH_ID = re.compile(r"rbxassetid://[1-9][0-9]*")
COMMANDS = ("check", "silhouette", "preview", "mutations", "export", "approve", "luau", "faces")
# Where the mutations of a creature are kept, in its folder of versions and in the approved one.
MUTATIONS = "mutations"
# The picture of a version of them, and the one of every creature together.
MUTATIONS_FILE = "mutations.png"
# How many mutations are built at once, unless `--workers` says it.
WORKERS = 3
# What a command that needs Blender may meet: it is not installed, or its run fails.
BLENDER_ERRORS = (blender.BlenderNotFound, blender.BlenderFailed)


def _faces(root: Path) -> str:
    """The text of the module of the faces: of every approved creature, from its fiche and its meshes."""
    found, mutations = {}, {}
    for path in sorted((root / "approved").glob(f"*/{reduce.FILE}")):
        name, folder = path.parent.name, path.parent / MUTATIONS
        fiche = fiches.load(root / "fichas" / f"{name}.toml")
        found[name] = faces.eyes(fiche, reduce.load(path))
        mutations[name] = {
            each: faces.eyes(fiche, reduce.load(folder / each / reduce.FILE)) for each in _painted(folder)
        }
    return faces.module(found, mutations)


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
    try:
        assets = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as error:
        raise Refused(f"{path} is not valid JSON ({error}): "
                      f"write the ids of the meshes of {build.fiche.id} there") from None  # fmt: skip
    return _ids(assets, path, build, identity, reduced)


def _ids(assets: object, path: Path, build: pipeline.Build, identity: str, reduced: str) -> dict:
    """What `path` says of a creature or of a mutation of it, when it has the ids of these meshes."""
    creature = " ".join(filter(None, (build.fiche.id, build.fiche.mutation)))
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
        of = f" of {creature}" if build.fiche.mutation else ""
        raise Refused(f"{path} has no mesh id for {', '.join(missing)}{of}: upload them and write their ids there")
    wrong = [name for name in wanted if not isinstance(meshes[name], str) or not MESH_ID.fullmatch(meshes[name])]
    if wrong:
        raise Refused(f'{path} has a mesh id that is not "rbxassetid://<number>" for {", ".join(wrong)} '
                      f"of {creature}: write the id Roblox gave each one")  # fmt: skip
    return assets


def _no_repeats(
    path: Path, creature: str, assets: dict, reduced: reduce.Reduced, variants: dict[str, luau.Uploaded]
) -> None:
    """Refuses an id that two different meshes of a creature and its mutations share: one of the two
    would be drawn as the other. Roblox gives one id to the same mesh uploaded twice, as the eyes of a
    Golden, which keep their colour."""
    owners: dict[str, list[tuple[str, mesh.Mesh | None]]] = {}
    for name, made, said in (
        (creature, reduced, assets),
        *((f"{creature} {name}", variants[name][1], variants[name][2]) for name in variants),
    ):
        meshes = _by_upload_name(made)
        for mesh_name, mesh_id in said["meshes"].items():
            # A key nobody asks for may say anything.
            if isinstance(mesh_id, str):
                owners.setdefault(mesh_id, []).append((f"{name} {mesh_name}", meshes.get(mesh_name)))
    shared = [
        f"{mesh_id} ({', '.join(name for name, _ in found)})"
        for mesh_id, found in owners.items()
        if not all(_same_mesh(found[0][1], other) for _, other in found[1:])
    ]
    if shared:
        raise Refused(f"{path} has the same id for several meshes: {'; '.join(shared)}")


def _by_upload_name(made: reduce.Reduced) -> dict[str, mesh.Mesh | None]:
    """The meshes of a creature, by the names they are uploaded with."""
    return {
        **made.pieces,
        luau.FAR_SLEEP: made.far_sleep,
        luau.FAR_STAND: made.far_stand,
        asleep.BODY: made.sleep_body,
        asleep.GLOW: made.sleep_glow,
    }


def _same_mesh(one: mesh.Mesh | None, other: mesh.Mesh | None) -> bool:
    if one is None or other is None:
        return False
    fields = ("positions", "colors", "triangles")
    return all(np.array_equal(getattr(one, field), getattr(other, field)) for field in fields)


def _export(build: pipeline.Build, reduced: reduce.Reduced, folder: Path, called: str = "") -> Path:
    """The .glb to upload: every piece where it stands, the two far meshes beside them, and the
    sleeping body with its glow behind them, when there is one. The file is called as its creature,
    or `called`.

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
    called = called or creature
    npz, glb = folder / f"{called}.npz", folder / f"{called}.glb"
    np.savez(npz, **arrays)
    try:
        blender.run(HERE / "bpy_export.py", [str(npz), str(glb)], outputs=[glb])
    finally:
        npz.unlink()
    return glb


def _record(folder: Path, painted: dict, reduced: reduce.Reduced) -> None:
    """Keep in a folder the meshes that were painted and what they are of, for `_kept` to read."""
    folder.mkdir(parents=True, exist_ok=True)
    reduce.save(reduced, folder / reduce.FILE)
    said = {**painted, "style": checks.STYLE, "meshes": reduce.digest(reduced)}
    (folder / checks.IDENTITY_FILE).write_text(json.dumps(said, indent=1) + "\n", encoding="utf-8")


def _paint_mutations(base: pipeline.Build, variants: dict[str, pipeline.Build], out: Path) -> str:
    """Reduce, check and paint the mutations of a creature beside it, in a new version."""
    creature, reduced, wrong = base.fiche.id, {preview.BASE: reduce.reduce(base)}, []
    for name, build in variants.items():
        reduced[name] = reduce.reduce(build)
        wrong += [f"{creature} {name}: {found.rule}: {found.message}" for found in checks.check(build, reduced[name])]
    if wrong:
        raise Refused("\n".join([*wrong, f"{creature}: nothing was made; fix its mutations first"]))
    version = (_versions(out) or [0])[-1] + 1
    folder = out / f"v{version:02d}"
    try:
        preview.mutation_sheet(base, variants, folder, reduced, title=f"{base.fiche.name} · v{version:02d}")
        for name, build in variants.items():
            _record(folder / name, {"identity": checks.identity(build), "version": version}, reduced[name])
    except (*BLENDER_ERRORS, OSError) as error:
        shutil.rmtree(folder, ignore_errors=True)
        raise Refused(f"{creature}: its mutations could not be painted ({error})") from None
    # A plate that raises nothing is no fault of the mesh, and is not what was meant.
    idle = [f"{creature} {name}: the plate {plate} lifts nothing: it misses the skin or is under it"
            for name, build in variants.items() for plate in sculpt.idle_plates(build.fiche)]  # fmt: skip
    return "\n".join([*idle, f"wrote {folder}"])


def _painted(folder: Path) -> list[str]:
    """The names of the folders inside one of mutations."""
    return sorted(path.name for path in folder.iterdir() if path.is_dir()) if folder.is_dir() else []


def _approved_base(base: pipeline.Build, approved: Path) -> None:
    """Refused unless the creature of some mutations is approved as its fiche builds it today."""
    if _stored(approved / checks.IDENTITY_FILE).get("identity") != checks.identity(base):
        raise Refused(f"{base.fiche.id}: the creature has to be approved first, as its fiche builds it today")


def _kept_mutations(variants: dict[str, pipeline.Build], folder: Path, again: str) -> dict[str, reduce.Reduced]:
    """The meshes of every mutation kept in a folder, when they are the ones the fiche builds."""
    painted = _painted(folder)
    if painted != sorted(variants):
        raise Refused(f"{folder} has {', '.join(painted) or 'no mutations'}, "
                      f"and the fiche has {', '.join(sorted(variants))}: {again}")  # fmt: skip
    found = {}
    for name, build in variants.items():
        found[name] = _kept(
            folder / name, checks.identity(build),
            missing=f"{folder / name} has no meshes: {again}",
            changed=f"{build.fiche.id} {name}: the fiche or the generator changed since it was painted: {again}",
            swapped=f"{folder / name / reduce.FILE} is not the one that was painted: {again}",
        )  # fmt: skip
        reduce.match(build, found[name])
        problems = checks.check(build, found[name])
        if problems:
            raise Refused(f"{build.fiche.id} {name}: {problems[0].rule}: {problems[0].message}")
    return found


def _replace_folder(source: Path, folder: Path) -> None:
    """Put a copy of a folder in the place of another: the whole copy, or what was there before.

    It is copied beside it and the two change places, so nothing that fails leaves half of one.
    """
    new, old = folder.with_name(f"{folder.name}.new"), folder.with_name(f"{folder.name}.old")
    try:
        # What a run that was cut short may have left.
        if old.exists() and not folder.exists():
            old.rename(folder)
        for left in (new, old):
            if left.exists():
                shutil.rmtree(left)
        shutil.copytree(source, new)
        if folder.exists():
            folder.rename(old)
        try:
            new.rename(folder)
        except OSError:
            if old.exists():
                old.rename(folder)
            raise
    except OSError as error:
        shutil.rmtree(new, ignore_errors=True)
        raise Refused(f"{source} could not be copied to {folder} ({error}); nothing was approved") from None
    shutil.rmtree(old, ignore_errors=True)


def _approve_mutations(base: pipeline.Build, variants: dict[str, pipeline.Build], out: Path, approved: Path) -> str:
    """Copy the last painted mutations beside their creature, which is approved as it is today."""
    creature = base.fiche.id
    _approved_base(base, approved)
    versions = _versions(out)
    if not versions:
        raise Refused(f"{creature}: its mutations are not painted; run `mutations` first")
    last = out / f"v{versions[-1]:02d}"
    _kept_mutations(variants, last, "run `mutations` again")
    _replace_folder(last, approved / MUTATIONS)
    return f"approved the mutations of {creature} {last.name} in {approved / MUTATIONS}"


def _export_mutations(
    base: pipeline.Build, variants: dict[str, pipeline.Build], approved: Path, upload: Path
) -> str:
    """The .glb of every approved mutation of a creature that is approved as it is today."""
    _approved_base(base, approved)
    kept = _kept_mutations(variants, approved / MUTATIONS, "run `mutations` and have them approved")
    return "\n".join(
        f"wrote {_export(build, kept[name], upload, f'{build.fiche.id}_{name}')}" for name, build in variants.items()
    )


def _uploaded_mutations(
    base: pipeline.Build, assets: dict, approved: Path, workers: int
) -> dict[str, luau.Uploaded]:
    """The approved mutations of a creature whose meshes are uploaded: those under `variants` in its
    assets.json, each with the same keys as the creature. None is built when there are none."""
    creature, path, said = base.fiche.id, approved / ASSETS_FILE, assets.get("variants")
    if not said:
        return {}
    if not isinstance(said, dict):
        raise Refused(f'{path}: its "variants" is not a JSON object with the ids of each mutation of {creature}')
    unknown = [name for name in said if name not in {mutation.name for mutation in base.fiche.mutations}]
    if unknown:
        raise Refused(f"{path} has ids for {', '.join(unknown)}, and the fiche of {creature} has no such mutation")
    variants = _built_mutations(base, workers)
    kept = _kept_mutations(variants, approved / MUTATIONS, "run `mutations`, have them approved and upload them")
    return {
        name: (build, kept[name], _ids(said[name], path, build, checks.identity(build), reduce.digest(kept[name])))
        for name, build in variants.items()
        if name in said
    }


def _wall(root: Path) -> str:
    """Every creature whose mutations are painted, in one picture: `out/mutations.png`."""
    names, rows = [preview.BASE, *fiches.MUTATIONS], {}
    for fiche in sorted((root / "fichas").glob("*.toml")):
        out = root / "out" / fiche.stem / MUTATIONS
        pictures = [out / f"v{version:02d}" / MUTATIONS_FILE for version in _versions(out)]
        last = next((picture for picture in reversed(pictures) if picture.is_file()), None)
        if last is None:
            continue
        # The columns of the sheet are the base and the mutations it was painted with.
        painted = _painted(last.parent)
        columns = [name for name in names if name == preview.BASE or name in painted]
        with Image.open(last) as image:
            cells = sheet.mutation_cells(image, len(columns))
        rows[fiche.stem] = {name: [row[at] for row in cells] for at, name in enumerate(columns)}
    made = root / "out" / MUTATIONS_FILE
    sheet.wall(rows, names).save(made)
    return f"wrote {made}"


def _built_mutations(base: pipeline.Build, workers: int) -> dict[str, pipeline.Build]:
    """Every mutation of a creature, or what to do when there is no memory for that."""
    try:
        return pipeline.variants(base.fiche, base, workers)
    except (MemoryError, BrokenProcessPool):
        # A process that the system stops is nearly always one that asked for memory there was not.
        fewer = "`--workers 1` builds them one by one" if workers > 1 else "close other programs"
        raise Refused(f"{base.fiche.id}: there was not enough memory to build its mutations: {fewer}") from None


def _mutations(command: str, base: pipeline.Build, root: Path, workers: int) -> str:
    """What a command does with the mutations of a creature; what it says is the line to print."""
    creature = base.fiche.id
    if not base.fiche.mutations:
        raise Refused(f"{creature} has no mutations: write them in its fiche, in `[mutation.<Name>]`")
    variants = _built_mutations(base, workers)
    out, approved = root / "out" / creature, root / "approved" / creature
    if command == "approve":
        return _approve_mutations(base, variants, out / MUTATIONS, approved)
    if command == "export":
        return _export_mutations(base, variants, approved, out / "upload")
    return _paint_mutations(base, variants, out / MUTATIONS)


def main(argv: list[str] | None = None, root: Path = ROOT, game: Path = GAME) -> int:
    parser = argparse.ArgumentParser(prog="py -m gen", description="The creature generator.")
    parser.add_argument("command", choices=COMMANDS)
    parser.add_argument("creature", help="the id of a fiche in fichas/, as meadow_common")
    parser.add_argument("--all", action="store_true", help="with check: also every approved creature; "
                        "with mutations: also a picture of all the ones that are painted")  # fmt: skip
    parser.add_argument("--mutations", action="store_true", help="with approve and export: the mutations of the "
                        "creature, and not the creature")  # fmt: skip
    parser.add_argument("--workers", type=int, default=WORKERS, help="how many mutations are built at once, "
                        f"{WORKERS} unless said: each takes memory, and one by one takes the least")  # fmt: skip
    args = parser.parse_args(argv)
    creature = args.creature
    if not re.fullmatch(r"[a-z][a-z0-9_]*", creature):
        print(f"{creature!r} is not the id of a creature: it is the name of a fiche, as meadow_common")
        return 1
    if args.mutations and args.command not in ("approve", "export"):
        print("--mutations goes with `approve` and `export`: the command `mutations` paints them")
        return 1
    if args.workers < 1:
        print(f"--workers is how many mutations are built at once, 1 or more, and not {args.workers}")
        return 1
    if args.command == "faces":
        module = game.parent / "Faces.luau"
        module.write_text(_faces(root), encoding="utf-8", newline="\n")
        format_luau([module])
        print(f"wrote {module}")
        return 0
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
    if args.command == MUTATIONS or args.mutations:
        try:
            print(_mutations(args.command, build, root, args.workers))
            if args.command == MUTATIONS and args.all:
                print(_wall(root))
        except (Refused, *BLENDER_ERRORS, reduce.Mismatch, mesh.EmptyPiece) as error:
            print(error if isinstance(error, Refused) else f"{creature}: {error}")
            return 1
        return 0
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
        assets, variants = {}, {}
        if args.command == "luau":
            assets = _assets(approved / ASSETS_FILE, build, identity, reduce.digest(reduced))
            variants = _uploaded_mutations(build, assets, approved, args.workers)
            _no_repeats(approved / ASSETS_FILE, build.fiche.id, assets, reduced, variants)
    except Refused as refusal:
        print(refusal)
        return 1
    except (*BLENDER_ERRORS, reduce.Mismatch, mesh.EmptyPiece) as error:
        print(f"{creature}: {error}")
        return 1
    problems = checks.check(build, reduced)
    for problem in problems:
        print(f"{creature}: {problem.rule}: {problem.message}")

    if args.command == "check":
        for notice in checks.notices(build):
            print(notice)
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
        module.write_text(luau.data_module(build, reduced, assets, variants), encoding="utf-8", newline="\n")
        # Every creature with uploaded meshes, the ones of the voxel style too (D113).
        with_assets = [p.parent.name for p in sorted((root / "approved").glob(f"*/{ASSETS_FILE}"))]
        index = game / "init.luau"
        index.write_text(luau.index_module(with_assets), encoding="utf-8", newline="\n")
        format_luau([module, index])
        print(f"wrote {module} and {index}")
        painted = _painted(approved / MUTATIONS)
        waiting = [each.name for each in build.fiche.mutations if each.name in painted and each.name not in variants]
        if waiting:
            print(f"{creature}: {', '.join(waiting)} kept and not uploaded: the game paints the creature "
                  f'instead, until their ids are in the "variants" of {approved / ASSETS_FILE}')  # fmt: skip
        return 0

    if args.command == "approve":
        # Only what this version is: an older approval leaves nothing behind.
        if approved.is_dir():
            for path in approved.iterdir():
                # The folder is that of its mutations, which say what they are of.
                if path.name != ASSETS_FILE and path.is_file():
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
    try:
        # The meshes that were painted, for `approve` to keep and `export` to upload.
        _record(folder, {"identity": identity, "version": version, "grey": grey}, reduced)
    except OSError as error:
        # Pictures without their meshes are no version: the one before stays the last. What
        # might be left has no whole identity.json, so `approve` would not take it either.
        shutil.rmtree(folder, ignore_errors=True)
        left = f"; remove {folder} by hand" if folder.exists() else ""
        print(f"{creature}: {folder.name} could not be kept ({error}){left}")
        return 1
    print(f"wrote {made.sheet.parent}")
    return 0
