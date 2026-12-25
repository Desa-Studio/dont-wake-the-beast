import re
import unittest
from dataclasses import replace
from unittest.mock import patch

import numpy as np

from gen import luau, mesh, pipeline

from .helpers import ASLEEP, VALID, fake_reduce, glowing, quadruped

SHADOWED = glowing("glow_level = 0.5", ASLEEP) + "\n[mutation.Shadow]\n"


def assets_of(built) -> dict:
    meshes = {piece.name: f"rbxassetid://{100 + index}" for index, piece in enumerate(built.pieces)}
    meshes.update(FarSleep="rbxassetid://900", FarStand="rbxassetid://901")
    if built.lying is not None:
        meshes["SleepBody"] = "rbxassetid://902"
        if built.lying.glow is not None:
            meshes["SleepGlow"] = "rbxassetid://903"
    return {"meshes": meshes}


def module_of(built, assets: dict | None = None) -> str:
    return luau.data_module(built, fake_reduce(built), assets_of(built) if assets is None else assets)


def triangle(*corners) -> mesh.Mesh:
    """A mesh of one triangle, to know its box by."""
    return mesh.Mesh(
        positions=np.asarray(corners, dtype=np.float32),
        normals=np.zeros((3, 3), dtype=np.float32),
        colors=np.full((3, 3), 100, dtype=np.uint8),
        triangles=np.arange(3, dtype=np.uint32).reshape(1, 3),
    )


class Numbers(unittest.TestCase):
    def test_a_number_is_cut_to_its_decimals_without_trailing_zeros(self):
        self.assertEqual(luau.number(12.3456, 1), "12.3")
        self.assertEqual(luau.number(2.0, 3), "2")
        self.assertEqual(luau.number(-0.0004, 3), "0")
        self.assertEqual(luau.number(0.0126, 3), "0.013")

    def test_tracks_keep_one_decimal_for_degrees_and_three_for_studs(self):
        self.assertEqual(luau.key(np.array([12.34, 0.0, -5.06, 0.01234, 0.0, -1.5])), "12.3, 0, -5.1, 0.012, 0, -1.5")


def asleep_of(text: str) -> str:
    """The field `Asleep` of a module, as it is written."""
    return text[text.index("\tAsleep = table.freeze({") : text.index("\n\t}),\n})") + len("\n\t}),")]


class Module(unittest.TestCase):
    def setUp(self):
        self.built = pipeline.build(quadruped())
        self.text = module_of(self.built)

    def test_the_module_is_strict_and_frozen(self):
        self.assertTrue(self.text.startswith("--!strict\n"))
        # A list or a dictionary is declared with its type and frozen by name; every other
        # table is frozen where it is written.
        declared = re.findall(r"^local (\w+): .* = \{\}?$", self.text, re.MULTILINE)
        self.assertGreater(len(declared), 3)
        for label in declared:
            self.assertIn(f"table.freeze({label})\n", self.text)
        rest = re.sub(r"^local \w+: .* = \{\}?$", "", self.text, flags=re.MULTILINE)
        self.assertEqual(rest.count("{"), rest.count("table.freeze({"))
        self.assertTrue(self.text.rstrip().endswith("return TestBeast"))

    def test_a_track_takes_one_line_out_of_the_formatters_reach(self):
        # The repository caps a file at 400 lines, and the formatter would give each number one.
        self.assertLess(self.text.count("\n"), 250)
        walk = self.text[self.text.index("local WALK_TRACKS") : self.text.index("table.freeze(WALK_TRACKS)")]
        self.assertEqual(walk.count("\n"), len(self.built.clips["Walk"].tracks) + 3)
        self.assertIn("-- stylua: ignore start\nlocal WALK_TRACKS", self.text)

    def test_the_module_is_the_same_twice(self):
        again = pipeline.build(quadruped())
        self.assertEqual(self.text, module_of(again))

    def test_the_module_names_every_piece_bone_and_clip(self):
        for piece in self.built.pieces:
            self.assertIn(f'Name = "{piece.name}", MeshId = "rbxassetid://', self.text)
        for name in self.built.clips:
            self.assertIn(f"\t{name} = table.freeze({{", self.text)
        self.assertIn('Id = "test_beast"', self.text)
        self.assertIn('FarSleepMeshId = "rbxassetid://900"', self.text)

    def test_the_module_names_the_clips_the_creature_has(self):
        def named(text: str) -> list[str]:
            return re.findall(r"^\t(\w+) = table\.freeze\(\{\n\t\tSeconds", text, re.MULTILINE)

        self.assertEqual(named(self.text), ["Sleep", "Stir", "Awake", "Idle", "Walk", "Run"])
        # A creature with a sleeping body sleeps without clips of bones.
        text = module_of(pipeline.build(quadruped(ASLEEP)))
        self.assertEqual(named(text), ["Awake", "Idle", "Walk", "Run"])
        animated = text[text.index("local CLIPS") : text.index("table.freeze(CLIPS)")]
        for left in ("Sleep", "Stir"):
            self.assertNotIn(left, animated)
        for left in ("SLEEP_", "STIR_"):
            self.assertNotIn(left, text)

    def test_a_clip_lasts_what_its_keys_do(self):
        # 0.7 s are 10.5 keys: Python rounds the half to 10 and Luau to 11, and the game would draw no such creature.
        run = self.built.clips["Run"]
        tracks = {bone: values[:11] for bone, values in run.tracks.items()}
        self.built.clips["Run"] = replace(run, seconds=0.7, tracks=tracks)
        text = module_of(self.built)
        self.assertIn("\tRun = table.freeze({\n\t\tSeconds = 0.667,", text)

    def test_a_piece_carries_how_bright_it_glows(self):
        built = pipeline.build(quadruped(glowing("glow_level = 0.5")))
        text = module_of(built)
        self.assertRegex(text, r'Name = "Spark", .*Glow = true, GlowLevel = 0\.5 \}')
        self.assertRegex(text, r'Name = "Body", .*Glow = false, GlowLevel = 1 \}')
        plain = pipeline.build(quadruped(glowing()))
        self.assertRegex(module_of(plain), r'Name = "Spark", .*Glow = true, GlowLevel = 1 \}')

    def test_a_piece_without_its_mesh_id_is_named(self):
        assets = assets_of(self.built)
        del assets["meshes"]["Head"]
        with self.assertRaises(KeyError) as raised:
            module_of(self.built, assets)
        self.assertIn("Head", str(raised.exception))

    def test_a_creature_has_an_empty_texture_id(self):
        # Low poly: the colour is in the vertices, and no texture is laid over them.
        self.assertIn('\tTextureId = "",\n', self.text)
        # Whatever is left in the assets of when the creature was of the voxel style.
        textured = {**assets_of(self.built), "texture": "rbxassetid://7"}
        self.assertEqual(module_of(self.built, textured), self.text)

    def test_the_boxes_are_of_the_reduced_meshes(self):
        made = fake_reduce(self.built)
        # A head, a far mesh asleep and one standing whose boxes no shell of the build has.
        head = triangle((0, 0, 0), (1, 0, 0), (0, 2, 4))
        asleep = triangle((-1, 0, -3), (1, 0, -3), (0, 0.5, 3))
        standing = triangle((-2, 0, 0), (2, 0, 0), (0, 3, 1))
        made = replace(made, pieces={**made.pieces, "Head": head}, far_sleep=asleep, far_stand=standing)
        text = luau.data_module(self.built, made, assets_of(self.built))
        # From the pivot of its bone to the middle of its box, and the size of the box.
        self.assertRegex(text, r'Name = "Head", .*Offset = Vector3\.new\(0\.5, 1, 2\), Size = Vector3\.new\(1, 2, 4\)')
        self.assertIn("\tFarSleepOffset = Vector3.new(0, 0.25, 0),\n\tFarSleepSize = Vector3.new(2, 0.5, 6),", text)
        self.assertIn("\tFarStandOffset = Vector3.new(0, 1.5, 0.5),\n\tFarStandSize = Vector3.new(4, 3, 1),", text)
        # The rest are those of the meshes it was given, not of the shells of the build.
        body = made.pieces["Body"].positions
        size = body.max(axis=0) - body.min(axis=0)
        self.assertRegex(text, r'Name = "Body", .*Size = ' + re.escape(luau._vector(size)))
        whole = self.built.pieces[0].shell.positions
        self.assertNotEqual(luau._vector(size), luau._vector(whole.max(axis=0) - whole.min(axis=0)))

    def test_the_index_requires_each_creature(self):
        index = luau.index_module(["swamp_rare", "meadow_common"])
        self.assertTrue(index.startswith("--!strict\n"))
        self.assertIn("\tmeadow_common = require(script.MeadowCommon),\n\tswamp_rare = require(script.SwampRare),", index)
        self.assertEqual(luau.module_name("meadow_common"), "MeadowCommon")


class Sleeping(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.built = pipeline.build(quadruped(ASLEEP))
        cls.lit = pipeline.build(quadruped(glowing("glow_level = 0.5", ASLEEP)))

    def test_a_creature_with_a_sleeping_body_says_it(self):
        # A body and a glow whose boxes no shell of the build has.
        body = triangle((-1, 0, -3), (1, 0, -3), (0, 0.5, 4))
        glow = triangle((0, 1, 0), (1, 1, 0), (0, 3, 4))
        made = replace(fake_reduce(self.lit), sleep_body=body, sleep_glow=glow)
        text = luau.data_module(self.lit, made, assets_of(self.lit))
        said = asleep_of(text)
        self.assertIn('\t\tMeshId = "rbxassetid://902",', said)
        self.assertIn("\t\tOffset = Vector3.new(0, 0.25, 0.5),\n\t\tSize = Vector3.new(2, 0.5, 7),", said)
        self.assertIn('\t\tGlowMeshId = "rbxassetid://903",', said)
        self.assertIn("\t\tGlowOffset = Vector3.new(0.5, 2, 2),\n\t\tGlowSize = Vector3.new(1, 2, 4),", said)
        self.assertIn("\t\tBreaths = BREATHS,", said)
        # Every field of the type `Creature.Asleep`, and no other.
        fields = ["MeshId", "Offset", "Size", "GlowMeshId", "GlowOffset", "GlowSize", "GlowLevel", "Snout", "Breaths"]
        self.assertEqual(re.findall(r"^\t\t(\w+) = ", said, re.MULTILINE), fields)
        # A record is frozen where it is written, and the dictionary by its name.
        self.assertIn("table.freeze(BREATHS)\n", text)
        self.assertLess(text.index("table.freeze(BREATHS)"), text.index("Breaths = BREATHS"))

    def test_its_breaths_are_the_ones_of_the_build(self):
        text = module_of(self.built)
        block = text[text.index("local BREATHS: { [string]: Creature.Breath } = {") : text.index("table.freeze(BREATHS)")]
        said = {
            name: dict(re.findall(r"(\w+) = ([\d.]+)", fields))
            for name, fields in re.findall(r"^\t(\w+) = table\.freeze\(\{ (.*) \}\),$", block, re.MULTILINE)
        }
        self.assertEqual(list(said), ["Sleep", "Stir"])
        for name, breath in self.built.breaths.items():
            wanted = {"Seconds": breath.seconds, "Inhale": breath.inhale, "Taller": breath.taller,
                      "Wider": breath.wider, "Bubble": breath.bubble}  # fmt: skip
            # Whole: a share of a few thousandths is not rounded to the thousandth of a stud.
            self.assertEqual({field: float(value) for field, value in said[name].items()}, wanted, name)
        self.assertEqual((said["Stir"]["Taller"], said["Stir"]["Wider"]), ("0.0125", "0.0075"))

    def test_the_sleeping_snout_is_where_the_posture_puts_it(self):
        snout = self.built.lying.snout
        self.assertNotEqual(luau._vector(snout), luau._vector(self.built.fiche.points["snout"][1]))
        self.assertIn(f"\t\tSnout = {luau._vector(snout)},", asleep_of(module_of(self.built)))
        # One without a snout blows no bubble, and says the origin as awake.
        start, end = ASLEEP.index("[points.snout]"), ASLEEP.index("[asleep]")
        without = pipeline.build(quadruped(ASLEEP[:start] + ASLEEP[end:]))
        self.assertIn("\t\tSnout = Vector3.new(0, 0, 0),", asleep_of(module_of(without)))

    def test_the_sleeping_glow_is_as_bright_as_its_brightest_bone(self):
        self.assertIn("\t\tGlowLevel = 0.5,", asleep_of(module_of(self.lit)))

        def level(*levels: tuple[str, float]) -> str:
            """What it says with one more glowing bone, and these levels."""
            tail = replace(self.lit.fiche.bones[-1], name="Tail")
            eyes = replace(tail, name="Eyes")
            fiche = replace(self.lit.fiche, bones=(*self.lit.fiche.bones, tail, eyes), glow_level=dict(levels))
            said = asleep_of(module_of(replace(self.lit, fiche=fiche)))
            return re.search(r"GlowLevel = (.*),", said).group(1)

        self.assertEqual(level(("Spark", 0.25), ("Tail", 0.75), ("Eyes", 0.5)), "0.75")
        # One that says no level is drawn at 1.
        self.assertEqual(level(("Spark", 0.25), ("Eyes", 0.5)), "1")
        # The eyes are shut: they are not in that mesh, however bright they are awake.
        self.assertEqual(level(("Spark", 0.25), ("Tail", 0.5), ("Eyes", 1.0)), "0.5")

    def test_a_creature_that_glows_less_asleep_says_its_own_level(self):
        def levels(awake: float, lying: float | None) -> tuple[str, str]:
            """The level of its glow awake and asleep, as its module says them."""
            skeleton = replace(self.lit.fiche.asleep, glow_level=lying)
            fiche = replace(self.lit.fiche, asleep=skeleton, glow_level={"Spark": awake})
            text = module_of(replace(self.lit, fiche=fiche))
            piece = re.search(r'Name = "Spark", .*GlowLevel = ([\d.]+) ', text).group(1)
            return piece, re.search(r"GlowLevel = (.*),", asleep_of(text)).group(1)

        self.assertEqual(levels(0.7, 0.35), ("0.7", "0.35"))
        self.assertEqual(levels(0.7, 0.0), ("0.7", "0"))
        self.assertEqual(levels(0.7, None), ("0.7", "0.7"))
        # Never brighter asleep than awake: a mutation that does not glow does not light up lying down.
        self.assertEqual(levels(0.0, 0.35), ("0", "0"))

    def test_a_sleeping_body_that_does_not_glow_has_an_empty_glow_id(self):
        assets = assets_of(self.built)
        # Whatever is left there of when something of it glowed.
        assets["meshes"]["SleepGlow"] = "rbxassetid://7"
        said = asleep_of(module_of(self.built, assets))
        self.assertIn(
            '\t\tGlowMeshId = "",\n\t\tGlowOffset = Vector3.new(0, 0, 0),\n'
            "\t\tGlowSize = Vector3.new(0, 0, 0),\n\t\tGlowLevel = 0,",
            said,
        )

    def test_a_sleeping_body_without_its_mesh_id_is_named(self):
        for name in ("SleepBody", "SleepGlow"):
            assets = assets_of(self.lit)
            del assets["meshes"][name]
            with self.assertRaises(KeyError) as raised:
                module_of(self.lit, assets)
            self.assertIn(name, str(raised.exception))

    def test_a_creature_without_a_sleeping_body_has_the_module_it_had(self):
        text = module_of(pipeline.build(quadruped(VALID)))
        for left in ("Asleep", "BREATHS", "Breath", "SleepBody", "SleepGlow"):
            self.assertNotIn(left, text)
        self.assertTrue(text.endswith("\tPieces = PIECES,\n\tClips = CLIPS,\n})\n\nreturn TestBeast\n"))


class Variants(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.built = pipeline.build(quadruped(SHADOWED))
        cls.shadow = pipeline.variants(cls.built.fiche, cls.built)["Shadow"]
        ids = {name: f"rbxassetid://7{at}" for at, name in enumerate(assets_of(cls.shadow)["meshes"])}
        # A box nothing of the base has.
        cls.made = replace(fake_reduce(cls.shadow), far_stand=triangle((-2, 0, 0), (2, 0, 0), (0, 3, 1)))
        cls.one = {"Shadow": (cls.shadow, cls.made, {"meshes": ids})}
        cls.text = luau.data_module(cls.built, fake_reduce(cls.built), assets_of(cls.built), cls.one)

    def test_the_module_lists_its_variants(self):
        at = self.text.index("local SHADOW: Creature.Variant = table.freeze({")
        said = self.text[at : self.text.index("\n})", at)]
        # Every field of the type `Creature.Variant`, and no other: bones and clips are the base's.
        fields = ["Pieces", "FarSleepMeshId", "FarSleepOffset", "FarSleepSize"]
        fields += ["FarStandMeshId", "FarStandOffset", "FarStandSize", "Asleep"]
        self.assertEqual(re.findall(r"^\t(\w+) = ", said, re.MULTILINE), fields)
        self.assertIn("\tFarStandOffset = Vector3.new(0, 1.5, 0.5),\n\tFarStandSize = Vector3.new(4, 3, 1),", said)
        self.assertNotIn("rbxassetid://1", said)
        self.assertIn("\tShadow = SHADOW,\n}\ntable.freeze(VARIANTS)\n", self.text)
        self.assertIn("\tVariants = VARIANTS,\n})\n\nreturn TestBeast\n", self.text)

    def test_a_variant_glows_as_its_own_fiche_says(self):
        level = luau.number(self.shadow.fiche.glow_level["Spark"], 2)
        self.assertNotEqual(level, "0.5")
        pieces = self.text[self.text.index("local SHADOW_PIECES") : self.text.index("table.freeze(SHADOW_PIECES)")]
        self.assertRegex(pieces, rf'Name = "Spark", MeshId = "rbxassetid://7\d+", .*GlowLevel = {re.escape(level)} ')
        self.assertEqual(pieces.count("Name = "), len(self.built.pieces))

    def test_its_pieces_take_one_line_each_out_of_the_formatters_reach(self):
        self.assertIn("-- stylua: ignore start\nlocal SHADOW_PIECES", self.text)

    def test_the_rest_of_the_module_is_the_one_without_variants(self):
        plain = module_of(self.built)
        self.assertEqual(plain, luau.data_module(self.built, fake_reduce(self.built), assets_of(self.built), {}))
        self.assertNotIn("ariant", plain)
        start, end = self.text.index("-- stylua: ignore start\nlocal SHADOW_PIECES"), self.text.index("local TestBeast:")
        self.assertEqual((self.text[:start] + self.text[end:]).replace("\tVariants = VARIANTS,\n", ""), plain)

    def test_a_mutated_creature_of_many_pieces_writes_its_own_in_one_line_each_too(self):
        # With eight lines a piece the module would pass its 400.
        few = "-- stylua: ignore start\nlocal PIECES"
        self.assertNotIn(few, self.text)
        with patch.object(luau, "OPEN_PIECES", len(self.built.pieces) - 1):
            self.assertIn(few, luau.data_module(self.built, fake_reduce(self.built), assets_of(self.built), self.one))
            self.assertNotIn(few, module_of(self.built))

    def test_a_variant_without_its_meshes_is_named(self):
        for name in ("Head", "FarStand", "SleepBody"):
            assets = {"meshes": {key: i for key, i in self.one["Shadow"][2]["meshes"].items() if key != name}}
            with self.assertRaises(KeyError) as raised:
                luau.data_module(self.built, fake_reduce(self.built), assets_of(self.built),
                                 {"Shadow": (self.shadow, self.made, assets)})  # fmt: skip
            self.assertIn(f"Shadow {name}", str(raised.exception))


if __name__ == "__main__":
    unittest.main()
