import unittest

import numpy as np

from gen import bones, mesh, smooth
from gen.grid import Grid

from .helpers import fiche_of, grid_from, vol

CENTRE = np.asarray((0.0, 1.0, 0.0))


def ball():
    """A ball of radius 1 about CENTRE, in cells of an eighth of a stud: the fiche and its grid."""
    fiche = fiche_of([vol("ball")])
    grid, _ = grid_from(fiche)
    return fiche, grid


def half(grid: Grid) -> tuple[np.ndarray, float]:
    """The cells of a grid up to three cells past x = 0, and the x of that cut, in studs."""
    mask = grid.occ.copy()
    mask[int(grid.origin[0]) + 3 :] = False
    return mask, 3 * grid.studs_per_brick


def edges_of(triangles: np.ndarray) -> np.ndarray:
    """Every edge of every triangle, as it runs round it: an array (3 m, 2) of vertices."""
    return np.concatenate([triangles[:, [0, 1]], triangles[:, [1, 2]], triangles[:, [2, 0]]]).astype(np.int64)


def faces_to_an_edge(triangles: np.ndarray) -> np.ndarray:
    """How many triangles use each edge of a mesh, whichever way they run along it."""
    _, uses = np.unique(np.sort(edges_of(triangles), axis=1), axis=0, return_counts=True)
    return uses


def grid_edges_of_four_faces(made: smooth.Shell) -> int:
    """How many edges, told by where they are and not by their vertices, four triangles use."""
    _, point_of = np.unique(made.positions, axis=0, return_inverse=True)
    return int((faces_to_an_edge(point_of.reshape(-1)[made.triangles]) == 4).sum())


def cells(*full: tuple[int, int, int], shape=(4, 4, 4)) -> tuple[Grid, np.ndarray]:
    """A grid of cells of one stud with the cells of `full` in it, and nothing else."""
    occ = np.zeros(shape, dtype=bool)
    for cell in full:
        occ[cell] = True
    blank = np.zeros(shape, dtype=np.uint8)
    return Grid(occ, blank, blank, ((200, 40, 40),), ("Body",), 1.0, (0.0, 0.0, 0.0)), occ


def volume_of(made: smooth.Shell) -> float:
    """The volume the triangles enclose; negative when they face inwards."""
    a, b, c = (made.positions[made.triangles[:, i]].astype(np.float64) for i in range(3))
    return float(np.einsum("ij,ij->i", a, np.cross(b, c)).sum() / 6.0)


def exposed(cells: np.ndarray, among: np.ndarray) -> int:
    """How many faces of `cells` look at a cell that is not one of `among`."""
    padded = np.pad(among, 1)
    count = 0
    for axis in range(3):
        for shift in (1, -1):
            beyond = np.roll(padded, shift, axis=axis)[1:-1, 1:-1, 1:-1]
            count += int((cells & ~beyond).sum())
    return count


class Blocks(unittest.TestCase):
    def test_one_cell_is_a_closed_box_where_the_cell_is(self):
        occ = np.zeros((4, 4, 4), dtype=bool)
        occ[1, 2, 3] = True
        blank = np.zeros(occ.shape, dtype=np.uint8)
        grid = Grid(occ, blank, blank, ((200, 40, 40),), ("Body",), 0.5, (0.0, 0.0, 0.0))
        made = smooth.blocks(grid, occ)
        self.assertEqual((len(made.positions), len(made.triangles)), (8, 12))
        self.assertEqual(made.positions.min(axis=0).tolist(), [0.5, 1.0, 1.5])
        self.assertEqual(made.positions.max(axis=0).tolist(), [1.0, 1.5, 2.0])
        self.assertAlmostEqual(volume_of(made), 0.125)
        self.assertTrue(made.outer.all())

    def assert_closed(self, made: smooth.Shell, mask: np.ndarray):
        """Two faces to every edge, one each way; and the cells are all there, where they were."""
        self.assertTrue((faces_to_an_edge(made.triangles) == 2).all())
        ways, there = np.unique(edges_of(made.triangles), axis=0, return_counts=True)
        self.assertTrue((there == 1).all())
        self.assertEqual({tuple(way) for way in ways.tolist()}, {tuple(way[::-1]) for way in ways.tolist()})
        self.assertEqual(len(made.triangles), 2 * exposed(mask, mask))
        self.assertAlmostEqual(volume_of(made), float(mask.sum()))
        self.assertEqual(len(np.unique(made.triangles)), len(made.positions))

    def test_two_cells_that_touch_only_along_an_edge_are_two_boxes(self):
        grid, mask = cells((1, 1, 1), (2, 2, 1))
        made = smooth.blocks(grid, mask)
        self.assert_closed(made, mask)
        # The two ends of that edge are there twice, once for each cell.
        self.assertEqual(len(made.positions), 16)
        points, times = np.unique(made.positions, axis=0, return_counts=True)
        self.assertEqual(points[times == 2].tolist(), [[2.0, 2.0, 1.0], [2.0, 2.0, 2.0]])
        self.assertEqual(grid_edges_of_four_faces(made), 1)

    def test_two_cells_that_touch_only_at_a_corner_are_two_boxes(self):
        grid, mask = cells((1, 1, 1), (2, 2, 2))
        made = smooth.blocks(grid, mask)
        self.assert_closed(made, mask)
        self.assertEqual(len(made.positions), 16)

    def test_a_long_edge_between_two_bars_is_split_all_along(self):
        grid, mask = cells((1, 1, 0), (1, 1, 1), (1, 1, 2), (2, 2, 0), (2, 2, 1), (2, 2, 2))
        made = smooth.blocks(grid, mask)
        self.assert_closed(made, mask)
        self.assertEqual(len(made.positions), 32)
        self.assertEqual(grid_edges_of_four_faces(made), 3)

    def test_a_pit_that_touches_the_outside_along_an_edge_is_closed_too(self):
        # Two cells that touch along an edge, joined round both of its ends by an arch of three
        # cells: there is one body, so its vertices cannot be shared out between two.
        arch = [(1, 1), (2, 1), (2, 2)]
        grid, mask = cells((1, 1, 2), (2, 2, 2), *[(x, y, z) for x, y in arch for z in (1, 3)], shape=(4, 4, 5))
        made = smooth.blocks(grid, mask)
        self.assert_closed(made, mask)
        self.assertEqual(grid_edges_of_four_faces(made), 1)

    def test_any_cells_at_all_make_a_mesh_of_two_faces_to_every_edge(self):
        for seed in range(40):
            random = np.random.default_rng(seed)
            shape = tuple(int(n) for n in random.integers(2, 7, size=3))
            occ = random.random(shape) < random.choice([0.3, 0.5, 0.7])
            if not occ.any():
                continue
            blank = np.zeros(shape, dtype=np.uint8)
            grid = Grid(occ, blank, blank, ((200, 40, 40),), ("Body",), 1.0, (0.0, 0.0, 0.0))
            for mask in (occ, occ & (random.random(shape) < 0.6)):
                if mask.any():
                    with self.subTest(seed=seed, cells=int(mask.sum())):
                        self.assert_closed(smooth.blocks(grid, mask), mask)


class Shell(unittest.TestCase):
    def test_a_shell_is_closed(self):
        fiche, grid = ball()
        # The whole ball, half of it, and the ball with holes all through it: in the last, cells
        # touch along an edge and nowhere else.
        holed = grid.occ & (np.random.default_rng(7).random(grid.occ.shape) < 0.6)
        self.assertGreater(grid_edges_of_four_faces(smooth.blocks(grid, holed)), 100)
        for mask in (grid.occ, half(grid)[0], holed):
            made = smooth.shell(fiche, grid, mask)
            edges = edges_of(made.triangles)
            # Two faces to every edge, also where two cells touch along one and nowhere else.
            self.assertTrue((faces_to_an_edge(made.triangles) == 2).all())
            # And one runs along it one way and one the other: no face is turned over.
            ways, there = np.unique(edges, axis=0, return_counts=True)
            self.assertTrue((there == 1).all())
            self.assertEqual({tuple(way) for way in ways.tolist()}, {tuple(way[::-1]) for way in ways.tolist()})

    def test_its_faces_look_outwards(self):
        fiche, grid = ball()
        self.assertAlmostEqual(volume_of(smooth.shell(fiche, grid, grid.occ)), 4.0 / 3.0 * np.pi, delta=0.05)
        self.assertGreater(volume_of(smooth.shell(fiche, grid, half(grid)[0])), 0.0)

    def test_the_outside_lies_on_the_smooth_surface(self):
        fiche, grid = ball()
        made = smooth.shell(fiche, grid, grid.occ)
        self.assertTrue(made.outer.all())
        away = np.linalg.norm(made.positions - CENTRE, axis=1) - 1.0
        self.assertLess(float(np.abs(away).max()), 0.25 * grid.studs_per_brick)

    def test_an_inner_cut_stays_where_the_grid_put_it(self):
        fiche, grid = ball()
        mask, cut = half(grid)
        made = smooth.shell(fiche, grid, mask)
        side = grid.studs_per_brick
        # The corners that only faces of the cut use. Those of its rim are also of the skin, and
        # go with it onto the surface.
        inner = np.setdiff1d(made.triangles[~made.outer], made.triangles[made.outer])
        self.assertGreater(len(inner), 100)
        self.assertTrue((made.positions[inner, 0] == cut).all())
        on_grid = made.positions[inner] / side
        self.assertTrue(np.array_equal(on_grid, np.round(on_grid)))
        # Every face of the cut looks along +x, and no other face is of the cut.
        a, b, c = (made.positions[made.triangles[~made.outer][:, i]] for i in range(3))
        self.assertTrue((np.cross(b - a, c - a)[:, 0] > 0).all())
        self.assertEqual(int((~made.outer).sum()), 2 * (exposed(mask, mask) - exposed(mask, grid.occ)))

    def test_every_face_wears_the_colour_of_its_cell(self):
        fiche = fiche_of([vol("body"), vol("ember", a=(0.0, 1.6, 0.0), radii=(0.5, 0.5, 0.5), material="spark")])
        grid, _ = grid_from(fiche)
        palette = np.asarray(grid.palette, dtype=np.uint8)
        self.assertEqual(len(palette), 2)
        side, origin = grid.studs_per_brick, np.asarray(grid.origin)

        # The buried cells: none of their corners moves, so every face says which cell it is of.
        buried = bones._hidden(grid.occ)
        made = smooth.shell(fiche, grid, buried)
        self.assertFalse(made.outer.any())
        a, b, c = (made.positions[made.triangles[:, i]].astype(np.float64) for i in range(3))
        out = np.cross(b - a, c - a)
        out /= np.linalg.norm(out, axis=1, keepdims=True)
        # Half a cell in from the middle of the face is inside its cell.
        cell = np.floor(((a + b + c) / 3.0 - out * side / 2.0) / side + origin).astype(int)
        self.assertTrue(buried[tuple(cell.T)].all())
        self.assertTrue(np.array_equal(made.colors, palette[grid.color[tuple(cell.T)]]))
        self.assertEqual(len(np.unique(made.colors, axis=0)), 2)

        # The whole of it, with its corners moved: two triangles for every face of a cell that
        # shows, of the colour of that cell.
        made = smooth.shell(fiche, grid, grid.occ)
        for index, colour in enumerate(palette):
            wearing = int((made.colors == colour).all(axis=1).sum())
            self.assertEqual(wearing, 2 * exposed(grid.occ & (grid.color == index), grid.occ))

    def test_the_shell_of_no_cells_is_an_empty_piece(self):
        fiche, grid = ball()
        with self.assertRaises(mesh.EmptyPiece):
            smooth.shell(fiche, grid, np.zeros_like(grid.occ))
        # Cells that hold nothing are no cells either.
        with self.assertRaises(mesh.EmptyPiece):
            smooth.shell(fiche, grid, ~grid.occ)

    def test_a_pose_moves_the_surface_with_its_bone(self):
        fiche = fiche_of([vol("ball")])
        lifted = np.eye(4)
        lifted[1, 3] = 0.3
        pose = {"Body": lifted}
        grid, _ = grid_from(fiche, pose=pose)
        made = smooth.shell(fiche, grid, grid.occ, pose=pose)
        away = np.linalg.norm(made.positions - (CENTRE + (0.0, 0.3, 0.0)), axis=1) - 1.0
        self.assertLess(float(np.abs(away).max()), 0.25 * grid.studs_per_brick)

    def test_it_is_measured_in_studs_from_the_origin_of_the_fiche(self):
        fiche, grid = ball()
        made = smooth.shell(fiche, grid, grid.occ)
        self.assertEqual(made.positions.dtype, np.float32)
        self.assertEqual(made.triangles.dtype, np.uint32)
        self.assertEqual(made.colors.dtype, np.uint8)
        self.assertTrue(np.allclose(made.positions.min(axis=0), CENTRE - 1.0, atol=0.01))
        self.assertTrue(np.allclose(made.positions.max(axis=0), CENTRE + 1.0, atol=0.01))


class Area(unittest.TestCase):
    def test_the_area_is_that_of_the_outside(self):
        fiche, grid = ball()
        whole = smooth.area(smooth.shell(fiche, grid, grid.occ))
        self.assertAlmostEqual(whole, 4.0 * np.pi, delta=0.02 * 4.0 * np.pi)
        # The cap of a ball of radius 1 up to x = cut has an area of 2 pi (1 + cut): the flat
        # face of the cut adds nothing to it.
        mask, cut = half(grid)
        self.assertAlmostEqual(smooth.area(smooth.shell(fiche, grid, mask)), 2.0 * np.pi * (1.0 + cut), delta=0.3)


class AsMesh(unittest.TestCase):
    def test_every_triangle_has_its_own_corners_its_normal_and_its_colour(self):
        fiche = fiche_of([vol("body"), vol("ember", a=(0.0, 1.6, 0.0), radii=(0.5, 0.5, 0.5), material="spark")])
        grid, _ = grid_from(fiche)
        made = smooth.shell(fiche, grid, grid.occ)
        built = smooth.as_mesh(made)
        count = len(made.triangles)
        self.assertEqual(mesh.triangle_count(built), count)
        self.assertEqual(len(built.positions), 3 * count)
        self.assertEqual(built.triangles.tolist(), np.arange(3 * count).reshape(count, 3).tolist())
        self.assertTrue(np.array_equal(built.positions.reshape(count, 3, 3), made.positions[made.triangles]))
        self.assertTrue(np.array_equal(built.colors.reshape(count, 3, 3), np.repeat(made.colors[:, None], 3, axis=1)))
        self.assertFalse(built.uvs.any())
        self.assertEqual(built.uvs.shape, (3 * count, 2))
        # One normal for the three corners of a triangle: a unit, the way the triangle winds.
        normals = built.normals.reshape(count, 3, 3)
        self.assertTrue((normals == normals[:, :1]).all())
        a, b, c = (built.positions[built.triangles[:, i]].astype(np.float64) for i in range(3))
        facing = np.cross(b - a, c - a)
        flat = np.linalg.norm(facing, axis=1) < 1e-9
        self.assertTrue(np.allclose(np.linalg.norm(normals[~flat, 0], axis=1), 1.0, atol=1e-5))
        self.assertTrue((np.einsum("ij,ij->i", facing[~flat], normals[~flat, 0]) > 0).all())


if __name__ == "__main__":
    unittest.main()
