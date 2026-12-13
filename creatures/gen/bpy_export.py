"""Runs inside Blender: turns the meshes of an .npz into a .glb that Roblox can import.

Usage: blender -b --factory-startup --python bpy_export.py -- <in.npz> <out.glb> <stud.png>

Our meshes are Y-up with the front at -z; Blender is Z-up, and the exporter turns it back.

Two things come from trial P2 (specs/002-generador-de-criaturas/trials/P2-camino-a-roblox.md):
- Roblox's importer turns a .glb half a turn about the vertical axis, so the model is written
  already turned: its front leaves here at +z and arrives at -z, as LookVector.
- Roblox shows the vertex colours as they are stored, with no gamma step, so the palette's bytes
  are stored as they are.
"""

import sys

import bpy
import numpy as np


def material_of(stud_png: str):
    """The stud tile times the brick's colour."""
    material = bpy.data.materials.new("Bricks")
    material.use_nodes = True
    nodes, links = material.node_tree.nodes, material.node_tree.links
    shader = nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = 0.8
    image = nodes.new("ShaderNodeTexImage")
    image.image = bpy.data.images.load(stud_png)
    tint = nodes.new("ShaderNodeVertexColor")
    tint.layer_name = "Color"
    mix = nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.blend_type = "MULTIPLY"
    mix.inputs["Factor"].default_value = 1.0
    links.new(image.outputs["Color"], mix.inputs["A"])
    links.new(tint.outputs["Color"], mix.inputs["B"])
    links.new(mix.outputs["Result"], shader.inputs["Base Color"])
    return material


def add_piece(name: str, arrays, material) -> None:
    positions = arrays[f"{name}/positions"]
    # Half a turn about the vertical axis, (x, y, z) -> (-x, y, -z), then Y-up -> Z-up.
    points = [(float(-x), float(z), float(y)) for x, y, z in positions]
    faces = [tuple(int(i) for i in tri) for tri in arrays[f"{name}/triangles"]]
    data = bpy.data.meshes.new(name)
    data.from_pydata(points, [], faces)
    data.update()

    uv_layer = data.uv_layers.new(name="UVMap")
    uvs = arrays[f"{name}/uvs"]
    colors = arrays[f"{name}/colors"].astype(np.float32) / 255.0
    paint = data.color_attributes.new(name="Color", type="BYTE_COLOR", domain="CORNER")
    for loop in data.loops:
        vertex = loop.vertex_index
        uv_layer.data[loop.index].uv = (float(uvs[vertex][0]), float(uvs[vertex][1]))
        r, g, b = (float(c) for c in colors[vertex])
        # Stored raw, so that the file carries the bytes of the palette.
        paint.data[loop.index].color = (r, g, b, 1.0)
    data.color_attributes.active_color = paint
    data.materials.append(material)

    piece = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(piece)


def main(npz: str, glb: str, stud_png: str) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    arrays = np.load(npz)
    material = material_of(stud_png)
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
