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
        for shape in (block((4, 4, 4)), block((2, 6, 16)), block((2, 5, 2))):
            self.assertIn("hides", problems(Piece("Wall", "small", "field", shape))[0])
        for shape in (block((8, 1, 8)), block((1, 9, 1))):
            self.assertEqual(problems(Piece("Fine", "small", "field", shape)), [])

    def test_a_crown_over_the_heads_on_a_thin_trunk_hides_nobody(self):
        def tree():
            grid = Grid((-10, 0, -10), (10, 20, 10))
            grid.put(grid.box((0, 0), 0, (1, 12, 1)) | grid.box((0, 0), 8, (9, 5, 9)), "#ff0000")
            return grid

        self.assertEqual(problems(Piece("Tree", "small", "field", tree)), [])

    def test_a_solid_stays_inside_its_piece(self):
        wide = Piece("Wide", "small", "base", block((4, 4, 4)), solids=(Box((0, 2, 0), (9, 4, 4)),))
        self.assertIn("solid", problems(wide)[0])

    def test_a_solid_is_no_wider_than_what_is_drawn_at_foot_height(self):
        def lamp():
            grid = Grid((-10, 0, -10), (10, 20, 10))
            grid.put(grid.box((0, 0), 0, (2, 12, 2)) | grid.box((0, 0), 9, (12, 2, 12)), "#ff0000")
            return grid

        wall = Piece("Lamp", "small", "base", lamp, solids=(Box((0, 5, 0), (12, 10, 12)),))
        self.assertIn("nobody sees", problems(wall)[0])
        pole = Piece("Lamp", "small", "base", lamp, solids=(Box((0, 5, 0), (3, 10, 3)),))
        self.assertEqual(problems(pole), [])

    def test_a_piece_stands_on_the_ground(self):
        self.assertIn("ground", problems(Piece("Up", "small", "base", block((4, 4, 4), y=3)))[0])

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
