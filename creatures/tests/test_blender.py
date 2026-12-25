import os
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from PIL import Image

from gen import blender

PROBE = Path(blender.__file__).with_name("bpy_probe.py")


def blender_available() -> bool:
    try:
        blender.find_blender()
    except blender.BlenderNotFound:
        # A mistyped BLENDER_EXE must not pass for a machine without Blender and skip the tests.
        if os.environ.get("BLENDER_EXE"):
            raise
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

    def test_a_variable_that_names_no_file_fails_even_with_blender_installed(self):
        with tempfile.TemporaryDirectory() as tmp:
            touch(Path(tmp) / "Blender 5.2" / "blender.exe")
            for wrong in (Path(tmp) / "gone" / "blender.exe", Path(tmp) / "Blender 5.2"):
                with self.subTest(wrong.name):
                    with self.assertRaises(blender.BlenderNotFound) as raised:
                        blender.find_blender({"BLENDER_EXE": str(wrong)}, [Path(tmp)])
                    self.assertIn("BLENDER_EXE", str(raised.exception))
                    self.assertIn(str(wrong), str(raised.exception))

    def test_an_empty_variable_counts_as_unset(self):
        with tempfile.TemporaryDirectory() as tmp:
            installed = touch(Path(tmp) / "Blender 5.2" / "blender.exe")
            self.assertEqual(blender.find_blender({"BLENDER_EXE": ""}, [Path(tmp)]), installed)


class BlenderAvailable(unittest.TestCase):
    def test_a_wrong_variable_does_not_skip_the_tests(self):
        with tempfile.TemporaryDirectory() as tmp:
            with mock.patch.dict(os.environ, BLENDER_EXE=str(Path(tmp) / "gone.exe")):
                with self.assertRaises(blender.BlenderNotFound):
                    blender_available()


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
                # Long enough for Blender to start on a busy PC: the file has to be there to be removed.
                blender.run(self.script(tmp, body), [str(out)], timeout=25.0, outputs=[out])
            message = str(raised.exception)
            self.assertIn("did not finish in 25 s", message)
            self.assertIn("started", message)
            self.assertNotIn("b'", message)
            self.assertFalse(out.exists())

    def test_a_run_that_writes_no_output_fails_by_its_name(self):
        with tempfile.TemporaryDirectory() as tmp:
            out = Path(tmp) / "missing.glb"
            with self.assertRaises(blender.BlenderFailed) as raised:
                blender.run(self.script(tmp, 'print("GEN_OK")\n'), [], outputs=[out])
            self.assertIn("missing.glb", str(raised.exception))

    def test_output_and_errors_keep_the_order_they_were_printed_in(self):
        with tempfile.TemporaryDirectory() as tmp:
            body = (
                "import sys\n"
                "for number in range(3):\n"
                "    print('out', number)\n"
                "    print('err', number, file=sys.stderr)\n"
                "print('GEN_OK')\n"
            )
            lines = blender.run(self.script(tmp, body), []).splitlines()
            ours = [line for line in lines if line.startswith(("out", "err", "GEN_OK"))]
            self.assertEqual(ours, ["out 0", "err 0", "out 1", "err 1", "out 2", "err 2", "GEN_OK"])
            # Blender's own banner, which it prints before it runs the script.
            self.assertTrue(lines[0].startswith("Blender "), lines)

    def test_a_late_script_shows_its_errors_too(self):
        with tempfile.TemporaryDirectory() as tmp:
            body = (
                "import sys, time\n"
                "print('started')\n"
                "print('trouble', file=sys.stderr)\n"
                "time.sleep(60)\n"
            )
            with self.assertRaises(blender.BlenderFailed) as raised:
                # Blender alone may take over 8 s to start on a busy PC, and the script has to print first.
                blender.run(self.script(tmp, body), [], timeout=25.0)
            self.assertIn("started\ntrouble", str(raised.exception))

    def test_the_python_settings_of_the_user_do_not_reach_the_script(self):
        with tempfile.TemporaryDirectory() as tmp:
            body = (
                "import sys\n"
                "print('ours', sys.argv[-1] in sys.path, sys.flags.no_user_site, sys.flags.safe_path)\n"
                "print('GEN_OK')\n"
            )
            with mock.patch.dict(os.environ, PYTHONPATH=tmp):
                os.environ.pop("PYTHONNOUSERSITE", None)
                printed = blender.run(self.script(tmp, body), [tmp])
            self.assertIn("ours False 1 True", printed.splitlines())


if __name__ == "__main__":
    unittest.main()
