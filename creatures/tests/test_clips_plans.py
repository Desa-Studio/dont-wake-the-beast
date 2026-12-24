"""The clips of every body plan: what the approved quadrupeds keep, how a crawler and a mass go."""

import dataclasses
import hashlib
import sys
import types
import unittest
from pathlib import Path
from unittest import mock

import numpy as np

from gen import clips, fiche
from gen.fiche import Bone

from .helpers import fiche_of, quadruped, vol

FICHAS = Path(__file__).resolve().parents[1] / "fichas"
LEGS = ("LegFL", "LegFR", "LegBL", "LegBR")


def bone(name: str, parent: str | None, *pivot: float) -> Bone:
    return Bone(name, parent, pivot, False)


def crawler(legs: bool = True) -> fiche.Fiche:
    """A small one with hips, short legs that stand out to the sides and a tail in two pieces."""
    bones = [
        bone("Body", None, 0.0, 0.8, 0.0), bone("Hips", "Body", 0.0, 0.8, 0.8), bone("Head", "Body", 0.0, 0.8, -1.0),
        bone("Tail", "Hips", 0.0, 0.8, 1.6), bone("Tail2", "Tail", 0.0, 0.8, 2.6),
    ]  # fmt: skip
    volumes = [
        vol("torso", a=(0.0, 0.8, 0.0), radii=(0.7, 0.5, 1.2)),
        vol("hips", "Hips", a=(0.0, 0.8, 1.0), radii=(0.6, 0.45, 0.8)),
        vol("head", "Head", a=(0.0, 0.8, -1.5), radii=(0.4, 0.3, 0.6)),
        vol("tail", "Tail", "capsule", (0.0, 0.8, 1.6), (0.0, 0.7, 2.6), (0.3, 0.3, 0.3)),
        vol("tail2", "Tail2", "capsule", (0.0, 0.7, 2.6), (0.0, 0.6, 3.6), (0.2, 0.2, 0.2)),
    ]
    if legs:
        for name, x, z, parent in zip(LEGS, (-0.6, 0.6, -0.6, 0.6), (-0.7, -0.7, 1.0, 1.0), ("Body", "Body", "Hips", "Hips")):
            bones.append(bone(name, parent, x, 0.7, z))
            volumes.append(vol(name.lower(), name, "capsule", (x, 0.7, z), (x * 2.0, 0.2, z), (0.2, 0.2, 0.2)))
    return fiche_of(volumes, bones, plan="crawler", sleep="head_on_paws", size=(2.8, 1.4, 5.8))


def mass(segments: bool = True) -> fiche.Fiche:
    """A slug: a body with a head before it and a tail in two pieces behind, or the body alone."""
    bones, volumes = [bone("Body", None, 0.0, 0.7, 0.0)], [vol("middle", a=(0.0, 0.7, 0.0), radii=(0.7, 0.7, 1.0))]
    if segments:
        for name, parent, z in (("Head", "Body", -1.0), ("Tail", "Body", 1.0), ("Tail2", "Tail", 2.0)):
            bones.append(bone(name, parent, 0.0, 0.7, z))
            volumes.append(vol(name.lower(), name, a=(0.0, 0.7, z * 1.2), radii=(0.6, 0.7, 0.8)))
    return fiche_of(volumes, bones, plan="mass", sleep="curl", size=(1.4, 1.4, 5.0))


def path(creature: fiche.Fiche, clip: clips.Clip, name: str, point) -> np.ndarray:
    """Where a point of a bone, given standing, is at every key of the clip."""
    keys = range(round(clip.seconds * clips.FPS) + 1)
    at = np.append(np.asarray(point, dtype=np.float64), 1.0)
    return np.asarray([(clips.pose_at(creature, clip, key / clips.FPS)[name] @ at)[:3] for key in keys])


class Approved(unittest.TestCase):
    """The four of Meadow are approved: their clips are the ones the user saw, to the fourth decimal.

    A clip that changes here changes the identity of the creature, and undoes its approval.
    """

    SEEN = {
        "meadow_common": "c97fd17b7fb5df0c39e2d26feab191e57f9ee2db49dd318e1635173c7e98a803",
        "meadow_epic": "93462a0a61ee05f4a039b8e3c4b9208c810fea0e2b998a555dfd09a1c5f7e9ed",
        "meadow_rare": "04e29e87883de379d685abf5fa0dcd053310b1704abf97718136b20fe75fdd31",
        "meadow_uncommon": "349a1e640a0903e82c28df291bc94c51a21e456c5d7c755ad9a12c177fb33a30",
    }

    def test_the_clips_of_the_approved_ones_have_not_moved(self):
        for name, seen in self.SEEN.items():
            digest = hashlib.sha256()
            for clip in clips.make(fiche.load(FICHAS / f"{name}.toml")).values():
                digest.update(repr((clip.name, clip.seconds, clip.loop, clip.hidden)).encode())
                for each in sorted(clip.tracks):
                    digest.update(each.encode() + (np.round(clip.tracks[each], 4) + 0.0).tobytes())
            self.assertEqual(digest.hexdigest(), seen, name)


class EveryPlan(unittest.TestCase):
    def test_every_plan_has_six_clips_that_loop_without_a_jump(self):
        for creature in (quadruped(), crawler(), crawler(legs=False), mass(), mass(segments=False)):
            with self.subTest(f"{creature.plan}, {len(creature.bones)} bones"):
                made = clips.make(creature)
                self.assertEqual(tuple(made), clips.CLIPS)
                for clip in made.values():
                    self.assertTrue(clip.tracks, clip.name)
                    for name, keys in clip.tracks.items():
                        self.assertEqual(keys.shape, (round(clip.seconds * clips.FPS) + 1, 6))
                        if clip.loop:
                            self.assertTrue(np.array_equal(keys[0], keys[-1]), f"{clip.name} {name}")

    def test_no_joint_turns_past_its_limit_in_any_posture(self):
        for creature in (crawler(), mass()):
            for sleep in fiche.POSTURES:
                for clip in clips.make(dataclasses.replace(creature, sleep=sleep)).values():
                    for name, keys in clip.tracks.items():
                        if name != fiche.ROOT:
                            most = float(np.abs(keys[:, :3]).max())
                            self.assertLessEqual(most, clips.MAX_TURN, f"{creature.plan} {sleep} {clip.name} {name}")

    def test_awake_gets_up_from_the_posture_and_ends_standing(self):
        for creature in (crawler(), mass()):
            for sleep in fiche.POSTURES:
                posed = dataclasses.replace(creature, sleep=sleep)
                rest, awake = clips.posture(posed), clips.make(posed)["Awake"]
                for name, values in rest.items():
                    keys = awake.tracks.get(name, np.zeros((16, 6)))
                    self.assertTrue(np.allclose(keys[0], values), f"{creature.plan} {sleep} {name}")
                    self.assertTrue(np.array_equal(keys[-1], np.zeros(6)), f"{creature.plan} {sleep} {name}")

    def test_a_posture_lies_on_the_ground(self):
        for creature in (crawler(), mass()):
            for sleep in ("belly_up", "head_on_paws"):
                posed = dataclasses.replace(creature, sleep=sleep)
                self.assertLess(abs(clips.lowest(posed, clips.posture(posed))), 0.35, f"{creature.plan} {sleep}")


class Crawler(unittest.TestCase):
    def setUp(self):
        self.fiche = crawler()
        self.made = clips.make(self.fiche)

    def test_the_bend_of_its_body_runs_down_the_tail(self):
        for name in ("Walk", "Run"):
            tracks = self.made[name].tracks
            peaks = [int(np.argmax(tracks[part][:-1, clips.RY])) for part in ("Tail", "Tail2")]
            keys = len(tracks["Tail"]) - 1
            # The tip of the tail follows its root, some keys later and less than half a turn.
            self.assertTrue(0 < (peaks[1] - peaks[0]) % keys < keys / 2, f"{name} {peaks}")

    def test_its_hips_turn_against_its_shoulders(self):
        walk = self.made["Walk"]
        turns = [clips.pose_at(self.fiche, walk, key / clips.FPS) for key in range(round(walk.seconds * clips.FPS))]
        shoulders = np.asarray([turn["Body"][0, 2] for turn in turns])
        hips = np.asarray([turn["Hips"][0, 2] for turn in turns])
        self.assertLess(float(shoulders @ hips), 0.0)

    def test_a_foot_goes_back_on_the_ground_and_comes_forward_in_the_air(self):
        for name in ("Walk", "Run"):
            for leg in LEGS:
                foot = next(volume.b for volume in self.fiche.volumes if volume.bone == leg)
                at = path(self.fiche, self.made[name], leg, foot)
                forward = np.diff(at[:, 2]) < 0.0
                high = (at[1:, 1] + at[:-1, 1]) / 2.0
                self.assertGreater(high[forward].mean(), high[~forward].mean() + 0.05, f"{name} {leg}")
                self.assertGreater(float(np.ptp(at[:, 2])), 0.2, f"{name} {leg}")

    def test_a_diagonal_steps_together(self):
        tracks = self.made["Walk"].tracks
        self.assertTrue(np.allclose(tracks["LegFL"][:, clips.RX], tracks["LegBR"][:, clips.RX]))
        self.assertTrue(np.allclose(tracks["LegFR"][:, clips.RX], tracks["LegBL"][:, clips.RX]))
        self.assertGreater(float(np.abs(tracks["LegFL"] - tracks["LegFR"])[:, clips.RX].max()), 10.0)

    def test_without_legs_it_bends_more(self):
        snake = clips.make(crawler(legs=False))
        bend = lambda made: float(np.abs(made["Walk"].tracks["Tail"][:, clips.RY]).max())  # noqa: E731
        self.assertGreater(bend(snake), 1.2 * bend(self.made))


class Mass(unittest.TestCase):
    def setUp(self):
        self.fiche = mass()
        self.made = clips.make(self.fiche)

    def walked(self, creature: fiche.Fiche, clip: clips.Clip) -> dict[str, np.ndarray]:
        return {each.name: path(creature, clip, each.name, each.pivot) for each in creature.bones}

    def test_what_is_on_the_ground_does_not_slide(self):
        # Seen from the creature the ground runs back at one speed: every piece that rests on it
        # goes back just that much from a key to the next, whichever the piece.
        for creature in (self.fiche, mass(segments=False)):
            for name in ("Walk", "Run"):
                clip = clips.make(creature)[name]
                speeds = []
                for each in creature.bones:
                    at = path(creature, clip, each.name, each.pivot)
                    low = at[:, 1] < each.pivot[1] + 1e-6
                    resting = low[1:] & low[:-1]
                    self.assertGreaterEqual(int(resting.sum()), 3, f"{name} {each.name}")
                    speeds += np.diff(at[:, 2])[resting].tolist()
                self.assertGreater(min(speeds), 0.0, name)
                self.assertAlmostEqual(min(speeds), max(speeds), places=6, msg=name)

    def test_the_sole_of_a_piece_that_rests_does_not_slide_nor_sink(self):
        # The point of it on the ground, and not only its pivot: a piece that holds on does not tip.
        for name in ("Walk", "Run"):
            clip = self.made[name]
            for each in self.fiche.bones:
                pivot = path(self.fiche, clip, each.name, each.pivot)
                sole = path(self.fiche, clip, each.name, (0.0, 0.0, each.pivot[2]))
                low = pivot[:, 1] < each.pivot[1] + 1e-6
                self.assertTrue(np.allclose(sole[low, 1], 0.0), f"{name} {each.name}")
                self.assertTrue(np.allclose(sole[low, 2], pivot[low, 2]), f"{name} {each.name}")
            deepest = min(
                clips.lowest(self.fiche, {bone: keys[at] for bone, keys in clip.tracks.items()})
                for at in range(round(clip.seconds * clips.FPS) + 1)
            )
            self.assertGreater(deepest, -0.03, name)

    def test_a_piece_may_hang_from_a_bone_the_wave_does_not_know(self):
        humped = dataclasses.replace(self.fiche, bones=tuple(
            each if each.name != "Head" else bone("Head", "Hump", *each.pivot)
            for each in (self.fiche.bones[0], bone("Hump", "Body", 0.0, 1.2, 0.0), *self.fiche.bones[1:])
        ))  # fmt: skip
        walk = clips.make(humped)["Walk"]
        expected = self.walked(self.fiche, self.made["Walk"])["Head"]
        self.assertTrue(np.allclose(self.walked(humped, walk)["Head"], expected))

    def test_the_wave_goes_from_the_tail_to_the_head(self):
        at = self.walked(self.fiche, self.made["Walk"])
        keys = len(at["Body"]) - 1
        peaks = [int(np.argmax(at[name][:-1, 1])) for name in ("Tail2", "Tail", "Body", "Head")]
        for behind, ahead in zip(peaks, peaks[1:]):
            self.assertTrue(0 < (ahead - behind) % keys < keys / 2, peaks)

    def test_it_draws_together_and_stretches(self):
        at = self.walked(self.fiche, self.made["Walk"])
        apart = at["Tail"][:, 2] - at["Body"][:, 2]
        self.assertGreater(float(np.ptp(apart)), 0.1)
        # And never so far that a piece comes off the next one.
        self.assertLess(float(np.abs(apart - 1.0).max()), 0.5)


class Doors(unittest.TestCase):
    """How another plan, and what a creature has beyond its plan, come in without touching `clips`."""

    def test_a_plan_is_the_module_of_its_name(self):
        plan = types.ModuleType("gen.clips_flock")
        plan.posture = lambda creature, pose, put: put(["Head"], rx=10.0)
        plan.MOVES = {
            name: clips.Move(1.0, lambda creature, t, add: add(["Body"], clips.TY, np.sin(2 * np.pi * t)))
            for name in clips.CLIPS
        }
        with mock.patch.dict(sys.modules, {"gen.clips_flock": plan}):
            made = clips.make(dataclasses.replace(mass(), plan="flock"))
        self.assertEqual(tuple(made), clips.CLIPS)
        self.assertEqual(made["Awake"].tracks["Head"][0, clips.RX], 10.0)

    def test_the_extras_move_what_the_plan_does_not_know(self):
        extras = types.ModuleType("gen.clips_extras")
        extras.posture = lambda creature, pose, put: put(["WingL"], rz=30.0)
        extras.move = lambda creature, name, t, add: add(["WingL"], clips.RZ, 5.0 * np.sin(2 * np.pi * t / t[-1]))
        plain = quadruped()
        winged = dataclasses.replace(plain, bones=(*plain.bones, bone("WingL", "Body", -0.5, 1.6, 0.0)))
        with mock.patch.dict(sys.modules, {"gen.clips_extras": extras}):
            made = clips.make(winged)
        self.assertEqual(made["Awake"].tracks["WingL"][0, clips.RZ], 30.0)
        self.assertGreater(float(made["Walk"].tracks["WingL"][:, clips.RZ].max()), 4.0)
        self.assertTrue(np.array_equal(made["Walk"].tracks["LegFL"], clips.make(plain)["Walk"].tracks["LegFL"]))


if __name__ == "__main__":
    unittest.main()
