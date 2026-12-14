import tempfile
import unittest
from pathlib import Path
from unittest import mock

from PIL import Image

from gen import blender, pipeline, preview
from tests.test_blender import blender_available

from .helpers import quadruped


class Shots(unittest.TestCase):
    def test_the_job_has_a_shot_for_every_view_and_turn_step(self):
        built = pipeline.build(quadruped())
        with tempfile.TemporaryDirectory() as tmp:
            job = preview.job(built, Path(tmp), grey=True, size=96)
        names = [Path(shot["out"]).stem for shot in job["shots"]]
        self.assertEqual(names[:6], ["view_front", "view_three_quarter", "view_left", "view_back", "view_right", "view_top"])
        self.assertEqual(sum(1 for name in names if name.startswith("turn_")), preview.TURN_STEPS)
        self.assertFalse(any(name.startswith("clip_") for name in names))

    def test_a_colour_job_also_has_every_key_of_every_clip_and_a_portrait(self):
        built = pipeline.build(quadruped())
        with tempfile.TemporaryDirectory() as tmp:
            job = preview.job(built, Path(tmp), grey=False, size=96)
        names = [Path(shot["out"]).stem for shot in job["shots"]]
        for name, clip in built.clips.items():
            keys = round(clip.seconds * 15) + (0 if clip.loop else 1)
            self.assertEqual(sum(1 for n in names if n.startswith(f"clip_{name}_")), keys, name)
        self.assertIn("portrait", names)

    def test_the_sleeping_shots_hide_what_sleep_hides(self):
        built = pipeline.build(quadruped())
        with tempfile.TemporaryDirectory() as tmp:
            job = preview.job(built, Path(tmp), grey=True, size=96)
        turn = next(shot for shot in job["shots"] if Path(shot["out"]).stem == "turn_00")
        self.assertEqual(turn["hidden"], list(built.clips["Sleep"].hidden))
        self.assertFalse(turn["figure"])
        self.assertTrue(job["shots"][0]["figure"])

    def test_the_turn_and_the_clips_stand_on_a_ground_and_the_views_do_not(self):
        built = pipeline.build(quadruped())
        with tempfile.TemporaryDirectory() as tmp:
            job = preview.job(built, Path(tmp), grey=False, size=96)
        ground = {Path(shot["out"]).stem: shot["ground"] for shot in job["shots"]}
        self.assertGreater(ground["turn_00"], 0.0)
        self.assertGreater(ground["clip_Sleep_000"], 0.0)
        self.assertEqual(ground["view_front"], 0.0)
        self.assertEqual(ground["portrait"], 0.0)

    def test_two_views_carry_the_character_and_the_rest_frame_the_creature_closely(self):
        built = pipeline.build(quadruped())
        with tempfile.TemporaryDirectory() as tmp:
            job = preview.job(built, Path(tmp), grey=True, size=96)
        views = {Path(shot["out"]).stem[5:]: shot for shot in job["shots"] if Path(shot["out"]).stem.startswith("view_")}
        self.assertEqual([name for name, shot in views.items() if shot["figure"]], ["front", "left"])
        self.assertLess(views["three_quarter"]["half"], views["front"]["half"] * 0.75)
        self.assertEqual(views["back"]["half"], views["right"]["half"])


class Render(unittest.TestCase):
    @unittest.skipUnless(blender_available(), "needs Blender")
    def test_a_grey_preview_writes_a_sheet_and_a_turn(self):
        built = pipeline.build(quadruped())
        with tempfile.TemporaryDirectory() as tmp:
            made = preview.render(built, Path(tmp), grey=True, size=96)
            self.assertEqual(sorted(p.name for p in Path(tmp).iterdir()), ["sheet.png", "turn.gif"])
            with Image.open(made.sheet) as sheet_image:
                self.assertGreater(len(sheet_image.convert("RGB").getcolors(1 << 20)), 8)
            with Image.open(made.turn) as turn:
                self.assertEqual(turn.n_frames, preview.TURN_STEPS)
            self.assertEqual(made.clips, {})
            self.assertIsNone(made.portrait)

    def test_a_failed_render_leaves_no_files(self):
        built = pipeline.build(quadruped())
        with tempfile.TemporaryDirectory() as tmp:
            with mock.patch.object(blender, "run", side_effect=blender.BlenderFailed("boom")):
                with self.assertRaises(blender.BlenderFailed):
                    preview.render(built, Path(tmp), grey=True, size=96)
            self.assertEqual(list(Path(tmp).iterdir()), [])

    def test_a_failed_render_takes_away_the_folder_it_made(self):
        built = pipeline.build(quadruped())
        with tempfile.TemporaryDirectory() as tmp:
            with mock.patch.object(blender, "run", side_effect=blender.BlenderFailed("boom")):
                with self.assertRaises(blender.BlenderFailed):
                    preview.render(built, Path(tmp) / "v01", grey=True, size=96)
            self.assertEqual(list(Path(tmp).iterdir()), [])


if __name__ == "__main__":
    unittest.main()
