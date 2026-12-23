"""The mutations of a creature: their part of the fiche, their sculpt, their builds and their pictures."""

import json
import tempfile
import unittest
from dataclasses import replace
from pathlib import Path
from unittest import mock

import numpy as np
from PIL import Image

from gen import asleep, blender, checks, fiche, pipeline, preview, recipes, reduce, sculpt, sheet
from gen.mesh import EmptyPiece, Mesh

from tests.test_asleep import EYES
from tests.test_blender import blender_available

from .helpers import ASLEEP, VALID, as_mesh, fake_reduce, fiche_of, glowing, quadruped, vol

# A volume, a cluster of crystals, a plate and a wisp of a mutation, on the creature of ASLEEP.
HUMP = (
    '\n[[mutation.Golden.volume]]\nname = "hump"\nbone = "Body"\nasleep = "Trunk"\nshape = "ellipsoid"\n'
    'a = [0.0, 1.8, 0.0]\nradii = [0.3, 0.3, 0.4]\nmaterial = "fur"\n'
)
PLATE = (
    '\n[[mutation.Golden.plate]]\nname = "back"\nbone = "Body"\nasleep = "Trunk"\nshape = "ellipsoid"\n'
    "a = [0.0, 1.8, 0.0]\nradii = [0.6, 0.4, 0.6]\nlift = 0.2\n"
)
CLUSTER = (
    '\n[[mutation.Crystal.cluster]]\nname = "back"\nbone = "Body"\nasleep = "Trunk"\n'
    "at = [0.0, 1.7, 0.0]\ntoward = [0.0, 1.0, 0.2]\nsize = 0.6\n"
)
WISP = (
    '\n[[mutation.Shadow.wisp]]\nname = "rump"\nbone = "Body"\nasleep = "Trunk"\n'
    "at = [0.0, 1.6, 0.6]\ntoward = [0.0, 1.0, 0.5]\nsize = 0.6\n"
)
THREE = ASLEEP + HUMP + CLUSTER + WISP


def colours(made: fiche.Fiche) -> dict[str, tuple[int, int, int]]:
    return {material.name: material.main for material in made.materials}


class Fiches(unittest.TestCase):
    def refused(self, text: str) -> fiche.FicheError:
        with self.assertRaises(fiche.FicheError) as caught:
            quadruped(text)
        return caught.exception

    def test_the_names_are_the_ones_of_the_game(self):
        self.assertEqual(fiche.MUTATIONS, ("Golden", "Crystal", "Shadow"))
        self.assertEqual(set(recipes.RECIPES), set(fiche.MUTATIONS))

    def test_a_fiche_without_mutations_has_none(self):
        self.assertEqual(quadruped(VALID).mutations, ())
        self.assertEqual(quadruped(VALID).mutation, "")

    def test_a_mutation_with_nothing_of_its_own_takes_the_whole_recipe(self):
        base = quadruped(ASLEEP + "\n[mutation.Shadow]\n")
        made = fiche.mutated(base, "Shadow")
        self.assertEqual((made.mutation, made.mutations), ("Shadow", ()))
        self.assertLess(sum(colours(made)["fur"]), sum(colours(base)["fur"]))
        self.assertEqual(made.volumes, base.volumes)

    def test_a_mutation_swaps_a_material_and_adds_volumes(self):
        text = ASLEEP + '\n[mutation.Golden.materials.fur]\nmain = "#C08A1E"\n' + HUMP
        base = quadruped(text)
        made = fiche.mutated(base, "Golden")
        self.assertEqual(colours(base)["fur"], (100, 100, 100))
        self.assertEqual(colours(made)["fur"], (0xC0, 0x8A, 0x1E))
        self.assertEqual([volume.name for volume in made.volumes[len(base.volumes) :]], ["hump"])
        self.assertEqual((made.bones, made.triangles, made.asleep), (base.bones, base.triangles, base.asleep))

    def test_a_swapped_material_glows_as_it_did(self):
        ember = '\n[mutation.Golden.materials.spark]\nmain = "#D9541E"\n'
        made = fiche.mutated(quadruped(glowing(text=ASLEEP) + ember), "Golden")
        spark = next(material for material in made.materials if material.name == "spark")
        self.assertEqual((spark.main, spark.glow, spark.tones), ((0xD9, 0x54, 0x1E), True, ()))
        error = self.refused(glowing(text=ASLEEP) + ember + "glow = false\n")
        self.assertEqual(error.field, "mutation.Golden.materials.spark.glow")

    def test_an_unknown_mutation_names_its_field(self):
        with self.assertRaises(fiche.FicheError) as caught:
            fiche.mutated(quadruped(ASLEEP + HUMP), "Crystal")
        self.assertEqual(caught.exception.field, "mutation")

    def test_a_mutation_name_must_be_one_of_the_game(self):
        self.assertEqual(self.refused(ASLEEP + "\n[mutation.Rainbow]\n").field, "mutation.Rainbow")

    def test_a_mutation_cannot_add_a_bone(self):
        for text, field in (
            (HUMP.replace('"Body"', '"Wing"'), "mutation.Golden.volume[0].bone"),
            (CLUSTER.replace('"Body"', '"Wing"'), "mutation.Crystal.cluster[0].bone"),
            (HUMP.replace('"Trunk"', '"Wing"'), "mutation.Golden.volume[0].asleep"),
            ('\n[[mutation.Golden.bone]]\nname = "Wing"\n', "mutation.Golden.bone"),
        ):
            with self.subTest(field):
                self.assertEqual(self.refused(ASLEEP + text).field, field)

    def test_what_a_mutation_grows_is_of_its_recipe(self):
        # A cluster is of crystal: Golden does not grow one, nor does it swap what is not there.
        wrong = CLUSTER.replace("Crystal", "Golden")
        self.assertEqual(self.refused(ASLEEP + wrong).field, "mutation.Golden.cluster")
        other = '\n[mutation.Golden.materials.feather]\nmain = "#C08A1E"\n'
        self.assertEqual(self.refused(ASLEEP + other).field, "mutation.Golden.materials.feather")

    def test_a_growth_with_a_wrong_value_is_named(self):
        for old, new, key in (
            ("size = 0.6", "size = 0.0", "size"),
            ("toward = [0.0, 1.0, 0.2]", "toward = [0.0, 0.0, 0.0]", "toward"),
            ("at = [0.0, 1.7, 0.0]\n", "", "at"),
            ("size = 0.6", "size = 0.6\ncolor = 3", "color"),
        ):
            with self.subTest(key):
                self.assertEqual(self.refused(ASLEEP + CLUSTER.replace(old, new)).field, f"mutation.Crystal.cluster[0].{key}")

    def test_a_cluster_grows_crystals_and_a_wisp_grows_smoke_on_the_joint_it_says(self):
        base = quadruped(THREE)
        for name, shape in (("Crystal", "crystal"), ("Shadow", "capsule")):
            grown = fiche.mutated(base, name).volumes[len(base.volumes) :]
            self.assertGreater(len(grown), 2)
            self.assertEqual({(volume.shape, volume.bone, volume.asleep) for volume in grown}, {(shape, "Body", "Trunk")})

    def test_smoke_is_no_thinner_than_the_grid_can_hold(self):
        # Thinner, its tip is a cell joined to nothing: a big creature has big cells.
        for cell, least in ((0.06, 0.051), (5.0, 0.0)):
            smoke = recipes.grown("Shadow", "back", (0.0, 2.0, 0.0), (0.0, 1.0, 0.0), 1.0, cell)
            self.assertGreaterEqual(min(volume["tip"] for volume in smoke), least)
            # Nor does it get thicker than it starts, however big they are.
            self.assertLess(max(volume["tip"] for volume in smoke), 0.25)

    def test_a_mutation_does_not_touch_what_the_base_glows_with(self):
        # Shadow has one light, whatever its species glows with, and it is lit in the game too.
        text = glowing("glow_level = 0.0", ASLEEP) + "\n[mutation.Shadow]\n[mutation.Golden]\n"
        base = quadruped(text)
        shadow, golden = fiche.mutated(base, "Shadow"), fiche.mutated(base, "Golden")
        self.assertNotEqual(colours(shadow)["spark"], colours(base)["spark"])
        self.assertGreater(shadow.glow_level["Spark"], 0.0)
        self.assertEqual(golden.glow_level, base.glow_level)
        self.assertEqual([m.name for m in shadow.materials if m.glow], ["spark"])

    def test_a_mutation_can_say_how_bright_the_game_draws_what_glows(self):
        text = glowing("glow_level = 0.7", ASLEEP) + EYES + "\n[mutation.Shadow]\nglow_level = 0.4\n"
        base = quadruped(text + "\n[mutation.Golden]\nglow_level = 0\n[mutation.Crystal]\n")
        said = {name: fiche.mutated(base, name).glow_level for name in ("Golden", "Crystal", "Shadow")}
        # Its own over that of its recipe, and never that of the eyes.
        self.assertEqual({name: level["Spark"] for name, level in said.items()}, {"Golden": 0, "Crystal": 0.7, "Shadow": 0.4})
        self.assertNotIn("Eyes", said["Golden"])
        self.assertEqual(base.glow_level, {"Spark": 0.7})
        for wrong in ("-0.1", "1.5", '"dim"'):
            text = glowing(text=ASLEEP) + f"\n[mutation.Golden]\nglow_level = {wrong}\n"
            self.assertEqual(self.refused(text).field, "mutation.Golden.glow_level")
        # On a creature where nothing glows it would say nothing, as on a bone that does not glow.
        self.assertEqual(self.refused(ASLEEP + "\n[mutation.Golden]\nglow_level = 0.3\n").field, "mutation.Golden.glow_level")


class Shapes(unittest.TestCase):
    def test_a_crystal_has_flat_sides_and_ends_in_a_point(self):
        made = fiche_of([vol("shard", shape="crystal", a=(0.0, 0.0, 0.0), b=(0.0, 2.0, 0.0), radii=(0.5, 0.5, 0.5))])
        points = np.array([[0.0, 1.0, 0.0], [0.0, 1.99, 0.0], [0.0, 2.01, 0.0], [0.4, 1.8, 0.0], [0.0, -0.01, 0.0], [0.7, 0.5, 0.0]])
        inside = sculpt.field(made, points) < 0
        self.assertEqual(inside.tolist(), [True, True, False, False, False, False])
        # Six flat sides: round the axis the surface is nearer in the middle of a side than at an edge.
        around = np.radians(np.arange(0.0, 360.0, 5.0))
        ring = np.stack([0.54 * np.cos(around), np.full(len(around), 0.5), 0.54 * np.sin(around)], axis=1)
        crossings = np.diff(np.append(sculpt.field(made, ring) < 0, (sculpt.field(made, ring) < 0)[0]).astype(int))
        self.assertEqual(int((crossings != 0).sum()), 12)

    def test_the_field_is_the_same_however_it_is_measured(self):
        # It leaves out the capsules far from a point: here they are all measured.
        def whole(shape: sculpt._Shape) -> np.ndarray:
            with mock.patch.object(sculpt, "_reach", return_value=(np.zeros(3), 1e6)):
                return shape.field(points)

        made = fiche.mutated(quadruped(THREE + PLATE), "Golden")
        rigged, moves = asleep.rig(made), asleep.matrices(made)
        points = np.random.default_rng(3).uniform(-2.0, 2.5, (4000, 3))
        for each, pose in ((made, None), (rigged, moves)):
            apart = whole(sculpt._Shape(each, sculpt._moves(each, pose))) - sculpt.field(each, points, pose)
            self.assertLess(np.abs(apart).max(), 1e-9)

    def test_a_crystal_needs_its_two_ends(self):
        text = VALID + '\n[[volume]]\nname = "shard"\nbone = "Body"\nshape = "crystal"\na = [0.0, 1.0, 0.0]\nradii = [0.1, 0.1, 0.1]\nmaterial = "fur"\n'
        with self.assertRaises(fiche.FicheError) as caught:
            quadruped(text)
        self.assertTrue(caught.exception.field.endswith(".b"))

    def test_a_plate_lifts_the_skin_inside_it_and_nowhere_else(self):
        ball = vol("ball")
        plate = vol("plate", a=(0.0, 2.0, 0.0), radii=(0.6, 0.6, 0.6), paint=True, material="spark", lift=0.2)
        plain, plated = fiche_of([ball]), fiche_of([ball, plate])
        points = np.array([[0.0, 2.1, 0.0], [0.0, 2.3, 0.0], [1.1, 1.0, 0.0], [0.0, -0.1, 0.0]])
        self.assertEqual((sculpt.field(plain, points) < 0).tolist(), [False] * 4)
        self.assertEqual((sculpt.field(plated, points) < 0).tolist(), [True, False, False, False])

    def test_a_plate_makes_the_grid_no_bigger_than_what_it_lifts(self):
        # Its shape says where it ends, and may reach far past the body: there is nothing there.
        ball = vol("ball")
        wide = vol("plate", a=(0.0, 2.0, 0.0), radii=(5.0, 5.0, 5.0), paint=True, lift=0.3)
        plain, plated = sculpt.sculpt(fiche_of([ball])), sculpt.sculpt(fiche_of([ball, wide]))
        self.assertLessEqual(max(np.subtract(plated.occ.shape, plain.occ.shape)), 2 * 3)
        tallest = [np.argwhere(made.occ)[:, 1].max() - made.origin[1] for made in (plain, plated)]
        self.assertAlmostEqual((tallest[1] - tallest[0]) * plain.studs_per_brick, 0.3, delta=0.13)

    def test_a_plate_that_lifts_nothing_is_told(self):
        def plate(name, y, radius):
            return vol(name, a=(0.0, y, 0.0), radii=(radius,) * 3, paint=True, lift=0.2)

        made = fiche_of([vol("ball"), plate("on_it", 2.0, 0.5), plate("over_it", 4.0, 0.5), plate("inside", 1.0, 0.4)])
        self.assertEqual(sculpt.idle_plates(made), ["over_it", "inside"])
        self.assertEqual(sculpt.idle_plates(fiche_of([vol("ball")])), [])

    def test_a_plate_does_not_lift_what_glows(self):
        spark = vol("ball", material="spark")
        plate = vol("plate", a=(0.0, 2.0, 0.0), radii=(0.6, 0.6, 0.6), paint=True, lift=0.2)
        far = vol("body", a=(0.0, -3.0, 0.0))
        points = np.array([[0.0, 2.1, 0.0]])
        self.assertGreater(sculpt.field(fiche_of([far, spark, plate]), points)[0], 0.0)


class Tones(unittest.TestCase):
    def test_the_facets_of_a_material_take_the_tones_it_has(self):
        made = fiche.mutated(quadruped(THREE), "Crystal")
        built = pipeline.build(made)
        plain = as_mesh(built.far_stand)
        toned = reduce.toned(made, plain)
        fur = next(material for material in made.materials if material.name == "fur")
        self.assertGreater(len(fur.tones), 2)
        was = (plain.colors == fur.main).all(axis=1)
        seen = {tuple(int(v) for v in row) for row in np.unique(toned.colors[was], axis=0)}
        self.assertEqual(seen, set(fur.tones))
        # A facet is of one colour, and nothing but the colour changed.
        faces = toned.colors.reshape(-1, 3, 3)
        self.assertTrue((faces == faces[:, :1]).all())
        self.assertIs(toned.positions, plain.positions)

    def test_a_creature_without_tones_stays_as_it_is(self):
        made = quadruped(VALID)
        plain = as_mesh(pipeline.build(made).far_stand)
        self.assertIs(reduce.toned(made, plain), plain)

    def test_the_tone_is_told_by_how_the_facet_looks(self):
        made = fiche.mutated(quadruped(THREE), "Shadow")
        fur = next(material for material in made.materials if material.name == "fur")
        normals = np.repeat(np.array([[0.0, 1.0, 0.0], [0.0, -1.0, 0.0]], dtype=np.float32), 3, axis=0)
        two = Mesh(np.zeros((6, 3), np.float32), normals, np.tile(np.uint8(fur.main), (6, 1)), np.arange(6, dtype=np.uint32).reshape(2, 3))
        up, down = reduce.toned(made, two).colors[[0, 3]].astype(int).sum(axis=1)
        self.assertGreater(up, down)

    @unittest.skipUnless(blender_available(), "Blender is not installed")
    def test_every_reduced_mesh_of_a_mutation_comes_in_its_tones(self):
        made = fiche.mutated(quadruped(glowing(text=THREE)), "Crystal")
        reduced = reduce.reduce(pipeline.build(made))
        allowed = {tone for material in made.materials for tone in (material.tones or (material.main,))}
        for built in (*reduced.pieces.values(), reduced.far_sleep, reduced.far_stand, reduced.sleep_body, reduced.sleep_glow):
            seen = {tuple(int(v) for v in row) for row in np.unique(built.colors, axis=0)}
            self.assertLessEqual(seen, allowed)
        self.assertGreater(len(np.unique(reduced.sleep_body.colors, axis=0)), 3)


class Variants(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.fiche = quadruped(THREE)
        cls.base = pipeline.build(cls.fiche)
        cls.variants = pipeline.variants(cls.fiche, cls.base)

    def test_there_is_a_build_for_each_mutation_with_its_sleeping_body(self):
        self.assertEqual(list(self.variants), ["Golden", "Crystal", "Shadow"])
        for name, built in self.variants.items():
            self.assertEqual(built.fiche.mutation, name)
            self.assertIsNotNone(built.lying)
            self.assertEqual([piece.name for piece in built.pieces], [piece.name for piece in self.base.pieces])
            self.assertGreater(built.lying.body.positions[:, 1].max(), 0.0)
        # What it grows it has asleep as well.
        self.assertGreater(self.variants["Crystal"].lying.grid.occ.sum(), self.base.lying.grid.occ.sum())

    def test_building_them_at_once_builds_the_same(self):
        at_once = pipeline.variants(self.fiche, self.base, workers=3)
        self.assertEqual(
            [(name, checks.identity(built)) for name, built in at_once.items()],
            [(name, checks.identity(built)) for name, built in self.variants.items()],
        )

    def test_a_mutation_that_cannot_be_built_is_named(self):
        # Alone and in a process of its own, whose errors come back in another way.
        for workers in (1, 2):
            with self.subTest(workers):
                made = quadruped(THREE)
                golden, crystal, _ = made.mutations
                everything = replace(crystal.volumes[0], shape="ellipsoid", a=(0.0, 1.0, 0.0), b=None, radii=(9.0,) * 3, cut=True)
                buried = replace(made, mutations=(golden, replace(crystal, volumes=(everything,))))
                with self.assertRaises(EmptyPiece) as raised:
                    pipeline.variants(buried, self.base, workers=workers)
                self.assertTrue(str(raised.exception).startswith("Crystal: "), raised.exception)

    def test_the_animations_are_the_ones_of_the_base(self):
        for built in self.variants.values():
            self.assertIs(built.clips, self.base.clips)
            self.assertEqual(built.breaths, self.base.breaths)

    def test_adding_a_mutation_leaves_the_identity_of_the_base(self):
        self.assertEqual(checks.identity(self.base), checks.identity(pipeline.build(quadruped(ASLEEP))))

    def test_each_variant_has_its_own_identity(self):
        found = {checks.identity(built) for built in (self.base, *self.variants.values())}
        self.assertEqual(len(found), 4)

    def test_the_identity_of_a_variant_covers_its_tones(self):
        built = self.variants["Golden"]
        materials = tuple(replace(m, tones=m.tones[:1]) for m in built.fiche.materials)
        other = replace(built, fiche=replace(built.fiche, materials=materials))
        self.assertNotEqual(checks.identity(built), checks.identity(other))

    def test_a_mutation_may_stand_out_of_the_box_a_little(self):
        def broken(size: str, text: str) -> bool:
            made = quadruped(text.replace("size = [2.0, 2.0, 3.0]", f"size = [2.0, {size}, 3.0]"))
            built = pipeline.build(fiche.mutated(made, "Golden"))
            return "fits_size" in {problem.rule for problem in checks.check(built, fake_reduce(built))}

        tall = ASLEEP + HUMP.replace("1.8", "1.9")  # 2.2 studs high
        self.assertFalse(broken("2.0", tall))
        self.assertTrue(broken("1.6", tall))


class Pictures(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        made = quadruped(glowing("glow_level = 0.0", THREE))
        cls.base = pipeline.build(made)
        cls.builds = {preview.BASE: cls.base, **pipeline.variants(made, cls.base)}
        cls.reduced = {name: fake_reduce(built) for name, built in cls.builds.items()}

    def job(self) -> dict:
        return preview.mutation_job(self.builds, self.reduced, Path("frames"), 96)

    def test_the_base_and_its_mutations_are_seen_standing_and_asleep_from_one_place(self):
        shots = {Path(shot["out"]).stem: shot for shot in self.job()["shots"]}
        names = [f"{how}_{name}" for how in ("stand", "asleep") for name in ("Base", "Golden", "Crystal", "Shadow")]
        self.assertEqual(list(shots), names)
        for how in ("stand", "asleep"):
            seen = {json.dumps([shots[f"{how}_{name}"][key] for key in ("yaw", "pitch", "target", "half", "size")])
                    for name in self.builds}  # fmt: skip
            self.assertEqual(len(seen), 1)

    def test_a_shot_shows_one_creature_and_either_its_pieces_or_its_sleeping_body(self):
        job = self.job()
        everything = {name for shot in job["shots"] for name in shot["pose"]}
        for shot in job["shots"]:
            how, name = Path(shot["out"]).stem.split("_")
            shown = everything - set(shot["hidden"])
            self.assertEqual({each.split("/")[0] for each in shown}, {name})
            self.assertEqual({f"{name}/SleepBody", f"{name}/SleepGlow"} == shown, how == "asleep")
            self.assertEqual(set(shot["pose"]), everything)

    def test_what_the_game_draws_dull_is_painted_dull(self):
        # The spark of the base is at level 0 in the game, and the one light of Shadow is not.
        self.assertEqual(set(self.job()["glow"]), {"Shadow/Spark", "Shadow/SleepGlow"})

    def test_the_sheet_is_one_picture_and_leaves_no_frames(self):
        def paint(script, args, timeout=600.0, outputs=()):
            job = json.loads(Path(args[0]).read_text(encoding="utf-8"))
            for shot in job["shots"]:
                Image.new("RGBA", (shot["size"], shot["size"]), (200, 0, 0, 255)).save(shot["out"])
            return blender.OK_LINE

        with tempfile.TemporaryDirectory() as tmp, mock.patch.object(blender, "run", side_effect=paint):
            made = preview.mutation_sheet(self.base, {k: v for k, v in self.builds.items() if k != preview.BASE}, Path(tmp), self.reduced, size=96)
            self.assertEqual(made, Path(tmp).resolve() / "mutations.png")
            self.assertEqual([path.name for path in Path(tmp).iterdir()], ["mutations.png"])
            with Image.open(made) as image:
                self.assertEqual(image.width, sheet.mutations_width(96, 4))
                cells = sheet.mutation_cells(image, 4)
            self.assertEqual([(len(row), row[0].size) for row in cells], [(4, (96, 96)), (4, (96, 96))])
            self.assertEqual(cells[1][3].getpixel((48, 48)), (200, 0, 0))
            names = ["Base", "Golden", "Crystal", "Shadow"]
            each = {name: [row[at] for row in cells] for at, name in enumerate(names)}
            wall = sheet.wall({"One": each, "Other": each}, names, cell=48)
            self.assertGreater(wall.height, 2 * 48)

    def test_the_wall_leaves_blank_the_mutation_a_creature_lacks(self):
        red, blue = (Image.new("RGB", (48, 48), colour) for colour in ((200, 0, 0), (0, 0, 200)))
        names = ["Base", "Golden", "Crystal", "Shadow"]
        wall = sheet.wall({"One": {"Base": [red, red], "Shadow": [blue, blue]}}, names, cell=48)
        wide = 2 * 48 + sheet.GAP
        columns = [wall.crop((sheet.GAP + at * (wide + sheet.GAP), 0, sheet.GAP + at * (wide + sheet.GAP) + wide, wall.height)) for at in range(4)]
        self.assertEqual([len(column.getcolors()) == 1 for column in columns], [False, True, True, False])
        middle = sheet.GAP + 24
        self.assertEqual([columns[at].getpixel((24, middle)) for at in (0, 3)], [(200, 0, 0), (0, 0, 200)])


if __name__ == "__main__":
    unittest.main()
