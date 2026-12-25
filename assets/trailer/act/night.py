"""Runs inside Blender: the robbery at night, moving. One performance after another, each seen by its own cameras.
The light is the one inv-herramientas found (tanda1/inv/make/film.py): the moon behind, a cold edge on the beast and warm light on the face.
blender -b --factory-startup --python night.py -- <folder> <width> <samples> [look | shots...]     `look` paints three frames of each shot.
Each frame is <shot>-<number>.png; one that is already there is left as it is: to paint it again, delete it."""

import math
import os
import sys
import time

import bpy
import numpy as np
from mathutils import Matrix, Vector, noise

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import moves as m  # noqa: E402
from play import STAGE, Actor, lib  # noqa: E402
from eye import Eye  # noqa: E402  in v2/escena/make, as lib
from lib import G, at, fog, lamp, moon, shoot, sky, stars, studs  # noqa: E402

HAZE = ("#4a3fb0", 70, 420, 0.78)
SIZE = 1.0  # the same beast asleep, in the arms and over the head
BED = dict(x=11.0, z=-120.0, yaw=112, scale=SIZE)
# Each performance: where it starts, where it looks to, from which frame of Blender on, and which beast is seen.
PLAYED = {
    "sneak": dict(take="sneak_far", at=(-4.9, -117.2), yaw=-90, first=1, beast="asleep"), "shush": dict(take="shush", at=(4.6, -116.6), yaw=164, first=101, beast="asleep"),
    "heave": dict(take="heave", at=(11.0, -117.6), yaw=90, first=201, beast="held"), "carry": dict(take="sneak_up", at=(9.0, -118.0), yaw=90, first=301, beast="held"),
    "caught": dict(take="caught", at=(1.0, -118.0), yaw=180, first=401, beast="held"), "flee": dict(take="flee_up", at=(2.0, -122.0), yaw=187, first=501, beast="awake"),
    "rest": dict(take="rest", at=(-74.0, -226.2), yaw=-78, first=601, beast="asleep"), "quiet": dict(take="shush_up", at=(-77.0, -223.0), yaw=90, first=701, beast=""),
}  # fmt: skip
# The cut: the shot, its performance, from which beat to which, and its camera.
CUT = [
    ("01", "sneak", 0.6, 2.6, "follow"), ("02", "sneak", 2.6, 5.0, "slipper"), ("03", "shush", 0.0, 3.0, "face"), ("04", "heave", 0.0, 4.5, "low"), ("05", "carry", 0.0, 3.0, "side"),
    ("06", "caught", 0.0, 1.5, "eye"), ("07", "caught", 1.5, 4.0, "still"), ("08", "flee", 0.0, 4.0, "lens"), ("09", "rest", 0.0, 4.0, "hill"), ("10", "quiet", 0.0, 1.5, "iris"), ("11", "quiet", 0.0, 2.0, "brow"),
]  # fmt: skip
MOON = {"follow": (0.22, 0.52), "slipper": (0.36, 0.66), "face": (0.72, 0.62), "low": (0.62, 0.5), "side": (0.62, 0.42), "still": (0.66, 0.5), "lens": (0.55, 0.55), "hill": (-0.74, 0.66)}
WIDE_AWAKE = {"hill": "wake", "iris": "stare", "brow": "stare"}  # what the Giant does meanwhile
BRIGHT = {"White": ("#fff6de", 0.0), "Iris": ("#ff9628", 1.0), "Slit": ("#26140c", 0.0), "Glint": ("#ffffff", 1.6), "Rim": ("#26140c", 0.0), "Skin": ("#a5835f", 0.0)}


def drift(frame, size, seed=0.0):
    """The hand that holds the camera."""
    return Vector([noise.noise((frame / 26, seed + 10 * k, 3.7)) for k in range(3)]) * size


def soft(u, a=0.0, b=1.0):
    return float(m.WAYS["soft"](min(max((u - a) / (b - a), 0), 1)))


class Giant:
    """The eyes of the Bull as the game paints them: a cube over each one of its head, and a mesh for each half cube they open."""

    def __init__(self):
        a = np.load(STAGE / "giant.npz")
        self.paints = [lib.plain(tone, 0.7, light) for tone, light in BRIGHT.values()]
        # What shines is dark by itself, or the moon and the lantern would wash its amber (the one of Config/GiantLooks) into pink.
        for name, paint in zip(BRIGHT, self.paints):
            if BRIGHT[name][1]:
                inputs = paint.node_tree.nodes["Principled BSDF"].inputs
                inputs["Base Color"].default_value, inputs["Specular IOR Level"].default_value = (0.01, 0.006, 0.002, 1), 0.0
        corner = np.array([(x, y, z) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]) / 2
        sides = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
        self.steps = []
        for step in range(a["roles"].shape[1]):
            shown = np.where(a["roles"][:, step] > 0)[0]
            data = bpy.data.meshes.new(f"GiantEyes{step}")
            data.from_pydata([tuple(p) for k in shown for p in a["spots"][k] + corner * a["sizes"][k]], [], [tuple(8 * i + c for c in side) for i in range(len(shown)) for side in sides])
            for paint in self.paints:
                data.materials.append(paint)
            data.polygons.foreach_set("material_index", np.repeat(a["roles"][shown, step] - 1, 6))
            self.steps.append(data)
        self.thing = lib.add("GiantEyes", self.steps[0])

    def open(self, share: float) -> None:
        self.thing.data = self.steps[min(math.ceil(share * 9.2 - 0.05), len(self.steps) - 1) if share > 0.03 else 0]


class Awake:
    """The Thundernap awake: its pieces, with the poses that prep.py took from its clips."""

    def __init__(self, skin, bolt):
        a = np.load(STAGE / "awake.npz")
        self.root, self.poses, self.pieces = lib.add("Awake"), a["poses"], []
        self.root.rotation_mode = "ZYX"
        for name, glows in zip(a["names"], a["glows"]):
            data = lib.data_of(f"beast.{name}")
            data.materials.clear(), data.materials.append(bolt if glows else skin)
            piece = lib.add(f"Awake{name}", data, self.root)
            piece.rotation_mode = "QUATERNION"
            self.pieces.append(piece)

    def play(self, first: int, start: Vector, take: m.Take) -> None:
        """She rears where she is, runs after them and jumps over the lens."""
        for i, t in enumerate(take.t):
            f, u = first + i, max(t - 1.2, 0)
            up = 13 * math.exp(-(((t - 0.55) / 0.4) ** 2))
            over = 2.3 * soft(t, 2.7, 3.6)
            self.root.location = start + Vector((1.25 * u, m.GROUND + over, 8.1 * u * soft(u, 0, 0.5)))
            self.root.rotation_euler = (math.radians(up + 9 * soft(t, 2.6, 3.1)), math.pi, 0)
            self.root.keyframe_insert("location", frame=f), self.root.keyframe_insert("rotation_euler", frame=f)
            for piece, pose in zip(self.pieces, self.poses[min(i, len(self.poses) - 1)]):
                piece.location, piece.rotation_quaternion, _ = Matrix(pose.tolist()).decompose()
                piece.keyframe_insert("location", frame=f), piece.keyframe_insert("rotation_quaternion", frame=f)


class Night:
    def __init__(self):
        lib.start()
        G.scene.frame_start, G.scene.frame_end = 1, 800
        self.set = lib.Set(HAZE, rough=0.62)
        studs(-26, 34, -142, -98, haze=HAZE)
        for x, z, mesh, yaw in ((-10.5, -124, "FlowersWhite", 40), (24, -114, "RedMushrooms", 0), (19, -127, "GrassTufts", 0), (-14, -122, "FlowersYellow", 0), (25, -121, "FlowersViolet", 60)):
            self.set.put(mesh, "studs", at(x, 0, z, yaw))
        self.set.lantern(at(-17, 0, -139), 1.5, "#ffb45c")
        self.moon = moon((0, 0, -560), 34, "#ffdf9c", 1.5)
        stars(strength=1.6)
        self.air = [fog((4, 18, -132), (150, 36, 80), 0.0042), fog((-78, 18, -222), (76, 36, 84), 0.0036)]
        sky([(0, "#8f74ea"), (0.12, "#5340bd"), (0.45, "#1a1450"), (1, "#0a0828")], 0.5)
        self.actor, self.takes, self.lamps, self.giant = Actor(), {}, [], Giant()
        for name, how in PLAYED.items():
            self.takes[name] = m.TAKES[how["take"]]()
            self.actor.play(self.takes[name], how["first"], how["at"], how["yaw"])
        look = dict(strength=1.2, rough=0.5, tint="#a4ccff", gain=(2.2, 2.0, 2.05))
        self.asleep, self.held = lib.Beast(at(**BED), **look), lib.Beast(Matrix(), **look)
        self.actor.carry(self.held, SIZE)
        self.awake = Awake(self.held.skin, self.held.bolt)
        spot = self.where("flee", PLAYED["flee"]["first"])
        self.awake.play(PLAYED["flee"]["first"], spot + Vector((-5.0, 0, -2.2)), self.takes["flee"])
        self.bubbles = []
        for beast in (self.asleep, self.held):
            nose = Vector(G.info["beast"]["snout"])
            self.bubbles.append(lib.ball(1.0, lib.bubble_material(), tuple(nose + Vector((0.1, 0.35, -0.35))), beast.root, name="Bubble"))
        # Her eye, on the side that the camera sees while she is over the head.
        lying = Matrix(G.info["beast"]["head_asleep"])
        middle, out = lying @ Vector((-0.63, 3.3, -3.5)), (lying.to_3x3() @ Vector((-0.86, 0.16, -0.5))).normalized()
        right = Vector((0, 1, 0)).cross(out).normalized()
        lean = Matrix((right, out.cross(right), out)).transposed().to_4x4()
        self.eye = Eye(Matrix.Translation(middle - out * 0.12) @ lean @ Matrix.Rotation(math.radians(-7), 4, "Z"), self.held.breath, 0.43)
        self.breathe()

    def breathe(self):
        """She breathes and snores all along; before the fright, the bubble grows too much, bursts, and the eye opens."""
        for name, how in PLAYED.items():
            t = self.takes[name].t
            sleep = m.snore(t, 3.0, {"sneak": 0.2, "heave": 0.6, "carry": 0.6}.get(name, 0.0))
            for i, beat in enumerate(t):
                f, b, s = how["first"] + i, sleep["breath"][i], 0.25 + 0.6 * sleep["bubble"][i]
                if name == "caught":
                    b, s = 0.5, 0.55 + 0.6 * soft(beat, 0, 0.42) if beat < 0.45 else 0.001
                    wide = float(np.interp(beat, (0.55, 0.62, 0.72, 0.86, 1.0, 1.2, 1.35), (0, 0.06, 0.0, 0.42, 0.38, 1.0, 0.93)))
                    self.eye.open(wide, f, 0, 4)
                    self.eye.look(float(np.interp(beat, (1.2, 1.32), (14, -10))), float(np.interp(beat, (1.2, 1.32), (10, -14))), float(np.interp(beat, (1.2, 1.45), (1.6, 0.55))), f)
                    self.eye.glow(0.5 + 1.1 * wide, f)
                elif name == "heave":
                    s *= 0.8
                for beast, bubble in zip((self.asleep, self.held), self.bubbles):
                    beast.breath.scale, bubble.scale = (1 + 0.016 * b, 1 + 0.03 * b, 1 + 0.016 * b), (s, s, s)
                    beast.breath.keyframe_insert("scale", frame=f), bubble.keyframe_insert("scale", frame=f)

    def where(self, name, frame) -> Vector:
        """The hips of who plays, on the ground."""
        G.scene.frame_set(frame)
        spot = self.actor.spot(self.actor.pieces["Hips"])
        return Vector((spot.x, 0, spot.z))

    def light(self, kind, name, frames):
        """Everything hangs from where the player is and from where the camera looks: `far` goes away from it and `side`, to its right."""
        for one in self.lamps:
            bpy.data.objects.remove(one)
        middle = frames[len(frames) // 2]
        p = self.where(name, middle)
        far = p - G.camera.location
        far = Vector((far.x, 0, far.z)).normalized()
        side = far.cross(Vector((0, 1, 0)))
        spot = lambda s, y, f: tuple(p + side * s + Vector((0, y, 0)) + far * f)  # noqa: E731
        yaw = math.radians(PLAYED[name]["yaw"])
        ahead = 5 * Vector((-math.sin(yaw), 0, -math.cos(yaw))).dot(side)
        up = name in ("heave", "carry", "caught")  # a beast overhead: the key comes from under it
        self.lamps = [
            lamp("SUN", spot(106, 105, 202), 3.4, "#a9bcff", to=tuple(p), size=1.2, volume=0.6),
            lamp("AREA", spot(3, 13, 17), 5200, "#c2ceff", to=spot(2, 4, 0), size=6, volume=0.2),
            lamp("AREA", spot(17, 8, 2), 3000, "#8fb0ff", to=spot(2, 4, 0), size=4, volume=0.1),
            lamp("AREA", spot(-10, 7, 7), 2400, "#ff9d3c", to=spot(0, 4.4, 0), size=2.0, volume=0.4),
            lamp("SPOT", spot(ahead, 1.8 if up else 12.4, -15), 7800 if up else 4600, "#ffe9cf", to=spot(0, 4.2, 0), size=0.8, angle=36, blend=1.0, volume=0),
        ]
        shown = PLAYED[name]["beast"]
        if shown == "asleep" and kind != "hill":  # a little for the beast too, or it is a hole in the night
            bed = Vector((BED["x"], 3, BED["z"]))
            self.lamps.append(lamp("SPOT", tuple(bed + Vector((-6, 5, 15))), 3400, "#ccd6ff", to=tuple(bed), size=1.2, angle=44, blend=1.0, volume=0))
        if kind == "eye":
            ball = G.game.matrix_world.inverted() @ self.eye.root.matrix_world.translation
            self.lamps.append(lamp("AREA", tuple(ball + Vector((-2.4, 2.0, 3.4))), 260, "#a9bcff", to=tuple(ball), size=0.8, volume=0))
            self.lamps.append(lamp("AREA", tuple(ball + Vector((3.0, 0.2, 2.6))), 120, "#ff9d3c", to=tuple(ball), size=0.8, volume=0))
        if shown:
            bolt = lamp("POINT", (0, 0, 0), 900, "#35a8ff", size=0.8, volume=0.4)  # her lightning
            bolt.parent, bolt.location = {"asleep": self.asleep.root, "held": self.held.root, "awake": self.awake.root}[shown], (-3.0, 3.6, -0.5)
            self.lamps.append(bolt)
        if kind == "brow":  # from up there they are a small thing in the dark
            for one, share in zip(self.lamps[2:], (0.5, 0.15, 0.4)):
                one.data.energy *= share
        if shown == "awake":  # she is dark and so is the night: cold lights go behind her and draw her edge, also from below as she jumps, and a weak one before her
            for place, to, power in (((-6, 9, 8), (0, 4.5, -1), 15000), ((7, 8, 7), (0, 4.5, -1), 11000), ((0, -1.5, 8), (0, 3, -1), 3000), ((5, 3, -15), (0, 3.6, -2), 2600)):
                edge = lamp("AREA", place, power, "#5aa8ff", to=to, size=4, volume=0)
                edge.parent = self.awake.root
                self.lamps.append(edge)
        self.fire = []
        if kind in WIDE_AWAKE:  # the head has to be seen, and its eyes light who is before them
            self.lamps.append(lamp("AREA", (-74, 34, -200), 1500 if kind == "brow" else 13000, "#a9bcff", to=(-108, 16, -222), size=9, volume=0))
            self.lamps.append(lamp("AREA", (-72, 14, -246), 300 if kind == "brow" else 2600, "#ffc27a", to=(-104, 14, -224), size=6, volume=0))
            for z in (-229.5, -214.5):
                one = lamp("POINT", (-92, 19, z), 0, "#ff9628", size=1.5, volume=0.5)
                self.fire.append(one), self.lamps.append(one)

    def hang_moon(self, across, up):
        """The moon in its place of the picture, from -1 to 1, as the camera sees it now."""
        cam = G.camera
        turn, half = cam.rotation_quaternion.to_matrix(), 18 / cam.data.lens
        way = turn @ Vector((across * half, up * half * 9 / 16, -1))
        self.moon.location, self.moon.scale = cam.location + way * 460, (32 / cam.data.lens,) * 3
        self.moon.rotation_euler = (0, math.atan2(-way.x, -way.z), 0)

    def camera(self, kind, name, frames):
        way = [self.where(name, f) for f in frames]
        if kind == "slipper":
            G.scene.frame_set(PLAYED[name]["first"] + round(3.4 * m.BEAT * m.FPS))
            toe = self.actor.spot(self.actor.ToeR)
        if kind == "eye":
            G.scene.frame_set(frames[-1])
            ball, out = (G.game.matrix_world.inverted() @ self.eye.root.matrix_world).translation, (G.game.matrix_world.inverted() @ self.eye.root.matrix_world).to_3x3().col[2].normalized()
        # One frame more at each end: the blur of the first one would mix this camera with the one before the cut.
        for i, f in [(0, frames[0] - 1), *enumerate(frames), (len(frames) - 1, frames[-1] + 1)]:
            u, p, roll, lens, focus, stop = i / max(len(frames) - 1, 1), way[i], 0.0, 32, 14.0, 1.2
            if kind == "follow":  # low, and it goes with them: the beast is where they go
                eye, to = Vector((p.x + 3.4, 1.4, -105.0)) + drift(f, 0.12), Vector((p.x + 4.2, 3.7, -118)) + drift(f, 0.14, 5)
                roll, stop = -1.5 + u, 0.9
            elif kind == "slipper":  # on the ground, waiting for the slipper to come down before the lens
                eye, to = toe + Vector((1.5, 0.42, 4.5)) + drift(f, 0.04), Vector((toe.x + 0.55, 0.98, toe.z)) + drift(f, 0.05, 5)
                roll, lens, focus, stop = 1.5, 31, 4.5, 0.7
            elif kind == "face":  # it comes nearer as the finger goes up: they talk to us
                near = soft(u, 0.25, 0.55)
                eye, to = Vector((p.x - 0.6, 4.6, p.z + 9.4 - 2.3 * near)) + drift(f, 0.07), Vector((p.x + 0.5, 4.0 + 0.35 * near, p.z)) + drift(f, 0.05, 5)
                lens, focus = 38, (eye - p).length - 0.8
            elif kind == "low":  # from the ground, beside both: down there with the weight, and up with it
                rise = soft(u, 0.55, 0.8)
                eye = Vector((p.x - 4.4 - 4.6 * rise, 1.9 - 0.9 * rise, p.z + 11.6 - 0.8 * rise)) + drift(f, 0.07 + 0.1 * (u > 0.85))
                to = Vector((p.x - 3.0 + 1.9 * rise, 2.5 + 2.9 * rise, p.z)) + drift(f, 0.07 + 0.14 * (u > 0.85), 5)
                G.scene.frame_set(f)  # sharp where the hands hold her, and deep enough for both: that is what the shot tells
                grip = (self.actor.spot(self.actor.pieces["HandL"]) + self.actor.spot(self.actor.pieces["HandR"])) / 2
                roll, lens, focus, stop = -3 * rise, 27, (eye - grip).length, 5.0 - 2.0 * rise
            elif kind == "side":  # before them, low and to one side: the face is the joke
                eye, to = Vector((p.x - 8.4, 1.5, p.z + 8.0)) + drift(f, 0.1), Vector((p.x - 0.9, 4.9, p.z)) + drift(f, 0.12, 5)
                lens, focus = 27, 11.2
            elif kind == "eye":
                gap = 3.5 - 0.35 * u - 0.4 * soft(u, 0.78, 0.86)
                eye, to = ball + out * gap + Vector((-0.2, 0.05, 0.1)), ball + Vector((-0.12, -0.05, 0)) * (1 - soft(u, 0.3, 0.7))
                roll, lens, focus, stop = 3 - 6 * soft(u, 0.78, 0.86), 50, gap - 0.3, 1.6
            elif kind == "still":  # nothing moves, not even the camera
                eye, to = Vector((p.x - 0.9, 3.6, p.z + 12.4)), Vector((p.x - 0.9, 5.4, p.z))
                lens, focus, stop = 30, 11.5, 1.2
            elif kind == "lens":  # on the ground, before them: they come, and she goes over it
                hit = 0.1 + 0.5 * soft(u, 0.45, 1.0)
                first = way[0]
                eye = Vector((first.x - 1.4, 0.95, first.z + 12.5 + 8.6 * soft(u, 0.25, 1.0))) + drift(f * 3, 0.5 * hit)
                to = Vector((first.x - 1.0 + 0.5 * u, 4.2, first.z + 10 * u)) + drift(f * 3, hit, 5)
                roll, lens, focus, stop = 5 * math.sin(u * 5), 21, max((eye - p).length, 4), 2.0
            elif kind == "hill":  # the focus goes from them to what they lean on
                eye, to = Vector((p.x + 11.0 - 0.7 * u, 6.4, p.z + 2.2)) + drift(f, 0.05), Vector((-100, 10.2, p.z + 3.4)) + drift(f, 0.06, 5)
                lens, focus, stop = 23, 10.8 + 27 * soft(u, 0.5, 0.68), 0.7
            elif kind == "iris":  # one eye fills the picture, and looks down
                eye, to = Vector((-70 - 2 * u, 15.5, -221.5)) + drift(f, 0.05), Vector((-104, 18.4, -222))
                lens, focus, stop = 37, 35, 1.6
            else:  # over the brow of the Giant: they are nothing
                eye, to = Vector((-97.5, 24.5, -236.5 + 0.6 * u)) + drift(f, 0.06), Vector((p.x + 1.4, 3.4, p.z - 1.0))
                lens, focus, stop = 50, (eye - p).length, 1.6
            shoot(eye, to, lens, roll, focus, stop, f)
        G.scene.frame_set(frames[len(frames) // 2])
        self.moon.hide_render = kind not in MOON
        if kind in MOON:
            self.hang_moon(*MOON[kind])

    def show(self, kind, name):
        shown = PLAYED[name]["beast"]
        self.asleep.root.matrix_local = at(-73.5, 0, -234.6, 62, SIZE) if kind == "hill" else at(**BED)
        for beast, bubble, label in ((self.asleep, self.bubbles[0], "asleep"), (self.held, self.bubbles[1], "held")):
            for thing in (*beast.breath.children, bubble):
                thing.hide_render = shown != label
        for piece in self.awake.pieces:
            piece.hide_render = shown != "awake"
        for thing in self.eye.root.children_recursive:
            thing.hide_render = name != "caught"
        self.giant.thing.hide_render = kind not in WIDE_AWAKE
        self.air[0].hide_render, self.air[1].hide_render = kind in WIDE_AWAKE, kind not in WIDE_AWAKE

    def paint(self, piece, frame, i, path):
        if (what := WIDE_AWAKE.get(piece[4])) and (g := m.giant(what, piece[3] - piece[2])):
            wide = float(g["open"][min(i, len(g["open"]) - 1)])
            self.giant.open(wide)
            for one in self.fire:
                one.data.energy = 900 * min(wide, 1)
        self.actor.frame_of(frame, path)


def frames_of(piece):
    _, name, a, b, _ = piece
    first = PLAYED[name]["first"]
    return list(range(first + round(a * m.BEAT * m.FPS), first + round(b * m.BEAT * m.FPS)))


def main(folder, width, samples, *wanted):
    began, look, probe = time.time(), "look" in wanted, "probe" in wanted  # a probe: two frames in a row of each shot, with their time
    wanted = [w for w in wanted if w not in ("look", "probe")]
    os.makedirs(folder, exist_ok=True)
    night = Night()
    lib.quality((int(width), int(width) * 9 // 16), int(samples), "AgX", "AgX - Medium High Contrast", blur=0.5)
    print("built in", round(time.time() - began), "s", flush=True)
    for piece in CUT:
        if wanted and piece[0] not in wanted:
            continue
        frames = frames_of(piece)
        night.show(piece[4], piece[1]), night.camera(piece[4], piece[1], frames), night.light(piece[4], piece[1], frames)
        half = len(frames) // 2
        for i in [round(s * (len(frames) - 1)) for s in (0.05, 0.5, 0.95)] if look else (half, half + 1) if probe else range(len(frames)):
            path = f"{folder}/{piece[0]}-{i:03d}.png"
            if not os.path.exists(path):
                since = time.time()
                night.paint(piece, frames[i], i, path)
                print("FRAME", piece[0], i, round(time.time() - since, 1), "s", flush=True)
        print("SHOT", piece[0], len(frames), "frames", round(time.time() - began), "s", flush=True)
    print("NIGHT_DONE", sum(len(frames_of(p)) for p in CUT), "frames in the cut", flush=True)


if __name__ == "__main__":
    main(*sys.argv[sys.argv.index("--") + 1 :])
