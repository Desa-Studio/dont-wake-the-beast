import unittest

import numpy as np

from gen import mesh
from gen.grid import Grid

RED = (200, 40, 40)
BLUE = (40, 40, 200)


def grid_of(cells, bones=("Body",), studs_per_brick=1.0, shape=(4, 4, 4)) -> Grid:
    """A grid from {(x, y, z): (color index, bone index)}."""
    occ = np.zeros(shape, dtype=bool)
    color = np.zeros(shape, dtype=np.uint8)
    bone = np.zeros(shape, dtype=np.uint8)
    for at, (c, b) in cells.items():
        occ[at] = True
        color[at] = c
        bone[at] = b
    return Grid(
        occ=occ,
        color=color,
        bone=bone,
        palette=(RED, BLUE),
        bones=tuple(bones),
        studs_per_brick=studs_per_brick,
        origin=(0.0, 0.0, 0.0),
    )


class Build(unittest.TestCase):
    def test_one_brick_is_a_closed_box(self):
        built = mesh.build(grid_of({(0, 0, 0): (0, 0)}))
        self.assertEqual(mesh.triangle_count(built), 12)
        self.assertEqual(len(built.positions), 24)

    def test_two_bricks_of_one_color_merge(self):
        built = mesh.build(grid_of({(0, 0, 0): (0, 0), (1, 0, 0): (0, 0)}))
        self.assertEqual(mesh.triangle_count(built), 12)

    def test_two_colors_do_not_merge(self):
        built = mesh.build(grid_of({(0, 0, 0): (0, 0), (1, 0, 0): (1, 0)}))
        self.assertEqual(mesh.triangle_count(built), 20)

    def test_a_bone_mesh_is_closed(self):
        grid = grid_of({(0, 0, 0): (0, 0), (0, 1, 0): (0, 1)}, bones=("Body", "Head"))
        self.assertEqual(mesh.triangle_count(mesh.build(grid, bone=1)), 12)
        self.assertEqual(mesh.triangle_count(mesh.build(grid)), 12)

    def test_positions_are_in_studs(self):
        cells = {(0, 0, 0): (0, 0), (1, 0, 0): (0, 0)}
        built = mesh.build(grid_of(cells, studs_per_brick=0.5))
        width = built.positions[:, 0].max() - built.positions[:, 0].min()
        self.assertAlmostEqual(float(width), 1.0)

    def test_uvs_follow_the_stud_grid(self):
        cells = {(x, 0, z): (0, 0) for x in range(2) for z in range(2)}
        built = mesh.build(grid_of(cells))
        top = np.isclose(built.normals[:, 1], 1.0)
        span = built.uvs[top].max(axis=0) - built.uvs[top].min(axis=0)
        self.assertEqual(span.tolist(), [2.0, 2.0])

    def test_triangles_wind_with_their_normal(self):
        built = mesh.build(grid_of({(1, 1, 1): (0, 0), (2, 1, 1): (1, 0)}))
        a, b, c = (built.positions[built.triangles[:, i]] for i in range(3))
        facing = np.cross(b - a, c - a)
        along = np.einsum("ij,ij->i", facing, built.normals[built.triangles[:, 0]])
        self.assertTrue((along > 0).all())

    def test_a_bone_without_bricks_is_named(self):
        grid = grid_of({(0, 0, 0): (0, 0)}, bones=("Body", "LegFL"))
        with self.assertRaises(mesh.EmptyPiece) as raised:
            mesh.build(grid, bone=1)
        self.assertIn("LegFL", str(raised.exception))


if __name__ == "__main__":
    unittest.main()
