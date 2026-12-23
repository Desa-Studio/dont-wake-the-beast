import unittest

from mapgen import scenes
from mapgen.checks import problems
from mapgen.pieces import SETS, named


class Pieces(unittest.TestCase):
    def test_every_piece_is_ready_to_be_looked_at(self):
        for pieces in SETS.values():
            for piece in pieces:
                with self.subTest(piece.name):
                    self.assertEqual(problems(piece), [])

    def test_no_two_share_a_name(self):
        names = [piece.name for pieces in SETS.values() for piece in pieces]
        self.assertEqual(len(names), len(set(names)))

    def test_a_piece_is_found_by_its_name(self):
        self.assertEqual(named("Tortoise").name, "Tortoise")
        with self.assertRaises(KeyError):
            named("Unicorn")

    def test_the_scene_of_a_set_shows_every_piece_of_it(self):
        places, _ = scenes.base()
        gates, _ = scenes.gates()
        shown = {place["mesh"] for place in (*places, *gates)}
        self.assertEqual({piece.name for piece in SETS["base"]} - shown, set())


if __name__ == "__main__":
    unittest.main()
