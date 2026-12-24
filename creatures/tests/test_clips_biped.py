"""The clips of a biped: a colossus that goes on its knuckles, as a gorilla."""

import dataclasses
import unittest

import numpy as np

from gen import clips, fiche
from gen.fiche import Bone

from .helpers import fiche_of, vol

LIMBS = ("ArmL", "ArmR", "LegL", "LegR")


def biped() -> fiche.Fiche:
    """A small one: a leaning body, a head before it, long arms in front and short legs behind."""
    bones = [Bone("Body", None, (0.0, 2.0, 0.2), False), Bone("Head", "Body", (0.0, 2.8, -0.8), False)]
    volumes = [
        vol("torso", "Body", "capsule", (0.0, 1.6, 0.6), (0.0, 2.6, -0.3), (0.7, 0.7, 0.7)),
        vol("head", "Head", a=(0.0, 2.8, -1.2), radii=(0.4, 0.4, 0.4)),
    ]
    for name, x, y, z in (("ArmL", -0.9, 2.6, -0.3), ("ArmR", 0.9, 2.6, -0.3), ("LegL", -0.5, 1.3, 0.7), ("LegR", 0.5, 1.3, 0.7)):
        bones.append(Bone(name, "Body", (x, y, z), False))
        volumes.append(vol(name.lower(), name, "capsule", (x, y, z), (x, 0.2, z), (0.2, 0.2, 0.2)))
    return fiche_of(volumes, bones, plan="biped", sleep="head_on_paws", size=(2.4, 3.4, 3.0))


def path(creature: fiche.Fiche, clip: clips.Clip, name: str) -> np.ndarray:
    """Where the end of a limb is at every key of the clip."""
    end = np.append(next(volume.b for volume in creature.volumes if volume.bone == name), 1.0)
    keys = range(round(clip.seconds * clips.FPS) + 1)
    return np.asarray([(clips.pose_at(creature, clip, key / clips.FPS)[name] @ end)[:3] for key in keys])


class Biped(unittest.TestCase):
    def setUp(self):
        self.fiche = biped()
        self.made = clips.make(self.fiche)

    def test_it_has_six_clips_that_loop_without_a_jump(self):
        self.assertEqual(tuple(self.made), clips.CLIPS)
        for clip in self.made.values():
            self.assertTrue(clip.tracks, clip.name)
            for name, keys in clip.tracks.items():
                self.assertEqual(keys.shape, (round(clip.seconds * clips.FPS) + 1, 6))
                if clip.loop:
                    # The last key is made equal to the first: a move that does not come round shows
                    # as a last step longer than any other.
                    steps = np.abs(np.diff(keys, axis=0)).max(axis=1)
                    self.assertLessEqual(steps[-1], 1.35 * steps[:-1].max() + 1e-9, f"{clip.name} {name}")

    def test_no_joint_turns_past_its_limit_in_any_posture(self):
        for sleep in fiche.POSTURES:
            for clip in clips.make(dataclasses.replace(self.fiche, sleep=sleep)).values():
                for name, keys in clip.tracks.items():
                    if name != fiche.ROOT:
                        self.assertLessEqual(float(np.abs(keys[:, :3]).max()), clips.MAX_TURN, f"{sleep} {clip.name} {name}")

    def test_a_posture_lies_on_the_ground_and_awake_leaves_it_standing(self):
        for sleep in fiche.POSTURES:
            posed = dataclasses.replace(self.fiche, sleep=sleep)
            rest, awake = clips.posture(posed), clips.make(posed)["Awake"]
            self.assertLess(abs(clips.lowest(posed, rest)), 0.35, sleep)
            for name, values in rest.items():
                keys = awake.tracks.get(name, np.zeros((16, 6)))
                self.assertTrue(np.allclose(keys[0], values), f"{sleep} {name}")
                self.assertTrue(np.array_equal(keys[-1], np.zeros(6)), f"{sleep} {name}")

    def test_it_walks_an_arm_with_the_leg_across_from_it(self):
        turn = {limb: self.made["Walk"].tracks[limb][:-1, clips.RX] for limb in LIMBS}
        for arm, across, beside in (("ArmL", "LegR", "LegL"), ("ArmR", "LegL", "LegR")):
            self.assertGreater(np.corrcoef(turn[arm], turn[across])[0, 1], 0.95)
            self.assertLess(np.corrcoef(turn[arm], turn[beside])[0, 1], 0.0)

    def test_it_gallops_with_both_arms_and_then_both_legs(self):
        turn = {limb: self.made["Run"].tracks[limb][:-1, clips.RX] for limb in LIMBS}
        self.assertGreater(np.corrcoef(turn["ArmL"], turn["ArmR"])[0, 1], 0.7)
        self.assertGreater(np.corrcoef(turn["LegL"], turn["LegR"])[0, 1], 0.7)
        self.assertLess(np.corrcoef(turn["ArmL"], turn["LegL"])[0, 1], 0.0)

    def test_it_neither_sinks_nor_floats_as_it_goes(self):
        still = clips.lowest(self.fiche, {bone.name: np.zeros(6) for bone in self.fiche.bones})
        for name, hop in (("Walk", 0.02), ("Run", 0.15)):
            clip = self.made[name]
            for key in range(len(clip.tracks["Body"])):
                pose = {bone: keys[key] for bone, keys in clip.tracks.items()}
                low = clips.lowest(self.fiche, pose) - still
                self.assertGreater(low, -0.01, f"{name} {key}")
                self.assertLess(low, hop, f"{name} {key}")

    def test_walking_the_limbs_that_hold_it_are_near_the_ground_and_go_back(self):
        rest = 0.2  # how high the end of a limb is, standing: the centre of its ball
        for limb in LIMBS:
            at = path(self.fiche, self.made["Walk"], limb)
            back = np.diff(at[:, 2]) > 0.0
            self.assertGreater(back.mean(), 0.5, limb)
            self.assertLess(float(np.abs(at[:-1, 1][back] - rest).max()), 0.15, limb)

    def test_galloping_its_arms_land_on_the_ground_and_hold_it(self):
        keys = round(self.made["Run"].seconds * clips.FPS)
        for limb, landed in (("ArmL", slice(0, 4)), ("LegL", slice(5, 8))):
            at = path(self.fiche, self.made["Run"], limb)[:keys, 1]
            self.assertLess(float(at[landed].max()), 0.45, f"{limb} {at.round(2)}")

    def test_lying_on_its_belly_its_hands_and_feet_are_on_the_ground(self):
        pose = clips.key_matrices(self.fiche, clips.posture(self.fiche))
        for limb in LIMBS:
            end = np.append(next(volume.b for volume in self.fiche.volumes if volume.bone == limb), 1.0)
            self.assertAlmostEqual(float((pose[limb] @ end)[1]), 0.2, delta=0.12, msg=limb)

    def test_it_gets_up_on_one_arm_and_then_on_the_other(self):
        posed = dataclasses.replace(self.fiche, sleep="standing")
        left, right = (clips.make(posed)["Awake"].tracks[arm][:, clips.RX] for arm in ("ArmL", "ArmR"))
        self.assertLess(int(np.argmax(left)), int(np.argmax(right)))

    def test_standing_still_its_knuckles_do_not_slide(self):
        for limb in LIMBS:
            at = path(self.fiche, self.made["Idle"], limb)
            self.assertLess(float(np.ptp(at, axis=0).max()), 0.09, limb)


if __name__ == "__main__":
    unittest.main()
