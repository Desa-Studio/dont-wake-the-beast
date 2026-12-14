import re
import unittest

import numpy as np

from gen import luau, pipeline

from .helpers import glowing, quadruped


def assets_of(built) -> dict:
    meshes = {piece.name: f"rbxassetid://{100 + index}" for index, piece in enumerate(built.pieces)}
    meshes.update(FarSleep="rbxassetid://900", FarStand="rbxassetid://901")
    return {"texture": "rbxassetid://7", "meshes": meshes}


class Numbers(unittest.TestCase):
    def test_a_number_is_cut_to_its_decimals_without_trailing_zeros(self):
        self.assertEqual(luau.number(12.3456, 1), "12.3")
        self.assertEqual(luau.number(2.0, 3), "2")
        self.assertEqual(luau.number(-0.0004, 3), "0")
        self.assertEqual(luau.number(0.0126, 3), "0.013")

    def test_tracks_keep_one_decimal_for_degrees_and_three_for_studs(self):
        self.assertEqual(luau.key(np.array([12.34, 0.0, -5.06, 0.01234, 0.0, -1.5])), "12.3, 0, -5.1, 0.012, 0, -1.5")


class Module(unittest.TestCase):
    def setUp(self):
        self.built = pipeline.build(quadruped())
        self.text = luau.data_module(self.built, assets_of(self.built))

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
        self.assertEqual(self.text, luau.data_module(again, assets_of(again)))

    def test_the_module_names_every_piece_bone_and_clip(self):
        for piece in self.built.pieces:
            self.assertIn(f'Name = "{piece.name}", MeshId = "rbxassetid://', self.text)
        for name in self.built.clips:
            self.assertIn(f"\t{name} = table.freeze({{", self.text)
        self.assertIn('Id = "test_beast"', self.text)
        self.assertIn('FarSleepMeshId = "rbxassetid://900"', self.text)

    def test_a_piece_carries_how_bright_it_glows(self):
        built = pipeline.build(quadruped(glowing("glow_level = 0.5")))
        text = luau.data_module(built, assets_of(built))
        self.assertRegex(text, r'Name = "Spark", .*Glow = true, GlowLevel = 0\.5 \}')
        self.assertRegex(text, r'Name = "Body", .*Glow = false, GlowLevel = 1 \}')
        plain = pipeline.build(quadruped(glowing()))
        self.assertRegex(luau.data_module(plain, assets_of(plain)), r'Name = "Spark", .*Glow = true, GlowLevel = 1 \}')

    def test_a_piece_without_its_mesh_id_is_named(self):
        assets = assets_of(self.built)
        del assets["meshes"]["Head"]
        with self.assertRaises(KeyError) as raised:
            luau.data_module(self.built, assets)
        self.assertIn("Head", str(raised.exception))

    def test_the_index_requires_each_creature(self):
        index = luau.index_module(["swamp_rare", "meadow_common"])
        self.assertTrue(index.startswith("--!strict\n"))
        self.assertIn("\tmeadow_common = require(script.MeadowCommon),\n\tswamp_rare = require(script.SwampRare),", index)
        self.assertEqual(luau.module_name("meadow_common"), "MeadowCommon")


if __name__ == "__main__":
    unittest.main()
