"""The Luau modules the game reads: one of data per creature, and their index."""

from __future__ import annotations

from typing import Mapping, Sequence

import numpy as np

from . import asleep, clips
from .fiche import Fiche, is_eyes
from .mesh import Mesh
from .pipeline import Build
from .reduce import Reduced

# A creature as a module takes it: its build, the meshes that were uploaded, and what they are in Roblox.
Uploaded = tuple[Build, Reduced, dict]

FAR_SLEEP, FAR_STAND = "FarSleep", "FarStand"
DEGREES, STUDS, SHARE = 1, 3, 4  # decimals kept: a breath grows by shares as small as 0.0075
# The most pieces of a creature with mutations that the formatter may lay out.
OPEN_PIECES = 12


def module_name(creature_id: str) -> str:
    """meadow_common -> MeadowCommon."""
    return "".join(word.capitalize() for word in creature_id.split("_"))


def number(value: float, decimals: int) -> str:
    text = f"{value:.{decimals}f}"
    if "." in text:
        text = text.rstrip("0").rstrip(".")
    return "0" if text in ("-0", "") else text


def key(values: np.ndarray) -> str:
    """One key of a track: three turns in degrees and three shifts in studs."""
    turns = [number(float(v), DEGREES) for v in values[:3]]
    shifts = [number(float(v), STUDS) for v in values[3:]]
    return ", ".join(turns + shifts)


def _vector(values) -> str:
    return "Vector3.new(" + ", ".join(number(float(v), STUDS) for v in values) + ")"


def _box(mesh: Mesh) -> tuple[np.ndarray, np.ndarray]:
    low, high = mesh.positions.min(axis=0), mesh.positions.max(axis=0)
    return (low + high) / 2.0, high - low


def _mesh_id(assets: dict, name: str) -> str:
    if name not in assets["meshes"]:
        raise KeyError(f"assets.json has no mesh for {name}")
    return assets["meshes"][name]


def _sleep_glow_level(fiche: Fiche) -> float:
    """How bright the glow of the sleeping body is drawn: as its brightest bone, or less if the fiche says so.

    That glow is one mesh, whatever bones it comes from. The eyes are shut, so they do not count.
    Asleep it is never brighter than awake: a mutation that does not glow does not light up lying down.
    """
    awake = max(fiche.glow_level.get(bone.name, 1.0) for bone in fiche.bones if bone.glow and not is_eyes(bone.name))
    lying = fiche.asleep.glow_level if fiche.asleep is not None else None
    return awake if lying is None else min(awake, lying)


def _asleep(build: Build, reduced: Reduced, assets: dict) -> list[str]:
    """The field `Asleep` of a creature with a sleeping body: its meshes, its snout and its breaths."""
    middle, size = _box(reduced.sleep_body)
    glow_id, glow_middle, glow_size, level = "", np.zeros(3), np.zeros(3), 0.0
    if reduced.sleep_glow is not None:
        glow_id, level = _mesh_id(assets, asleep.GLOW), _sleep_glow_level(build.fiche)
        glow_middle, glow_size = _box(reduced.sleep_glow)
    # Without a snout there is no bubble either (`clips.breaths`): any place will do.
    snout = build.lying.snout or (0.0, 0.0, 0.0)
    return [
        "\tAsleep = table.freeze({",
        f'\t\tMeshId = "{_mesh_id(assets, asleep.BODY)}",',
        f"\t\tOffset = {_vector(middle)},",
        f"\t\tSize = {_vector(size)},",
        f'\t\tGlowMeshId = "{glow_id}",',
        f"\t\tGlowOffset = {_vector(glow_middle)},",
        f"\t\tGlowSize = {_vector(glow_size)},",
        f"\t\tGlowLevel = {number(level, 2)},",
        f"\t\tSnout = {_vector(snout)},",
        "\t\tBreaths = BREATHS,",
        "\t}),",
    ]


def _pieces(build: Build, reduced: Reduced, assets: dict) -> list[str]:
    """The entries of the list of pieces of a creature, or of a mutation of it."""
    pieces = []
    for piece in build.pieces:
        middle, size = _box(reduced.pieces[piece.name])
        pieces.append(
            f'\ttable.freeze({{ Name = "{piece.name}", MeshId = "{_mesh_id(assets, piece.name)}", '
            f"Offset = {_vector(middle)}, Size = {_vector(size)}, Glow = {str(piece.glow).lower()}, "
            f"GlowLevel = {number(build.fiche.glow_level.get(piece.name, 1.0), 2)} }}),"
        )
    return pieces


def _far(reduced: Reduced, assets: dict) -> list[str]:
    """The fields of the two far meshes of a creature, or of a mutation of it."""
    lines = []
    for label, far in ((FAR_SLEEP, reduced.far_sleep), (FAR_STAND, reduced.far_stand)):
        middle, size = _box(far)
        lines.append(f'\t{label}MeshId = "{_mesh_id(assets, label)}",')
        lines.append(f"\t{label}Offset = {_vector(middle)},")
        lines.append(f"\t{label}Size = {_vector(size)},")
    return lines


def _variant(name: str, build: Build, reduced: Reduced, assets: dict) -> tuple[list[str], list[str]]:
    """The entries of the pieces of a mutation and the fields of its `Creature.Variant`."""
    try:
        fields = [f"\tPieces = {name.upper()}_PIECES,", *_far(reduced, assets)]
        if build.lying is not None:
            fields += _asleep(build, reduced, assets)
        return _pieces(build, reduced, assets), fields
    except KeyError as error:
        raise KeyError(f"{error.args[0].replace(' mesh for ', f' mesh for {name} ')}") from None


def data_module(
    build: Build, reduced: Reduced, assets: dict, variants: Mapping[str, Uploaded] | None = None
) -> str:
    """The text of src/shared/Config/Creatures/<Name>.luau for a creature and its uploaded meshes.

    `reduced` are the meshes that were uploaded, and `assets` what they are in Roblox:
    {"meshes": {piece name, FarSleep and FarStand: id}}, and with a sleeping body those of
    `asleep.BODY` and, when something of it glows, `asleep.GLOW`. The file the command reads them from
    also says what they are of: the "identity" of the approved creature and the digest of its
    meshes, "reduced". A low poly creature has no texture: its TextureId is empty, whatever
    else `assets` says.

    A mesh part in Roblox has its origin at the middle of its box, so every piece says where
    that middle is from its bone's pivot, and every far mesh and the sleeping body where it is
    from the creature's origin on the ground. A creature without a sleeping body has no field
    `Asleep`.

    `variants` are the mutations that are uploaded, by name. Each says only what is its own: its
    bones, its clips and its breaths are the creature's. Without any, the module does not name them.
    """
    fiche = build.fiche
    name = module_name(fiche.id)
    lines = [
        "--!strict",
        f"-- Generated by creatures/gen from creatures/fichas/{fiche.id}.toml. Do not edit by hand:",
        f"-- change the fiche and run `py -m gen luau {fiche.id}` from creatures/.",
        "local Creature = require(script.Parent.Parent.Parent.Types.Creature)",
        "",
    ]

    # The type checker wants a list or a dictionary declared with its type and frozen in a
    # statement of its own; a record of fixed fields is frozen where it is written.
    def declare(label: str, kind: str, entries: list[str], packed: bool = False) -> None:
        # Numbers by the hundred go one track to a line, out of the formatter's reach: one
        # number to a line would make a file of thousands of them.
        if packed and entries:
            lines.append("-- stylua: ignore start")
        if entries:
            lines.append(f"local {label}: {kind} = {{")
            lines.extend(entries)
            lines.append("}")
        else:
            lines.append(f"local {label}: {kind} = {{}}")
        if packed and entries:
            lines.append("-- stylua: ignore end")
        lines.append(f"table.freeze({label})")
        lines.append("")

    declare("BONES", "{ Creature.Bone }", [
        f'\ttable.freeze({{ Name = "{bone.name}", Parent = "{bone.parent or ""}", Pivot = {_vector(bone.pivot)} }}),'
        for bone in fiche.bones
    ])  # fmt: skip

    # The formatter gives each piece eight lines: with its mutations, one of many would pass its 400.
    packed = bool(variants) and len(build.pieces) > OPEN_PIECES
    declare("PIECES", "{ Creature.Piece }", _pieces(build, reduced, assets), packed=packed)

    entries = []
    for clip_name, clip in build.clips.items():
        upper = clip_name.upper()
        tracks = [
            f'\t["{bone}"] = table.freeze({{ ' + ", ".join(key(values) for values in clip.tracks[bone]) + " }),"
            for bone in sorted(clip.tracks)
        ]
        declare(f"{upper}_TRACKS", "{ [string]: { number } }", tracks, packed=True)
        declare(f"{upper}_HIDDEN", "{ string }", [f'\t"{piece}",' for piece in clip.hidden])
        bubble = [] if clip.bubble is None else ["\t" + ", ".join(number(float(r), STUDS) for r in clip.bubble) + ","]
        declare(f"{upper}_BUBBLE", "{ number }", bubble, packed=True)
        entries.append(f"\t{clip_name} = table.freeze({{")
        # What its keys last, as the GIF the user approves: the game counts them from here, and it rounds a half
        # the other way.
        entries.append(f"\t\tSeconds = {number(round(clip.seconds * clips.FPS) / clips.FPS, STUDS)},")
        entries.append(f"\t\tLoop = {str(clip.loop).lower()},")
        entries.append(f"\t\tFps = {clips.FPS},")
        entries.append(f"\t\tTracks = {upper}_TRACKS,")
        entries.append(f"\t\tHidden = {upper}_HIDDEN,")
        entries.append(f"\t\tBubble = {upper}_BUBBLE,")
        entries.append("\t}),")
    declare("CLIPS", "{ [string]: Creature.Clip }", entries)
    if build.lying is not None:
        declare("BREATHS", "{ [string]: Creature.Breath }", [
            f"\t{breath_name} = table.freeze({{ Seconds = {number(breath.seconds, STUDS)}, "
            f"Inhale = {number(breath.inhale, STUDS)}, Taller = {number(breath.taller, SHARE)}, "
            f"Wider = {number(breath.wider, SHARE)}, Bubble = {number(breath.bubble, STUDS)} }}),"
            for breath_name, breath in build.breaths.items()
        ])  # fmt: skip
    for mutation, uploaded in (variants or {}).items():
        # One piece to a line, as the tracks: three mutations would take the file over its 400 lines.
        pieces, fields = _variant(mutation, *uploaded)
        declare(f"{mutation.upper()}_PIECES", "{ Creature.Piece }", pieces, packed=True)
        lines += [f"local {mutation.upper()}: Creature.Variant = table.freeze({{", *fields, "})", ""]
    if variants:
        declare("VARIANTS", "{ [string]: Creature.Variant }", [f"\t{each} = {each.upper()}," for each in variants])

    lines += [
        f"local {name}: Creature.Creature = table.freeze({{",
        f'\tId = "{fiche.id}",',
        f"\tBody = {_vector(fiche.body)},",
        '\tTextureId = "",',
        *_far(reduced, assets),
    ]
    snout = fiche.points.get("snout", ("", (0.0, 0.0, 0.0)))
    lines += [
        f'\tSnoutBone = "{snout[0]}",',
        f"\tSnout = {_vector(snout[1])},",
        "\tBones = BONES,",
        "\tPieces = PIECES,",
        "\tClips = CLIPS,",
        *(_asleep(build, reduced, assets) if build.lying is not None else []),
        *(["\tVariants = VARIANTS,"] if variants else []),
        "})",
        "",
        f"return {name}",
    ]
    return "\n".join(lines) + "\n"


def index_module(ids: Sequence[str]) -> str:
    """The text of src/shared/Config/Creatures/init.luau: every creature with data, by species."""
    lines = [
        "--!strict",
        "-- Generated by creatures/gen. Do not edit by hand: `py -m gen luau <id>` writes it.",
        "-- The creatures that have a model of their own, by species id.",
        "local Creature = require(script.Parent.Parent.Types.Creature)",
        "",
        "local Creatures: { [string]: Creature.Creature } = {",
    ]
    for creature_id in sorted(ids):
        lines.append(f"\t{creature_id} = require(script.{module_name(creature_id)}),")
    lines += ["}", "table.freeze(Creatures)", "", "return Creatures"]
    return "\n".join(lines) + "\n"
