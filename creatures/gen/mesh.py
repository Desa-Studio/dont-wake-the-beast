"""What a mesh is: flat arrays of corners and the triangles between them."""

from __future__ import annotations

from dataclasses import dataclass

import numpy as np


class EmptyPiece(ValueError):
    pass


@dataclass(frozen=True)
class Mesh:
    positions: np.ndarray  # (n, 3) float32, studs from the grid's origin
    normals: np.ndarray  # (n, 3) float32
    colors: np.ndarray  # (n, 3) uint8
    uvs: np.ndarray  # (n, 2) float32, bricks along the face, so one brick is one stud tile
    triangles: np.ndarray  # (m, 3) uint32


def triangle_count(mesh: Mesh) -> int:
    return int(len(mesh.triangles))
