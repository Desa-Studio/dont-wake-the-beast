import unittest

import numpy as np

from mapgen.mesher import TILE, mesh
from mapgen.voxels import Grid

RED, BLUE = "#ff0000", "#0000ff"


def bar(length, colors=(RED,), **options):
    """`length` cubes in a row, the colours one after the other."""
    grid = Grid((0, 0, 0), (length, 1, 1), **options)
    for index in range(length):
        grid.put(np.floor(grid.X) == index, colors[index % len(colors)])
    return grid


def volume(made):
    a, b, c = (made.points[made.triangles[:, k]] for k in range(3))
    return float(np.einsum("ij,ij->i", a, np.cross(b, c)).sum() / 6)


def normals(made):
    a, b, c = (made.points[made.triangles[:, k]] for k in range(3))
    turned = np.cross(b - a, c - a)
    return turned / np.linalg.norm(turned, axis=1, keepdims=True)


class Faces(unittest.TestCase):
    def test_a_cube_is_twelve_triangles(self):
        self.assertEqual(len(mesh(bar(1)).triangles), 12)

    def test_faces_of_one_colour_become_one(self):
        self.assertEqual(len(mesh(bar(5)).triangles), 12)

    def test_colours_keep_their_faces_apart(self):
        self.assertEqual(len(mesh(bar(2, (RED, BLUE))).triangles), 20)

    def test_the_mesh_is_closed_and_faces_outwards(self):
        grid = Grid((-9, -2, -9), (9, 14, 9), seed=3)
        grid.put(grid.ball((0, 5, 0), (7, 6, 5)), RED)
        grid.put(grid.box((4, 4), -2, (5, 9, 3)), BLUE)
        self.assertAlmostEqual(volume(mesh(grid)), int(grid.full.sum()), places=3)

    def test_small_cells_keep_their_size_in_studs(self):
        made = mesh(half())
        self.assertAlmostEqual(volume(made), 1.0, places=5)

    def test_colours_reach_the_corners(self):
        self.assertEqual({tuple(c) for c in mesh(bar(2, (RED, BLUE))).colors}, {(255, 0, 0), (0, 0, 255)})

    def test_an_empty_grid_has_no_mesh(self):
        self.assertIsNone(mesh(Grid((0, 0, 0), (2, 2, 2))))


def half():
    grid = Grid((0, 0, 0), (1, 1, 1), cell=0.5)
    grid.put(grid.X < 9, RED)
    return grid


class Texture(unittest.TestCase):
    def setUp(self):
        grid = Grid((-13, -3, -21), (14, 22, 19))
        grid.put(grid.X < 99, RED)
        self.made = mesh(grid)
        self.v = self.made.uvs[self.made.triangles][:, :, 1]
        self.up = normals(self.made)[:, 1] > 0.5

    def test_studs_on_the_faces_that_look_up_and_plain_cubes_on_the_rest(self):
        self.assertGreaterEqual(self.v[self.up].min(), 0.5)
        self.assertLessEqual(self.v[~self.up].max(), 0.5)

    def test_no_face_leaves_its_half(self):
        self.assertLessEqual(np.ptp(self.v, axis=1).max(), 0.5)
        self.assertGreaterEqual(self.v.min(), 0)
        self.assertLessEqual(self.v.max(), 1)

    def test_a_stud_is_a_stud_wide_and_lines_up_with_the_world(self):
        points, uvs = self.made.points, self.made.uvs
        self.assertTrue(np.allclose(uvs[self.made.triangles[self.up]][..., 0], points[self.made.triangles[self.up]][..., 0] / TILE))

    def test_a_small_cell_carries_a_whole_small_stud(self):
        made = mesh(half())
        self.assertAlmostEqual(np.ptp(made.uvs[:, 0]), 2 / TILE)


class Glow(unittest.TestCase):
    def test_what_glows_is_a_mesh_of_its_own_and_hides_what_it_touches(self):
        grid = bar(2)
        grid.put(grid.X > 1, BLUE, glow=True)
        plain, glowing = mesh(grid), mesh(grid, glow=True)
        self.assertEqual({tuple(c) for c in plain.colors}, {(255, 0, 0)})
        self.assertEqual({tuple(c) for c in glowing.colors}, {(0, 0, 255)})
        self.assertEqual(len(plain.triangles), 10)
        self.assertEqual(len(glowing.triangles), 10)

    def test_what_is_buried_loses_its_underside(self):
        self.assertEqual(len(mesh(bar(1), buried=0).triangles), 10)
        self.assertEqual(len(mesh(bar(1), buried=-1).triangles), 12)


if __name__ == "__main__":
    unittest.main()
