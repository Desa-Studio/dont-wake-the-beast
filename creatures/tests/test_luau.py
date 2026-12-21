import re
import unittest
from dataclasses import replace

import numpy as np

from gen import luau, mesh, pipeline

from .helpers import ASLEEP, fake_reduce, glowing, quadruped


def assets_of(built) -> dict:
    meshes = {piece.name: f"rbxassetid://{100 + index}" for index, piece in enumerate(built.pieces)}
    meshes.update(FarSleep="rbxassetid://900", FarStand="rbxassetid://901")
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
        for left in ("Sleep = ", "Stir = ", "SLEEP_", "STIR_"):
            self.assertNotIn(left, text)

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


if __name__ == "__main__":
    unittest.main()
