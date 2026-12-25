import unittest
from pathlib import Path

import numpy as np

from gen import cli, faces, fiche as fiches, reduce

ROOT = Path(__file__).resolve().parent.parent
MODULE = ROOT.parent / "src" / "shared" / "Config" / "Faces.luau"


def approved(name: str) -> reduce.Reduced:
    return reduce.load(ROOT / "approved" / name / reduce.FILE)


def found(name: str) -> list[faces.Eye]:
    return faces.eyes(fiches.load(ROOT / "fichas" / f"{name}.toml"), approved(name))


class FacesOfTheApproved(unittest.TestCase):
    """What holds for the eyes of every creature of the game."""

    @classmethod
    def setUpClass(cls):
        cls.all = {path.parent.name: found(path.parent.name) for path in (ROOT / "approved").glob(f"*/{reduce.FILE}")}

    def test_every_creature_has_them_in_pairs(self):
        self.assertEqual(len(self.all), 25)
        for name, eyes in self.all.items():
            self.assertTrue(eyes and len(eyes) % 2 == 0, name)

    def test_the_two_of_a_pair_are_opposite(self):
        for name, eyes in self.all.items():
            for one, other in zip(eyes[::2], eyes[1::2]):
                self.assertLess(one.seat.out[0] * other.seat.out[0], 0, name)
                self.assertEqual(one.half, other.half, name)

    def test_each_looks_out_of_the_skin_and_has_the_snout_to_a_side(self):
        for name, eyes in self.all.items():
            for eye in eyes:
                for seat in filter(None, (eye.seat, eye.lying)):
                    self.assertAlmostEqual(float(np.linalg.norm(seat.out)), 1, places=5, msg=name)
                    self.assertAlmostEqual(float(np.linalg.norm(seat.side)), 1, places=5, msg=name)
                    self.assertAlmostEqual(float(seat.out @ seat.side), 0, places=5, msg=name)

    def seats(self):
        """Every seat of every eye, with the skin it is on."""
        for name, eyes in self.all.items():
            reduced = approved(name)
            for eye in eyes:
                yield name, eye, eye.seat, faces._facets(reduced.pieces[eye.bone])
                if eye.lying is not None:
                    yield name, eye, eye.lying, faces._facets(reduced.sleep_body)

    def test_no_eye_floats_over_the_skin_nor_sinks_in_it(self):
        for name, eye, seat, skin in self.seats():
            rim = faces.rim(skin, seat, eye.half)
            self.assertGreater(rim, -0.55, f"{name} floats")
            self.assertLess(rim, 0.2, f"{name} sinks")

    def test_no_brow_is_under_the_skin(self):
        for name, eye, seat, skin in self.seats():
            heights = [faces.over(skin, seat, eye.half, tall) for tall in (faces.BROWS if seat is eye.seat else faces.BROWS[1:])]
            front = faces.BROW_FRONT + seat.brow / eye.half[1]
            if seat.brow < faces.BROW_MOST * eye.half[1] * 0.99:
                self.assertGreater(front, max(heights) + 0.1, name)

    def test_almost_every_one_shows_an_eye_asleep(self):
        hidden = [name for name, eyes in self.all.items() if all(eye.lying is None for eye in eyes)]
        # It sleeps curled up over its face.
        self.assertEqual(hidden, ["canyon_common"])

    def test_the_brow_stands_out_of_the_skin(self):
        for name, eyes in self.all.items():
            skin = eyes[0].skin
            self.assertGreater(abs(faces._light(faces.brow(skin)) - faces._light(skin)), 25, name)


class FacesModule(unittest.TestCase):
    def test_the_one_of_the_game_is_what_the_fiches_say(self):
        def words(text: str) -> list[str]:
            return text.replace(",", " ").split()

        self.assertEqual(words(MODULE.read_text(encoding="utf-8")), words(cli._faces(ROOT)))


if __name__ == "__main__":
    unittest.main()
