import json
import tempfile
import unittest
from dataclasses import replace
from pathlib import Path
from unittest import mock

import numpy as np

from gen import asleep, checks, clips, fiche as fiches, pipeline, reduce, sculpt, smooth
from gen.grid import painted

from .helpers import ASLEEP, VALID, as_mesh, fake_reduce, glowing, quadruped

EYES = """
[[bone]]
name = "Eyes"
parent = "Head"
pivot = [0.0, 1.3, -1.6]
glow = true

[[volume]]
name = "eye"
bone = "Eyes"
shape = "box"
a = [0.0, 1.35, -1.6]
radii = [0.4, 0.2, 0.2]
material = "spark"
"""
WITH_EYES = VALID.replace('[[bone]]\nname = "Body"', '[materials.spark]\nmain = "#FFCC00"\nglow = true\n\n[[bone]]\nname = "Body"', 1) + EYES


VOXEL = 'studs_per_brick = 0.1\n' + VALID


def rules(problems) -> set[str]:
    return {problem.rule for problem in problems}


def checked(text: str = VALID) -> list[checks.Problem]:
    """The problems of a fiche, with its meshes cut to their budgets without Blender."""
    built = pipeline.build(quadruped(text))
    return checks.check(built, fake_reduce(built))


def bent(joint: str, how: str, text: str = ASLEEP) -> str:
    """`text` with another table for the posture of one of its joints."""
    before, after = text.split(f"[asleep.pose.{joint}]\n", 1)
    rest = after.partition("\n\n")[2]
    return f"{before}[asleep.pose.{joint}]\n{how}\n\n{rest}"


def swapped(old: str, new: str, text: str = ASLEEP) -> str:
    """`text` with the first `old` of it changed for `new`; it has to be there."""
    if old not in text:
        raise AssertionError(f"{old!r} is not in the fiche")
    return text.replace(old, new, 1)


def halved(shell: smooth.Shell) -> smooth.Shell:
    """A shell with every other triangle of it."""
    return replace(shell, triangles=shell.triangles[::2], colors=shell.colors[::2], outer=shell.outer[::2])


class Build(unittest.TestCase):
    def test_a_build_has_the_grid_the_pieces_the_far_meshes_and_the_clips(self):
        fiche = quadruped()
        built = pipeline.build(fiche)
        self.assertEqual([piece.name for piece in built.pieces], [bone.name for bone in fiche.bones])
        self.assertEqual(tuple(built.clips), ("Sleep", "Stir", "Awake", "Idle", "Walk", "Run"))
        self.assertEqual(built.grid.studs_per_brick, fiche.studs_per_brick)
        for piece in built.pieces:
            self.assertIsInstance(piece.shell, smooth.Shell)
        near = sum(len(piece.shell.triangles) for piece in built.pieces)
        for far in (built.far_sleep, built.far_stand):
            self.assertIsInstance(far, smooth.Shell)
            self.assertTrue(far.outer.all())
            self.assertGreater(len(far.triangles), 0)
            self.assertLess(len(far.triangles), near)

    def test_the_far_sleeping_mesh_lies_lower_than_the_standing_one(self):
        built = pipeline.build(quadruped())
        # The bricks of the far level are big, so the tops can tie: the middles cannot.
        self.assertLess(built.far_sleep.positions[:, 1].mean(), built.far_stand.positions[:, 1].mean() - 0.1)

    def test_a_build_carries_the_creature_lying(self):
        with self.subTest("a fiche with a sculpting skeleton"):
            built = pipeline.build(quadruped(ASLEEP))
            self.assertIsInstance(built.lying, asleep.Lying)
            # Its far mesh asleep is the one of the creature lying, with the cells of the far level.
            self.assertIs(built.far_sleep, built.lying.far)
            self.assertEqual(built.lying.grid.studs_per_brick, built.fiche.studs_per_brick)
            self.assertEqual(built.lying.sunk, asleep.lie(built.fiche, pipeline.FAR_COARSE).sunk)
            self.assertEqual(float(built.far_sleep.positions[:, 1].min()), 0.0)
            # And it breathes: that is all it does asleep, so it has no clips of bones for it.
            self.assertEqual(built.breaths, clips.breaths(built.fiche))
            self.assertEqual(tuple(built.breaths), clips.ASLEEP)
            self.assertEqual(tuple(built.clips), ("Awake", "Idle", "Walk", "Run"))
        with self.subTest("a fiche without one"):
            fiche = quadruped()
            built = pipeline.build(fiche)
            self.assertIsNone(built.lying)
            self.assertEqual(built.breaths, {})
            # As before: its pieces as the first key of its clip Sleep leaves them, sculpted whole.
            pose = clips.pose_at(fiche, built.clips["Sleep"], 0.0)
            far = painted(fiche, sculpt.sculpt(fiche, pose=pose, coarse=pipeline.FAR_COARSE))
            whole = smooth.shell(fiche, far, far.occ, pose=pose)
            for field in ("positions", "triangles", "colors", "outer"):
                self.assertTrue(np.array_equal(getattr(built.far_sleep, field), getattr(whole, field)), field)


class Check(unittest.TestCase):
    def test_a_small_creature_has_no_problems(self):
        self.assertEqual(checked(), [])

    def test_the_caps_are_the_ones_of_the_fiche_and_of_the_reduction(self):
        self.assertEqual((checks.MAX_TRIS_NEAR, checks.MAX_TRIS_FAR), (8000, 1000))
        self.assertEqual((checks.MAX_TRIS_NEAR, checks.MAX_TRIS_FAR), (fiches.MAX_TRIS, reduce.MAX_FAR_TRIS))

    def test_a_creature_over_its_own_ceiling_is_a_problem(self):
        built = pipeline.build(quadruped())
        made = fake_reduce(built)
        # One piece as it was sculpted, not reduced: alone it has more triangles than the ceiling.
        heavy = replace(made, pieces={**made.pieces, "Body": as_mesh(built.pieces[0].shell)})
        count = sum(len(piece.triangles) for piece in heavy.pieces.values())
        self.assertGreater(count, built.fiche.triangles)
        problem = next(p for p in checks.check(built, heavy) if p.rule == "triangles_near")
        self.assertEqual(problem.value, count)
        self.assertEqual(problem.limit, 800)
        self.assertIn(str(count), problem.message)
        self.assertIn("800", problem.message)

    def test_a_creature_over_the_cap_is_a_problem(self):
        built = pipeline.build(quadruped())
        made = fake_reduce(built)
        count = sum(len(piece.triangles) for piece in made.pieces.values())
        self.assertNotIn("triangles_near", rules(checks.check(built, made)))
        # Under the ceiling of its fiche, and over the most any creature may have.
        with mock.patch.object(checks, "MAX_TRIS_NEAR", 10):
            problem = next(p for p in checks.check(built, made) if p.rule == "triangles_near")
        self.assertEqual(problem.value, count)
        self.assertEqual(problem.limit, 10)
        self.assertIn("10", problem.message)

    def test_a_heavy_far_mesh_is_a_problem(self):
        built = pipeline.build(quadruped())
        made = fake_reduce(built)
        budget = reduce.far_budget(built.fiche)
        heavy = replace(made, far_stand=as_mesh(built.far_stand))
        self.assertGreater(len(heavy.far_stand.triangles), budget)
        found = [p for p in checks.check(built, heavy) if p.rule == "triangles_far"]
        self.assertEqual([(p.value, p.limit) for p in found], [(len(heavy.far_stand.triangles), budget)])
        self.assertIn("standing", found[0].message)
        with mock.patch.object(checks, "MAX_TRIS_FAR", 10):
            self.assertEqual([p.limit for p in checks.check(built, made) if p.rule == "triangles_far"], [10, 10])
        with self.subTest("the one of a sleeping body"):
            built = pipeline.build(quadruped(ASLEEP))
            heavy = replace(fake_reduce(built), far_sleep=as_mesh(built.lying.far))
            self.assertGreater(len(heavy.far_sleep.triangles), budget)
            found = [p for p in checks.check(built, heavy) if p.rule == "triangles_far"]
            self.assertEqual([(p.value, p.limit) for p in found], [(len(heavy.far_sleep.triangles), budget)])
            self.assertIn("asleep", found[0].message)

    def test_the_triangles_counted_are_the_ones_of_the_reduced_meshes(self):
        # The shells of the test creature have more triangles than its ceiling before they are
        # reduced: they are not what is counted.
        built = pipeline.build(quadruped())
        self.assertGreater(sum(len(piece.shell.triangles) for piece in built.pieces), built.fiche.triangles)
        self.assertGreater(len(built.far_stand.triangles), reduce.far_budget(built.fiche))
        self.assertEqual(checks.check(built, fake_reduce(built)), [])

    def test_there_is_no_floor_of_bricks(self):
        # The test creature is 16 cells long: its detail is not counted in cells.
        built = pipeline.build(quadruped())
        self.assertLess(max(built.grid.occ.shape), 50)
        self.assertNotIn("detail", rules(checks.check(built, fake_reduce(built))))
        self.assertFalse(hasattr(checks, "MIN_BRICKS_LONG"))

    def test_a_big_head_is_a_problem(self):
        text = VALID.replace("radii = [0.45, 0.4, 0.45]", "radii = [0.9, 0.9, 0.9]")
        self.assertIn("head_share", rules(checked(text)))

    def test_big_eyes_are_a_problem(self):
        self.assertIn("eye_share", rules(checked(WITH_EYES)))

    def test_a_creature_out_of_its_box_is_a_problem(self):
        text = VALID.replace("size = [2.0, 2.0, 3.0]", "size = [1.0, 2.0, 3.0]")
        problem = next(p for p in checked(text) if p.rule == "fits_size")
        self.assertGreater(problem.value, problem.limit)

    def test_feet_off_the_ground_are_a_problem(self):
        text = VALID.replace("b = [-0.5, 0.2, -0.7]", "b = [-0.5, 0.6, -0.7]").replace("b = [-0.5, 0.2, 0.7]", "b = [-0.5, 0.6, 0.7]")
        self.assertIn("feet_on_ground", rules(checked(text)))

    def test_a_creature_that_sleeps_under_the_ground_is_a_problem(self):
        self.assertNotIn("sleeps_on_ground", rules(checked()))
        sunk = clips.posture(quadruped())
        sunk["Body"][4] -= 1.5
        with mock.patch.object(clips, "posture", return_value=sunk):
            problem = next(p for p in checked() if p.rule == "sleeps_on_ground")
        self.assertLess(problem.value, -1.0)

    def test_a_creature_that_sleeps_in_the_air_is_a_problem(self):
        floating = clips.posture(quadruped())
        # The far bricks of the test creature are half a stud: it has to float by more than that.
        floating["Body"][4] += 0.8
        with mock.patch.object(clips, "posture", return_value=floating):
            problem = next(p for p in checked() if p.rule == "sleeps_on_ground")
        self.assertGreater(problem.value, 0.0)

    def test_a_small_creature_asleep_has_no_problems(self):
        self.assertEqual(checked(ASLEEP), [])

    def test_the_limits_asleep_are_the_ones_of_the_plan(self):
        self.assertEqual((checks.MAX_SUNK_SHARE, checks.MIN_REST_SHARE), (0.06, 0.10))

    def test_a_part_that_floats_asleep_is_a_problem(self):
        with self.subTest("a leg turned up and off the body"):
            built = pipeline.build(quadruped(bent("ArmL", "rx = 180.0\nty = 1.5")))
            problem = next(p for p in checks.check(built, fake_reduce(built)) if p.rule == "asleep_floats")
            # The cells of the leg, and none of the rest of the creature, which lies on the ground.
            self.assertGreater(problem.value, 0)
            self.assertLess(problem.value, 0.2 * built.lying.grid.occ.sum())
            self.assertEqual((problem.value, problem.limit), (built.lying.adrift, 0))
            self.assertIn(str(built.lying.adrift), problem.message)
        with self.subTest("the whole creature, a stud over the ground"):
            built = pipeline.build(quadruped(bent("Trunk", "ty = 1.0")))
            problem = next(p for p in checks.check(built, fake_reduce(built)) if p.rule == "asleep_floats")
            self.assertEqual((problem.value, problem.limit), (int(built.lying.grid.occ.sum()), 0))
            self.assertIn(str(problem.value), problem.message)

    def test_a_creature_buried_asleep_is_a_problem(self):
        built = pipeline.build(quadruped(bent("Trunk", "ty = -1.5")))
        problem = next(p for p in checks.check(built, fake_reduce(built)) if p.rule == "asleep_sunk")
        self.assertAlmostEqual(problem.value, built.lying.sunk, places=3)
        self.assertGreater(problem.value, 0.5)
        self.assertEqual(problem.limit, 0.06)
        self.assertIn(f"{problem.value:g}", problem.message)
        self.assertIn("0.06", problem.message)

    def test_a_creature_that_rests_on_a_point_is_a_problem(self):
        # The trunk as high as when it stands, on one straight hind leg and nothing else.
        built = pipeline.build(quadruped(bent("ThighL", "rx = 0.0", bent("Trunk", "ty = 0.0"))))
        self.assertEqual(built.lying.adrift, 0)
        wide, long = built.lying.footprint
        problem = next(p for p in checks.check(built, fake_reduce(built)) if p.rule == "asleep_rests")
        self.assertAlmostEqual(problem.value, built.lying.rests / (wide * long), places=3)
        self.assertGreater(problem.value, 0.0)
        self.assertLess(problem.value, 0.10)
        self.assertEqual(problem.limit, 0.10)
        self.assertIn(f"{problem.value:g}", problem.message)
        self.assertIn("0.1", problem.message)

    def test_a_sleeping_body_over_the_ceiling_is_a_problem(self):
        built = pipeline.build(quadruped(glowing(text=ASLEEP)))
        made = fake_reduce(built)
        body, glow = len(made.sleep_body.triangles), len(made.sleep_glow.triangles)
        self.assertNotIn("triangles_asleep", rules(checks.check(built, made)))
        with self.subTest("over the ceiling of its fiche"):
            # The body as it was sculpted, not reduced.
            heavy = replace(made, sleep_body=as_mesh(built.lying.body))
            count = len(heavy.sleep_body.triangles) + glow
            self.assertGreater(count, 800)
            problem = next(p for p in checks.check(built, heavy) if p.rule == "triangles_asleep")
            self.assertEqual((problem.value, problem.limit), (count, 800))
            self.assertIn(str(count), problem.message)
            self.assertIn("800", problem.message)
        with self.subTest("over the cap of every creature, and only with its glow"):
            with mock.patch.object(checks, "MAX_TRIS_NEAR", body):
                problem = next(p for p in checks.check(built, made) if p.rule == "triangles_asleep")
            self.assertEqual((problem.value, problem.limit), (body + glow, body))

    def test_a_creature_without_a_sleeping_body_is_checked_as_before(self):
        # Limits nothing would pass: a creature that sleeps with its pieces is not held to them.
        with mock.patch.multiple(checks, MAX_SUNK_SHARE=-1.0, MIN_REST_SHARE=2.0, MAX_TRIS_NEAR=0):
            found, lying = rules(checked()), rules(checked(ASLEEP))
        self.assertEqual(found, {"triangles_near"})
        self.assertEqual(lying, {"triangles_near", "triangles_asleep", "asleep_sunk", "asleep_rests"})

    def test_the_eyes_of_every_head_count(self):
        # The same eyes, parted between two bones: they are as big as they were.
        sided = WITH_EYES.replace('name = "Eyes"', 'name = "Eyes"\nmirror = true').replace('name = "eye"', 'name = "eye"\nmirror = true')
        sided = sided.replace("a = [0.0, 1.35, -1.6]\nradii = [0.4,", "a = [-0.2, 1.35, -1.6]\nradii = [0.2,")
        self.assertEqual({"EyesL", "EyesR"}, {bone.name for bone in quadruped(sided).bones if bone.glow})
        self.assertIn("eye_share", rules(checked(sided)))

    def test_loose_bricks_are_a_problem(self):
        text = VALID + '\n[[volume]]\nname = "crumb"\nbone = "Body"\nshape = "ellipsoid"\na = [0.0, 1.2, 1.35]\nradii = [0.2, 0.2, 0.2]\nmaterial = "fur"\n'
        text = text.replace("a = [0.0, 1.2, 1.35]", "a = [0.0, 1.6, 1.45]")
        self.assertIn("loose_bricks", rules(checked(text)))

    def test_a_problem_speaks_of_cells_and_not_of_bricks(self):
        # The grid is of cells since the creatures are low poly: a person reads these lines.
        crumb = '\n[[volume]]\nname = "crumb"\nbone = "Body"\nshape = "ellipsoid"\na = [0.0, 1.6, 1.45]\n'
        loose = WITH_EYES + crumb + 'radii = [0.2, 0.2, 0.2]\nmaterial = "fur"\n'
        lifted = VALID.replace("b = [-0.5, 0.2, -0.7]", "b = [-0.5, 0.6, -0.7]")
        lifted = lifted.replace("b = [-0.5, 0.2, 0.7]", "b = [-0.5, 0.6, 0.7]")
        with mock.patch.multiple(checks, MAX_HEAD_SHARE=0.0, MAX_EYE_SHARE=0.0, MAX_GLOW_SHARE=0.0):
            asleep_too = checked(bent("Trunk", "ty = 1.0")) + checked(bent("Trunk", "ty = -1.5"))
            found = {problem.rule: problem.message for problem in checked(loose) + checked(lifted) + asleep_too}
        for rule in ("head_share", "eye_share", "glow_share", "loose_bricks", "feet_on_ground", "asleep_floats",
                     "asleep_sunk"):  # fmt: skip
            self.assertIn("cell", found[rule], rule)
        for rule, message in found.items():
            self.assertNotIn("brick", message, rule)


# ASLEEP with its skeleton and no posture, and pieces that rise from where they stand.
STILL = ASLEEP.split("\n[asleep.pose.")[0].replace('sleep = "curl"', 'sleep = "standing"')


def told(text: str) -> list[str]:
    """What `check` says of a fiche besides its problems."""
    return checks.notices(pipeline.build(quadruped(text)))


class Notices(unittest.TestCase):
    def swap(self, text: str) -> str:
        """The notice of how far the pieces are from the sleeping body when they take its place."""
        found = [line for line in told(text) if "take the place" in line]
        self.assertEqual(len(found), 1, found)
        return found[0]

    def test_a_creature_without_a_sleeping_body_is_told_only_that(self):
        said = "test_beast has no sleeping body yet: it needs its `[asleep]` before it is approved"
        self.assertEqual(told(VALID), [said])

    def test_the_swap_is_measured_between_the_pieces_and_the_sleeping_body(self):
        # With nothing turned asleep nor as it rises, the two are the standing creature.
        rising = "\n[sleep_pose.Body]\nty = {}\n\n[sleep_pose.Head]\ntz = {}\n"
        with self.subTest("in the same place"):
            higher, apart = checks.swap(pipeline.build(quadruped(STILL + rising.format("0.0", "0.0"))))
            self.assertAlmostEqual(higher, 0.0, places=5)
            self.assertTrue(np.allclose(apart, 0.0, atol=1e-5), apart)
        with self.subTest("the body higher, and the head further back on it"):
            text = STILL + rising.format("0.5", "0.25")
            higher, apart = checks.swap(pipeline.build(quadruped(text)))
            self.assertAlmostEqual(higher, 0.5, places=5)
            self.assertTrue(np.allclose(apart, (0.0, 0.5, 0.25), atol=1e-5), apart)
            said = self.swap(text)
            self.assertIn("their highest point is 0.50 studs over that of the sleeping body", said)
            self.assertIn("0.56 studs from where it slept (x +0.00, y +0.50, z +0.25)", said)

    def test_what_is_under_the_ground_does_not_count_for_the_swap(self):
        # The pieces as deep as the sleeping body, six whole cells: what the ground hides is no distance.
        text = STILL + "\n[sleep_pose.Body]\nty = -1.125\n\n[sleep_pose.Head]\nrx = 0.0\n"
        text += "\n[asleep.pose.Trunk]\nty = -1.125\n"
        higher, apart = checks.swap(pipeline.build(quadruped(text)))
        self.assertAlmostEqual(higher, 0.0, places=5)
        self.assertTrue(np.allclose(apart, 0.0, atol=1e-5), apart)

    def test_a_head_under_the_ground_leaves_only_the_height(self):
        said = self.swap(ASLEEP + "\n[sleep_pose.Body]\nty = 0.0\n\n[sleep_pose.Head]\nty = -5.0\n")
        self.assertIn("their highest point is", said)
        self.assertNotIn("head", said)

    def test_a_glow_lost_asleep_is_told(self):
        lost = "nothing of it glows asleep"
        with self.subTest("the spark is under the ground"):
            text = glowing(text=ASLEEP)
            spark = text.index('[[volume]]\nname = "spark"')
            text = text[:spark] + text[spark:].replace('asleep = "Head"', 'asleep = "Spark"', 1)
            text += (
                '\n[[asleep.joint]]\nname = "Spark"\nparent = "Head"\npivot = [0.0, 1.8, -1.3]\n'
                "\n[asleep.pose.Spark]\nty = -5.0\n"
            )
            said = [line for line in told(text) if lost in line]
            self.assertEqual(len(said), 1, said)
            self.assertIn("Spark", said[0])
        with self.subTest("it still glows"):
            self.assertFalse(any(lost in line for line in told(glowing(text=ASLEEP))))
        with self.subTest("only its eyes glow awake"):
            spark = '\n[materials.spark]\nmain = "#FFCC00"\nglow = true\n\n[[bone]]'
            self.assertFalse(any(lost in line for line in told(ASLEEP.replace("\n[[bone]]", spark, 1) + EYES)))

    def test_a_skeleton_without_a_posture_is_told(self):
        def count(text: str) -> int:
            return sum("its sleeping body is the standing one" in line for line in told(text))

        self.assertEqual(count(STILL), 1)
        # A table that turns nothing is no posture either.
        self.assertEqual(count(STILL + "\n[asleep.pose.Trunk]\nrx = 0.0\n"), 1)
        self.assertEqual(count(ASLEEP), 0)


class Identity(unittest.TestCase):
    def test_identity_is_stable_and_changes_with_a_brick(self):
        first = checks.identity(pipeline.build(quadruped()))
        self.assertEqual(first, checks.identity(pipeline.build(quadruped())))
        other = quadruped(VALID.replace("radii = [0.7, 0.6, 1.1]", "radii = [0.7, 0.6, 1.2]"))
        self.assertNotEqual(first, checks.identity(pipeline.build(other)))

    def test_identity_is_the_same_however_bright_the_game_draws_the_glow(self):
        # The game dims the piece when it draws it: the bricks and the meshes are the same.
        full = checks.identity(pipeline.build(quadruped(glowing())))
        self.assertEqual(full, checks.identity(pipeline.build(quadruped(glowing("glow_level = 0.5")))))

    def test_identity_changes_with_the_sleep_posture(self):
        other = quadruped(VALID.replace('sleep = "curl"', 'sleep = "standing"'))
        self.assertNotEqual(checks.identity(pipeline.build(quadruped())), checks.identity(pipeline.build(other)))

    def test_identity_changes_with_a_shift_of_the_posture_it_rises_from(self):
        posed = ASLEEP + "\n[sleep_pose.Head]\nrx = 21.0\n\n[sleep_pose.Body]\nrx = -6.0\n"
        head = posed.replace("rx = 21.0", "rx = 21.0\ntz = 0.4")
        body = posed.replace("rx = -6.0", "rx = -6.0\nty = -1.03")
        found = {checks.identity(pipeline.build(quadruped(text))) for text in (posed, head, body)}
        self.assertEqual(len(found), 3)

    def test_identity_changes_with_a_pivot_and_with_the_joints(self):
        first = checks.identity(pipeline.build(quadruped()))
        moved = quadruped(VALID.replace("pivot = [0.0, 1.3, -1.0]", "pivot = [0.0, 1.3, -0.9]"))
        self.assertNotEqual(first, checks.identity(pipeline.build(moved)))
        jointed = quadruped(VALID.replace('name = "Head"\nparent = "Body"', 'name = "Head"\njoint = 0.3\nparent = "Body"'))
        self.assertNotEqual(first, checks.identity(pipeline.build(jointed)))
        other_body = quadruped(VALID.replace("body = [1.5, 1.5, 2.5]", "body = [1.5, 1.5, 2.4]"))
        self.assertNotEqual(first, checks.identity(pipeline.build(other_body)))

    def test_identity_does_not_change_with_the_reduced_meshes(self):
        # It is told from the build alone, and not by the triangles of its shells either: another
        # Blender, or another way of smoothing, makes the same creature.
        built = pipeline.build(quadruped())
        thinner = replace(
            built,
            pieces=tuple(replace(piece, shell=halved(piece.shell)) for piece in built.pieces),
            far_sleep=halved(built.far_sleep),
            far_stand=halved(built.far_stand),
        )
        self.assertNotEqual(len(thinner.far_stand.triangles), len(built.far_stand.triangles))
        self.assertEqual(checks.identity(built), checks.identity(thinner))

    def test_identity_changes_with_the_ceiling_of_triangles(self):
        other = quadruped(VALID.replace("triangles = 800", "triangles = 900"))
        self.assertNotEqual(checks.identity(pipeline.build(quadruped())), checks.identity(pipeline.build(other)))

    def test_identity_changes_with_a_tip(self):
        legs = 'b = [-0.5, 0.2, -0.7]\nradii = [0.25, 0.25, 0.25]'
        self.assertIn(legs, VALID)
        other = quadruped(VALID.replace(legs, legs + "\ntip = 0.05"))
        self.assertNotEqual(checks.identity(pipeline.build(quadruped())), checks.identity(pipeline.build(other)))

    def test_identity_changes_with_an_angle_of_the_posture(self):
        first = pipeline.build(quadruped(ASLEEP))
        other = pipeline.build(quadruped(bent("ArmL", "rx = 80.01")))
        # So little that not one cell changes: it is the posture itself that is told.
        self.assertTrue(np.array_equal(first.lying.grid.occ, other.lying.grid.occ))
        self.assertNotEqual(checks.identity(first), checks.identity(other))

    def test_identity_changes_with_the_shift_the_scale_and_the_order_of_the_turns(self):
        found = {
            checks.identity(pipeline.build(quadruped(bent("ArmL", how))))
            for how in (
                "rx = 80.0",
                "rx = 80.0\nty = 0.01",
                "rx = 80.0\nsx = 1.01",
                'turns = [["x", 80.0], ["y", 1.0]]',
                'turns = [["y", 1.0], ["x", 80.0]]',
            )
        }
        self.assertEqual(len(found), 5)

    def test_identity_changes_with_a_joint_and_with_the_joint_of_a_volume(self):
        first = pipeline.build(quadruped(ASLEEP))
        # The posture does not bend the joint of the head, so none of these moves a cell.
        for what, text in {
            "a joint": swapped('name = "Head"\nparent = "Trunk"\npivot = [0.0, 1.3, -1.0]',
                               'name = "Head"\nparent = "Trunk"\npivot = [0.0, 1.3, -0.9]'),
            "the joint of a volume": swapped('name = "head"\nasleep = "Head"', 'name = "head"\nasleep = "Trunk"'),
            "the joint of a point": swapped('asleep = "Head"\nat = ', 'asleep = "Trunk"\nat = '),
        }.items():  # fmt: skip
            with self.subTest(what):
                other = pipeline.build(quadruped(text))
                self.assertTrue(np.array_equal(first.lying.grid.occ, other.lying.grid.occ))
                self.assertNotEqual(checks.identity(first), checks.identity(other))

    def test_identity_changes_with_the_cells_asleep_and_with_the_breath(self):
        built = pipeline.build(quadruped(ASLEEP))
        first, grid = checks.identity(built), built.lying.grid
        occ, color = grid.occ.copy(), grid.color.copy()
        cell = tuple(np.argwhere(occ)[0])
        occ[cell], color[cell] = False, color[cell] + 1
        breath = replace(built.breaths["Sleep"], taller=0.03)
        for what, other in {
            "a cell": replace(built, lying=replace(built.lying, grid=replace(grid, occ=occ))),
            "the colour of a cell": replace(built, lying=replace(built.lying, grid=replace(grid, color=color))),
            "a colour": replace(built, lying=replace(built.lying, grid=replace(grid, palette=((1, 2, 3),)))),
            "the breath": replace(built, breaths={**built.breaths, "Sleep": breath}),
        }.items():
            with self.subTest(what):
                self.assertNotEqual(first, checks.identity(other))

    def test_identity_does_not_change_with_what_the_posture_copies_nor_its_side(self):
        first = checks.identity(pipeline.build(quadruped(ASLEEP)))
        for text in (swapped("A dog asleep on its belly", "A cat asleep"), swapped('side = "left"', 'side = "right"')):
            self.assertEqual(first, checks.identity(pipeline.build(quadruped(text))))

    def test_identity_does_not_change_with_how_bright_it_is_asleep(self):
        lit = glowing(text=ASLEEP)
        dim = lit.replace('side = "left"', 'side = "left"\nglow_level = 0.35')
        self.assertNotEqual(lit, dim)
        self.assertEqual(checks.identity(pipeline.build(quadruped(lit))), checks.identity(pipeline.build(quadruped(dim))))

    def test_identity_does_not_change_with_a_posture_that_bends_nothing(self):
        first = checks.identity(pipeline.build(quadruped(ASLEEP)))
        for how in ("", "rx = 0.0\nty = 0.0\nsz = 1.0", "tx = -0.0"):
            with self.subTest(how):
                text = f"{ASLEEP}\n[asleep.pose.Head]\n{how}\n"
                self.assertEqual(first, checks.identity(pipeline.build(quadruped(text))))

    def test_identity_does_not_change_with_the_meshes_of_the_sleeping_body(self):
        built = pipeline.build(quadruped(ASLEEP))
        thinner = replace(built.lying, body=halved(built.lying.body), far=halved(built.lying.far))
        self.assertEqual(checks.identity(built), checks.identity(replace(built, lying=thinner, far_sleep=thinner.far)))

    def test_identity_of_a_creature_without_a_sleeping_body_is_what_it_was(self):
        # The one it had before there was a sleeping body: what is approved without one still holds.
        was = "177708af9d5ff46f7c124f6800aef7a8ad1efd74f3d4b3b41e7e1dd3c8849681"
        self.assertEqual(checks.identity(pipeline.build(quadruped())), was)


def approval(identity: str, voxel: bool = False) -> str:
    """An identity.json: with the mark of its style, or as the voxel style wrote it, without."""
    stored = {"identity": identity, "version": 1, "grey": False}
    if not voxel:
        stored["style"] = checks.STYLE
    return json.dumps(stored)


class Regressions(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.fichas, self.approved = Path(tmp.name) / "fichas", Path(tmp.name) / "approved"
        self.fichas.mkdir()

    def approve(self, creature: str, stored: str, fiche: str | None = None) -> Path:
        (self.approved / creature).mkdir(parents=True)
        if fiche is not None:
            (self.fichas / f"{creature}.toml").write_text(fiche, encoding="utf-8")
        path = self.approved / creature / "identity.json"
        path.write_text(stored, encoding="utf-8")
        return path

    def test_an_approved_creature_whose_fiche_no_longer_builds_is_named(self):
        self.approve("test_beast", approval("x"), VALID.replace('sleep = "curl"', 'sleep = "flying"'))
        self.approve("gone_beast", approval("x"))
        self.assertEqual(checks.regressions(self.approved, self.fichas), (["gone_beast", "test_beast"], []))

    def test_a_changed_approved_creature_is_named(self):
        same = checks.identity(pipeline.build(quadruped()))
        stored = self.approve("test_beast", approval(same), VALID)
        self.assertEqual(checks.regressions(self.approved, self.fichas), ([], []))
        stored.write_text(approval("something else"), encoding="utf-8")
        self.assertEqual(checks.regressions(self.approved, self.fichas), (["test_beast"], []))

    def test_an_approved_creature_of_the_voxel_style_is_pending(self):
        # Its fiche is of the voxel style and no longer loads; another has no fiche left at all.
        with self.assertRaises(fiches.FicheError):
            quadruped(VOXEL)
        self.approve("old_beast", approval("x", voxel=True), VOXEL.replace("test_beast", "old_beast"))
        self.approve("lost_beast", approval("x", voxel=True))
        self.approve("test_beast", approval("x"), VALID)
        self.assertEqual(checks.STYLE, "lowpoly")
        self.assertEqual(checks.regressions(self.approved, self.fichas), (["test_beast"], ["lost_beast", "old_beast"]))

    def test_a_voxel_creature_whose_fiche_would_build_is_pending_all_the_same(self):
        # What was approved is the voxel creature, whatever its fiche says today.
        same = checks.identity(pipeline.build(quadruped()))
        self.approve("test_beast", approval(same, voxel=True), VALID)
        self.assertEqual(checks.regressions(self.approved, self.fichas), ([], ["test_beast"]))

    def test_an_approval_that_cannot_be_read_is_named(self):
        self.approve("test_beast", "not json", VALID)
        self.assertEqual(checks.regressions(self.approved, self.fichas), (["test_beast"], []))


if __name__ == "__main__":
    unittest.main()
