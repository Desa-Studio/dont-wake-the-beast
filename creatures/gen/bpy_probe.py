"""Runs inside Blender: renders one green box, to prove Blender works headless on this machine.

Usage: blender -b --factory-startup --python bpy_probe.py -- <out.png>
"""

import sys

import bpy

SIZE = 256
BOX = (2.0, 1.0, 1.0)
GREEN = (0.2, 0.6, 0.3, 1.0)
GREY = (0.5, 0.5, 0.5, 1.0)


def use_eevee(scene) -> None:
    # The name of the engine changed between versions.
    for engine in ("BLENDER_EEVEE_NEXT", "BLENDER_EEVEE"):
        try:
            scene.render.engine = engine
            return
        except TypeError:
            continue
    raise RuntimeError("this Blender has no EEVEE engine")


def main(out: str) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    use_eevee(scene)
    scene.render.resolution_x = SIZE
    scene.render.resolution_y = SIZE
    scene.render.resolution_percentage = 100
    scene.view_settings.view_transform = "Standard"

    world = bpy.data.worlds.new("World")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = GREY
    scene.world = world

    bpy.ops.mesh.primitive_cube_add(size=1.0)
    box = bpy.context.object
    box.dimensions = BOX
    material = bpy.data.materials.new("Green")
    material.use_nodes = True
    material.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = GREEN
    box.data.materials.append(material)

    bpy.ops.object.light_add(type="SUN", rotation=(0.6, 0.2, 0.4))
    bpy.context.object.data.energy = 3.0

    bpy.ops.object.camera_add(location=(0.0, -5.0, 0.0), rotation=(1.5708, 0.0, 0.0))
    scene.camera = bpy.context.object

    scene.render.filepath = out
    scene.render.image_settings.file_format = "PNG"
    bpy.ops.render.render(write_still=True)
    print("GEN_OK")


main(sys.argv[sys.argv.index("--") + 1])
