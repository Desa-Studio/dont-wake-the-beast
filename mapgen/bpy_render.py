"""Runs inside Blender: paints the shots of a scene file. <scene.json>

The file names an .npz of meshes, the texture, where each mesh goes and the cameras. Points are ours
(x east, y up, z to the plots); Blender has z up, so (x, y, z) goes to (x, -z, y).
"""

import json
import math
import sys

import bpy
import numpy as np
from mathutils import Vector


def linear(value):
    value = np.asarray(value, float)
    return np.where(value <= 0.04045, value / 12.92, ((value + 0.055) / 1.055) ** 2.4)


def tone(color):
    return linear([int(color[i : i + 2], 16) / 255 for i in (1, 3, 5)])


def material(texture, glows, tint, haze):
    made = bpy.data.materials.new("Glow" if glows else "Studs")
    made.use_nodes = True
    nodes, link = made.node_tree.nodes, made.node_tree.links.new
    shader, output = nodes["Principled BSDF"], nodes["Material Output"]
    shader.inputs["Roughness"].default_value = 0.85
    paint = nodes.new("ShaderNodeVertexColor")
    paint.layer_name = "Color"
    if glows:
        link(paint.outputs["Color"], shader.inputs["Base Color"])
        link(paint.outputs["Color"], shader.inputs["Emission Color"])
        shader.inputs["Emission Strength"].default_value = 2.0
        return made
    image = nodes.new("ShaderNodeTexImage")
    image.image = bpy.data.images.load(texture, check_existing=True)
    last = image.outputs["Color"]
    for factor in (paint.outputs["Color"], tint):
        if factor is None:
            continue
        mix = nodes.new("ShaderNodeMix")
        mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
        mix.inputs["Factor"].default_value = 1.0
        link(last, mix.inputs["A"])
        if factor is tint:
            mix.inputs["B"].default_value = (*tone(tint), 1)
        else:
            link(factor, mix.inputs["B"])
        last = mix.outputs["Result"]
    link(last, shader.inputs["Base Color"])
    if haze:
        color, start, depth, most = haze
        camera, fade = nodes.new("ShaderNodeCameraData"), nodes.new("ShaderNodeMapRange")
        fade.inputs["From Min"].default_value = start
        fade.inputs["From Max"].default_value = start + depth
        fade.inputs["To Max"].default_value = most
        air, blend = nodes.new("ShaderNodeEmission"), nodes.new("ShaderNodeMixShader")
        air.inputs["Color"].default_value = (*tone(color), 1)
        link(camera.outputs["View Distance"], fade.inputs["Value"])
        link(fade.outputs["Result"], blend.inputs[0])
        link(shader.outputs[0], blend.inputs[1])
        link(air.outputs[0], blend.inputs[2])
        link(blend.outputs[0], output.inputs["Surface"])
    return made


def data_of(name, arrays):
    points = arrays[f"{name}/points"]
    triangles = arrays[f"{name}/triangles"]
    made = bpy.data.meshes.new(name)
    made.from_pydata(np.c_[points[:, 0], -points[:, 2], points[:, 1]].tolist(), [], triangles.tolist())
    corner = np.empty(len(made.loops), int)
    made.loops.foreach_get("vertex_index", corner)
    made.uv_layers.new(name="UVMap").data.foreach_set("uv", arrays[f"{name}/uvs"][corner].astype("f").ravel())
    colors = np.c_[linear(arrays[f"{name}/colors"] / 255), np.ones(len(points))][corner]
    paint = made.color_attributes.new(name="Color", type="FLOAT_COLOR", domain="CORNER")
    paint.data.foreach_set("color", colors.astype("f").ravel())
    return made


def light(scene, spec):
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    sun.data.energy, sun.data.angle, sun.data.color = spec["power"], 0.03, spec["color"]
    sun.rotation_euler = [math.radians(a) for a in spec["turn"]]
    scene.collection.objects.link(sun)
    scene.world = bpy.data.worlds.new("Sky")
    scene.world.use_nodes = True
    nodes, link = scene.world.node_tree.nodes, scene.world.node_tree.links.new
    place, parts, ramp = (nodes.new(f"ShaderNode{k}") for k in ("TexCoord", "SeparateXYZ", "ValToRGB"))
    link(place.outputs["Generated"], parts.inputs[0])
    link(parts.outputs[2], ramp.inputs[0])
    link(ramp.outputs[0], nodes["Background"].inputs[0])
    for stop, color in zip(ramp.color_ramp.elements, spec["sky"]):
        stop.color = (*tone(color), 1)
    ramp.color_ramp.elements[1].position = 0.45
    nodes["Background"].inputs[1].default_value = spec["air"]


def main(path):
    with open(path, encoding="utf-8") as file:
        spec = json.load(file)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene, arrays = bpy.context.scene, np.load(spec["meshes"])
    light(scene, spec["light"])
    known, placed = {}, []
    for item in spec["places"]:
        key = (item["mesh"], item.get("tint"))
        if key not in known:
            data = data_of(item["mesh"], arrays)
            glows = item["mesh"].endswith("/glow")
            data.materials.append(material(spec["texture"], glows, item.get("tint"), spec.get("haze")))
            known[key] = data
        thing = bpy.data.objects.new(item["mesh"], known[key])
        x, y, z = item["at"]
        thing.location = (x, -z, y)
        thing.rotation_euler = (0, 0, item.get("turn", 0) * math.pi / 2)
        thing.scale = (item.get("scale", 1),) * 3
        scene.collection.objects.link(thing)
        placed.append((thing, item.get("shot")))
    camera = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    camera.data.clip_end = 5000
    scene.collection.objects.link(camera)
    scene.camera, scene.render.engine = camera, "BLENDER_EEVEE"
    scene.eevee.taa_render_samples = 16
    scene.view_settings.view_transform = "Standard"
    for shot in spec["shots"]:
        for thing, only in placed:
            thing.hide_render = only is not None and only != shot["name"]
        (x, y, z), (tx, ty, tz) = shot["eye"], shot["to"]
        camera.location = (x, -z, y)
        camera.data.lens = shot["lens"]
        toward = Vector((tx, -tz, ty)) - camera.location
        camera.rotation_euler = toward.to_track_quat("-Z", "Y").to_euler()
        scene.render.resolution_x, scene.render.resolution_y = shot.get("size", (1600, 900))
        scene.render.filepath = shot["file"]
        bpy.ops.render.render(write_still=True)
    print("GEN_OK")


main(sys.argv[sys.argv.index("--") + 1])
