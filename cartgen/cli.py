"""The orders. See README.md."""

from __future__ import annotations

import argparse
import os
import shutil
import sys
from pathlib import Path

from . import luau
from .carts import CARTS, named
from .checks import problems
from .sheet import lineup, sheet, triangles


def _work() -> Path:
    """The folder of what is heavy: the one CARTGEN_OUT names, or `cartgen/out`, which git ignores."""
    return Path(os.environ.get("CARTGEN_OUT") or Path(__file__).resolve().parent / "out")


def main(arguments: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(prog="cartgen")
    orders = parser.add_subparsers(dest="order", required=True)
    for order in ("check", "sheet", "approve", "export"):
        made = orders.add_parser(order)
        made.add_argument("carts", nargs="*", type=int)
        made.add_argument("--damage", type=int, default=0)
    kept = orders.add_parser("ids")
    kept.add_argument("cart", type=int)
    kept.add_argument("model")
    orders.add_parser("lineup")
    orders.add_parser("luau")
    given, failed = parser.parse_args(arguments), 0
    if given.order == "luau":
        print(*luau.write_modules(CARTS), sep="\n")
        return 0
    if given.order == "lineup":
        print(lineup(CARTS, _work() / "all"))
        return 0
    if given.order == "ids":
        wrong = luau.keep_ids(named(given.cart), given.model, sys.stdin.read())
        print(*wrong, sep="\n")
        return 1 if wrong else 0
    for cart in [named(k) for k in given.carts] or CARTS:
        folder = _work() / cart.key
        print(cart.name, triangles(cart))
        for problem in problems(cart):
            print(f"  {problem}")
            failed = 1
        if given.order == "sheet":
            print(sheet(cart, folder, given.damage))
        elif failed:
            continue
        elif given.order == "approve":
            kept_at = luau.APPROVED / cart.key
            kept_at.mkdir(parents=True, exist_ok=True)
            for file in folder.glob("*.jpg"):
                shutil.copy(file, kept_at / file.name)
        elif given.order == "export":
            print(luau.write_file(cart, folder) or "nothing to upload")
    return failed
