"""Writes the modules the game reads: py luau.py <level> <ids file>, or py luau.py for all of them again.

`<ids file>` has a line `mesh id texture` for each mesh uploaded. A level is kept in `approved/<level>/`: its
sheet, `model.json`, which `build.py` measured, and `assets.json`, with its identifiers in Roblox.
"""

import json
import re
import shutil
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT, KEPT = HERE / "out", HERE / "approved"
MODELS = HERE.parent / "src" / "shared" / "Config" / "TreadmillModels"
ID = re.compile(r"rbxassetid://\d+")
ROOM = (9, 15, 14)  # what a treadmill may take, in studs

HEAD = '''--!strict
-- TreadmillModels/Level{level}: {name}, the treadmill of level {level}. Written by `py treadgen/luau.py`: do not
-- edit it, change treadgen/designs.py and write it again.
local ModelMesh = require(script.Parent.Parent.Parent.Types.ModelMesh)
local TreadmillModel = require(script.Parent.Parent.Parent.Types.TreadmillModel)

local TEXTURE = "{texture}"

local function mesh(id: string, texture: string, size: Vector3, offset: Vector3): ModelMesh.ModelMesh
	return table.freeze({{ MeshId = id, TextureId = texture, Size = size, Offset = offset }})
end

'''
INIT = '''--!strict
-- TreadmillModels: the model of the treadmill of each level, from 0 to 10 (spec 005). A level that is
-- not here is drawn with blocks. Written by `py treadgen/luau.py`.
local TreadmillModel = require(script.Parent.Parent.Types.TreadmillModel)
{requires}
local TreadmillModels: {{ [number]: TreadmillModel.TreadmillModel }} = {{
{rows}
}}
table.freeze(TreadmillModels)

return TreadmillModels
'''


def ceiling(level):
    return 8000 if level <= 4 else 14000


def vector(values):
    return "Vector3.new(" + ", ".join(f"{round(v, 3) + 0:g}" for v in values) + ")"


def uploaded(ids, name, kind):
    if not ID.fullmatch(ids.get(name, {}).get(kind, "")):
        raise SystemExit(f"{name} has no {kind}")
    return ids[name][kind]


def mesh(entry, ids):
    texture = '""' if entry["glow"] else "TEXTURE"
    if not entry["glow"] and uploaded(ids, entry["mesh"], "texture") != uploaded(ids, "Body", "texture"):
        raise SystemExit(f"{entry['mesh']} has another texture")
    made = f"mesh(\n\t\t\"{uploaded(ids, entry['mesh'], 'mesh')}\",\n\t\t{texture},\n"
    return made + f"\t\t{vector(entry['size'])},\n\t\t{vector(entry['offset'])}\n\t)"


def check(level, model):
    if model["triangles"] > ceiling(level):
        raise SystemExit(f"level {level} has {model['triangles']} triangles, over {ceiling(level)}")
    for entry in model["meshes"]:
        for size, at, room, low in zip(entry["size"], entry["offset"], ROOM, (None, 0, None)):
            reach = abs(at) + size / 2 if low is None else at + size / 2
            if reach > (room / 2 if low is None else room) + 1e-3:
                raise SystemExit(f"level {level}: {entry['mesh']} does not fit")


def module(level, model, ids):
    text = HEAD.format(level=level, name=model["name"], texture=uploaded(ids, "Body", "texture"))
    for field, glow in (("Body", False), ("Glow", True)):
        found = [e for e in model["meshes"] if e["name"] == "Body" and e["glow"] == glow]
        rows = "".join(f"\t{mesh(e, ids)},\n" for e in found)
        text += f"local {field}: {{ ModelMesh.ModelMesh }} = {{\n{rows}}}\ntable.freeze({field})\n\n"
    text += "local Moving: { TreadmillModel.Moving } = {\n"
    for e in (e for e in model["meshes"] if e["name"] != "Body"):
        text += f'''\t{{
\t\tName = "{e["name"]}",
\t\tMesh = {mesh(e, ids)},
\t\tGlow = {str(e["glow"]).lower()},
\t\tPivot = {vector(e["pivot"])},
\t\tMotion = "{e["motion"]}",
\t\tAmp = {e["amp"]:g},
\t\tSpeed = {e["speed"]:g},
\t\tPhase = {e["phase"]:g},
\t}},
'''
    band, tint = model["belt"], [int(model["accent"][i : i + 2], 16) for i in (1, 3, 5)]
    return text + f'''}}
for _, part in Moving do
\ttable.freeze(part)
end
table.freeze(Moving)

local Level{level}: TreadmillModel.TreadmillModel = table.freeze({{
\tName = "{model["name"]}",
\tBody = Body,
\tGlow = Glow,
\tMoving = Moving,
\tBelt = table.freeze({{
\t\tTextureId = "{uploaded(ids, "Belt", "texture")}",
\t\tTile = {round(band["tile"], 3):g},
\t\tSize = {vector(band["size"])},
\t\tCenter = {vector(band["center"])},
\t}}),
\tAccent = Color3.fromRGB({tint[0]}, {tint[1]}, {tint[2]}),
\tHead = {vector(model["head"])},
}})

return Level{level}
'''


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf8", newline="\n")


def keep(level, ids_file, built):
    """Keep what was uploaded of `level`, from the folder `built` where `build.py` left it."""
    ids = {}
    for line in Path(ids_file).read_text(encoding="utf8").split("\n"):
        if line.strip():
            name, *found = line.split()
            ids[name] = {"mesh": found[0], "texture": found[1] if len(found) > 1 else ""}
    folder = KEPT / str(level)
    folder.mkdir(parents=True, exist_ok=True)
    shutil.copy(built / f"{level}.json", folder / "model.json")
    shutil.copy(built / f"{level}.jpg", folder / "sheet.jpg")
    write(folder / "assets.json", json.dumps(ids, indent=1) + "\n")


def main(*args):
    if args:
        keep(int(args[0]), args[1], Path(args[2]))
    levels = sorted(int(folder.name) for folder in KEPT.iterdir() if (folder / "assets.json").is_file())
    for level in levels:
        model, ids = [json.loads((KEPT / str(level) / f"{n}.json").read_text()) for n in ("model", "assets")]
        check(level, model)
        write(MODELS / f"Level{level}.luau", module(level, model, ids))
    requires = "".join(f"local Level{level} = require(script.Level{level})\n" for level in levels)
    write(MODELS / "init.luau", INIT.format(requires=requires, rows="\n".join(f"\t[{n}] = Level{n}," for n in levels)))
    print("levels", levels)


if __name__ == "__main__":
    main(*sys.argv[1:])
