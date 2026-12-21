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

    def test_a_creature_lying_breaks_none_of_the_rules_of_a_creature(self):
        self.assertEqual(checked(ASLEEP), [])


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
            found = {problem.rule: problem.message for problem in checked(loose) + checked(lifted)}
        for rule in ("head_share", "eye_share", "glow_share", "loose_bricks", "feet_on_ground"):
            self.assertIn("cell", found[rule], rule)
        for rule, message in found.items():
            self.assertNotIn("brick", message, rule)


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
