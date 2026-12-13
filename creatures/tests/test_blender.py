import tempfile
import unittest
from pathlib import Path

from PIL import Image

from gen import blender

PROBE = Path(blender.__file__).with_name("bpy_probe.py")


def blender_available() -> bool:
    try:
        blender.find_blender()
    except blender.BlenderNotFound:
        return False
    return True


def touch(path: Path) -> Path:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(b"")
    return path


class FindBlender(unittest.TestCase):
    def test_prefers_the_variable(self):
        with tempfile.TemporaryDirectory() as tmp:
            chosen = touch(Path(tmp) / "mine" / "blender.exe")
            touch(Path(tmp) / "roots" / "Blender 5.2" / "blender.exe")
            found = blender.find_blender({"BLENDER_EXE": str(chosen)}, [Path(tmp) / "roots"])
            self.assertEqual(found, chosen)

    def test_picks_the_newest_folder(self):
        with tempfile.TemporaryDirectory() as tmp:
            touch(Path(tmp) / "Blender 4.2" / "blender.exe")
            newest = touch(Path(tmp) / "Blender 5.2" / "blender.exe")
            touch(Path(tmp) / "Blender 5.10 broken" / "readme.txt")
            self.assertEqual(blender.find_blender({}, [Path(tmp)]), newest)

    def test_missing_names_the_variable(self):
        with tempfile.TemporaryDirectory() as tmp:
            with self.assertRaises(blender.BlenderNotFound) as raised:
                blender.find_blender({}, [Path(tmp)])
            self.assertIn("BLENDER_EXE", str(raised.exception))


@unittest.skipUnless(blender_available(), "needs Blender")
class Run(unittest.TestCase):
    def script(self, tmp: str, body: str) -> Path:
        path = Path(tmp) / "script.py"
        path.write_text(body, encoding="utf8")
        return path

    def test_probe_renders_an_image(self):
        with tempfile.TemporaryDirectory() as tmp:
            png = Path(tmp) / "probe.png"
            blender.run(PROBE, [str(png)])
            with Image.open(png) as image:
                self.assertEqual(image.size, (256, 256))
                r, g, b = image.convert("RGB").getpixel((128, 128))
            self.assertGreater(g, r)
            self.assertGreater(g, b)

    def test_a_script_without_gen_ok_fails(self):
        with tempfile.TemporaryDirectory() as tmp:
            with self.assertRaises(blender.BlenderFailed) as raised:
                blender.run(self.script(tmp, 'print("hi")\n'), [])
            self.assertIn("hi", str(raised.exception))

    def test_a_failing_script_leaves_no_output(self):
        with tempfile.TemporaryDirectory() as tmp:
            out = Path(tmp) / "half.txt"
            body = (
                "import sys\n"
                "open(sys.argv[-1], 'w').write('half')\n"
                "raise RuntimeError('boom')\n"
            )
            with self.assertRaises(blender.BlenderFailed) as raised:
                blender.run(self.script(tmp, body), [str(out)], outputs=[out])
            self.assertIn("boom", str(raised.exception))
            self.assertFalse(out.exists())

    def test_a_script_that_takes_too_long_fails_and_leaves_no_output(self):
        with tempfile.TemporaryDirectory() as tmp:
            out = Path(tmp) / "late.txt"
            body = (
                "import sys, time\n"
                "open(sys.argv[-1], 'w').write('half')\n"
                "print('started', flush=True)\n"
                "time.sleep(60)\n"
            )
            with self.assertRaises(blender.BlenderFailed) as raised:
                blender.run(self.script(tmp, body), [str(out)], timeout=8.0, outputs=[out])
            message = str(raised.exception)
            self.assertIn("did not finish in 8 s", message)
            self.assertNotIn("b'", message)
            self.assertFalse(out.exists())

    def test_a_run_that_writes_no_output_fails_by_its_name(self):
        with tempfile.TemporaryDirectory() as tmp:
            out = Path(tmp) / "missing.glb"
            with self.assertRaises(blender.BlenderFailed) as raised:
                blender.run(self.script(tmp, 'print("GEN_OK")\n'), [], outputs=[out])
            self.assertIn("missing.glb", str(raised.exception))


if __name__ == "__main__":
    unittest.main()
