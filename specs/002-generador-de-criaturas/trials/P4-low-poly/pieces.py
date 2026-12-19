"""Trial P4: four rigid low poly pieces of the Snorehorn (design C, ram horn), as a .glb for Roblox.

Throwaway. It answers whether the joints between pieces look clean, whether Roblox keeps flat
faces and vertex colours with no texture, and how long the reduction takes.

Usage (from creatures/):
    py ../specs/002-generador-de-criaturas/trials/P4-low-poly/pieces.py <fiche id> <out folder>

The same file runs inside Blender for the reduction and the export:
    blender -b --factory-startup --python pieces.py -- <job.json>
"""

import json
import sys
import time
from pathlib import Path

import numpy as np

try:
    import bpy
except ImportError:  # outside Blender: the half that sculpts and cuts the pieces
    bpy = None

# The pieces of the trial and the triangles each is reduced to.
TARGETS = {"Body": 1400, "Head": 500, "LegFL": 250, "Horn": 150}
# In cells: which vertices are brought onto the smooth surface, and how.
NEAR, PASSES, STEP = 1.75, 4, 0.8
# The Smooth modifier before the reduction.
SMOOTH_FACTOR, SMOOTH_REPEAT = 0.5, 4

# The four corners of the face of a cell that looks along each direction, wound outwards.
FACES = {
    (1, 0, 0): ((1, 0, 0), (1, 1, 0), (1, 1, 1), (1, 0, 1)),
    (-1, 0, 0): ((0, 0, 0), (0, 0, 1), (0, 1, 1), (0, 1, 0)),
    (0, 1, 0): ((0, 1, 0), (0, 1, 1), (1, 1, 1), (1, 1, 0)),
    (0, -1, 0): ((0, 0, 0), (1, 0, 0), (1, 0, 1), (0, 0, 1)),
    (0, 0, 1): ((0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)),
    (0, 0, -1): ((0, 0, 0), (0, 1, 0), (1, 1, 0), (1, 0, 0)),
}


# ---------------------------------------------------------------- outside Blender


def _beyond(cells, normal):
    """For every cell, the value of the cell next to it along `normal`; False past the edge."""
    padded = np.pad(cells, 1)
    return padded[1 + normal[0]:padded.shape[0] - 1 + normal[0],
                  1 + normal[1]:padded.shape[1] - 1 + normal[1],
                  1 + normal[2]:padded.shape[2] - 1 + normal[2]]


def shell(mask, occ, colour, origin, side):
    """The closed mesh of the cells of `mask`: quads that share their corners.

    A face is `outer` when the cell beyond it is empty in the whole creature; the others are the
    cut against another piece.
    """
    corners, colours, outer = [], [], []
    for normal, offsets in FACES.items():
        where = np.argwhere(mask & ~_beyond(mask, normal))
        corners.append(where[:, None, :] + np.asarray(offsets)[None, :, :])
        colours.append(colour[tuple(where.T)])
        outer.append(~_beyond(occ, normal)[tuple(where.T)])
    corners, colours, outer = np.concatenate(corners), np.concatenate(colours), np.concatenate(outer)
    dims = np.asarray(mask.shape) + 1
    keys = (corners[..., 0] * dims[1] + corners[..., 1]) * dims[2] + corners[..., 2]
    unique, quads = np.unique(keys, return_inverse=True)
    quads = quads.reshape(keys.shape)
    grid = np.stack([unique // (dims[1] * dims[2]), unique // dims[2] % dims[1], unique % dims[2]], axis=1)
    verts = (grid - np.asarray(origin)) * side
    return verts.astype(np.float64), quads.astype(np.int32), colours, outer


def to_surface(design, verts, quads, outer, side, field):
    """Bring onto the smooth surface the corners that touch an outer face and are near it."""
    touching = np.unique(quads[outer])
    points = verts[touching]
    moving = np.abs(field(design, points)) <= NEAR * side
    touching, points = touching[moving], points[moving]
    h = side * 0.5
    for _ in range(PASSES):
        f = field(design, points)
        g = np.zeros_like(points)
        for axis in range(3):
            step = np.zeros(3)
            step[axis] = h
            g[:, axis] = (field(design, points + step) - field(design, points - step)) / (2 * h)
        shift = (f / np.maximum((g * g).sum(axis=1), 1e-6))[:, None] * g
        length = np.linalg.norm(shift, axis=1)
        shift *= np.minimum(1.0, STEP * side / np.maximum(length, 1e-9))[:, None]
        points = points - shift
    moved = verts.copy()
    moved[touching] = points
    return moved, len(touching)


def build(creature, out):
    import dataclasses

    here = Path(__file__).resolve().parent
    sys.path.insert(0, str(here))
    sys.path.insert(0, str(Path.cwd()))
    import horn_options as ho
    import lowpoly_proposals as lp
    import styles_build as sb
    from gen import blender, bones, fiche as fiches, paint, sculpt

    out.mkdir(parents=True, exist_ok=True)
    fiche = fiches.load(Path("fichas") / f"{creature}.toml")
    spine = next(horn[3] for horn in ho.HORNS if horn[0] == "h2")
    design = ho.with_horn(lp.design_c(fiche), spine)
    # The grid of the pictures the user chose: cells of half a brick.
    side = fiche.studs_per_brick * 0.5
    started = time.perf_counter()
    made = sculpt.sculpt(dataclasses.replace(design, studs_per_brick=side))
    print(f"sculpt {made.occ.shape} cells of {side:g} studs, {int(made.occ.sum())} full, "
          f"{time.perf_counter() - started:.1f} s", flush=True)

    # One flat colour per material: the main one, whatever tone the painter gave the cell.
    tone, palette = paint.paint(design, made)
    main_of = {t: m.main for m in design.materials for t in (m.light, m.main, m.shade)}
    flat = sorted({main_of[rgb] for rgb in palette})
    colour = np.asarray([flat.index(main_of[rgb]) for rgb in palette], dtype=np.uint8)[tone]

    # The cells of each bone, as gen/bones.py shares them out, plus the hidden ones in its ball.
    bone_of = bones.assign(design, made)
    hidden = bones._hidden(made.occ)
    for index, bone in enumerate(design.bones):
        if bone.glow:
            hidden &= bone_of != index
    centres = sculpt.centres(made)

    arrays, report = {}, {}
    for name in TARGETS:
        index = design.bone_index(name)
        bone = design.bones[index]
        own = made.occ & (bone_of == index)
        mask = own
        if bone.joint > 0 and bone.parent is not None and not bone.glow:
            ball = np.linalg.norm(centres - np.asarray(bone.pivot), axis=-1) <= bone.joint
            mask = own | (hidden & ball)
        verts, quads, colours, outer = shell(mask, made.occ, colour, made.origin, side)
        verts, moved = to_surface(design, verts, quads, outer, side, sb.field)
        arrays[f"{name}/verts"] = verts.astype(np.float32)
        arrays[f"{name}/quads"] = quads
        arrays[f"{name}/colours"] = colours
        low, high = verts.min(axis=0), verts.max(axis=0)
        report[name] = {
            "cells": int(mask.sum()), "ball_cells": int(mask.sum() - own.sum()), "quads": int(len(quads)),
            "outer_quads": int(outer.sum()), "moved_verts": int(moved), "pivot": list(bone.pivot),
            "joint": bone.joint, "centre": [float(v) for v in (low + high) / 2],
            "size": [float(v) for v in high - low],
        }
        print(name, report[name], flush=True)

    npz, glb, stats = out / "p4_shells.npz", out / "p4_pieces.glb", out / "p4_stats.json"
    np.savez(npz, **arrays)
    job = {"npz": str(npz), "glb": str(glb), "stats": str(stats), "targets": TARGETS,
           "palette": [list(rgb) for rgb in flat]}
    job_file = out / "p4_job.json"
    job_file.write_text(json.dumps(job), encoding="utf-8")
    started = time.perf_counter()
    printed = blender.run(Path(__file__).resolve(), [str(job_file)], timeout=1800.0, outputs=[glb, stats])
    whole = time.perf_counter() - started
    for line in printed.splitlines():
        if line.startswith(("REDUCE", "PIECES", "BLENDER")):
            print(line)
    print(f"blender, all of it: {whole:.1f} s")
    reduced = json.loads(stats.read_text(encoding="utf-8"))
    for name in TARGETS:
        report[name].update(reduced[name])
    report["_blender_seconds"] = whole
    (out / "p4_report.json").write_text(json.dumps(report, indent=1), encoding="utf-8")
    print("wrote", glb)


# ---------------------------------------------------------------- inside Blender


def _count(data):
    data.calc_loop_triangles()
    return len(data.loop_triangles)


def reduce_piece(name, arrays, target, palette):
    """Smooth, decimate and triangulate one piece; give it back with its own vertices per face."""
    verts = arrays[f"{name}/verts"].astype(np.float64)
    quads = arrays[f"{name}/quads"]
    data = bpy.data.meshes.new(f"{name}_shell")
    data.from_pydata(verts.tolist(), [], quads.tolist())
    data.update()
    paint = data.color_attributes.new(name="Color", type="FLOAT_COLOR", domain="CORNER")
    rgb = palette[arrays[f"{name}/colours"]].astype(np.float32) / 255.0
    corners = np.repeat(np.concatenate([rgb, np.ones((len(rgb), 1), np.float32)], axis=1), 4, axis=0)
    paint.data.foreach_set("color", corners.reshape(-1))
    made = bpy.data.objects.new(f"{name}_shell", data)
    bpy.context.scene.collection.objects.link(made)
    bpy.context.view_layer.objects.active = made
    for other in bpy.context.scene.objects:
        other.select_set(other is made)

    before = 2 * len(quads)
    started = time.perf_counter()
    smooth = made.modifiers.new("Smooth", "SMOOTH")
    smooth.factor, smooth.iterations = SMOOTH_FACTOR, SMOOTH_REPEAT
    decimate = made.modifiers.new("Decimate", "DECIMATE")
    decimate.decimate_type = "COLLAPSE"
    decimate.ratio = min(1.0, target / before)
    made.modifiers.new("Triangulate", "TRIANGULATE")
    for modifier in list(made.modifiers):
        bpy.ops.object.modifier_apply(modifier=modifier.name)
    passes = 1
    while _count(made.data) > target and passes < 6:
        # Still over: another pass with just the ratio that is missing.
        again = made.modifiers.new("Decimate", "DECIMATE")
        again.decimate_type = "COLLAPSE"
        again.ratio = (target - 0.5) / _count(made.data)
        made.modifiers.new("Triangulate", "TRIANGULATE")
        for modifier in list(made.modifiers):
            bpy.ops.object.modifier_apply(modifier=modifier.name)
        passes += 1
    seconds = time.perf_counter() - started

    data = made.data
    count = len(data.polygons)
    assert all(len(polygon.vertices) == 3 for polygon in data.polygons), "not triangulated"
    positions = np.zeros(len(data.vertices) * 3, np.float32)
    data.vertices.foreach_get("co", positions)
    loops = np.zeros(count * 3, np.int32)
    data.loops.foreach_get("vertex_index", loops)
    shown = np.zeros(count * 3 * 4, np.float32)
    data.color_attributes["Color"].data.foreach_get("color", shown)
    # One colour per triangle: the palette's nearest to that of its first corner.
    first = shown.reshape(count, 3, 4)[:, 0, :3] * 255.0
    nearest = np.argmin(((first[:, None, :] - palette[None, :, :].astype(np.float32)) ** 2).sum(axis=2), axis=1)
    triangles = positions.reshape(-1, 3)[loops].reshape(count, 3, 3)
    bpy.data.objects.remove(made)
    print(f"REDUCE {name} {before} -> {count} triangles (target {target}), {passes} pass(es), {seconds:.2f} s",
          flush=True)
    return triangles, palette[nearest], {"triangles_before": before, "triangles": count, "passes": passes,
                                         "reduce_seconds": seconds}


def add_piece(name, triangles, colours, material):
    """A mesh with three vertices of its own per triangle, flat, with the raw palette bytes."""
    count = len(triangles)
    # Half a turn about the vertical axis, (x, y, z) -> (-x, y, -z), then Y-up -> Z-up (trial P2).
    flat = triangles.reshape(-1, 3)
    points = np.stack([-flat[:, 0], flat[:, 2], flat[:, 1]], axis=1)
    data = bpy.data.meshes.new(name)
    data.from_pydata(points.tolist(), [], np.arange(count * 3).reshape(count, 3).tolist())
    data.update()
    # Stored raw, as gen/bpy_export.py does: Roblox shows the bytes with no gamma step. As floats,
    # so that the file carries the palette's bytes exactly.
    paint = data.color_attributes.new(name="Color", type="FLOAT_COLOR", domain="CORNER")
    raw = np.repeat(colours.astype(np.float32) / 255.0, 3, axis=0)
    paint.data.foreach_set("color", np.concatenate([raw, np.ones((len(raw), 1), np.float32)], axis=1).reshape(-1))
    data.color_attributes.active_color = paint
    data.materials.append(material)
    for polygon in data.polygons:
        polygon.use_smooth = False
    piece = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(piece)


def inside_blender(job_path):
    with open(job_path, encoding="utf-8") as handle:
        job = json.load(handle)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    print("BLENDER", bpy.app.version_string, flush=True)
    arrays = np.load(job["npz"])
    palette = np.asarray(job["palette"], dtype=np.uint8)
    # The colour of the vertices and nothing else: no image, so no TextureID in Roblox.
    material = bpy.data.materials.new("Flat")
    material.use_nodes = True
    nodes, links = material.node_tree.nodes, material.node_tree.links
    tint = nodes.new("ShaderNodeVertexColor")
    tint.layer_name = "Color"
    links.new(tint.outputs["Color"], nodes["Principled BSDF"].inputs["Base Color"])
    nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.9

    stats, total = {}, 0.0
    reduced = {}
    for name, target in job["targets"].items():
        triangles, colours, stat = reduce_piece(name, arrays, target, palette)
        reduced[name] = (triangles, colours)
        stats[name] = stat
        total += stat["reduce_seconds"]
    for name, (triangles, colours) in reduced.items():
        add_piece(name, triangles, colours, material)
    print(f"REDUCE all four: {total:.2f} s", flush=True)
    options = dict(filepath=job["glb"], export_format="GLB", export_yup=True, export_apply=True)
    try:
        bpy.ops.export_scene.gltf(**options, export_vertex_color="ACTIVE")
    except TypeError:
        bpy.ops.export_scene.gltf(**options)
    with open(job["stats"], "w", encoding="utf-8") as handle:
        json.dump(stats, handle)
    print(f"PIECES {len(reduced)}")
    print("GEN_OK")


if bpy is not None:
    inside_blender(sys.argv[sys.argv.index("--") + 1])
elif __name__ == "__main__":
    build(sys.argv[1], Path(sys.argv[2]).resolve())
