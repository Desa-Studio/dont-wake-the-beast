import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from gen import mesh, probe_model, stud
from tests.test_blender import blender_available

CREATURES = Path(__file__).resolve().parents[1]


class Probe(unittest.TestCase):
    def test_the_probe_has_six_pieces_inside_the_budget(self):
        grid = probe_model.make()
        self.assertEqual(
            grid.bones, ("Body", "Head", "LegFL", "LegFR", "LegBL", "LegBR")
        )
        self.assertLessEqual(mesh.triangle_count(mesh.build(grid)), 5000)
        for bone in range(len(grid.bones)):
            self.assertGreater(mesh.triangle_count(mesh.build(grid, bone=bone)), 0)

    def test_the_body_is_three_by_two_by_four_studs(self):
        grid = probe_model.make()
        body = mesh.build(grid, bone=0)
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


if __name__ == "__main__":
    unittest.main()
