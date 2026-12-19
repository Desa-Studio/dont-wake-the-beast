import dataclasses
import unittest

import numpy as np

from gen import bones, mesh, smooth
from gen.fiche import Bone

from .helpers import fiche_of, grid_from, quadruped, vol


def by_name(pieces):
    return {piece.name: piece for piece in pieces}


def centres_of(grid) -> np.ndarray:
    """The centre of every cell of a grid, in studs."""
    axes = [(np.arange(grid.occ.shape[i]) + 0.5 - grid.origin[i]) * grid.studs_per_brick for i in range(3)]
    return np.stack(np.meshgrid(*axes, indexing="ij"), axis=-1)


def with_joint(fiche, bone_name: str, radius: float):
    """The fiche with a joint of `radius` studs on one of its bones."""
    changed = tuple(dataclasses.replace(bone, joint=radius) if bone.name == bone_name else bone for bone in fiche.bones)
    return dataclasses.replace(fiche, bones=changed)


class Assign(unittest.TestCase):
    def test_every_brick_goes_to_the_bone_of_its_volume(self):
        fiche = quadruped()
        grid, made = grid_from(fiche)
        expected = np.asarray([fiche.bone_index(volume.bone) for volume in fiche.volumes])[made.owner]
        self.assertTrue(np.array_equal(grid.bone[grid.occ], expected[grid.occ]))
        self.assertEqual(len(np.unique(grid.bone[grid.occ])), len(fiche.bones))


class Pieces(unittest.TestCase):
    def test_there_is_one_piece_per_bone_in_the_order_of_the_fiche(self):
        fiche = quadruped()
        grid, _ = grid_from(fiche)
        self.assertEqual([piece.name for piece in bones.pieces(fiche, grid)], [bone.name for bone in fiche.bones])

    def test_a_piece_is_measured_from_its_pivot(self):
        fiche = quadruped()
        grid, _ = grid_from(fiche)
        head = by_name(bones.pieces(fiche, grid))["Head"]
        index = fiche.bone_index("Head")
        from_origin = smooth.shell(fiche, grid, grid.bone == index).positions
        self.assertEqual(head.pivot, fiche.bones[index].pivot)
        self.assertTrue(np.allclose(head.shell.positions + np.asarray(head.pivot), from_origin, atol=1e-5))

    def test_without_joints_the_pieces_are_disjoint(self):
        fiche = quadruped()
        grid, _ = grid_from(fiche)
        self.assertEqual(sum(piece.bricks for piece in bones.pieces(fiche, grid)), int(grid.occ.sum()))

    def test_a_piece_carries_the_ball_of_its_joint(self):
        plain = quadruped()
        jointed = with_joint(plain, "Head", 0.3)
        grid, _ = grid_from(plain)
        apart, joined = by_name(bones.pieces(plain, grid)), by_name(bones.pieces(jointed, grid))
        self.assertGreater(joined["Head"].bricks, apart["Head"].bricks)
        self.assertEqual(joined["Body"].bricks, apart["Body"].bricks)
        self.assertEqual(joined["LegFL"].bricks, apart["LegFL"].bricks)
        # The ball is hidden at rest: nothing of the head sticks out farther than before.
        self.assertTrue(np.allclose(joined["Head"].shell.positions.min(axis=0), apart["Head"].shell.positions.min(axis=0)))
        # And it reaches as far behind the pivot as its radius, give or take a brick.
        behind = float(joined["Head"].shell.positions[:, 2].max())
        self.assertAlmostEqual(behind, 0.3, delta=plain.studs_per_brick)
        # The ball is a cut inside the creature: it adds no face to the skin of the piece.
        self.assertEqual(int(joined["Head"].shell.outer.sum()), int(apart["Head"].shell.outer.sum()))

    def test_a_ball_leaves_alone_the_bricks_that_glow(self):
        # An ember buried in the body, inside the ball of the head: it stays out of the head's
        # piece, which does not glow and would show it dull.
        fiche = fiche_of(
            [
                vol("body", radii=(0.9, 0.9, 0.9)),
                vol("head", bone="Head", a=(0.0, 1.0, -1.1), radii=(0.5, 0.5, 0.5)),
                vol("ember", bone="Ember", a=(0.0, 1.0, -0.4), radii=(0.15, 0.15, 0.15), material="spark"),
            ],
            bones=(
                Bone("Body", None, (0.0, 1.0, 0.0), False),
                Bone("Head", "Body", (0.0, 1.0, -0.7), False, 0.6),
                Bone("Ember", "Body", (0.0, 1.0, -0.4), True),
            ),
        )
        grid, _ = grid_from(fiche)
        ember = grid.occ & (grid.bone == 2)
        self.assertTrue(ember.any())
        head = by_name(bones.pieces(fiche, grid))["Head"]
        without = by_name(bones.pieces(dataclasses.replace(fiche, bones=(fiche.bones[0], dataclasses.replace(fiche.bones[1], joint=0.0), fiche.bones[2])), grid))["Head"]
        ball = np.linalg.norm(centres_of(grid) - np.asarray((0.0, 1.0, -0.7)), axis=-1) <= 0.6
        hidden = bones._hidden(grid.occ)
        own = grid.occ & (grid.bone == 1)
        self.assertTrue((ember & ball & hidden).any())
        self.assertEqual(head.bricks - without.bricks, int((hidden & ball & ~own & ~ember).sum()))

    def test_a_bigger_joint_takes_more_bricks(self):
        plain = quadruped()
        grid, _ = grid_from(plain)
        small = by_name(bones.pieces(with_joint(plain, "Head", 0.2), grid))["Head"].bricks
        big = by_name(bones.pieces(with_joint(plain, "Head", 0.4), grid))["Head"].bricks
        self.assertGreater(big, small)

    def test_a_bone_without_bricks_is_named(self):
        fiche = fiche_of(
            [vol("ball")],
            bones=(Bone("Body", None, (0.0, 1.0, 0.0), False), Bone("Tail", "Body", (0.0, 1.0, 1.0), False)),
        )
        grid, _ = grid_from(fiche)
        with self.assertRaises(mesh.EmptyPiece) as raised:
            bones.pieces(fiche, grid)
        self.assertIn("Tail", str(raised.exception))

    def test_a_glow_bone_gives_a_glow_piece_without_a_ball(self):
        fiche = fiche_of(
            [vol("ball"), vol("ember", bone="Ember", a=(0.0, 2.0, 0.0), radii=(0.3, 0.3, 0.3), material="spark")],
            bones=(Bone("Body", None, (0.0, 1.0, 0.0), False), Bone("Ember", "Body", (0.0, 2.0, 0.0), True, 0.5)),
        )
        grid, _ = grid_from(fiche)
        ember = by_name(bones.pieces(fiche, grid))["Ember"]
        self.assertTrue(ember.glow)
        self.assertEqual(ember.bricks, int((grid.occ & (grid.bone == 1)).sum()))


if __name__ == "__main__":
    unittest.main()
