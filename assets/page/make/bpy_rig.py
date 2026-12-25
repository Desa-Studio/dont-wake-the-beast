"""Runs inside Blender: builds the .blend of each player and tries it as somebody else would. <folder>"""

import json
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector

FOLDER = Path(sys.argv[sys.argv.index("--") + 1])
SPEC = json.loads((FOLDER / "make" / "rig.json").read_text(encoding="utf-8"))
TO_BLENDER = np.array(((1, 0, 0), (0, 0, -1), (0, 1, 0)), float)


def linear(value):
    return np.where(value <= 0.04045, value / 12.92, ((value + 0.055) / 1.055) ** 2.4)


def material(name, atlas=None, glow=0.0):
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    nodes, link = made.node_tree.nodes, made.node_tree.links.new
    shader = nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = 0.6
    if not atlas:
        paint = nodes.new("ShaderNodeVertexColor")
        paint.layer_name = "Color"
        link(paint.outputs["Color"], shader.inputs["Base Color"])
        if glow:
            link(paint.outputs["Color"], shader.inputs["Emission Color"])
            shader.inputs["Emission Strength"].default_value = glow
        return made

    # The picture has room for sixteen faces, four in a row: the number `face` of the object says which one shows.
    def sum_of(kind, a, b):
        node = nodes.new("ShaderNodeMath")
        node.operation = kind
        for socket, value in zip(node.inputs, (a, b)):
            if isinstance(value, (int, float)):
                socket.default_value = value
            else:
                link(value, socket)
        return node.outputs[0]

    which, uv, parts, spot = (nodes.new(f"ShaderNode{k}") for k in ("Attribute", "UVMap", "SeparateXYZ", "CombineXYZ"))
    which.attribute_type, which.attribute_name = "OBJECT", "face"
    number = sum_of("FLOOR", sum_of("ADD", which.outputs["Fac"], 0.5), 0)
    link(uv.outputs["UV"], parts.inputs[0])
    row = sum_of("FLOOR", sum_of("DIVIDE", number, 4), 0)
    column = sum_of("SUBTRACT", number, sum_of("MULTIPLY", row, 4))
    link(sum_of("DIVIDE", sum_of("ADD", parts.outputs[0], column), 4), spot.inputs[0])
    link(sum_of("DIVIDE", sum_of("ADD", parts.outputs[1], sum_of("SUBTRACT", 3, row)), 4), spot.inputs[1])
    image = nodes.new("ShaderNodeTexImage")
    image.image = bpy.data.images.load(atlas)
    image.image.pack()
    link(spot.outputs[0], image.inputs["Vector"])
    link(image.outputs["Color"], shader.inputs["Base Color"])
    link(image.outputs["Alpha"], shader.inputs["Alpha"])
    return made


def built(look, spec):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    arrays, home = np.load(FOLDER / "make" / f"{look}.npz"), bpy.data.collections.new(look)
    bpy.context.scene.collection.children.link(home)
    rig = bpy.data.objects.new(f"{look}.rig", bpy.data.armatures.new(look))
    rig["part"] = "rig"
    home.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for name, parent, joint in SPEC["bones"]:
        bone = rig.data.edit_bones.new(name)
        bone.head = Vector(TO_BLENDER @ joint)
        bone.tail = bone.head + Vector((0, 0, 0.4))
        bone.align_roll(Vector((0, -1, 0)))  # so its axes are those of the game
        if parent:
            bone.parent = rig.data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    for bone in rig.pose.bones:
        bone.rotation_mode = "ZYX"
    rig.show_in_front = True
    for part in spec["parts"]:
        points = arrays[f"{part}/points"] @ TO_BLENDER.T
        mesh = bpy.data.meshes.new(f"{look}.{part}")
        mesh.from_pydata(points.tolist(), [], np.arange(len(points)).reshape(-1, 3).tolist())
        paint = mesh.color_attributes.new(name="Color", type="FLOAT_COLOR", domain="CORNER")
        paint.data.foreach_set("color", np.c_[linear(arrays[f"{part}/colors"] / 255), np.ones(len(points))].astype("f").ravel())
        if f"{part}/uvs" in arrays:
            mesh.uv_layers.new(name="UVMap").data.foreach_set("uv", arrays[f"{part}/uvs"].astype("f").ravel())
        mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
        mesh.normals_split_custom_set_from_vertices((arrays[f"{part}/normals"] @ TO_BLENDER.T).tolist())
        mesh.materials.append(material(f"{look}.{part}", spec["atlas"] if part == "face" else None, 4.0 if part == "glow" else 0))
        thing = bpy.data.objects.new(f"{look}.{part}", mesh)
        thing["part"], thing.parent = part, rig
        home.objects.link(thing)
        of = arrays[f"{part}/bones"]
        for k in np.unique(of):
            thing.vertex_groups.new(name=SPEC["bones"][k][0]).add(np.flatnonzero(of == k).tolist(), 1.0, "REPLACE")
        thing.modifiers.new("Rig", "ARMATURE").object = rig
        if part == "face":
            thing["face"] = 0
            thing.id_properties_ui("face").update(min=0, max=len(SPEC["faces"]) - 1, description=", ".join(f"{k} {n}" for k, n in enumerate(SPEC["faces"])))
        if part == "finger":
            thing.hide_render = thing.hide_viewport = True
    bpy.ops.wm.save_as_mainfile(filepath=str(FOLDER / f"{look}.blend"), compress=True)


def seen(thing):
    now = thing.evaluated_get(bpy.context.evaluated_depsgraph_get())
    points = np.empty(len(now.data.vertices) * 3)
    now.data.vertices.foreach_get("co", points)
    turn = np.array(now.matrix_world)
    return points.reshape(-1, 3) @ turn[:3, :3].T + turn[:3, 3]


def tried():
    """In an empty file, with only what players.py offers: every look with every face, and two poses to compare."""
    sys.path.insert(0, str(FOLDER))
    import players

    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene, poses, wide = bpy.context.scene, {}, len(players.FACES)
    for row, look in enumerate(players.LOOKS):
        one = players.bring(look)
        for name, turns in players.POSES.items():
            players.pose(one, turns), players.finger(one, name == "shush"), players.stand(one)
            poses |= {f"{look}/{name}/{part}": seen(thing) for part, thing in one.items() if part != "rig" and (part != "finger" or name == "shush")}
        for thing in one.values():
            thing.hide_render = True
        # Keys: a face and a pose for each frame of its row.
        for k, face in enumerate(players.FACES):
            frame = row * wide + k + 1
            players.pose(one, players.POSES["shush" if face == "shush" else "scared" if face == "panic" else "calm"], frame)
            players.face(one, face, frame), players.finger(one, face == "shush", frame)
            one["rig"].location.z = 0
        for thing in one.values():
            if thing["part"] not in ("rig", "finger"):
                for frame, hidden in ((0, True), (row * wide + 1, False), ((row + 1) * wide + 1, True)):
                    thing.hide_render = hidden
                    thing.keyframe_insert("hide_render", frame=frame)
        one["finger"].hide_render = True
        one["finger"].keyframe_insert("hide_render", frame=0), one["finger"].keyframe_insert("hide_render", frame=(row + 1) * wide + 1)
    far = players.bring(players.LOOKS[0])
    players.face(far, "calm", 1), players.face(far, "joy", 21)
    scene.frame_set(11)
    poses["between"] = np.array(far["face"]["face"])
    for thing in far.values():
        thing.hide_render = True
    np.savez(FOLDER / "make" / "tried.npz", **poses)
    camera = bpy.data.objects.new("Camera", bpy.data.cameras.new("Camera"))
    scene.collection.objects.link(camera)
    scene.camera, camera.data.lens, camera.location = camera, 75, (-2.6, 16, 5.2)
    camera.rotation_euler = (Vector((0, 0, 4.3)) - camera.location).to_track_quat("-Z", "Y").to_euler()
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    sun.data.energy, sun.rotation_euler = 3.2, (-0.8, -0.3, 0)
    scene.collection.objects.link(sun)
    scene.world = bpy.data.worlds.new("Sky")
    scene.world.use_nodes = True
    scene.world.node_tree.nodes["Background"].inputs[0].default_value = (0.35, 0.55, 0.8, 1)
    scene.render.engine, scene.eevee.taa_render_samples = "BLENDER_EEVEE", 16
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x = scene.render.resolution_y = 300
    for frame in range(1, wide * len(players.LOOKS) + 1):
        scene.frame_set(frame)
        scene.render.filepath = str(FOLDER / "make" / f"frame-{frame:02d}.png")
        bpy.ops.render.render(write_still=True)


for each, said in SPEC["looks"].items():
    built(each, said)
tried()
print("GEN_OK")
