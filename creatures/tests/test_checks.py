import json
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from gen import checks, clips, pipeline, smooth

from .helpers import VALID, glowing, quadruped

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


def rules(problems) -> set[str]:
    return {problem.rule for problem in problems}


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


class Check(unittest.TestCase):
    def test_a_small_creature_has_no_problems(self):
        self.assertEqual(checks.check(pipeline.build(quadruped())), [])

    def test_too_many_triangles_give_the_count_and_the_limit(self):
        built = pipeline.build(quadruped())
        with mock.patch.object(checks, "MAX_TRIS_NEAR", 10):
            problem = next(p for p in checks.check(built) if p.rule == "triangles_near")
        self.assertEqual(problem.value, sum(len(piece.shell.triangles) for piece in built.pieces))
        self.assertEqual(problem.limit, 10)
        self.assertIn("10", problem.message)

    def test_a_heavy_far_mesh_is_a_problem(self):
        with mock.patch.object(checks, "MAX_TRIS_FAR", 10):
            self.assertIn("triangles_far", rules(checks.check(pipeline.build(quadruped()))))

    def test_a_creature_of_few_bricks_is_a_problem(self):
        built = pipeline.build(quadruped())
        with mock.patch.object(checks, "MIN_BRICKS_LONG", 20):
            problem = next(p for p in checks.check(built) if p.rule == "detail")
        self.assertLess(problem.value, 20)
        self.assertEqual(problem.limit, 20)
        with mock.patch.object(checks, "MIN_BRICKS_LONG", 10):
            self.assertNotIn("detail", rules(checks.check(built)))

    def test_a_big_head_is_a_problem(self):
        text = VALID.replace("radii = [0.45, 0.4, 0.45]", "radii = [0.9, 0.9, 0.9]")
        self.assertIn("head_share", rules(checks.check(pipeline.build(quadruped(text)))))

    def test_big_eyes_are_a_problem(self):
        self.assertIn("eye_share", rules(checks.check(pipeline.build(quadruped(WITH_EYES)))))

    def test_a_creature_out_of_its_box_is_a_problem(self):
        text = VALID.replace("size = [2.0, 2.0, 3.0]", "size = [1.0, 2.0, 3.0]")
        problem = next(p for p in checks.check(pipeline.build(quadruped(text))) if p.rule == "fits_size")
        self.assertGreater(problem.value, problem.limit)

    def test_feet_off_the_ground_are_a_problem(self):
        text = VALID.replace("b = [-0.5, 0.2, -0.7]", "b = [-0.5, 0.6, -0.7]").replace("b = [-0.5, 0.2, 0.7]", "b = [-0.5, 0.6, 0.7]")
        self.assertIn("feet_on_ground", rules(checks.check(pipeline.build(quadruped(text)))))

    def test_a_creature_that_sleeps_under_the_ground_is_a_problem(self):
        self.assertNotIn("sleeps_on_ground", rules(checks.check(pipeline.build(quadruped()))))
        sunk = clips.posture(quadruped())
        sunk["Body"][4] -= 1.5
        with mock.patch.object(clips, "posture", return_value=sunk):
            problem = next(p for p in checks.check(pipeline.build(quadruped())) if p.rule == "sleeps_on_ground")
        self.assertLess(problem.value, -1.0)

    def test_a_creature_that_sleeps_in_the_air_is_a_problem(self):
        floating = clips.posture(quadruped())
        # The far bricks of the test creature are half a stud: it has to float by more than that.
        floating["Body"][4] += 0.8
        with mock.patch.object(clips, "posture", return_value=floating):
            problem = next(p for p in checks.check(pipeline.build(quadruped())) if p.rule == "sleeps_on_ground")
        self.assertGreater(problem.value, 0.0)

    def test_loose_bricks_are_a_problem(self):
        text = VALID + '\n[[volume]]\nname = "crumb"\nbone = "Body"\nshape = "ellipsoid"\na = [0.0, 1.2, 1.35]\nradii = [0.2, 0.2, 0.2]\nmaterial = "fur"\n'
        text = text.replace("a = [0.0, 1.2, 1.35]", "a = [0.0, 1.6, 1.45]")
        self.assertIn("loose_bricks", rules(checks.check(pipeline.build(quadruped(text)))))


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

    def test_identity_changes_with_a_pivot_and_with_the_joints(self):
        first = checks.identity(pipeline.build(quadruped()))
        moved = quadruped(VALID.replace("pivot = [0.0, 1.3, -1.0]", "pivot = [0.0, 1.3, -0.9]"))
        self.assertNotEqual(first, checks.identity(pipeline.build(moved)))
        jointed = quadruped(VALID.replace('name = "Head"\nparent = "Body"', 'name = "Head"\njoint = 0.3\nparent = "Body"'))
        self.assertNotEqual(first, checks.identity(pipeline.build(jointed)))
        other_body = quadruped(VALID.replace("body = [1.5, 1.5, 2.5]", "body = [1.5, 1.5, 2.4]"))
        self.assertNotEqual(first, checks.identity(pipeline.build(other_body)))

    def test_an_approved_creature_whose_fiche_no_longer_builds_is_named(self):
        with tempfile.TemporaryDirectory() as tmp:
            fichas, approved = Path(tmp) / "fichas", Path(tmp) / "approved"
            fichas.mkdir()
            (approved / "test_beast").mkdir(parents=True)
            (approved / "gone_beast").mkdir(parents=True)
            (fichas / "test_beast.toml").write_text(VALID.replace('sleep = "curl"', 'sleep = "flying"'), encoding="utf-8")
            for creature in ("test_beast", "gone_beast"):
                (approved / creature / "identity.json").write_text(json.dumps({"identity": "x"}), encoding="utf-8")
            self.assertEqual(checks.regressions(approved, fichas), ["gone_beast", "test_beast"])

    def test_a_changed_approved_creature_is_named(self):
        with tempfile.TemporaryDirectory() as tmp:
            fichas, approved = Path(tmp) / "fichas", Path(tmp) / "approved"
            fichas.mkdir()
            (approved / "test_beast").mkdir(parents=True)
            (fichas / "test_beast.toml").write_text(VALID, encoding="utf-8")
            stored = approved / "test_beast" / "identity.json"
            stored.write_text(json.dumps({"identity": checks.identity(pipeline.build(quadruped()))}), encoding="utf-8")
            self.assertEqual(checks.regressions(approved, fichas), [])
            stored.write_text(json.dumps({"identity": "something else"}), encoding="utf-8")
            self.assertEqual(checks.regressions(approved, fichas), ["test_beast"])


if __name__ == "__main__":
    unittest.main()
