"""Runs inside Blender: the robbery at night, moving. One performance after another on the same spot of Meadow, each seen by its own cameras.
The light is the one inv-herramientas found (tanda1/inv/make/film.py): the moon behind, a cold edge on the beast and warm light on the face.
blender -b --factory-startup --python night.py -- <folder> <width> <samples> [look | shots...]     `look` paints only the middle of each shot"""

import math
import os
import sys
import time

import bpy
import numpy as np
from mathutils import Matrix, Vector, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from play import Actor, lib  # noqa: E402
import moves as m  # noqa: E402
from lib import G, at, fog, lamp, moon, shoot, sky, stars, studs  # noqa: E402

HAZE = ("#4a3fb0", 70, 420, 0.78)
SIZE = 1.0  # the same beast asleep, in the arms and over the head
BED = dict(x=11.0, z=-120.0, yaw=112, scale=SIZE)
# Each performance: where it starts, where it looks to, and from which frame of Blender on.
PLAYED = {
    "sneak": dict(take="sneak", at=(-1.6, -117.2), yaw=-90, first=1), "shush": dict(take="shush", at=(4.6, -116.6), yaw=164, first=101),
    "lift": dict(take="lift", at=(6.6, -119.0), yaw=180, first=201), "carry": dict(take="sneak_up", at=(9.0, -118.0), yaw=90, first=301),
}  # fmt: skip
# The cut: the performance, from which beat to which, and the camera of that piece.
CUT = [("1", "sneak", 0.0, 1.5, "follow"), ("2", "sneak", 1.5, 3.0, "slipper"), ("3", "shush", 0.0, 3.0, "face"), ("4", "lift", 0.0, 3.0, "low"), ("5", "carry", 0.0, 3.0, "side")]


def drift(frame, size, seed=0.0):
    """The hand that holds the camera."""
    return Vector([noise.noise((frame / 26, seed + 10 * k, 3.7)) for k in range(3)]) * size


class Night:
    def __init__(self):
        lib.start()
        G.scene.frame_start, G.scene.frame_end = 1, 420
        self.set = lib.Set(HAZE, rough=0.62)
        studs(-26, 34, -142, -98, haze=HAZE)
        for x, z, mesh, yaw in ((-7.5, -124, "FlowersWhite", 40), (24, -114, "RedMushrooms", 0), (19, -127, "GrassTufts", 0), (-14, -122, "FlowersYellow", 0), (25, -121, "FlowersViolet", 60)):
            self.set.put(mesh, "studs", at(x, 0, z, yaw))
        self.set.lantern(at(-12, 0, -133), 1.5, "#ffb45c")
        self.moon = moon((0, 0, -560), 34, "#ffdf9c", 1.5)
        stars(strength=1.6)
        fog((4, 18, -132), (150, 36, 80), 0.0042)
        sky([(0, "#8f74ea"), (0.12, "#5340bd"), (0.45, "#1a1450"), (1, "#0a0828")], 0.5)
        self.actor, self.takes, self.lamps = Actor(), {}, []
        for name, how in PLAYED.items():
            take = m.TAKES[how["take"]]()
            self.actor.play(take, how["first"], how["at"], how["yaw"])
            self.takes[name] = take
        look = dict(strength=1.2, rough=0.5, tint="#a4ccff", gain=(2.2, 2.0, 2.05))
        self.asleep, self.held = lib.Beast(at(**BED), **look), lib.Beast(Matrix(), **look)
        self.actor.carry(self.held, SIZE)
        self.bubbles = []
        for beast in (self.asleep, self.held):
            nose = Vector(G.info["beast"]["snout"])
            self.bubbles.append(lib.ball(1.0, lib.bubble_material(), tuple(nose + Vector((0.1, 0.35, -0.35))), beast.root, name="Bubble"))
        for name, how in PLAYED.items():  # it breathes and snores all along
            t = self.takes[name].t
            sleep = m.snore(t, 3.0, {"sneak": 0.2, "shush": 0.0, "lift": 0.6, "carry": 0.6}[name])
            for i in range(len(t)):
                for beast, bubble in zip((self.asleep, self.held), self.bubbles):
                    b, s = sleep["breath"][i], 0.25 + 0.6 * sleep["bubble"][i]
                    beast.breath.scale, bubble.scale = (1 + 0.016 * b, 1 + 0.03 * b, 1 + 0.016 * b), (s, s, s)
                    beast.breath.keyframe_insert("scale", frame=how["first"] + i), bubble.keyframe_insert("scale", frame=how["first"] + i)

    def where(self, name, frame) -> Vector:
        """The hips of who plays, on the ground."""
        G.scene.frame_set(frame)
        spot = self.actor.spot(self.actor.pieces["Hips"])
        return Vector((spot.x, 0, spot.z))

    def light(self, name, frames):
        """Everything hangs from where the player is: the moon behind, a cold edge, a warm lantern to one side and a soft key on the face."""
        for one in self.lamps:
            bpy.data.objects.remove(one)
        p = self.where(name, frames[len(frames) // 2])
        ahead = Vector((-math.sin(math.radians(PLAYED[name]["yaw"])), 0, -math.cos(math.radians(PLAYED[name]["yaw"]))))
        front = p + Vector((0, 0, 1)) * 11 + ahead * 5
        head = p + Vector((0, 4.4, 0))
        self.lamps = [
            lamp("SUN", (110, 105, -320), 3.4, "#a9bcff", to=(4, 2, -118), size=1.2, volume=0.6),
            lamp("AREA", tuple(p + Vector((3, 13, -17))), 5200, "#c2ceff", to=tuple(p + Vector((2, 4, 0))), size=6, volume=0.2),
            lamp("AREA", tuple(p + Vector((17, 8, -2))), 3000, "#8fb0ff", to=tuple(p + Vector((2, 4, 0))), size=4, volume=0.1),
            lamp("AREA", tuple(p + Vector((-10, 7, -7))), 2400, "#ff9d3c", to=tuple(head), size=2.0, volume=0.4),
            lamp("SPOT", tuple(front + Vector((0, 8 if name in ("sneak", "shush") else 1.6, 4))), 4600 if name in ("sneak", "shush") else 7500, "#ffe9cf", to=tuple(head - Vector((0, 0.8, 0))), size=0.8, angle=36, blend=1.0, volume=0),
        ]
        if name in ("sneak", "shush"):  # a little for the beast too, or it is a hole in the night
            bed = Vector((BED["x"], 3, BED["z"]))
            self.lamps.append(lamp("SPOT", tuple(bed + Vector((-6, 5, 15))), 3400, "#ccd6ff", to=tuple(bed), size=1.2, angle=44, blend=1.0, volume=0))
        bolt = lamp("POINT", (0, 0, 0), 900, "#35a8ff", size=0.8, volume=0.4)  # her lightning
        bolt.parent, bolt.location = (self.asleep if name in ("sneak", "shush") else self.held).root, (-3.0, 3.6, -0.5)
        self.lamps.append(bolt)

    def hang_moon(self, across, up, size=1.0):
        """The moon in its place of the picture, from -1 to 1, as the camera sees it now."""
        cam = G.camera
        turn, half = cam.rotation_quaternion.to_matrix(), 18 / cam.data.lens
        way = turn @ Vector((across * half, up * half * 9 / 16, -1))
        self.moon.location, self.moon.scale = cam.location + way * 460, (size * 32 / cam.data.lens,) * 3
        self.moon.rotation_euler = (0, math.atan2(-way.x, -way.z), 0)

    def camera(self, kind, name, frames):
        way = [self.where(name, f) for f in frames]
        # One frame more at each end: the blur of the first one would mix this camera with the one before the cut.
        for i, f in [(0, frames[0] - 1), *enumerate(frames), (len(frames) - 1, frames[-1] + 1)]:
            u, p = i / max(len(frames) - 1, 1), way[i]
            if kind == "follow":  # low, and it goes with them: the beast is where they go
                eye, to = Vector((p.x + 1.6, 1.1, -102.4)) + drift(f, 0.12), Vector((p.x + 4.2, 3.9, -118)) + drift(f, 0.14, 5)
                shoot(eye, to, 32, -1.5 + u, 15.0, 0.9, f)
            elif kind == "slipper":  # on the ground, waiting for the slipper to come down before the lens
                spot = way[int(len(way) * 0.45)]
                eye, to = Vector((spot.x + 2.6, 0.62, spot.z + 5.4)) + drift(f, 0.04), Vector((spot.x + 1.9, 1.35, spot.z)) + drift(f, 0.05, 5)
                shoot(eye, to, 30, 1.5, 5.2, 0.9, f)
            elif kind == "face":  # it comes nearer as the finger goes up: they talk to us
                near = m.WAYS["soft"](min(max((u - 0.25) / 0.3, 0), 1))
                eye = Vector((p.x - 0.6, 4.6, p.z + 9.4 - 2.3 * near)) + drift(f, 0.07)
                shoot(eye, Vector((p.x + 0.5, 4.0 + 0.35 * near, p.z)) + drift(f, 0.05, 5), 38, 0, (eye - p).length - 0.8, 1.2, f)
            elif kind == "low":  # from the ground, and it goes up with the beast
                rise = m.WAYS["soft"](min(max((u - 0.3) / 0.45, 0), 1))
                eye = Vector((p.x - 2.2, 1.0, p.z + 13.0)) + drift(f, 0.08 + 0.1 * (u > 0.8))
                shoot(eye, Vector((p.x, 2.9 + 2.5 * rise, p.z)) + drift(f, 0.08 + 0.14 * (u > 0.8), 5), 25, -3 * rise, 13.0, 1.6, f)
            else:  # before them and to one side, at their pace
                eye = Vector((p.x - 7.0, 2.4, p.z + 11.5)) + drift(f, 0.1)
                shoot(eye, Vector((p.x - 1.0, 4.9, p.z)) + drift(f, 0.12, 5), 25, 0, 14.0, 1.2, f)
        G.scene.frame_set(frames[len(frames) // 2])
        self.hang_moon(*{"follow": (0.22, 0.52), "slipper": (0.36, 0.66), "face": (0.72, 0.62), "low": (0.66, 0.34), "side": (0.62, 0.42)}[kind])

    def show(self, name):
        lying = name in ("sneak", "shush")
        for beast, bubble, seen in ((self.asleep, self.bubbles[0], lying), (self.held, self.bubbles[1], not lying)):
            for thing in (*beast.breath.children, bubble):
                thing.hide_render = not seen


def frames_of(piece):
    _, name, a, b, _ = piece
    first = PLAYED[name]["first"]
    return list(range(first + round(a * m.BEAT * m.FPS), first + round(b * m.BEAT * m.FPS)))


def main(folder, width, samples, *wanted):
    began, look = time.time(), wanted == ("look",)
    os.makedirs(folder, exist_ok=True)
    night = Night()
    lib.quality((int(width), int(width) * 9 // 16), int(samples), "AgX", "AgX - Medium High Contrast", blur=0.5)
    print("built in", round(time.time() - began), "s", flush=True)
    number = 0
    for piece in CUT:
        frames = frames_of(piece)
        start, number = number, number + len(frames)
        if wanted and not look and piece[0] not in wanted:
            continue
        night.show(piece[1]), night.camera(piece[4], piece[1], frames), night.light(piece[1], frames)
        for i in [round(s * (len(frames) - 1)) for s in (0.1, 0.5, 0.95)] if look else range(len(frames)):
            path = f"{folder}/{start + i:04d}.png"
            if not os.path.exists(path):  # to paint one again, delete it
                night.actor.frame_of(frames[i], path)
    print("NIGHT_DONE", number, "frames in the cut,", round(time.time() - began), "s", flush=True)


if __name__ == "__main__":
    main(*sys.argv[sys.argv.index("--") + 1 :])
