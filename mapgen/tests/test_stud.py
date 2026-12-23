import unittest

import numpy as np

from mapgen.stud import CELL, tile


class Tile(unittest.TestCase):
    def setUp(self):
        self.image = np.asarray(tile().convert("L")).astype(int)

    def test_two_halves_of_eight_by_eight_cubes(self):
        self.assertEqual(self.image.shape, (16 * CELL, 8 * CELL))

    def test_it_only_darkens_a_little(self):
        self.assertGreater(self.image.mean(), 225)
        self.assertGreater(self.image.min(), 140)

    def test_only_the_upper_half_has_studs(self):
        studs, sides = self.image[: 8 * CELL], self.image[8 * CELL :]
        self.assertLess(studs.min(), 190)
        self.assertGreater(sides.min(), 200)

    def test_the_cubes_of_a_side_differ_in_tone(self):
        sides = self.image[8 * CELL :]
        middles = {sides[y * CELL + CELL // 2, x * CELL + CELL // 2] for y in range(8) for x in range(8)}
        self.assertGreater(len(middles), 5)

    def test_it_is_always_the_same(self):
        self.assertTrue((self.image == np.asarray(tile().convert("L"))).all())


if __name__ == "__main__":
    unittest.main()
