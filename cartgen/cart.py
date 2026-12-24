"""What a cart is: its meshes, its wheels, and the frame of the game it must fit.

A cart is modelled standing on the ground: x to its right, y = 0 on the ground, z = 0 in the middle of the
server's body and its front towards the smaller z. `luau.py` moves it to the middle of that body.
"""

from __future__ import annotations

import math
from dataclasses import dataclass
from functools import cached_property
from typing import Callable

from .shape import Shape

# As in Config/CartLooks, Config/Carts and Services/Carts/Rig; tests/test_frame.py compares them.
SIZES = ((5, 1.2, 7), (5.5, 1.2, 8), (6, 1.4, 9), (6.5, 1.4, 10), (7, 1.6, 11))
SLOTS = (2, 3, 4, 5, 6)
FLOOR_RISE, STEP_RISE = 0.8, 0.3
SEAT_SPILL, SEAT_HEIGHT = 1.25, 2.6
HITCH_LENGTH, HITCH_HEIGHT, ROOT_HITCH = 4, 0.2, (0, -1.2, 0.6)
# Where the hands of the player are from their root (decision D11), and how high that root rides.
HANDS, ROOT_HEIGHT = (1.25, -0.4, 0.6), 3.0


@dataclass(frozen=True)
class Seat:
    at: tuple[float, float, float]
    room: tuple[float, float, float]


@dataclass(frozen=True)
class Wheel:
    mesh: str
    pivot: tuple[float, float, float]
    radius: float


@dataclass(frozen=True)
class Cart:
    index: int  # its number in Config/Carts, from 1
    name: str
    body: Callable[[], Shape]
    tongue: Callable[[], Shape]  # from its hitch, at the origin, towards the smaller z
    grip: Callable[[], Shape]  # round the middle of the two hands
    rims: dict[str, Callable[[], Shape]]  # the meshes of its wheels, each round its axle
    wheels: tuple[Wheel, ...]
    damage: tuple[Callable[[], Shape], ...] = ()

    @property
    def size(self) -> tuple[float, float, float]:
        return SIZES[self.index - 1]

    @property
    def key(self) -> str:
        return self.name.replace(" ", "")

    @cached_property
    def shapes(self) -> dict[str, Shape]:
        """Every mesh of the cart, by the name it is uploaded with."""
        found = {"Body": self.body(), "Tongue": self.tongue(), "Grip": self.grip()}
        found |= {name: make() for name, make in self.rims.items()}
        found |= {f"Damage{i}": make() for i, make in enumerate(self.damage, 1)}
        return found


def rows(index: int) -> list[tuple[float, float, float]]:
    """The floor of each row of seats of a cart, front first: where it begins, where it ends and how high
    over the ground it is (Rules/CartSeats)."""
    (_, high, long), count = SIZES[index - 1], math.ceil(SLOTS[index - 1] / 2)
    deep = long / count
    return [
        (-long / 2 + k * deep, -long / 2 + (k + 1) * deep, high + FLOOR_RISE + (count - 1 - k) * STEP_RISE)
        for k in range(count)
    ]


def seats(index: int) -> list[Seat]:
    wide, slots, found = SIZES[index - 1][0] / 2, SLOTS[index - 1], []
    floors = rows(index)
    for row, (near, far, floor) in enumerate(floors):
        count = slots - 2 * (len(floors) - 1) if row == 0 else 2
        for column in range(count):
            at = ((column + 1 - (count + 1) / 2) * wide, floor, (near + far) / 2)
            found.append(Seat(at, (wide * SEAT_SPILL, SEAT_HEIGHT, (far - near) * SEAT_SPILL)))
    return found
