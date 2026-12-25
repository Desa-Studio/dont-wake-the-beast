import unittest

import numpy as np

from mapgen.checks import meshes, problems
from mapgen.pieces import SETS, named, plots
from mapgen.piece import CEILINGS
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

    def test_a_pen_cut_in_four_weighs_no_more_than_a_piece(self):
        def weigh(name):
            piece = named(name)
            return sum(len(made.triangles) for made in meshes(piece, piece.build()) if made)

        for look in plots.LOOKS:
            with self.subTest(look):
                names = [piece.name for piece in plots.PIECES if piece.name.startswith(look)]
                self.assertLessEqual(weigh("PenTint") + sum(map(weigh, names)), CEILINGS["medium"])

    def test_nothing_new_stands_where_a_player_walks_in_a_pen(self):
        # What is solid of every pen is that of `Pen`: a cube of another one, a stud past it at most, is by it.
        def standing(grid):
            on_plot = (abs(grid.X) < 19) & (grid.Z > 0) & (grid.Z < 48)
            return {tuple(spot) for spot in np.argwhere(grid.full & on_plot & (grid.Y > 0) & (grid.Y < 5)) + grid.low.astype(int)}

        old = {(x + i, z + k) for x, _, z in standing(named("Pen").build()) for i in (-1, 0, 1) for k in (-1, 0, 1)}
        for look, build in plots.LOOKS.items():
            with self.subTest(look):
                self.assertEqual({(x, z) for x, _, z in standing(build())} - old, set())

    def test_every_set_has_its_scene(self):
        self.assertEqual(set(SETS), set(SCENES))


if __name__ == "__main__":
    unittest.main()
