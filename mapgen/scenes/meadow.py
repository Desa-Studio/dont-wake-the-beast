"""Meadow put together: its giant to the west, the ribs over the path, a skull by the east wall."""

from __future__ import annotations

from ..pieces import meadow
from ..piece import Piece
from ..stage import LIFT, Layout, ground_at, shifted, way
from .common import beasts, holes, players, sleepers

HAZE = ("#bfe3fb", 170, 560, 0.55)
LIGHT = {"power": 3.6, "color": (1, 0.94, 0.84), "turn": (44, 18, -30), "sky": ("#d9efff", "#4fa8f0"), "air": 0.9}
LOOKS = (
    ("#c9a27c", "#f0d9b8", "#8a5f3a"),
    ("#8bc34a", "#d8f0a8", "#fff0a0"),
    ("#6a4b35", "#8a6548", "#ff9130"),
    ("#4a5fae", "#6b80cc", "#ffe14a"),
)
STAND_INS = (
    Piece("MeadowHoles", "giant", "base", holes(-8, -72, 8, "#4a3222", "#d8bf88")),
    *players("Meadow"),
    *beasts("Meadow", LOOKS),
)
FLOWERS = ("FlowersYellow", "FlowersWhite", "FlowersPink", "FlowersViolet", "GrassTufts", "GrassTufts")


def _big(layout: Layout) -> None:
    """What has its place, and the ground each keeps."""
    x, y, z = meadow.BULL_AT
    layout.put("Bull", x, z, y)
    for z in (-150, -161, -172):
        x = round(float(way(z)))
        layout.put("MammothRibs", x, z)
        layout.keep(x - 20, z, 5)
        layout.keep(x + 20, z, 5)
    layout.put("MammothSkull", 70, -246, room=34)
    layout.keep(68, -206, 24)
    for x, z in ((82, -300), (84, -108), (-83, -352)):
        layout.put("EggNest", x, z, room=13)
    for x, z, mesh, turn in ((-86, -176, "MossRockA", 0), (86, -340, "MossRockB", 1), (-88, -92, "MossRockB", 2), (88, -100, "MossRockA", 2)):
        layout.put(mesh, x, z, turn=turn, room=11)
    for x, z, mesh in ((-84, -112, "OakA"), (88, -156, "OakC"), (86, -376, "OakB"), (-88, -138, "OakB"), (-86, -384, "OakC")):
        layout.put(mesh, x, z, room=8)
    for x, z, turn in ((-84, -214, 1), (82, -186, 0), (84, -268, 1), (-82, -320, 1)):
        layout.put("MossLog", x, z, turn=turn, room=8)
    for x, z, turn in ((-86, -300, 0), (84, -78, 1), (-84, -40, 2), (86, -206, 3), (84, -392, 0)):
        layout.put("BigMushrooms", x, z, turn=turn, room=8)
    layout.keep(-58, -292, 22)
    # Past the rows of potholes of the first stretch (Config/Biomes): a post may not stand in a hole.
    for index, z in enumerate((-82, -140, -216, -308, -372)):
        hand = 1 if index % 2 else -1
        layout.put("Lantern", float(way(z)) + 12 * hand, z, turn=0 if hand < 0 else 2, room=4)


def _layout() -> Layout:
    layout = Layout(12)
    for name in ("MeadowFloorNear", "MeadowFloorFar"):
        layout.put(name, 0, 0, LIFT - 0)
    for name in ("MeadowSideWest", "MeadowSideEast"):
        layout.put(name, 0, 0)
    _big(layout)
    layout.scatter(12, ("RedMushrooms",), 4, dry=meadow.is_dry)
    layout.scatter(100, FLOWERS, 5.5, off_path=8, dry=meadow.is_dry)
    for x, y, z, mesh, turn in (
        (-190, 150, 20, "CloudA", 0), (120, 170, -60, "CloudB", 1), (-60, 185, -210, "CloudB", 0),
        (170, 160, -300, "CloudA", 2), (-170, 175, -420, "CloudA", 0), (60, 190, -520, "CloudB", 0),
    ):  # fmt: skip
        layout.put(mesh, x, z, y, turn)
    ground = {hand: ground_at(meadow.slope(hand > 0)) for hand in (-1, 1)}
    layout.forest(
        ("OakA", "OakB", "OakC", "Pine", "BerryBush"),
        (0.2, 0.2, 0.18, 0.3, 0.12),
        ground,
        58,
        along=(-396, meadow.SLOPE_FROM - 6),
        skip=((-240, -100, -296, -172),),
    )
    return layout


def landmarks() -> list[dict]:
    return shifted(_layout().places, "meadow")


def scene() -> tuple[list[dict], list[dict]]:
    layout = _layout()
    layout.places += sleepers("Meadow", layout)
    layout.put("GateMeadow", 0, -3)
    layout.put("GateSwamp", 0, -403)
    layout.put("MeadowHoles", 0, 0, LIFT)
    for name in ("HillWest", "HillEast"):
        layout.places.append({"mesh": name, "at": (0, 0, 60), "turn": 0})
    for index, (x, z) in enumerate(((-6, -78), (20, -128), (4, -200))):
        layout.put(f"MeadowPlayer{index}", x, z)
    shots = [
        {"name": "05-meadow", "title": "Meadow", "eye": (4, 24, -62), "to": (-4, 10, -230), "lens": 23},
        {"name": "06-meadow-desde-arriba", "title": "Meadow desde arriba", "eye": (90, 74, -120), "to": (-76, 0, -262), "lens": 26},
        {"name": "meadow-craneo", "title": "El cráneo de mamut", "eye": (6, 22, -150), "to": (84, 14, -246), "lens": 26},
        {"name": "meadow-vuelta", "title": "De vuelta a casa", "eye": (0, 16, -392), "to": (0, 10, -200), "lens": 23},
    ]
    return layout.places, shots
