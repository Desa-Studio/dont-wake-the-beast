import tempfile
import unittest
from pathlib import Path

from gen import asleep, fiche

from .helpers import ASLEEP, VALID, glowing

FICHAS = Path(__file__).resolve().parents[1] / "fichas"
# A bone of eyes and the two eyes on it: asleep they are shut, and no joint carries them.
EYES = '\n[[bone]]\nname = "Eyes"\nparent = "Head"\npivot = [0.0, 1.4, -1.6]\n'
EYE = (
    '\n[[volume]]\nname = "eye"\nbone = "Eyes"\nshape = "box"\na = [-0.2, 1.4, -1.7]\n'
    'radii = [0.1, 0.1, 0.1]\nmaterial = "fur"\nmirror = true\n'
)

def load_text(text: str) -> fiche.Fiche:
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "test_beast.toml"
        path.write_text(text, encoding="utf-8")
        return fiche.load(path)


def swap(text: str, old: str, new: str) -> str:
    """`text` with `old` changed for `new`. `old` must be there: a test that changes nothing tests nothing."""
    if old not in text:
        raise AssertionError(f"{old!r} is not in the fiche")
    return text.replace(old, new)


def bent(joint: str, how: str) -> str:
    """ASLEEP with the joint `joint`, of those its posture moves, bent as `how` says instead."""
    start = ASLEEP.index(f"[asleep.pose.{joint}]\n")
    end = ASLEEP.find("\n[", start)
    return ASLEEP[:start] + f"[asleep.pose.{joint}]\n{how}\n" + (ASLEEP[end:] if end >= 0 else "")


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


    def test_a_fiche_without_a_sleeping_skeleton_loads_as_before(self):
        # The test quadruped, and the same with a point and a bone of eyes.
        eyes = (
            '\n[materials.eye]\nmain = "#FFB347"\nglow = true\n'
            '\n[[bone]]\nname = "Eyes"\nparent = "Head"\npivot = [0.0, 1.3, -1.6]\nglow = true\n'
            '\n[[volume]]\nname = "eye"\nbone = "Eyes"\nshape = "box"\na = [0.0, 1.35, -1.6]\n'
            'radii = [0.4, 0.2, 0.2]\nmaterial = "eye"\n'
            '\n[points.snout]\nbone = "Head"\nat = [0.0, 1.3, -1.75]\n'
        )
        for name, text in (("plain", VALID), ("a point and eyes", VALID + eyes)):
            with self.subTest(name):
                f = load_text(text)
                self.assertIsNone(f.asleep)
                self.assertEqual({volume.asleep for volume in f.volumes}, {None})
                self.assertEqual(f.points_asleep, {})

    def test_a_fiche_says_its_sleeping_skeleton(self):
        f = load_text(ASLEEP)
        self.assertEqual(f.asleep.copies, "A dog asleep on its belly, its hands stretched forward")
        self.assertEqual(f.asleep.side, "left")
        # A mirrored joint is one on each side, and hangs from the joint of its own side.
        self.assertEqual(
            f.asleep.joints,
            (
                fiche.Joint("Trunk", None, (0.0, 1.2, 0.0)),
                fiche.Joint("Head", "Trunk", (0.0, 1.3, -1.0)),
                fiche.Joint("ArmL", "Trunk", (-0.5, 0.8, -0.7)),
                fiche.Joint("ArmR", "Trunk", (0.5, 0.8, -0.7)),
                fiche.Joint("HoofL", "ArmL", (-0.5, 0.3, -0.7)),
                fiche.Joint("HoofR", "ArmR", (0.5, 0.3, -0.7)),
                fiche.Joint("ThighL", "Trunk", (-0.5, 0.8, 0.7)),
                fiche.Joint("ThighR", "Trunk", (0.5, 0.8, 0.7)),
            ),
        )
        swung, folded = (("z", 0.0), ("y", 0.0), ("x", 80.0)), (("z", 0.0), ("y", 0.0), ("x", -80.0))
        self.assertEqual(
            f.asleep.pose,
            {
                "Trunk": fiche.Bend(shift=(0.0, -0.65, 0.0)),
                "ArmL": fiche.Bend(turns=swung),
                "ArmR": fiche.Bend(turns=swung),
                "HoofL": fiche.Bend(turns=folded),
                "HoofR": fiche.Bend(turns=folded),
                "ThighL": fiche.Bend(turns=swung),
                "ThighR": fiche.Bend(turns=swung),
            },
        )

    def test_a_volume_and_a_point_say_their_joint(self):
        f = load_text(ASLEEP)
        # A mirrored volume hangs from the joint of its side, as it does from the bone of its side.
        self.assertEqual(
            {volume.name: volume.asleep for volume in f.volumes},
            {
                "torso": "Trunk", "head": "Head", "leg_fL": "ArmL", "leg_fR": "ArmR",
                "leg_bL": "ThighL", "leg_bR": "ThighR", "hoof_fL": "HoofL", "hoof_fR": "HoofR",
            },
        )  # fmt: skip
        self.assertEqual({volume.name: volume.bone for volume in f.volumes}["hoof_fR"], "LegFR")
        self.assertEqual(f.points, {"snout": ("Head", (0.0, 1.3, -1.75))})
        self.assertEqual(f.points_asleep, {"snout": "Head"})

    def test_the_spark_of_a_sleeping_fiche_hangs_from_its_head(self):
        volumes = {volume.name: volume for volume in load_text(glowing(text=ASLEEP)).volumes}
        self.assertEqual((volumes["spark"].bone, volumes["spark"].asleep), ("Spark", "Head"))
        self.assertIsNone({volume.name: volume for volume in load_text(glowing()).volumes}["spark"].asleep)

    def test_turns_keep_the_order_they_are_written_in(self):
        written = load_text(bent("ArmL", 'turns = [["y", 60], ["z", -46.0]]'))
        self.assertEqual(written.asleep.pose["ArmL"].turns, (("y", 60.0), ("z", -46.0)))
        # rx, ry and rz are the turn of `clips._turn`: about z first, then about y, then about x.
        angles = load_text(bent("ArmL", "rx = 10\nrz = 4"))
        self.assertEqual(angles.asleep.pose["ArmL"].turns, (("z", 4.0), ("y", 0.0), ("x", 10.0)))
        # The same axis may come twice, and a joint that only shifts has no turn at all.
        twice = load_text(bent("ArmL", 'turns = [["x", 30], ["y", 20], ["x", -30]]'))
        self.assertEqual(twice.asleep.pose["ArmL"].turns, (("x", 30.0), ("y", 20.0), ("x", -30.0)))
        self.assertEqual(load_text(ASLEEP).asleep.pose["Trunk"].turns, ())

    def test_a_joint_may_shift_and_flatten(self):
        soft = load_text(bent("Trunk", "tx = 0.1\nty = -0.65\ntz = -0.2\nsx = 1.1\nsy = 0.9")).asleep.pose["Trunk"]
        self.assertEqual(soft, fiche.Bend(turns=(), shift=(0.1, -0.65, -0.2), scale=(1.1, 0.9, 1.0)))

    def test_a_posture_may_turn_a_joint_past_75_degrees(self):
        # A piece of the standing creature is rigid and turns 75 degrees at most; the creature
        # asleep is sculpted whole in its posture, and a knee folds as far as the animal's does.
        self.assertGreater(110.0, fiche.MAX_TURN)
        folded = load_text(bent("HoofL", "rx = -110")).asleep.pose["HoofL"]
        self.assertEqual(folded.turns, (("z", 0.0), ("y", 0.0), ("x", -110.0)))
        wound = load_text(bent("ArmR", 'turns = [["y", 170.0]]')).asleep.pose["ArmR"]
        self.assertEqual(wound.turns, (("y", 170.0),))

    def test_a_skeleton_may_leave_every_joint_as_it_stands(self):
        standing = ASLEEP[: ASLEEP.index("[asleep.pose.Trunk]")]
        self.assertEqual(load_text(standing).asleep.pose, {})

    def test_the_eyes_take_no_joint(self):
        # Asleep the eyes are shut: what hangs from the bone Eyes is left out of the sleeping body.
        volumes = {volume.name: volume for volume in load_text(ASLEEP + EYES + EYE).volumes}
        self.assertEqual((volumes["eyeL"].bone, volumes["eyeL"].asleep), ("Eyes", None))
        self.assertIsNone(volumes["eyeR"].asleep)
        with self.assertRaises(fiche.FicheError) as raised:
            load_text(ASLEEP + EYES + swap(EYE, 'bone = "Eyes"\n', 'bone = "Eyes"\nasleep = "Head"\n'))
        self.assertEqual(raised.exception.field, "volume[5].asleep")
        self.assertIn("Eyes", str(raised.exception))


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

    def test_a_legendary_has_room_for_wings_heads_and_tentacles(self):
        def with_extra(bones, glows=0):
            extra = "".join(f'\n[[bone]]\nname = "Extra{i}"\nparent = "Body"\npivot = [0.0, 1.0, 0.0]\n' for i in range(bones))
            extra += "".join(
                f'\n[[bone]]\nname = "Glow{i}"\nparent = "Body"\npivot = [0.0, 1.0, 0.0]\nglow = true\n' for i in range(glows)
            )
            text = swap(VALID, 'id = "test_beast"', 'id = "test_legendary"')
            return text.replace("[[volume]]", extra + "\n[[volume]]", 1)

        self.assertEqual(len(load_text(with_extra(8, 6)).bones), 20)
        for text in (with_extra(9), with_extra(0, 7)):
            self.assertEqual(self.refused(text).field, "bones")

    def test_each_head_has_eyes_of_its_own(self):
        # Several heads turn apart, and so do the eyes on each: asleep all of them are shut.
        sided = EYES.replace('name = "Eyes"', 'name = "Eyes"\nmirror = true')
        volumes = {volume.name: volume for volume in load_text(ASLEEP + sided + EYE).volumes}
        self.assertEqual((volumes["eyeL"].bone, volumes["eyeR"].bone), ("EyesL", "EyesR"))
        self.assertEqual((volumes["eyeL"].asleep, volumes["eyeR"].asleep), (None, None))
        self.assertTrue(all(fiche.is_eyes(name) for name in ("Eyes", "EyesL", "EyesR")))
        self.assertFalse(fiche.is_eyes("Eyesore"))

    def test_a_glow_piece_can_be_dimmed_for_the_game(self):
        self.assertEqual(load_text(glowing("glow_level = 0.5")).glow_level, {"Spark": 0.5})
        self.assertEqual(load_text(glowing()).glow_level, {})
        # At 0 the game draws the piece like any other: it does not glow there at all.
        self.assertEqual(load_text(glowing("glow_level = 0")).glow_level, {"Spark": 0.0})
        self.assertEqual(self.refused(glowing("glow_level = -0.1")).field, "bone[4].glow_level")
        self.assertEqual(self.refused(glowing("glow_level = 1.5")).field, "bone[4].glow_level")
        dim_head = VALID.replace('pivot = [0.0, 1.3, -1.0]', 'pivot = [0.0, 1.3, -1.0]\nglow_level = 0.5')
        self.assertEqual(self.refused(dim_head).field, "bone[1].glow_level")

    def test_a_sixth_glow_piece_is_refused(self):
        # Five: the eyes, and a crest that glows and is parted between the bones it runs over.
        extra = "".join(f'\n[[bone]]\nname = "Glow{i}"\nparent = "Body"\npivot = [0.0, 1.0, 0.0]\nglow = true\n' for i in range(6))
        error = self.refused(VALID.replace("[[volume]]", extra + "\n[[volume]]", 1))
        self.assertEqual(error.field, "bones")
        five = extra[: extra.index('\n[[bone]]\nname = "Glow5"')]
        self.assertEqual(len(load_text(VALID.replace("[[volume]]", five + "\n[[volume]]", 1)).bones), 11)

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

    def test_a_sleeping_fiche_can_shift_a_bone_of_the_posture_it_rises_from(self):
        shifted = load_text(
            ASLEEP + "\n[sleep_pose.Body]\nrx = -6\nty = -1.03\n\n[sleep_pose.Head]\ntz = 0.4\n\n[sleep_pose.LegFL]\nrx = 75\n"
        )
        # The turns stay as they were, and a shift is kept only where the fiche says it.
        turns = {"Body": (-6.0, 0.0, 0.0), "Head": (0.0, 0.0, 0.0), "LegFL": (75.0, 0.0, 0.0)}
        self.assertEqual(shifted.sleep_pose, turns)
        self.assertEqual(shifted.sleep_shift, {"Body": {"ty": -1.03}, "Head": {"tz": 0.4}})
        self.assertEqual(load_text(ASLEEP).sleep_shift, {})
        self.assertEqual(self.refused(ASLEEP + '\n[sleep_pose.Head]\nty = "low"\n').field, "sleep_pose.Head.ty")
        self.assertEqual(self.refused(ASLEEP + "\n[sleep_pose.Head]\nsx = 1\n").field, "sleep_pose.Head.sx")
        self.assertEqual(self.refused(ASLEEP + "\n[sleep_pose.Head]\nrx = 80\n").field, "sleep_pose.Head.rx")

    def test_a_shift_without_a_sleeping_body_is_refused(self):
        for bone in ("Body", "Head"):
            for key in ("tx", "ty", "tz"):
                with self.subTest(f"{bone}.{key}"):
                    error = self.refused(VALID + f"\n[sleep_pose.{bone}]\nrx = 10\n{key} = 0.1\n")
                    self.assertEqual(error.field, f"sleep_pose.{bone}.{key}")
                    self.assertIn("[asleep]", str(error))

    def test_a_creature_can_glow_less_asleep(self):
        def asleep_with(line: str, text: str = glowing(text=ASLEEP)) -> str:
            return swap(text, 'side = "left"\n', f'side = "left"\n{line}\n')

        self.assertEqual(load_text(asleep_with("glow_level = 0.35")).asleep.glow_level, 0.35)
        self.assertEqual(load_text(asleep_with("glow_level = 0")).asleep.glow_level, 0.0)
        # One that does not say it sleeps as bright as it is awake.
        self.assertIsNone(load_text(glowing(text=ASLEEP)).asleep.glow_level)
        for wrong in ("-0.1", "1.5", '"low"'):
            with self.subTest(wrong):
                self.assertEqual(self.refused(asleep_with(f"glow_level = {wrong}")).field, "asleep.glow_level")
        # Without a bone that glows there is nothing to dim, and the eyes are shut.
        for name, text in (("nothing glows", ASLEEP), ("only its eyes", ASLEEP + EYES + "glow = true\n" + EYE)):
            with self.subTest(name):
                self.assertEqual(self.refused(asleep_with("glow_level = 0.35", text)).field, "asleep.glow_level")

    def test_the_old_joint_overlap_key_is_refused(self):
        error = self.refused(VALID.replace('sleep = "curl"', 'sleep = "curl"\njoint_overlap = 1'))
        self.assertEqual(error.field, "joint_overlap")

    def test_the_posture_says_what_it_copies_and_its_side(self):
        copies, side = 'copies = "A dog asleep on its belly, its hands stretched forward"\n', 'side = "left"\n'
        cases = {
            "no copies": (swap(ASLEEP, copies, ""), "asleep.copies"),
            "empty copies": (swap(ASLEEP, copies, 'copies = ""\n'), "asleep.copies"),
            "blank copies": (swap(ASLEEP, copies, 'copies = "  "\n'), "asleep.copies"),
            "copies that is not text": (swap(ASLEEP, copies, "copies = 3\n"), "asleep.copies"),
            "no side": (swap(ASLEEP, side, ""), "asleep.side"),
            "side up": (swap(ASLEEP, side, 'side = "up"\n'), "asleep.side"),
            "side that is not text": (swap(ASLEEP, side, "side = true\n"), "asleep.side"),
        }
        for case, (text, field) in cases.items():
            with self.subTest(case):
                self.assertEqual(self.refused(text).field, field)
        self.assertEqual(load_text(swap(ASLEEP, side, 'side = "right"\n')).asleep.side, "right")

    def test_a_joint_turns_one_way_or_the_other(self):
        cases = {
            "rx and turns": ('rx = 10\nturns = [["y", 60]]', "asleep.pose.ArmL.turns"),
            "rz and turns": ('turns = [["y", 60]]\nrz = 0', "asleep.pose.ArmL.turns"),
            "an axis w": ('turns = [["y", 60], ["w", 10]]', "asleep.pose.ArmL.turns"),
            "an axis rx": ('turns = [["rx", 60]]', "asleep.pose.ArmL.turns"),
            "a turn without its degrees": ('turns = [["y"]]', "asleep.pose.ArmL.turns"),
            "degrees that are not a number": ('turns = [["y", "far"]]', "asleep.pose.ArmL.turns"),
            "turns that are not a list": ('turns = "y"', "asleep.pose.ArmL.turns"),
            "an angle that is not a number": ('rx = "far"', "asleep.pose.ArmL.rx"),
            "a shift that is not a number": ("ty = nan", "asleep.pose.ArmL.ty"),
            "sy of zero": ("sy = 0", "asleep.pose.ArmL.sy"),
            "sx under zero": ("rx = 10\nsx = -1.0", "asleep.pose.ArmL.sx"),
            "a key that is not one": ("rw = 10", "asleep.pose.ArmL.rw"),
        }
        for case, (how, field) in cases.items():
            with self.subTest(case):
                self.assertEqual(self.refused(bent("ArmL", how)).field, field)

    def test_the_ground_is_no_name_for_a_joint_nor_for_a_volume_of_a_sleeping_fiche(self):
        # Sculpted asleep, the creature has the ground for a bone and for a volume, by that name.
        self.assertEqual(fiche.GROUND, "Ground")
        cases = {
            "the root": (ASLEEP.replace("Trunk", "Ground"), "asleep.joint[0].name"),
            "a joint that hangs from another": (
                swap(ASLEEP, 'name = "Head"\nparent = "Trunk"', 'name = "Ground"\nparent = "Trunk"')
                .replace('asleep = "Head"', 'asleep = "Ground"'),
                "asleep.joint[1].name",
            ),
            "a volume": (swap(ASLEEP, 'name = "torso"\n', 'name = "Ground"\n'), "volume[0].name"),
        }
        for case, (text, field) in cases.items():
            with self.subTest(case):
                error = self.refused(text)
                self.assertEqual(error.field, field)
                self.assertIn("Ground", str(error))
        with self.subTest("a mirrored joint is not the ground: it is GroundL and GroundR"):
            sided = load_text(ASLEEP.replace("Thigh", "Ground"))
            self.assertEqual([joint.name for joint in sided.asleep.joints][-2:], ["GroundL", "GroundR"])
        with self.subTest("a fiche without a sculpting skeleton is not sculpted on a ground"):
            self.assertEqual(load_text(swap(VALID, 'name = "torso"\n', 'name = "Ground"\n')).volumes[0].name, "Ground")

    def test_no_bone_takes_the_name_of_a_sleeping_mesh(self):
        # They are pieces beside the others in the sheet, in the .glb and in assets.json.
        for name in (asleep.BODY, asleep.GLOW):
            bone = f'[[bone]]\nname = "{name}"\nparent = "Body"\npivot = [0.0, 1.2, 1.0]\n\n[[volume]]'
            for text in (VALID, ASLEEP):
                with self.subTest(name, asleep="[asleep]" in text):
                    error = self.refused(text.replace("[[volume]]", bone, 1))
                    self.assertEqual(error.field, "bone[4].name")
                    self.assertIn(name, str(error))

    def test_a_volume_without_its_joint_is_named(self):
        error = self.refused(swap(ASLEEP, 'name = "torso"\nasleep = "Trunk"\n', 'name = "torso"\n'))
        self.assertEqual(error.field, "volume[0].asleep")
        error = self.refused(swap(ASLEEP, 'bone = "LegF"\nasleep = "Hoof"\n', 'bone = "LegF"\n'))
        self.assertEqual(error.field, "volume[4].asleep")

    def test_a_joint_that_is_not_one_is_named(self):
        head = 'name = "Head"\nparent = "Trunk"'
        cases = {
            "a volume on a joint that is not there": (
                swap(ASLEEP, 'name = "torso"\nasleep = "Trunk"', 'name = "torso"\nasleep = "Wing"'),
                "volume[0].asleep", "Wing",
            ),
            # Arm is mirrored: the joints are ArmL and ArmR, and the torso is on neither side.
            "a volume of no side on a mirrored joint": (
                swap(ASLEEP, 'name = "torso"\nasleep = "Trunk"', 'name = "torso"\nasleep = "Arm"'),
                "volume[0].asleep", "Arm",
            ),
            "a joint that is not text": (
                swap(ASLEEP, 'name = "torso"\nasleep = "Trunk"', 'name = "torso"\nasleep = 3'),
                "volume[0].asleep", "3",
            ),
            "a point on a joint that is not there": (
                swap(ASLEEP, 'bone = "Head"\nasleep = "Head"\nat', 'bone = "Head"\nasleep = "Wing"\nat'),
                "points.snout.asleep", "Wing",
            ),
            "a posture for a joint that is not there": (
                ASLEEP + "\n[asleep.pose.Wing]\nrx = 10\n", "asleep.pose.Wing", "Wing",
            ),
            "a posture for both sides at once": (ASLEEP + "\n[asleep.pose.Arm]\nrx = 10\n", "asleep.pose.Arm", "Arm"),
            "a parent that is not declared": (
                swap(ASLEEP, head, 'name = "Head"\nparent = "Neck"'), "asleep.joint[1].parent", "Neck",
            ),
            "a parent that comes later": (
                swap(ASLEEP, head, 'name = "Head"\nparent = "ArmL"'), "asleep.joint[1].parent", "ArmL",
            ),
        }  # fmt: skip
        for case, (text, field, named) in cases.items():
            with self.subTest(case):
                error = self.refused(text)
                self.assertEqual(error.field, field)
                self.assertIn(named, str(error))

    def test_a_joint_without_a_skeleton_is_named(self):
        on_volume = self.refused(swap(VALID, 'name = "torso"\n', 'name = "torso"\nasleep = "Trunk"\n'))
        self.assertEqual(on_volume.field, "volume[0].asleep")
        self.assertIn("[asleep]", str(on_volume))
        point = '\n[points.snout]\nbone = "Head"\nat = [0.0, 1.3, -1.75]\n'
        self.assertEqual(load_text(VALID + point).points_asleep, {})
        on_point = self.refused(VALID + point + 'asleep = "Head"\n')
        self.assertEqual(on_point.field, "points.snout.asleep")

    def test_a_point_says_its_joint(self):
        error = self.refused(swap(ASLEEP, 'bone = "Head"\nasleep = "Head"\nat', 'bone = "Head"\nat'))
        self.assertEqual(error.field, "points.snout.asleep")

    def test_the_skeleton_has_one_root(self):
        joints = ASLEEP[ASLEEP.index("[[asleep.joint]]") : ASLEEP.index("[asleep.pose.Trunk]")]
        cases = {
            "two joints without a parent": swap(ASLEEP, 'name = "Head"\nparent = "Trunk"', 'name = "Head"'),
            # A mirrored joint is two: without a parent, two roots.
            "a root on each side": swap(
                ASLEEP, joints, '[[asleep.joint]]\nname = "Trunk"\npivot = [-0.3, 1.2, 0.0]\nmirror = true\n\n'
            ),
            "no joints": swap(ASLEEP, joints, ""),
        }
        for case, text in cases.items():
            with self.subTest(case):
                self.assertEqual(self.refused(text).field, "asleep.joint")

    def test_a_joint_is_declared_once_and_whole(self):
        arm = 'name = "Arm"\nparent = "Trunk"\npivot = [-0.5, 0.8, -0.7]\n'
        cases = {
            "a name twice": (swap(ASLEEP, 'name = "Thigh"', 'name = "Arm"'), "asleep.joint[4].name"),
            # HoofL is what the mirrored Hoof, declared after it, is called on the left.
            "the name of one side twice": (swap(ASLEEP, 'name = "Head"\nparent = "Trunk"', 'name = "HoofL"\nparent = "Trunk"'), "asleep.joint[3].name"),
            "a name that is not a plain word": (swap(ASLEEP, 'name = "Thigh"', 'name = "Thi gh"'), "asleep.joint[4].name"),
            "no pivot": (swap(ASLEEP, arm, 'name = "Arm"\nparent = "Trunk"\n'), "asleep.joint[2].pivot"),
            "a key that is not one": (swap(ASLEEP, arm, arm + "joint = 0.3\n"), "asleep.joint[2].joint"),
            "a key of the skeleton that is not one": (swap(ASLEEP, 'side = "left"\n', 'side = "left"\nsleeps = 1\n'), "asleep.sleeps"),
        }  # fmt: skip
        for case, (text, field) in cases.items():
            with self.subTest(case):
                self.assertEqual(self.refused(text).field, field)

    def test_a_file_that_is_not_toml_is_named(self):
        error = self.refused("id = = 3")
        self.assertEqual(error.field, "file")


if __name__ == "__main__":
    unittest.main()
