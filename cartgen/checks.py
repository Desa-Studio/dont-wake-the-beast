"""What a cart must meet before anyone uploads it."""

from __future__ import annotations

import numpy as np

from .cart import HANDS, Cart, seats
from .sheet import triangles

CEILING = 6_000
# How high over the ground a cart may stand: behind it goes the camera, and in front of it the player.
TALLEST = 4.75
# The least a sleeping beast needs clear over its seat, as a share of the room of the seat.
CLEAR = 0.6
SLACK = 0.02


def _points(shape) -> np.ndarray:
    return np.concatenate([m.points for m in (shape.mesh(), shape.mesh(True)) if m])


def _middles(shape) -> np.ndarray:
    """The middles of the faces of `shape`, where they are."""
    found = []
    for made in (shape.mesh(), shape.mesh(True)):
        if made:
            found.append(made.points.reshape(-1, 4, 3).mean(1))
    return np.concatenate(found)


def problems(cart: Cart) -> list[str]:
    found, shapes = [], cart.shapes
    counts = triangles(cart)
    worst = counts["all"] + max((n for name, n in counts.items() if name.startswith("Damage")), default=0)
    if worst > CEILING:
        found.append(f"{cart.name} has {worst} triangles, over {CEILING}")
    body = _points(shapes["Body"])
    if body[:, 1].min() < -SLACK:
        found.append(f"{cart.name} goes into the ground")
    if body[:, 1].max() > TALLEST:
        found.append(f"{cart.name} is {body[:, 1].max():.2f} studs tall, over {TALLEST}")
    for wheel in cart.wheels:
        if abs(wheel.pivot[1] - wheel.radius) > SLACK:
            found.append(f"{cart.name} has a wheel that does not roll on the ground, at {wheel.pivot}")
        rim = _points(shapes[wheel.mesh])
        if abs(np.hypot(rim[:, 1], rim[:, 2]).max() - wheel.radius) > 0.3:
            found.append(f"{cart.name}: {wheel.mesh} is not as big as it says")
    middles = _middles(shapes["Body"])
    for seat in seats(cart.index):
        half = np.array((seat.room[0], 0, seat.room[2])) / 2 * CLEAR
        low, high = np.array(seat.at) - half, np.array(seat.at) + half
        low[1], high[1] = seat.at[1] + 0.3, seat.at[1] + seat.room[1]
        if ((middles > low) & (middles < high)).all(axis=1).any():
            found.append(f"{cart.name} has something in the seat at {seat.at}")
    for name, shape in shapes.items():
        if name != "Body" and name not in cart.rims and shape.mesh(True):
            found.append(f"{cart.name}: its {name} glows, and the game only lights the body and the wheels")
    grip = _points(shapes["Grip"])
    if abs(grip[:, 0]).max() < HANDS[0] or abs(grip[:, 0]).max() > HANDS[0] + 0.5:
        found.append(f"{cart.name} has a bar that does not end at the hands")
    # The back of the player is 0.5 behind their root: the bar, between the hands, stays behind it.
    inner = grip[abs(grip[:, 0]) < 0.99]
    if inner[:, 2].min() + HANDS[2] < 0.45 - SLACK:
        found.append(f"{cart.name} has a bar inside the player")
    return found
