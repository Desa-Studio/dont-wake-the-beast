import dataclasses
import unittest

import numpy as np

from gen import bones, mesh
from gen.fiche import Bone

from .helpers import fiche_of, grid_from, quadruped, vol


def by_name(pieces):
    return {piece.name: piece for piece in pieces}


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
        fiche = dataclasses.replace(quadruped(), joint_overlap=0)
        grid, _ = grid_from(fiche)
        head = by_name(bones.pieces(fiche, grid))["Head"]
        index = fiche.bone_index("Head")
        from_origin = mesh.build(grid, bone=index).positions
        self.assertEqual(head.pivot, fiche.bones[index].pivot)
        self.assertTrue(np.allclose(head.mesh.positions + np.asarray(head.pivot), from_origin, atol=1e-5))

    def test_a_child_piece_repeats_one_layer_of_its_parent(self):
        fiche = quadruped()
        grid, _ = grid_from(fiche)
        joined = by_name(bones.pieces(fiche, grid))
        apart = by_name(bones.pieces(dataclasses.replace(fiche, joint_overlap=0), grid))
        self.assertGreater(joined["Head"].bricks, apart["Head"].bricks)
        self.assertGreater(joined["LegFL"].bricks, apart["LegFL"].bricks)
        self.assertEqual(joined["Body"].bricks, apart["Body"].bricks)

    def test_overlap_zero_gives_disjoint_pieces(self):
        fiche = dataclasses.replace(quadruped(), joint_overlap=0)
        grid, _ = grid_from(fiche)
        self.assertEqual(sum(piece.bricks for piece in bones.pieces(fiche, grid)), int(grid.occ.sum()))

    def test_a_bone_without_bricks_is_named(self):
        fiche = fiche_of(
            [vol("ball")],
            bones=(Bone("Body", None, (0.0, 1.0, 0.0), False), Bone("Tail", "Body", (0.0, 1.0, 1.0), False)),
        )
        grid, _ = grid_from(fiche)
        with self.assertRaises(mesh.EmptyPiece) as raised:
            bones.pieces(fiche, grid)
        self.assertIn("Tail", str(raised.exception))

    def test_a_glow_bone_gives_a_glow_piece_that_repeats_nothing(self):
        fiche = fiche_of(
            [vol("ball"), vol("ember", bone="Ember", a=(0.0, 2.0, 0.0), radii=(0.3, 0.3, 0.3), material="spark")],
            bones=(Bone("Body", None, (0.0, 1.0, 0.0), False), Bone("Ember", "Body", (0.0, 2.0, 0.0), True)),
        )
        grid, _ = grid_from(fiche)
        ember = by_name(bones.pieces(fiche, grid))["Ember"]
        self.assertTrue(ember.glow)
        self.assertEqual(ember.bricks, int((grid.occ & (grid.bone == 1)).sum()))


if __name__ == "__main__":
    unittest.main()
