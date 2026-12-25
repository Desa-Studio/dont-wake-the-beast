"""Runs inside Blender: gives the takes of moves.py to the player and to what they carry. The set, the lamps and the player with a loose cap and
ears are those of inv-herramientas, copied to v2/escena; the finger and the faces are of L1.
blender -b --factory-startup --python play.py -- try      checks that Blender agrees with the numbers and paints a few frames, small"""

import math
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Matrix, Vector

HERE, STAGE = Path(__file__).resolve().parent, Path("D:/desa-studio-trabajo/tanda1/v2/escena")
sys.dont_write_bytecode = True
sys.path[:0] = [str(HERE), str(STAGE / "make")]
import lib  # noqa: E402
import moves as m  # noqa: E402
from hero import Hero  # noqa: E402


def matrix(turn: np.ndarray, spot) -> Matrix:
    return Matrix.Translation(spot) @ Matrix(turn.tolist()).to_4x4()


class Actor(Hero):
    def __init__(self, name="Hero"):
        super().__init__(str(STAGE / "faces/calm.png"), "stars", name)
        self.root.rotation_mode, self.faces = "ZYX", {}
        data, a = bpy.data.meshes.new("Finger"), np.load(STAGE / "finger.npz")
        data.from_pydata(a["points"].astype(float).tolist(), [], np.arange(len(a["points"])).reshape(-1, 3).tolist())
        data.materials.append(lib.plain("#f6c79b", 0.5))
        self.finger = lib.add("Finger", data, self.pieces["HandR"])
        self.load = lib.add("Load")
        self.load.rotation_mode = "ZYX"

    def play(self, take: m.Take, first: int, at=(0.0, 0.0), yaw=0.0) -> range:
        """Keys the whole take from the frame `first`, starting at (x, z) and walking to where `yaw` says."""
        way = m.turned((0, yaw, 0))
        spins, spots = way @ m.turned(take.spin), take.root @ way.T + (at[0], 0, at[1])
        for i, row in enumerate(take.rows):
            frame = first + i
            self.pose(dict(zip(m.JOINTS, map(tuple, row))))
            self.root.location, self.root.rotation_euler = spots[i], Matrix(spins[i].tolist()).to_euler("ZYX")
            self.key(frame)
            self.finger.hide_render = not take.finger[i]
            self.finger.keyframe_insert("hide_render", frame=frame)
            self.faces[frame] = take.face[i]
            if take.load is not None:
                self.load.location = way @ take.load[i, :3] + (at[0], 0, at[1])
                self.load.rotation_euler = Matrix((way @ m.turned(take.load[i, 3:])).tolist()).to_euler("ZYX")
                self.load.keyframe_insert("location", frame=frame), self.load.keyframe_insert("rotation_euler", frame=frame)
        frames = range(first, first + len(take.rows))
        self.loose(list(frames), m.FPS)
        return frames

    def carry(self, beast: lib.Beast, scale: float):
        """The beast hangs from the load by the middle of its belly."""
        low = np.array([v.co for v in lib.data_of("beast.sleep").vertices])
        middle = (low.min(0) + low.max(0)) / 2
        beast.root.parent, beast.root.matrix_parent_inverse = self.load, Matrix()
        beast.root.matrix_local = Matrix.Scale(scale, 4) @ Matrix.Translation((-middle[0], 0, -middle[2]))

    def frame_of(self, frame: int, path: str):
        lib.G.scene.frame_set(frame)
        self.wear(str(STAGE / f"faces/{self.faces[frame]}.png"))
        lib.render(path)


def agree(actor: Actor, take: m.Take, frames: range) -> float:
    """How far, in studs, the pieces of Blender are from those of the numbers."""
    made, worst = take.pieces(), 0.0
    for i in range(0, len(frames), 5):
        lib.G.scene.frame_set(frames[i])
        for joint, piece in actor.pieces.items():
            spot = lib.G.game.matrix_world.inverted() @ piece.matrix_world.translation
            worst = max(worst, (spot - Vector(made[joint][1][i])).length)
    return worst


def attempt():
    out = STAGE / "try"
    out.mkdir(exist_ok=True)
    for name, scale in (("lift", 0.8), ("shush", 0), ("sneak_cradle", 0.46), ("flee", 0)):
        lib.start()
        lib.Set(rough=0.62)
        lib.quality((480, 270), 16)
        lib.sky([(0, "#d9efff"), (0.4, "#4fa8f0")])
        lib.lamp("SUN", (0, 40, 0), 3.2, "#fff0d8", to=(12, 0, -20))
        actor, take = Actor(), m.TAKES[name]()
        frames = actor.play(take, 1)
        print("AGREES" if (far := agree(actor, take, frames)) < 0.01 else "DIFFERS", name, round(far, 4), flush=True)
        # Everything is judged at the origin, and only then goes to the meadow.
        ground = lib.add("Meadow", None, None, lib.at(x=0, z=-112))
        for thing in (actor.root, actor.load):
            thing.parent = ground
        if scale:
            actor.carry(lib.Beast(Matrix()), scale)
        for share in (0.0, 0.35, 0.5, 0.75, 1.0):
            frame = frames[round(share * (len(frames) - 1))]
            middle = Vector(take.root[frame - 1]) + Vector((0, 0, -112))
            lib.shoot(middle + Vector((-9, 5, -11)), Vector((middle.x, 3.6, middle.z)), 32)
            actor.frame_of(frame, str(out / f"{name}-{share:.2f}.png"))
    print("TRY_DONE")


if __name__ == "__main__" and "try" in sys.argv:
    attempt()
