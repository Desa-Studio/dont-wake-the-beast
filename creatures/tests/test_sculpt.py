import math
import unittest
from dataclasses import replace
from unittest import mock

import numpy as np

from gen import asleep, sculpt
from gen.fiche import Bone

from .helpers import ASLEEP, fiche_of, groups, quadruped, vol


# A ground 100 studs to each side: a cut that takes away everything under y = 0.
GROUND = vol("ground", shape="box", a=(0.0, -50.0, 0.0), radii=(100.0, 50.0, 100.0), cut=True)


def where(made: sculpt.Sculpt) -> list:
    """Where the bricks of a sculpt are, in studs: grids of other sizes compare by it."""
    return np.round(sculpt.centres(made)[made.occ], 4).tolist()


def turn_x(degrees: float, pivot) -> np.ndarray:
    """A 4 x 4 turn about the x axis through `pivot`."""
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
    turn = np.array([[1, 0, 0, 0], [0, c, -s, 0], [0, s, c, 0], [0, 0, 0, 1]], dtype=np.float64)
    there, back = np.eye(4), np.eye(4)
    there[:3, 3], back[:3, 3] = pivot, -np.asarray(pivot)
    return there @ turn @ back


def tapered_before(from_a: np.ndarray, along: np.ndarray, radius: float, tip: float) -> np.ndarray:
    """`sculpt._tapered` as the approved creatures were sculpted with it: another way to the same
    distance, that rounds differently in its last digits."""
    length2 = float(along @ along)
    drop = radius - tip
    side2 = length2 - drop * drop
    y = from_a @ along
    z = y - length2
    x2 = ((from_a * length2 - np.outer(y, along)) ** 2).sum(axis=1)
    y2, z2 = y * y * length2, z * z * length2
    slope = np.sign(drop) * drop * drop * x2
    at_tip = np.sqrt(x2 + z2) / length2 - tip
    at_root = np.sqrt(x2 + y2) / length2 - radius
    on_side = (np.sqrt(x2 * side2 / length2) + y * drop) / length2 - radius
    below_the_tip = np.where(np.sign(y) * side2 * y2 < slope, at_root, on_side)
    return np.where(np.sign(z) * side2 * z2 > slope, at_tip, below_the_tip)


def sculpt_before(made, moves, like: sculpt.Sculpt) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """The full cells, the owners and the paints as they were found before: every volume is measured
    at every cell of the grid of `like`, and nothing is left out for being far."""
    points = sculpt.centres(like).reshape(-1, 3)
    homogeneous = np.concatenate([points, np.ones((len(points), 1))], axis=1)

    def distance(index: int) -> np.ndarray:
        with mock.patch.object(sculpt, "_tapered", tapered_before):
            return sculpt._distance(made.volumes[index], (homogeneous @ np.linalg.inv(moves[index]).T)[:, :3])

    total, solid = None, []
    for index, volume in enumerate(made.volumes):
        if not volume.cut and not volume.paint:
            solid.append((index, distance(index)))
            total = solid[-1][1] if total is None else sculpt._melt(total, solid[-1][1], volume.blend)
    for index, volume in enumerate(made.volumes):
        if volume.cut:
            total = np.maximum(total, -distance(index))
    nearest = np.argmin(np.stack([d for _, d in solid]), axis=0)
    owner = np.asarray([index for index, _ in solid], dtype=np.int16)[nearest]
    for index, d in solid:
        owner[d < 0] = index
    paint = np.full(len(points), -1, dtype=np.int16)
    for index, volume in enumerate(made.volumes):
        if volume.paint:
            paint[distance(index) < 0] = index
    shape = like.occ.shape
    return (total < 0).reshape(shape), owner.reshape(shape), paint.reshape(shape)


class Before(unittest.TestCase):
    """An approved creature is what its meshes were: measuring less leaves every cell as it was."""

    # A horn of two parts that ends in a point, on a head that is turned, shifted and scaled asleep,
    # and a stripe. In the melting where its parts share an end a cell is as near to one as to the
    # other, and the last digit of each distance says whose it is.
    TEXT = (
        ASLEEP
        + """
[[volume]]
name = "horn"
bone = "Head"
asleep = "Head"
shape = "capsule"
a = [0.03, 1.52, -1.41]
b = [0.11, 2.03, -1.97]
radii = [0.17, 0.17, 0.17]
tip = 0.13
material = "fur"
blend = 0.21

[[volume]]
name = "horn_tip"
bone = "Head"
asleep = "Head"
shape = "capsule"
a = [0.11, 2.03, -1.97]
b = [0.31, 2.37, -2.03]
radii = [0.13, 0.13, 0.13]
tip = 0.04
material = "fur"
blend = 0.21

[[volume]]
name = "stripe"
bone = "Head"
asleep = "Head"
shape = "box"
a = [0.0, 1.61, -1.33]
radii = [0.11, 0.31, 0.52]
material = "fur"
paint = true

[asleep.pose.Head]
rx = 17.0
rz = 23.0
ty = 0.09
sx = 1.21
sy = 0.83
sz = 1.07
"""
    )

    def test_every_cell_is_as_it_was_standing_and_asleep(self):
        loaded = replace(quadruped(self.TEXT), studs_per_brick=0.047)
        rigged, posed = asleep.rig(loaded), asleep.matrices(loaded)
        for how, made, pose, ground in (("standing", loaded, None, None), ("asleep", rigged, posed, asleep.GROUND)):
            with self.subTest(how):
                now = sculpt.sculpt(made, pose=pose, ground=ground)
                self.assertEqual(now.removed, 0)
                occ, owner, paint = sculpt_before(made, sculpt._moves(made, pose), now)
                self.assertGreater(int(occ.sum()), 20000)
                np.testing.assert_array_equal(now.occ, occ)
                np.testing.assert_array_equal(now.owner[occ], owner[occ])
                np.testing.assert_array_equal(now.paint[occ], paint[occ])
                # The horn, the stripe and the capsules of the legs are all in it.
                horn, stripe = (next(i for i, v in enumerate(made.volumes) if v.name == name) for name in ("horn", "stripe"))
                self.assertTrue((owner[occ] == horn).any() and (paint[occ] == stripe).any())


class FarVolumes(unittest.TestCase):
    """The field leaves out the volumes that are far from a run of points: that changes no reading."""

    SHAPES = """
[[volume]]
name = "slab"
bone = "Body"
asleep = "Trunk"
shape = "ellipsoid"
a = [0.4, 2.6, 0.9]
radii = [0.08, 0.5, 1.4]
material = "fur"
blend = 0.3

[[volume]]
name = "block"
bone = "Head"
asleep = "Head"
shape = "box"
a = [-0.9, 2.1, -1.8]
radii = [0.5, 0.4, 0.6]
material = "fur"
blend = 0.1

[[volume]]
name = "shard"
bone = "Body"
asleep = "Trunk"
shape = "crystal"
a = [0.6, 1.6, 0.4]
b = [1.4, 2.8, 0.9]
radii = [0.2, 0.2, 0.2]
material = "fur"
blend = 0.2

[[volume]]
name = "bite"
bone = "Body"
asleep = "Trunk"
shape = "ellipsoid"
a = [0.0, 1.7, 0.6]
radii = [0.5, 0.2, 0.3]
material = "fur"
cut = true
"""

    def test_the_field_is_the_same_as_measuring_every_volume_at_every_point(self):
        text = Before.TEXT.replace("\n[asleep.pose.Head]", self.SHAPES + "\n[asleep.pose.Head]", 1)
        loaded = quadruped(text)
        rigged, posed = asleep.rig(loaded), asleep.matrices(loaded)
        points = np.random.default_rng(7).uniform((-3.0, -1.0, -4.0), (3.0, 4.0, 4.0), (120000, 3))
        for how, made, pose in (("standing", loaded, None), ("asleep", rigged, posed)):
            moves = sculpt._moves(made, pose)
            homogeneous = np.concatenate([points, np.ones((len(points), 1))], axis=1)
            total, measured = None, 0
            for index, volume in enumerate(made.volumes):
                if volume.paint:
                    continue
                d = sculpt._distance(volume, (homogeneous @ np.linalg.inv(moves[index]).T)[:, :3])
                measured += len(points) * (not volume.cut)
                if not volume.cut:
                    total = d if total is None else sculpt._melt(total, d, volume.blend)
            for index, volume in enumerate(made.volumes):
                if volume.cut:
                    d = sculpt._distance(volume, (homogeneous @ np.linalg.inv(moves[index]).T)[:, :3])
                    total = np.maximum(total, -d)
            # Near the skin, where the corners of the meshes are: everything else is far from there.
            near = np.abs(total) < 0.2
            measured, read = measured * near.sum() / len(points), 0

            def counted(shape, before, index, at, real=sculpt._Shape._joined):
                nonlocal read
                read += len(at)
                return real(shape, before, index, at)

            with self.subTest(how), mock.patch.object(sculpt, "RUN", 128), mock.patch.object(sculpt._Shape, "_joined", counted):
                np.testing.assert_allclose(sculpt.field(made, points[near], pose), total[near], rtol=0.0, atol=1e-12)
                # And it does leave them out.
                self.assertLess(read, 0.9 * measured)
            np.testing.assert_array_equal(sculpt.field(made, points, pose) < 0.0, total < 0.0)
            # To the last digit: Blender reduces a mesh otherwise when one corner moves by that, and
            # the reduced meshes of the approved creatures are the ones that are in the game.
            with self.subTest(how, digits=True):
                with mock.patch.object(sculpt, "RUN", 1 << 30):
                    together = sculpt.field(made, points, pose)
                for run in (1, 7, 128, 4096):
                    with mock.patch.object(sculpt, "RUN", run):
                        some = slice(0, 400 if run == 1 else None)
                        np.testing.assert_array_equal(sculpt.field(made, points[some], pose), together[some])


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

    def test_the_ground_is_left_out_of_the_box_of_the_grid(self):
        # A ball let half a stud into the ground.
        ball = vol("ball", a=(0.0, 0.5, 0.0))
        alone = sculpt.sculpt(fiche_of([ball]))
        made = sculpt.sculpt(fiche_of([ball, GROUND]), ground="ground")
        # The ground, 100 studs to each side, makes the grid no wider and no longer.
        self.assertEqual((made.occ.shape[0], made.occ.shape[2]), (alone.occ.shape[0], alone.occ.shape[2]))
        self.assertEqual((made.origin[0], made.origin[2]), (alone.origin[0], alone.origin[2]))
        # It starts at the ground and ends where the grid of the ball alone does.
        self.assertEqual(made.origin[1], 0.0)
        self.assertEqual(made.occ.shape[1], alone.occ.shape[1] - alone.origin[1])
        # No brick is under the ground, and over it the bricks are those of the ball.
        centres = sculpt.centres(alone)
        self.assertTrue((alone.occ & (centres[..., 1] < 0.0)).any())
        self.assertGreater(float(sculpt.centres(made)[made.occ][:, 1].min()), 0.0)
        self.assertEqual(where(made), np.round(centres[alone.occ & (centres[..., 1] > 0.0)], 4).tolist())
        # The ball rests on the ground: the lowest layer of the grid has bricks.
        self.assertTrue(made.occ[:, 0, :].any())

    def test_a_ground_that_is_not_a_volume_is_an_error(self):
        with self.assertRaises(ValueError) as caught:
            sculpt.sculpt(fiche_of([vol("ball")]), ground="ground")
        self.assertIn("ground", str(caught.exception))

    def test_with_a_ground_nothing_loose_is_taken_away(self):
        ball = vol("ball", a=(0.0, 0.5, 0.0), radii=(0.8, 0.8, 0.8))
        crumb = vol("crumb", a=(0.0, 0.2, 3.0), radii=(0.3, 0.3, 0.3))
        # Without a ground the crumb is loose and goes.
        self.assertGreater(sculpt.sculpt(fiche_of([ball, crumb])).removed, 0)
        made = sculpt.sculpt(fiche_of([ball, crumb, GROUND]), ground="ground")
        self.assertEqual(made.removed, 0)
        self.assertEqual(groups(made.occ), 2)
        on_the_ground = sculpt.sculpt(fiche_of([crumb, GROUND]), ground="ground")
        self.assertEqual(int((made.occ & (made.owner == 1)).sum()), int(on_the_ground.occ.sum()))

    def test_a_ground_with_nothing_over_it_gives_a_grid_without_bricks(self):
        made = sculpt.sculpt(fiche_of([vol("ball", a=(0.0, -3.0, 0.0)), GROUND]), ground="ground")
        self.assertGreater(made.occ.size, 0)
        self.assertFalse(made.occ.any())

    def test_the_grid_holds_a_volume_its_pose_makes_bigger(self):
        # Twice as tall about its centre, and the pose turns it too: its tall axis lies along z.
        grow = np.diag([1.0, 2.0, 1.0, 1.0])
        grow[1, 3] = -1.0
        pose = {"Body": turn_x(90.0, (0.0, 1.0, 0.0)) @ grow}
        rest, posed = sculpt.sculpt(fiche_of([vol("ball")])), sculpt.sculpt(fiche_of([vol("ball")]), pose=pose)
        self.assertAlmostEqual(posed.occ.sum() / rest.occ.sum(), 2.0, delta=0.1)
        centres = sculpt.centres(posed)[posed.occ]
        self.assertAlmostEqual(float(centres[:, 2].max() - centres[:, 2].min()), 4.0, delta=2 * posed.studs_per_brick)
        # Not one brick is cut short by the edge of the grid.
        for axis in range(3):
            edges = np.moveaxis(posed.occ, axis, 0)
            self.assertFalse(edges[0].any() or edges[-1].any())

    def test_the_origin_is_the_ground_under_the_middle(self):
        made = sculpt.sculpt(fiche_of([vol("ball")]))
        centres = sculpt.centres(made)[made.occ]
        self.assertAlmostEqual(float(centres[:, 0].mean()), 0.0, places=6)
        self.assertAlmostEqual(float(centres[:, 1].mean()), 1.0, delta=0.07)


if __name__ == "__main__":
    unittest.main()
