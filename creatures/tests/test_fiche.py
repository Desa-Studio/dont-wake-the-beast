import tempfile
import unittest
from pathlib import Path

from gen import fiche

FICHAS = Path(__file__).resolve().parents[1] / "fichas"

# A small quadruped that loads: the tests below break one thing of it at a time.
VALID = """
id = "test_beast"
name = "Test Beast"
plan = "quadruped"
studs_per_brick = 0.25
size = [2.0, 2.0, 3.0]
body = [1.5, 1.5, 2.5]
sleep = "curl"

[materials.fur]
main = "#646464"

[[bone]]
name = "Body"
pivot = [0.0, 1.2, 0.0]

[[bone]]
name = "Head"
parent = "Body"
pivot = [0.0, 1.3, -1.0]

[[bone]]
name = "LegF"
parent = "Body"
pivot = [-0.5, 0.8, -0.7]
mirror = true

[[bone]]
name = "LegB"
parent = "Body"
pivot = [-0.5, 0.8, 0.7]
mirror = true

[[volume]]
name = "torso"
bone = "Body"
shape = "ellipsoid"
a = [0.0, 1.2, 0.0]
radii = [0.7, 0.6, 1.1]
material = "fur"
blend = 0.2

[[volume]]
name = "head"
bone = "Head"
shape = "ellipsoid"
a = [0.0, 1.3, -1.3]
radii = [0.45, 0.4, 0.45]
material = "fur"

[[volume]]
name = "leg_f"
bone = "LegF"
shape = "capsule"
a = [-0.5, 0.8, -0.7]
b = [-0.5, 0.2, -0.7]
radii = [0.25, 0.25, 0.25]
material = "fur"
mirror = true

[[volume]]
name = "leg_b"
bone = "LegB"
shape = "capsule"
a = [-0.5, 0.8, 0.7]
b = [-0.5, 0.2, 0.7]
radii = [0.25, 0.25, 0.25]
material = "fur"
mirror = true
"""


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

    def test_a_ninth_bone_is_refused(self):
        extra = "".join(f'\n[[bone]]\nname = "Extra{i}"\nparent = "Body"\npivot = [0.0, 1.0, 0.0]\n' for i in range(3))
        error = self.refused(VALID.replace("[[volume]]", extra + "\n[[volume]]", 1))
        self.assertEqual(error.field, "bones")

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


if __name__ == "__main__":
    unittest.main()
