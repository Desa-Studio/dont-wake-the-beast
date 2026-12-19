import tempfile
import unittest
from pathlib import Path

from gen import fiche

from .helpers import VALID, glowing

FICHAS = Path(__file__).resolve().parents[1] / "fichas"

def load_text(text: str) -> fiche.Fiche:
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "test_beast.toml"
        path.write_text(text, encoding="utf-8")
        return fiche.load(path)


class Load(unittest.TestCase):
    def test_the_snorehorn_fiche_loads(self):
        # The one fiche of the low poly style so far: the Snoozer and the Dandy Dozer stay in the
        # voxel style until they are made again (decision D113).
        f = fiche.load(FICHAS / "meadow_rare.toml")
        self.assertEqual((f.id, f.name, f.plan), ("meadow_rare", "Snorehorn", "quadruped"))
        self.assertIn(f.sleep, fiche.POSTURES)
        self.assertEqual(f.triangles, 3000)

    def test_a_fiche_says_its_triangles(self):
        self.assertEqual(load_text(VALID.replace("triangles = 800", "triangles = 1500")).triangles, 1500)

    def test_the_cell_comes_from_the_longest_side(self):
        # The tests set 16 cells along the longest side, and the test creature is 3 studs long.
        self.assertEqual(fiche.CELLS_LONG, 16)
        self.assertEqual(load_text(VALID).studs_per_brick, 3.0 / 16)
        wide = VALID.replace("size = [2.0, 2.0, 3.0]", "size = [4.0, 2.0, 3.0]")
        self.assertEqual(load_text(wide).studs_per_brick, 4.0 / 16)

    def test_a_capsule_may_taper(self):
        tapered = VALID.replace("b = [-0.5, 0.2, -0.7]", "b = [-0.5, 0.2, -0.7]\ntip = 0.05")
        volumes = {volume.name: volume for volume in load_text(tapered).volumes}
        self.assertEqual(volumes["leg_fL"].tip, 0.05)
        self.assertEqual(volumes["leg_fR"].tip, 0.05)
        self.assertIsNone(volumes["leg_bL"].tip)
        self.assertIsNone(volumes["torso"].tip)

    def test_a_mirrored_bone_becomes_left_and_right(self):
        bones = {bone.name: bone for bone in load_text(VALID).bones}
        self.assertNotIn("LegF", bones)
        self.assertLess(bones["LegFL"].pivot[0], 0.0)
        self.assertGreater(bones["LegFR"].pivot[0], 0.0)
        self.assertEqual(bones["LegFL"].pivot[1:], bones["LegFR"].pivot[1:])

    def test_a_mirrored_volume_goes_to_the_bone_of_its_side(self):
        volumes = {volume.name: volume for volume in load_text(VALID).volumes}
        self.assertEqual(volumes["leg_fL"].bone, "LegFL")
        self.assertEqual(volumes["leg_fR"].bone, "LegFR")
        self.assertEqual(volumes["leg_fR"].a[0], 0.5)
        self.assertEqual(volumes["leg_fR"].b[0], 0.5)

    def test_a_material_reads_its_colour_and_whether_it_glows(self):
        text = VALID.replace('main = "#646464"', 'main = "#646464"\n\n[materials.spark]\nmain = "#FFCC00"\nglow = true')
        fur, spark = load_text(text).materials
        self.assertEqual(fur, fiche.Material("fur", (100, 100, 100), False))
        self.assertEqual(spark, fiche.Material("spark", (255, 204, 0), True))


class Refuse(unittest.TestCase):
    def refused(self, text: str) -> fiche.FicheError:
        with self.assertRaises(fiche.FicheError) as raised:
            load_text(text)
        return raised.exception

    def test_a_size_of_zero_names_its_field(self):
        error = self.refused(VALID.replace("size = [2.0, 2.0, 3.0]", "size = [2.0, 0.0, 3.0]"))
        self.assertEqual(error.field, "size")

    def test_an_unknown_bone_names_the_volume(self):
        error = self.refused(VALID.replace('name = "torso"\nbone = "Body"', 'name = "torso"\nbone = "Wing"'))
        self.assertEqual(error.field, "volume[0].bone")
        self.assertIn("Wing", str(error))

    def test_a_plan_without_its_bones_names_the_bone(self):
        text = VALID.replace('name = "LegB"\nparent = "Body"\npivot = [-0.5, 0.8, 0.7]\nmirror = true', 'name = "LegBL"\nparent = "Body"\npivot = [-0.5, 0.8, 0.7]')
        # Both halves of the mirrored volume now go to the one back leg that is left.
        error = self.refused(text.replace('bone = "LegB"', 'bone = "LegBL"'))
        self.assertEqual(error.field, "bones")
        self.assertIn("LegBR", str(error))

    def test_too_many_colours_name_the_materials(self):
        def with_extra(count):
            extra = "".join(f'\n[materials.m{i}]\nmain = "#{i:02X}{i * 3:02X}{i * 5:02X}"\n' for i in range(1, count + 1))
            return VALID.replace('[[bone]]\nname = "Body"', extra + '\n[[bone]]\nname = "Body"', 1)

        # A material is one colour: the fur and fifteen more are the sixteen a creature may have.
        self.assertEqual(len(load_text(with_extra(15)).materials), 16)
        self.assertEqual(self.refused(with_extra(16)).field, "materials")

    def test_a_material_is_one_colour(self):
        for tone in ("light", "shade"):
            error = self.refused(VALID.replace('main = "#646464"', f'main = "#646464"\n{tone} = "#707070"'))
            self.assertEqual(error.field, f"materials.fur.{tone}")
            self.assertIn("is not a key", str(error))

    def test_triangles_out_of_range_are_refused(self):
        for count in ("499", "8001", "1500.5", '"many"', "true"):
            error = self.refused(VALID.replace("triangles = 800", f"triangles = {count}"))
            self.assertEqual(error.field, "triangles", count)
        self.assertEqual(self.refused(VALID.replace("triangles = 800\n", "")).field, "triangles")
        for count in (500, 8000):
            self.assertEqual(load_text(VALID.replace("triangles = 800", f"triangles = {count}")).triangles, count)

    def test_a_fiche_of_the_voxel_style_is_named(self):
        voxel = VALID.replace("triangles = 800", "studs_per_brick = 0.25")
        for text in (voxel, voxel.replace("studs_per_brick = 0.25", "studs_per_brick = 0.25\ntriangles = 800")):
            error = self.refused(text)
            self.assertEqual(error.field, "studs_per_brick")
            self.assertIn("voxel style", str(error))

    def test_a_tip_needs_a_capsule_and_a_size(self):
        on_ellipsoid = VALID.replace("radii = [0.7, 0.6, 1.1]", "radii = [0.7, 0.6, 1.1]\ntip = 0.1")
        self.assertEqual(self.refused(on_ellipsoid).field, "volume[0].tip")
        for tip in ("0", "-1", '"sharp"'):
            error = self.refused(VALID.replace("b = [-0.5, 0.2, -0.7]", f"b = [-0.5, 0.2, -0.7]\ntip = {tip}"))
            self.assertEqual(error.field, "volume[2].tip", tip)

    def test_a_tip_that_one_end_swallows_is_refused(self):
        # The leg is 0.6 long and 0.25 thick: with a tip of 0.9 the ball of the tip holds the
        # whole leg, and what is left is a ball and not a capsule.
        error = self.refused(VALID.replace("b = [-0.5, 0.2, -0.7]", "b = [-0.5, 0.2, -0.7]\ntip = 0.9"))
        self.assertEqual(error.field, "volume[2].tip")

    def test_a_creature_has_up_to_nine_bones(self):
        def with_extra(count):
            extra = "".join(f'\n[[bone]]\nname = "Extra{i}"\nparent = "Body"\npivot = [0.0, 1.0, 0.0]\n' for i in range(count))
            return VALID.replace("[[volume]]", extra + "\n[[volume]]", 1)

        # The six of a quadruped and three more: a back in three pieces, or ears and a tail.
        self.assertEqual(len(load_text(with_extra(3)).bones), 9)
        self.assertEqual(self.refused(with_extra(4)).field, "bones")

    def test_a_glow_piece_can_be_dimmed_for_the_game(self):
        self.assertEqual(load_text(glowing("glow_level = 0.5")).glow_level, {"Spark": 0.5})
        self.assertEqual(load_text(glowing()).glow_level, {})
        # At 0 the game draws the piece like any other: it does not glow there at all.
        self.assertEqual(load_text(glowing("glow_level = 0")).glow_level, {"Spark": 0.0})
        self.assertEqual(self.refused(glowing("glow_level = -0.1")).field, "bone[4].glow_level")
        self.assertEqual(self.refused(glowing("glow_level = 1.5")).field, "bone[4].glow_level")
        dim_head = VALID.replace('pivot = [0.0, 1.3, -1.0]', 'pivot = [0.0, 1.3, -1.0]\nglow_level = 0.5')
        self.assertEqual(self.refused(dim_head).field, "bone[1].glow_level")

    def test_a_third_glow_piece_is_refused(self):
        extra = "".join(f'\n[[bone]]\nname = "Glow{i}"\nparent = "Body"\npivot = [0.0, 1.0, 0.0]\nglow = true\n' for i in range(3))
        error = self.refused(VALID.replace("[[volume]]", extra + "\n[[volume]]", 1))
        self.assertEqual(error.field, "bones")

    def test_an_unknown_key_is_refused(self):
        error = self.refused(VALID.replace('sleep = "curl"', 'sleep = "curl"\nsleeep = "curl"'))
        self.assertEqual(error.field, "sleeep")

    def test_an_unknown_posture_names_its_field(self):
        error = self.refused(VALID.replace('sleep = "curl"', 'sleep = "upside_down"'))
        self.assertEqual(error.field, "sleep")

    def test_a_capsule_without_its_second_end_is_named(self):
        error = self.refused(VALID.replace("b = [-0.5, 0.2, -0.7]\n", ""))
        self.assertEqual(error.field, "volume[2].b")

    def test_a_parent_that_comes_later_is_refused(self):
        error = self.refused(VALID.replace('name = "Head"\nparent = "Body"', 'name = "Head"\nparent = "LegFL"'))
        self.assertEqual(error.field, "bone[1].parent")

    def test_a_number_that_is_not_one_names_its_field(self):
        self.assertEqual(self.refused(VALID.replace("size = [2.0, 2.0, 3.0]", "size = [nan, 2.0, 3.0]")).field, "size")
        self.assertEqual(self.refused(VALID.replace("radii = [0.7, 0.6, 1.1]", "radii = [0.7, inf, 1.1]")).field, "volume[0].radii")
        self.assertEqual(self.refused(VALID.replace("blend = 0.2", 'blend = "soft"')).field, "volume[0].blend")

    def test_a_flag_that_is_not_true_or_false_names_its_field(self):
        error = self.refused(VALID.replace('pivot = [-0.5, 0.8, -0.7]\nmirror = true', 'pivot = [-0.5, 0.8, -0.7]\nmirror = "no"'))
        self.assertEqual(error.field, "bone[2].mirror")

    def test_a_name_must_be_a_plain_word(self):
        self.assertEqual(self.refused(VALID.replace('name = "Head"\nparent', 'name = 5\nparent')).field, "bone[1].name")
        self.assertEqual(self.refused(VALID.replace('name = "torso"', 'name = "tor so"')).field, "volume[0].name")

    def test_a_capsule_with_both_ends_together_is_named(self):
        error = self.refused(VALID.replace("b = [-0.5, 0.2, -0.7]", "b = [-0.5, 0.8, -0.7]"))
        self.assertEqual(error.field, "volume[2].b")

    def test_a_fiche_with_only_cuts_and_paint_is_refused(self):
        text = VALID.replace('material = "fur"', 'material = "fur"\npaint = true')
        self.assertEqual(self.refused(text).field, "volume")

    def test_a_bone_reads_its_joint_and_refuses_a_negative_one(self):
        jointed = VALID.replace('name = "Head"\nparent = "Body"', 'name = "Head"\njoint = 0.3\nparent = "Body"')
        bones = {bone.name: bone for bone in load_text(jointed).bones}
        self.assertEqual(bones["Head"].joint, 0.3)
        self.assertEqual(bones["LegFL"].joint, 0.0)
        self.assertEqual(self.refused(jointed.replace("joint = 0.3", "joint = -1")).field, "bone[1].joint")

    def test_a_joint_on_the_body_or_on_a_glow_piece_is_refused(self):
        on_root = VALID.replace('name = "Body"\npivot', 'name = "Body"\njoint = 0.3\npivot')
        self.assertEqual(self.refused(on_root).field, "bone[0].joint")
        glowing = VALID.replace('name = "Head"\nparent = "Body"', 'name = "Head"\njoint = 0.3\nglow = true\nparent = "Body"')
        self.assertEqual(self.refused(glowing).field, "bone[1].joint")

    def test_a_fiche_can_turn_a_bone_in_its_sleep(self):
        posed = VALID + '\n[sleep_pose.Head]\nrx = -60.0\nry = 10\n'
        self.assertEqual(load_text(posed).sleep_pose, {"Head": (-60.0, 10.0, 0.0)})
        self.assertEqual(load_text(VALID).sleep_pose, {})
        self.assertEqual(self.refused(VALID + '\n[sleep_pose.Wing]\nrx = 10\n').field, "sleep_pose.Wing")
        self.assertEqual(self.refused(VALID + '\n[sleep_pose.Head]\nrx = 80\n').field, "sleep_pose.Head.rx")
        self.assertEqual(self.refused(VALID + '\n[sleep_pose.Head]\ntx = 1\n').field, "sleep_pose.Head.tx")

    def test_the_old_joint_overlap_key_is_refused(self):
        error = self.refused(VALID.replace('sleep = "curl"', 'sleep = "curl"\njoint_overlap = 1'))
        self.assertEqual(error.field, "joint_overlap")

    def test_a_file_that_is_not_toml_is_named(self):
        error = self.refused("id = = 3")
        self.assertEqual(error.field, "file")


if __name__ == "__main__":
    unittest.main()
