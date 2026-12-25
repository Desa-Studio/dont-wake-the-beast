import json
import os
import struct
import tempfile
import unittest
from pathlib import Path

import numpy as np

from mapgen import export
from mapgen.tests.test_luau import POST

try:
    from gen.blender import find_blender

    find_blender()
    HAS_BLENDER = True
except Exception:
    # A mistyped BLENDER_EXE must not pass for a machine without Blender and skip the tests.
    if os.environ.get("BLENDER_EXE"):
        raise
    HAS_BLENDER = False


def read(path: Path):
    """The JSON and the binary of a .glb."""
    raw = path.read_bytes()
    size = struct.unpack_from("<I", raw, 12)[0]
    return json.loads(raw[20 : 20 + size]), raw[28 + size :]


def values(document, data, accessor: int) -> np.ndarray:
    spec = document["accessors"][accessor]
    view = document["bufferViews"][spec["bufferView"]]
    wide = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[spec["type"]]
    kind = {5126: "<f4", 5123: "<u2", 5121: "u1", 5125: "<u4"}[spec["componentType"]]
    start = view.get("byteOffset", 0) + spec.get("byteOffset", 0)
    return np.frombuffer(data, kind, spec["count"] * wide, start).reshape(-1, wide)


class Batches(unittest.TestCase):
    def test_pieces_go_ten_at_a_time(self):
        self.assertEqual([len(b) for b in export.batches(tuple(range(25)))], [10, 10, 5])


@unittest.skipUnless(HAS_BLENDER, "Blender is not installed")
class File(unittest.TestCase):
    def test_the_file_is_as_roblox_wants_it(self):
        with tempfile.TemporaryDirectory() as folder:
            path = export.write((POST,), Path(folder), "post")
            document, data = read(path)
        self.assertEqual({n["name"] for n in document["nodes"]}, {"Post", "Post_Glow"})
        self.assertEqual(len(document["images"]), 1)
        mesh = next(m for m in document["meshes"] if m["name"].startswith("Post") and "Glow" not in m["name"])
        parts = mesh["primitives"][0]["attributes"]
        self.assertLessEqual({"POSITION", "TEXCOORD_0", "COLOR_0"}, set(parts))
        points = values(document, data, parts["POSITION"])
        # Half a turn: what was at x 0..2 leaves at -2..0, for Roblox to turn it back.
        self.assertTrue(np.allclose(points.min(0), (-2, 0, -1)))
        self.assertTrue(np.allclose(points.max(0), (0, 8, 1)))


if __name__ == "__main__":
    unittest.main()
