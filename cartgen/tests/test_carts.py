"""What the carts must meet: the frame of the game, their size and what is uploaded of them."""

import json
import re
import tempfile
import unittest
from dataclasses import replace
from pathlib import Path
from unittest import mock

import numpy as np

from cartgen import cart as frame
from cartgen import luau
from cartgen.carts import CARTS
from cartgen.checks import problems
from cartgen.shape import Shape

SOURCE = Path(__file__).resolve().parents[2] / "src"


def number(text: str, name: str) -> float:
    return float(re.search(rf"\b{name} = ([\d.]+)", text)[1])


class Frame(unittest.TestCase):
    def test_it_is_the_one_of_the_game(self):
        looks = (SOURCE / "shared/Config/CartLooks.luau").read_text(encoding="utf-8")
        sizes = re.findall(r"Size = Vector3\.new\(([\d.]+), ([\d.]+), ([\d.]+)\)", looks)
        self.assertEqual([tuple(map(float, s)) for s in sizes], [tuple(map(float, s)) for s in frame.SIZES])
        for name, value in (("FloorRise", 0.8), ("StepRise", 0.3), ("SeatSpill", 1.25), ("SeatHeight", 2.6)):
            self.assertEqual(number(looks, name), value)
        self.assertEqual(number(looks, "HitchHeight"), frame.HITCH_HEIGHT)
        self.assertIn("HandAt = Vector3.new(%g, %g, %g)" % frame.HANDS, looks)
        carts = (SOURCE / "shared/Config/Carts.luau").read_text(encoding="utf-8")
        self.assertEqual(tuple(int(n) for n in re.findall(r"Slots = (\d+)", carts)), frame.SLOTS)
        self.assertEqual(number(carts, "HitchLength"), frame.HITCH_LENGTH)
        rig = (SOURCE / "server/Services/Carts/Rig.luau").read_text(encoding="utf-8")
        self.assertEqual(number(rig, "CART_HITCH_HEIGHT"), frame.HITCH_HEIGHT)
        self.assertIn("ROOT_HITCH_AT = Vector3.new(0, -1.2, 0.6)", rig)

    def test_seats_climb_to_the_front(self):
        seats = frame.seats(2)
        self.assertEqual([s.at for s in seats], [(0.0, 2.3, -2.0), (-1.375, 2.0, 2.0), (1.375, 2.0, 2.0)])


class Carts(unittest.TestCase):
    def test_nothing_is_wrong_with_them(self):
        for cart in CARTS:
            with self.subTest(cart.name):
                self.assertEqual(problems(cart), [])

    def test_a_mesh_is_the_same_each_time(self):
        first, again = (luau.meshes(replace(CARTS[0])) for _ in range(2))
        self.assertEqual({k: luau.print_of(m) for k, m in first.items()}, {k: luau.print_of(m) for k, m in again.items()})


class Texture(unittest.TestCase):
    def test_a_stud_takes_two_cubes(self):
        shape = Shape()
        shape.board((1, 0.25, 1), "#ffffff", (0, 0, 0))
        made = shape.mesh()
        top = [k for k in range(0, len(made.points), 4) if made.uvs[k : k + 4, 1].min() >= 0.5]
        self.assertEqual(len(top), 1)
        face = made.uvs[top[0] : top[0] + 4]
        # Two of the eight studs across, and as many down its half.
        self.assertAlmostEqual(np.ptp(face[:, 0]), 2 / 8)
        self.assertAlmostEqual(np.ptp(face[:, 1]), 2 / 16)


class Upload(unittest.TestCase):
    def test_only_what_changed_waits_and_the_module_has_every_id(self):
        cart = CARTS[3]
        with tempfile.TemporaryDirectory() as folder, mock.patch.object(luau, "APPROVED", Path(folder)):
            made = luau.pending(cart)
            self.assertEqual(set(made), set(luau.meshes(cart)))
            lines = [
                f"{name} {100 + k} " + " ".join(str(v) for v in np.ptp(mesh.points, axis=0))
                for k, (name, mesh) in enumerate(made.items())
            ]
            self.assertTrue(luau.keep_ids(cart, "1", "\n".join(lines[1:])))
            self.assertEqual(luau.assets(cart)["meshes"], {})
            self.assertEqual(luau.keep_ids(cart, "1", "\n".join(lines)), [])
            self.assertEqual(luau.pending(cart), {})
            text = luau.module(cart, {k: v["id"] for k, v in luau.assets(cart)["meshes"].items()})
            # What is uploaded and not written would never be seen.
            for k in range(len(lines)):
                self.assertIn(f'"rbxassetid://{100 + k}"', text)
            self.assertEqual(text.count(", 1.5, false)"), 4)
            self.assertEqual(text.count(", 1.5, true)"), 4)
            json.loads((Path(folder) / cart.key / "assets.json").read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
