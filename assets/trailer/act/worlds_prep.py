"""Takes the five worlds for worlds.py: the piece of each map round where they run, its light, and the beast that is carried there.
To change a beast, change BEASTS and run it again. py -B -X utf8 assets/trailer/act/worlds_prep.py [worlds...]"""

import json
import os
import sys
from pathlib import Path

import numpy as np

OUT = Path("D:/desa-studio-trabajo/tanda1/v2/escena/worlds")
COPIES = Path("D:/desa-studio-trabajo/tanda1/v2/bestias/creatures/out")
# The world, its beast, how big it is over the head, and where that beast is: None, among the approved ones. Those of COPIES wait for the user.
BEASTS = {
    "meadow": ("meadow_common", 1.5, None), "swamp": ("swamp_rare", 0.95, COPIES), "canyon": ("canyon_epic", 0.68, COPIES),
    "frost": ("frost_rare", 0.92, COPIES), "volcano": ("volcano_rare", 0.85, COPIES),
}  # fmt: skip
FRIEND = ("swamp", "meadow_common", 1.2)  # who runs behind in Swamp, and what they carry
SPOT = {"meadow": (6.0, -96.0)}  # where they run to; the others, along the road
ROAD = (-14.5, -92.0)
os.environ["PAGE_BEASTS"] = ";".join(f"{name}={where / name}" for name, _, where in BEASTS.values() if where)
sys.path.insert(0, "D:/desa-studio-trabajo/tanda1/v2/previs/l1/assets/page/make")
from kit import at, beast_meshes  # noqa: E402
from thumbs import biome  # noqa: E402

BIG = ("Floor", "Side", "Hill", "Holes", "Gate", "Field", "Row", "Pen", "Plaza")


def world(name: str) -> None:
    made, places, _, module = biome(name)
    x, z = SPOT.get(name, ROAD)
    meshes, objects = {}, []

    def keep(key, mesh, points):
        for part, values in {"points": points, "triangles": mesh.triangles, "colors": mesh.colors, "uvs": getattr(mesh, "uvs", None)}.items():
            if values is not None:
                meshes[f"{key}/{part}"] = np.asarray(values)

    for place in places:
        a, b, c = place["at"]
        # They come six studs towards the camera and it goes back as much: the way has to be clear.
        near = (abs(a - x) < 9 and z - 14 < c < z + 24) or (abs(a - x) < 15 and z + 2 < c < z + 24)  # nor beside the lens
        if near and not any(w in place["mesh"] for w in BIG):
            continue
        for label, kind in ((place["mesh"], "studs"), (f"{place['mesh']}/glow", "glow")):
            if label in made:
                key = label.replace("/", ".")
                if f"{key}/points" not in meshes:
                    keep(key, made[label], made[label].points)
                objects.append({"mesh": key, "kind": kind, "matrix": at(a, b, c, yaw=90 * place.get("turn", 0), scale=place.get("scale", 1)).reshape(-1).tolist(), "tint": place.get("tint")})
    beast, scale, _ = BEASTS[name]
    for key, which in (("load", beast), *([("friend", FRIEND[1])] if name == FRIEND[0] else [])):
        body = beast_meshes(which, None)
        for part, mesh in (("", body.sleep_body), (".glow", body.sleep_glow)):
            if mesh is not None:
                keep(f"{key}{part}", mesh, mesh.positions)
    light = module.LIGHT
    info = {"objects": objects, "spot": [x, z], "scale": scale, "friend": FRIEND[2], "beast": beast, "light": light, "haze": module.HAZE}
    OUT.mkdir(parents=True, exist_ok=True)
    np.savez(OUT / f"{name}.npz", **meshes)
    (OUT / f"{name}.json").write_text(json.dumps(info), encoding="utf-8")
    size = np.ptp(meshes["load/points"], axis=0) * scale
    print(f"{name}: {len(objects)} pieces, {sum(k.endswith('/points') for k in meshes)} meshes, {beast} is {size.round(1).tolist()} studs over the head")


for one in sys.argv[1:] or BEASTS:
    world(one)


def friend() -> None:
    """The explorer who runs behind in Swamp, half a step late: a mesh for each frame, as L1 dresses it."""
    sys.path.insert(0, str(Path(__file__).parent))
    import hero
    import moves as m

    take, frames = m.run(1.0, "WIDE", "alert"), {}
    n = len(take.t)
    for i in range(n):
        j = (i + n // 4) % (n - 1)
        pose = {name: tuple(take.rows[j, k]) for k, name in enumerate(m.JOINTS)}
        for part, mesh in hero.dressed("explorer", pose, True).items():
            frames[f"{part}/points{i}"] = mesh["points"] + (0, take.root[j, 1], 0)
            if i == 0:
                frames |= {f"{part}/{k}": mesh[k] for k in ("colors", "uvs", "triangles") if k in mesh}
    np.savez(OUT / "friend.npz", hands=take.load[:, 1], **frames)
    (OUT / "friend.png").write_bytes(Path(hero.face_of("explorer", "alert")).read_bytes())
    print("friend:", n, "frames")


friend()
