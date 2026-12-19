"""Runs inside Blender: one object per style, each with its own finish, painted from two sides.

Usage: blender -b --factory-startup --python styles_bpy.py -- <job.json>
"""

import json
import math
import sys

import bpy
import numpy as np
from mathutils import Vector

GREY = (0.26, 0.26, 0.28, 1.0)
CAMERA_DISTANCE = 60.0


def to_blender(points):
    """(x, y, z) -> (x, -z, y): our space is Y-up with the front at -z."""
    return np.stack([points[:, 0], -points[:, 2], points[:, 1]], axis=1)


def use_eevee(scene):
    for engine in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
        try:
            scene.render.engine = engine
            return
        except TypeError:
            continue
    raise RuntimeError("no EEVEE")


def material(name, grey, roughness, tile=None, glow=False, tint=1.0, bump=0.0):
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    nodes, links = made.node_tree.nodes, made.node_tree.links
    shader = nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = roughness
    if grey:
        shader.inputs["Base Color"].default_value = GREY
    else:
        paint = nodes.new("ShaderNodeVertexColor")
        paint.layer_name = "Color"
        source = paint.outputs["Color"]
        if tile:
            image = nodes.new("ShaderNodeTexImage")
            image.image = bpy.data.images.load(tile, check_existing=True)
            mix = nodes.new("ShaderNodeMix")
            mix.data_type = "RGBA"
            mix.blend_type = "MULTIPLY"
            mix.inputs["Factor"].default_value = 1.0
            links.new(image.outputs["Color"], mix.inputs["A"])
            links.new(paint.outputs["Color"], mix.inputs["B"])
            source = mix.outputs["Result"]
        links.new(source, shader.inputs["Base Color"])
        if glow:
            links.new(paint.outputs["Color"], shader.inputs["Emission Color"])
            shader.inputs["Emission Strength"].default_value = 0.55
    if bump > 0:
        noise = nodes.new("ShaderNodeTexNoise")
        noise.inputs["Scale"].default_value = 55.0
        noise.inputs["Detail"].default_value = 6.0
        height = nodes.new("ShaderNodeBump")
        height.inputs["Strength"].default_value = bump
        links.new(noise.outputs["Fac"], height.inputs["Height"])
        links.new(height.outputs["Normal"], shader.inputs["Normal"])
    return made


def add_mesh(name, arrays, grey, finish, tile):
    verts = to_blender(arrays[f"{name}/verts"].astype(np.float64))
    quads = arrays[f"{name}/quads"]
    data = bpy.data.meshes.new(name)
    data.from_pydata(verts.tolist(), [], quads.tolist())
    data.update()
    encoded = arrays[f"{name}/colors"].astype(np.float32) / 255.0
    linear = np.where(encoded > 0.04045, ((encoded + 0.055) / 1.055) ** 2.4, encoded / 12.92)
    paint = data.color_attributes.new(name="Color", type="BYTE_COLOR", domain="CORNER")
    per_corner = np.repeat(np.concatenate([linear, np.ones((len(linear), 1), np.float32)], axis=1), 4, axis=0)
    paint.data.foreach_set("color", per_corner.reshape(-1))
    uv = data.uv_layers.new(name="UVMap")
    uv.data.foreach_set("uv", np.tile(np.asarray([0, 0, 1, 0, 1, 1, 0, 1], np.float32), len(quads)))
    data.materials.append(material(f"{name}", grey, finish["roughness"], tile if finish.get("studs") else None,
                                   bump=finish.get("bump", 0.0)))
    data.materials.append(material(f"{name}_glow", grey, finish["roughness"],
                                   tile if finish.get("studs") else None, glow=True))
    data.polygons.foreach_set("material_index", arrays[f"{name}/glow"].astype(np.int32))
    made = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(made)
    return made


def finish_object(made, finish, side):
    bpy.context.view_layer.objects.active = made
    for other in bpy.context.scene.objects:
        other.select_set(other is made)
    faces = len(made.data.polygons)
    if finish.get("relax"):
        smooth = made.modifiers.new("Relax", "SMOOTH")
        smooth.factor = 0.5
        smooth.iterations = finish["relax"]
    if finish.get("fur"):
        for scale, strength in ((0.07, finish["fur"]), (0.5, finish["fur"] * 1.6)):
            texture = bpy.data.textures.new(f"fur{scale}", "CLOUDS")
            texture.noise_scale = scale
            texture.noise_depth = 3
            displace = made.modifiers.new(f"Fur{scale}", "DISPLACE")
            displace.texture = texture
            displace.strength = strength
            displace.mid_level = 0.5
    if finish.get("triangles"):
        decimate = made.modifiers.new("Decimate", "DECIMATE")
        decimate.ratio = min(1.0, finish["triangles"] / (2.0 * faces))
    if finish.get("subdivide"):
        subdivide = made.modifiers.new("Subdivide", "SUBSURF")
        subdivide.levels = subdivide.render_levels = finish["subdivide"]
    if finish.get("bevel"):
        bevel = made.modifiers.new("Bevel", "BEVEL")
        bevel.width = finish["bevel"]
        bevel.segments = 2
    for modifier in list(made.modifiers):
        bpy.ops.object.modifier_apply(modifier=modifier.name)
    shade = finish.get("shade", "flat")
    if shade == "smooth":
        bpy.ops.object.shade_smooth()
    elif shade == "angle":
        try:
            bpy.ops.object.shade_auto_smooth(angle=math.radians(finish.get("angle", 32.0)))
        except Exception:
            bpy.ops.object.shade_smooth()
    else:
        bpy.ops.object.shade_flat()
    # Standing on the ground, whatever the variant did to its legs.
    lowest = min((made.matrix_world @ v.co).z for v in made.data.vertices)
    made.location.z -= lowest
    made.data.calc_loop_triangles()
    return len(made.data.loop_triangles)


FINISHES = {
    "blocks": {"roughness": 0.45, "bevel": 0.02, "shade": "flat"},
    "voxel": {"roughness": 0.85, "studs": True, "shade": "flat"},
    "lowpoly": {"roughness": 0.9, "relax": 6, "triangles": 1500, "shade": "flat"},
    "cartoon": {"roughness": 0.4, "relax": 8, "triangles": 8000, "shade": "smooth"},
    "stylized": {"roughness": 0.7, "relax": 5, "triangles": 6000, "shade": "angle", "angle": 28.0},
    "realistic": {"roughness": 0.8, "relax": 4, "fur": 0.035, "triangles": 60000, "shade": "smooth", "bump": 0.5},
}


def main(job_path):
    with open(job_path, encoding="utf-8") as handle:
        job = json.load(handle)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    use_eevee(scene)
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    try:
        scene.eevee.taa_render_samples = 24
    except AttributeError:
        pass
    world = bpy.data.worlds.new("World")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (1, 1, 1, 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.3
    scene.world = world

    arrays = np.load(job["npz"])
    objects, stats = {}, {}
    for key, finish in job.get("finishes", FINISHES).items():
        objects[key] = add_mesh(key, arrays, job["grey"], finish, job["tile"])
        stats[key] = finish_object(objects[key], finish, job["side"])
        print("STYLE", key, stats[key], flush=True)
    with open(job["stats"], "w", encoding="utf-8") as handle:
        json.dump(stats, handle)

    camera_data = bpy.data.cameras.new("Camera")
    camera_data.type = "ORTHO"
    camera_data.clip_end = 4.0 * CAMERA_DISTANCE
    camera = bpy.data.objects.new("Camera", camera_data)
    scene.collection.objects.link(camera)
    scene.camera = camera
    sun_data = bpy.data.lights.new("Sun", "SUN")
    sun_data.energy = 3.6
    sun_data.use_shadow = False
    sun = bpy.data.objects.new("Sun", sun_data)
    scene.collection.objects.link(sun)

    def blender_point(p):
        return Vector((p[0], -p[2], p[1]))

    for shot in job["shots"]:
        for key, made in objects.items():
            made.hide_render = key != shot["style"]
        yaw, pitch = math.radians(shot["yaw"]), math.radians(shot["pitch"])
        target = Vector(job["target"])
        away = Vector((math.sin(yaw) * math.cos(pitch), math.sin(pitch), -math.cos(yaw) * math.cos(pitch)))
        right = Vector((-math.cos(yaw), 0.0, -math.sin(yaw)))
        eye = blender_point(target + away * CAMERA_DISTANCE)
        aim = blender_point(target)
        camera.location = eye
        camera.rotation_euler = (aim - eye).to_track_quat("-Z", "Y").to_euler()
        camera_data.ortho_scale = 2.0 * job["half"]
        lamp = blender_point(target + (away * 0.9 + Vector((0, 0.9, 0)) + right * 0.6) * CAMERA_DISTANCE)
        sun.rotation_euler = (aim - lamp).to_track_quat("-Z", "Y").to_euler()
        scene.render.resolution_x = scene.render.resolution_y = int(job["size"])
        scene.render.filepath = shot["out"]
        bpy.ops.render.render(write_still=True)
    print("GEN_OK")


main(sys.argv[sys.argv.index("--") + 1])
