"""The commands that paint, approve and export the mutations of a creature."""

import json
import shutil
import unittest
from concurrent.futures.process import BrokenProcessPool
from pathlib import Path
from unittest import mock

import numpy as np
from PIL import Image

from gen import blender, cli, pipeline, preview, reduce, sheet

from . import test_cli
from .helpers import glowing
from .test_mutations import CLUSTER, HUMP, PLATE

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
        self.reduced = reduced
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
        # Each folder has the meshes that were painted of its own mutation.
        for name in NAMES:
            kept = reduce.load(self.made / "v01" / name / "reduced.npz")
            self.assertEqual(reduce.digest(kept), reduce.digest(self.reduced[name]))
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

    def wall(self) -> tuple[str, dict]:
        """What `mutations --all` prints and the pictures it puts on the wall."""
        with mock.patch.object(sheet, "wall", wraps=sheet.wall) as put:
            code, printed = self.paint("--all")
        self.assertEqual(code, 0, printed)
        return printed, put.call_args.args[0]

    def test_a_creature_with_fewer_mutations_keeps_its_names_on_the_wall(self):
        self.write(test_cli.ASLEEP + "\n[mutation.Shadow]\n")
        _, rows = self.wall()
        self.assertEqual(list(rows["test_beast"]), [preview.BASE, "Shadow"])
        with Image.open(self.made / "v01" / "mutations.png") as image:
            cell = (image.width - 3 * sheet.GAP) // 2
        self.assertEqual({picture.size for each in rows["test_beast"].values() for picture in each}, {(cell, cell)})

    def test_the_wall_takes_the_last_version_that_has_a_picture(self):
        self.write(test_cli.ASLEEP + "\n[mutation.Shadow]\n")
        (self.made / "v07" / "Golden").mkdir(parents=True)
        # And a creature with no picture at all is left out.
        (self.root / "fichas" / "other.toml").write_text(test_cli.ASLEEP, encoding="utf-8")
        (self.root / "out" / "other" / "mutations" / "v01").mkdir(parents=True)
        cli._wall(self.root)
        self.paint()
        (self.made / "v09").mkdir()
        with mock.patch.object(sheet, "wall", wraps=sheet.wall) as put:
            cli._wall(self.root)
        self.assertEqual({name: list(row) for name, row in put.call_args.args[0].items()}, {"test_beast": [preview.BASE, "Shadow"]})

    def test_a_plate_that_lifts_nothing_is_told_and_painted(self):
        plate = PLATE.replace("a = [0.0, 1.8, 0.0]", "a = [0.0, 4.0, 0.0]")
        self.write(test_cli.ASLEEP + plate)
        code, printed = self.paint()
        self.assertEqual(code, 0, printed)
        self.assertIn("test_beast Golden: the plate back", printed)
        self.assertTrue((self.made / "v01" / "mutations.png").is_file())
        self.write(test_cli.ASLEEP + PLATE)
        self.assertNotIn("the plate", self.paint()[1])

    def test_the_workers_are_the_ones_asked_for(self):
        with mock.patch.object(pipeline, "variants", wraps=pipeline.variants) as built:
            self.paint()
            self.assertEqual(built.call_args.args[2], 1)  # what the tests put in WORKERS
            self.paint("--workers", "2")
            self.assertEqual(built.call_args.args[2], 2)
            built.reset_mock()
            code, printed = self.paint("--workers", "0")
            self.assertEqual(code, 1)
            self.assertOneLine(printed)
            built.assert_not_called()

    def test_running_out_of_memory_says_what_to_do(self):
        for error in (MemoryError(), BrokenProcessPool("died")):
            with self.subTest(error), mock.patch.object(pipeline, "variants", side_effect=error):
                code, printed = self.paint("--workers", "2")
                self.assertEqual(code, 1)
                self.assertOneLine(printed)
                self.assertIn("memory", printed)
                self.assertIn("--workers 1", printed)
                self.assertNotIn("--workers 1", self.paint("--workers", "1")[1])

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

    def test_a_base_that_changed_after_its_approval_stops_its_mutations(self):
        self.approve_both()
        # The mutations are painted again of the fiche as it is now: only the approved base is old.
        self.write(THREE.replace("radii = [0.7, 0.6, 1.1]", "radii = [0.7, 0.6, 1.05]"))
        self.paint()
        before = {path: path.read_bytes() for path in self.kept.rglob("*") if path.is_file()}
        for command in ("approve", "export"):
            with mock.patch.object(blender, "run") as ran:
                code, printed = self.run_cli(command, "test_beast", "--mutations")
            self.assertEqual(code, 1, command)
            self.assertIn("approved first", printed)
            self.assertOneLine(printed)
            ran.assert_not_called()
        self.assertEqual({path: path.read_bytes() for path in self.kept.rglob("*") if path.is_file()}, before)

    def test_the_folders_have_to_be_the_mutations_of_the_fiche(self):
        self.approve_both()
        for text, other in ((test_cli.ASLEEP + HUMP + "\n[mutation.Shadow]\n", "Crystal"), (THREE, "Rainbow")):
            self.write(text)
            if other == "Rainbow":
                for folder in (self.made / "v01", self.kept):
                    (folder / other).mkdir()
            for command in ("approve", "export"):
                with self.subTest(other, command=command), mock.patch.object(blender, "run") as ran:
                    code, printed = self.run_cli(command, "test_beast", "--mutations")
                    self.assertEqual(code, 1)
                    self.assertOneLine(printed)
                    self.assertIn(other, printed)
                    ran.assert_not_called()

    def test_an_approval_that_fails_leaves_the_one_before(self):
        self.approve_both()
        before = {path.relative_to(self.kept): path.read_bytes() for path in self.kept.rglob("*") if path.is_file()}
        rename = Path.rename

        def stuck(path: Path, target: Path):
            if Path(target) == self.kept and "new" in path.name:
                raise PermissionError("in use")
            return rename(path, target)

        for name, broken in (("copy", mock.patch.object(shutil, "copytree", side_effect=OSError("full"))),
                             ("swap", mock.patch.object(Path, "rename", stuck))):  # fmt: skip
            with self.subTest(name), broken:
                code, printed = self.run_cli("approve", "test_beast", "--mutations")
                self.assertEqual(code, 1)
                self.assertOneLine(printed)
            after = {path.relative_to(self.kept): path.read_bytes() for path in self.kept.rglob("*") if path.is_file()}
            self.assertEqual(after, before)
            self.assertEqual([path.name for path in self.kept.parent.iterdir() if path.is_dir()], ["mutations"])
        # And one that was cut in the middle of the swap is put back by the next.
        self.kept.rename(self.kept.with_name("mutations.old"))
        self.assertEqual(self.run_cli("approve", "test_beast", "--mutations")[0], 0)
        self.assertEqual([path.name for path in self.kept.parent.iterdir() if path.is_dir()], ["mutations"])

    def test_export_writes_one_file_per_variant(self):
        self.approve_both()
        self.reduce.reset_mock()
        handed = {}

        def keep(script, args, timeout=600.0, outputs=()):
            said = self.fake_export(script, args, timeout, outputs)
            handed[Path(outputs[0]).stem] = self.handed
            return said

        with mock.patch.object(blender, "run", side_effect=keep):
            code, printed = self.run_cli("export", "test_beast", "--mutations")
        self.assertEqual(code, 0, printed)
        files = sorted(path.name for path in (self.made.parent / "upload").iterdir())
        self.assertEqual(files, sorted(f"test_beast_{name}.glb" for name in NAMES))
        self.reduce.assert_not_called()
        # Each file is made of the approved meshes of its own mutation, where they stand or aside.
        colours = set()
        for name in NAMES:
            arrays, kept = handed[f"test_beast_{name}"], reduce.load(self.kept / name / "reduced.npz")
            self.assertEqual(sorted(arrays["names"]), sorted(test_cli.MESHES))
            far = {"FarSleep": kept.far_sleep, "FarStand": kept.far_stand, "SleepBody": kept.sleep_body}
            for mesh_name, built in {**kept.pieces, **far}.items():
                np.testing.assert_array_equal(arrays[f"{mesh_name}/triangles"], built.triangles)
                np.testing.assert_array_equal(arrays[f"{mesh_name}/colors"], built.colors)
                shift = arrays[f"{mesh_name}/positions"] - built.positions
                np.testing.assert_allclose(shift, np.broadcast_to(shift[0], shift.shape), atol=1e-5)
            colours.add(arrays["SleepBody/colors"].tobytes())
        self.assertEqual(len(colours), 3)
        # A changed fiche builds other mutations than the approved ones.
        self.write(THREE.replace("size = 0.6", "size = 0.5"))
        code, printed = self.run_cli("export", "test_beast", "--mutations")
        self.assertEqual(code, 1)
        self.assertIn("Crystal", printed)

    def write_variants(self, *names: str, **changes) -> None:
        """The ids of the uploaded meshes of a creature and of these mutations of it."""
        self.write_assets()
        file = self.kept.parent / "assets.json"
        said = {}
        for at, name in enumerate(names):
            stored = json.loads((self.kept / name / "identity.json").read_text(encoding="utf-8"))
            meshes = {mesh_name: f"rbxassetid://{at + 5}{i}" for i, mesh_name in enumerate(test_cli.MESHES)}
            said[name] = {"identity": stored["identity"], "reduced": stored["meshes"], "meshes": meshes, **changes}
        assets = json.loads(file.read_text(encoding="utf-8"))
        file.write_text(json.dumps({**assets, "variants": said}), encoding="utf-8")

    def write_module(self) -> tuple[str, str]:
        """What `luau` prints and the module it writes."""
        with mock.patch.object(cli, "format_luau"):
            code, printed = self.run_cli("luau", "test_beast")
        self.assertEqual(code, 0, printed)
        return printed, (self.game / "TestBeast.luau").read_text(encoding="utf-8")

    def test_luau_writes_the_variants_that_are_uploaded(self):
        self.approve_both()
        self.write_variants("Golden", "Shadow")
        self.reduce.reset_mock()
        printed, text = self.write_module()
        self.reduce.assert_not_called()
        self.assertIn("\tGolden = GOLDEN,\n\tShadow = SHADOW,\n}", text)
        self.assertNotIn("CRYSTAL", text)
        self.assertIn("rbxassetid://50", text)
        # The one that is kept and not uploaded is told.
        self.assertIn("Crystal", printed)

    def test_luau_without_uploaded_variants_writes_the_module_it_wrote(self):
        self.preview_and_approve()
        self.write_assets()
        printed, before = self.write_module()
        self.assertNotIn("Golden", printed)
        self.paint()
        self.run_cli("approve", "test_beast", "--mutations")
        with mock.patch.object(pipeline, "variants") as built:
            printed, after = self.write_module()
        built.assert_not_called()
        self.assertEqual(after, before)
        self.assertIn("Golden, Crystal, Shadow", printed)
        # Their folder says what was kept, not that anybody said yes to it.
        self.assertIn("kept and not uploaded", printed)
        self.assertNotIn("approved and not uploaded", printed)

    def test_luau_refuses_a_variant_that_changed_since_it_was_approved(self):
        self.approve_both()
        self.write_variants("Crystal")
        self.write(THREE.replace("size = 0.6", "size = 0.5"))
        printed = self.refused_luau()
        self.assertIn("Crystal", printed)
        self.assertIn("changed", printed)

    def test_luau_refuses_the_ids_of_other_meshes_of_a_variant(self):
        self.approve_both()
        for changes, told in (({"identity": "0" * 64}, "another version"), ({"reduced": "0" * 64}, "other meshes"),
                              ({"meshes": {}}, "no mesh id")):  # fmt: skip
            self.write_variants("Golden", **changes)
            with self.subTest(told):
                printed = self.refused_luau()
                self.assertIn(told, printed)
                self.assertIn("test_beast Golden", printed)

    def test_luau_names_the_mutation_of_a_wrong_mesh_id(self):
        self.approve_both()
        self.write_variants("Golden", "Shadow")
        self.change_id("Shadow", "Head", "123")
        printed = self.refused_luau()
        self.assertIn("for Head of test_beast Shadow", printed)

    def test_luau_refuses_an_id_that_two_versions_of_a_creature_share(self):
        self.approve_both()
        for name, taken in ((None, "rbxassetid://1"), ("Golden", "rbxassetid://50")):
            # The id of the Body of the creature, and that of its first mutation.
            self.write_variants("Golden", "Shadow")
            self.change_id("Shadow", "Head", taken)
            with self.subTest(taken):
                printed = self.refused_luau()
                self.assertIn(taken, printed)
                self.assertIn(f"{' '.join(filter(None, ('test_beast', name)))} Body, test_beast Shadow Head", printed)

    def test_luau_takes_one_id_for_two_meshes_that_are_the_same(self):
        # Roblox gives the same id to the same mesh: Golden leaves what glows as it was.
        self.write(glowing(text=test_cli.ASLEEP) + "\n[mutation.Golden]\n\n[mutation.Shadow]\n")
        self.approve_both()
        for mutation, refused in (("Shadow", True), ("Golden", False)):
            with self.subTest(mutation):
                self.write_variants(mutation)
                file = self.kept.parent / "assets.json"
                assets = json.loads(file.read_text(encoding="utf-8"))
                assets["meshes"] |= {"Spark": "rbxassetid://90", "SleepGlow": "rbxassetid://91"}
                assets["variants"][mutation]["meshes"] |= {"Spark": "rbxassetid://90", "SleepGlow": "rbxassetid://92"}
                file.write_text(json.dumps(assets), encoding="utf-8")
                if refused:
                    self.assertIn("test_beast Spark, test_beast Shadow Spark", self.refused_luau())
                else:
                    self.assertEqual(self.write_module()[1].count('"rbxassetid://90"'), 2)

    def change_id(self, mutation: str, mesh_name: str, mesh_id: str) -> None:
        """Writes `mesh_id` for a mesh of a mutation in the assets.json."""
        file = self.kept.parent / "assets.json"
        assets = json.loads(file.read_text(encoding="utf-8"))
        assets["variants"][mutation]["meshes"][mesh_name] = mesh_id
        file.write_text(json.dumps(assets), encoding="utf-8")

    def test_luau_refuses_variants_that_are_not_mutations_of_the_creature(self):
        self.approve_both()
        self.write_variants("Golden")
        file = self.kept.parent / "assets.json"
        assets = json.loads(file.read_text(encoding="utf-8"))
        for variants, told in (({"Rainbow": assets["variants"]["Golden"]}, "Rainbow"), (["Golden"], "variants"),
                               ({"Golden": "x"}, "Golden")):  # fmt: skip
            file.write_text(json.dumps({**assets, "variants": variants}), encoding="utf-8")
            with self.subTest(told):
                self.assertIn(told, self.refused_luau())

    def test_mutations_only_go_with_what_has_them(self):
        for command in ("check", "luau", "preview"):
            code, printed = self.run_cli(command, "test_beast", "--mutations")
            self.assertEqual(code, 1)
            self.assertOneLine(printed)


if __name__ == "__main__":
    unittest.main()
