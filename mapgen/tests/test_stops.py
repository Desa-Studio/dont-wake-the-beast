import unittest

import numpy as np

from mapgen import stops


class Stops(unittest.TestCase):
    def setUp(self):
        self.high = stops.heights()
        self.found = stops.boxes(self.high)

    def test_they_cover_the_slope_and_little_more(self):
        covered = np.zeros_like(self.high)
        for i, j, w, d, h in self.found:
            covered[i : i + w, j : j + d] = h
        over = covered - self.high
        self.assertEqual((over.min(), over.max()), (0, stops.SLACK))

    def test_the_game_has_these(self):
        self.assertEqual(stops.FILE.read_text(encoding="utf-8"), stops.text())


if __name__ == "__main__":
    unittest.main()
