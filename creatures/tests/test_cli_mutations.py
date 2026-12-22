"""The commands that paint, approve and export the mutations of a creature."""

import json
import unittest
from pathlib import Path
from unittest import mock

from PIL import Image

from gen import blender, cli, preview, sheet

from . import test_cli
from .test_mutations import CLUSTER, HUMP

# Its Shadow grows nothing: smoke is thinner than the big cells of the tests, and comes out loose.
THREE = test_cli.ASLEEP + HUMP + CLUSTER + "\n[mutation.Shadow]\n"
NAMES = ["Golden", "Crystal", "Shadow"]


class Mutations(test_cli.Cli):
    # What is of the commands of the base is tested where it is written.
    for _name in [name for name in dir(test_cli.Cli) if name.startswith("test_")]:
        locals()[_name] = None
    del _name

    def setUp(self):
        super().setUp()
        self.write(THREE)
        # The small creature of the tests is built sooner than a process starts.
        alone = mock.patch.object(cli, "WORKERS", 1)
        alone.start()
        self.addCleanup(alone.stop)

    def fake_sheet(self, base, variants, outdir, reduced, size=720, title=None):
        outdir.mkdir(parents=True, exist_ok=True)
        self.painted = (title, list(variants), list(reduced))
        frame = (Image.new("RGBA", (24, 24), (200, 0, 0, 255)), 4.0)
        names = [preview.BASE, *variants]
        made = sheet.mutations([frame] * len(names), [frame] * len(names), names, "x", names)
        made.save(outdir / "mutations.png")
        return outdir / "mutations.png"

    def paint(self, *more: str) -> tuple[int, str]:
        with mock.patch.object(preview, "mutation_sheet", side_effect=self.fake_sheet):
            return self.run_cli("mutations", "test_beast", *more)

    @property
    def made(self) -> Path:
        return self.root / "out" / "test_beast" / "mutations"

    @property
    def kept(self) -> Path:
        return self.root / "approved" / "test_beast" / "mutations"

    def test_mutations_paints_each_and_keeps_its_meshes(self):
        code, printed = self.paint()
        self.assertEqual(code, 0, printed)
        self.assertEqual(self.painted, ("Test Beast · v01", NAMES, [preview.BASE, *NAMES]))
        self.assertTrue((self.made / "v01" / "mutations.png").is_file())
        found = set()
        for name in NAMES:
            said = json.loads((self.made / "v01" / name / "identity.json").read_text(encoding="utf-8"))
            self.assertTrue((self.made / "v01" / name / "reduced.npz").is_file())
            found |= {said["identity"], said["meshes"]}
        self.assertEqual(len(found), 6)
        self.paint()
        self.assertTrue((self.made / "v02").is_dir())
        # The versions of the creature itself are not touched: `approve` takes the last of those.
        self.assertEqual(sorted(path.name for path in self.made.parent.iterdir()), ["mutations"])

    def test_a_creature_without_mutations_is_told(self):
        self.write(test_cli.ASLEEP)
        code, printed = self.paint()
        self.assertEqual(code, 1)
        self.assertIn("no mutations", printed)
        self.assertOneLine(printed)

    def test_a_mutation_with_a_problem_is_named_and_nothing_is_painted(self):
        self.write(THREE.replace("a = [0.0, 1.8, 0.0]", "a = [0.0, 3.4, 0.0]"))
        code, printed = self.paint()
        self.assertEqual(code, 1)
        self.assertIn("test_beast Golden: ", printed)
        self.assertNotIn("test_beast Crystal: ", printed)
        self.assertFalse(self.made.exists())

    def test_a_failed_painting_leaves_no_version(self):
        with mock.patch.object(preview, "mutation_sheet", side_effect=blender.BlenderFailed("no")):
            code, printed = self.run_cli("mutations", "test_beast")
        self.assertEqual(code, 1)
        self.assertOneLine(printed)
        self.assertFalse((self.made / "v01").exists())

    def test_all_puts_every_painted_creature_together(self):
        self.write(THREE)
        code, _ = self.paint("--all")
        self.assertEqual(code, 0)
        with Image.open(self.root / "out" / "mutations.png") as image:
            self.assertGreater(image.width, image.height)

    def approve_both(self):
        self.preview_and_approve()
        self.paint()
        code, printed = self.run_cli("approve", "test_beast", "--mutations")
        self.assertEqual(code, 0, printed)

    def test_adding_mutations_keeps_the_creature_approved(self):
        self.write(test_cli.ASLEEP)
        self.preview_and_approve()
        self.write(THREE)
        code, printed = self.run_cli("check", "test_beast", "--all")
        self.assertEqual(code, 0, printed)
        self.assertNotIn("no longer", printed)

    def test_approve_keeps_the_mutations_beside_their_creature(self):
        self.approve_both()
        self.assertEqual(sorted(path.name for path in self.kept.iterdir()), sorted([*NAMES, "mutations.png"]))
        # The creature stays as it was approved, and approving it again leaves its mutations.
        self.assertTrue((self.kept.parent / "sheet.png").is_file())
        self.preview_and_approve()
        self.assertTrue((self.kept / "Golden" / "reduced.npz").is_file())

    def test_approve_refuses_mutations_that_changed_or_whose_creature_is_not_approved(self):
        self.paint()
        code, printed = self.run_cli("approve", "test_beast", "--mutations")
        self.assertEqual(code, 1)
        self.assertIn("approved first", printed)
        self.preview_and_approve()
        self.write(THREE.replace("size = 0.6", "size = 0.5"))
        code, printed = self.run_cli("approve", "test_beast", "--mutations")
        self.assertEqual(code, 1)
        self.assertIn("Crystal", printed)
        self.assertFalse(self.kept.exists())

    def test_export_writes_one_file_per_variant(self):
        self.approve_both()
        self.reduce.reset_mock()
        with mock.patch.object(blender, "run", side_effect=self.fake_export):
            code, printed = self.run_cli("export", "test_beast", "--mutations")
        self.assertEqual(code, 0, printed)
        files = sorted(path.name for path in (self.made.parent / "upload").iterdir())
        self.assertEqual(files, sorted(f"test_beast_{name}.glb" for name in NAMES))
        self.reduce.assert_not_called()
        # A changed fiche builds other mutations than the approved ones.
        self.write(THREE.replace("size = 0.6", "size = 0.5"))
        code, printed = self.run_cli("export", "test_beast", "--mutations")
        self.assertEqual(code, 1)
        self.assertIn("Crystal", printed)

    def test_mutations_only_go_with_what_has_them(self):
        for command in ("check", "luau", "preview"):
            code, printed = self.run_cli(command, "test_beast", "--mutations")
            self.assertEqual(code, 1)
            self.assertOneLine(printed)


if __name__ == "__main__":
    unittest.main()
