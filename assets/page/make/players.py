"""How to use, inside Blender, the players that rig.py leaves in <folder>/<look>.blend. One unit is one stud.

    import sys; sys.path.insert(0, r"D:/desa-studio-trabajo/tanda1/personajes")
    import players
    one = players.bring("pajamas")                      # append it to the open file, as often as needed
    players.pose(one, players.POSES["shush"], frame=1)  # degrees by joint; without `frame` it sets no key
    players.face(one, "shush", frame=1)                 # one of players.FACES
    players.finger(one, True, frame=1)                  # the finger up, only for the pose that asks for silence
    players.stand(one)                                  # its lowest point on the ground
    one["rig"].location = (3, 0, one["rig"].location.z) # it looks to +y of Blender: turn it with rotation_euler.z

The joints: Hips, Chest, Head, and with an L or an R at the end Arm, Elbow, Hand, Leg, Knee, Foot. Each turns round the
axes of the game: x right, y up, z back. A positive x swings a limb to the front. The clothes hang from the bones."""

import json
import math
from pathlib import Path

import bpy

HERE = Path(__file__).resolve().parent
_said = json.loads((HERE / "players.json").read_text(encoding="utf-8"))
FACES, POSES, LOOKS = _said["faces"], _said["poses"], _said["looks"]


def bring(look: str) -> dict:
    """Append a player: `rig` (its armature), `body`, `face`, `finger` and, if it has one, `glow`."""
    with bpy.data.libraries.load(str(HERE / f"{look}.blend"), link=False) as (there, here):
        here.collections = [look]
    made = here.collections[0]
    bpy.context.scene.collection.children.link(made)
    return {thing["part"]: thing for thing in made.objects}


def pose(one: dict, turns: dict, frame: int | None = None) -> None:
    """Every joint that `turns` does not name goes back to rest."""
    for bone in one["rig"].pose.bones:
        bone.rotation_euler = [math.radians(v) for v in turns.get(bone.name, (0, 0, 0))]
        if frame is not None:
            bone.keyframe_insert("rotation_euler", frame=frame)


def face(one: dict, name: str, frame: int | None = None) -> None:
    """Its key holds until the next one: the face changes at once, without going through those between."""
    one["face"]["face"] = FACES.index(name)
    if frame is not None:
        one["face"].keyframe_insert('["face"]', frame=frame)
        for layer in one["face"].animation_data.action.layers:
            for strip in layer.strips:
                for bag in strip.channelbags:
                    for curve in bag.fcurves:
                        if curve.data_path == '["face"]':
                            for key in curve.keyframe_points:
                                key.interpolation = "CONSTANT"
    one["face"].update_tag()


def finger(one: dict, up: bool, frame: int | None = None) -> None:
    one["finger"].hide_render = one["finger"].hide_viewport = not up
    if frame is not None:
        one["finger"].keyframe_insert("hide_render", frame=frame)
        one["finger"].keyframe_insert("hide_viewport", frame=frame)


def stand(one: dict, ground: float = 0.0) -> None:
    """Put its lowest point on the ground, in the pose it has now."""
    bpy.context.view_layer.update()
    body = one["body"].evaluated_get(bpy.context.evaluated_depsgraph_get())
    low = min((body.matrix_world @ v.co).z for v in body.data.vertices)
    one["rig"].location.z += ground - low
    bpy.context.view_layer.update()
