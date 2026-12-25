"""The clips of what the Legendary creatures have beyond a body plan: wings, three heads, tentacles."""

import dataclasses
import unittest
from unittest import mock

import numpy as np

from gen import clips, fiche
from gen.fiche import PLANS

from .helpers import fiche_of, quadruped, vol
from .test_clips_plans import FICHAS, bone, crawler, mass, path

RX, RY = clips.RX, clips.RY


def winged() -> fiche.Fiche:
    """The small quadruped with a neck under its head and a folded wing in two pieces to each side."""
    base = quadruped()
    bones = [dataclasses.replace(each, parent="Neck") if each.name == "Head" else each for each in base.bones]
    bones.insert(1, bone("Neck", "Body", 0.0, 1.3, -0.8))
    volumes = [*base.volumes, vol("neck", "Neck", a=(0.0, 1.3, -0.9), radii=(0.3, 0.3, 0.3))]
    for side, x in (("L", -0.7), ("R", 0.7)):
        bones += [bone("Wing" + side, "Body", x, 1.6, -0.4), bone("Pinion" + side, "Wing" + side, x, 1.6, 0.2)]
        volumes.append(vol("wing" + side, "Wing" + side, "capsule", (x, 1.6, -0.4), (x, 1.6, 0.2), (0.1, 0.1, 0.1)))
        volumes.append(vol("pinion" + side, "Pinion" + side, "capsule", (x, 1.6, 0.2), (x, 1.6, 1.4), (0.1, 0.1, 0.1)))
    return dataclasses.replace(base, bones=tuple(bones), volumes=tuple(volumes))


def three_headed() -> fiche.Fiche:
    """The small crawler with a neck under its head, and one more neck and head to each side."""
    base = crawler()
    bones = [dataclasses.replace(each, parent="Neck") if each.name == "Head" else each for each in base.bones]
    bones.insert(1, bone("Neck", "Body", 0.0, 0.8, -0.8))
    volumes = [*base.volumes, vol("neck", "Neck", a=(0.0, 0.8, -0.9), radii=(0.3, 0.3, 0.3))]
    for side, x in (("L", -0.6), ("R", 0.6)):
        bones += [bone("Neck" + side, "Body", x, 0.8, -0.8), bone("Head" + side, "Neck" + side, x, 0.8, -1.3)]
        volumes.append(vol("neck" + side, "Neck" + side, a=(x, 0.8, -1.0), radii=(0.2, 0.2, 0.4)))
        volumes.append(vol("head" + side, "Head" + side, a=(x, 0.8, -1.6), radii=(0.2, 0.2, 0.4)))
    return dataclasses.replace(base, bones=tuple(bones), volumes=tuple(volumes))


def tentacled() -> fiche.Fiche:
    """A shell high on six arms, each with its end on the ground."""
    bones = [bone("Body", None, 0.0, 2.0, 0.0), bone("Head", "Body", 0.0, 1.8, -1.0)]
    volumes = [vol("shell", a=(0.0, 2.0, 0.0), radii=(1.0, 1.0, 1.2)), vol("head", "Head", a=(0.0, 1.8, -1.4), radii=(0.4, 0.4, 0.4))]
    for row, z in zip("FMB", (-1.2, 0.0, 1.2)):
        for side, x in (("L", -1.0), ("R", 1.0)):
            arm = row + side
            bones += [bone("Arm" + arm, "Body", x, 1.6, z / 2), bone("Tip" + arm, "Arm" + arm, x * 2, 0.9, z)]
            volumes.append(vol("arm" + arm, "Arm" + arm, "capsule", (x, 1.6, z / 2), (x * 2, 0.9, z), (0.2, 0.2, 0.2)))
            volumes.append(vol("tip" + arm, "Tip" + arm, "capsule", (x * 2, 0.9, z), (x * 2.2, 0.2, z), (0.2, 0.2, 0.2)))
    return fiche_of(volumes, bones, plan="tentacled", sleep="standing", size=(4.8, 3.0, 3.4))


class Extras(unittest.TestCase):
    def test_one_without_any_of_these_moves_as_its_plan_says(self):
        # A neck alone is moved by its own plan, but in a quadruped, whose plan knows of none.
        necked = dataclasses.replace(mass(), bones=(*mass().bones, bone("Neck", "Body", 0.0, 0.7, -0.5)))
        for creature in (quadruped(), crawler(), mass(), necked):
            with self.subTest(creature.plan):
                with mock.patch.object(clips, "_module", lambda name, real=clips._module: None if name == "clips_extras" else real(name)):
                    without = clips.make(creature)
                for name, clip in clips.make(creature).items():
                    self.assertEqual(sorted(clip.tracks), sorted(without[name].tracks), name)
                    for each, keys in clip.tracks.items():
                        self.assertTrue(np.array_equal(keys, without[name].tracks[each]), f"{name} {each}")

    def test_every_clip_loops_and_no_joint_turns_past_its_limit(self):
        for creature in (winged(), three_headed(), tentacled()):
            for clip in clips.make(creature).values():
                for name, keys in clip.tracks.items():
                    with self.subTest(f"{creature.plan} {clip.name} {name}"):
                        if clip.loop:
                            self.assertTrue(np.array_equal(keys[0], keys[-1]))
                        if name != fiche.ROOT:
                            self.assertLessEqual(float(np.abs(keys[:, :3]).max()), clips.MAX_TURN)

    def test_no_joint_of_a_legendary_turns_past_its_limit(self):
        # On its own fiche: what Awake adds goes on top of the posture the pieces rise from.
        for path_ in sorted(FICHAS.glob("*_legendary.toml")):
            for clip in clips.make(fiche.load(path_)).values():
                for name, keys in clip.tracks.items():
                    if name != fiche.ROOT:
                        with self.subTest(f"{path_.stem} {clip.name} {name}"):
                            self.assertLessEqual(float(np.abs(keys[:, :3]).max()), clips.MAX_TURN)

    def test_the_wings_open_as_it_wakes_and_end_folded(self):
        creature = winged()
        awake = clips.make(creature)["Awake"]
        for side, out in (("L", -1.0), ("R", 1.0)):
            tip = path(creature, awake, "Pinion" + side, (0.7 * out, 1.6, 1.4))
            reach = tip[:, 0] * out
            self.assertGreater(float(reach.max()), 0.7 + 1.0, side)
            self.assertTrue(np.allclose(tip[-1], (0.7 * out, 1.6, 1.4)), side)
            # They go up as they open, and not into the ground.
            self.assertGreater(float(tip[int(reach.argmax()), 1]), 1.6, side)

    def test_the_two_wings_are_the_mirror_of_each_other(self):
        creature = winged()
        for name in ("Idle", "Walk"):
            clip = clips.make(creature)[name]
            left, right = clip.tracks["WingL"], clip.tracks["WingR"]
            self.assertTrue(np.allclose(left * (1, -1, -1, -1, 1, 1), right), name)

    def test_no_two_heads_do_the_same_at_the_same_time(self):
        creature = three_headed()
        made = clips.make(creature)
        for name in ("Idle", "Walk"):
            tracks = made[name].tracks
            turns = [tracks[neck][:, RY] for neck in ("Neck", "NeckL", "NeckR")]
            peaks = {int(turn[:-1].argmax()) for turn in turns}
            self.assertEqual(len(peaks), 3, name)

    def test_a_neck_alone_sways_less_than_three(self):
        # Those with one neck were painted, and shown to the user, with 1.5 degrees to each side; the
        # one with three heads, with these. Another number is another animation of an approved beast.
        for made, walk, run in ((winged(), 1.5, 1.5), (three_headed(), 4.5, 6.0)):
            for name, sway in (("Walk", walk), ("Run", run)):
                with self.subTest(made.id, clip=name):
                    keys = clips.make(made)[name].tracks["Neck"][:, 1]
                    # No key falls on the very top of the wave.
                    self.assertAlmostEqual(float(abs(keys).max()), sway, delta=0.1)

    def test_the_side_heads_wake_later_than_the_middle_one(self):
        lying = {neck: (0.0, 40.0, 0.0) for neck in ("Neck", "NeckL", "NeckR")}
        tracks = clips.make(dataclasses.replace(three_headed(), sleep_pose=lying))["Awake"].tracks
        half = len(tracks["Neck"]) // 2
        middle, left, right = (float(tracks[neck][half, RY]) for neck in ("Neck", "NeckL", "NeckR"))
        self.assertLess(middle, left)
        self.assertLess(left, right)
        for neck in lying:
            self.assertAlmostEqual(float(tracks[neck][0, RY]), 40.0)
            self.assertEqual(float(np.abs(tracks[neck][-1]).max()), 0.0)


class Tentacled(unittest.TestCase):
    def test_it_needs_its_six_arms(self):
        self.assertEqual({each[3] for each in PLANS["tentacled"] if each.startswith("Arm")}, set("FMB"))
        self.assertEqual(sum(each.startswith("Tip") for each in PLANS["tentacled"]), 6)
        self.assertLessEqual(len(PLANS["tentacled"]), fiche.MAX_BONES_LEGENDARY)

    def test_a_tripod_is_always_on_the_ground(self):
        creature = tentacled()
        for name in ("Walk", "Run"):
            clip = clips.make(creature)[name]
            feet = []
            for row, z in zip("FMB", (-1.2, 0.0, 1.2)):
                for side, x in (("L", -2.2), ("R", 2.2)):
                    feet.append(path(creature, clip, "Arm" + row + side, (x, 0.0, z))[:, 1])
            high = np.asarray(feet) > 0.12
            self.assertTrue(((~high).sum(axis=0) >= 3).all(), name)
            # And every one of them is lifted once.
            self.assertTrue(high.any(axis=1).all(), name)

    def test_a_planted_foot_goes_back_and_one_in_the_air_comes_forward(self):
        clip = clips.make(tentacled())["Walk"]
        going = np.diff(clip.tracks["ArmFL"][:, clips.TZ])
        self.assertGreater(float(going.max()), 0.0)
        self.assertLess(float(going.min()), 0.0)
        # On the ground longer than in the air.
        self.assertGreater(int((going > 0).sum()), int((going < 0).sum()))

    def test_the_body_breathes_and_its_feet_stay(self):
        creature = tentacled()
        clip = clips.make(creature)["Idle"]
        self.assertGreater(float(np.ptp(clip.tracks[fiche.ROOT][:, clips.TY])), 0.05)
        foot = path(creature, clip, "ArmBR", (2.0, 0.9, 1.2))
        self.assertLess(float(np.ptp(foot[:, 1])), 1e-6)


if __name__ == "__main__":
    unittest.main()
