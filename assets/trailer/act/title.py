"""Runs inside Blender: the shot of the title, the same in both scripts (D19 and T27). The Giant sneezes, the wave sweeps the map and them with it, and
what is left is a quiet night with leaves coming down. Without the words: those are a layer of finish.py, so the name can change without painting again.
blender -b --factory-startup --python title.py -- <folder> <width> <samples> [look | probe]"""

import math
import os
import sys
import time

import numpy as np
from mathutils import Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import moves as m  # noqa: E402
import night as n  # noqa: E402
from night import G, drift, lamp, lib, shoot, soft  # noqa: E402

BEATS, FIRST = 5.0, 821
HITS = (1.0, 1.5, 2.0)  # when each word lands: the camera feels them (finish.py has the same)
NOSE = Vector((-93.0, 10.5, -222.0))
LEAVES = ("#6fbf3f", "#a5d348", "#e8b04a", "#ff9ec4")


def blown() -> m.Take:
    """Away with the wind: arms and legs open, turning over and over."""
    t = m.clock(BEATS)
    star = m.stance((8, 0, 0), (12, 0, 0), (-10, 0, 0), (34, -30, 34), (-10, -50, 34), (40, 40), **m.AFRAID)
    other = m.stance((-6, 0, 0), (-8, 0, 0), (8, 0, 0), (-14, -40, 30), (40, -20, 30), (40, 40), **m.AFRAID)
    rows = m.between([(k * 0.4, star if k % 2 == 0 else other) for k in range(int(BEATS / 0.4) + 2)], t)
    spin = np.stack([-250 * t, 40 * np.sin(t * 2), 90 * t], 1)
    u = np.clip(t / 1.9, 0, 1.3)
    root = np.stack([10 * u, 6 + 36 * u - 9 * u * u, -58 * u], 1)
    return m.Take(BEATS, t, rows, root, spin, ["panic"] * len(t), np.zeros(len(t), bool))


class Title(n.Night):
    def __init__(self):
        super().__init__()
        self.frames = self.actor.play(blown(), FIRST, (-84.0, -221.0), -90)
        self.show("sweep", "quiet")
        self.air[0].hide_render, self.air[1].hide_render, self.giant.thing.hide_render = True, False, False
        self.view()
        self.shine()
        self.leaves(320)
        self.wind(150)

    def view(self):
        """The wave throws the camera back; then only the words shake it."""
        for f in range(FIRST - 1, self.frames[-1] + 2):
            t = max((f - FIRST) / m.FPS / m.BEAT, 0)
            back = 1 - math.exp(-2.4 * max(t - 0.12, 0))
            shake = 1.5 * math.exp(-2.2 * t) + sum(0.5 * math.exp(-7 * (t - hit)) for hit in HITS if t >= hit)
            eye = Vector((-56 + 25 * back, 17 + 9 * back, -212 + 6 * back)) + drift(f * 6, 0.5 * shake) + drift(f, 0.12)
            to = Vector((-106, 21 + 4 * back, -222.5)) + drift(f * 6, 1.1 * shake, 5)
            shoot(eye, to, 25, 5 * math.exp(-2 * t) * math.sin(9 * t), (eye - NOSE).length, 4.0, f)

    def shine(self):
        for one in self.lamps:
            n.bpy.data.objects.remove(one)
        self.lamps = [
            lamp("SUN", (-200, 100, -330), 3.0, "#a9bcff", to=(-90, 0, -220), size=1.2, volume=0.5),
            lamp("AREA", (-62, 40, -196), 26000, "#b6c4ff", to=(-106, 14, -222), size=10, volume=0),
            lamp("AREA", (-66, 12, -248), 5200, "#ffc27a", to=(-104, 13, -224), size=6, volume=0),
            lamp("AREA", (-44, 26, -190), 5200, "#ffe9cf", to=(-66, 14, -216), size=8, volume=0),
        ]
        G.scene.frame_set(FIRST + 30)
        self.moon.hide_render = False
        self.hang_moon(-0.8, 0.5)

    def leaves(self, count):
        """They leave the nose with the wave, slow down, and what is left of the shot they come down turning."""
        rng = np.random.default_rng(11)
        paints = [lib.plain(tone, 0.8) for tone in LEAVES]
        for i in range(count):
            data = n.bpy.data.meshes.new("Leaf")
            size = rng.uniform(0.22, 0.6)
            data.from_pydata([(-size, 0, 0), (0, 0, size / 2), (size, 0.12 * size, 0), (0, 0, -size / 2)], [], [(0, 1, 2, 3)])
            data.materials.append(paints[i % 4])
            thing = lib.add("Leaf", data)
            thing.rotation_mode = "ZYX"
            late, far, pace = rng.uniform(0, 0.45), rng.uniform(14, 66), rng.uniform(1.6, 3.2)
            way = Vector((1, rng.uniform(-0.12, 0.42), rng.uniform(-0.5, 0.62))).normalized()
            sway, turn, start = rng.uniform(0, 6.3), rng.uniform(-1, 1, 3) * 260, rng.uniform(0, 360, 3)
            for f in range(FIRST - 1, self.frames[-1] + 2):
                t = max((f - FIRST) / m.FPS / m.BEAT - late, 0)
                gone = 1 - math.exp(-pace * t)
                calm = max(t - 1.2, 0)
                spot = NOSE + way * far * gone + Vector((0.5 * math.sin(sway + 2 * t), -1.3 * calm, 0.7 * math.sin(sway + 1.7 * t))) * min(t, 1)
                thing.location = (spot.x, max(spot.y, 0.3), spot.z)
                thing.rotation_euler = [math.radians(a + b * (1.5 * gone + 0.35 * t)) for a, b in zip(start, turn)]
                thing.scale = (min(t * 6, 1),) * 3
                for what in ("location", "rotation_euler", "scale"):
                    thing.keyframe_insert(what, frame=f)

    def wind(self, count):
        """The wave itself: streaks that go past the camera and are gone."""
        rng, points, faces = np.random.default_rng(4), [], []
        for i in range(count):
            way = Vector((1, rng.uniform(-0.1, 0.5), rng.uniform(-0.55, 0.6))).normalized()
            side = way.cross(Vector((0, 0, 1) if i % 2 else (0, 1, 0))).normalized() * rng.uniform(0.03, 0.09)
            a = way * rng.uniform(0, 34)
            b = a + way * rng.uniform(3, 8)
            points += [tuple(a - side), tuple(b - side), tuple(b + side), tuple(a + side)]
            faces.append(tuple(range(4 * i, 4 * i + 4)))
        data = n.bpy.data.meshes.new("Wind")
        data.from_pydata(points, [], faces)
        data.materials.append(lib.plain("#dfe9ff", 1.0, 0.9))
        thing = lib.add("Wind", data)
        thing.visible_shadow = False
        for f in range(FIRST - 1, self.frames[-1] + 2):
            t = (f - FIRST) / m.FPS / m.BEAT
            thing.location = NOSE + Vector((62 * t, 5 * t, 2 * t))
            thing.keyframe_insert("location", frame=f)
            thing.hide_render = t > 1.15
            thing.keyframe_insert("hide_render", frame=f)

    def frame(self, i, path):
        t = i / m.FPS / m.BEAT
        self.giant.open(0.05 if t < 3.2 else 0)  # shut tight; and it goes back to sleep
        self.actor.frame_of(self.frames[i], path)


def main(folder, width, samples, mode=""):
    began = time.time()
    os.makedirs(folder, exist_ok=True)
    title = Title()
    lib.quality((int(width), int(width) * 9 // 16), int(samples), "AgX", "AgX - Medium High Contrast", blur=0.5)
    print("built in", round(time.time() - began), "s", flush=True)
    count = round(BEATS * m.BEAT * m.FPS)
    for i in {"look": (1, 5, 9, 14, 20, 28, 40, 52), "probe": (28, 29)}.get(mode, range(count)):
        path = f"{folder}/TT-{i:03d}.png"
        if not os.path.exists(path):
            since = time.time()
            title.frame(i, path)
            print("FRAME TT", i, round(time.time() - since, 1), "s", flush=True)
    print("NIGHT_DONE title", count, "frames", flush=True)


if __name__ == "__main__":
    main(*sys.argv[sys.argv.index("--") + 1 :])
