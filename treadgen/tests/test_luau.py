"""py -m unittest discover -s treadgen/tests"""

import copy
import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

import luau  # noqa: E402

MODEL = {
    "name": "Test", "triangles": 100, "accent": "#ff8000", "head": [0, 7, -2],
    "belt": {"tile": 3.6, "size": [4.8, 0.3, 9.9], "center": [0, 0.75, 1.35]},
    "meshes": [
        {"mesh": "Body", "name": "Body", "glow": False, "size": [9, 9, 13.8], "offset": [0, 4.5, 0]},
        {"mesh": "Body_Glow", "name": "Body", "glow": True, "size": [1, 1, 1], "offset": [0, 9, 0]},
        {"mesh": "Lids", "name": "Lids", "glow": False, "size": [5, 2, 0.3], "offset": [0, 8, -1],
         "pivot": [0, 6, -4], "motion": "rockZ", "amp": 3, "speed": 0.5, "phase": 0},
    ],
}
LINES = """3 Body rbxassetid://1 rbxassetid://9 | 9.00 9.00 13.80 | -0.00 4.50 0.00
3 Body_Glow rbxassetid://2  | 1.00 1.00 1.00 | 0.00 9.00 0.00
3 Lids rbxassetid://3 rbxassetid://9 | 5.00 2.00 0.30 | 0.00 8.00 -1.00
3 Belt rbxassetid://4 rbxassetid://8 | 4.80 0.00 9.90 | 0.00 0.90 1.35
4 Body rbxassetid://5 rbxassetid://9 | 1.00 1.00 1.00 | 0.00 0.00 0.00
"""


class Luau(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.built = Path(folder.name)
        self.ids = self.built / "ids.txt"
        self.ids.write_text(LINES)
        (self.built / "3.json").write_text(json.dumps(MODEL))
        (self.built / "3.jpg").write_bytes(b"sheet")
        kept, luau.KEPT = luau.KEPT, self.built / "approved"
        self.addCleanup(setattr, luau, "KEPT", kept)

    def test_reads_only_the_meshes_of_its_level(self):
        ids, boxes = luau.uploads(self.ids, 3)
        self.assertEqual(set(ids), {"Body", "Body_Glow", "Lids", "Belt"})
        self.assertEqual(ids["Body_Glow"], {"mesh": "rbxassetid://2", "texture": ""})
        self.assertEqual(boxes["Lids"], [5, 2, 0.3, 0, 8, -1])

    def test_refuses_a_mesh_that_came_out_of_its_place(self):
        self.ids.write_text(LINES.replace("8.00 -1.00", "8.00 1.00"))
        with self.assertRaisesRegex(SystemExit, "Lids is not the size"):
            luau.keep(3, self.ids, self.built)

    def test_refuses_an_upload_with_a_mesh_missing(self):
        self.ids.write_text("\n".join(LINES.split("\n")[1:]))
        with self.assertRaisesRegex(SystemExit, "meshes uploaded"):
            luau.keep(3, self.ids, self.built)

    def test_refuses_too_many_triangles_and_what_does_not_fit(self):
        with self.assertRaisesRegex(SystemExit, "over 8000"):
            luau.check(4, {**MODEL, "triangles": 8001})
        luau.check(5, {**MODEL, "triangles": 8001})
        wide = copy.deepcopy(MODEL)
        wide["meshes"][0]["offset"] = [0.1, 4.5, 0]
        with self.assertRaisesRegex(SystemExit, "Body does not fit"):
            luau.check(3, wide)
        wide["meshes"][0]["offset"] = [0, 4.4, 0]
        with self.assertRaisesRegex(SystemExit, "Body does not fit"):
            luau.check(3, wide)

    def test_keeps_nothing_of_a_level_it_refuses(self):
        (self.built / "3.json").write_text(json.dumps({**MODEL, "triangles": 8001}))
        with self.assertRaisesRegex(SystemExit, "over 8000"):
            luau.keep(3, self.ids, self.built)
        self.assertFalse(luau.KEPT.exists())

    def test_what_glows_has_no_texture_and_what_moves_keeps_its_pivot(self):
        text = luau.module(3, MODEL, luau.uploads(self.ids, 3)[0])
        self.assertIn('"rbxassetid://2",\n\t\t"",', text)
        self.assertIn("Pivot = Vector3.new(0, 6, -4)", text)
        self.assertIn("Accent = Color3.fromRGB(255, 128, 0)", text)
        self.assertNotIn("Belt = mesh", text)


if __name__ == "__main__":
    unittest.main()
