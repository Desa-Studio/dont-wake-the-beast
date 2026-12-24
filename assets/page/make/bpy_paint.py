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
HEAD = 1.34  # studs a side: a little over what Roblox draws, so that the face reads in small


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


def person(spec):
    """A character of round blocks. `pose` turns its joints, in degrees: a positive x swings a limb to the
    front, and L is its own left, at -x... of who looks at its back. Its lowest point is put on the ground."""
    look, pose = spec["look"], spec.get("pose", {})
    skin, top, pants, shoes = (plain(look[k]) for k in ("skin", "top", "pants", "shoes"))
    trim, sole, hair = plain(look["trim"]), plain(look.get("sole", "#f4f1ea")), plain(look["hair"], 0.75)
    root = joint(None, (0, 0, 0), name="Person")
    hips = joint(root, (0, 2, 0), pose.get("Hips", (0, 0, 0)))
    chest = joint(hips, (0, 0.35, 0), pose.get("Chest", (0, 0, 0)))
    parts = [
        box((1.9, 0.5, 1.0), pants, (0, 0.2, 0), hips),
        box((2.0, 1.65, 1.08), top, (0, 0.82, 0), chest, bevel=0.14),
        box((2.06, 0.24, 1.14), trim, (0, 0.12, 0), chest),
        # The pocket of the hoodie and its strings.
        box((1.15, 0.5, 0.1), trim, (0, 0.52, -0.55), chest, bevel=0.05),
        box((0.09, 0.42, 0.07), sole, (-0.24, 1.18, -0.57), chest, bevel=0.03),
        box((0.09, 0.42, 0.07), sole, (0.24, 1.18, -0.57), chest, bevel=0.03),
        # The hood, down on the back.
        box((1.5, 0.55, 0.6), top, (0, 1.5, 0.52), chest, (-14, 0, 0), bevel=0.2),
    ]
    neck = joint(chest, (0, 1.66, 0), pose.get("Head", (0, 0, 0)))
    parts.append(box((HEAD, HEAD * 0.98, HEAD), skin, (0, HEAD / 2, 0), neck, bevel=0.2))
    face = bpy.data.meshes.new("Face")
    s = HEAD * 0.47
    face.from_pydata([(s, -s, 0), (-s, -s, 0), (-s, s, 0), (s, s, 0)], [], [(0, 1, 2, 3)])
    # Seen from the front its right is at -x... the picture is drawn as the viewer sees it.
    face.uv_layers.new(name="UVMap").data.foreach_set("uv", [0, 0, 1, 0, 1, 1, 0, 1])
    face.materials.append(decal(spec["face"]))
    shown = bpy.data.objects.new("Face", face)
    bpy.context.scene.collection.objects.link(shown)
    shown.parent = neck
    shown.matrix_local = Matrix.Translation((0, HEAD / 2, -HEAD / 2 - 0.012))
    for size, at, turn in HAIR[look.get("cut", "tufts")]:
        parts.append(box(size, hair, at, neck, turn, bevel=0.12))
    if look.get("band"):
        band = plain(look["band"])
        parts.append(box((HEAD + 0.12, 0.24, HEAD + 0.12), band, (0, HEAD * 0.86, 0), neck, bevel=0.06))
    for side, hand in (("L", -1), ("R", 1)):
        shoulder = joint(chest, (hand * 1.02, 1.42, 0), pose.get(f"Arm{side}", (0, 0, 0)))
        middle = hand * 0.42
        parts.append(box((0.86, 1.05, 0.9), top, (middle, -0.36, 0), shoulder, bevel=0.14))
        elbow = joint(shoulder, (middle, -0.8, 0), pose.get(f"Elbow{side}", (0, 0, 0)))
        more = pose.get("Reach", 0)  # studs the forearms stretch to go round a beast
        parts.append(box((0.84, 0.72 + more, 0.86), top, (0, -0.24 - more / 2, 0), elbow, bevel=0.14))
        parts.append(box((0.9, 0.2, 0.92), trim, (0, -0.58 - more, 0), elbow, bevel=0.06))
        wrist = joint(elbow, (0, -0.68 - more, 0), pose.get(f"Hand{side}", (0, 0, 0)))
        parts.append(box((0.7, 0.5, 0.72), skin, (0, -0.24, 0), wrist, bevel=0.14))
        if pose.get(f"Point{side}"):
            parts.append(box((0.22, 0.62, 0.24), skin, (0, -0.72, -0.2), wrist, bevel=0.08))
        thigh = joint(hips, (hand * 0.5, 0.05, 0), pose.get(f"Leg{side}", (0, 0, 0)))
        parts.append(box((0.92, 1.1, 0.96), pants, (0, -0.45, 0), thigh, bevel=0.12))
        knee = joint(thigh, (0, -0.95, 0), pose.get(f"Knee{side}", (0, 0, 0)))
        parts.append(box((0.84, 0.8, 0.86), skin if look.get("shorts") else pants, (0, -0.32, 0), knee, bevel=0.12))
        parts.append(box((0.88, 0.2, 0.9), sole, (0, -0.62, 0), knee, bevel=0.05))
        ankle = joint(knee, (0, -0.72, 0.1), pose.get(f"Foot{side}", (0, 0, 0)))
        parts.append(box((0.92, 0.36, 1.3), shoes, (0, -0.12, -0.24), ankle, bevel=0.13))
        parts.append(box((0.96, 0.12, 1.36), sole, (0, -0.3, -0.24), ankle, bevel=0.05))
    if look.get("pack"):
        pack = plain(look["pack"])
        parts.append(box((1.5, 1.5, 0.7), pack, (0, 0.75, 0.86), chest, bevel=0.2))
        parts.append(box((1.1, 0.6, 0.25), trim, (0, 0.45, 1.25), chest, bevel=0.1))
    bpy.context.view_layer.update()
    low = min((p.matrix_world @ Vector(c)).y for p in parts for c in p.bound_box)
    lift = Matrix.Translation((0, 0 if spec.get("floats") else -low, 0))
    root.matrix_world = TO_BLENDER @ matrix(spec["matrix"]) @ lift
    return parts + [shown]


T = HEAD  # the top of the head
HAIR = {
    "tufts": [
        ((T + 0.1, 0.34, T + 0.12), (0, T - 0.02, 0.03), (0, 0, 0)),
        ((T + 0.1, 0.9, 0.36), (0, T - 0.45, T / 2 - 0.1), (0, 0, 0)),
        ((0.44, 0.56, 0.24), (-0.48, T - 0.14, -T / 2 - 0.02), (0, 0, 12)),
        ((0.44, 0.4, 0.24), (-0.1, T - 0.06, -T / 2 - 0.05), (0, 0, -10)),
        ((0.5, 0.48, 0.24), (0.38, T - 0.1, -T / 2 - 0.03), (0, 0, -18)),
        ((0.56, 0.5, 0.5), (-0.4, T + 0.2, -0.36), (22, 0, 22)),
        ((0.6, 0.62, 0.5), (0.08, T + 0.28, -0.38), (28, 0, -8)),
        ((0.5, 0.46, 0.46), (0.48, T + 0.16, -0.2), (14, 0, -30)),
        ((0.56, 0.54, 0.5), (-0.24, T + 0.26, 0.22), (-14, 0, 14)),
        ((0.54, 0.46, 0.5), (0.3, T + 0.22, 0.34), (-22, 0, -16)),
        ((0.16, 0.5, 0.44), (-T / 2 - 0.02, T - 0.36, 0.16), (0, 0, 0)),
        ((0.16, 0.5, 0.44), (T / 2 + 0.02, T - 0.36, 0.16), (0, 0, 0)),
    ],
    "tail": [
        ((T + 0.1, 0.34, T + 0.12), (0, T - 0.02, 0.03), (0, 0, 0)),
        ((T + 0.1, 1.05, 0.36), (0, T - 0.52, T / 2 - 0.1), (0, 0, 0)),
        ((0.9, 0.34, 0.22), (0.2, T - 0.12, -T / 2 - 0.03), (0, 0, -16)),
        ((0.42, 0.42, 0.22), (-0.48, T - 0.12, -T / 2 - 0.02), (0, 0, 20)),
        ((0.16, 0.86, 0.34), (-T / 2 - 0.02, T - 0.5, -0.2), (0, 0, 0)),
        ((0.16, 0.86, 0.34), (T / 2 + 0.02, T - 0.5, -0.2), (0, 0, 0)),
        ((0.62, 0.62, 0.6), (0, T + 0.12, T / 2 + 0.24), (-20, 0, 0)),
        ((0.52, 1.2, 0.48), (0, T - 0.56, T / 2 + 0.62), (-22, 0, 0)),
    ],
}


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
        solid += person(one)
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
