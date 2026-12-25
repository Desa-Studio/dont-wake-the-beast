"""Runs inside Blender: paints one picture of the page of the game. <scene.json>

Points and matrices come in the axes of the game (x right, y up, the front at -z) and go to those of
Blender, z up, through TO_BLENDER. The scene says what is drawn, the lamps, the camera and the passes.
"""

import json
import math
import sys

import bpy
import numpy as np
from mathutils import Euler, Matrix, Vector

TO_BLENDER = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))


def linear(value):
    value = np.asarray(value, float)
    return np.where(value <= 0.04045, value / 12.92, ((value + 0.055) / 1.055) ** 2.4)


def tone(color):
    return (*(float(v) for v in linear([int(color[i : i + 2], 16) / 255 for i in (1, 3, 5)])), 1.0)


def matrix(rows):
    return Matrix([rows[0:4], rows[4:8], rows[8:12], rows[12:16]])


# --- materials ------------------------------------------------------------------------------------


def fresh(name):
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    return made, made.node_tree.nodes, made.node_tree.links.new


def in_haze(made, haze):
    """Fade what is far into the colour of the air."""
    if not haze:
        return made
    nodes, link = made.node_tree.nodes, made.node_tree.links.new
    output = nodes["Material Output"]
    last = output.inputs["Surface"].links[0].from_socket
    color, start, depth, most = haze
    camera, fade = nodes.new("ShaderNodeCameraData"), nodes.new("ShaderNodeMapRange")
    fade.inputs["From Min"].default_value = start
    fade.inputs["From Max"].default_value = start + depth
    fade.inputs["To Max"].default_value = most
    air, blend = nodes.new("ShaderNodeEmission"), nodes.new("ShaderNodeMixShader")
    air.inputs["Color"].default_value = tone(color)
    link(camera.outputs["View Distance"], fade.inputs["Value"])
    link(fade.outputs["Result"], blend.inputs[0])
    link(last, blend.inputs[1])
    link(air.outputs[0], blend.inputs[2])
    link(blend.outputs[0], output.inputs["Surface"])
    return made


def colored(kind, item, spec):
    """`studs` has the texture of the map, `beast` only its colours, `glow` gives light off."""
    made, nodes, link = fresh(kind)
    shader = nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = item.get("rough", 0.8)
    paint = nodes.new("ShaderNodeVertexColor")
    paint.layer_name = "Color"
    last = paint.outputs["Color"]
    if kind == "studs":
        image = nodes.new("ShaderNodeTexImage")
        image.image = bpy.data.images.load(spec["texture"], check_existing=True)
        last = multiplied(nodes, link, last, image.outputs["Color"])
    if item.get("tint"):
        flat = nodes.new("ShaderNodeRGB")
        flat.outputs[0].default_value = tone(item["tint"])
        last = multiplied(nodes, link, last, flat.outputs[0])
    link(last, shader.inputs["Base Color"])
    if kind == "glow":
        link(last, shader.inputs["Emission Color"])
        shader.inputs["Emission Strength"].default_value = item.get("strength", 2.0)
    return in_haze(made, spec.get("haze"))


def multiplied(nodes, link, a, b):
    mix = nodes.new("ShaderNodeMix")
    mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
    mix.inputs["Factor"].default_value = 1.0
    link(a, mix.inputs["A"])
    link(b, mix.inputs["B"])
    return mix.outputs["Result"]


PLAIN = {}


def plain(color, rough=0.55, emission=0.0):
    key = (color, rough, emission)
    if key not in PLAIN:
        made, nodes, _ = fresh("Plain")
        shader = nodes["Principled BSDF"]
        shader.inputs["Base Color"].default_value = tone(color)
        shader.inputs["Roughness"].default_value = rough
        if emission:
            shader.inputs["Emission Color"].default_value = tone(color)
            shader.inputs["Emission Strength"].default_value = emission
        PLAIN[key] = made
    return PLAIN[key]


def decal(path):
    made, nodes, link = fresh("Decal")
    shader = nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = 0.6
    image = nodes.new("ShaderNodeTexImage")
    image.image = bpy.data.images.load(path, check_existing=True)
    link(image.outputs["Color"], shader.inputs["Base Color"])
    link(image.outputs["Alpha"], shader.inputs["Alpha"])
    return made


def bubble_material(color):
    """Thin and clear in the middle, bright at its edge, as a bubble is."""
    made, nodes, link = fresh("Bubble")
    clear, shine, mix = (nodes.new(f"ShaderNode{k}") for k in ("BsdfTransparent", "Emission", "MixShader"))
    edge, ramp = nodes.new("ShaderNodeLayerWeight"), nodes.new("ShaderNodeMapRange")
    edge.inputs["Blend"].default_value = 0.35
    ramp.inputs["To Min"].default_value, ramp.inputs["To Max"].default_value = 0.06, 0.9
    shine.inputs["Color"].default_value = tone(color)
    shine.inputs["Strength"].default_value = 1.1
    link(edge.outputs["Facing"], ramp.inputs["Value"])
    link(ramp.outputs["Result"], mix.inputs[0])
    link(clear.outputs[0], mix.inputs[1])
    link(shine.outputs[0], mix.inputs[2])
    link(mix.outputs[0], nodes["Material Output"].inputs["Surface"])
    made.surface_render_method = "BLENDED"
    made.use_backface_culling = True
    return made


# --- meshes ---------------------------------------------------------------------------------------


def data_of(name, arrays):
    points, triangles = arrays[f"{name}/points"], arrays[f"{name}/triangles"]
    made = bpy.data.meshes.new(name)
    made.from_pydata(points.astype(float).tolist(), [], triangles.tolist())
    corner = np.empty(len(made.loops), int)
    made.loops.foreach_get("vertex_index", corner)
    if f"{name}/uvs" in arrays:
        made.uv_layers.new(name="UVMap").data.foreach_set("uv", arrays[f"{name}/uvs"][corner].astype("f").ravel())
    colors = np.c_[linear(arrays[f"{name}/colors"] / 255), np.ones(len(points))][corner]
    paint = made.color_attributes.new(name="Color", type="FLOAT_COLOR", domain="CORNER")
    paint.data.foreach_set("color", colors.astype("f").ravel())
    return made


BOXES = {}


def box(size, material, at, parent, turn=(0, 0, 0), bevel=0.09, name="Box"):
    """A box with round edges, `size` studs, its middle `at` in the axes of `parent`."""
    key = (tuple(round(v, 4) for v in size), bevel)
    if key not in BOXES:
        x, y, z = (v / 2 for v in size)
        made = bpy.data.meshes.new("Box")
        corners = [(i * x, j * y, k * z) for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)]
        faces = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
        made.from_pydata(corners, [], faces)
        made.polygons.foreach_set("use_smooth", [True] * 6)
        BOXES[key] = made
    thing = bpy.data.objects.new(name, BOXES[key].copy())
    thing.data.materials.append(material)
    bpy.context.scene.collection.objects.link(thing)
    thing.parent = parent
    thing.matrix_local = Matrix.Translation(at) @ Euler([math.radians(a) for a in turn], "ZYX").to_matrix().to_4x4()
    round_ = thing.modifiers.new("Bevel", "BEVEL")
    round_.width, round_.segments, round_.limit_method = min(bevel, min(size) * 0.45), 3, "NONE"
    round_.harden_normals = True
    return thing


def joint(parent, at, turn=(0, 0, 0), name="Joint"):
    made = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(made)
    made.parent = parent
    made.matrix_local = Matrix.Translation(at) @ Euler([math.radians(a) for a in turn], "ZYX").to_matrix().to_4x4()
    return made


# --- the player -----------------------------------------------------------------------------------

STONE = "#a3a2a5"  # the grey of the dummy: Medium stone grey
# Each piece of the R15 dummy of Roblox Studio: what it hangs from, where its joint is in that piece, where in its own,
# and its size. As they are in content/avatar/characterR15.rbxm; the right side, which the left mirrors.
RIG = (
    ("Chest", "Hips", (0, 0.2, 0), (0, -0.8, 0), (2, 1.6, 1)),
    ("ArmR", "Chest", (1, 0.563, 0), (-0.5, 0.394, 0), (1, 1.169, 1)),
    ("ElbowR", "ArmR", (0, -0.334, 0), (0, 0.259, 0), (1, 1.052, 1)),
    ("HandR", "ElbowR", (0, -0.501, 0), (0, 0.125, 0), (1, 0.3, 1)),
    ("LegR", "Hips", (0.5, -0.2, 0), (0, 0.421, 0), (1, 1.217, 1)),
    ("KneeR", "LegR", (0, -0.401, 0), (0, 0.379, 0), (1, 1.193, 1)),
    ("FootR", "KneeR", (0, -0.547, 0), (0, 0.102, 0), (1, 0.3, 1)),
)


def mirrored(point):
    return (-point[0], *point[1:])


def head_of(arrays, material, face, parent):
    """The head of the dummy, from its own mesh, and its face over the part of it that looks to the front."""
    points, triangles = arrays["dummy.head/points"], arrays["dummy.head/triangles"]
    skull = bpy.data.meshes.new("Head")
    skull.from_pydata(points.astype(float).tolist(), [], triangles.tolist())
    skull.polygons.foreach_set("use_smooth", [True] * len(triangles))
    skull.materials.append(material)
    skull.normals_split_custom_set_from_vertices(arrays["dummy.head/normals"].astype(float).tolist())
    normals = arrays["dummy.head/normals"]
    front = triangles[(normals[triangles][:, :, 2] < -0.05).all(1)]
    mask = bpy.data.meshes.new("Face")
    mask.from_pydata((points + normals * 0.006).astype(float).tolist(), [], front.tolist())
    wide, tall = 0.6, 0.6  # half of what the picture covers
    corner = np.empty(len(mask.loops), int)
    mask.loops.foreach_get("vertex_index", corner)
    # Its right is at x > 0, which is the left of who looks at it.
    uv = np.c_[0.5 - points[:, 0] / wide / 2, 0.5 + points[:, 1] / tall / 2][corner]
    mask.uv_layers.new(name="UVMap").data.foreach_set("uv", uv.astype("f").ravel())
    mask.materials.append(decal(face))
    made = []
    for name, data in (("Head", skull), ("Face", mask)):
        thing = bpy.data.objects.new(name, data)
        bpy.context.scene.collection.objects.link(thing)
        thing.parent, thing.matrix_local = parent, Matrix.Translation((0, 0.5, 0))
        made.append(thing)
    return made


def person(spec, arrays):
    """The dummy of Roblox in a pose, with its lowest point on the ground. `pose` turns its joints, in degrees: a
    positive x swings a limb to the front. L is its own left, at -x."""
    pose, stone = spec.get("pose", {}), plain(STONE, 0.6)
    root = joint(None, (0, 0, 0), name="Person")
    pieces = {"Hips": joint(root, (0, 2.2, 0), pose.get("Hips", (0, 0, 0)))}
    parts = [box((2, 0.4, 1), stone, (0, 0, 0), pieces["Hips"], bevel=0.05)]
    for name, of, there, own, size in RIG:
        both = ((name, of, there, own), (name[:-1] + "L", of[:-1] + "L" if of.endswith("R") else of, mirrored(there), mirrored(own)))
        for label, parent, at, mine in both if name.endswith("R") else both[:1]:
            turned = joint(pieces[parent], at, pose.get(label, (0, 0, 0)))
            pieces[label] = joint(turned, tuple(-v for v in mine))
            # Two pieces that overlap may not share a face, or it comes out in dark patches: each is a little thinner
            # than the one it hangs from.
            thin = 1 - 0.012 * ("Elbow" in label or "Knee" in label) - 0.024 * ("Hand" in label or "Foot" in label)
            parts.append(box((size[0] * thin, size[1], size[2] * thin), stone, (0, 0, 0), pieces[label], bevel=0.05))
    neck = joint(pieces["Chest"], (0, 0.8, 0), pose.get("Head", (0, 0, 0)))
    skull, face = head_of(arrays, stone, spec["face"], neck)
    parts.append(skull)
    bpy.context.view_layer.update()
    low = min((p.matrix_world @ Vector(c)).y for p in parts for c in p.bound_box)
    lift = Matrix.Translation((0, 0 if spec.get("floats") else -low, 0))
    root.matrix_world = TO_BLENDER @ matrix(spec["matrix"]) @ lift
    return parts + [face]


# --- the picture ----------------------------------------------------------------------------------


def aim(thing, eye, to, roll=0.0):
    eye, to = TO_BLENDER @ Vector(eye), TO_BLENDER @ Vector(to)
    thing.location = eye
    toward = (to - eye).to_track_quat("-Z", "Y").to_matrix().to_4x4()
    thing.rotation_euler = (toward @ Matrix.Rotation(math.radians(roll), 4, "Z")).to_euler()


def lamps(scene, spec):
    for lamp in spec["lamps"]:
        data = bpy.data.lights.new("Lamp", lamp["type"])
        data.energy, data.color = lamp["power"], tone(lamp["color"])[:3]
        if lamp["type"] == "SUN":
            data.angle = math.radians(lamp.get("size", 2))
        elif lamp["type"] == "AREA":
            data.size = lamp.get("size", 4)
        else:
            data.shadow_soft_size = lamp.get("size", 0.6)
        if lamp["type"] == "SPOT":
            data.spot_size, data.spot_blend = math.radians(lamp.get("angle", 45)), 0.6
        data.use_shadow = lamp.get("shadow", True)
        thing = bpy.data.objects.new("Lamp", data)
        scene.collection.objects.link(thing)
        if "euler" in lamp:
            thing.rotation_euler = [math.radians(a) for a in lamp["euler"]]
        else:
            aim(thing, lamp["at"], lamp.get("to", (0, 0, 0)))
    scene.world = bpy.data.worlds.new("Sky")
    scene.world.use_nodes = True
    nodes, link = scene.world.node_tree.nodes, scene.world.node_tree.links.new
    place, parts, ramp = (nodes.new(f"ShaderNode{k}") for k in ("TexCoord", "SeparateXYZ", "ValToRGB"))
    link(place.outputs["Generated"], parts.inputs[0])
    link(parts.outputs[2], ramp.inputs[0])
    link(ramp.outputs[0], nodes["Background"].inputs[0])
    stops = spec["sky"]
    while len(ramp.color_ramp.elements) < len(stops):
        ramp.color_ramp.elements.new(0.5)
    for stop, (where, color) in zip(ramp.color_ramp.elements, stops):
        stop.position, stop.color = where, tone(color)
    nodes["Background"].inputs[1].default_value = spec.get("air", 0.9)


def cycles(scene, samples):
    scene.render.engine = "CYCLES"
    scene.cycles.samples, scene.cycles.use_denoising = samples, True
    scene.cycles.use_adaptive_sampling = True
    scene.cycles.max_bounces, scene.cycles.transparent_max_bounces = 5, 8
    scene.cycles.sample_clamp_indirect = 4
    try:
        chosen = bpy.context.preferences.addons["cycles"].preferences
        chosen.compute_device_type = "OPTIX"
        chosen.get_devices()
        for device in chosen.devices:
            device.use = device.type == "OPTIX"
        scene.cycles.device = "GPU"
    except (TypeError, KeyError) as error:
        print("no gpu:", error)


def main(path):
    with open(path, encoding="utf-8") as file:
        spec = json.load(file)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "cycles" not in bpy.context.preferences.addons:
        bpy.ops.preferences.addon_enable(module="cycles")
    scene, arrays = bpy.context.scene, np.load(spec["meshes"])
    lamps(scene, spec)
    known, solid, glowing = {}, [], []
    for item in spec["objects"]:
        key = (item["mesh"], item["kind"], item.get("tint"), item.get("strength"), item.get("rough"))
        if key not in known:
            known[key] = data_of(item["mesh"], arrays)
            known[key].materials.append(colored(item["kind"], item, spec))
        thing = bpy.data.objects.new(item["mesh"], known[key])
        thing.matrix_world = TO_BLENDER @ matrix(item["matrix"])
        scene.collection.objects.link(thing)
        (glowing if item["kind"] == "glow" else solid).append(thing)
    for one in spec.get("people", []):
        solid += person(one, arrays)
    bubbles = []
    for ball in spec.get("bubbles", []):
        bpy.ops.mesh.primitive_uv_sphere_add(radius=ball["radius"], segments=64, ring_count=32)
        thing = bpy.context.object
        thing.location = TO_BLENDER @ Vector(ball["at"])
        thing.data.polygons.foreach_set("use_smooth", [True] * len(thing.data.polygons))
        thing.data.materials.append(bubble_material(ball.get("color", "#dff4ff")))
        thing.visible_shadow = False
        bubbles.append(thing)
    camera = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    scene.collection.objects.link(camera)
    scene.camera, camera.data.clip_end, camera.data.lens = camera, 5000, spec["camera"]["lens"]
    camera.data.sensor_fit, camera.data.shift_x = "HORIZONTAL", spec["camera"].get("shift", 0)
    aim(camera, spec["camera"]["eye"], spec["camera"]["to"], spec["camera"].get("roll", 0))
    focus = spec["camera"].get("focus")
    if focus:
        camera.data.dof.use_dof = True
        camera.data.dof.focus_distance, camera.data.dof.aperture_fstop = focus
    scene.render.resolution_x, scene.render.resolution_y = spec["size"]
    scene.render.film_transparent = spec.get("clear", False)
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = spec.get("view", "Standard")
    if spec.get("samples"):
        cycles(scene, spec["samples"])
    else:
        scene.render.engine = "BLENDER_EEVEE"
        scene.eevee.taa_render_samples = 24
    scene.render.filepath = spec["out"]
    bpy.ops.render.render(write_still=True)
    if spec.get("glow_out"):
        # Only what gives light off, with the rest in black before it: the page blurs it for the halo.
        dark = plain("#000000", 1.0)
        for thing in solid:
            for slot in thing.material_slots:
                slot.link = "OBJECT"
                slot.material = dark
        for thing in bubbles:
            thing.hide_render = True
        for thing in scene.collection.objects:
            if thing.type == "LIGHT":
                thing.hide_render = True
        scene.world.node_tree.nodes["Background"].inputs[1].default_value = 0
        scene.render.engine, scene.eevee.taa_render_samples = "BLENDER_EEVEE", 8
        scene.render.film_transparent = False
        scene.render.filepath = spec["glow_out"]
        bpy.ops.render.render(write_still=True)
    print("GEN_OK")


main(sys.argv[sys.argv.index("--") + 1])
