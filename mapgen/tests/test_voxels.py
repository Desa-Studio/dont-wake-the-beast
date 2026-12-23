import unittest

import numpy as np

from mapgen.voxels import Grid

RED, BLUE = "#ff0000", "#0000ff"


class Shapes(unittest.TestCase):
    def test_a_box_stands_on_its_height_and_fills_whole_cells(self):
        grid = Grid((-4, 0, -4), (4, 8, 4))
        grid.put(grid.box((0, 0), 2, (4, 3, 2)), RED)
        self.assertEqual(int(grid.full.sum()), 4 * 3 * 2)
        self.assertEqual(np.flatnonzero(grid.full.any(axis=(0, 2))).tolist(), [2, 3, 4])

    def test_a_box_thinner_than_a_cell_still_fills_one(self):
        grid = Grid((-4, 0, -4), (4, 8, 4))
        grid.put(grid.box((0.2, 0), 0, (0.3, 1, 1)), RED)
        self.assertEqual(int(grid.full.sum()), 1)

    def test_half_cells_double_the_detail(self):
        grid = Grid((-1, 0, -1), (1, 2, 1), cell=0.5)
        grid.put(grid.box((0, 0), 0, (1, 1, 1)), RED)
        self.assertEqual(int(grid.full.sum()), 8)

    def test_a_limb_tapers(self):
        grid = Grid((-6, 0, -6), (6, 20, 6))
        grid.put(grid.limb((0, 2, 0), (0, 18, 0), 4, 1), RED)
        wide = grid.full.sum(axis=(0, 2))
        self.assertGreater(wide[3], 4 * wide[17])


class Painting(unittest.TestCase):
    def test_paint_only_touches_what_is_there(self):
        grid = Grid((0, 0, 0), (4, 1, 1))
        grid.put(grid.X < 2, RED)
        grid.paint(grid.X > 1, BLUE)
        self.assertEqual(int(grid.full.sum()), 2)
        self.assertEqual(grid.palette[grid.color[1, 0, 0]], BLUE)
        self.assertEqual(grid.palette[grid.color[0, 0, 0]], RED)

    def test_cut_empties(self):
        grid = Grid((0, 0, 0), (4, 1, 1))
        grid.put(grid.X < 9, RED)
        grid.cut(grid.X < 1)
        self.assertEqual(int(grid.full.sum()), 3)

    def test_tops_are_the_cells_under_the_sky(self):
        grid = Grid((0, 0, 0), (2, 3, 1))
        grid.put(grid.Y < 2, RED)
        self.assertEqual(np.argwhere(grid.tops()).tolist(), [[0, 1, 0], [1, 1, 0]])

    def test_a_full_column_has_its_top_at_the_edge(self):
        grid = Grid((0, 0, 0), (1, 3, 1))
        grid.put(grid.Y < 9, RED)
        self.assertEqual(np.argwhere(grid.tops()).tolist(), [[0, 2, 0]])

    def test_speckles_repeat_for_a_seed_and_cover_their_share(self):
        one, two, other = (Grid((0, 0, 0), (30, 30, 30), seed=s).speckle(0.3) for s in (1, 1, 2))
        self.assertTrue((one == two).all())
        self.assertFalse((one == other).all())
        self.assertAlmostEqual(one.mean(), 0.3, delta=0.02)


if __name__ == "__main__":
    unittest.main()
