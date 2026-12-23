import contextlib
import io
import json
import tempfile
import unittest
from dataclasses import replace
from pathlib import Path
from unittest import mock

import numpy as np

from gen import blender, checks, cli, mesh, preview, reduce
from tests.test_blender import blender_available

from .helpers import ASLEEP, VALID, as_mesh, fake_reduce, glowing, read_glb

PIECES = ["Body", "Head", "LegFL", "LegFR", "LegBL", "LegBR"]
# Every mesh of the creature of ASLEEP that is uploaded: nothing of it glows.
MESHES = [*PIECES, "FarSleep", "FarStand", "SleepBody"]
THINNER = ASLEEP.replace("radii = [0.7, 0.6, 1.1]", "radii = [0.7, 0.6, 1.05]")
TOO_SMALL = ASLEEP.replace("size = [2.0, 2.0, 3.0]", "size = [1.0, 2.0, 3.0]")


class Cli(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name) / "creatures"
        self.game = Path(tmp.name) / "game"
        (self.root / "fichas").mkdir(parents=True)
        self.write(ASLEEP)
        # The commands reduce the meshes in Blender: here they are cut to their budgets instead.
        self.reduce_in_blender = reduce.reduce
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

    def fake_export(self, script, args, timeout=600.0, outputs=()):
        """Stands in for Blender when it exports: keeps the arrays it is handed and writes the file."""
        with np.load(args[0]) as arrays:
            self.handed = {name: arrays[name] for name in arrays.files}
        for path in outputs:
            Path(path).write_bytes(b"glb")
        return "GEN_OK"

    def approve_a_preview(self):
        with mock.patch.object(preview, "render", side_effect=self.fake_render):
            self.run_cli("preview", "test_beast")
        self.assertEqual(self.run_cli("approve", "test_beast")[0], 0)
        self.reduce.reset_mock()

    def write_assets(self, creature: str = "test_beast", identity: str | None = "approved",
                     reduced: str | None = "approved", without: str = "",
                     also: tuple[str, ...] = (), **more):  # fmt: skip
        """The ids of the uploaded meshes of an approved creature, as of the version that is approved.

        `identity` and `reduced` are what it says its ids are of, the creature and its meshes:
        None to leave one unsaid. `without` is a mesh that is left without its id, `also`
        are more meshes that have one, and `more` goes into the file as it is.
        """
        approved = self.root / "approved" / creature
        stored = json.loads((approved / "identity.json").read_text(encoding="utf-8"))
        names = [name for name in (*MESHES, *also) if name != without]
        assets: dict = {"meshes": {name: f"rbxassetid://{i + 1}" for i, name in enumerate(names)}}
        if identity == "approved":
            identity = stored["identity"]
        if identity is not None:
            assets["identity"] = identity
        if reduced == "approved":
            # An approval in the voxel style has no meshes to say.
            reduced = stored.get("meshes")
        if reduced is not None:
            assets["reduced"] = reduced
        assets.update(more)
        (approved / "assets.json").write_text(json.dumps(assets), encoding="utf-8")

    def swap(self, folder: Path, made: reduce.Reduced) -> None:
        """Other meshes in a folder, as if they were the ones painted there: its files say so too."""
        reduce.save(made, folder / reduce.FILE)
        digest = reduce.digest(made)
        for name, key in (("identity.json", "meshes"), ("assets.json", "reduced")):
            if (folder / name).is_file():
                said = json.loads((folder / name).read_text(encoding="utf-8"))
                (folder / name).write_text(json.dumps({**said, key: digest}), encoding="utf-8")

    def preview_and_approve(self):
        with mock.patch.object(preview, "render", side_effect=self.fake_render):
            self.assertEqual(self.run_cli("preview", "test_beast")[0], 0)
        code, printed = self.run_cli("approve", "test_beast")
        self.assertEqual(code, 0, printed)

    def refused_luau(self) -> str:
        """What `luau` prints when it refuses: one line, and nothing written for the game."""
        with mock.patch.object(cli, "format_luau") as formatted:
            code, printed = self.run_cli("luau", "test_beast")
        self.assertEqual(code, 1, printed)
        self.assertOneLine(printed)
        self.assertFalse(self.game.exists())
        formatted.assert_not_called()
        return printed

    def approve_in_the_voxel_style(self, creature: str):
        """An approval of before the low poly: its identity.json does not say its style."""
        old = self.root / "approved" / creature
        old.mkdir(parents=True)
        (old / "identity.json").write_text(json.dumps({"identity": "x", "version": 6, "grey": False}), encoding="utf-8")
        return old

    def assertOneLine(self, printed: str):
        self.assertEqual(len(printed.strip().splitlines()), 1, printed)
        self.assertNotIn("Traceback", printed)

    def test_check_passes_a_good_creature(self):
        code, printed = self.run_cli("check", "test_beast")
        self.assertEqual(code, 0)
        self.assertIn("test_beast", printed)

    def test_check_says_a_creature_has_no_sleeping_body(self):
        self.assertNotIn("no sleeping body", self.run_cli("check", "test_beast")[1])
        self.write(VALID)
        code, printed = self.run_cli("check", "test_beast")
        self.assertEqual(code, 0, printed)
        said = [line for line in printed.splitlines() if "no sleeping body" in line]
        self.assertEqual(len(said), 1, printed)
        self.assertIn("test_beast", said[0])
        # It is no problem of the creature: until it is approved it may go without.
        self.assertIn("test_beast: no problems", printed)

    def test_check_prints_the_notices_and_they_do_not_fail_it(self):
        code, printed = self.run_cli("check", "test_beast")
        self.assertEqual(code, 0, printed)
        self.assertEqual(sum("take the place" in line for line in printed.splitlines()), 1, printed)
        self.assertIn("test_beast: no problems", printed)

    def test_a_body_let_down_under_the_ground_is_told_in_a_line(self):
        self.write(ASLEEP.replace("ty = -0.65", "ty = -10.0"))
        code, printed = self.run_cli("check", "test_beast")
        self.assertEqual(code, 1)
        self.assertOneLine(printed)
        self.assertIn("test_beast: [asleep] leaves nothing of it over the ground", printed)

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
            return replace(made, far_stand=as_mesh(build.far_stand))

        self.reduce.side_effect = unreduced
        code, printed = self.run_cli("check", "test_beast")
        self.assertEqual(code, 1)
        self.assertIn("triangles_far", printed)

    def test_a_failed_reduction_is_told_in_a_line(self):
        self.reduce.side_effect = blender.BlenderFailed("boom while reducing")
        code, printed = self.run_cli("check", "test_beast")
        self.assertEqual(code, 1)
        self.assertEqual(printed.strip(), "test_beast: boom while reducing")

    def test_check_without_blender_says_so_in_a_line(self):
        self.reduce.side_effect = self.reduce_in_blender
        missing = blender.BlenderNotFound("Blender not found: set BLENDER_EXE to its blender.exe")
        with mock.patch.object(blender, "find_blender", side_effect=missing):
            code, printed = self.run_cli("check", "test_beast")
        self.assertEqual(code, 1)
        self.assertOneLine(printed)
        self.assertIn("Blender", printed)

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

    def test_a_painted_version_keeps_its_reduced_meshes(self):
        reduced = []
        self.reduce.side_effect = lambda build: reduced.append(fake_reduce(build)) or reduced[-1]
        with mock.patch.object(preview, "render", side_effect=self.fake_render):
            self.assertEqual(self.run_cli("silhouette", "test_beast")[0], 0)
            self.assertEqual(self.run_cli("preview", "test_beast")[0], 0)
        for version, made in zip(("v01", "v02"), reduced, strict=True):
            folder = self.root / "out" / "test_beast" / version
            self.assertTrue((folder / reduce.FILE).is_file(), version)
            kept = reduce.load(folder / reduce.FILE)
            self.assertEqual(list(kept.pieces), PIECES)
            for name in PIECES:
                self.assertTrue(np.array_equal(kept.pieces[name].positions, made.pieces[name].positions), name)
            self.assertTrue(np.array_equal(kept.far_sleep.positions, made.far_sleep.positions))
            self.assertTrue(np.array_equal(kept.far_stand.triangles, made.far_stand.triangles))
            self.assertTrue(np.array_equal(kept.sleep_body.positions, made.sleep_body.positions))
            stored = json.loads((folder / "identity.json").read_text(encoding="utf-8"))
            self.assertEqual(stored["style"], checks.STYLE)
            # And which meshes they are, whatever the bytes of the file they are kept in.
            self.assertEqual(stored["meshes"], reduce.digest(made), version)
            self.assertRegex(stored["meshes"], r"^[0-9a-f]{64}$")

    def test_export_uses_the_approved_meshes(self):
        self.approve_a_preview()
        # The approved head, cut to two triangles: told apart from one reduced again.
        approved = self.root / "approved" / "test_beast"
        kept = reduce.load(approved / reduce.FILE)
        head = kept.pieces["Head"]
        short = mesh.Mesh(head.positions[:6], head.normals[:6], head.colors[:6], head.triangles[:2])
        kept = replace(kept, pieces={**kept.pieces, "Head": short})
        self.swap(approved, kept)
        with mock.patch.object(blender, "run", side_effect=self.fake_export) as run:
            code, printed = self.run_cli("export", "test_beast")
        self.assertEqual(code, 0, printed)
        self.reduce.assert_not_called()
        run.assert_called_once()
        self.assertEqual(run.call_args.args[0].name, "bpy_export.py")
        self.assertEqual(self.handed["names"].tolist(), MESHES)
        # Only what the script reads: where every corner is, its colour and its triangle.
        fields = ("positions", "colors", "triangles")
        self.assertEqual(sorted(self.handed), sorted(["names", *[f"{name}/{field}" for name in MESHES for field in fields]]))
        self.assertEqual(len(self.handed["Head/triangles"]), 2)
        # A piece goes where it stands: from its pivot, [0.0, 1.3, -1.0] for the head.
        at = short.positions + np.array([0.0, 1.3, -1.0], dtype=np.float32)
        self.assertTrue(np.allclose(self.handed["Head/positions"], at))
        self.assertTrue(np.array_equal(self.handed["LegFL/colors"], kept.pieces["LegFL"].colors))
        # The far meshes, either side of it: twice its width away.
        self.assertTrue(np.allclose(self.handed["FarSleep/positions"], kept.far_sleep.positions + np.float32([4, 0, 0])))
        self.assertTrue(np.allclose(self.handed["FarStand/positions"], kept.far_stand.positions - np.float32([4, 0, 0])))
        # The sleeping body, behind it: twice its length away.
        self.assertTrue(np.allclose(self.handed["SleepBody/positions"], kept.sleep_body.positions + np.float32([0, 0, 6])))
        self.assertIn("test_beast.glb", printed)

    def test_export_refuses_without_approved_meshes(self):
        with mock.patch.object(blender, "run") as run:
            code, printed = self.run_cli("export", "test_beast")
            self.assertEqual(code, 1)
            self.assertOneLine(printed)
            self.assertIn("reduced.npz", printed)
            # Approved, but its meshes were not kept.
            self.approve_a_preview()
            (self.root / "approved" / "test_beast" / reduce.FILE).unlink()
            code, printed = self.run_cli("export", "test_beast")
            self.assertEqual(code, 1)
            self.assertOneLine(printed)
            self.assertIn("reduced.npz", printed)
        run.assert_not_called()
        self.reduce.assert_not_called()

    def test_export_refuses_meshes_of_another_fiche(self):
        self.approve_a_preview()
        self.write(THINNER)
        with mock.patch.object(blender, "run") as run:
            code, printed = self.run_cli("export", "test_beast")
        self.assertEqual(code, 1)
        self.assertOneLine(printed)
        self.assertIn("is no longer what was approved", printed)
        run.assert_not_called()
        self.reduce.assert_not_called()

    def test_meshes_that_are_not_of_the_pieces_of_the_fiche_are_refused_in_a_line(self):
        self.approve_a_preview()
        approved = self.root / "approved" / "test_beast"
        kept = reduce.load(approved / reduce.FILE)
        pieces = {("Tail" if name == "Head" else name): built for name, built in kept.pieces.items()}
        self.swap(approved, replace(kept, pieces=pieces))
        with mock.patch.object(blender, "run") as run:
            code, printed = self.run_cli("export", "test_beast")
        self.assertEqual(code, 1)
        self.assertOneLine(printed)
        self.assertIn("Head", printed)
        self.assertIn("Tail", printed)
        run.assert_not_called()

    def test_export_without_blender_says_so_in_a_line(self):
        self.approve_a_preview()
        missing = blender.BlenderNotFound("Blender not found: set BLENDER_EXE to its blender.exe")
        with mock.patch.object(blender, "find_blender", side_effect=missing):
            code, printed = self.run_cli("export", "test_beast")
        self.assertEqual(code, 1)
        self.assertOneLine(printed)
        self.assertIn("Blender", printed)
        self.assertFalse((self.root / "out" / "test_beast" / "upload" / "test_beast.glb").exists())

    @unittest.skipUnless(blender_available(), "needs Blender")
    def test_export_writes_the_colours_in_the_vertices_and_no_image(self):
        self.approve_a_preview()
        code, printed = self.run_cli("export", "test_beast")
        self.assertEqual(code, 0, printed)
        upload = self.root / "out" / "test_beast" / "upload"
        self.assertEqual([path.name for path in upload.iterdir()], ["test_beast.glb"])
        document, meshes, triangles = read_glb(upload / "test_beast.glb")
        self.assertEqual(sorted(meshes), sorted(MESHES))
        self.assertNotIn("images", document)
        self.assertNotIn("textures", document)
        approved = reduce.load(self.root / "approved" / "test_beast" / reduce.FILE)
        counts = {**{name: len(built.triangles) for name, built in approved.pieces.items()},
                  "FarSleep": len(approved.far_sleep.triangles), "FarStand": len(approved.far_stand.triangles),
                  "SleepBody": len(approved.sleep_body.triangles)}  # fmt: skip
        for name, written in meshes.items():
            self.assertEqual(sorted(written), ["COLOR_0", "NORMAL", "POSITION"], name)
            # The faces arrive flat (trial P4): every triangle of the approved mesh is in the
            # file with three vertices of its own, and each carries the normal of its face.
            corners = triangles[name]
            self.assertEqual(len(corners), counts[name], name)
            self.assertEqual(len(written["POSITION"]), 3 * counts[name], name)
            self.assertEqual(len(np.unique(corners)), 3 * counts[name], name)
            a, b, c = (written["POSITION"][corners[:, i]] for i in range(3))
            facing = np.cross(b - a, c - a)
            length = np.linalg.norm(facing, axis=1)
            solid = length > 1e-9
            for i in range(3):
                along = np.einsum("ij,ij->i", written["NORMAL"][corners[:, i]], facing)[solid] / length[solid]
                self.assertGreater(float(along.min()), 0.999, name)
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

    @unittest.skipUnless(blender_available(), "needs Blender")
    def test_the_glb_carries_the_sleeping_body_and_its_glow(self):
        self.write(glowing(text=ASLEEP))
        self.approve_a_preview()
        code, printed = self.run_cli("export", "test_beast")
        self.assertEqual(code, 0, printed)
        _, meshes, triangles = read_glb(self.root / "out" / "test_beast" / "upload" / "test_beast.glb")
        self.assertEqual(sorted(meshes), sorted([*MESHES, "Spark", "SleepGlow"]))
        approved = reduce.load(self.root / "approved" / "test_beast" / reduce.FILE)
        behind = np.array([0.0, 0.0, 6.0])  # twice its length
        for name, kept in (("SleepBody", approved.sleep_body), ("SleepGlow", approved.sleep_glow)):
            corners, written = triangles[name], meshes[name]["POSITION"]
            self.assertEqual(len(corners), len(kept.triangles), name)
            self.assertEqual(len(np.unique(corners)), 3 * len(kept.triangles), name)
            # Both moved alike, so the glow is where it was on the body. The file is half a turn
            # about the vertical axis: (x, y, z) is there as (-x, y, -z).
            at = (kept.positions + behind) * [-1.0, 1.0, -1.0]
            self.assertTrue(np.allclose(written.min(axis=0), at.min(axis=0), atol=1e-4), name)
            self.assertTrue(np.allclose(written.max(axis=0), at.max(axis=0), atol=1e-4), name)
            # And clear of everything that stands, and of the two far meshes.
            for other in [*PIECES, "Spark", "FarSleep", "FarStand"]:
                self.assertLess(written[:, 2].max(), meshes[other]["POSITION"][:, 2].min(), f"{name}, {other}")

    def test_nothing_is_painted_with_problems(self):
        self.write(TOO_SMALL)
        with mock.patch.object(preview, "render") as render, mock.patch.object(blender, "run") as run:
            for command in ("silhouette", "preview"):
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
        kept = ["Sleep.gif", "identity.json", "portrait.png", "reduced.npz", "sheet.png", "turn.gif"]
        self.assertEqual(sorted(p.name for p in approved.iterdir()), kept)
        stored = json.loads((approved / "identity.json").read_text(encoding="utf-8"))
        self.assertEqual(stored["version"], 1)
        self.assertEqual(len(stored["identity"]), 64)
        self.assertEqual(stored["style"], checks.STYLE)

    def test_approve_keeps_the_reduced_meshes(self):
        with mock.patch.object(preview, "render", side_effect=self.fake_render):
            self.run_cli("preview", "test_beast")
        painted = self.root / "out" / "test_beast" / "v01" / reduce.FILE
        self.assertTrue(painted.is_file())
        self.assertEqual(self.run_cli("approve", "test_beast")[0], 0)
        approved = self.root / "approved" / "test_beast" / reduce.FILE
        self.assertTrue(approved.is_file())
        # The meshes that were painted, byte by byte: not ones reduced again.
        self.assertEqual(approved.read_bytes(), painted.read_bytes())
        self.assertEqual(list(reduce.load(approved).pieces), PIECES)

    def test_approve_refuses_a_version_without_its_meshes(self):
        with mock.patch.object(preview, "render", side_effect=self.fake_render):
            self.run_cli("preview", "test_beast")
        (self.root / "out" / "test_beast" / "v01" / reduce.FILE).unlink()
        code, printed = self.run_cli("approve", "test_beast")
        self.assertEqual(code, 1)
        self.assertOneLine(printed)
        self.assertIn("reduced.npz", printed)
        self.assertFalse((self.root / "approved").exists())

    def test_approve_refuses_a_creature_without_a_sleeping_body(self):
        # An approval of before, which stays as it is.
        self.approve_a_preview()
        approved = self.root / "approved" / "test_beast"
        before = {path.name: path.read_bytes() for path in approved.iterdir()}
        self.write(VALID)
        with mock.patch.object(preview, "render", side_effect=self.fake_render):
            self.assertEqual(self.run_cli("preview", "test_beast")[0], 0)
        code, printed = self.run_cli("approve", "test_beast")
        self.assertEqual(code, 1)
        self.assertEqual(
            printed.strip(), "test_beast has no sleeping body: write its `[asleep]` and paint it again"
        )
        self.assertEqual({path.name: path.read_bytes() for path in approved.iterdir()}, before)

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
        self.write(THINNER)
        code, printed = self.run_cli("check", "test_beast", "--all")
        self.assertEqual(code, 1)
        self.assertIn("test_beast is no longer what was approved", printed)

    def test_check_all_names_the_pending_ones_and_passes(self):
        self.approve_in_the_voxel_style("old_beast")
        code, printed = self.run_cli("check", "test_beast", "--all")
        self.assertEqual(code, 0)
        self.assertIn("old_beast is pending its low poly version", printed)
        self.assertNotIn("no longer what was approved", printed)
        self.assertIn("test_beast: no problems", printed)
        # Without --all nobody else is looked at.
        self.assertNotIn("old_beast", self.run_cli("check", "test_beast")[1])

    def test_luau_writes_the_module_and_the_index(self):
        self.approve_a_preview()
        self.write_assets()
        with mock.patch.object(cli, "format_luau") as formatted:
            code, _ = self.run_cli("luau", "test_beast")
        self.assertEqual(code, 0)
        self.assertIn('Id = "test_beast"', (self.game / "TestBeast.luau").read_text(encoding="utf-8"))
        self.assertIn("require(script.TestBeast)", (self.game / "init.luau").read_text(encoding="utf-8"))
        formatted.assert_called_once()

    def test_luau_uses_the_approved_meshes(self):
        self.approve_a_preview()
        self.write_assets()
        # The approved head, as one triangle with a box nothing else would have.
        approved = self.root / "approved" / "test_beast"
        kept = reduce.load(approved / reduce.FILE)
        head = kept.pieces["Head"]
        corners = np.float32([[0, 0, 0], [1, 0, 0], [0, 2, 4]])
        one = mesh.Mesh(corners, head.normals[:3], head.colors[:3], head.triangles[:1])
        self.swap(approved, replace(kept, pieces={**kept.pieces, "Head": one}))
        with mock.patch.object(cli, "format_luau"):
            code, printed = self.run_cli("luau", "test_beast")
        self.assertEqual(code, 0, printed)
        self.reduce.assert_not_called()
        text = (self.game / "TestBeast.luau").read_text(encoding="utf-8")
        self.assertRegex(text, r'Name = "Head", .*Offset = Vector3\.new\(0\.5, 1, 2\), Size = Vector3\.new\(1, 2, 4\)')
        self.assertIn('TextureId = ""', text)

    def test_luau_refuses_without_approved_meshes(self):
        self.approve_a_preview()
        self.write_assets()
        (self.root / "approved" / "test_beast" / reduce.FILE).unlink()
        with mock.patch.object(cli, "format_luau"):
            code, printed = self.run_cli("luau", "test_beast")
        self.assertEqual(code, 1)
        self.assertOneLine(printed)
        self.assertIn("reduced.npz", printed)
        self.assertFalse(self.game.exists())
        self.reduce.assert_not_called()

    def test_luau_refuses_assets_of_another_version_of_the_creature(self):
        self.approve_a_preview()
        # The ids of the meshes of an earlier approval, which `approve` keeps.
        self.write_assets(identity="0" * 64)
        printed = self.refused_luau()
        self.assertIn("assets.json", printed)
        self.assertIn("another version of test_beast", printed)
        self.assertIn("upload the approved meshes", printed)
        self.reduce.assert_not_called()
        # With the ids of the approved one, it writes.
        self.write_assets()
        with mock.patch.object(cli, "format_luau"):
            self.assertEqual(self.run_cli("luau", "test_beast")[0], 0)

    def test_luau_refuses_assets_that_do_not_say_their_version(self):
        self.approve_a_preview()
        self.write_assets(identity=None)
        printed = self.refused_luau()
        self.assertIn("assets.json", printed)
        self.assertIn('"identity"', printed)
        self.assertIn("another version of test_beast", printed)
        self.assertIn("upload the approved meshes", printed)

    def test_luau_names_a_mesh_without_its_id(self):
        self.approve_a_preview()
        self.write_assets(without="Head")
        printed = self.refused_luau()
        self.assertIn("assets.json", printed)
        self.assertIn("Head", printed)
        self.assertNotIn("Body", printed)
        # A far mesh is one of them, and a file without any is told the same way.
        self.write_assets(without="FarStand")
        self.assertIn("FarStand", self.refused_luau())
        assets = self.root / "approved" / "test_beast" / "assets.json"
        kept = json.loads(assets.read_text(encoding="utf-8"))
        said = {key: kept[key] for key in ("identity", "reduced")}
        assets.write_text(json.dumps(said), encoding="utf-8")
        self.assertIn("Body, Head", self.refused_luau())

    def test_luau_refuses_assets_without_the_sleeping_body(self):
        self.approve_a_preview()
        self.write_assets(without="SleepBody")
        printed = self.refused_luau()
        self.assertIn("assets.json", printed)
        self.assertIn("no mesh id for SleepBody:", printed)

    def test_luau_refuses_assets_without_the_sleeping_glow(self):
        self.write(glowing(text=ASLEEP))
        self.approve_a_preview()
        self.write_assets(also=("Spark",))
        printed = self.refused_luau()
        self.assertIn("assets.json", printed)
        self.assertIn("no mesh id for SleepGlow:", printed)
        self.write_assets(also=("Spark", "SleepGlow"))
        with mock.patch.object(cli, "format_luau"):
            code, printed = self.run_cli("luau", "test_beast")
        self.assertEqual(code, 0, printed)
        self.assertRegex((self.game / "TestBeast.luau").read_text(encoding="utf-8"), r'GlowMeshId = "rbxassetid://\d+"')

    def test_luau_asks_no_sleeping_glow_of_a_creature_that_does_not_glow(self):
        self.approve_a_preview()
        self.write_assets()
        with mock.patch.object(cli, "format_luau"):
            code, printed = self.run_cli("luau", "test_beast")
        self.assertEqual(code, 0, printed)
        self.assertIn('GlowMeshId = ""', (self.game / "TestBeast.luau").read_text(encoding="utf-8"))

    def test_luau_says_that_the_assets_are_not_json(self):
        self.approve_a_preview()
        assets = self.root / "approved" / "test_beast" / "assets.json"
        for written in ('{"meshes": {"Body": "rbxassetid://1",}', "", '["rbxassetid://1"]'):
            assets.write_text(written, encoding="utf-8")
            printed = self.refused_luau()
            self.assertIn("assets.json", printed)
            self.assertIn("JSON", printed)

    def test_luau_refuses_a_creature_of_the_voxel_style(self):
        self.approve_in_the_voxel_style("test_beast")
        self.write_assets()
        # Whether its fiche builds low poly by now, or is one that no longer loads: it is said
        # of the approval, before the fiche is read.
        for fiche in (VALID, "this is not a fiche"):
            self.write(fiche)
            with mock.patch.object(cli, "format_luau"):
                code, printed = self.run_cli("luau", "test_beast")
            self.assertEqual(code, 1)
            self.assertOneLine(printed)
            self.assertIn("test_beast is approved in the voxel style", printed)
        self.assertFalse(self.game.exists())
        self.reduce.assert_not_called()

    def test_the_index_lists_a_creature_of_the_voxel_style_and_its_module_stays(self):
        self.approve_in_the_voxel_style("old_beast")
        # Its assets are of before they said their version.
        self.write_assets("old_beast", identity=None)
        self.game.mkdir()
        (self.game / "OldBeast.luau").write_text("-- as it was uploaded\n", encoding="utf-8")
        self.approve_a_preview()
        self.write_assets()
        with mock.patch.object(cli, "format_luau"):
            self.assertEqual(self.run_cli("luau", "test_beast")[0], 0)
        index = (self.game / "init.luau").read_text(encoding="utf-8")
        self.assertIn("\told_beast = require(script.OldBeast),\n\ttest_beast = require(script.TestBeast),", index)
        self.assertEqual((self.game / "OldBeast.luau").read_text(encoding="utf-8"), "-- as it was uploaded\n")

    def test_a_creature_over_its_triangles_is_not_exported(self):
        self.approve_a_preview()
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
        self.write(THINNER)
        code, printed = self.run_cli("approve", "test_beast")
        self.assertEqual(code, 1)
        self.assertIn("changed since v01 was painted", printed)
        self.assertFalse((self.root / "approved").exists())

    def test_luau_refuses_a_fiche_that_changed_since_it_was_approved(self):
        self.approve_a_preview()
        self.write_assets()
        self.write(THINNER)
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
        self.assertOneLine(printed)
        self.assertIn("Tail has no cells", printed)
        self.assertNotIn("brick", printed)

    def test_luau_refuses_the_ids_of_the_meshes_of_an_earlier_approval(self):
        self.approve_a_preview()
        self.write_assets()
        with mock.patch.object(cli, "format_luau"):
            self.assertEqual(self.run_cli("luau", "test_beast")[0], 0)
        uploaded = (self.game / "TestBeast.luau").read_text(encoding="utf-8")
        approved = self.root / "approved" / "test_beast"
        before = json.loads((approved / "identity.json").read_text(encoding="utf-8"))
        earlier = (approved / "assets.json").read_bytes()

        # The same fiche, reduced another way: another Blender, another least share of a piece.
        def another(build):
            made = fake_reduce(build)
            head = made.pieces["Head"]
            fewer = mesh.Mesh(head.positions[:-30], head.normals[:-30], head.colors[:-30], head.triangles[:-10])
            return replace(made, pieces={**made.pieces, "Head": fewer})

        self.reduce.side_effect = another
        self.preview_and_approve()
        after = json.loads((approved / "identity.json").read_text(encoding="utf-8"))
        self.assertEqual(after["identity"], before["identity"])
        self.assertNotEqual(after["meshes"], before["meshes"])
        self.assertEqual((approved / "assets.json").read_bytes(), earlier)
        with mock.patch.object(cli, "format_luau") as formatted:
            code, printed = self.run_cli("luau", "test_beast")
        self.assertEqual(code, 1, printed)
        self.assertOneLine(printed)
        self.assertIn("assets.json", printed)
        self.assertIn("other meshes of test_beast", printed)
        self.assertIn("upload the approved meshes", printed)
        self.assertIn('"reduced"', printed)
        formatted.assert_not_called()
        # The module of the meshes that are in Roblox stays as it was written.
        self.assertEqual((self.game / "TestBeast.luau").read_text(encoding="utf-8"), uploaded)
        # With the ids of the new ones, and what identity.json says of them, it writes.
        self.write_assets()
        with mock.patch.object(cli, "format_luau"):
            self.assertEqual(self.run_cli("luau", "test_beast")[0], 0)
        self.assertNotEqual((self.game / "TestBeast.luau").read_text(encoding="utf-8"), uploaded)

    def test_luau_refuses_assets_that_do_not_say_their_meshes(self):
        self.approve_a_preview()
        self.write_assets(reduced=None)
        printed = self.refused_luau()
        self.assertIn("assets.json", printed)
        self.assertIn('"reduced"', printed)
        self.assertIn("other meshes of test_beast", printed)
        self.assertIn("upload the approved meshes", printed)

    def test_luau_refuses_a_texture(self):
        self.approve_a_preview()
        # What the assets.json of a creature of the voxel style has, left there when it is redone.
        self.write_assets(texture="rbxassetid://7")
        printed = self.refused_luau()
        self.assertIn("assets.json", printed)
        self.assertIn('"texture"', printed)
        self.assertIn("a low poly creature has no texture", printed)
        self.assertIn("remove", printed)
        # Whatever it says: the key is not one of a low poly creature.
        self.write_assets(texture="")
        self.assertIn('"texture"', self.refused_luau())

    def test_luau_refuses_a_mesh_id_that_is_not_one_of_roblox(self):
        self.approve_a_preview()
        for wrong in (123456, "", "   ", None, ["rbxassetid://1"], "123456", "rbxassetid://", "rbxassetid://12a",
                      "rbxassetid://12\n", "rbxassetid://0", "http://www.roblox.com/asset/?id=12"):  # fmt: skip
            self.write_assets()
            assets = self.root / "approved" / "test_beast" / "assets.json"
            said = json.loads(assets.read_text(encoding="utf-8"))
            said["meshes"]["Head"] = wrong
            said["meshes"]["FarSleep"] = wrong
            assets.write_text(json.dumps(said), encoding="utf-8")
            printed = self.refused_luau()
            self.assertIn("assets.json", printed)
            self.assertIn('not "rbxassetid://<number>" for Head, FarSleep', printed)
            self.assertNotIn("Body", printed)

    def test_luau_refuses_the_same_mesh_id_twice(self):
        self.approve_a_preview()
        self.write_assets()
        assets = self.root / "approved" / "test_beast" / "assets.json"
        said = json.loads(assets.read_text(encoding="utf-8"))
        said["meshes"]["Head"] = said["meshes"]["Body"]
        assets.write_text(json.dumps(said), encoding="utf-8")
        printed = self.refused_luau()
        self.assertIn(said["meshes"]["Body"], printed)
        self.assertIn("test_beast Body, test_beast Head", printed)

    def test_approve_keeps_the_earlier_assets_and_nothing_else_of_the_earlier_approval(self):
        self.approve_a_preview()
        self.write_assets()
        approved = self.root / "approved" / "test_beast"
        earlier = (approved / "assets.json").read_bytes()
        # What an older approval left there and no version has by now.
        (approved / "Idle.gif").write_bytes(b"old")
        (approved / "texture.png").write_bytes(b"old")
        for name in ("sheet.png", "portrait.png", "turn.gif", "Sleep.gif"):
            (approved / name).write_bytes(b"old")
        self.preview_and_approve()
        kept = ["Sleep.gif", "assets.json", "identity.json", "portrait.png", "reduced.npz", "sheet.png", "turn.gif"]
        self.assertEqual(sorted(path.name for path in approved.iterdir()), kept)
        self.assertEqual((approved / "assets.json").read_bytes(), earlier)
        last = self.root / "out" / "test_beast" / "v02"
        for name in kept:
            if name != "assets.json":
                self.assertEqual((approved / name).read_bytes(), (last / name).read_bytes(), name)
        self.assertEqual(json.loads((approved / "identity.json").read_text(encoding="utf-8"))["version"], 2)

    def test_approve_refuses_meshes_that_are_not_the_ones_painted(self):
        with mock.patch.object(preview, "render", side_effect=self.fake_render):
            self.run_cli("preview", "test_beast")
        painted = self.root / "out" / "test_beast" / "v01"
        kept = reduce.load(painted / reduce.FILE)
        # Swapped by hand for others that fit the fiche as well.
        reduce.save(replace(kept, far_sleep=kept.far_stand), painted / reduce.FILE)
        code, printed = self.run_cli("approve", "test_beast")
        self.assertEqual(code, 1)
        self.assertOneLine(printed)
        self.assertIn("reduced.npz", printed)
        self.assertIn("v01", printed)
        self.assertIn("run `preview` again", printed)
        self.assertFalse((self.root / "approved").exists())

    def test_approve_refuses_a_version_that_does_not_say_its_meshes(self):
        with mock.patch.object(preview, "render", side_effect=self.fake_render):
            self.run_cli("preview", "test_beast")
        # As a version painted before the meshes were told apart.
        stored = self.root / "out" / "test_beast" / "v01" / "identity.json"
        said = json.loads(stored.read_text(encoding="utf-8"))
        del said["meshes"]
        stored.write_text(json.dumps(said), encoding="utf-8")
        code, printed = self.run_cli("approve", "test_beast")
        self.assertEqual(code, 1)
        self.assertOneLine(printed)
        self.assertIn("run `preview` again", printed)
        self.assertFalse((self.root / "approved").exists())

    def test_export_and_luau_refuse_meshes_that_are_not_the_approved_ones(self):
        self.approve_a_preview()
        self.write_assets()
        approved = self.root / "approved" / "test_beast"
        kept = reduce.load(approved / reduce.FILE)
        reduce.save(replace(kept, far_sleep=kept.far_stand), approved / reduce.FILE)
        with mock.patch.object(blender, "run") as run:
            code, printed = self.run_cli("export", "test_beast")
        self.assertEqual(code, 1)
        self.assertOneLine(printed)
        self.assertIn("reduced.npz", printed)
        self.assertIn("is not the one that was approved", printed)
        run.assert_not_called()
        self.assertIn("is not the one that was approved", self.refused_luau())
        self.reduce.assert_not_called()

    def test_meshes_that_do_not_load_are_refused_in_a_line(self):
        self.approve_a_preview()
        self.write_assets()
        approved = self.root / "approved" / "test_beast" / reduce.FILE
        whole = approved.read_bytes()
        # Empty, cut short, with its end scribbled over, and not a .zip at all.
        for written in (b"", whole[: len(whole) // 2], whole[:-200] + bytes(200), b"meshes"):
            approved.write_bytes(written)
            with mock.patch.object(blender, "run") as run:
                code, printed = self.run_cli("export", "test_beast")
            self.assertEqual(code, 1)
            self.assertOneLine(printed)
            self.assertIn("reduced.npz does not load", printed)
            run.assert_not_called()
            self.assertIn("reduced.npz does not load", self.refused_luau())
            # And the same of a painted version, when it is to be approved.
            painted = self.root / "out" / "test_beast" / "v01" / reduce.FILE
            painted.write_bytes(written)
            code, printed = self.run_cli("approve", "test_beast")
            self.assertEqual(code, 1)
            self.assertOneLine(printed)
            self.assertIn("reduced.npz does not load", printed)
        # The approval before is still there, as it was left.
        self.assertEqual(approved.read_bytes(), b"meshes")

    def test_a_version_that_cannot_be_kept_is_told_in_a_line_and_leaves_no_version(self):
        self.preview_and_approve()
        approved = self.root / "approved" / "test_beast"
        before = {path.name: path.read_bytes() for path in approved.iterdir()}

        def render_and_block_the_identity(built, reduced, outdir, **more):
            made = self.fake_render(built, reduced, outdir, **more)
            # Something in the way of identity.json: it cannot be written.
            (outdir / "identity.json").mkdir()
            return made

        with mock.patch.object(preview, "render", side_effect=self.fake_render):
            with mock.patch.object(reduce, "save", side_effect=OSError(28, "No space left on device")):
                saving = self.run_cli("preview", "test_beast")
        with mock.patch.object(preview, "render", side_effect=render_and_block_the_identity):
            writing = self.run_cli("preview", "test_beast")
        for code, printed in (saving, writing):
            self.assertEqual(code, 1, printed)
            self.assertOneLine(printed)
            self.assertIn("test_beast", printed)
            self.assertIn("v02", printed)
            self.assertNotIn("wrote", printed)
        self.assertIn("No space left on device", saving[1])
        # No folder of a version half kept: the last one is still the one that was approved.
        self.assertEqual(sorted(path.name for path in (self.root / "out" / "test_beast").iterdir()), ["v01"])
        code, printed = self.run_cli("approve", "test_beast")
        self.assertEqual(code, 0, printed)
        self.assertIn("v01", printed)
        self.assertEqual({path.name: path.read_bytes() for path in approved.iterdir()}, before)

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
