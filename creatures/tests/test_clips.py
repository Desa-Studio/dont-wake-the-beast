import dataclasses
import unittest

import numpy as np

from gen import clips, fiche

from .helpers import FACE_DOWN, fiche_of, quadruped, vol

LEGS = ("LegFL", "LegFR", "LegBL", "LegBR")


def track(clip: clips.Clip, bone: str) -> np.ndarray:
    """The keys of a bone, or zeros when it has no track: it stays at rest."""
    keys = round(clip.seconds * clips.FPS) + 1
    return clip.tracks.get(bone, np.zeros((keys, 6)))


class Make(unittest.TestCase):
    def setUp(self):
        self.fiche = quadruped()
        self.made = clips.make(self.fiche)

    def test_there_are_six_clips_and_only_awake_plays_once(self):
        self.assertEqual(tuple(self.made), clips.CLIPS)
        self.assertEqual([name for name, clip in self.made.items() if not clip.loop], ["Awake"])

    def test_every_track_has_a_key_each_fifteenth_of_a_second(self):
        for clip in self.made.values():
            for keys in clip.tracks.values():
                self.assertEqual(keys.shape, (round(clip.seconds * clips.FPS) + 1, 6), clip.name)

    def test_a_looping_clip_ends_where_it_starts(self):
        for clip in self.made.values():
            if clip.loop:
                for bone, keys in clip.tracks.items():
                    self.assertTrue(np.array_equal(keys[0], keys[-1]), f"{clip.name} {bone}")

    def test_a_bone_that_stays_at_rest_has_no_track(self):
        for clip in self.made.values():
            for bone, keys in clip.tracks.items():
                self.assertTrue(np.abs(keys).max() > 0, f"{clip.name} {bone}")

    def test_sleep_hides_the_eyes_and_idle_shows_them(self):
        eyed = dataclasses.replace(
            self.fiche, bones=(*self.fiche.bones, fiche.Bone("Eyes", "Head", (0.0, 1.3, -1.5), True))
        )
        made = clips.make(eyed)
        self.assertEqual(made["Sleep"].hidden, ("Eyes",))
        self.assertEqual(made["Stir"].hidden, ("Eyes",))
        for name in ("Awake", "Idle", "Walk", "Run"):
            self.assertEqual(made[name].hidden, (), name)
        self.assertEqual(self.made["Sleep"].hidden, ())

    def test_sleep_has_a_bubble_that_grows_and_bursts(self):
        bubble = self.made["Sleep"].bubble
        self.assertEqual(len(bubble), round(self.made["Sleep"].seconds * clips.FPS) + 1)
        # The first breath: it grows key after key and is gone in the next one.
        burst = next(k for k in range(1, len(bubble)) if bubble[k] == 0.0 and bubble[k - 1] > 0.0)
        self.assertGreater(burst, 5)
        self.assertTrue((np.diff(bubble[:burst]) > 0).all())
        self.assertIsNone(self.made["Idle"].bubble)

    def test_awake_goes_from_the_sleep_posture_to_idle(self):
        rest = clips.posture(self.fiche)
        awake, idle = self.made["Awake"], self.made["Idle"]
        for bone in (b.name for b in self.fiche.bones):
            self.assertTrue(np.allclose(track(awake, bone)[0], rest[bone]), bone)
            self.assertTrue(np.allclose(track(awake, bone)[-1], track(idle, bone)[0]), bone)

    def test_a_quadruped_walks_on_diagonals(self):
        walk = self.made["Walk"]
        swing = {leg: track(walk, leg)[:, 0] for leg in LEGS}
        self.assertGreater(np.abs(swing["LegFL"]).max(), 10.0)
        self.assertTrue(np.allclose(swing["LegFL"], swing["LegBR"]))
        self.assertTrue(np.allclose(swing["LegFL"], -swing["LegFR"]))
        self.assertTrue(np.allclose(swing["LegFR"], swing["LegBL"]))

    def test_no_joint_turns_more_than_75_degrees(self):
        for sleep in fiche.POSTURES:
            for clip in clips.make(dataclasses.replace(self.fiche, sleep=sleep)).values():
                for bone, keys in clip.tracks.items():
                    if bone != fiche.ROOT:
                        self.assertLessEqual(float(np.abs(keys[:, :3]).max()), clips.MAX_TURN, f"{sleep} {clip.name} {bone}")

    def test_a_lying_creature_rests_its_belly_on_the_ground(self):
        # The belly of the test creature is 0.6 studs over the ground: lying, it comes down that
        # much and no more, or it would sink into the ground.
        flat = clips.posture(dataclasses.replace(self.fiche, sleep="head_on_paws"))
        self.assertAlmostEqual(float(flat["Body"][4]), -0.6, places=6)
        # Curled up it leans on one flank, so it comes down a little less: the low flank rests.
        curled = clips.posture(dataclasses.replace(self.fiche, sleep="curl"))
        self.assertGreater(float(curled["Body"][4]), -0.6)
        self.assertLess(float(curled["Body"][4]), -0.4)

    def test_a_creature_on_its_back_rests_on_its_lowest_point(self):
        # Rolled over, with its legs in the air and its head back: whatever ends up lowest, the
        # back or the head, is on the ground, neither under it nor over it.
        on_back = dataclasses.replace(self.fiche, sleep="belly_up")
        pose = clips.posture(on_back)
        self.assertEqual(float(pose["Body"][2]), 180.0)
        self.assertAlmostEqual(clips.lowest(on_back, pose), 0.0, places=6)
        self.assertGreater(float(pose["LegFL"][0]), 0.0)
        self.assertLess(float(pose["LegBL"][0]), 0.0)

    def test_a_fiche_that_poses_its_sleep_is_turned_so_and_let_down_to_the_ground(self):
        posed = dataclasses.replace(self.fiche, sleep="curl", sleep_pose={"Head": (-40.0, 0.0, 0.0)})
        pose = clips.posture(posed)
        self.assertEqual(pose["Head"][:3].tolist(), [-40.0, 0.0, 0.0])
        self.assertAlmostEqual(clips.lowest(posed, pose), 0.0, places=6)
        # A fiche that says nothing keeps the posture as it always was.
        plain = clips.posture(dataclasses.replace(self.fiche, sleep="curl"))
        self.assertEqual(plain["Head"][:3].tolist(), [20.0, 55.0, 0.0])

    def test_the_lowest_point_of_a_standing_creature_is_its_feet(self):
        # The legs of the test creature are capsules that end 0.2 up with a radius of 0.25.
        standing = {bone.name: np.zeros(6) for bone in self.fiche.bones}
        self.assertAlmostEqual(clips.lowest(self.fiche, standing), -0.05, places=6)

    def test_the_lowest_point_counts_the_tip_of_a_tapered_capsule(self):
        # The same legs, 0.25 thick at the top, brought to a tip of 0.05 at the foot, 0.2 up.
        def legs(change):
            return dataclasses.replace(self.fiche, volumes=tuple(
                change(volume) if volume.name.startswith("leg") else volume for volume in self.fiche.volumes
            ))  # fmt: skip

        standing = {bone.name: np.zeros(6) for bone in self.fiche.bones}
        pointed = legs(lambda leg: dataclasses.replace(leg, tip=0.05))
        self.assertAlmostEqual(clips.lowest(pointed, standing), 0.15, places=6)
        # Upside down, with the tip at the hip, the thick end is the one on the ground.
        upturned = legs(lambda leg: dataclasses.replace(leg, a=leg.b, b=leg.a, tip=0.05))
        self.assertAlmostEqual(clips.lowest(upturned, standing), -0.05, places=6)

    def test_a_lying_creature_counts_the_tip_of_a_tapered_belly(self):
        # A body that is a capsule 0.6 thick at 1.2 up and 0.3 thick at 1.0 up: its underside is
        # 0.6 up, under the thick end, and not the 0.4 of a capsule 0.6 thick all along.
        torso = dataclasses.replace(
            self.fiche.volumes[0], shape="capsule", a=(0.0, 1.2, -0.5), b=(0.0, 1.0, 0.5), radii=(0.6, 0.6, 0.6), tip=0.3
        )
        tapered = dataclasses.replace(self.fiche, sleep="head_on_paws", volumes=(torso, *self.fiche.volumes[1:]))
        self.assertAlmostEqual(float(clips.posture(tapered)["Body"][4]), -0.6, places=6)

    def test_each_posture_is_different(self):
        poses = []
        for sleep in fiche.POSTURES:
            pose = clips.posture(dataclasses.replace(self.fiche, sleep=sleep))
            poses.append(np.concatenate([pose[b.name] for b in self.fiche.bones]).round(3).tolist())
        self.assertEqual(len({str(pose) for pose in poses}), 4)

    def test_a_plan_without_animations_is_named(self):
        with self.assertRaises(fiche.FicheError) as raised:
            clips.make(fiche_of([vol("ball")], plan="mass"))
        self.assertEqual(raised.exception.field, "plan")


def keys_of(clip: clips.Clip) -> list[dict[str, np.ndarray]]:
    """Every key of a clip: the six numbers of each bone that moves."""
    count = round(clip.seconds * clips.FPS) + 1
    return [{bone: values[at] for bone, values in clip.tracks.items()} for at in range(count)]


class Asleep(unittest.TestCase):
    """Sleep and Stir are played lying down: whatever moves, nothing of the creature goes under the ground."""

    def setUp(self):
        # It sleeps face down, on the point of the horn of its head.
        self.fiche = quadruped(FACE_DOWN)
        self.rest = clips.posture(self.fiche)
        self.made = clips.make(self.fiche)

    def test_nothing_goes_under_the_ground_while_it_sleeps(self):
        hornless = dataclasses.replace(self.fiche, volumes=tuple(v for v in self.fiche.volumes if v.name != "horn"))
        self.assertAlmostEqual(clips.lowest(self.fiche, self.rest), 0.0, places=6)
        self.assertGreater(clips.lowest(hornless, self.rest), 0.01)
        # Curled up, with a pose of its own: as every posture a fiche poses, it rests on the ground.
        curled = dataclasses.replace(quadruped(), sleep_pose={"Head": (20.0, 55.0, 0.0)})
        self.assertAlmostEqual(clips.lowest(curled, clips.posture(curled)), 0.0, places=6)
        for name, creature in (("face down", self.fiche), ("curled up", curled)):
            made = clips.make(creature)
            for clip in (made["Sleep"], made["Stir"]):
                for at, key in enumerate(keys_of(clip)):
                    self.assertGreaterEqual(clips.lowest(creature, key), -1e-6, f"{name}, {clip.name}, key {at}")

    def test_a_posture_under_the_ground_is_not_lifted_out_of_it(self):
        # The test creature curls up with its folded legs under the ground. Sleep starts in that
        # posture, where the check that it sleeps on the ground measures it, and Awake starts
        # from it too; no key of the two clips goes deeper than it.
        sunk = quadruped()
        rest = clips.posture(sunk)
        resting = clips.lowest(sunk, rest)
        self.assertLess(resting, -0.1)
        made = clips.make(sunk)
        for bone in (b.name for b in sunk.bones):
            self.assertTrue(np.allclose(track(made["Sleep"], bone)[0], rest[bone]), bone)
        for clip in (made["Sleep"], made["Stir"]):
            lows = [clips.lowest(sunk, key) for key in keys_of(clip)]
            self.assertGreaterEqual(min(lows), resting - 1e-6, clip.name)

    def test_a_sleeping_creature_still_breathes(self):
        heights = track(self.made["Sleep"], "Body")[:, clips.TY]
        at_rest = float(self.rest["Body"][clips.TY])
        # Breathing in lifts it off the ground, and breathing out lets it down to where it rests:
        # no lower, or the point it rests on would sink.
        self.assertGreater(float(heights.max()), at_rest + 0.03)
        self.assertAlmostEqual(float(heights.min()), at_rest, places=6)
        out = int(np.argmin(heights))
        self.assertAlmostEqual(clips.lowest(self.fiche, keys_of(self.made["Sleep"])[out]), 0.0, places=6)

    def test_stir_lifts_the_body_when_the_legs_push(self):
        at_rest = float(self.rest["Body"][clips.TY])
        legless = dataclasses.replace(self.fiche, volumes=tuple(v for v in self.fiche.volumes if not v.name.startswith("leg")))
        deepest, without_legs = 0.0, 0.0
        for at, key in enumerate(keys_of(self.made["Stir"])):
            # The same key with the body no higher than it rests: how far under the ground it would be.
            unlifted = dict(key, Body=np.where(np.arange(6) == clips.TY, at_rest, key["Body"]))
            under = -clips.lowest(self.fiche, unlifted)
            self.assertAlmostEqual(float(key["Body"][clips.TY]) - at_rest, max(under, 0.0), places=6, msg=f"key {at}")
            if under > deepest:
                deepest, without_legs = under, -clips.lowest(legless, unlifted)
        # Where it would be deepest it is a leg that pushes: without its legs it would hardly be under.
        self.assertGreater(deepest, 0.05)
        self.assertLess(without_legs, deepest / 4.0)


class PoseAt(unittest.TestCase):
    def setUp(self):
        self.fiche = quadruped()
        quarter = np.zeros((2, 6))
        quarter[:, 2] = 90.0  # the body rolls a quarter turn
        nod = np.zeros((2, 6))
        nod[1, 1] = 90.0  # the head turns over the clip
        self.clip = clips.Clip("Test", 1 / clips.FPS, False, {"Body": quarter, "Head": nod}, (), None)

    def at(self, matrix, point):
        return (matrix @ np.append(np.asarray(point, dtype=np.float64), 1.0))[:3]

    def test_a_bone_without_a_track_follows_its_parent(self):
        pose = clips.pose_at(self.fiche, self.clip, 0.0)
        self.assertTrue(np.allclose(pose["LegFL"], pose["Body"]))

    def test_a_child_turns_round_its_pivot_and_with_its_parent(self):
        pose = clips.pose_at(self.fiche, self.clip, 1 / clips.FPS)
        pivot = next(b.pivot for b in self.fiche.bones if b.name == "Head")
        # The pivot of the head is where the body takes it, whatever the head does.
        self.assertTrue(np.allclose(self.at(pose["Head"], pivot), self.at(pose["Body"], pivot)))
        self.assertFalse(np.allclose(pose["Head"], pose["Body"]))

    def test_the_body_turns_round_its_own_pivot(self):
        pose = clips.pose_at(self.fiche, self.clip, 0.0)
        pivot = self.fiche.bones[0].pivot
        self.assertTrue(np.allclose(self.at(pose["Body"], pivot), pivot))
        above = (pivot[0], pivot[1] + 1.0, pivot[2])
        self.assertTrue(np.allclose(self.at(pose["Body"], above), (pivot[0] - 1.0, pivot[1], pivot[2])))

    def test_between_two_keys_the_pose_is_half_way(self):
        half = clips.pose_at(self.fiche, self.clip, 0.5 / clips.FPS)
        expected = clips.Clip("Half", 1 / clips.FPS, False, {"Body": self.clip.tracks["Body"], "Head": np.full((2, 6), [0, 45.0, 0, 0, 0, 0])}, (), None)
        self.assertTrue(np.allclose(half["Head"], clips.pose_at(self.fiche, expected, 0.0)["Head"]))

    def test_a_looping_clip_wraps_and_one_that_plays_once_holds_its_end(self):
        walk = clips.make(self.fiche)["Walk"]
        late = clips.pose_at(self.fiche, walk, walk.seconds + 0.2)
        self.assertTrue(np.allclose(late["LegFL"], clips.pose_at(self.fiche, walk, 0.2)["LegFL"]))
        held = clips.pose_at(self.fiche, self.clip, 5.0)
        self.assertTrue(np.allclose(held["Head"], clips.pose_at(self.fiche, self.clip, 1 / clips.FPS)["Head"]))


if __name__ == "__main__":
    unittest.main()
