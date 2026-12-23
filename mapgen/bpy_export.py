"""Runs inside Blender: <meshes.npz> <stud.png> <out.glb>.

Writes the meshes the way trials P2 (spec 002) and P1 (spec 003) found that Roblox takes them: half a
turn about the vertical axis, which its importer undoes, and the vertex colours raw, with no gamma. What
glows has no texture.
"""

import sys

import bpy
import numpy as np

COLOR = "Color"


def material(name, texture):
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    nodes, link = made.node_tree.nodes, made.node_tree.links.new
    shader = nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = 0.85
    paint = nodes.new("ShaderNodeVertexColor")
    paint.layer_name = COLOR
    if texture is None:
        link(paint.outputs["Color"], shader.inputs["Base Color"])
        return made
    image, mix = nodes.new("ShaderNodeTexImage"), nodes.new("ShaderNodeMix")
    image.image = bpy.data.images.load(texture)
    mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
    mix.inputs["Factor"].default_value = 1.0
    link(image.outputs["Color"], mix.inputs["A"])
    link(paint.outputs["Color"], mix.inputs["B"])
    link(mix.outputs["Result"], shader.inputs["Base Color"])
    return made


def add(name, arrays, look):
    points = arrays[f"{name}/points"]
    data = bpy.data.meshes.new(name)
    turned = np.c_[-points[:, 0], points[:, 2], points[:, 1]]  # (-x, y, -z), then y up to z up
    data.from_pydata(turned.tolist(), [], arrays[f"{name}/triangles"].tolist())
    corner = np.empty(len(data.loops), int)
    data.loops.foreach_get("vertex_index", corner)
    data.uv_layers.new(name="UVMap").data.foreach_set("uv", arrays[f"{name}/uvs"][corner].astype("f").ravel())
    colors = np.c_[arrays[f"{name}/colors"] / 255.0, np.ones(len(points))][corner]
    paint = data.color_attributes.new(name=COLOR, type="FLOAT_COLOR", domain="CORNER")
    paint.data.foreach_set("color", colors.astype("f").ravel())
    data.color_attributes.active_color = paint
    data.materials.append(look)
    bpy.context.scene.collection.objects.link(bpy.data.objects.new(name, data))


def main(meshes, texture, out):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    arrays = np.load(meshes)
    studs, glow = material("Studs", texture), material("Glow", None)
    for name in arrays["names"]:
        add(str(name), arrays, glow if str(name).endswith("_Glow") else studs)
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_yup=True, export_vertex_color="ACTIVE")
    print("GEN_OK")


main(*sys.argv[sys.argv.index("--") + 1 :])
