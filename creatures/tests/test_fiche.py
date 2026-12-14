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
    def test_the_snoozer_fiche_loads(self):
        f = fiche.load(FICHAS / "meadow_common.toml")
        self.assertEqual((f.id, f.name, f.plan), ("meadow_common", "Meadow Snoozer", "quadruped"))
        self.assertIn(f.sleep, fiche.POSTURES)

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

    def test_a_material_without_tones_derives_them(self):
        fur = load_text(VALID).materials[0]
        self.assertEqual(fur.main, (100, 100, 100))
        self.assertGreater(fur.light, fur.main)
        self.assertLess(fur.shade, fur.main)

    def test_a_glow_material_has_one_colour(self):
        text = VALID.replace('main = "#646464"', 'main = "#646464"\n\n[materials.spark]\nmain = "#FFCC00"\nglow = true')
        spark = load_text(text).materials[1]
        self.assertTrue(spark.glow)
        self.assertEqual({spark.light, spark.main, spark.shade}, {(255, 204, 0)})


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
        extra = "".join(f'\n[materials.m{i}]\nmain = "#{i:02X}{i * 3:02X}{i * 5:02X}"\n' for i in range(1, 6))
        error = self.refused(VALID.replace('[[bone]]\nname = "Body"', extra + '\n[[bone]]\nname = "Body"', 1))
        self.assertEqual(error.field, "materials")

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
        self.assertEqual(self.refused(VALID.replace("studs_per_brick = 0.25", "studs_per_brick = true")).field, "studs_per_brick")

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
