"""Runs inside Blender: -- <out> <levels...>. Builds each treadmill, paints its views and writes its .glb.

Several of these functions derive from the FOLK treadmill kit, whose author lets us publish them; the kit itself
is not in the repository and is read from KIT, a working copy outside it. For every level: `<n>.glb` for Roblox,
`<n>.json` with its parts, and `views/<n>_<view>.png`, which `sheet.py` puts together.
"""

import json
import math
import os
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
KIT = os.environ.get("KIT", "")
if not (Path(KIT) / "vg.py").is_file():
    raise SystemExit("KIT has to say where the scripts of the FOLK kit are")
sys.path[:0] = [str(HERE), KIT]

import bpy  # noqa: E402
import numpy as np  # noqa: E402
import vb  # noqa: E402

import designs  # noqa: E402
import shape  # noqa: E402

CELL, SIZE, STUD = shape.CELL, 512, 4
DRAFT = "DRAFT" in os.environ  # four small views, to look at a change soon
VIEWS = {  # where the camera is and what it looks at, in studs
    "run": ((0, 11.5, 19), (0, 5.2, -2), 34),
    "front": ((10, 10.5, 22), (0, 6, -0.5), 38),
    "side": ((27, 7.5, 0.5), (0, 6.2, 0), 38),
    "back": ((-12, 10.5, -23), (0, 6.4, 0), 40),
}


def turned(points):
    """From the axes of Roblox to those of Blender, half a turn round, which the importer undoes."""
    p = np.asarray(points, float) * CELL
    return np.c_[-p[:, 0], p[:, 2], p[:, 1]]


def studs(rects):
    """Marks a stud on every whole square of four cells that looks up, like the map's."""
    for corners, normal, rgb in rects:
        if normal != (0, 1, 0):
            continue
        low = np.min(corners, 0)
        x, z = [np.floor(low[a] + np.arange(n) + 0.5).astype(int) for a, n in ((0, rgb.shape[0]), (2, rgb.shape[1]))]
        x, z = np.meshgrid(x, z, indexing="ij")
        a, b = x // STUD * STUD, z // STUD * STUD
        whole = (a >= low[0]) & (a + STUD <= low[0] + rgb.shape[0])
        whole &= (b >= low[2]) & (b + STUD <= low[2] + rgb.shape[1])
        lit = whole & (np.maximum(np.abs(x - a - 1.5), np.abs(z - b - 1.5)) < 1)
        shade = whole & (((x - a == 3) & (z - b > 0)) | ((z - b == 3) & (x - a > 0)))
        rgb *= np.where(shade, 0.9, np.where(lit, 1.07, 1))[..., None]
        np.clip(rgb, 0, 1, rgb)


def picture(name, pixels, folder):
    image = bpy.data.images.new(name, pixels.shape[1], pixels.shape[0], alpha=False)
    rgba = np.ones((*pixels.shape[:2], 4), np.float32)
    rgba[..., :3] = pixels
    image.pixels.foreach_set(rgba.ravel())
    image.filepath_raw, image.file_format = str(folder / f"{name}.png"), "PNG"
    image.save()
    return image


def painted(name, image):
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    nodes = made.node_tree.nodes
    shader, texture = nodes["Principled BSDF"], nodes.new("ShaderNodeTexImage")
    texture.image, texture.interpolation = image, "Closest"
    shader.inputs["Roughness"].default_value = 0.85
    made.node_tree.links.new(texture.outputs["Color"], shader.inputs["Base Color"])
    return made


def glowing():
    made = bpy.data.materials.new("Glow")
    made.use_nodes = True
    nodes, link = made.node_tree.nodes, made.node_tree.links.new
    paint = nodes.new("ShaderNodeVertexColor")
    paint.layer_name = "Color"
    link(paint.outputs["Color"], nodes["Principled BSDF"].inputs["Base Color"])
    return made


def add(name, quads, uvs, material, colors=None):
    points = turned([p for corners, _ in quads for p in corners])
    faces = []
    for i, (corners, normal) in enumerate(quads):
        c = np.array(corners, float)
        out = np.dot(np.cross(c[1] - c[0], c[3] - c[0]), normal) > 0
        faces.append([4 * i + k for k in ((0, 1, 2, 3) if out else (0, 3, 2, 1))])
    data = bpy.data.meshes.new(name)
    data.from_pydata(points.tolist(), [], faces)
    corner = [loop.vertex_index for loop in data.loops]
    data.uv_layers.new(name="UVMap").data.foreach_set("uv", np.array(uvs, "f")[corner].ravel())
    if colors is not None:
        layer = data.color_attributes.new(name="Color", type="FLOAT_COLOR", domain="CORNER")
        layer.data.foreach_set("color", np.array(colors, "f")[corner].ravel())
        data.color_attributes.active_color = layer
    data.materials.append(material)
    thing = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(thing)
    return thing


def split(g, parts):
    """The grids of the model: the body without what moves, each part that moves and the lids."""
    rows, rest = [], g.m.copy()
    for name, mask, pivot, motion, amp, speed, phase, mirrored in parts:
        for side in (-1, 1) if mirrored else (0,):
            own = mask & (rest > 0) & ((g.X0 * side > 0) if side else True)
            if own.sum() < 8:
                raise SystemExit(f"EMPTY PART {name}")
            at = (pivot[0] * (side or 1), pivot[1], pivot[2])
            title = name + {-1: "L", 0: "", 1: "R"}[side]
            late = (phase + (0.5 if side > 0 else 0)) % 1
            rows.append([title, np.where(own, rest, 0), at, motion, amp, speed, late])
            rest = np.where(own, 0, rest)
    hosts = {}
    for lid, skin, line, lash in g.eyes:
        for side in (g.X0 < 0, g.X0 > 0):
            half = lid & side
            behind = np.roll(half, -2, 2)
            host = next((i for i, row in enumerate(rows) if (behind & (row[1] > 0)).sum() > half.sum() * 0.2), None)
            closed = hosts.setdefault(host, np.zeros_like(g.m))
            closed[half], closed[line & side] = g.slot(skin), g.slot(lash)
    for host, closed in hosts.items():
        rows.append(["Lids", closed, *(rows[host][2:] if host is not None else [(0, 0, 0), "bob", 0, 1, 0])])
    return rest, rows


def loose(cells):
    """How many pieces of two or more blocks touch nothing else."""
    s = [n // 2 for n in cells.shape]
    solid = (cells > 0).reshape(s[0], 2, s[1], 2, s[2], 2).sum((1, 3, 5)) >= 3
    left, found = solid.copy(), []
    while left.any():
        seed = np.zeros_like(left)
        seed[tuple(np.argwhere(left)[0])] = True
        while True:
            p = np.pad(seed, 1)
            grown = seed.copy()
            for axis in range(3):
                for step in (-1, 1):
                    grown |= np.roll(p, step, axis)[1:-1, 1:-1, 1:-1]
            grown &= left
            if (grown == seed).all():
                break
            seed = grown
        found.append((int(seed.sum()), (np.argwhere(seed).mean(0) * 2 - [shape.HALF, 0, shape.LONG]).round().tolist()))
        left &= ~seed
    return sorted(found, reverse=True)[1:]


def belt(bake, g, spec, name, out):
    long, base, paint = spec
    z, x = np.meshgrid(np.arange(long), np.arange(-16, 16), indexing="ij")
    X = np.where(x < 0, -x - 1, x)
    codes = np.full(z.shape, g.slot(base))
    for mask, color in paint(z, X):
        codes[mask] = g.slot(color)
    scale = min(8, 512 // long)
    image = picture(f"{name}_Belt", np.clip(np.kron(bake.lut[codes].transpose(2, 0, 1), np.ones((scale, scale))), 0, 1).transpose(1, 2, 0), out)
    lo, hi = shape.BELT_FAR - 8, shape.BELT_NEAR
    top, half = shape.BELT_TOP, shape.BELT_HALF
    quad = [([(-half, top, lo), (-half, top, hi), (half, top, hi), (half, top, lo)], (0, 1, 0))]
    n = (hi - lo) / long
    add("Belt", quad, [(0, 0), (0, n), (1, n), (1, 0)], painted("Belt", image))
    return {"tile": long * CELL, "size": [2 * half * CELL, 0.3, (hi - lo) * CELL],
            "center": [0, top * CELL - 0.15, (lo + hi) / 2 * CELL]}


def model(level, out):
    name, design = designs.LEVELS[level]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    g, parts, band, accent = design()
    bed = (g.X < shape.BELT_HALF) & (g.Y >= 4) & (g.Z > shape.BELT_FAR - 8) & (g.Z < shape.BELT_NEAR)
    g.cut(bed & (g.Y < shape.BELT_TOP))
    for size, at in loose(g.m):
        print(f"LOOSE {name}: {size} blocks at {at}")
    lane = (g.X < 12) & (g.Y >= shape.BELT_TOP) & (g.Y < 40) & (g.Z > -6) & (g.Z < shape.BELT_NEAR) & (g.m > 0)
    if lane.any():
        print(f"LOW {name}: {int(lane.sum())} cells where the runner is, down to {g.Y[lane].min() * CELL:.1f} studs")
    body, rows = split(g, parts)
    bake = vb.Bake(shape.RAMPS, list(shape.RAMPS), shape.GLOWS)
    low, made, every = (-shape.HALF, 0, -shape.LONG), [], []
    for row in [["Body", body, (0, 0, 0)], *rows]:
        rects, glow = bake.bake(row[1], low, thr=3, ground=row[0] == "Body")
        studs(rects)
        every += rects
        made.append((row, rects, [(corners, n, k) for k, q in glow.items() for corners, n in q]))
    pixels, places, _, _ = bake.atlas(every, SIZE)
    look, neon = painted("Paint", picture(f"{name}_Atlas", pixels, out)), glowing()
    total, listed, k, names = 0, [], 0, {}
    for row, rects, glow in made:
        title = row[0] if row[0] not in names else f"{row[0]}{names[row[0]] + 1}"
        names[row[0]] = names.get(row[0], 0) + 1
        uvs = []
        for _ in rects:
            x, y, w, h = places[k]
            k += 1
            inset = 0.5 if min(w, h) > 1 else 0
            u0, u1, v0, v1 = x + inset, x + w - inset, y + inset, y + h - inset
            uvs += [(u / SIZE, v / SIZE) for u, v in ((u0, v0), (u0, v1), (u1, v1), (u1, v0))]
        entries = [(title, [(c, n) for c, n, _ in rects], uvs, look, None)] if rects else []
        if glow:
            rgb = [(*vb.hexa(shape.GLOWS[key]), 1) for _, _, key in glow for _ in range(4)]
            entries.append((f"{title}_Glow", [(c, n) for c, n, _ in glow], [(0, 0)] * len(rgb), neon, rgb))
        for mesh, quads, uv, material, colors in entries:
            add(mesh, quads, uv, material, colors)
            points = np.array([p for c, _ in quads for p in c]) * CELL
            lo, hi = points.min(0), points.max(0)
            total += 2 * len(quads)
            entry = {"mesh": mesh, "name": row[0], "glow": colors is not None, "triangles": 2 * len(quads),
                     "size": (hi - lo).round(4).tolist(), "offset": ((lo + hi) / 2).round(4).tolist()}
            if row[0] != "Body":
                entry.update(pivot=[round(v * CELL, 3) for v in row[2]], motion=row[3], amp=row[4], speed=row[5], phase=row[6])
            listed.append(entry)
    head = np.argwhere(sum((lid for lid, *_ in g.eyes), np.zeros(g.m.shape, bool))).mean(0) + low + 0.5
    data = {"name": name, "triangles": total, "accent": shape.GLOWS[accent], "head": (head * CELL).round(3).tolist(),
            "belt": belt(bake, g, band, name, out), "meshes": listed}
    (out / f"{level}.json").write_text(json.dumps(data, indent=1))
    bpy.ops.export_scene.gltf(filepath=str(out / f"{level}.glb"), export_format="GLB", export_yup=True, export_vertex_color="ACTIVE")
    lows = np.min([np.subtract(e["offset"], np.divide(e["size"], 2)) for e in listed], 0)
    highs = np.max([np.add(e["offset"], np.divide(e["size"], 2)) for e in listed], 0)
    print(f"MODEL {level} {name}: {total} triangles, {len(listed)} meshes, from {lows.round(2)} to {highs.round(2)}")


def pose(level, out, moment):
    """Every part where it is at `moment` of its swing, from 0 to 1, to see what it goes through."""
    from mathutils import Matrix, Vector

    to_blender = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))
    for part in json.loads((out / f"{level}.json").read_text())["meshes"]:
        if part["name"] == "Body":
            continue
        swing = part["amp"] * math.sin(math.tau * (moment + part["phase"]))
        thing, pivot = bpy.data.objects[part["mesh"]], Vector(place(part["pivot"]))
        if part["motion"] == "bob":
            thing.location = (0, 0, swing)
            continue
        if part["motion"].startswith("spin"):
            swing = 45
        turned_ = to_blender @ Matrix.Rotation(math.radians(swing), 3, part["motion"][-1]) @ to_blender.inverted()
        thing.matrix_world = Matrix.Translation(pivot) @ turned_.to_4x4() @ Matrix.Translation(-pivot)


def place(spot):
    return (-spot[0], spot[2], spot[1])


def stage():
    """The ground, the light and somebody five studs tall on the belt."""
    scene = bpy.context.scene
    def lump(size, at, color, name="Stage"):
        bpy.ops.mesh.primitive_cube_add(size=1, location=place(at))
        thing = bpy.context.object
        thing.scale, thing.name = (size[0], size[2], size[1]), name
        paint = bpy.data.materials.new(name)
        paint.use_nodes = True
        paint.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*color, 1)
        thing.data.materials.append(paint)
    lump((300, 1, 300), (0, -0.5, 0), (0.36, 0.62, 0.25))
    for size, at, color in (((2, 2, 1), (0, 3.9, 1), (0.1, 0.35, 0.8)), ((1.2, 1.2, 1.2), (0, 5.5, 1), (0.95, 0.75, 0.3)),
                            ((1, 2, 1), (1.5, 3.9, 1), (0.95, 0.75, 0.3)), ((1, 2, 1), (-1.5, 3.9, 1), (0.95, 0.75, 0.3)),
                            ((2, 2, 1), (0, 1.9, 1), (0.1, 0.15, 0.3))):
        lump(size, at, color, "Runner")
    for spot, power, color in (((40, 60, 45), 3.2, (1, 0.96, 0.88)), ((-40, 40, -30), 1.2, (0.75, 0.85, 1))):
        lamp = bpy.data.lights.new("Sun", "SUN")
        lamp.energy, lamp.color, lamp.angle = power, color, 0.05
        thing = bpy.data.objects.new("Sun", lamp)
        scene.collection.objects.link(thing)
        aim(thing, spot, (0, 0, 0))
    world = bpy.data.worlds.new("Sky")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.75, 1, 1)
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.7
    scene.world = world


def aim(thing, spot, target):
    from mathutils import Vector
    thing.location = place(spot)
    thing.rotation_euler = (Vector(place(target)) - Vector(place(spot))).to_track_quat("-Z", "Y").to_euler()


def views(level, out):
    scene = bpy.context.scene
    if "POSE" in os.environ:
        pose(level, out, float(os.environ["POSE"]))
    stage()
    for material in bpy.data.materials:
        if material.name == "Glow":
            shader, paint = material.node_tree.nodes["Principled BSDF"], material.node_tree.nodes["Color Attribute"]
            raw = material.node_tree.nodes.new("ShaderNodeGamma")
            raw.inputs["Gamma"].default_value = 2.2
            material.node_tree.links.new(paint.outputs["Color"], raw.inputs["Color"])
            material.node_tree.links.new(raw.outputs["Color"], shader.inputs["Emission Color"])
            material.node_tree.links.new(raw.outputs["Color"], shader.inputs["Base Color"])
            shader.inputs["Emission Strength"].default_value = 0.9
    lens = bpy.data.cameras.new("Camera")
    camera = bpy.data.objects.new("Camera", lens)
    scene.collection.objects.link(camera)
    scene.camera = camera
    scene.render.engine, scene.eevee.taa_render_samples = "BLENDER_EEVEE", 4 if DRAFT else 16
    scene.render.resolution_x = scene.render.resolution_y = 400 if DRAFT else 640
    scene.view_settings.view_transform, scene.view_settings.look = "Standard", "None"
    for view, (spot, target, long) in VIEWS.items():
        if DRAFT and view == "run":
            continue
        for awake in (False, True) if view in ("run", "front") else (False,):
            for thing in scene.objects:
                if thing.name.startswith("Lids"):
                    thing.hide_render = awake
                if thing.name.startswith("Runner"):
                    thing.hide_render = view != "run"
            lens.lens = long
            aim(camera, spot, target)
            scene.render.filepath = str(out / "views" / f"{level}_{view}{'_awake' if awake else ''}.png")
            bpy.ops.render.render(write_still=True)


def main(out, *levels):
    out = Path(out)
    (out / "views").mkdir(parents=True, exist_ok=True)
    for level in map(int, levels):
        model(level, out)
        if "NO_VIEWS" not in os.environ:
            views(level, out)
    print("BUILD_OK")


main(*sys.argv[sys.argv.index("--") + 1 :])
