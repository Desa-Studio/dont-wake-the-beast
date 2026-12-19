import contextlib
import io
import json
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import numpy as np

from gen import blender, checks, cli, preview, reduce, smooth
from tests.test_blender import blender_available

from .helpers import VALID, fake_reduce, read_glb

TOO_SMALL = VALID.replace("size = [2.0, 2.0, 3.0]", "size = [1.0, 2.0, 3.0]")


class Cli(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name) / "creatures"
        self.game = Path(tmp.name) / "game"
        (self.root / "fichas").mkdir(parents=True)
        self.write(VALID)
        # The commands reduce the meshes in Blender: here they are cut to their budgets instead.
        reducing = mock.patch.object(reduce, "reduce", side_effect=fake_reduce)
        self.reduce = reducing.start()
        self.addCleanup(reducing.stop)

    def write(self, text: str) -> None:
        (self.root / "fichas" / "test_beast.toml").write_text(text, encoding="utf-8")

    def run_cli(self, *argv: str) -> tuple[int, str]:
        printed = io.StringIO()
        with contextlib.redirect_stdout(printed):
            code = cli.main(list(argv), root=self.root, game=self.game)
        return code, printed.getvalue()

    def fake_render(self, built, reduced, outdir, grey=False, size=512, title=None):
        outdir.mkdir(parents=True, exist_ok=True)
        names = ["sheet.png", "turn.gif"] + ([] if grey else ["Sleep.gif", "portrait.png"])
        for name in names:
            (outdir / name).write_bytes(b"x")
        return preview.Preview(outdir / "sheet.png", outdir / "turn.gif", {}, None if grey else outdir / "portrait.png")

    def test_check_passes_a_good_creature(self):
        code, printed = self.run_cli("check", "test_beast")
        self.assertEqual(code, 0)
        self.assertIn("test_beast", printed)

    def test_check_exits_one_and_prints_the_problem(self):
        self.write(TOO_SMALL)
        code, printed = self.run_cli("check", "test_beast")
        self.assertEqual(code, 1)
        self.assertIn("fits_size", printed)

    def test_check_judges_the_reduced_meshes(self):
        self.assertEqual(self.run_cli("check", "test_beast")[0], 0)
        self.reduce.assert_called_once()

        def unreduced(build):
            made = fake_reduce(build)
            return reduce.Reduced(made.pieces, made.far_sleep, smooth.as_mesh(build.far_stand))

        self.reduce.side_effect = unreduced
        code, printed = self.run_cli("check", "test_beast")
        self.assertEqual(code, 1)
        self.assertIn("triangles_far", printed)

    def test_a_failed_reduction_is_told_in_a_line(self):
        self.reduce.side_effect = blender.BlenderFailed("boom while reducing")
        code, printed = self.run_cli("check", "test_beast")
        self.assertEqual(code, 1)
        self.assertEqual(printed.strip(), "test_beast: boom while reducing")

    def test_a_fiche_that_does_not_load_is_named_by_its_field(self):
        self.write(VALID.replace('sleep = "curl"', 'sleep = "flying"'))
        code, printed = self.run_cli("check", "test_beast")
        self.assertEqual(code, 1)
        self.assertIn("sleep", printed)

    def test_preview_writes_the_next_version_folder(self):
        with mock.patch.object(preview, "render", side_effect=self.fake_render) as render:
            self.assertEqual(self.run_cli("silhouette", "test_beast")[0], 0)
            self.assertEqual(self.run_cli("preview", "test_beast")[0], 0)
        made = sorted(p.name for p in (self.root / "out" / "test_beast").iterdir())
        self.assertEqual(made, ["v01", "v02"])
        self.assertTrue(render.call_args_list[0].kwargs["grey"])
        self.assertFalse(render.call_args_list[1].kwargs["grey"])
        self.assertIn("v02", render.call_args_list[1].kwargs["title"])

    def test_the_pictures_are_of_the_reduced_meshes(self):
        reduced = []
        self.reduce.side_effect = lambda build: reduced.append(fake_reduce(build)) or reduced[-1]
        with mock.patch.object(preview, "render", side_effect=self.fake_render) as render:
            self.assertEqual(self.run_cli("silhouette", "test_beast")[0], 0)
        self.assertEqual(len(reduced), 1)
        self.assertIs(render.call_args.args[1], reduced[0])

    @unittest.skipUnless(blender_available(), "needs Blender")
    def test_export_writes_the_colours_in_the_vertices_and_no_image(self):
        code, printed = self.run_cli("export", "test_beast")
        self.assertEqual(code, 0, printed)
        upload = self.root / "out" / "test_beast" / "upload"
        self.assertEqual([path.name for path in upload.iterdir()], ["test_beast.glb"])
        document, meshes = read_glb(upload / "test_beast.glb")
        pieces = ["Body", "Head", "LegFL", "LegFR", "LegBL", "LegBR"]
        self.assertEqual(sorted(meshes), sorted([*pieces, "FarSleep", "FarStand"]))
        self.assertNotIn("images", document)
        self.assertNotIn("textures", document)
        for name, written in meshes.items():
            self.assertEqual(sorted(written), ["COLOR_0", "NORMAL", "POSITION"], name)
            # Trial P2: Roblox reads the vertex colours as they are stored, with no gamma step,
            # so the file carries the bytes of the palette: the fur is #646464.
            self.assertEqual(np.unique(np.round(written["COLOR_0"][:, :3] * 255.0)).tolist(), [100.0], name)
        # Trial P2: Roblox's importer turns a .glb half a turn about the vertical axis, so every
        # piece is written turned, (x, y, z) as (-x, y, -z). The head is at the front, -z, and
        # the left legs at -x; a mirror or a swapped axis would move only one of the two.
        self.assertGreater(meshes["Head"]["POSITION"][:, 2].min(), 0.5)
        self.assertGreater(meshes["LegFL"]["POSITION"][:, 0].min(), 0.0)
        self.assertLess(meshes["LegFR"]["POSITION"][:, 0].max(), 0.0)
        self.assertAlmostEqual(meshes["Body"]["POSITION"][:, 1].max(), 1.8, delta=0.2)

    def test_nothing_is_painted_or_exported_with_problems(self):
        self.write(TOO_SMALL)
        with mock.patch.object(preview, "render") as render, mock.patch.object(blender, "run") as run:
            for command in ("silhouette", "preview", "export"):
                code, printed = self.run_cli(command, "test_beast")
                self.assertEqual(code, 1, command)
                self.assertIn("fits_size", printed)
        render.assert_not_called()
        run.assert_not_called()
        self.assertFalse((self.root / "out").exists())

    def test_approve_copies_the_last_colour_version_and_its_identity(self):
        with mock.patch.object(preview, "render", side_effect=self.fake_render):
            self.run_cli("preview", "test_beast")
        code, _ = self.run_cli("approve", "test_beast")
        self.assertEqual(code, 0)
        approved = self.root / "approved" / "test_beast"
        self.assertEqual(sorted(p.name for p in approved.iterdir()), ["Sleep.gif", "identity.json", "portrait.png", "sheet.png", "turn.gif"])
        stored = json.loads((approved / "identity.json").read_text(encoding="utf-8"))
        self.assertEqual(stored["version"], 1)
        self.assertEqual(len(stored["identity"]), 64)
        self.assertEqual(stored["style"], checks.STYLE)

    def test_approve_refuses_a_silhouette(self):
        with mock.patch.object(preview, "render", side_effect=self.fake_render):
            self.run_cli("silhouette", "test_beast")
        code, printed = self.run_cli("approve", "test_beast")
        self.assertEqual(code, 1)
        self.assertIn("preview", printed)

    def test_check_all_names_an_approved_creature_that_changed(self):
        with mock.patch.object(preview, "render", side_effect=self.fake_render):
            self.run_cli("preview", "test_beast")
        self.run_cli("approve", "test_beast")
        self.assertEqual(self.run_cli("check", "test_beast", "--all")[0], 0)
        self.write(VALID.replace("radii = [0.7, 0.6, 1.1]", "radii = [0.7, 0.6, 1.05]"))
        code, printed = self.run_cli("check", "test_beast", "--all")
        self.assertEqual(code, 1)
        self.assertIn("test_beast is no longer what was approved", printed)

    def test_check_all_passes_with_an_approved_creature_of_the_voxel_style(self):
        old = self.root / "approved" / "old_beast"
        old.mkdir(parents=True)
        (old / "identity.json").write_text(json.dumps({"identity": "x", "version": 6, "grey": False}), encoding="utf-8")
        code, printed = self.run_cli("check", "test_beast", "--all")
        self.assertEqual(code, 0)
        self.assertNotIn("no longer what was approved", printed)

    def test_luau_writes_the_module_and_the_index(self):
        self.approve_a_preview()
        self.write_assets()
        with mock.patch.object(cli, "format_luau") as formatted:
            code, _ = self.run_cli("luau", "test_beast")
        self.assertEqual(code, 0)
        self.assertIn('Id = "test_beast"', (self.game / "TestBeast.luau").read_text(encoding="utf-8"))
        self.assertIn("require(script.TestBeast)", (self.game / "init.luau").read_text(encoding="utf-8"))
        formatted.assert_called_once()

    def approve_a_preview(self):
        with mock.patch.object(preview, "render", side_effect=self.fake_render):
            self.run_cli("preview", "test_beast")
        self.assertEqual(self.run_cli("approve", "test_beast")[0], 0)

    def write_assets(self):
        approved = self.root / "approved" / "test_beast"
        names = ["Body", "Head", "LegFL", "LegFR", "LegBL", "LegBR", "FarSleep", "FarStand"]
        assets = {"texture": "rbxassetid://7", "meshes": {name: f"rbxassetid://{i + 1}" for i, name in enumerate(names)}}
        (approved / "assets.json").write_text(json.dumps(assets), encoding="utf-8")

    def test_a_creature_over_its_triangles_is_not_exported(self):
        with mock.patch.object(checks, "MAX_TRIS_NEAR", 10), mock.patch.object(blender, "run") as run:
            code, printed = self.run_cli("export", "test_beast")
        self.assertEqual(code, 1)
        self.assertIn("triangles_near", printed)
        run.assert_not_called()

    def test_approve_refuses_a_creature_with_problems(self):
        with mock.patch.object(preview, "render", side_effect=self.fake_render):
            self.run_cli("preview", "test_beast")
        with mock.patch.object(checks, "MAX_TRIS_NEAR", 10):
            code, printed = self.run_cli("approve", "test_beast")
        self.assertEqual(code, 1)
        self.assertIn("triangles_near", printed)
        self.assertFalse((self.root / "approved").exists())

    def test_approve_refuses_a_fiche_that_changed_since_it_was_painted(self):
        with mock.patch.object(preview, "render", side_effect=self.fake_render):
            self.run_cli("preview", "test_beast")
        self.write(VALID.replace("radii = [0.7, 0.6, 1.1]", "radii = [0.7, 0.6, 1.05]"))
        code, printed = self.run_cli("approve", "test_beast")
        self.assertEqual(code, 1)
        self.assertIn("changed since v01 was painted", printed)
        self.assertFalse((self.root / "approved").exists())

    def test_luau_refuses_a_fiche_that_changed_since_it_was_approved(self):
        self.approve_a_preview()
        self.write_assets()
        self.write(VALID.replace("radii = [0.7, 0.6, 1.1]", "radii = [0.7, 0.6, 1.05]"))
        with mock.patch.object(cli, "format_luau"):
            code, printed = self.run_cli("luau", "test_beast")
        self.assertEqual(code, 1)
        self.assertIn("is no longer what was approved", printed)
        self.assertFalse(self.game.exists())

    def test_a_failed_render_is_told_in_a_line_and_leaves_no_version(self):
        with mock.patch.object(blender, "run", side_effect=blender.BlenderFailed("boom in Blender")):
            code, printed = self.run_cli("silhouette", "test_beast")
        self.assertEqual(code, 1)
        self.assertIn("boom in Blender", printed)
        self.assertEqual(list((self.root / "out" / "test_beast").glob("v*")), [])

    def test_a_bone_left_without_bricks_is_told_in_a_line(self):
        self.write(VALID + '\n[[bone]]\nname = "Tail"\nparent = "Body"\npivot = [0.0, 1.2, 1.0]\n')
        code, printed = self.run_cli("check", "test_beast")
        self.assertEqual(code, 1)
        self.assertIn("Tail has no bricks", printed)

    def test_a_creature_id_that_is_a_path_is_refused(self):
        code, printed = self.run_cli("check", "../test_beast")
        self.assertEqual(code, 1)
        self.assertIn("not the id of a creature", printed)

    def test_luau_without_assets_says_what_is_missing(self):
        code, printed = self.run_cli("luau", "test_beast")
        self.assertEqual(code, 1)
        self.assertIn("assets.json", printed)


if __name__ == "__main__":
    unittest.main()
