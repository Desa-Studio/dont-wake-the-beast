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

    def test_a_tapered_capsule_is_thinner_at_its_tip(self):
        def spike(tip):
            return fiche_of([vol("spike", shape="capsule", a=(0.0, 0.0, 0.0), b=(0.0, 2.0, 0.0), radii=(0.5, 0.5, 0.5), tip=tip)])

        beside = np.array([[0.4, 0.0, 0.0], [0.4, 2.0, 0.0]])
        at_root, at_tip = sculpt.field(spike(0.1), beside)
        self.assertLess(at_root, 0.0)
        self.assertGreater(at_tip, 0.0)
        # Without a tip it is as thick at one end as at the other.
        self.assertTrue((sculpt.field(spike(None), beside) < 0.0).all())
        # Its two ends are round: the ball of each radius, and the cone between them touches both.
        along = sculpt.field(spike(0.1), np.array([[0.0, -0.5, 0.0], [0.0, 2.1, 0.0], [0.0, 1.0, 0.0]]))
        self.assertTrue(np.allclose(along[:2], 0.0))
        self.assertAlmostEqual(float(along[2]), -0.3, places=6)
        # A capsule may also widen to its second end.
        root, wide = sculpt.field(spike(0.9), np.array([[0.7, 0.0, 0.0], [0.7, 2.0, 0.0]]))
        self.assertGreater(root, 0.0)
        self.assertLess(wide, 0.0)
        self.assertLess(sculpt.sculpt(spike(0.1)).occ.sum(), sculpt.sculpt(spike(None)).occ.sum())

    def test_a_tapered_capsule_is_every_ball_between_its_two_ends(self):
        # The distance to it is the distance to the nearest of the balls strung from one end to
        # the other, each with the radius that falls on it.
        fiche = fiche_of([vol("spike", shape="capsule", a=(0.2, 0.3, -0.4), b=(0.9, 2.0, 0.5), radii=(0.5, 0.5, 0.5), tip=0.1)])
        points = np.random.default_rng(7).uniform(-1.5, 3.0, size=(400, 3))
        share = np.linspace(0.0, 1.0, 4001)[:, None]
        centres = np.array([0.2, 0.3, -0.4]) + share * (np.array([0.9, 2.0, 0.5]) - np.array([0.2, 0.3, -0.4]))
        radii = 0.5 + share[:, 0] * (0.1 - 0.5)
        balls = (np.linalg.norm(points[:, None, :] - centres[None, :, :], axis=2) - radii).min(axis=1)
        self.assertTrue(np.allclose(sculpt.field(fiche, points), balls, atol=1e-3))

    def test_the_field_is_under_zero_inside_and_over_outside(self):
        ball = fiche_of([vol("ball")])
        inside, on, outside = sculpt.field(ball, np.array([[0.0, 1.0, 0.5], [0.0, 2.0, 0.0], [0.0, 3.0, 0.0]]))
        self.assertLess(inside, 0.0)
        self.assertAlmostEqual(float(on), 0.0, places=6)
        self.assertAlmostEqual(float(outside), 1.0, places=6)
        # A cut carves the field, and two volumes that blend fill the hollow between them.
        bite = np.array([[0.0, 1.0, -0.9]])
        bitten = fiche_of([vol("ball"), vol("bite", a=(0.0, 1.0, -1.0), radii=(0.5, 0.5, 0.5), cut=True)])
        self.assertLess(float(sculpt.field(ball, bite)[0]), 0.0)
        self.assertGreater(float(sculpt.field(bitten, bite)[0]), 0.0)

        def two(blend):
            return fiche_of([
                vol("a", a=(0.0, 1.0, -0.75), radii=(0.8, 0.8, 0.8)),
                vol("b", a=(0.0, 1.0, 0.75), radii=(0.8, 0.8, 0.8), blend=blend),
            ])  # fmt: skip

        hollow = np.array([[0.0, 1.4, 0.0]])
        self.assertGreater(float(sculpt.field(two(0.0), hollow)[0]), 0.0)
        self.assertLess(float(sculpt.field(two(0.4), hollow)[0]), 0.0)

    def test_a_brick_stands_where_the_field_is_under_zero(self):
        fiche = quadruped()
        made = sculpt.sculpt(fiche)
        self.assertEqual(made.removed, 0)
        under = sculpt.field(fiche, sculpt.centres(made).reshape(-1, 3)) < 0.0
        self.assertTrue(np.array_equal(under.reshape(made.occ.shape), made.occ))

    def test_the_field_follows_a_posed_bone(self):
        pivot = (0.0, 1.0, -0.8)
        fiche = fiche_of(
            [vol("body", radii=(0.8, 0.8, 0.8)), vol("head", bone="Head", a=(0.0, 1.0, -1.1), radii=(0.5, 0.5, 0.5))],
            bones=(Bone("Body", None, (0.0, 1.0, 0.0), False), Bone("Head", "Body", pivot, False)),
        )
        # The first is in the head at rest; turned 90 degrees up about its pivot, the head is
        # over the pivot, where the second is.
        points = np.array([[0.0, 1.0, -1.4], [0.0, 1.7, -0.8]])
        rest = sculpt.field(fiche, points)
        self.assertLess(rest[0], 0.0)
        self.assertGreater(rest[1], 0.0)
        posed = sculpt.field(fiche, points, pose={"Head": turn_x(90.0, pivot)})
        self.assertGreater(posed[0], 0.0)
        self.assertLess(posed[1], 0.0)
        # The body has not moved.
        middle = np.array([[0.0, 1.0, 0.0]])
        self.assertEqual(sculpt.field(fiche, middle, pose={"Head": turn_x(90.0, pivot)}).tolist(), sculpt.field(fiche, middle).tolist())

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
