"""Stand-ins for what the game draws in its own way: only the sheets have them."""

from __future__ import annotations

from ..piece import Piece
from ..stage import HALF
from ..voxels import Grid

CONCEPT = "specs/003-mapa-voxel/concepto"


def player(color: str):
    def build() -> Grid:
        grid = Grid((-2, 0, -1), (2, 5, 1), cell=0.5)
        grid.put(grid.box((0, 0), 0, (2, 2, 1)), "#2b3f6b")
        grid.put(grid.box((0, 0), 2, (4, 2, 1)), "#ffcc33")
        grid.put(grid.box((0, 0), 2, (2, 2, 1)), color)
        grid.put(grid.box((0, 0), 4, (1, 1, 1)), "#ffcc33")
        return grid

    return build


def beast(body: str, face: str, horn: str):
    """A beast asleep, about as big as the common one."""

    def build() -> Grid:
        grid = Grid((-5, 0, -7), (5, 8, 7), cell=0.5)
        grid.put(grid.ball((0, 2, 1), (4, 4, 5)), body)
        grid.put(grid.ball((0, 1.6, -3.6), (2.6, 2.4, 2.8)), face)
        for hand in (-1, 1):
            grid.put(grid.limb((hand * 1.4, 3.4, -3.4), (hand * 2.4, 5.6, -3), 0.8, 0.4), horn)
        grid.put(grid.ball((0, 5.4, 1), (1, 1.6, 3.6)), horn)
        return grid

    return build


def holes(near: float, far: float, rows: int, hole: str, rim: str):
    """Rows of potholes, as Rules/SpawnRules lays them."""

    def build() -> Grid:
        grid = Grid((-HALF, 0, far - 4), (HALF, 1, near + 4), cell=0.5)
        for row in range(rows):
            z = near + (far - near) * row / max(rows - 1, 1)
            across = abs((grid.X + HALF + (0 if row % 2 else 8)) % 16 - 8)
            low = grid.Y < 0.5
            grid.put((across < 6) & (abs(grid.Z - z) < 3) & low, rim)
            grid.put((across < 5) & (abs(grid.Z - z) < 2) & low, hole)
        return grid

    return build


def players(prefix: str) -> tuple[Piece, ...]:
    colors = ("#3f8fe8", "#e5484d", "#57c04a")
    return tuple(Piece(f"{prefix}Player{i}", "small", "base", player(c)) for i, c in enumerate(colors))


def beasts(prefix: str, looks) -> tuple[Piece, ...]:
    """Four species from the commonest to the rarest: (body, face, horn) of each."""
    return tuple(Piece(f"{prefix}Beast{i}", "small", "base", beast(*look)) for i, look in enumerate(looks))


def sleepers(prefix: str, layout) -> list[dict]:
    """Where some beasts of the stage of `layout` would sleep: free ground of the field."""
    found = []
    bands = ((5, 0.2, 0.4, 1), (3, 0.42, 0.6, 1.2), (2, 0.62, 0.8, 1.5), (1, 0.84, 0.93, 1.9))
    for species, (count, low, high, scale) in enumerate(bands):
        for _ in range(count):
            for _ in range(60):
                x, z = layout.rng.uniform(-68, 68), -400 * layout.rng.uniform(low, high)
                if layout.is_free(x, z, 9):
                    break
            layout.keep(x, z, 9)
            turn = int(layout.rng.integers(4))
            found.append({"mesh": f"{prefix}Beast{species}", "at": (x, 0, z), "turn": turn, "scale": scale})
    return found
