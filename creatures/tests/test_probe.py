import json
import struct
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

import numpy as np

from gen import mesh, probe_model, smooth, stud
from tests.test_blender import blender_available

CREATURES = Path(__file__).resolve().parents[1]


def read_glb(path: Path) -> dict[str, dict[str, np.ndarray]]:
    """The POSITION and COLOR_0 of every mesh of a .glb, by mesh name."""
    data = path.read_bytes()
    json_length = struct.unpack_from("<I", data, 12)[0]
    document = json.loads(data[20 : 20 + json_length])
    binary = data[20 + json_length + 8 :]
    kinds = {5121: np.uint8, 5123: np.uint16, 5126: np.float32}
    widths = {"VEC2": 2, "VEC3": 3, "VEC4": 4}

    def accessor(index: int) -> np.ndarray:
        spec = document["accessors"][index]
        view = document["bufferViews"][spec["bufferView"]]
        kind, width = kinds[spec["componentType"]], widths[spec["type"]]
        start = view.get("byteOffset", 0) + spec.get("byteOffset", 0)
        stride = view.get("byteStride") or np.dtype(kind).itemsize * width
        rows = [
            np.frombuffer(binary, dtype=kind, count=width, offset=start + i * stride)
            for i in range(spec["count"])
        ]
        values = np.asarray(rows, dtype=np.float64)
        if spec.get("normalized"):
            values /= np.iinfo(kind).max
        return values

    meshes = {}
    for entry in document["meshes"]:
        attributes = entry["primitives"][0]["attributes"]
        meshes[entry["name"]] = {
            "positions": accessor(attributes["POSITION"]),
            "colors": accessor(attributes["COLOR_0"])[:, :3],
        }
    return meshes


class Probe(unittest.TestCase):
    def test_the_probe_has_six_pieces_inside_the_budget(self):
        grid = probe_model.make()
        self.assertEqual(
            grid.bones, ("Body", "Head", "LegFL", "LegFR", "LegBL", "LegBR")
        )
        self.assertLessEqual(mesh.triangle_count(smooth.as_mesh(smooth.blocks(grid, grid.occ))), 5000)
        for bone in range(len(grid.bones)):
            self.assertGreater(mesh.triangle_count(smooth.as_mesh(smooth.blocks(grid, grid.bone == bone))), 0)

    def test_the_body_is_three_by_two_by_four_studs(self):
        grid = probe_model.make()
        body = smooth.blocks(grid, grid.bone == 0)
        size = body.positions.max(axis=0) - body.positions.min(axis=0)
        self.assertEqual(size.tolist(), [3.0, 2.0, 4.0])

    def test_the_tile_is_512_and_white_at_the_centre(self):
        tile = stud.make_tile()
        self.assertEqual(tile.size, (512, 512))
        self.assertEqual(tile.mode, "RGB")
        self.assertEqual(tile.getpixel((256, 256)), (255, 255, 255))

    @unittest.skipUnless(blender_available(), "needs Blender")
    def test_the_export_writes_seven_meshes(self):
        with tempfile.TemporaryDirectory() as tmp:
            done = subprocess.run(
                [sys.executable, "-m", "gen.probe", tmp],
                cwd=CREATURES,
                capture_output=True,
                text=True,
            )
            self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
            self.assertIn("PIECES 7", done.stdout)
            glb = Path(tmp) / "probe.glb"
            self.assertGreater(glb.stat().st_size, 1024)

    @unittest.skipUnless(blender_available(), "needs Blender")
    def test_the_export_arrives_right_in_roblox(self):
        # Trial P2: Roblox reads the vertex colours as they are stored, with no gamma step, and
        # its importer turns a .glb half a turn about the vertical axis.
        with tempfile.TemporaryDirectory() as tmp:
            subprocess.run(
                [sys.executable, "-m", "gen.probe", tmp], cwd=CREATURES, check=True, capture_output=True
            )
            head = read_glb(Path(tmp) / "probe.glb")["Head"]
        nose = np.asarray(probe_model.PALETTE[probe_model.NOSE]) / 255.0
        yellow = np.isclose(head["colors"], nose, atol=1.5 / 255).all(axis=1)
        self.assertTrue(yellow.any(), "the nose keeps the bytes of its palette colour")
        # The nose is at the front, -z in the grid: in the file it sits at +z.
        self.assertGreater(head["positions"][yellow][:, 2].min(), head["positions"][:, 2].mean())
        self.assertGreater(head["positions"][:, 2].mean(), 0.0)

    @unittest.skipUnless(blender_available(), "needs Blender")
    def test_every_piece_is_written_turned_half_a_turn(self):
        # (x, y, z) leaves as (-x, y, -z): a mirror, or a swapped axis, would not pass.
        grid = probe_model.make()
        with tempfile.TemporaryDirectory() as tmp:
            subprocess.run(
                [sys.executable, "-m", "gen.probe", tmp], cwd=CREATURES, check=True, capture_output=True
            )
            written = read_glb(Path(tmp) / "probe.glb")
        self.assertEqual(sorted(written), sorted([*grid.bones, "Whole"]))
        for index, name in enumerate(grid.bones):
            ours = smooth.blocks(grid, grid.bone == index).positions.astype(np.float64)
            expected = np.unique(np.round(ours * [-1.0, 1.0, -1.0], 3), axis=0)
            theirs = np.unique(np.round(written[name]["positions"], 3), axis=0)
            self.assertEqual(theirs.tolist(), expected.tolist(), name)
        # The creature's left legs are at -x in the grid, so at +x in the file.
        self.assertGreater(written["LegFL"]["positions"][:, 0].min(), 0.0)


if __name__ == "__main__":
    unittest.main()
