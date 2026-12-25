import json
import re
import tempfile
import unittest
from dataclasses import replace
from pathlib import Path
from unittest import mock

import numpy as np
from PIL import Image

from gen import asleep, blender, clips, mesh, pipeline, preview, reduce, sheet
from tests.test_blender import blender_available

from .helpers import ASLEEP, VALID, as_mesh, fake_reduce, glowing, quadruped


def triangles(count: int) -> mesh.Mesh:
    """A mesh of `count` triangles, each with three corners of its own, to be counted."""
    corners = np.random.default_rng(count).random((3 * count, 3)).astype(np.float32)
    return mesh.Mesh(
        positions=corners,
        normals=np.zeros_like(corners),
        colors=np.full((3 * count, 3), 100, dtype=np.uint8),
        triangles=np.arange(3 * count, dtype=np.uint32).reshape(-1, 3),
    )


def unreduced(built: pipeline.Build) -> reduce.Reduced:
    """The whole shells of a build with flat faces: closed meshes to paint, without a reduction."""
    return reduce.Reduced(
        pieces={piece.name: as_mesh(piece.shell) for piece in built.pieces},
        far_sleep=as_mesh(built.far_sleep),
        far_stand=as_mesh(built.far_stand),
    )


class Painter:
    """Stands in for Blender: keeps what a preview hands it and writes an empty frame per shot."""

    def __init__(self):
        self.job: dict = {}
        self.arrays: dict[str, np.ndarray] = {}
        self.handed: list[str] = []

    def __call__(self, script, args, timeout=600.0, outputs=()):
        job_file = Path(args[0])
        self.job = json.loads(job_file.read_text(encoding="utf-8"))
        self.handed = sorted(path.name for path in job_file.parent.iterdir())
        with np.load(self.job["npz"]) as arrays:
            self.arrays = {name: arrays[name] for name in arrays.files}
        for shot in self.job["shots"]:
            Image.new("RGBA", (shot["size"], shot["size"])).save(shot["out"])
        return blender.OK_LINE


def handed_to_blender(built: pipeline.Build, made: reduce.Reduced) -> Painter:
    painter = Painter()
    with tempfile.TemporaryDirectory() as tmp, mock.patch.object(blender, "run", side_effect=painter):
        preview.render(built, made, Path(tmp), grey=True, size=16)
    return painter


class Shots(unittest.TestCase):
    def test_the_job_has_a_shot_for_every_view_and_turn_step(self):
        built = pipeline.build(quadruped())
        with tempfile.TemporaryDirectory() as tmp:
            job = preview.job(built, fake_reduce(built), Path(tmp), grey=True, size=96)
        names = [Path(shot["out"]).stem for shot in job["shots"]]
        self.assertEqual(names[:6], ["view_front", "view_three_quarter", "view_left", "view_back", "view_right", "view_top"])
        self.assertEqual(sum(1 for name in names if name.startswith("turn_")), preview.TURN_STEPS)
        self.assertFalse(any(name.startswith("clip_") for name in names))

    def test_a_colour_job_also_has_every_key_of_every_clip_and_a_portrait(self):
        built = pipeline.build(quadruped())
        with tempfile.TemporaryDirectory() as tmp:
            job = preview.job(built, fake_reduce(built), Path(tmp), grey=False, size=96)
        names = [Path(shot["out"]).stem for shot in job["shots"]]
        for name, clip in built.clips.items():
            keys = round(clip.seconds * 15) + (0 if clip.loop else 1)
            self.assertEqual(sum(1 for n in names if n.startswith(f"clip_{name}_")), keys, name)
        self.assertIn("portrait", names)

    def test_a_colour_job_has_the_three_sizes(self):
        built = pipeline.build(quadruped())
        made = fake_reduce(built)
        shot = shots_of(built, made)["sizes"]
        # The normal one stands where every view has it; the other two are copies of it.
        self.assertEqual(shot["hidden"], [])
        self.assertTrue(shot["figure"])
        small, large = (np.asarray(rows).reshape(4, 4) for rows in shot["copies"])
        standing = np.concatenate(
            [piece.positions @ matrix(shot, name)[:3, :3].T + matrix(shot, name)[:3, 3] for name, piece in made.pieces.items()]
        )
        yaw = np.radians(shot["yaw"])
        right = np.array([-np.cos(yaw), 0.0, -np.sin(yaw)])
        figure = np.array([[x, y, z] for x in (-1.95, 1.95) for y in (0.0, 5.0) for z in (-0.6, 0.6)]) + shot["figure_at"]
        row, ends = [figure], []
        for scale, placed in ((0.8, small), (1.0, np.eye(4)), (1.25, large)):
            np.testing.assert_allclose(placed[:3, :3], scale * np.eye(3))
            # It grows from the ground, and moves neither up nor down, nor nearer to the camera.
            self.assertAlmostEqual(placed[1, 3], 0.0)
            self.assertAlmostEqual(float(np.cross(placed[:3, 3], right)[1]), 0.0)
            row.append(standing @ placed[:3, :3].T + placed[:3, 3])
        self.assertEqual(shot["figure_at"][1], 0.0)
        for points in row:
            along = (points - shot["target"]) @ right
            ends.append((along.min(), along.max()))
        # The character, the small, the normal and the large, apart from each other and all in sight.
        for (_, before), (after, _) in zip(ends, ends[1:]):
            self.assertGreater(after - before, 0.3)
        self.assertGreater(ends[0][0], -shot["ground"])
        self.assertLess(ends[-1][1], shot["ground"])
        self.assertLess(shot["ground"], shot["half"])
        self.assertNotIn("sizes", shots_of(built, made, grey=True))

    def test_the_sizes_are_the_ones_of_the_game(self):
        config = Path(__file__).resolve().parents[2] / "src/shared/Config/CreatureView.luau"
        written = re.search(r"SIZES: .*? = \{(.*?)\}", config.read_text(encoding="utf-8")).group(1)
        game = {name: float(scale) for name, scale in re.findall(r"(\w+) = ([\d.]+)", written)}
        self.assertEqual(preview.SIZES, {**game, "Normal": 1.0})

    def test_the_sleeping_shots_hide_what_sleep_hides(self):
        built = pipeline.build(quadruped())
        with tempfile.TemporaryDirectory() as tmp:
            job = preview.job(built, fake_reduce(built), Path(tmp), grey=True, size=96)
        turn = next(shot for shot in job["shots"] if Path(shot["out"]).stem == "turn_00")
        self.assertEqual(turn["hidden"], list(built.clips["Sleep"].hidden))
        self.assertFalse(turn["figure"])
        self.assertTrue(job["shots"][0]["figure"])

    def test_the_turn_and_the_clips_stand_on_a_ground_and_the_views_do_not(self):
        built = pipeline.build(quadruped())
        with tempfile.TemporaryDirectory() as tmp:
            job = preview.job(built, fake_reduce(built), Path(tmp), grey=False, size=96)
        ground = {Path(shot["out"]).stem: shot["ground"] for shot in job["shots"]}
        self.assertGreater(ground["turn_00"], 0.0)
        self.assertGreater(ground["clip_Sleep_000"], 0.0)
        self.assertEqual(ground["view_front"], 0.0)
        self.assertEqual(ground["portrait"], 0.0)

    def test_two_views_carry_the_character_and_the_rest_frame_the_creature_closely(self):
        built = pipeline.build(quadruped())
        with tempfile.TemporaryDirectory() as tmp:
            job = preview.job(built, fake_reduce(built), Path(tmp), grey=True, size=96)
        views = {Path(shot["out"]).stem[5:]: shot for shot in job["shots"] if Path(shot["out"]).stem.startswith("view_")}
        self.assertEqual([name for name, shot in views.items() if shot["figure"]], ["front", "left"])
        self.assertLess(views["three_quarter"]["half"], views["front"]["half"] * 0.75)
        self.assertEqual(views["back"]["half"], views["right"]["half"])

    def test_the_portrait_frames_the_reduced_head(self):
        built = pipeline.build(quadruped())
        made = fake_reduce(built)
        # A head that reaches from 1 to 3 studs past its pivot along x, and is thin otherwise.
        head = triangles(8)
        head.positions[:, 0] = 1.0 + 2.0 * (np.arange(len(head.positions)) % 2)
        head.positions[:, 1:] *= 0.5
        made = reduce.Reduced({**made.pieces, "Head": head}, made.far_sleep, made.far_stand)
        with tempfile.TemporaryDirectory() as tmp:
            job = preview.job(built, made, Path(tmp), grey=False, size=96)
        portrait = next(shot for shot in job["shots"] if Path(shot["out"]).stem == "portrait")
        pivot = next(piece.pivot for piece in built.pieces if piece.name == "Head")
        self.assertAlmostEqual(portrait["target"][0], pivot[0] + 2.0, places=5)
        self.assertAlmostEqual(portrait["half"], 2.0 * 0.75, places=5)

    def test_the_portrait_frames_the_head_with_what_glows_on_it(self):
        def box(low, high) -> mesh.Mesh:
            """A mesh whose points fill the box from `low` to `high`, in studs from its pivot."""
            made = triangles(8)
            made.positions[:] = np.asarray(low) + made.positions * (np.asarray(high) - np.asarray(low))
            made.positions[0], made.positions[1] = low, high
            return made

        def portrait(text: str) -> tuple[dict, dict[str, np.ndarray]]:
            built = pipeline.build(quadruped(text))
            made = fake_reduce(built)
            # A head of one stud each way, and a spark as thin that rises three studs over its pivot.
            pieces = {**made.pieces, "Head": box((-0.5, -0.5, -0.5), (0.5, 0.5, 0.5)), "Spark": box((-0.1, 0.0, -0.1), (0.1, 3.0, 0.1))}
            with tempfile.TemporaryDirectory() as tmp:
                job = preview.job(built, reduce.Reduced(pieces, made.far_sleep, made.far_stand), Path(tmp), grey=False, size=96)
            pivots = {piece.name: np.asarray(piece.pivot) for piece in built.pieces}
            return next(shot for shot in job["shots"] if Path(shot["out"]).stem == "portrait"), pivots

        # The spark hangs from the head, and so does one that hangs from a crest of the head.
        crest = '\n[[bone]]\nname = "Crest"\nparent = "Head"\npivot = [0.0, 1.6, -1.3]\n'
        spark = '\n[[bone]]\nname = "Spark"\nparent = "Head"'
        through = glowing().replace(spark, crest + spark.replace("Head", "Crest")) + (
            '\n[[volume]]\nname = "crest"\nbone = "Crest"\nshape = "ellipsoid"\na = [0.0, 1.7, -1.1]\n'
            'radii = [0.2, 0.2, 0.2]\nmaterial = "fur"\n'
        )
        for name, text in (("on the head", glowing()), ("on a crest of the head", through)):
            shot, pivots = portrait(text)
            low = np.minimum(pivots["Head"] - 0.5, pivots["Spark"] + (-0.1, 0.0, -0.1))
            high = np.maximum(pivots["Head"] + 0.5, pivots["Spark"] + (0.1, 3.0, 0.1))
            np.testing.assert_allclose(shot["target"], (low + high) / 2.0, atol=1e-5, err_msg=name)
            self.assertAlmostEqual(shot["half"], float((high - low).max()) * 0.75, places=5, msg=name)
            # The whole spark is in the picture, whichever way it is looked at.
            top = pivots["Spark"] + (0.0, 3.0, 0.0)
            self.assertLess(float(np.linalg.norm(top - shot["target"])), shot["half"], name)

        # What glows on the body is not of the face: the portrait is the one of the head alone.
        on_body = glowing().replace('name = "Spark"\nparent = "Head"', 'name = "Spark"\nparent = "Body"')
        shot, pivots = portrait(on_body)
        np.testing.assert_allclose(shot["target"], pivots["Head"], atol=1e-5)
        self.assertAlmostEqual(shot["half"], 0.75, places=5)


def shots_of(built: pipeline.Build, made: reduce.Reduced, grey: bool = False) -> dict[str, dict]:
    """The shots of a job by the name of their file."""
    with tempfile.TemporaryDirectory() as tmp:
        job = preview.job(built, made, Path(tmp), grey=grey, size=96)
    return {Path(shot["out"]).stem: shot for shot in job["shots"]}


def matrix(shot: dict, piece: str) -> np.ndarray:
    return np.asarray(shot["pose"][piece]).reshape(4, 4)


class Asleep(unittest.TestCase):
    """The pictures of a creature with a sleeping body. This one has a horn that glows on its head."""

    @classmethod
    def setUpClass(cls):
        cls.built = pipeline.build(quadruped(glowing(text=ASLEEP)))
        cls.made = fake_reduce(cls.built)
        cls.shots = shots_of(cls.built, cls.made)
        cls.pieces = [piece.name for piece in cls.built.pieces]
        cls.lying = [asleep.BODY, asleep.GLOW]

    def shown(self, shot: dict) -> list[str]:
        """The pieces a shot shows. Blender wants the matrix of every one, shown or not."""
        self.assertEqual(sorted(shot["pose"]), sorted(self.pieces + self.lying))
        return [name for name in shot["pose"] if name not in shot["hidden"]]

    def box(self) -> tuple[np.ndarray, np.ndarray]:
        corners = np.concatenate([self.made.sleep_body.positions, self.made.sleep_glow.positions])
        return corners.min(axis=0), corners.max(axis=0)

    def test_the_sleeping_body_is_painted_as_two_more_pieces(self):
        painter = handed_to_blender(self.built, self.made)
        self.assertEqual([str(name) for name in painter.arrays["names"]], self.pieces + ["SleepBody", "SleepGlow"])
        for name, built in (("SleepBody", self.made.sleep_body), ("SleepGlow", self.made.sleep_glow)):
            for field in ("positions", "colors", "triangles"):
                np.testing.assert_array_equal(painter.arrays[f"{name}/{field}"], getattr(built, field), f"{name}/{field}")
        self.assertEqual(painter.job["glow"], ["Spark", "SleepGlow"])

    def test_a_sleeping_body_that_does_not_glow_is_one_more_piece(self):
        built = pipeline.build(quadruped(ASLEEP))
        painter = handed_to_blender(built, fake_reduce(built))
        self.assertEqual([str(name) for name in painter.arrays["names"]][-1], "SleepBody")
        self.assertEqual(painter.job["glow"], [])

    def test_the_job_has_three_views_of_the_creature_asleep(self):
        low, high = self.box()
        for name in sheet.ASLEEP_VIEWS:
            shot = self.shots[f"view_{name}"]
            self.assertEqual(self.shown(shot), self.lying, name)
            for piece in self.lying:
                np.testing.assert_array_equal(matrix(shot, piece), np.eye(4))
            np.testing.assert_allclose(shot["target"], (low + high) / 2.0, atol=1e-5)
            # All of it is in the picture, and so is the ground it lies on, from every side.
            reach = float(np.hypot(*(high - low)[[0, 2]])) / 2.0
            self.assertGreater(shot["ground"], reach)
            self.assertGreater(shot["half"], shot["ground"])
            self.assertFalse(shot["figure"])
            self.assertIsNone(shot["bubble"])
        angles = [(self.shots[f"view_{name}"]["yaw"], self.shots[f"view_{name}"]["pitch"]) for name in sheet.ASLEEP_VIEWS]
        self.assertEqual(angles, [(35.0, 20.0), (90.0, 10.0), (0.0, 89.0)])
        # Lying on its other side, its legs are on the other side too.
        other = pipeline.build(quadruped(ASLEEP.replace('side = "left"', 'side = "right"')))
        self.assertEqual(shots_of(other, fake_reduce(other), grey=True)["view_asleep_side"]["yaw"], 270.0)

    def test_the_standing_views_hide_the_sleeping_body(self):
        for name in [*(f"view_{view}" for view in sheet.VIEWS), "portrait", "sizes"]:
            self.assertEqual(self.shown(self.shots[name]), self.pieces, name)

    def test_the_turn_shows_the_sleeping_body_and_no_piece(self):
        turn = [shot for name, shot in self.shots.items() if name.startswith("turn_")]
        self.assertEqual(len(turn), preview.TURN_STEPS)
        for shot in turn:
            self.assertEqual(self.shown(shot), self.lying)
            np.testing.assert_array_equal(matrix(shot, asleep.BODY), np.eye(4))
            self.assertEqual(shot["target"], self.shots["view_asleep_top"]["target"])
            self.assertGreater(shot["ground"], 0.0)

    def test_sleep_and_stir_are_the_breath(self):
        for name, keys in (("Sleep", 60), ("Stir", 24)):
            shots = [shot for stem, shot in self.shots.items() if stem.startswith(f"clip_{name}_")]
            self.assertEqual(len(shots), keys, name)
            for shot in shots:
                self.assertEqual(self.shown(shot), self.lying)
                self.assertEqual(shot["pose"][asleep.BODY], shot["pose"][asleep.GLOW])
        np.testing.assert_allclose(matrix(self.shots["clip_Sleep_000"], asleep.BODY), np.eye(4))
        # 1.6 s in, at the top of the breath.
        top = matrix(self.shots["clip_Sleep_024"], asleep.BODY)
        np.testing.assert_allclose(np.diag(top), [1.015, 1.025, 1.015, 1.0])
        # It grows about the middle of the box of the body, on the ground, as the game does it.
        body = self.made.sleep_body.positions
        middle = (body.min(axis=0) + body.max(axis=0)) / 2.0
        about = np.array([middle[0], 0.0, middle[2], 1.0])
        np.testing.assert_allclose(top @ about, about, atol=1e-6)
        self.assertAlmostEqual((top @ [3.0, 0.0, -2.0, 1.0])[1], 0.0)

    def test_the_bubble_grows_at_the_sleeping_snout(self):
        breath = self.built.breaths["Sleep"]
        for key in (0, 12, 24):
            self.assertIsNone(self.shots[f"clip_Sleep_{key:03d}"]["bubble"], "it breathes in")
        shot = self.shots["clip_Sleep_040"]
        radius = clips.snore(breath, 40 / clips.FPS)
        self.assertGreater(radius, 0.0)
        x, y, z = (matrix(shot, asleep.BODY) @ np.append(self.built.lying.snout, 1.0))[:3]
        np.testing.assert_allclose(shot["bubble"], [x, y + 0.6 * radius, z, radius])
        # Which is not where the pieces have it as they start to rise.
        bone, at = self.built.fiche.points["snout"]
        rising = clips.pose_at(self.built.fiche, self.built.clips["Awake"], 0.0)[bone] @ np.append(at, 1.0)
        self.assertGreater(float(np.linalg.norm(rising[:3] - [x, y, z])), 0.1)
        self.assertTrue(all(shot["bubble"] is None for name, shot in self.shots.items() if name.startswith("clip_Stir_")))

    def test_awake_shows_the_swap(self):
        shots = [self.shots[name] for name in sorted(self.shots) if name.startswith("clip_Awake_")]
        self.assertEqual(preview.SWAP_KEYS, 8)
        self.assertEqual(len(shots), 8 + 16)
        for shot in shots[:8]:
            self.assertEqual(self.shown(shot), self.lying)
            np.testing.assert_array_equal(matrix(shot, asleep.BODY), np.eye(4))
        for key, shot in enumerate(shots[8:]):
            self.assertEqual(self.shown(shot), self.pieces)
            bones = clips.pose_at(self.built.fiche, self.built.clips["Awake"], key / clips.FPS)
            pivot = self.built.pieces[0].pivot
            np.testing.assert_allclose(matrix(shot, "Body")[:3, 3], (bones["Body"] @ np.append(pivot, 1.0))[:3])
        # One camera for all of it: what moves in the picture is the creature.
        for field in ("yaw", "pitch", "target", "half", "ground"):
            self.assertEqual(len({str(shot[field]) for shot in shots}), 1, field)

    def test_a_silhouette_has_the_sleeping_row_too(self):
        grey = shots_of(self.built, self.made, grey=True)
        self.assertEqual(
            sorted({name.split("_")[0] for name in grey}), ["turn", "view"], "neither clips nor a portrait"
        )  # fmt: skip
        for name in [*(f"view_{view}" for view in sheet.ASLEEP_VIEWS), "turn_00"]:
            self.assertEqual({**grey[name], "out": ""}, {**self.shots[name], "out": ""}, name)
        with tempfile.TemporaryDirectory() as tmp, mock.patch.object(blender, "run", side_effect=Painter()):
            made = preview.render(self.built, self.made, Path(tmp), grey=True, size=16)
            self.assertEqual(sorted(path.name for path in Path(tmp).iterdir()), ["sheet.png", "turn.gif"])
            self.assertEqual(made.clips, {})
            with Image.open(made.sheet) as image:
                self.assertEqual(image.height, sheet.header_height(3) + 3 * (16 + sheet.CAPTION + sheet.GAP))

    def test_a_colour_preview_has_a_gif_for_every_breath_and_every_clip(self):
        with tempfile.TemporaryDirectory() as tmp, mock.patch.object(blender, "run", side_effect=Painter()):
            with mock.patch.object(preview.sheet, "gif", wraps=sheet.gif) as gif:
                made = preview.render(self.built, self.made, Path(tmp), size=16)
            self.assertTrue(all(path.is_file() for path in made.clips.values()))
            self.assertEqual(made.sizes, Path(tmp).resolve() / "sizes.png")
            self.assertTrue(made.sizes.is_file())
        frames = {call.args[1].stem: len(call.args[0]) for call in gif.call_args_list}
        self.assertEqual(
            frames, {"turn": 24, "Sleep": 60, "Stir": 24, "Awake": 24, "Idle": 45, "Walk": 15, "Run": 9}
        )  # fmt: skip
        self.assertEqual(list(made.clips), ["Sleep", "Stir", "Awake", "Idle", "Walk", "Run"])

    def test_the_sheet_says_what_it_copies_and_its_footprint(self):
        lying = replace(self.built.lying, footprint=(3.1, 5.4801))
        built = replace(self.built, lying=lying)
        made = replace(self.made, sleep_body=triangles(2500), sleep_glow=triangles(498))
        lines = preview.header(built, made)
        self.assertEqual(len(lines), 3)
        self.assertEqual(
            lines[2],
            "Dormida: A dog asleep on its belly, its hands stretched forward"
            " · huella 3.1 × 5.5 studs · 2.998 triángulos",
        )

    def test_a_creature_without_a_sleeping_body_is_painted_as_before(self):
        built = pipeline.build(quadruped(glowing()))
        made = fake_reduce(built)
        shots = shots_of(built, made)
        pieces = [piece.name for piece in built.pieces]
        names = [f"view_{view}" for view in sheet.VIEWS] + [f"turn_{step:02d}" for step in range(24)]
        for name, keys in (("Sleep", 60), ("Stir", 18), ("Awake", 16), ("Idle", 45), ("Walk", 15), ("Run", 9)):
            names += [f"clip_{name}_{key:03d}" for key in range(keys)]
        self.assertEqual(list(shots), [*names, "portrait", "sizes"])
        for name, shot in shots.items():
            self.assertEqual(list(shot["pose"]), pieces, name)
            self.assertEqual(shot["hidden"], [], name)
        # The turn and every clip frame the creature standing, from the same place.
        framed = {str((shots[name]["target"], shots[name]["half"], shots[name]["ground"])) for name in names[6:]}
        self.assertEqual(len(framed), 1)
        self.assertEqual(shots["turn_00"]["target"], shots["view_three_quarter"]["target"])
        self.assertEqual(shots["turn_00"]["half"], shots["view_three_quarter"]["half"])
        self.assertEqual(shots["turn_00"]["pose"], shots["clip_Sleep_000"]["pose"])
        self.assertEqual([str(name) for name in preview.pack(made)["names"]], pieces)
        self.assertEqual(len(preview.header(built, made)), 2)


class Handed(unittest.TestCase):
    def test_a_job_names_no_stud_tile(self):
        built = pipeline.build(quadruped())
        made = fake_reduce(built)
        with tempfile.TemporaryDirectory() as tmp:
            job = preview.job(built, made, Path(tmp), grey=False, size=96)
        self.assertNotIn("tile", job)
        # Blender gets the job and the meshes: no image, and no UVs to lay one by.
        painter = handed_to_blender(built, made)
        self.assertEqual(painter.handed, ["job.json", "pieces.npz"])
        self.assertEqual([name for name in painter.arrays if name.endswith("/uvs")], [])

    def test_the_pieces_painted_are_the_reduced_ones(self):
        built = pipeline.build(quadruped())
        made = fake_reduce(built)
        # The cut to its budget tells a reduced piece from the shell it comes from.
        self.assertLess(len(made.pieces["Body"].triangles), len(built.pieces[0].shell.triangles))
        painter = handed_to_blender(built, made)
        self.assertEqual([str(name) for name in painter.arrays["names"]], [piece.name for piece in built.pieces])
        for name, piece in made.pieces.items():
            for field in ("positions", "colors", "triangles"):
                np.testing.assert_array_equal(painter.arrays[f"{name}/{field}"], getattr(piece, field), f"{name}/{field}")

    def test_the_sheet_says_the_triangles_and_the_ceiling(self):
        built = pipeline.build(quadruped(VALID.replace("triangles = 800", "triangles = 3000")))
        made = reduce.Reduced(
            pieces={piece.name: triangles(490) for piece in built.pieces},
            far_sleep=triangles(580),
            far_stand=triangles(600),
        )
        self.assertEqual(len(made.pieces), 6)
        size, counts = preview.header(built, made)
        self.assertEqual(counts, "2.940 de 3.000 triángulos de cerca · 600 de lejos · 6 piezas · 1 colores")
        self.assertEqual(size, "2 × 2 × 3 studs (ancho × alto × largo) · la figura es un personaje, para la escala")

    def test_the_sheet_carries_those_lines(self):
        built = pipeline.build(quadruped())
        made = fake_reduce(built)
        painter = Painter()
        with tempfile.TemporaryDirectory() as tmp, mock.patch.object(blender, "run", side_effect=painter):
            with mock.patch.object(preview.sheet, "compose", wraps=preview.sheet.compose) as compose:
                preview.render(built, made, Path(tmp), grey=True, size=16, title="Test Beast · v03")
        title, lines = compose.call_args.args[1:]
        self.assertEqual(title, "Test Beast · v03 · silueta")
        self.assertEqual(list(lines), preview.header(built, made))


class Render(unittest.TestCase):
    @unittest.skipUnless(blender_available(), "needs Blender")
    def test_a_silhouette_is_a_sheet_and_a_turn(self):
        built = pipeline.build(quadruped())
        with tempfile.TemporaryDirectory() as tmp:
            made = preview.render(built, reduce.reduce(built), Path(tmp), grey=True, size=96)
            self.assertEqual(sorted(p.name for p in Path(tmp).iterdir()), ["sheet.png", "turn.gif"])
            with Image.open(made.sheet) as sheet_image:
                self.assertGreater(len(sheet_image.convert("RGB").getcolors(1 << 20)), 8)
            with Image.open(made.turn) as turn:
                self.assertEqual(turn.n_frames, preview.TURN_STEPS)
            self.assertEqual(made.clips, {})
            self.assertIsNone(made.portrait)
            self.assertIsNone(made.sizes)

    @unittest.skipUnless(blender_available(), "needs Blender")
    def test_the_picture_of_the_sizes_has_the_character_and_three_creatures(self):
        built = pipeline.build(quadruped())
        made = unreduced(built)
        with tempfile.TemporaryDirectory() as tmp:
            job = preview.job(built, made, Path(tmp), grey=False, size=192)
            # Without its ground, what is painted in the picture are the four of them.
            shot = next(dict(each, ground=0.0) for each in job["shots"] if Path(each["out"]).stem == "sizes")
            # And a second one without copies: they are of one shot, and do not stay for the next.
            job["shots"] = [shot, dict(shot, out=str(Path(tmp) / "alone.png"), copies=[])]
            np.savez(job["npz"], **preview.pack(made))
            job_file = Path(tmp) / "job.json"
            job_file.write_text(json.dumps(job), encoding="utf-8")
            outputs = [Path(each["out"]) for each in job["shots"]]
            blender.run(preview.HERE / "bpy_preview.py", [str(job_file)], outputs=outputs)
            heights = []
            for path in outputs:
                with Image.open(path) as image:
                    solid = np.asarray(image.convert("RGBA"))[..., 3] > 127
                edges = np.flatnonzero(np.diff(np.concatenate([[False], solid.any(axis=0), [False]]).astype(int)))
                rows = [np.flatnonzero(solid[:, a:b].any(axis=1)) for a, b in zip(edges[::2], edges[1::2])]
                heights.append([int(each.max() - each.min() + 1) for each in rows])
        self.assertEqual([len(each) for each in heights], [4, 2])
        _, small, normal, large = heights[0]
        self.assertAlmostEqual(small / normal, 0.8, delta=0.06)
        self.assertAlmostEqual(large / normal, 1.25, delta=0.06)

    @unittest.skipUnless(blender_available(), "needs Blender")
    def test_a_colour_frame_has_the_colours_of_the_palette_and_what_glows_gives_off_its_own(self):
        built = pipeline.build(quadruped(glowing()))
        made = unreduced(built)
        with tempfile.TemporaryDirectory() as tmp:
            job = preview.job(built, made, Path(tmp), grey=False, size=96)
            # One shot, close on the spark and the top of the head under it.
            close = dict(job["shots"][1], out=str(Path(tmp) / "close.png"), target=[0.0, 1.8, -1.3], half=0.5)
            job["shots"] = [close]
            np.savez(job["npz"], **preview.pack(made))
            job_file = Path(tmp) / "job.json"
            job_file.write_text(json.dumps(job), encoding="utf-8")
            printed = blender.run(preview.HERE / "bpy_preview.py", [str(job_file)], outputs=[Path(close["out"])])
            with Image.open(close["out"]) as image:
                pixels = np.asarray(image.convert("RGBA")).astype(int)
        # A creature needs next to none of the half a gigabyte that Blender keeps for its shadows, and
        # says so when what it is given is not enough for them.
        self.assertIn("SHADOW_POOL 16", printed.splitlines())
        self.assertNotIn("shadow buffer full", printed.lower())
        solid = pixels[pixels[..., 3] == 255][:, :3]
        red, green, blue = solid[:, 0], solid[:, 1], solid[:, 2]
        # The fur is #646464: lit or not, a grey with no tint.
        fur = (abs(red - green) <= 2) & (abs(green - blue) <= 2)
        self.assertGreater(fur.sum(), 1000)
        # The spark is #FFCC00 and glows: a yellow with next to no blue, and no face of it in
        # the dark, not even the ones turned away from the sun (they would be near 148).
        spark = 4 * blue < red
        self.assertGreater(spark.sum(), 1000)
        self.assertGreater(np.percentile(red[spark], 5), 215)
        # Nothing else is in the picture but the pixels where the two meet: no image over them.
        self.assertLess((~(fur | spark)).sum(), 0.05 * len(solid))

    def test_a_failed_render_leaves_no_files(self):
        built = pipeline.build(quadruped())
        with tempfile.TemporaryDirectory() as tmp:
            with mock.patch.object(blender, "run", side_effect=blender.BlenderFailed("boom")):
                with self.assertRaises(blender.BlenderFailed):
                    preview.render(built, fake_reduce(built), Path(tmp), grey=True, size=96)
            self.assertEqual(list(Path(tmp).iterdir()), [])

    def test_a_failed_render_takes_away_the_folder_it_made(self):
        built = pipeline.build(quadruped())
        with tempfile.TemporaryDirectory() as tmp:
            with mock.patch.object(blender, "run", side_effect=blender.BlenderFailed("boom")):
                with self.assertRaises(blender.BlenderFailed):
                    preview.render(built, fake_reduce(built), Path(tmp) / "v01", grey=True, size=96)
            self.assertEqual(list(Path(tmp).iterdir()), [])


if __name__ == "__main__":
    unittest.main()
