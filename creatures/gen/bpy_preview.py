"""Runs inside Blender: paints every shot of a preview job.

Usage: blender -b --factory-startup --python bpy_preview.py -- <job.json>

The job lists the pieces (an .npz with their reduced meshes, in studs from each bone's pivot) and
the shots: for each, where the camera is, the 4 x 4 matrix of every piece, what is hidden, where
else the pieces are painted and the file to write. Our space is Y-up with the front at -z;
Blender's is Z-up, so every matrix and point goes through TO_BLENDER.

A piece is painted with flat faces, each of the one colour its corners carry, and no image over
them.
"""

import json
import math
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

# (x, y, z) -> (x, -z, y): a turn, not a mirror.
TO_BLENDER = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))
# The light every surface gets from all around; the sun adds the shading.
AMBIENT = (1.0, 1.0, 1.0, 1.0)
AMBIENT_STRENGTH = 0.3
GREY = (0.26, 0.26, 0.28, 1.0)
FIGURE = (0.50, 0.56, 0.66, 1.0)
BUBBLE = (0.82, 0.93, 1.0, 1.0)
GROUND = (0.50, 0.52, 0.46, 1.0)
CAMERA_DISTANCE = 60.0
COLOR = "Color"
# How much of its own colour a piece that glows gives off, on top of the light it takes.
GLOW_STRENGTH = 0.55


def use_eevee(scene) -> None:
    for engine in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
        try:
            scene.render.engine = engine
            return
        except TypeError:
            continue
    raise RuntimeError("this Blender has no EEVEE engine")


def plain(name: str, color, emission: float = 0.0):
    material = bpy.data.materials.new(name)
    material.use_nodes = True
    shader = material.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = color
    shader.inputs["Roughness"].default_value = 0.85
    if emission:
        shader.inputs["Emission Color"].default_value = color
        shader.inputs["Emission Strength"].default_value = emission
    return material


def painted(glow: bool):
    """The colour of the vertex and no image; a piece that glows also gives off that colour."""
    material = bpy.data.materials.new("Glow" if glow else "Painted")
    material.use_nodes = True
    nodes, links = material.node_tree.nodes, material.node_tree.links
    shader = nodes["Principled BSDF"]
    shader.inputs["Roughness"].default_value = 0.85
    paint = nodes.new("ShaderNodeVertexColor")
    paint.layer_name = COLOR
    links.new(paint.outputs["Color"], shader.inputs["Base Color"])
    if glow:
        links.new(paint.outputs["Color"], shader.inputs["Emission Color"])
        shader.inputs["Emission Strength"].default_value = GLOW_STRENGTH
    return material


def add_piece(name: str, arrays, material):
    faces = arrays[f"{name}/triangles"]
    data = bpy.data.meshes.new(name)
    data.from_pydata(arrays[f"{name}/positions"].astype(np.float64).tolist(), [], faces.tolist())
    data.update()
    # Flat faces: every triangle is lit whole, by how it is turned to the light.
    data.polygons.foreach_set("use_smooth", np.zeros(len(data.polygons), dtype=bool))
    # The palette is sRGB and Blender shades in linear light: without this step every colour
    # comes out pale. (The export keeps the bytes as they are, because Roblox reads them raw.)
    encoded = arrays[f"{name}/colors"].astype(np.float32) / 255.0
    colors = np.where(encoded > 0.04045, ((encoded + 0.055) / 1.055) ** 2.4, encoded / 12.92)
    # As floats: a byte attribute brings some channels back one level off (trial P4).
    paint = data.color_attributes.new(name=COLOR, type="FLOAT_COLOR", domain="CORNER")
    corner_vertex = np.zeros(len(data.loops), dtype=np.int32)
    data.loops.foreach_get("vertex_index", corner_vertex)
    corners = np.ones((len(corner_vertex), 4), dtype=np.float32)
    corners[:, :3] = colors[corner_vertex]
    paint.data.foreach_set("color", corners.reshape(-1))
    data.color_attributes.active_color = paint
    data.materials.append(material)
    piece = bpy.data.objects.new(name, data)
    bpy.context.scene.collection.objects.link(piece)
    return piece


def add_box(name: str, size, at, material, parent):
    bpy.ops.mesh.primitive_cube_add(size=1.0)
    box = bpy.context.object
    box.name = name
    box.scale = size
    box.location = at
    box.data.materials.append(material)
    box.parent = parent
    return box


def add_figure(height: float, material):
    """A character of blocks, standing on the origin, `height` studs tall."""
    unit = height / 5.0
    root = bpy.data.objects.new("Figure", None)
    bpy.context.scene.collection.objects.link(root)
    for side in (-1, 1):
        add_box("Leg", (0.9 * unit, 0.9 * unit, 2 * unit), (0.5 * side * unit, 0, 1 * unit), material, root)
        add_box("Arm", (0.9 * unit, 0.9 * unit, 2 * unit), (1.5 * side * unit, 0, 3 * unit), material, root)
    add_box("Torso", (2 * unit, 1 * unit, 2 * unit), (0, 0, 3 * unit), material, root)
    add_box("Head", (1.2 * unit, 1.2 * unit, 1 * unit), (0, 0, 4.5 * unit), material, root)
    return root


def show(thing, shown: bool) -> None:
    thing.hide_render = not shown
    for child in thing.children:
        child.hide_render = not shown


def matrix(rows) -> Matrix:
    """A matrix from its 16 numbers, row by row."""
    return Matrix([rows[0:4], rows[4:8], rows[8:12], rows[12:16]])


def main(job_path: str) -> None:
    with open(job_path, encoding="utf-8") as handle:
        job = json.load(handle)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    use_eevee(scene)
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    # A clear film: the sheet lays each frame on its own background.
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    try:
        scene.eevee.taa_render_samples = 16
    except AttributeError:
        pass
    # In megabytes. Blender keeps 512 for the shadows, whatever the scene: one creature under one sun
    # is the same picture with 16, and several previews run at once on this PC.
    scene.eevee.shadow_pool_size = "16"
    print(f"SHADOW_POOL {scene.eevee.shadow_pool_size}")

    world = bpy.data.worlds.new("World")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = AMBIENT
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = AMBIENT_STRENGTH
    scene.world = world

    arrays = np.load(job["npz"])
    grey = plain("Grey", GREY)
    materials = {False: grey, True: grey}
    if not job["grey"]:
        materials = {False: painted(False), True: painted(True)}
    pieces = {}
    for name in (str(n) for n in arrays["names"]):
        pieces[name] = add_piece(name, arrays, materials[name in job["glow"]])

    figure = add_figure(job["figure_height"], plain("Figure", FIGURE))
    bpy.ops.mesh.primitive_uv_sphere_add(radius=1.0, segments=20, ring_count=10)
    bubble = bpy.context.object
    bubble.data.materials.append(plain("Bubble", BUBBLE, emission=0.25))
    for face in bubble.data.polygons:
        face.use_smooth = True

    # A round ground, so that a creature that floats or sinks shows it.
    bpy.ops.mesh.primitive_circle_add(vertices=48, radius=1.0, fill_type="NGON")
    ground = bpy.context.object
    ground.data.materials.append(plain("Ground", GROUND))

    camera_data = bpy.data.cameras.new("Camera")
    camera_data.type = "ORTHO"
    camera_data.clip_end = 4.0 * CAMERA_DISTANCE
    camera = bpy.data.objects.new("Camera", camera_data)
    scene.collection.objects.link(camera)
    scene.camera = camera
    sun_data = bpy.data.lights.new("Sun", "SUN")
    sun_data.energy = 3.6
    # No cast shadows: the pieces of a creature meet face to face, and the sun leaks through
    # those seams as bright specks. The shape reads from how each face is turned to the light.
    sun_data.use_shadow = False
    sun = bpy.data.objects.new("Sun", sun_data)
    scene.collection.objects.link(sun)

    for shot in job["shots"]:
        for name, piece in pieces.items():
            piece.matrix_world = TO_BLENDER @ matrix(shot["pose"][name])
            show(piece, name not in shot["hidden"])
        # The copies are of this shot only, and share the meshes of the pieces.
        copies = []
        for rows in shot.get("copies", []):
            for name in (name for name in pieces if name not in shot["hidden"]):
                copy = pieces[name].copy()
                copy.matrix_world = TO_BLENDER @ matrix(rows) @ matrix(shot["pose"][name])
                scene.collection.objects.link(copy)
                copies.append(copy)
        show(figure, shot["figure"])
        figure.location = TO_BLENDER @ Vector(shot["figure_at"])
        radius = shot.get("ground", 0.0)
        show(ground, radius > 0)
        if radius > 0:
            centre = shot["target"]
            ground.location = TO_BLENDER @ Vector((centre[0], 0.0, centre[2]))
            ground.scale = (radius, radius, 1.0)
        show(bubble, shot["bubble"] is not None)
        if shot["bubble"] is not None:
            x, y, z, radius = shot["bubble"]
            bubble.location = TO_BLENDER @ Vector((x, y, z))
            bubble.scale = (radius, radius, radius)

        yaw, pitch = math.radians(shot["yaw"]), math.radians(shot["pitch"])
        target = Vector(shot["target"])
        away = Vector((math.sin(yaw) * math.cos(pitch), math.sin(pitch), -math.cos(yaw) * math.cos(pitch)))
        right = Vector((-math.cos(yaw), 0.0, -math.sin(yaw)))
        eye = TO_BLENDER @ (target + away * CAMERA_DISTANCE)
        aim = TO_BLENDER @ target
        camera.location = eye
        camera.rotation_euler = (aim - eye).to_track_quat("-Z", "Y").to_euler()
        camera_data.ortho_scale = 2.0 * shot["half"]
        # The sun comes from over the viewer's left shoulder, so every view is lit alike.
        # High and well to the side, so that top, front and flank each take their own tone.
        lamp = TO_BLENDER @ (target + (away * 0.9 + Vector((0, 0.9, 0)) + right * 0.6) * CAMERA_DISTANCE)
        sun.rotation_euler = (aim - lamp).to_track_quat("-Z", "Y").to_euler()

        scene.render.resolution_x = scene.render.resolution_y = int(shot["size"])
        scene.render.filepath = shot["out"]
        bpy.ops.render.render(write_still=True)
        for copy in copies:
            bpy.data.objects.remove(copy)

    print(f"SHOTS {len(job['shots'])}")
    print("GEN_OK")


main(sys.argv[sys.argv.index("--") + 1])
