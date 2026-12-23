"""Trial P1 (throwaway), inside Blender: <pieces.npz> <stud.png> <out.glb> <preview.png>.

Writes the .glb the way trial P2 of spec 002 found Roblox wants it: half a turn about the vertical
axis and the vertex colours stored raw. The stud texture multiplies them.
"""
import sys

import bpy
import numpy as np
from mathutils import Vector


def material_of(stud_png):
    material = bpy.data.materials.new("Studs")
    material.use_nodes = True
    nodes, links = material.node_tree.nodes, material.node_tree.links
    shader = nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = 0.85
    image, paint, mix = (nodes.new(f"ShaderNode{k}") for k in ("TexImage", "VertexColor", "Mix"))
    image.image = bpy.data.images.load(stud_png)
    paint.layer_name = "Color"
    mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
    mix.inputs["Factor"].default_value = 1.0
    links.new(image.outputs["Color"], mix.inputs["A"])
    links.new(paint.outputs["Color"], mix.inputs["B"])
    links.new(mix.outputs["Result"], shader.inputs["Base Color"])
    return material


def add(name, arrays, material):
    data = bpy.data.meshes.new(name)
    points = [(-x, z, y) for x, y, z in arrays[f"{name}/positions"].tolist()]
    data.from_pydata(points, [], arrays[f"{name}/triangles"].tolist())
    corner = np.empty(len(data.loops), int)
    data.loops.foreach_get("vertex_index", corner)
    data.uv_layers.new(name="UVMap").data.foreach_set("uv", arrays[f"{name}/uvs"][corner].astype("f").ravel())
    colors = np.c_[arrays[f"{name}/colors"] / 255.0, np.ones(len(points))][corner]
    paint = data.color_attributes.new(name="Color", type="FLOAT_COLOR", domain="CORNER")
    paint.data.foreach_set("color", colors.astype("f").ravel())
    data.color_attributes.active_color = paint
    data.materials.append(material)
    piece = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(piece)
    return piece


def main(npz, stud_png, glb, preview):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    arrays = np.load(npz)
    material = material_of(stud_png)
    pieces = {str(n): add(str(n), arrays, material) for n in arrays["names"]}
    bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", export_yup=True, export_vertex_color="ACTIVE")
    pieces["Roof"].location = (-24, 0, 0)
    scene = bpy.context.scene
    scene.world = bpy.data.worlds.new("Sky")
    scene.world.use_nodes = True
    sky = scene.world.node_tree.nodes["Background"]
    sky.inputs[0].default_value, sky.inputs[1].default_value = (0.55, 0.72, 0.95, 1), 0.8
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    sun.data.energy, sun.rotation_euler = 3, (0.7, 0.15, 2.6)
    camera = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    camera.data.lens = 40
    camera.location = (-26, 58, 40)
    camera.rotation_euler = (Vector((-11, 0, 12)) - camera.location).to_track_quat("-Z", "Y").to_euler()
    for item in (sun, camera):
        scene.collection.objects.link(item)
    scene.camera, scene.render.engine = camera, "BLENDER_EEVEE"
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x, scene.render.resolution_y = 1200, 800
    scene.render.filepath = preview
    bpy.ops.render.render(write_still=True)
    print("GEN_OK")


main(*sys.argv[sys.argv.index("--") + 1 :])
