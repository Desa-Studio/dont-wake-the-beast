import unittest
from dataclasses import fields

import numpy as np

from gen import mesh


class Count(unittest.TestCase):
    def test_a_mesh_counts_its_triangles(self):
        corners = np.zeros((4, 3), dtype=np.float32)
        built = mesh.Mesh(
            positions=corners,
            normals=corners,
            colors=np.zeros((4, 3), dtype=np.uint8),
            triangles=np.asarray([(0, 1, 2), (0, 2, 3)], dtype=np.uint32),
        )
        self.assertEqual(mesh.triangle_count(built), 2)

    def test_a_mesh_has_no_uvs(self):
        # No image is laid over a mesh, so it does not say where one would go.
        self.assertEqual([field.name for field in fields(mesh.Mesh)], ["positions", "normals", "colors", "triangles"])

    def test_an_empty_piece_is_a_value_error(self):
        # The commands catch it by its own name; whoever catches a ValueError gets it too.
        self.assertTrue(issubclass(mesh.EmptyPiece, ValueError))


if __name__ == "__main__":
    unittest.main()
