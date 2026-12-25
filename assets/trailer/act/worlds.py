"""Runs inside Blender: the run through the five worlds, by day. A beat for each; the same picture and the same step in all of them, so that only the
world, its weather and the beast change. Shots 16 to 20 of the script of the dandelion, and D14 of the approved one, which has a sixth: they are chased.
blender -b --factory-startup --python worlds.py -- <folder> <width> <samples> <a|b> [look | shots...]     W1 to W5, and W6 only in `a`"""

import json
import math
import os
import sys
import time

import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import moves as m  # noqa: E402
from play import STAGE, Actor, lib  # noqa: E402
from lib import G, lamp, shoot, sky  # noqa: E402

WORLDS = {"W1": "meadow", "W2": "swamp", "W3": "canyon", "W4": "frost", "W5": "volcano", "W6": "volcano"}
FACES = {"a": ("effort", "alert", "slowly", "effort", "panic", "panic"), "b": ("effort", "alert", "slowly", "frozen", "crosseyed")}
# What falls: how many, its colour, how long and how wide, and how fast it goes (across, up and towards us, in studs a second).
WEATHER = {
    "swamp": (420, "#cfe9ff", 0.9, 0.035, (-7, -46, 0)), "canyon": (420, "#ffd58a", 0.5, 0.07, (52, -7, 4)),
    "frost": (520, "#ffffff", 0.15, 0.15, (15, -11, 6)), "volcano": (300, "#3a3034", 0.17, 0.13, (4, -6, 3)),
}  # fmt: skip


class World:
    def __init__(self, shot: str, story: str):
        self.shot, self.name, self.chased = shot, WORLDS[shot], shot == "W6"
        lib.start()
        more = np.load(STAGE / f"worlds/{self.name}.npz")
        G.arrays = {**{k: G.arrays[k] for k in G.arrays.files if k.startswith(("dummy.", "beast."))}, **{k: more[k] for k in more.files}}
        self.info = json.loads((STAGE / f"worlds/{self.name}.json").read_text(encoding="utf-8"))
        G.info = {**G.info, "objects": self.info["objects"]}
        G.scene.frame_start, G.scene.frame_end = 1, 40
        lib.Set(tuple(self.info["haze"]), rough=0.75)
        light = self.info["light"]
        sky([(0, light["sky"][0]), (0.4, light["sky"][1])], light["air"])
        sun = lamp("SUN", (0, 0, 0), light["power"], "#" + "".join(f"{round(255 * v):02x}" for v in light["color"]), size=2)
        sun.parent, sun.rotation_mode = None, "XYZ"  # the turn of the sheets of the map is in the axes of Blender
        sun.location, sun.rotation_euler = (0, 0, 0), [math.radians(v) for v in light["turn"]]
        self.actor, self.x, self.z = Actor(), *self.info["spot"]
        self.take = m.TAKES["chased" if self.chased else "run"]()
        self.take.face = [FACES[story][int(shot[1]) - 1]] * len(self.take.t)
        self.frames = self.actor.play(self.take, 1, (self.x, self.z), 180)
        if self.chased:
            self.hunter()
        else:
            self.beast("load", self.actor.load, self.info["scale"])
        if story == "b":
            {"meadow": self.barefoot, "swamp": self.friend, "frost": self.icicle, "volcano": self.smoke}.get(self.name, lambda: None)()
        if self.name in WEATHER:
            self.weather(*WEATHER[self.name])
        p = Vector((self.x, 0, self.z))
        lamp("AREA", tuple(p + Vector((-4, 5.5, 14))), 900, "#fff2e0", to=tuple(p + Vector((0, 4.4, 2))), size=4, volume=0)
        lamp("AREA", tuple(p + Vector((5, 9, -9))), 1300, light["sky"][0], to=tuple(p + Vector((0, 5, 2))), size=4, volume=0)

    def beast(self, key, parent, scale):
        points = G.arrays[f"{key}/points"]
        low, high = points.min(0), points.max(0)
        place = Matrix.Scale(scale, 4) @ Matrix.Translation((-(low[0] + high[0]) / 2, -low[1], -(low[2] + high[2]) / 2))
        for part, material in ((key, lib.painted("beast", 0.62)), (f"{key}.glow", lib.painted("glow", 0.5, 1.6))):
            if f"{part}/points" in G.arrays:
                data = lib.data_of(part)
                data.materials.append(material)
                lib.add(part, data, parent, place)

    def hunter(self):
        """The Thundernap, awake, a few steps behind."""
        from night import Awake

        self.awake = Awake(lib.painted("beast", 0.6), lib.painted("glow", 0.5, 1.8, "#a4ccff"))
        first = int(1.2 * m.BEAT * m.FPS) + 5  # by then she runs
        for i, t in enumerate(self.take.t):
            self.awake.root.location, self.awake.root.rotation_euler = (self.x - 4.7, m.GROUND, self.z - 7.0 + 6.4 * t), (0, math.pi, 0)
            self.awake.root.scale = (1.25,) * 3
            self.awake.root.keyframe_insert("location", frame=1 + i), self.awake.root.keyframe_insert("rotation_euler", frame=1 + i)
            for piece, pose in zip(self.awake.pieces, self.awake.poses[first + i]):
                piece.location, piece.rotation_quaternion, _ = Matrix(pose.tolist()).decompose()
                piece.keyframe_insert("location", frame=1 + i), piece.keyframe_insert("rotation_quaternion", frame=1 + i)

    # --- what each world does to them, only in the script of the dandelion --------------------------------------
    def barefoot(self):
        """The slipper stayed where she threw them."""
        foot = self.actor.pieces["FootR"]
        for thing in foot.children_recursive:
            thing.hide_render = True
        lib.box((0.86, 0.3, 1.1), lib.plain("#f6c79b", 0.5), (0, 0, -0.06), foot, bevel=0.12, name="Foot")

    def icicle(self):
        head = self.actor.pieces["Head"]
        for k, (size, y) in enumerate(((0.15, -0.16), (0.1, -0.3), (0.05, -0.42))):
            lib.box((size, 0.16, size), lib.plain("#c8f2ff", 0.12, 0.25), (0, y, -0.67), head, bevel=0.02, name=f"Icicle{k}")

    def smoke(self):
        """The tip of the cap is on fire, or nearly: puffs that stay behind."""
        grey = lib.plain("#5d5862", 1.0)
        for k in range(9):
            puff = lib.ball(1.0, grey, (0, 0, 0), detail=2, smooth=False, name="Puff")
            for i, f in enumerate(self.frames):
                age = (i / m.FPS * 1.8 + k / 9) % 1
                G.scene.frame_set(f)
                tip = self.actor.spot(self.actor.crown) + Vector((-1.0, 0.1 + 1.7 * age, -0.3 - 2.0 * age))
                puff.location, puff.scale = tip, (0.09 + 0.3 * age,) * 3
                puff.keyframe_insert("location", frame=f), puff.keyframe_insert("scale", frame=f)

    def friend(self):
        a = np.load(STAGE / "worlds/friend.npz")
        self.mates, face = [], lib.decal(str(STAGE / "worlds/friend.png"))
        for part, material in (("cloth", lib.painted("beast", 0.8)), ("glow", lib.painted("glow", 0.5, 1.4)), ("face", face)):
            if f"{part}/colors" not in a.files:
                continue
            made = []
            for i in range(len(self.frames)):
                G.arrays |= {f"friend{part}{i}/{k}": a[f"{part}/{k}"] for k in ("colors", "uvs", "triangles") if f"{part}/{k}" in a.files}
                G.arrays[f"friend{part}{i}/points"] = a[f"{part}/points{i}"]
                data = lib.data_of(f"friend{part}{i}")
                data.materials.append(material)
                made.append(data)
            self.mates.append((lib.add(f"Friend{part}", made[0]), made))
        self.mate_load = lib.add("FriendLoad")
        self.beast("friend", self.mate_load, self.info["friend"])
        self.mate_hands = a["hands"]

    def follow(self, i: int, way: float):
        """Who runs behind goes at the same pace."""
        if hasattr(self, "mates"):
            where = Matrix.Translation((self.x - 7.4, 0, self.z - 6.5 + way)) @ Matrix.Rotation(math.pi - 0.06, 4, "Y")
            for thing, made in self.mates:
                thing.data, thing.matrix_local = made[i], where
            self.mate_load.matrix_local = Matrix.Translation((self.x - 7.4, float(self.mate_hands[i]), self.z - 6.0 + way)) @ Matrix.Rotation(-math.pi / 2, 4, "Y")

    def weather(self, count, tone, long, wide, speed):
        """One mesh for all of it, in a box as long as the beat takes it to cross: it only has to move."""
        rng, way = np.random.default_rng(5), Vector(speed)
        ahead, side = way.normalized(), way.normalized().cross(Vector((0, 0, 1))).normalized()
        travel = way * m.BEAT
        points, faces = [], []
        for i in range(count):
            c = Vector((self.x + rng.uniform(-13, 13), rng.uniform(-1, 13), self.z + rng.uniform(-9, 6.5))) - travel * rng.uniform(-0.1, 1.1)
            points += [tuple(c + ahead * a * long / 2 + side * b * wide / 2) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            faces.append(tuple(range(4 * i, 4 * i + 4)))
        data = bpy.data.meshes.new("Weather")
        data.from_pydata(points, [], faces)
        data.materials.append(lib.plain(tone, 1.0, 0.0 if self.name == "volcano" else 0.6))
        thing = lib.add("Weather", data)
        thing.visible_shadow = False
        for i, f in enumerate(self.frames):
            thing.location = way * (i / m.FPS)
            thing.keyframe_insert("location", frame=f)

    def camera(self):
        """It goes back as they come, at their mean pace: they are always at the same place and size."""
        far = self.take.root[0, 2] - self.take.root[-1, 2]
        n = len(self.frames) - 1
        for i in range(-1, n + 2):
            way = far * i / n
            eye = Vector((self.x, 3.4, self.z + 12.5 + way))
            shoot(eye, Vector((self.x, 4.9, self.z + way)), 24, 0, 12.0, 2.8, self.frames[0] + i)
        return far / n


def main(folder, width, samples, story, *wanted):
    look, probe, wanted = "look" in wanted, "probe" in wanted, [w for w in wanted if w not in ("look", "probe")]
    os.makedirs(folder, exist_ok=True)
    for shot in WORLDS:
        if (shot == "W6" and story == "b") or (wanted and shot not in wanted):
            continue
        began = time.time()
        world = World(shot, story)
        pace = world.camera()
        lib.quality((int(width), int(width) * 9 // 16), int(samples), "AgX", "AgX - Punchy", exposure=0.7, blur=0.5, volume=False)
        count = round(m.BEAT * m.FPS * int(shot[1])) - round(m.BEAT * m.FPS * (int(shot[1]) - 1))
        for i in [count // 2] if look else (count // 2, count // 2 + 1) if probe else range(count):
            path = f"{folder}/{shot}-{i:03d}.png"
            if not os.path.exists(path):
                since = time.time()
                world.follow(i, pace * i)
                world.actor.frame_of(world.frames[i], path)
                print("FRAME", shot, i, round(time.time() - since, 1), "s", flush=True)
        print("SHOT", shot, world.name, world.info["beast"], count, "frames", round(time.time() - began), "s", flush=True)
    print("NIGHT_DONE worlds", flush=True)


if __name__ == "__main__":
    main(*sys.argv[sys.argv.index("--") + 1 :])
