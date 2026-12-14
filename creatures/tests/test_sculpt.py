import math
import unittest

import numpy as np

from gen import sculpt
from gen.fiche import Bone

from .helpers import fiche_of, quadruped, vol


def groups(occ: np.ndarray) -> int:
    """How many groups of bricks joined by faces there are."""
    left = occ.copy()
    count = 0
    while left.any():
        count += 1
        stack = [tuple(np.argwhere(left)[0])]
        left[stack[0]] = False
        while stack:
            at = stack.pop()
            for axis in range(3):
                for step in (-1, 1):
                    near = list(at)
                    near[axis] += step
                    if 0 <= near[axis] < left.shape[axis] and left[tuple(near)]:
                        left[tuple(near)] = False
                        stack.append(tuple(near))
    return count


def turn_x(degrees: float, pivot) -> np.ndarray:
    """A 4 x 4 turn about the x axis through `pivot`."""
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
    turn = np.array([[1, 0, 0, 0], [0, c, -s, 0], [0, s, c, 0], [0, 0, 0, 1]], dtype=np.float64)
    there, back = np.eye(4), np.eye(4)
    there[:3, 3], back[:3, 3] = pivot, -np.asarray(pivot)
    return there @ turn @ back


class Sculpt(unittest.TestCase):
    def test_a_sphere_fills_about_its_volume(self):
        made = sculpt.sculpt(fiche_of([vol("ball")]))
        volume = made.occ.sum() * made.studs_per_brick**3
        self.assertAlmostEqual(volume / (4 / 3 * math.pi), 1.0, delta=0.06)
        self.assertEqual(made.removed, 0)

    def test_a_sculpt_is_symmetric_when_its_fiche_is(self):
        made = sculpt.sculpt(quadruped())
        self.assertTrue(np.array_equal(made.occ, made.occ[::-1, :, :]))

    def test_two_volumes_blend_into_one_body(self):
        def two(blend):
            return sculpt.sculpt(fiche_of([
                vol("a", a=(0.0, 1.0, -0.75), radii=(0.8, 0.8, 0.8)),
                vol("b", a=(0.0, 1.0, 0.75), radii=(0.8, 0.8, 0.8), blend=blend),
            ]))  # fmt: skip

        self.assertGreater(two(0.4).occ.sum(), two(0.0).occ.sum())
        self.assertEqual(groups(two(0.4).occ), 1)

    def test_a_cut_removes_bricks(self):
        whole = sculpt.sculpt(fiche_of([vol("ball")]))
        bitten = sculpt.sculpt(fiche_of([vol("ball"), vol("bite", a=(0.0, 1.0, -1.0), radii=(0.5, 0.5, 0.5), cut=True)]))
        self.assertLess(bitten.occ.sum(), whole.occ.sum())

    def test_loose_bricks_are_removed_and_counted(self):
        alone = sculpt.sculpt(fiche_of([vol("ball", radii=(0.8, 0.8, 0.8))]))
        made = sculpt.sculpt(fiche_of([
            vol("ball", radii=(0.8, 0.8, 0.8)),
            vol("crumb", a=(0.0, 1.0, 3.0), radii=(0.3, 0.3, 0.3)),
        ]))  # fmt: skip
        self.assertGreater(made.removed, 0)
        self.assertEqual(groups(made.occ), 1)
        self.assertEqual(made.occ.sum(), alone.occ.sum())

    def test_each_brick_knows_its_volume(self):
        fiche = quadruped()
        made = sculpt.sculpt(fiche)
        centres = sculpt.centres(made)
        names = [volume.name for volume in fiche.volumes]
        # The lowest bricks at the front left are the front left leg's.
        low = made.occ & (centres[..., 1] < 0.4) & (centres[..., 0] < 0) & (centres[..., 2] < 0)
        self.assertTrue(low.any())
        self.assertEqual({names[i] for i in np.unique(made.owner[low])}, {"leg_fL"})

    def test_a_later_volume_owns_the_bricks_inside_it(self):
        made = sculpt.sculpt(fiche_of([vol("ball"), vol("core", radii=(0.4, 0.4, 0.4))]))
        self.assertEqual(int((made.owner[made.occ] == 1).sum()), int(sculpt.sculpt(fiche_of([vol("core", radii=(0.4, 0.4, 0.4))])).occ.sum()))

    def test_a_paint_volume_adds_no_bricks_and_marks_the_ones_inside(self):
        plain = sculpt.sculpt(fiche_of([vol("ball")]))
        made = sculpt.sculpt(fiche_of([vol("ball"), vol("patch", a=(0.0, 2.0, 0.0), radii=(0.6, 0.6, 0.6), paint=True)]))
        # The grid grows to hold the patch, so the bricks are compared by where they are.
        def where(sculpted):
            return np.round(sculpt.centres(sculpted)[sculpted.occ], 4).tolist()

        self.assertEqual(where(made), where(plain))
        self.assertTrue((made.paint[made.occ] == 1).any())
        self.assertTrue((made.paint[made.occ] == -1).any())

    def test_a_pose_moves_the_volumes_of_its_bone(self):
        pivot = (0.0, 1.0, -0.8)
        fiche = fiche_of(
            [vol("body", radii=(0.8, 0.8, 0.8)), vol("head", bone="Head", a=(0.0, 1.0, -1.1), radii=(0.5, 0.5, 0.5))],
            bones=(Bone("Body", None, (0.0, 1.0, 0.0), False), Bone("Head", "Body", pivot, False)),
        )

        def middle(made, index):
            return sculpt.centres(made)[made.occ & (made.owner == index)].mean(axis=0)

        rest = sculpt.sculpt(fiche)
        posed = sculpt.sculpt(fiche, pose={"Head": turn_x(90.0, pivot)})
        self.assertGreater(np.linalg.norm(middle(posed, 1) - middle(rest, 1)), 0.3)
        self.assertLess(np.linalg.norm(middle(posed, 0) - middle(rest, 0)), 0.1)

    def test_coarse_halves_the_resolution(self):
        fine = sculpt.sculpt(fiche_of([vol("ball")]))
        coarse = sculpt.sculpt(fiche_of([vol("ball")]), coarse=2)
        self.assertEqual(coarse.studs_per_brick, 2 * fine.studs_per_brick)
        self.assertAlmostEqual(fine.occ.sum() / coarse.occ.sum(), 8.0, delta=2.0)

    def test_the_origin_is_the_ground_under_the_middle(self):
        made = sculpt.sculpt(fiche_of([vol("ball")]))
        centres = sculpt.centres(made)[made.occ]
        self.assertAlmostEqual(float(centres[:, 0].mean()), 0.0, places=6)
        self.assertAlmostEqual(float(centres[:, 1].mean()), 1.0, delta=0.07)


if __name__ == "__main__":
    unittest.main()
