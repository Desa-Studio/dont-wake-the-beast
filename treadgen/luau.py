"""Writes the modules the game reads: py luau.py <built> <ids file> <levels...>, or py luau.py for all again.

`<built>` is where `build.py` left its files. `<ids file>` has a line for each mesh uploaded, as Studio reads
it: `level name mesh texture`, its size and where its middle is from the origin. A level is kept in `approved/<level>/`: its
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
SLACK = 0.02  # what glows stands a hair off what it lies on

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
        (x, y, z), (wide, tall, long) = entry["offset"], [size / 2 for size in entry["size"]]
        over = (abs(x) + wide - ROOM[0] / 2, y + tall - ROOM[1], tall - y, abs(z) + long - ROOM[2] / 2)
        if max(over) > SLACK:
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


def uploads(ids_file, level):
    """The identifiers of the meshes of `level`, and the size and the place Studio reads of each."""
    ids, boxes = {}, {}
    for line in Path(ids_file).read_text(encoding="utf8").split("\n"):
        words = line.replace("|", " ").split()
        if words and words[0] == str(level):
            _, name, found, *rest = words
            texture = rest.pop(0) if rest[0].startswith("rbx") else ""
            ids[name], boxes[name] = {"mesh": found, "texture": texture}, [float(v) for v in rest]
    return ids, boxes


def keep(level, ids_file, built):
    """Keep what was uploaded of `level`, once it is what `build.py` left in the folder `built`."""
    ids, boxes = uploads(ids_file, level)
    model = json.loads((built / f"{level}.json").read_text())
    if set(ids) != {e["mesh"] for e in model["meshes"]} | {"Belt"}:
        raise SystemExit(f"level {level}: the meshes uploaded are {sorted(ids)}")
    for entry in model["meshes"]:
        if any(abs(a - b) > 0.02 for a, b in zip(entry["size"] + entry["offset"], boxes[entry["mesh"]], strict=True)):
            raise SystemExit(f"level {level}: {entry['mesh']} is not the size or in the place it was built")
    check(level, model)
    module(level, model, ids)
    folder = KEPT / str(level)
    folder.mkdir(parents=True, exist_ok=True)
    shutil.copy(built / f"{level}.jpg", folder / "sheet.jpg")
    write(folder / "model.json", json.dumps(model, indent=1) + "\n")
    write(folder / "assets.json", json.dumps(ids, indent=1) + "\n")


def main(*args):
    for level in args[2:]:
        keep(int(level), args[1], Path(args[0]))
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
