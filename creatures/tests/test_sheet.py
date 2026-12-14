import tempfile
import unittest
from pathlib import Path

from PIL import Image

from gen import sheet

COLOURS = {
    "front": (200, 40, 40), "three_quarter": (40, 200, 40), "left": (40, 40, 200),
    "back": (200, 200, 40), "right": (200, 40, 200), "top": (40, 200, 200),
}  # fmt: skip


def views(size=64):
    return {name: Image.new("RGB", (size, size), colour) for name, colour in COLOURS.items()}


class Compose(unittest.TestCase):
    def test_the_sheet_places_the_six_views_and_the_text(self):
        made = sheet.compose(views(), "Meadow Snoozer v03", ["2.8 x 2.8 x 4.5 studs", "2170 triangles"])
        self.assertEqual(made.width, 3 * 64 + 4 * sheet.GAP)
        seen = {made.getpixel(sheet.cell_centre(index, 64)) for index in range(6)}
        self.assertEqual(seen, set(COLOURS.values()))
        # The first row of views starts under a header that holds the title and the lines.
        self.assertEqual(made.getpixel(sheet.cell_centre(0, 64)), COLOURS[sheet.VIEWS[0]])
        header = made.crop((0, 0, made.width, sheet.header_height(2)))
        self.assertGreater(len(header.getcolors(4096)), 1)

    def test_a_missing_view_is_named(self):
        some = views()
        del some["top"]
        with self.assertRaises(KeyError) as raised:
            sheet.compose(some, "x", [])
        self.assertIn("top", str(raised.exception))

    def test_a_gif_has_its_frames_and_loops(self):
        frames = [Image.new("RGB", (32, 32), (10 * i, 0, 0)) for i in range(5)]
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "turn.gif"
            sheet.gif(frames, path, fps=15)
            with Image.open(path) as made:
                self.assertEqual(made.n_frames, 5)
                self.assertEqual(made.info["loop"], 0)
                self.assertEqual(made.info["duration"], 70)


if __name__ == "__main__":
    unittest.main()
