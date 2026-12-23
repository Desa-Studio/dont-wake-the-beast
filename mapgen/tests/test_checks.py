import unittest

from mapgen.checks import problems
from mapgen.piece import Box, Piece
from mapgen.voxels import Grid


def block(size, y=0):
    def build():
        grid = Grid((-10, 0, -10), (10, 20, 10))
        grid.put(grid.box((0, 0), y, size), "#ff0000")
        return grid

    return build


def rough():
    grid = Grid((-10, 0, -10), (10, 20, 10))
    grid.put(grid.speckle(0.5), "#ff0000")
    return grid


class Problems(unittest.TestCase):
    def test_a_sound_piece_has_none(self):
        self.assertEqual(problems(Piece("Box", "small", "base", block((4, 4, 4)))), [])

    def test_too_many_triangles(self):
        self.assertIn("triangles", problems(Piece("Rough", "small", "base", rough))[0])

    def test_nothing_in_it(self):
        self.assertIn("empty", problems(Piece("None", "small", "base", lambda: Grid((0, 0, 0), (2, 2, 2))))[0])

    def test_what_stands_in_the_field_hides_no_beast(self):
        self.assertIn("hides", problems(Piece("Wall", "small", "field", block((4, 4, 4))))[0])
        for shape in (block((8, 1, 8)), block((1, 9, 1)), block((8, 4, 8), y=7)):
            self.assertEqual(problems(Piece("Fine", "small", "field", shape)), [])

    def test_a_solid_stays_inside_its_piece(self):
        wide = Piece("Wide", "small", "base", block((4, 4, 4)), solids=(Box((0, 2, 0), (9, 4, 4)),))
        self.assertIn("solid", problems(wide)[0])

    def test_the_way_through_stays_open(self):
        shut = Piece("Shut", "small", "center", block((4, 4, 4)), passage=Box((0, 6, 0), (20, 12, 20)))
        self.assertIn("way", problems(shut)[0])

    def test_nothing_floats(self):
        def apart():
            grid = block((4, 4, 4))()
            grid.put(grid.box((0, 0), 8, (2, 2, 2)), "#ff0000")
            return grid

        self.assertIn("floats", problems(Piece("Apart", "small", "base", apart))[0])

    def test_a_tinted_piece_is_white_or_grey(self):
        self.assertIn("white", problems(Piece("Red", "small", "base", block((4, 4, 4)), tint=True))[0])


if __name__ == "__main__":
    unittest.main()
