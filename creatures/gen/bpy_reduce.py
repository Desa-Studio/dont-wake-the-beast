"""Runs inside Blender: brings every shell of an .npz down to its ceiling of triangles.

Usage: blender -b --factory-startup --python bpy_reduce.py -- <shells.npz> <ceilings.json> <out.npz>

The .npz holds, for every mesh named in the .json, `<name>/positions`, `<name>/triangles` and
`<name>/colors` as a `smooth.Shell` has them: shared vertices and one colour per face. The .json
gives the most triangles each may come back with. The file written holds `<name>/positions`,
`<name>/normals` and `<name>/colors`, one row per corner: every triangle has three vertices of
its own, the normal of its face and one colour.

Nothing here depends on which way is up, so the meshes go through in our own space (Y-up) and
come back in it.
"""

import json
import sys

import bpy
import numpy as np

# The Smooth modifier that rounds the steps of the grid off before the reduction.
SMOOTH_FACTOR, SMOOTH_REPEAT = 0.5, 4
# How many times a mesh that is still over its ceiling is reduced again.
MORE_PASSES = 5
COLOR = "Color"


def add_shell(name: str, arrays):
    """The object of a shell, with the colour of each face on its three corners."""
    triangles = arrays[f"{name}/triangles"]
    data = bpy.data.meshes.new(name)
    data.from_pydata(arrays[f"{name}/positions"].astype(np.float64).tolist(), [], triangles.tolist())
    data.update()
    # As floats: a byte attribute brings some channels back one level off (trial P4).
    paint = data.color_attributes.new(name=COLOR, type="FLOAT_COLOR", domain="CORNER")
    corners = np.ones((len(triangles), 3, 4), dtype=np.float32)
    corners[:, :, :3] = arrays[f"{name}/colors"][:, None, :] / np.float32(255.0)
    paint.data.foreach_set("color", corners.reshape(-1))
    made = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(made)
    return made


def apply_modifiers(made) -> int:
    """Make the modifiers of an object part of its mesh, all in triangles; how many it has then."""
    made.modifiers.new("Triangulate", "TRIANGULATE")
    shaped = made.evaluated_get(bpy.context.evaluated_depsgraph_get())
    data = bpy.data.meshes.new_from_object(shaped)
    before = made.data
    made.modifiers.clear()
    made.data = data
    bpy.data.meshes.remove(before)
    if any(len(polygon.vertices) != 3 for polygon in data.polygons):
        raise RuntimeError(f"{made.name} did not come out of Blender in triangles")
    return len(data.polygons)


def decimate(made, ratio: float) -> None:
    modifier = made.modifiers.new("Decimate", "DECIMATE")
    modifier.decimate_type = "COLLAPSE"
    modifier.ratio = ratio


def reduce(made, ceiling: int) -> int:
    """Smooth an object and collapse its edges down to `ceiling` triangles; how many passes."""
    smooth = made.modifiers.new("Smooth", "SMOOTH")
    smooth.factor, smooth.iterations = SMOOTH_FACTOR, SMOOTH_REPEAT
    decimate(made, min(1.0, ceiling / len(made.data.polygons)))
    count = apply_modifiers(made)
    passes = 1
    while count > ceiling and passes <= MORE_PASSES:
        # Still over: once more, by just the ratio that is missing.
        decimate(made, (ceiling - 0.5) / count)
        count = apply_modifiers(made)
        passes += 1
    return passes


def flat_faces(data, palette: np.ndarray) -> dict[str, np.ndarray]:
    """A mesh of triangles as rows per corner: its point, the normal and the colour of its face.

    Every triangle takes the colour of the palette nearest to that of its first corner, so that
    it is one colour of the palette whatever the reduction made of the colours where two meet.
    """
    count = len(data.polygons)
    points = np.zeros(len(data.vertices) * 3, dtype=np.float32)
    data.vertices.foreach_get("co", points)
    corner_vertex = np.zeros(count * 3, dtype=np.int32)
    data.loops.foreach_get("vertex_index", corner_vertex)
    positions = points.reshape(-1, 3)[corner_vertex]

    a, b, c = (positions.reshape(count, 3, 3)[:, i].astype(np.float64) for i in range(3))
    facing = np.cross(b - a, c - a)
    facing /= np.maximum(np.linalg.norm(facing, axis=1, keepdims=True), 1e-12)

    blended = np.zeros(count * 3 * 4, dtype=np.float32)
    data.color_attributes[COLOR].data.foreach_get("color", blended)
    first = blended.reshape(count, 3, 4)[:, 0, :3] * 255.0
    apart = ((first[:, None, :] - palette[None, :, :].astype(np.float32)) ** 2).sum(axis=2)
    colors = palette[np.argmin(apart, axis=1)]
    return {
        "positions": positions,
        "normals": np.repeat(facing, 3, axis=0).astype(np.float32),
        "colors": np.repeat(colors, 3, axis=0),
    }


def main(shells: str, ceilings: str, out: str) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    arrays = np.load(shells)
    with open(ceilings, encoding="utf-8") as handle:
        wanted = json.load(handle)
    written = {}
    for name, ceiling in wanted.items():
        made = add_shell(name, arrays)
        before = len(made.data.polygons)
        passes = reduce(made, int(ceiling))
        count = len(made.data.polygons)
        if count == 0:
            raise RuntimeError(f"{name} was reduced to nothing")
        # The colours a shell came in: a mesh goes back in those and no other.
        palette = np.unique(arrays[f"{name}/colors"], axis=0)
        for field, rows in flat_faces(made.data, palette).items():
            written[f"{name}/{field}"] = rows
        print(f"REDUCE {name} {before} -> {count} triangles (ceiling {ceiling}), {passes} pass(es)", flush=True)
        data = made.data
        bpy.data.objects.remove(made)
        bpy.data.meshes.remove(data)
    with open(out, "wb") as handle:
        np.savez(handle, **written)
    print(f"MESHES {len(wanted)}")
    print("GEN_OK")


main(*sys.argv[sys.argv.index("--") + 1 :])
