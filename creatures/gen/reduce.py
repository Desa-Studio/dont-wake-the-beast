"""From the smooth shells of a creature to the low poly meshes it is seen in.

The ceiling of triangles of the fiche is shared out among its pieces by the skin each one shows,
and Blender brings every shell down to its share (bpy_reduce.py) in one run. What comes back has
flat faces: every triangle with three vertices of its own, the normal of its face and one colour.

A creature with a sleeping body is drawn asleep as that body and not as its pieces, so the body
and what glows of it share the same ceiling again, between the two, and go in the same run.
"""

from __future__ import annotations

import hashlib
import json
import tempfile
from dataclasses import dataclass, replace
from pathlib import Path

import numpy as np

from . import blender, mesh, smooth
from .fiche import MAX_TRIS, Fiche
from .pipeline import Build

# The fewest triangles a piece is given, however little skin it shows.
MIN_PIECE_TRIS = 24
# A far mesh gets a fifth of the ceiling of the near pieces, within these two.
FAR_SHARE, MIN_FAR_TRIS, MAX_FAR_TRIS = 5, 200, 1000
# The reduction may leave a few triangles joined to nothing else (trial P4). An island of fewer
# than this many is taken away, unless it is the biggest of its mesh.
MIN_ISLAND_TRIS = 4
# The name the reduced meshes of a creature are kept under, beside its pictures.
FILE = "reduced.npz"

# How fast the tone of a facet changes as it turns round and as it tips up (`toned`).
_TURNS, _TILTS = 3.0, 5.0

SCRIPT = Path(__file__).with_name("bpy_reduce.py")
TIMEOUT = 300.0
FAR_SLEEP, FAR_STAND = "far_sleep", "far_stand"
# The sleeping body and what glows of it, in a run and in a file. Outside the generator they are
# `asleep.BODY` and `asleep.GLOW`.
SLEEP_BODY, SLEEP_GLOW = "sleep_body", "sleep_glow"
_FIELDS = ("positions", "normals", "colors", "triangles")


@dataclass(frozen=True)
class Reduced:
    # By the name of its bone, in the order of the fiche; positions in studs from the pivot.
    pieces: dict[str, mesh.Mesh]
    far_sleep: mesh.Mesh  # the whole creature asleep; positions from the fiche's origin
    far_stand: mesh.Mesh  # the whole creature, standing
    # The creature lying asleep, near: what does not glow and what does. Positions from the
    # fiche's origin, the lowest point of the body on the ground. None without a sleeping body,
    # and the glow also when nothing of it glows.
    sleep_body: mesh.Mesh | None = None
    sleep_glow: mesh.Mesh | None = None


class Mismatch(ValueError):
    """Reduced meshes that are not of the pieces of the build they are put with."""


class Unreadable(ValueError):
    """A file of meshes that is not one `save` wrote: empty, cut short or of something else."""


def match(build: Build, made: Reduced) -> None:
    """Mismatch unless `made` has a mesh for every piece of the build, and for nothing else.

    The sleeping body and its glow count as two more: a build that has one has its mesh.

    Meshes that were kept in a file meet their build again here: the ones of another fiche, or
    of this one before a bone or its sleeping body was added or taken away, are not to be
    painted, measured or uploaded as if they were its own.
    """
    pieces = [piece.name for piece in build.pieces]
    missing = [name for name in pieces if name not in made.pieces]
    spare = [name for name in made.pieces if name not in pieces]
    asleep, kept = _sleeping(build), _asleep(made)
    missing += [name for name in asleep if name not in kept]
    spare += [name for name in kept if name not in asleep]
    if not missing and not spare:
        return
    wrong = []
    if missing:
        wrong.append(f"no mesh for {', '.join(missing)}")
    if spare:
        wrong.append(f"no piece named {', '.join(spare)}")
    raise Mismatch(f"the reduced meshes are not those of this fiche ({'; '.join(wrong)})")


def _of_piece(name: str) -> str:
    """The name a piece goes under in a file: no bone can take that of a far mesh."""
    return f"pieces/{name}"


def _sleeping(build: Build) -> dict[str, smooth.Shell]:
    """The shells of the sleeping body of a build, by the name each has here; none without one."""
    if build.lying is None:
        return {}
    found = {SLEEP_BODY: build.lying.body}
    if build.lying.glow is not None:
        found[SLEEP_GLOW] = build.lying.glow
    return found


def _asleep(made: Reduced) -> dict[str, mesh.Mesh]:
    """The meshes of the sleeping body among the reduced ones, by name; only those there are."""
    found = {SLEEP_BODY: made.sleep_body, SLEEP_GLOW: made.sleep_glow}
    return {name: built for name, built in found.items() if built is not None}


def _shares(areas: dict[str, float], ceiling: int) -> dict[str, int]:
    """A ceiling of triangles shared out among meshes by the skin each one shows.

    One whose share is under MIN_PIECE_TRIS gets that many, and the rest share out what is
    left. Shares are rounded down, so they never add up to more than the ceiling: the lowest
    ceiling a fiche may have is more than the minimum of all the pieces it may have.
    """
    small: set[str] = set()
    while True:
        left = ceiling - MIN_PIECE_TRIS * len(small)
        shared = sum(area for name, area in areas.items() if name not in small)
        under = {
            name
            for name, area in areas.items()
            if name not in small and (shared <= 0.0 or left * area < MIN_PIECE_TRIS * shared)
        }
        if not under:
            break
        small |= under
    return {name: MIN_PIECE_TRIS if name in small else int(left * area / shared) for name, area in areas.items()}


def budgets(build: Build) -> dict[str, int]:
    """The most triangles of every piece: its share of the fiche's ceiling, by `smooth.area`."""
    return _shares({piece.name: smooth.area(piece.shell) for piece in build.pieces}, build.fiche.triangles)


def sleep_budgets(build: Build) -> dict[str, int]:
    """The most triangles of the sleeping body and of its glow, by SLEEP_BODY and SLEEP_GLOW.

    The two share out the ceiling the pieces are held to (`checks.check`): that of the fiche,
    under the cap of every creature. Shared as among the pieces, by `smooth.area` and with the
    same minimum. No glow when nothing of the body glows, and nothing without a sleeping body.
    """
    areas = {name: smooth.area(shell) for name, shell in _sleeping(build).items()}
    return _shares(areas, min(build.fiche.triangles, MAX_TRIS))


def far_budget(fiche: Fiche) -> int:
    """The most triangles of each far mesh of a creature."""
    return min(MAX_FAR_TRIS, max(MIN_FAR_TRIS, fiche.triangles // FAR_SHARE))


def islands(built: mesh.Mesh) -> np.ndarray:
    """For every triangle, the number of its island: the triangles joined to it, corner to corner.

    Two triangles are joined when they have a corner at the same point: a mesh of flat faces has
    no shared vertices to tell by.
    """
    corners = built.positions[built.triangles].reshape(-1, 3)
    points, point_of = np.unique(corners, axis=0, return_inverse=True)
    point_of = point_of.reshape(-1, 3)
    # Every point starts as its own island and takes the lowest number among the points of its
    # triangles, over and over, until none changes.
    island = np.arange(len(points))
    while True:
        lowest = island[point_of].min(axis=1)
        spread = island.copy()
        np.minimum.at(spread, point_of.reshape(-1), np.repeat(lowest, 3))
        spread = spread[spread]
        if np.array_equal(spread, island):
            return island[point_of[:, 0]]
        island = spread


def without_slivers(built: mesh.Mesh) -> mesh.Mesh:
    """A mesh without its islands of fewer than MIN_ISLAND_TRIS triangles; the biggest stays."""
    numbers, of, sizes = np.unique(islands(built), return_inverse=True, return_counts=True)
    if len(numbers) == 1:
        return built
    keep = ((sizes >= MIN_ISLAND_TRIS) | (sizes == sizes.max()))[of.reshape(-1)]
    corners = built.triangles[keep].reshape(-1)
    return mesh.Mesh(
        positions=built.positions[corners],
        normals=built.normals[corners],
        colors=built.colors[corners],
        triangles=np.arange(len(corners), dtype=np.uint32).reshape(-1, 3),
    )


def toned(fiche: Fiche, made: mesh.Mesh) -> mesh.Mesh:
    """A mesh of flat faces with every facet in one of the tones of its material, if it has tones.

    How the facet looks tells which: how much up, and which way round, in the share the material
    says (`shimmer`). So two facets side by side part, as in a beaten metal or a cut stone, with no
    image and not a triangle more.
    """
    materials = {material.main: material for material in fiche.materials if material.tones}
    if not materials:
        return made
    normals = made.normals[made.triangles[:, 0]].astype(np.float64)
    colors = made.colors.copy()
    around = np.arctan2(normals[:, 0], normals[:, 2])
    wave = 0.5 + 0.5 * np.sin(_TURNS * around + _TILTS * normals[:, 1])
    for main, material in materials.items():
        own = (made.colors[made.triangles[:, 0]] == np.asarray(main, dtype=np.uint8)).all(axis=1)
        share = (1.0 - material.shimmer) * (normals[:, 1] + 1.0) / 2.0 + material.shimmer * wave
        tone = np.minimum((share * len(material.tones)).astype(int), len(material.tones) - 1)
        colors[made.triangles[own]] = np.asarray(material.tones, dtype=np.uint8)[tone[own]][:, None, :]
    return replace(made, colors=colors)


def _flat(arrays, name: str) -> mesh.Mesh:
    """A mesh as bpy_reduce.py writes it: rows per corner, three for every triangle."""
    positions = arrays[f"{name}/positions"].astype(np.float32)
    return mesh.Mesh(
        positions=positions,
        normals=arrays[f"{name}/normals"].astype(np.float32),
        colors=arrays[f"{name}/colors"].astype(np.uint8),
        triangles=np.arange(len(positions), dtype=np.uint32).reshape(-1, 3),
    )


def reduce(build: Build) -> Reduced:
    """Every piece of a build, its two far meshes and its sleeping body, each down to its budget.

    One run of Blender does them all. BlenderNotFound when there is no Blender, BlenderFailed
    when the run fails or leaves a mesh out: it gives every mesh or none.

    The sleeping body comes back with its lowest point on the ground: the reduction may leave it
    a little over or under y = 0, where its shell was cut flat. Its glow is moved as far.
    """
    shells = {_of_piece(piece.name): piece.shell for piece in build.pieces}
    shells[FAR_SLEEP], shells[FAR_STAND] = build.far_sleep, build.far_stand
    shells.update(_sleeping(build))
    ceilings = {_of_piece(name): share for name, share in budgets(build).items()}
    ceilings[FAR_SLEEP] = ceilings[FAR_STAND] = far_budget(build.fiche)
    ceilings.update(sleep_budgets(build))
    given = {}
    for name, shell in shells.items():
        given[f"{name}/positions"] = shell.positions
        given[f"{name}/triangles"] = shell.triangles
        given[f"{name}/colors"] = shell.colors
    with tempfile.TemporaryDirectory() as tmp:
        smooth_file, job, low_file = (Path(tmp) / name for name in ("shells.npz", "ceilings.json", "low.npz"))
        np.savez(smooth_file, **given)
        job.write_text(json.dumps(ceilings), encoding="utf-8")
        blender.run(SCRIPT, [str(smooth_file), str(job), str(low_file)], timeout=TIMEOUT, outputs=[low_file])
        with np.load(low_file) as arrays:
            missing = [name for name in shells if f"{name}/positions" not in arrays.files]
            if missing:
                raise blender.BlenderFailed(f"{SCRIPT.name} left out {', '.join(missing)}")
            made = {name: toned(build.fiche, without_slivers(_flat(arrays, name))) for name in shells}
    if SLEEP_BODY in made:
        off = np.asarray([0.0, made[SLEEP_BODY].positions[:, 1].min(), 0.0], dtype=np.float32)
        for name in _sleeping(build):
            made[name] = replace(made[name], positions=made[name].positions - off)
    return Reduced(
        pieces={piece.name: made[_of_piece(piece.name)] for piece in build.pieces},
        far_sleep=made[FAR_SLEEP],
        far_stand=made[FAR_STAND],
        sleep_body=made.get(SLEEP_BODY),
        sleep_glow=made.get(SLEEP_GLOW),
    )


def _named(made: Reduced) -> dict[str, mesh.Mesh]:
    """Every mesh of a creature under the name it has in a file."""
    found = {_of_piece(name): built for name, built in made.pieces.items()}
    found[FAR_SLEEP], found[FAR_STAND] = made.far_sleep, made.far_stand
    found.update(_asleep(made))
    return found


def save(made: Reduced, path: Path) -> None:
    """Write the meshes to `path` as they are: `load` gives them back the same."""
    arrays = {"names": np.asarray(list(made.pieces), dtype=np.str_)}
    for name, built in _named(made).items():
        for field in _FIELDS:
            arrays[f"{name}/{field}"] = getattr(built, field)
    with open(path, "wb") as handle:
        np.savez_compressed(handle, **arrays)


def load(path: Path) -> Reduced:
    """The meshes `save` wrote to `path`. OSError when it cannot be opened, Unreadable when it
    is not such a file; either way it is closed by the time this returns or raises.
    """
    # Opened here and handed over: numpy does not close a file it opened itself when what it
    # finds in it is not a whole .npz.
    with open(path, "rb") as handle:
        try:
            with np.load(handle) as arrays:
                pieces = [str(name) for name in arrays["names"]]
                names = [_of_piece(name) for name in pieces] + [FAR_SLEEP, FAR_STAND]
                # A file written before there was a sleeping body, or of a creature without one,
                # has neither of the two.
                names += [name for name in (SLEEP_BODY, SLEEP_GLOW) if f"{name}/{_FIELDS[0]}" in arrays.files]
                made = {name: mesh.Mesh(**{field: arrays[f"{name}/{field}"] for field in _FIELDS}) for name in names}
        except OSError:
            raise
        except Exception as error:
            # numpy, zipfile and zlib each say it their own way, and not with a few errors that
            # can be named: EOFError, BadZipFile, zlib.error, KeyError, ValueError, TokenError...
            raise Unreadable(" ".join(f"{type(error).__name__}: {error}".split())) from error
    return Reduced(
        pieces={name: made[_of_piece(name)] for name in pieces},
        far_sleep=made[FAR_SLEEP],
        far_stand=made[FAR_STAND],
        sleep_body=made.get(SLEEP_BODY),
        sleep_glow=made.get(SLEEP_GLOW),
    )


def digest(made: Reduced) -> str:
    """A fingerprint of the meshes themselves: what «the same meshes» means (decision D117).

    Of their arrays, not of the bytes of the file they are kept in: every piece by its name, in
    the order of the names, then the two far meshes, and then the sleeping body and its glow,
    those there are; of each one, where its corners are, their colours and its triangles. The
    normals are not in it: they follow from the corners. Without a sleeping body it is the
    digest the creature had before there was such a thing.
    """
    found = hashlib.sha256()
    meshes = [(_of_piece(name), made.pieces[name]) for name in sorted(made.pieces)]
    meshes += [(FAR_SLEEP, made.far_sleep), (FAR_STAND, made.far_stand)]
    meshes += _asleep(made).items()
    for name, built in meshes:
        for field, kind in (("positions", "<f4"), ("colors", "u1"), ("triangles", "<u4")):
            rows = np.ascontiguousarray(getattr(built, field), dtype=kind)
            found.update(repr((name, field, rows.shape)).encode())
            found.update(rows.tobytes())
    return found.hexdigest()
