import unittest

import numpy as np

from gen import paint, sculpt
from gen.fiche import Material

from .helpers import FUR, SPARK, fiche_of, vol

DARK = Material("dark", (60, 50, 40), (40, 30, 20), (20, 10, 5), False)


def block():
    """A cube of 8 x 8 x 8 bricks standing on the ground."""
    return fiche_of([vol("block", shape="box", a=(0.0, 0.5, 0.0), radii=(0.5, 0.5, 0.5))])


class Paint(unittest.TestCase):
    def test_the_top_of_a_block_is_light_and_its_underside_shade(self):
        fiche = block()
        made = sculpt.sculpt(fiche)
        color, palette = paint.paint(fiche, made)
        height = sculpt.centres(made)[..., 1]
        top = made.occ & (height > 0.9)
        bottom = made.occ & (height < 0.1)
        middle = made.occ & (height > 0.4) & (height < 0.6)
        self.assertEqual({palette[i] for i in np.unique(color[top])}, {FUR.light})
        self.assertEqual({palette[i] for i in np.unique(color[bottom])}, {FUR.shade})
        self.assertEqual({palette[i] for i in np.unique(color[middle])}, {FUR.main})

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
        self.assertIn(DARK.light, used)
        self.assertIn(FUR.light, used)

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
