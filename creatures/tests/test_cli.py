import contextlib
import io
import json
import tempfile
import unittest
from pathlib import Path
from unittest import mock

from gen import blender, cli, preview

from .helpers import VALID

TOO_SMALL = VALID.replace("size = [2.0, 2.0, 3.0]", "size = [1.0, 2.0, 3.0]")


class Cli(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name) / "creatures"
        self.game = Path(tmp.name) / "game"
        (self.root / "fichas").mkdir(parents=True)
        self.write(VALID)

    def write(self, text: str) -> None:
        (self.root / "fichas" / "test_beast.toml").write_text(text, encoding="utf-8")

    def run_cli(self, *argv: str) -> tuple[int, str]:
        printed = io.StringIO()
        with contextlib.redirect_stdout(printed):
            code = cli.main(list(argv), root=self.root, game=self.game)
        return code, printed.getvalue()

    def fake_render(self, built, outdir, grey=False, size=512, title=None):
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

    def test_luau_writes_the_module_and_the_index(self):
        approved = self.root / "approved" / "test_beast"
        approved.mkdir(parents=True)
        names = ["Body", "Head", "LegFL", "LegFR", "LegBL", "LegBR", "FarSleep", "FarStand"]
        assets = {"texture": "rbxassetid://7", "meshes": {name: f"rbxassetid://{i + 1}" for i, name in enumerate(names)}}
        (approved / "assets.json").write_text(json.dumps(assets), encoding="utf-8")
        with mock.patch.object(cli, "format_luau") as formatted:
            code, _ = self.run_cli("luau", "test_beast")
        self.assertEqual(code, 0)
        self.assertIn('Id = "test_beast"', (self.game / "TestBeast.luau").read_text(encoding="utf-8"))
        self.assertIn("require(script.TestBeast)", (self.game / "init.luau").read_text(encoding="utf-8"))
        formatted.assert_called_once()

    def test_luau_without_assets_says_what_is_missing(self):
        code, printed = self.run_cli("luau", "test_beast")
        self.assertEqual(code, 1)
        self.assertIn("assets.json", printed)


if __name__ == "__main__":
    unittest.main()
