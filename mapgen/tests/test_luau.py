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
            '\tPost = {',
            '\t\tMeshId = "rbxassetid://1",',
            "\t\tSize = Vector3.new(2, 8, 2),",
            "\t\tOffset = Vector3.new(1, 4, 0),",
            '\t\tGlowMeshId = "rbxassetid://2",',
            "\t\tGlowSize = Vector3.new(4, 2, 4),",
            "\t\tGlowOffset = Vector3.new(1, 9, 0),",
            '\t\tTextureId = "rbxassetid://9",',
            "\t\tTinted = false,",
            "\t\tRoom = 0,",
            "\t\tQuiet = false,",
        ):
            self.assertIn(line, text.splitlines())
        self.assertIn("solid(Vector3.new(1, 4, 0), Vector3.new(2, 8, 2)),", text)

    def test_a_piece_that_only_glows_has_no_other_mesh(self):
        def lamp() -> Grid:
            grid = Grid((-1, 0, -1), (1, 2, 1))
            grid.put(grid.box((0, 0), 0, (2, 2, 2)), "#ffcc00", glow=True)
            return grid

        text = luau.module("base", [Piece("Lamp", "small", "base", lamp)], {"Lamp_Glow": "rbxassetid://7"}, "")
        self.assertIn('\t\tMeshId = "",', text)
        self.assertIn('GlowMeshId = "rbxassetid://7"', text)

    def test_a_missing_or_wrong_id_is_refused(self):
        for ids in ({}, {"Post": "rbxassetid://1"}, {**IDS, "Post": "1"}, {**IDS, "Post": IDS["Post_Glow"]}):
            with self.assertRaises(ValueError):
                luau.module("base", (POST,), ids, "rbxassetid://9")

    def test_two_pieces_share_an_id_only_when_they_are_the_same_mesh(self):
        twin = Piece("Twin", "small", "base", post)
        ids = {**IDS, "Twin": IDS["Post"], "Twin_Glow": IDS["Post_Glow"]}
        self.assertIn("Twin = {", luau.module("base", (POST, twin), ids, "rbxassetid://9"))


class Landmarks(unittest.TestCase):
    def test_it_says_where_each_piece_stands(self):
        places = [
            {"mesh": "Post", "at": (1, 0, -2.5), "turn": 3},
            {"mesh": "Roof", "at": (0, 0.02, 0), "turn": 0, "scale": 1.074, "tint": "#ff8000"},
        ]
        text = luau.landmarks("base", places)
        self.assertIn('\t{ Piece = "Post", At = Vector3.new(1, 0, -2.5), Turn = 3, Scale = 1 },', text)
        self.assertIn(
            '\t{ Piece = "Roof", At = Vector3.new(0, 0.02, 0), Turn = 0, Scale = 1.07, Tint = Color3.fromRGB(255, 128, 0) },',
            text,
        )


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
