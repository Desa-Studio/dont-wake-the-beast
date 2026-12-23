import unittest

from mapgen.checks import problems
from mapgen.pieces import SETS, named
from mapgen.scenes import SCENES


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
        for name, zone in SCENES.items():
            with self.subTest(name):
                shown = {place["mesh"] for place in zone.landmarks()}
                laid = set(getattr(zone, "BY_GAME", ()))
                self.assertEqual({piece.name for piece in SETS[name]} - shown, laid)

    def test_every_set_has_its_scene(self):
        self.assertEqual(set(SETS), set(SCENES))


if __name__ == "__main__":
    unittest.main()
