"""The pictures a creature is judged by: the sheet, the full turn, a GIF per clip, a portrait and its sizes.

A creature with a sleeping body is painted asleep as that body: in a row of the sheet of its own, in
the turn, and in Sleep and Stir, which are its breath.

Blender paints every frame in one run (bpy_preview.py), from the reduced meshes of the creature;
this module says which frames, and puts them together.
"""

from __future__ import annotations

import json
import math
import shutil
from dataclasses import dataclass
from pathlib import Path

import numpy as np
from PIL import Image

from . import asleep, blender, clips, mesh, sheet
from .fiche import is_eyes
from .pipeline import Build
from .reduce import Reduced

HERE = Path(__file__).resolve().parent
TURN_STEPS = 24
FIGURE_HEIGHT = 5.0  # a character, in studs
FIGURE_HALF_WIDTH = 1.95
FIGURE_HALF_DEPTH = 0.6
# yaw and pitch of the camera in degrees: yaw 0 looks at the face, 90 at the creature's right side.
# The four side views look a little from above: dead level, every face in sight is turned the
# same way and the creature comes out as a flat cut-out.
VIEW_ANGLES = {
    "front": (0.0, 10.0), "three_quarter": (35.0, 20.0), "left": (270.0, 10.0),
    "back": (180.0, 10.0), "right": (90.0, 10.0), "top": (0.0, 89.0),
}  # fmt: skip
# The views that show a character beside the creature, for scale. The rest frame the creature
# closely, so that its shape fills the picture.
FIGURE_VIEWS = ("front", "left")
# The views of the creature asleep. The one from the side looks at the side its legs are on, which
# is the other one from the side it lies on.
ASLEEP_ANGLES = {"asleep_three_quarter": (35.0, 20.0), "asleep_top": (0.0, 89.0)}
ASLEEP_SIDE_ANGLES = {"left": (90.0, 10.0), "right": (270.0, 10.0)}
CLIP_ANGLE = (35.0, 18.0)
# Awake.gif opens with the sleeping body, still, for so many keys: then its pieces take its place
# in one frame, as in the game.
SWAP_KEYS = 8
PORTRAIT_ANGLE = (30.0, 8.0)
PORTRAIT_SIZE = 512
# How many times the normal size each size is drawn, from left to right: the ones of the game are in
# src/shared/Config/CreatureView.luau (decision D98).
SIZES = {"Small": 0.8, "Normal": 1.0, "Large": 1.25}
# Almost level, so that what is taller in the picture is taller.
SIZES_ANGLE = (35.0, 10.0)
SIZES_GAP = 0.6
FRAMES = "_frames"
# The base among the mutations of a creature, in the names of their meshes and frames.
BASE = "Base"
# Every mutation is seen from here, standing and asleep.
MUTATION_ANGLE = (35.0, 20.0)


@dataclass(frozen=True)
class Preview:
    sheet: Path
    turn: Path
    clips: dict[str, Path]
    portrait: Path | None
    sizes: Path | None = None


def _right(yaw: float) -> np.ndarray:
    """The direction that points to the right of the picture, for a camera at `yaw`."""
    angle = math.radians(yaw)
    return np.array([-math.cos(angle), 0.0, -math.sin(angle)])


def _piece_matrices(build: Build, bones: dict[str, np.ndarray]) -> dict[str, list[float]]:
    found = {}
    for piece in build.pieces:
        at_pivot = np.eye(4)
        at_pivot[:3, 3] = piece.pivot
        found[piece.name] = (bones[piece.name] @ at_pivot).reshape(-1).tolist()
    return found


def _box(build: Build) -> tuple[np.ndarray, np.ndarray]:
    """The middle and the half sizes, in studs, of the standing creature."""
    grid = build.grid
    where = np.argwhere(grid.occ)
    low = (where.min(axis=0) - np.asarray(grid.origin)) * grid.studs_per_brick
    high = (where.max(axis=0) + 1 - np.asarray(grid.origin)) * grid.studs_per_brick
    return (low + high) / 2.0, (high - low) / 2.0


def _around(half: np.ndarray) -> float:
    """Half the side of a picture that holds a box of these half sizes from wherever it is seen."""
    return max(float(np.hypot(half[0], half[2])), float(half[1])) + 0.6


def _sleeping(reduced: Reduced) -> dict[str, mesh.Mesh]:
    """The sleeping body and its glow by the names they are painted under; only those there are."""
    found = {asleep.BODY: reduced.sleep_body, asleep.GLOW: reduced.sleep_glow}
    return {name: built for name, built in found.items() if built is not None}


def _corners(positions: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """The low and high corners of the box of some points."""
    return positions.min(axis=0).astype(np.float64), positions.max(axis=0).astype(np.float64)


def _grown(breath: clips.Breath, seconds: float, about: np.ndarray) -> np.ndarray:
    """The matrix of a sleeping body at `seconds` into a breath: resized about a point of the ground."""
    share = clips.swell(breath, seconds)
    wider, taller = 1.0 + breath.wider * share, 1.0 + breath.taller * share
    matrix = np.diag([wider, taller, wider, 1.0])
    matrix[:3, 3] = about - matrix[:3, :3] @ about
    return matrix


def _face(build: Build, reduced: Reduced) -> tuple[np.ndarray, np.ndarray]:
    """The low and high corners, in studs, of what a portrait shows of the standing creature.

    Its head, and with it every piece that glows on the head: one whose bone hangs from it,
    directly or through other bones. The feature that glows is what tells the creature apart.
    """
    parents = {bone.name: bone.parent for bone in build.fiche.bones}

    def on_head(name: str | None) -> bool:
        while name is not None and name != "Head":
            name = parents[name]
        return name is not None

    head = next((piece for piece in build.pieces if piece.name == "Head"), build.pieces[0])
    shown = [head] + [piece for piece in build.pieces if piece.glow and piece is not head and on_head(piece.name)]
    lows = [np.asarray(piece.pivot) + reduced.pieces[piece.name].positions.min(axis=0) for piece in shown]
    highs = [np.asarray(piece.pivot) + reduced.pieces[piece.name].positions.max(axis=0) for piece in shown]
    return np.min(lows, axis=0), np.max(highs, axis=0)


def _shot(
    out: Path, angle: tuple[float, float], pose, hidden, target, reach, pixels: int, figure=None, bubble=None, ground=0.0,
    copies=(),
) -> dict:
    """One picture, as bpy_preview.py reads it."""
    return {
        "out": str(out), "size": pixels, "yaw": angle[0], "pitch": angle[1],
        "target": [float(v) for v in target], "half": float(reach), "pose": pose,
        "hidden": list(hidden), "bubble": bubble, "figure": figure is not None,
        "figure_at": [float(v) for v in figure] if figure is not None else [0.0, 0.0, 0.0],
        # The radius of the round ground under the creature; 0 is none.
        "ground": float(ground),
        # Where else the pieces are painted, all together: a matrix for each copy, over the pose.
        "copies": [np.asarray(matrix).reshape(-1).tolist() for matrix in copies],
    }  # fmt: skip


def _placed(positions: np.ndarray, matrix) -> np.ndarray:
    """Some points where a matrix, given as its 16 numbers, takes them."""
    moved = np.asarray(matrix).reshape(4, 4)
    return positions @ moved[:3, :3].T + moved[:3, 3]


def _sizes_shot(out: Path, reduced: Reduced, standing: dict[str, list[float]], hidden, pixels: int) -> dict:
    """The creature in its three sizes, in a row on one ground, with a character first for scale."""
    right = _right(SIZES_ANGLE[0])
    points = np.concatenate([_placed(built.positions, standing[name]) for name, built in reduced.pieces.items()])
    figure = np.array(
        [[x, y, z] for x in (-FIGURE_HALF_WIDTH, FIGURE_HALF_WIDTH) for y in (0.0, FIGURE_HEIGHT)
         for z in (-FIGURE_HALF_DEPTH, FIGURE_HALF_DEPTH)]
    )  # fmt: skip
    # Each one is resized about the ground, as the game does it, and moved past the one before.
    row = {"Figure": figure, **{name: points * scale for name, scale in SIZES.items()}}
    at, edge = {}, 0.0
    for name, thing in row.items():
        along = thing @ right
        at[name] = edge - along.min()
        edge += along.max() - along.min() + SIZES_GAP
    # The normal one is the creature of the pose, where it stands in every view.
    at = {name: right * (along - at["Normal"]) for name, along in at.items()}
    copies = []
    for name in ("Small", "Large"):
        matrix = np.diag([SIZES[name]] * 3 + [1.0])
        matrix[:3, 3] = at[name]
        copies.append(matrix)
    target, half = _in_sight(np.concatenate([thing + at[name] for name, thing in row.items()]), SIZES_ANGLE)
    return _shot(out, SIZES_ANGLE, standing, hidden, target, half * 1.1, pixels,
                 figure=at["Figure"], ground=half * 1.08, copies=copies)  # fmt: skip


def job(build: Build, reduced: Reduced, frames: Path, grey: bool, size: int) -> dict:
    """What Blender has to paint: every shot with its camera, its pose and its file."""
    fiche = build.fiche
    middle, half = _box(build)
    pieces = [piece.name for piece in build.pieces]
    # The sleeping body and its glow are two more pieces, and no shot shows both them and the rest.
    # Every shot says where each one is, the ones it hides too: bpy_preview.py places them all.
    sleeping = _sleeping(reduced)

    def awake(bones: dict[str, np.ndarray]) -> dict[str, list[float]]:
        return _piece_matrices(build, bones) | {name: np.eye(4).reshape(-1).tolist() for name in sleeping}

    standing = awake(clips.pose_at(fiche, build.clips["Idle"], 0.0))

    def lying(matrix: np.ndarray) -> dict[str, list[float]]:
        return standing | {name: matrix.reshape(-1).tolist() for name in sleeping}

    shots = []

    def shot(name, angle, pose, hidden, target, reach, figure=None, bubble=None, pixels=size, ground=0.0):
        out = frames / f"{name}.png"
        shots.append(_shot(out, angle, pose, hidden, target, reach, pixels, figure, bubble, ground))

    # The six views: standing, awake. Two of them with a character beside it for scale.
    tall = max(2.0 * half[1], FIGURE_HEIGHT)
    around = _around(half)
    close = max(half[0], half[1], half[2]) + 0.5
    for name in sheet.VIEWS:
        angle = VIEW_ANGLES[name]
        if name not in FIGURE_VIEWS:
            shot(f"view_{name}", angle, standing, sleeping, middle, around if name == "three_quarter" else close)
            continue
        right = _right(angle[0])
        along = abs(right[0]) * half[0] + abs(right[2]) * half[2]
        figure = np.array([middle[0], 0.0, middle[2]]) + right * (along + 0.6 + FIGURE_HALF_WIDTH)
        target = np.array([middle[0], tall / 2.0, middle[2]]) + right * 1.9
        reach = max(half[0], half[2], tall / 2.0) + 2.8
        shot(f"view_{name}", angle, standing, sleeping, target, reach, figure=figure)

    # Asleep, and what the full turn shows, which is how it is met in the game.
    if sleeping:
        # As one body: three views more, framed by its own box, with the ground it lies on.
        lies_low, lies_high = _corners(np.concatenate([built.positions for built in sleeping.values()]))
        lies, lies_around = (lies_low + lies_high) / 2.0, _around((lies_high - lies_low) / 2.0)
        # The ground passes the box, and ends inside the picture.
        lies_ground = lies_around - 0.2
        still = lying(np.eye(4))
        angles = {**ASLEEP_ANGLES, "asleep_side": ASLEEP_SIDE_ANGLES[fiche.asleep.side]}
        for name in sheet.ASLEEP_VIEWS:
            shot(f"view_{name}", angles[name], still, pieces, lies, lies_around, ground=lies_ground)
        turned, turn_ground = (still, pieces, lies, lies_around), lies_ground
    else:
        sleep = build.clips["Sleep"]
        turned = (awake(clips.pose_at(fiche, sleep, 0.0)), sleep.hidden, middle, around)
        turn_ground = 0.8 * around
    for step in range(TURN_STEPS):
        shot(f"turn_{step:02d}", (360.0 * step / TURN_STEPS, 15.0), *turned, ground=turn_ground)

    def blown(at: np.ndarray, radius: float) -> list[float] | None:
        """The snore bubble at a snout, or none while it has no size."""
        return [float(at[0]), float(at[1] + 0.6 * radius), float(at[2]), radius] if radius > 0 else None

    if not grey:
        # A breath: the body grows about the middle of its box, on the ground, and its glow with it.
        for name, breath in build.breaths.items():
            about = np.mean(_corners(reduced.sleep_body.positions), axis=0) * (1.0, 0.0, 1.0)
            for key in range(round(breath.seconds * clips.FPS)):
                seconds = key / clips.FPS
                grown = _grown(breath, seconds, about)
                bubble = None
                if build.lying.snout is not None:
                    bubble = blown(grown @ np.append(build.lying.snout, 1.0), clips.snore(breath, seconds))
                shot(f"clip_{name}_{key:03d}", CLIP_ANGLE, lying(grown), pieces, lies, lies_around,
                     bubble=bubble, ground=lies_ground)  # fmt: skip

        snout = fiche.points.get("snout")
        for name, clip in build.clips.items():
            target, reach, ground, first = middle, around, 0.8 * around, 0
            if sleeping and name == "Awake":
                # The change of one for the other, from one place that frames both.
                low, high = np.minimum(lies_low, middle - half), np.maximum(lies_high, middle + half)
                target, reach, first = (low + high) / 2.0, _around((high - low) / 2.0), SWAP_KEYS
                ground = reach - 0.2
                for key in range(SWAP_KEYS):
                    shot(f"clip_{name}_{key:03d}", CLIP_ANGLE, still, pieces, target, reach, ground=ground)
            keys = round(clip.seconds * clips.FPS) + (0 if clip.loop else 1)
            for key in range(keys):
                bones = clips.pose_at(fiche, clip, key / clips.FPS)
                bubble = None
                if clip.bubble is not None and snout is not None:
                    bubble = blown(bones[snout[0]] @ np.append(np.asarray(snout[1]), 1.0), float(clip.bubble[key]))
                shot(f"clip_{name}_{first + key:03d}", CLIP_ANGLE, awake(bones), (*clip.hidden, *sleeping),
                     target, reach, bubble=bubble, ground=ground)  # fmt: skip
        low, high = _face(build, reduced)
        shot("portrait", PORTRAIT_ANGLE, standing, sleeping, (low + high) / 2.0, float((high - low).max()) * 0.75,
             pixels=PORTRAIT_SIZE)  # fmt: skip
        # Twice as wide as a view: there are four in it.
        shots.append(_sizes_shot(frames / "sizes.png", reduced, standing, sleeping, 2 * size))

    return {
        "npz": str(frames / "pieces.npz"),
        "grey": grey,
        "glow": [piece.name for piece in build.pieces if piece.glow] + [asleep.GLOW] * (asleep.GLOW in sleeping),
        "figure_height": FIGURE_HEIGHT,
        "shots": shots,
    }


def pack(reduced: Reduced) -> dict[str, np.ndarray]:
    """The near meshes as bpy_preview.py reads them: their points, triangles and colours.

    The pieces, and with them the sleeping body and its glow.
    """
    meshes = reduced.pieces | _sleeping(reduced)
    arrays: dict[str, np.ndarray] = {"names": np.asarray(list(meshes))}
    for name, built in meshes.items():
        arrays[f"{name}/positions"] = built.positions
        arrays[f"{name}/colors"] = built.colors
        arrays[f"{name}/triangles"] = built.triangles
    return arrays


def _thousands(count: int) -> str:
    """A count as the user reads it: 2940 is 2.940."""
    return f"{count:,}".replace(",", ".")


def header(build: Build, reduced: Reduced) -> list[str]:
    """The lines under the title of a sheet: how big the creature is, and what it is made of.

    With a sleeping body, also what its posture copies, how much ground it takes and its triangles.
    """
    fiche = build.fiche
    near = sum(mesh.triangle_count(built) for built in reduced.pieces.values())
    far = max(mesh.triangle_count(whole) for whole in (reduced.far_sleep, reduced.far_stand))
    lines = [
        f"{fiche.size[0]:g} × {fiche.size[1]:g} × {fiche.size[2]:g} studs (ancho × alto × largo)"
        " · la figura es un personaje, para la escala",
        f"{_thousands(near)} de {_thousands(fiche.triangles)} triángulos de cerca · {_thousands(far)} de lejos"
        f" · {len(reduced.pieces)} piezas · {len(build.grid.palette)} colores",
    ]
    if build.lying is not None:
        wide, long = build.lying.footprint
        lying = sum(mesh.triangle_count(built) for built in _sleeping(reduced).values())
        lines.append(
            f"Dormida: {fiche.asleep.copies} · huella {wide:.1f} × {long:.1f} studs · {_thousands(lying)} triángulos"
        )
    return lines


def render(
    build: Build, reduced: Reduced, outdir: Path, grey: bool = False, size: int = 768, title: str | None = None
) -> Preview:
    """Paint and put together the pictures of a creature in `outdir`, from its reduced meshes.

    In grey only the silhouette is judged: a sheet and a turn, without colours, clips, portrait
    or sizes. A render that fails leaves nothing behind.
    """
    outdir = outdir.resolve()
    new_folder = not outdir.exists()
    outdir.mkdir(parents=True, exist_ok=True)
    frames = outdir / FRAMES
    made: list[Path] = []
    done = False
    try:
        frames.mkdir(exist_ok=True)
        todo = job(build, reduced, frames, grey, size)
        np.savez(todo["npz"], **pack(reduced))
        job_file = frames / "job.json"
        job_file.write_text(json.dumps(todo), encoding="utf-8")
        outputs = [Path(shot["out"]) for shot in todo["shots"]]
        blender.run(HERE / "bpy_preview.py", [str(job_file)], timeout=3600.0, outputs=outputs)

        def frame(name: str) -> Image.Image:
            with Image.open(frames / f"{name}.png") as image:
                return sheet.on_background(image)

        heading = (title or build.fiche.name) + (" · silueta" if grey else "")
        sheet_path = outdir / "sheet.png"
        made.append(sheet_path)
        painted = [path.stem for path in outputs]
        views = {name.removeprefix("view_"): frame(name) for name in painted if name.startswith("view_")}
        sheet.compose(views, heading, header(build, reduced)).save(sheet_path)
        turn_path = outdir / "turn.gif"
        made.append(turn_path)
        sheet.gif([frame(f"turn_{step:02d}") for step in range(TURN_STEPS)], turn_path, fps=8)

        clip_paths: dict[str, Path] = {}
        portrait = sizes = None
        if not grey:
            for name in (*build.breaths, *build.clips):
                keys = [key for key in painted if key.startswith(f"clip_{name}_")]
                clip_paths[name] = outdir / f"{name}.gif"
                made.append(clip_paths[name])
                sheet.gif([frame(key) for key in keys], clip_paths[name], fps=clips.FPS)
            portrait = outdir / "portrait.png"
            made.append(portrait)
            frame("portrait").save(portrait)
            sizes = outdir / "sizes.png"
            made.append(sizes)
            with Image.open(frames / "sizes.png") as image:
                # A row is wide and low: the empty part over and under it goes.
                _, top, _, bottom = image.getbbox() or (0, 0, *image.size)
                box = (0, max(0, top - sheet.GAP), image.width, min(image.height, bottom + sheet.GAP))
                sheet.on_background(image.crop(box)).save(sizes)
        done = True
        return Preview(sheet_path, turn_path, clip_paths, portrait, sizes)
    finally:
        shutil.rmtree(frames, ignore_errors=True)
        if not done:
            for path in made:
                path.unlink(missing_ok=True)
            if new_folder:
                shutil.rmtree(outdir, ignore_errors=True)


def _in_sight(points: np.ndarray, angle: tuple[float, float]) -> tuple[np.ndarray, float]:
    """The point a camera at `angle` looks at, and half the side of its picture, to hold `points`."""
    right = _right(angle[0])
    yaw, pitch = math.radians(angle[0]), math.radians(angle[1])
    away = np.array([math.sin(yaw) * math.cos(pitch), math.sin(pitch), -math.cos(yaw) * math.cos(pitch)])
    seen = points @ np.stack([right, np.cross(away, right), away], axis=1)
    if np.cross(away, right)[1] < 0:
        raise ValueError("the camera is upside down")
    low, high = seen.min(axis=0), seen.max(axis=0)
    middle = (low + high) / 2.0
    target = middle @ np.stack([right, np.cross(away, right), away])
    return target, float((high - low)[:2].max()) / 2.0 * 1.06


def mutation_job(builds: dict[str, Build], reduced: dict[str, Reduced], frames: Path, size: int) -> dict:
    """What Blender has to paint of a creature and its mutations, by name, the base among them.

    Every one standing and asleep, each time from one place that holds them all: what changes from
    a picture to the next is the mutation.
    """
    standing, lying, glow = {}, {}, []
    corners: dict[str, list[np.ndarray]] = {"stand": [], "asleep": []}
    for name, build in builds.items():
        made = reduced[name]
        bones = clips.pose_at(build.fiche, build.clips["Idle"], 0.0)
        for piece, matrix in _piece_matrices(build, bones).items():
            standing[f"{name}/{piece}"] = matrix
            corners["stand"].append(_placed(made.pieces[piece].positions, matrix))
        for body, built in _sleeping(made).items():
            lying[f"{name}/{body}"] = np.eye(4).reshape(-1).tolist()
            corners["asleep"].append(built.positions.astype(np.float64))
        # As the game draws it: a piece at level 0 does not glow there.
        lit = [bone.name for bone in build.fiche.bones if bone.glow and build.fiche.glow_level.get(bone.name, 1.0) > 0]
        glow += [f"{name}/{bone}" for bone in lit]
        if any(not is_eyes(bone) for bone in lit) and f"{name}/{asleep.GLOW}" in lying:
            glow.append(f"{name}/{asleep.GLOW}")
    pose, shots = standing | lying, []
    for how, shown in (("stand", standing), ("asleep", lying)):
        target, half = _in_sight(np.concatenate(corners[how]), MUTATION_ANGLE)
        for name in builds:
            hidden = [each for each in pose if each not in shown or not each.startswith(f"{name}/")]
            shots.append(_shot(frames / f"{how}_{name}.png", MUTATION_ANGLE, pose, hidden, target, half, size))
    return {"npz": str(frames / "pieces.npz"), "grey": False, "glow": glow, "figure_height": FIGURE_HEIGHT, "shots": shots}


def mutation_sheet(
    base: Build, variants: dict[str, Build], outdir: Path, reduced: dict[str, Reduced], size: int = 720, title: str | None = None
) -> Path:
    """Paint `mutations.png` in `outdir`: a creature beside its mutations, standing and asleep.

    `reduced` has the meshes of each, by its name, and those of the base under BASE. The last row
    shows them as big as they are at 20 studs on a screen 1.080 pixels tall, on the grass of Meadow.
    """
    outdir = outdir.resolve()
    outdir.mkdir(parents=True, exist_ok=True)
    frames, made = outdir / FRAMES, outdir / "mutations.png"
    builds = {BASE: base, **variants}
    try:
        frames.mkdir(exist_ok=True)
        todo = mutation_job(builds, reduced, frames, size)
        arrays: dict[str, np.ndarray] = {}
        for name in builds:
            packed = pack(reduced[name])
            arrays |= {f"{name}/{key}": rows for key, rows in packed.items() if key != "names"}
            arrays["names"] = np.asarray([*arrays.get("names", ()), *(f"{name}/{each}" for each in packed["names"])])
        np.savez(todo["npz"], **arrays)
        job_file = frames / "job.json"
        job_file.write_text(json.dumps(todo), encoding="utf-8")
        outputs = [Path(shot["out"]) for shot in todo["shots"]]
        blender.run(HERE / "bpy_preview.py", [str(job_file)], timeout=3600.0, outputs=outputs)
        rows = {}
        for shot in todo["shots"]:
            how, name = Path(shot["out"]).stem.split("_")
            with Image.open(shot["out"]) as image:
                rows.setdefault(how, []).append((image.convert("RGBA"), 2.0 * shot["half"]))
        lines = [
            f"{name}: {_thousands(sum(mesh.triangle_count(m) for m in reduced[name].pieces.values()))} triángulos de pie y "
            f"{_thousands(sum(mesh.triangle_count(m) for m in _sleeping(reduced[name]).values()))} dormida, "
            f"de {_thousands(base.fiche.triangles)}"
            for name in builds
        ]
        heading = f"{title or base.fiche.name} · mutaciones"
        sheet.mutations(rows["stand"], rows["asleep"], list(builds), heading, lines).save(made)
        return made
    finally:
        shutil.rmtree(frames, ignore_errors=True)
