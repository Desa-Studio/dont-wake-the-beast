"""The carts, in the order of Config/Carts."""

from __future__ import annotations

from . import barge, farm, iron, neon, rickety

CARTS = (rickety.CART, farm.CART, iron.CART, neon.CART, barge.CART)


def named(index: int):
    for cart in CARTS:
        if cart.index == index:
            return cart
    raise KeyError(f"there is no cart {index}")
