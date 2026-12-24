"""Rickety Wagon: crooked old boards tied with rope, a lantern and a wheel that was mended."""

from __future__ import annotations

from mapgen.voxels import Grid

from ..cart import Cart, Wheel
from ..shape import Shape, fill
from .common import disc, lantern, spoked, straight_grip, whole
from .wounds import Cage, wounds

OLD, OLD_LIGHT, OLD_DARK, DEEP = "#b27a45", "#cd9a60", "#8c5a33", "#5f3d24"
NEW, ROPE, NAIL = "#f4cf86", "#eedba6", "#4d4e58"
CLOTH, CLOTH_LIGHT = "#c8473c", "#f0dcb8"
METAL, LIGHT = "#4a4148", "#ffc53d"
RADIUS = 1.5


def body() -> Shape:
    made = Shape()
    frame = made.grid((-3, 0, -4), (3, 4, 4))
    for x in (-2, 1.5):
        fill(frame, (x, 1.25, -3.75), (x + 0.5, 1.75, 3.5), DEEP)
    for z in (-2.25, 1.75):
        fill(frame, (-3, 1.25, z), (3, 1.75, z + 0.5), DEEP)
    _bed(made)
    for side in (-1, 1):
        _side(made, side)
    _ends(made)
    lantern(made, (2.75, 4.05, 3.5), METAL, LIGHT)
    return made


def _bed(made: Shape) -> None:
    """Six boards across, none as long as the next, and a new one over a hole."""
    boards = (
        (5.5, OLD, 0.1, 1.5),
        (5.0, OLD_LIGHT, -0.15, -1.2),
        (5.5, OLD_DARK, 0.0, 1.0),
        (5.0, OLD_LIGHT, 0.2, -1.8),
        (5.5, OLD, -0.1, 1.2),
        (5.0, OLD_DARK, 0.1, -0.8),
    )
    for k, (wide, color, off, yaw) in enumerate(boards):
        made.board((wide, 0.25, 1.0), color, (off, 1.875, -2.95 + k * 1.18), (0, yaw, 0))
    made.board((3.5, 0.25, 0.5), NEW, (0.55, 1.93, 0.55), (0, 34, 0))
    for x, z in ((-0.55, 1.3), (1.65, -0.2)):
        made.board((0.25, 0.25, 0.25), NAIL, (x, 1.98, z), (0, 34, 0))


def _side(made: Shape, side: int) -> None:
    """Posts that lean each its own way with two rails across them, and what holds them together."""
    leans = (6, -5, 9, -3, 4) if side < 0 else (-4, 7, -8, 5, -7)
    talls = (2.0, 1.75, 2.25, 1.5, 2.25) if side < 0 else (2.25, 1.5, 2.0, 2.25, 2.0)
    for k, (lean, tall) in enumerate(zip(leans, talls)):
        color = (OLD_DARK, OLD, OLD_DARK, NEW if side > 0 else OLD, OLD_DARK)[k]
        made.board((0.25, tall, 0.5), color, (side * 2.8, 1.5 + tall / 2, -3.05 + k * 1.5), (lean, 0, -side * 6))
    made.board((0.25, 0.5, 6.75), OLD_LIGHT, (side * 2.98, 2.35, 0.05), (1.6 * side, 0, 0))
    if side < 0:
        made.board((0.25, 0.5, 7.0), OLD, (-3.05, 3.05, 0), (-2.2, 0, 0))
        _patch(made)
        return
    # The upper rail of this side broke once: two halves tied with rope.
    made.board((0.25, 0.5, 4.0), OLD, (3.06, 3.12, -1.65), (-4, 0, 0))
    made.board((0.25, 0.5, 3.75), OLD_DARK, (3.12, 3.02, 1.7), (5, 0, 0))
    for z in (-0.15, 0.3):
        made.board((0.5, 0.75, 0.25), ROPE, (3.08, 3.2, z), (z * 14, 0, 0))


def _patch(made: Shape) -> None:
    """A piece of cloth nailed on the left side."""
    cloth = Grid((0, 0, 0), (0.25, 1.25, 1.75), 0.25)
    fill(cloth, (0, 0, 0), (0.25, 1.25, 1.75), CLOTH)
    for y, z in ((0.25, 0.25), (0.75, 0.75), (0.25, 1.25)):
        fill(cloth, (0, y, z), (0.25, y + 0.25, z + 0.25), CLOTH_LIGHT)
    made.lay(cloth, (-3.2, 2.7, 1.35), (7, 0, 0))


def _ends(made: Shape) -> None:
    """The front board, low so that the player shows, and the tailgate."""
    made.board((5.25, 0.5, 0.25), OLD_LIGHT, (0, 2.2, -3.55), (0, 0, 2.5))
    made.board((4.75, 0.25, 0.25), OLD_DARK, (0.1, 2.68, -3.5), (0, 0, -2))
    made.board((5.5, 0.5, 0.25), OLD, (0, 2.25, 3.6), (0, 0, -2))
    made.board((5.75, 0.5, 0.25), OLD_LIGHT, (-0.1, 2.95, 3.66), (0, 0, 3))
    for x, lean in ((-1.4, 5), (0.2, -4), (1.6, 7)):
        made.board((0.5, 1.75, 0.25), OLD_DARK, (x, 2.5, 3.48), (0, 0, lean))
    made.board((0.5, 2.75, 0.5), DEEP, (2.8, 3.0, 3.5), (0, 0, -3))


def tongue() -> Shape:
    made = Shape()
    made.board((0.5, 0.5, 4.5), OLD_DARK, (0, 0, -2.05), (0, 0, 0))
    made.board((0.75, 0.75, 0.5), ROPE, (0, 0, -2.4), (0, 0, 8))
    made.board((1.25, 0.25, 0.75), DEEP, (0, 0, -0.2))
    return made


def wheel() -> Shape:
    return spoked(RADIUS, (OLD, OLD_DARK), OLD_LIGHT, DEEP, spokes=4, broad=0.26, band=0.5)


def mended() -> Shape:
    """Boards where the spokes were, and a light one nailed across its face."""
    grid = disc(RADIUS, 1.0)
    far = (grid.Y**2 + grid.Z**2) ** 0.5
    for k, color in enumerate((OLD_DARK, OLD, OLD_LIGHT, OLD_DARK, OLD_LIGHT, OLD)):
        low = -RADIUS + k * 0.5
        grid.put((abs(grid.X) < 0.25) & (far < RADIUS) & (grid.Z > low) & (grid.Z < low + 0.5), color)
    grid.put(far < 0.36, DEEP)
    made = Shape()
    made.add(whole(grid))
    for x in (-0.36, 0.36):
        made.board((0.25, 0.5, 2.75), NEW, (x, 0, 0), (38, 0, 0))
        for y in (-0.55, 0.55):
            made.board((0.25, 0.25, 0.25), NAIL, (x * 1.25, y * 1.3, -y * 1.66), (38, 0, 0))
    return made


CART = Cart(
    1,
    "Rickety Wagon",
    body,
    tongue,
    lambda: straight_grip(OLD_DARK, ROPE, ROPE),
    {"Wheel": wheel, "Mended": mended},
    (
        Wheel("Wheel", (-3.4, RADIUS, -2), RADIUS),
        Wheel("Wheel", (3.4, RADIUS, -2), RADIUS),
        Wheel("Wheel", (-3.4, RADIUS, 2), RADIUS),
        Wheel("Mended", (3.4, RADIUS, 2), RADIUS),
    ),
    wounds(Cage(3.82, 1.9, 3.2, 2.75, 3.1, 3.3, 3.5, OLD, NEW)),
)
