import unittest

import numpy as np

from mapgen import luau
from mapgen.piece import Box, Piece
from mapgen.voxels import Grid


def post():
    grid = Grid((-4, 0, -4), (4, 12, 4))
    grid.put(grid.box((1, 0), 0, (2, 8, 2)), "#ff0000")
    grid.put(grid.box((1, 0), 8, (4, 2, 4)), "#ffff00", glow=True)
    return grid


POST = Piece("Post", "small", "base", post, solids=(Box((1, 4, 0), (2, 8, 2)),))
IDS = {"Post": "rbxassetid://1", "Post_Glow": "rbxassetid://2"}


class Module(unittest.TestCase):
    def test_it_says_where_each_mesh_goes_and_what_is_solid(self):
        text = luau.module("base", (POST,), IDS, "rbxassetid://9")
        for line in (
            "--!strict",
            '\tPost = table.freeze({',
            '\t\tMeshId = "rbxassetid://1",',
            "\t\tSize = Vector3.new(2, 8, 2),",
            "\t\tOffset = Vector3.new(1, 4, 0),",
            '\t\tGlowMeshId = "rbxassetid://2",',
            "\t\tGlowSize = Vector3.new(4, 2, 4),",
            "\t\tGlowOffset = Vector3.new(1, 9, 0),",
            '\t\tTextureId = "rbxassetid://9",',
            "\t\tTinted = false,",
        ):
            self.assertIn(line, text.splitlines())
        self.assertIn("{ Center = Vector3.new(1, 4, 0), Size = Vector3.new(2, 8, 2) }", text)

    def test_a_missing_or_wrong_id_is_refused(self):
        for ids in ({}, {"Post": "rbxassetid://1"}, {**IDS, "Post": "1"}, {**IDS, "Post": IDS["Post_Glow"]}):
            with self.assertRaises(ValueError):
                luau.module("base", (POST,), ids, "rbxassetid://9")


class Identity(unittest.TestCase):
    def test_it_changes_with_the_piece(self):
        def other():
            grid = post()
            grid.paint(grid.Y < 1, "#00ff00")
            return grid

        same = luau.identity((POST,))
        self.assertEqual(same, luau.identity((POST,)))
        self.assertNotEqual(same, luau.identity((Piece("Post", "small", "base", other),)))


if __name__ == "__main__":
    unittest.main()
