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

    def test_one_stud_tile_covers_one_brick(self):
        # Half-stud bricks: the top of 2 x 2 of them spans two tiles each way, not one.
        cells = {(x, 0, z): (0, 0) for x in range(2) for z in range(2)}
        built = mesh.build(grid_of(cells, studs_per_brick=0.5))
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


def edges_of(built: mesh.Mesh) -> dict[tuple, int]:
    """How many triangles use each edge, with the vertices welded by position."""
    points = [tuple(np.round(p, 4).tolist()) for p in built.positions]
    uses: dict[tuple, int] = {}
    for a, b, c in built.triangles:
        for one, other in ((a, b), (b, c), (c, a)):
            edge = tuple(sorted((points[one], points[other])))
            uses[edge] = uses.get(edge, 0) + 1
    return uses


def volume_of(built: mesh.Mesh) -> float:
    """The volume the triangles enclose; negative when they face inwards."""
    a, b, c = (built.positions[built.triangles[:, i]].astype(np.float64) for i in range(3))
    return float(np.einsum("ij,ij->i", a, np.cross(b, c)).sum() / 6.0)


def area_of(built: mesh.Mesh) -> float:
    a, b, c = (built.positions[built.triangles[:, i]].astype(np.float64) for i in range(3))
    return float(np.linalg.norm(np.cross(b - a, c - a), axis=1).sum() / 2.0)


def exposed_faces(occ: np.ndarray) -> int:
    """The faces of bricks that touch no other brick, counted one cell at a time."""
    padded = np.pad(occ, 1)
    count = 0
    for axis in range(3):
        for shift in (1, -1):
            count += int((padded & ~np.roll(padded, shift, axis=axis)).sum())
    return count


class Shape(unittest.TestCase):
    def test_one_brick_sits_where_its_cell_is(self):
        built = mesh.build(grid_of({(1, 2, 3): (0, 0)}, studs_per_brick=0.5))
        self.assertEqual(built.positions.min(axis=0).tolist(), [0.5, 1.0, 1.5])
        self.assertEqual(built.positions.max(axis=0).tolist(), [1.0, 1.5, 2.0])

    def test_a_brick_encloses_its_own_volume_facing_out(self):
        built = mesh.build(grid_of({(0, 0, 0): (0, 0)}, studs_per_brick=2.0))
        self.assertAlmostEqual(volume_of(built), 8.0)

    def test_an_l_of_bricks_is_closed_and_has_its_volume(self):
        cells = {(0, 0, 0): (0, 0), (1, 0, 0): (0, 0), (1, 1, 0): (1, 0), (1, 1, 1): (0, 0)}
        built = mesh.build(grid_of(cells))
        self.assertAlmostEqual(volume_of(built), 4.0)
        self.assertAlmostEqual(area_of(built), 18.0)

    def test_one_brick_welds_into_a_closed_box(self):
        uses = edges_of(mesh.build(grid_of({(0, 0, 0): (0, 0)})))
        self.assertEqual(len(uses), 18)
        self.assertEqual(set(uses.values()), {2})

    def test_the_rectangles_cover_every_exposed_face_once(self):
        # Random lumps: the merged rectangles must add up to the faces counted cell by cell.
        for seed in range(20):
            rng = np.random.default_rng(seed)
            shape = (5, 4, 6)
            occ = rng.random(shape) < 0.55
            if not occ.any():
                continue
            cells = {
                tuple(int(i) for i in at): (int(rng.integers(0, 2)), 0)
                for at in np.argwhere(occ)
            }
            built = mesh.build(grid_of(cells, shape=shape))
            self.assertAlmostEqual(area_of(built), float(exposed_faces(occ)), msg=f"seed {seed}")
            self.assertAlmostEqual(volume_of(built), float(occ.sum()), msg=f"seed {seed}")


if __name__ == "__main__":
    unittest.main()
