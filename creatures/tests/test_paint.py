import unittest

import numpy as np

from gen import paint, sculpt
from gen.fiche import Material

from .helpers import FUR, SPARK, fiche_of, vol

DARK = Material("dark", (40, 30, 20), False)


def block():
    """A cube of 8 x 8 x 8 bricks standing on the ground."""
    return fiche_of([vol("block", shape="box", a=(0.0, 0.5, 0.0), radii=(0.5, 0.5, 0.5))])


class Paint(unittest.TestCase):
    def test_every_brick_wears_the_colour_of_its_material(self):
        # A block of fur with a dark cap on it; nothing wears the spark.
        fiche = fiche_of(
            [*block().volumes, vol("cap", shape="box", a=(0.0, 1.25, 0.0), radii=(0.5, 0.25, 0.5), material="dark")],
            materials=(FUR, SPARK, DARK),
        )
        made = sculpt.sculpt(fiche)
        color, palette = paint.paint(fiche, made)
        self.assertEqual(sorted(palette), sorted([FUR.main, DARK.main]))
        for volume, material in enumerate((FUR, DARK)):
            bricks = made.occ & (made.owner == volume)
            self.assertTrue(bricks.any())
            self.assertEqual({palette[i] for i in np.unique(color[bricks])}, {material.main})

    def test_a_brick_has_the_same_colour_on_top_underneath_and_inside(self):
        fiche = block()
        made = sculpt.sculpt(fiche)
        color, palette = paint.paint(fiche, made)
        self.assertEqual(palette, (FUR.main,))
        self.assertEqual(np.unique(color[made.occ]).tolist(), [0])

    def test_a_paint_volume_recolours_without_adding_bricks(self):
        plain = block()
        patched = fiche_of(
            [*plain.volumes, vol("patch", a=(0.0, 1.0, 0.0), radii=(0.3, 0.3, 0.3), material="dark", paint=True)],
            materials=(FUR, SPARK, DARK),
        )
        made = sculpt.sculpt(patched)
        color, palette = paint.paint(patched, made)
        self.assertEqual(int(made.occ.sum()), int(sculpt.sculpt(plain).occ.sum()))
        used = {palette[i] for i in np.unique(color[made.occ])}
        self.assertEqual(used, {DARK.main, FUR.main})

    def test_paint_does_not_reach_what_glows(self):
        # An ember inside a block, under a patch of paint: the ember keeps its own colour.
        fiche = fiche_of(
            [
                vol("block", shape="box", a=(0.0, 0.5, 0.0), radii=(0.5, 0.5, 0.5)),
                vol("ember", shape="box", a=(0.0, 0.9, 0.0), radii=(0.2, 0.1, 0.2), material="spark"),
                vol("patch", a=(0.0, 1.0, 0.0), radii=(0.6, 0.6, 0.6), material="dark", paint=True),
            ],
            materials=(FUR, SPARK, DARK),
        )
        made = sculpt.sculpt(fiche)
        color, palette = paint.paint(fiche, made)
        ember = made.occ & (made.owner == 1)
        self.assertTrue(ember.any())
        self.assertEqual({palette[i] for i in np.unique(color[ember])}, {SPARK.main})

    def test_a_glow_material_keeps_one_colour(self):
        fiche = fiche_of([vol("ember", material="spark")])
        made = sculpt.sculpt(fiche)
        color, palette = paint.paint(fiche, made)
        self.assertEqual(palette, (SPARK.main,))
        self.assertEqual(np.unique(color[made.occ]).tolist(), [0])

    def test_the_palette_has_no_repeats_and_no_unused_colour(self):
        fiche = block()
        made = sculpt.sculpt(fiche)
        color, palette = paint.paint(fiche, made)
        self.assertEqual(len(set(palette)), len(palette))
        self.assertEqual(sorted(np.unique(color[made.occ]).tolist()), list(range(len(palette))))


if __name__ == "__main__":
    unittest.main()
