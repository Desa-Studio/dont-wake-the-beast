"""Runs inside Blender: turns the meshes of an .npz into a .glb that Roblox can import.

Usage: blender -b --factory-startup --python bpy_export.py -- <in.npz> <out.glb>

The .npz holds `names` and, for every mesh named there, `<name>/positions`, `<name>/colors` and
`<name>/triangles`: the reduced meshes that were approved, each where it goes in the model. They
come with three corners of its own for every triangle, so no two faces share a vertex and each
one is flat in the file, with the normal of its face: Roblox shows them so (trial P4).

Our meshes are Y-up with the front at -z; Blender is Z-up, and the exporter turns it back.

Two things come from trial P2 (specs/002-generador-de-criaturas/trials/P2-camino-a-roblox.md):
- Roblox's importer turns a .glb half a turn about the vertical axis, so the model is written
  already turned: its front leaves here at +z and arrives at -z, as LookVector.
- Roblox shows the vertex colours as they are stored, with no gamma step, so the palette's bytes
  are stored as they are.

The colour is in the vertices and nowhere else: the file has no image, so no UVs either, and a
piece arrives in Roblox without a texture (trial P4).
"""

import sys

import bpy
import numpy as np

COLOR = "Color"


def painted():
    """One material for every piece: the colour of the vertex, and no image."""
    material = bpy.data.materials.new("Painted")
    material.use_nodes = True
    nodes, links = material.node_tree.nodes, material.node_tree.links
    shader = nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = 0.8
    paint = nodes.new("ShaderNodeVertexColor")
    paint.layer_name = COLOR
    links.new(paint.outputs["Color"], shader.inputs["Base Color"])
    return material


def add_piece(name: str, arrays, material) -> None:
    positions = arrays[f"{name}/positions"]
    # Half a turn about the vertical axis, (x, y, z) -> (-x, y, -z), then Y-up -> Z-up.
    points = [(float(-x), float(z), float(y)) for x, y, z in positions]
    faces = [tuple(int(i) for i in tri) for tri in arrays[f"{name}/triangles"]]
    data = bpy.data.meshes.new(name)
    data.from_pydata(points, [], faces)
    data.update()

    colors = arrays[f"{name}/colors"].astype(np.float32) / 255.0
    # Stored raw, and as floats, so that the file carries the bytes of the palette: a byte
    # attribute brings some channels back one level off (trial P4).
    paint = data.color_attributes.new(name=COLOR, type="FLOAT_COLOR", domain="CORNER")
    for loop in data.loops:
        r, g, b = (float(c) for c in colors[loop.vertex_index])
        paint.data[loop.index].color = (r, g, b, 1.0)
    data.color_attributes.active_color = paint
    data.materials.append(material)

    piece = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(piece)


def main(npz: str, glb: str) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    arrays = np.load(npz)
    material = painted()
    names = [str(name) for name in arrays["names"]]
    for name in names:
        add_piece(name, arrays, material)
    options = dict(filepath=glb, export_format="GLB", export_yup=True, export_apply=True)
    try:
        bpy.ops.export_scene.gltf(**options, export_vertex_color="ACTIVE")
    except TypeError:
        bpy.ops.export_scene.gltf(**options)
    print(f"PIECES {len(names)}")
    print("GEN_OK")


main(*sys.argv[sys.argv.index("--") + 1 :])
