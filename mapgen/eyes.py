"""The eyes of the giants that wake up (spec 007, G1), taken from the cubes of their heads.

    py -m mapgen.eyes        writes src/shared/Config/GiantEyes.luau

Each eye is a patch of the head seen from its front: how far back each cube of it lies, and which ones
have the shut eye painted. The game lays a cube on each, so that an eye follows the curve of the head
and its lid is the head itself. Run it again when the mesh of a giant changes, or to move an eye.
"""

from __future__ import annotations

import math
import re
from collections import Counter

import numpy as np

from .pieces import SETS
from .sheet import ROOT

EAST, WEST, SOUTH, NORTH = (1, 0), (-1, 0), (0, 1), (0, -1)
# Its piece, the colour of its shut eye and its eyes: which way the patch looks, its middle across and up
# in the world, half its width and height, and how far to a side its iris rests: the Salamander looks where
# its snout goes, between its two patches. Across is Z for those that look along X, and X for the rest.
GIANTS = {
    "Tortoise": ("Tortoise", "#2d2422", [(NORTH, -26.5, 31, 4.6, 4.6), (NORTH, -13.5, 31, 4.6, 4.6)]),
    "Bull": ("Bull", "#2d2422", [(EAST, -289.5, 20.5, 5.1, 4.6), (EAST, -274.5, 20.5, 5.1, 4.6)]),
    "Crocodile": ("CrocodileHead", "#2d2422", [(WEST, -635, 34, 6.1, 5.1)]),
    "Dragon": ("DragonHead", "#2a1c1a", [(EAST, -1205.5, 17.5, 4.1, 3.6), (EAST, -1190.5, 17.5, 4.1, 3.6)]),
    "PolarBear": ("PolarBear", "#2a2733", [(EAST, -1463.5, 22.5, 4.6, 5.1), (EAST, -1446.5, 22.5, 4.6, 5.1)]),
    "Salamander": ("Salamander", "#17131c", [(WEST, -1858, 19, 4.4, 3.9, 1.4), (SOUTH, 122.5, 19, 4.6, 3.9, -1.4)]),
}
# How far behind the middle of the eye, and before it, a cube is still of the face; and how much of the
# head round the eye the patch takes, for its rim and for what is left in sight of the shut one.
BACK, AHEAD, ROUND = 9, 4, 2.5
# A letter for each depth, and for each depth where the shut eye is painted.
DIGITS, MARKED = "0123456789abcdef", "ghijklmnopqrstuv"
HEADER = """--!strict
-- GiantEyes: the patches of the heads of the giants where their eyes open (spec 007, G1), made by
-- `py -m mapgen.eyes` from the cubes of their meshes: do not edit. A row goes across, the top one first;
-- each letter is how far behind `Near` the head is there, in cubes of a stud: 0 to f, or g to v where the
-- mesh has the shut eye painted; a dot is no face. Across is Z for the eyes that look along X.
export type Eye = {
	read Front: Vector3,
	-- The first cube of the first row, across and up, and the plane that `Rows` counts from.
	read Across: number,
	read Up: number,
	read Near: number,
	read Middle: Vector2,
	read Half: Vector2,
	-- How far to a side its iris rests.
	read Gaze: number,
	-- The colour of the head round it.
	read Skin: Color3,
	read Rows: { string },
}

local EYES: { [string]: { Eye } } = {
"""


def placed(name: str) -> tuple[np.ndarray, np.ndarray]:
    """The middles of the cubes of the piece `name` where the map has it, and their colours."""
    piece = next(piece for pieces in SETS.values() for piece in pieces if piece.name == name)
    grid = piece.build()
    middles = grid.low + (np.argwhere(grid.full) + 0.5) * grid.cell
    listed = "".join(p.read_text("utf-8") for p in (ROOT / "src/shared/Config/Landmarks").glob("*.luau"))
    found = re.search(rf'Piece = "{name}", At = Vector3\.new\(([-\d., ]+)\), Turn = (\d)', listed)
    at, turn = np.array([float(n) for n in found[1].split(",")]), int(found[2]) * math.pi / 2
    cos, sin = math.cos(turn), math.sin(turn)
    world = middles @ np.array([[cos, 0, sin], [0, 1, 0], [-sin, 0, cos]]).T + at
    return np.round(world * 2) / 2, np.array(grid.palette)[grid.color[grid.full]]


def patch(cubes: np.ndarray, colors: np.ndarray, paint: str, eye: tuple) -> dict:
    (east, south), across, up, wide, tall = eye[:5]
    side = cubes[:, 2] if east else cubes[:, 0]
    depth = cubes[:, 0] * east + cubes[:, 2] * south
    reach, rise = math.ceil(wide + ROUND), math.ceil(tall + ROUND)
    columns = [math.floor(across) + 0.5 + i for i in range(-reach, reach + 1)]
    rows = [math.floor(up) + 0.5 - i for i in range(-rise, rise + 1)]
    inside = (abs(side - columns[reach]) <= reach) & (abs(cubes[:, 1] - rows[rise]) <= rise)
    middle = inside & (abs(side - across) <= 1) & (abs(cubes[:, 1] - up) <= 1)
    near = max(depth[middle]) + AHEAD
    front: dict[tuple[float, float], tuple[float, str]] = {}
    for column, row, far, color in zip(side[inside], cubes[inside, 1], depth[inside], colors[inside]):
        if far <= near and far > front.get((column, row), (-math.inf,))[0]:
            front[column, row] = far, color
    faces = {at: (int(near - far), color) for at, (far, color) in front.items() if near - far <= AHEAD + BACK}
    skin = Counter(color for _, color in faces.values() if color != paint).most_common(1)[0][0]
    return {
        "Front": f"Vector3.new({east}, 0, {south})",
        "Across": columns[0],
        "Up": rows[0],
        "Near": near,
        "Middle": f"Vector2.new({across}, {up})",
        "Half": f"Vector2.new({wide}, {tall})",
        "Gaze": eye[5] if len(eye) > 5 else 0,
        "Skin": f'Color3.fromHex("{skin[1:]}")',
        "Rows": ["".join(letter(faces.get((column, row)), paint) for column in columns) for row in rows],
    }


def letter(face: tuple[int, str] | None, paint: str) -> str:
    return "." if face is None else (MARKED if face[1] == paint else DIGITS)[face[0]]


def eyes(name: str) -> list[dict]:
    piece, paint, specs = GIANTS[name]
    cubes, colors = placed(piece)
    return [patch(cubes, colors, paint, spec) for spec in specs]


def write() -> None:
    lines = [HEADER]
    for name in GIANTS:
        lines.append(f"\t{name} = {{\n")
        for eye in eyes(name):
            lines.append("\t\t{\n")
            for key, value in eye.items():
                if isinstance(value, list):
                    listed = "".join(f'\t\t\t\t"{row}",\n' for row in value)
                    lines.append(f"\t\t\t{key} = {{\n{listed}\t\t\t}},\n")
                else:
                    lines.append(f"\t\t\t{key} = {value},\n")
            lines.append("\t\t},\n")
        lines.append("\t},\n")
    lines.append("}\nfor _, eyes in EYES do\n\tfor _, eye in eyes do\n\t\ttable.freeze(eye.Rows)\n")
    lines.append("\t\ttable.freeze(eye)\n\tend\n\ttable.freeze(eyes)\nend\n")
    lines.append("table.freeze(EYES)\n\nreturn EYES\n")
    out = ROOT / "src/shared/Config/GiantEyes.luau"
    out.write_text("".join(lines), encoding="utf-8", newline="\n")
    print(out)


if __name__ == "__main__":
    write()
