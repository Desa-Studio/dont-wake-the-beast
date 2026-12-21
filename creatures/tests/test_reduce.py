import gc
import json
import tempfile
import unittest
import warnings
from dataclasses import replace
from pathlib import Path
from unittest import mock

import numpy as np

from gen import blender, checks, mesh, pipeline, reduce, smooth

from .helpers import ASLEEP, as_mesh, fake_reduce, glowing, quadruped
from .test_blender import blender_available

FIELDS = ("positions", "normals", "colors", "triangles")


def unreduced(build: pipeline.Build) -> reduce.Reduced:
    """The shells of a build as they are, with flat faces: what `reduce` gives, but not reduced."""
    lying = build.lying
    return reduce.Reduced(
        pieces={piece.name: as_mesh(piece.shell) for piece in build.pieces},
        far_sleep=as_mesh(build.far_sleep),
        far_stand=as_mesh(build.far_stand),
        sleep_body=as_mesh(lying.body) if lying is not None else None,
        sleep_glow=as_mesh(lying.glow) if lying is not None and lying.glow is not None else None,
    )


def same(one: mesh.Mesh, other: mesh.Mesh) -> bool:
    """Whether two meshes have the same arrays, of the same kinds."""
    pairs = [(getattr(one, field), getattr(other, field)) for field in FIELDS]
    return all(np.array_equal(a, b) and a.dtype == b.dtype for a, b in pairs)


def lifted(built: mesh.Mesh, by: float) -> mesh.Mesh:
    """A mesh moved up."""
    return replace(built, positions=built.positions + np.asarray([0.0, by, 0.0], dtype=np.float32))


def scaled(build: pipeline.Build, name: str, by: float) -> pipeline.Build:
    """The build with the shell of one piece made `by` times as big."""
    pieces = tuple(
        replace(piece, shell=replace(piece.shell, positions=piece.shell.positions * np.float32(by)))
        if piece.name == name
        else piece
        for piece in build.pieces
    )
    return replace(build, pieces=pieces)


def flat(corners) -> mesh.Mesh:
    """A mesh of flat faces from the three corners of each of its triangles."""
    points = np.asarray(corners, dtype=np.float32).reshape(-1, 3)
    count = len(points) // 3
    made = smooth.Shell(
        positions=points,
        triangles=np.arange(3 * count, dtype=np.uint32).reshape(count, 3),
        colors=np.full((count, 3), 100, dtype=np.uint8),
        outer=np.ones(count, dtype=bool),
    )
    return as_mesh(made)


def as_mesh_cut(built: mesh.Mesh, fewer: int) -> mesh.Mesh:
    """A mesh of flat faces without its last `fewer` triangles."""
    rows = 3 * (len(built.triangles) - fewer)
    return mesh.Mesh(built.positions[:rows], built.normals[:rows], built.colors[:rows], built.triangles[: rows // 3])


def tetrahedron(at: float = 0.0) -> list:
    a, b, c, d = (at, 0, 0), (at + 1, 0, 0), (at, 1, 0), (at, 0, 1)
    return [(a, c, b), (a, b, d), (b, c, d), (a, d, c)]


def box(positions: np.ndarray) -> np.ndarray:
    return np.stack([positions.min(axis=0), positions.max(axis=0)])


def volume_of(built: mesh.Mesh) -> float:
    """The volume the triangles enclose; negative when they face inwards."""
    a, b, c = (built.positions[built.triangles[:, i]].astype(np.float64) for i in range(3))
    return float(np.einsum("ij,ij->i", a, np.cross(b, c)).sum() / 6.0)


class Budgets(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.build = pipeline.build(quadruped())

    def test_the_budgets_add_up_to_no_more_than_the_ceiling(self):
        for ceiling in (500, 800, 801, 3000, 8000):
            build = replace(self.build, fiche=replace(self.build.fiche, triangles=ceiling))
            shares = reduce.budgets(build)
            self.assertEqual(list(shares), [piece.name for piece in build.pieces])
            self.assertLessEqual(sum(shares.values()), ceiling)
            # And nothing of the ceiling is left over but what the rounding down takes.
            self.assertGreater(sum(shares.values()), ceiling - len(shares))

    def test_a_tiny_piece_gets_the_minimum(self):
        build = scaled(self.build, "Head", 0.001)
        shares = reduce.budgets(build)
        self.assertEqual(shares["Head"], reduce.MIN_PIECE_TRIS)
        self.assertEqual(reduce.MIN_PIECE_TRIS, 24)
        self.assertLessEqual(sum(shares.values()), build.fiche.triangles)
        self.assertGreater(sum(shares.values()), build.fiche.triangles - len(shares))
        # What the tiny piece takes over its share comes out of the others, by their area.
        self.assertGreater(shares["Body"], shares["LegFL"])
        self.assertGreater(shares["LegFL"], reduce.MIN_PIECE_TRIS)

    def test_a_bigger_piece_gets_a_bigger_share(self):
        shares = reduce.budgets(self.build)
        areas = {piece.name: smooth.area(piece.shell) for piece in self.build.pieces}
        self.assertGreater(shares["Body"], shares["Head"])
        self.assertGreater(shares["Head"], shares["LegFL"])
        self.assertEqual(shares["LegFL"], shares["LegFR"])
        whole = sum(areas.values())
        for name, share in shares.items():
            self.assertAlmostEqual(share, self.build.fiche.triangles * areas[name] / whole, delta=1.0)
        # Twice the body is four times its skin: its share grows and those of the rest shrink.
        grown = reduce.budgets(scaled(self.build, "Body", 2.0))
        self.assertGreater(grown["Body"], shares["Body"])
        self.assertLess(grown["Head"], shares["Head"])

    def test_the_far_budget_is_a_fifth_between_200_and_1000(self):
        fiche = self.build.fiche
        for ceiling, far in ((500, 200), (800, 200), (1000, 200), (1004, 200), (3000, 600), (5000, 1000), (8000, 1000)):
            self.assertEqual(reduce.far_budget(replace(fiche, triangles=ceiling)), far)


class SleepingBudgets(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.build = pipeline.build(quadruped(glowing(text=ASLEEP)))

    def test_the_sleeping_body_and_its_glow_share_the_ceiling(self):
        lying = self.build.lying
        body, glow = smooth.area(lying.body), smooth.area(lying.glow)
        self.assertEqual(checks.MAX_TRIS_NEAR, 8000)
        for triangles in (500, 800, 801, 3000, 8000, 9000):
            build = replace(self.build, fiche=replace(self.build.fiche, triangles=triangles))
            # The ceiling of the fiche under the cap of every creature, as `checks.check` counts.
            ceiling = min(triangles, checks.MAX_TRIS_NEAR)
            shares = reduce.sleep_budgets(build)
            self.assertEqual(list(shares), [reduce.SLEEP_BODY, reduce.SLEEP_GLOW], triangles)
            self.assertLessEqual(sum(shares.values()), ceiling, triangles)
            self.assertGreater(sum(shares.values()), ceiling - 2, triangles)
            self.assertGreaterEqual(shares[reduce.SLEEP_GLOW], reduce.MIN_PIECE_TRIS, triangles)
            self.assertGreater(shares[reduce.SLEEP_BODY], shares[reduce.SLEEP_GLOW], triangles)
        # By the skin each shows, where that gives the glow more than the least of a piece...
        shares = reduce.sleep_budgets(replace(self.build, fiche=replace(self.build.fiche, triangles=8000)))
        self.assertGreater(shares[reduce.SLEEP_GLOW], reduce.MIN_PIECE_TRIS)
        self.assertAlmostEqual(shares[reduce.SLEEP_GLOW], 8000 * glow / (body + glow), delta=1.0)
        self.assertAlmostEqual(shares[reduce.SLEEP_BODY], 8000 * body / (body + glow), delta=1.0)
        # ... and where it gives it less, the glow has that least and the body what is left.
        self.assertLess(500 * glow / (body + glow), reduce.MIN_PIECE_TRIS)
        shares = reduce.sleep_budgets(replace(self.build, fiche=replace(self.build.fiche, triangles=500)))
        self.assertEqual(shares[reduce.SLEEP_GLOW], 24)
        # Rounded down, as every share: one triangle may be lost on the way.
        self.assertIn(shares[reduce.SLEEP_BODY], (500 - 24 - 1, 500 - 24))

    def test_a_sleeping_body_with_nothing_that_glows_has_the_whole_ceiling(self):
        build = pipeline.build(quadruped(ASLEEP))
        self.assertIsNone(build.lying.glow)
        # Rounded down, as every share: one triangle may be lost on the way.
        shares = reduce.sleep_budgets(build)
        self.assertEqual(list(shares), [reduce.SLEEP_BODY])
        self.assertIn(shares[reduce.SLEEP_BODY], (799, 800))
        capped = reduce.sleep_budgets(replace(build, fiche=replace(build.fiche, triangles=9000)))
        self.assertEqual(list(capped), [reduce.SLEEP_BODY])
        self.assertIn(capped[reduce.SLEEP_BODY], (checks.MAX_TRIS_NEAR - 1, checks.MAX_TRIS_NEAR))

    def test_a_creature_without_a_sleeping_body_has_no_sleeping_budgets(self):
        build = pipeline.build(quadruped())
        self.assertIsNone(build.lying)
        self.assertEqual(reduce.sleep_budgets(build), {})

    def test_the_stand_in_cuts_the_sleeping_meshes_to_their_budgets(self):
        build, shares = self.build, reduce.sleep_budgets(self.build)
        made = fake_reduce(build)
        self.assertGreater(len(build.lying.body.triangles), shares[reduce.SLEEP_BODY])
        self.assertEqual(mesh.triangle_count(made.sleep_body), shares[reduce.SLEEP_BODY])
        most = min(len(build.lying.glow.triangles), shares[reduce.SLEEP_GLOW])
        self.assertEqual(mesh.triangle_count(made.sleep_glow), most)
        self.assertTrue(np.array_equal(made.sleep_glow.positions, as_mesh(build.lying.glow).positions[: 3 * most]))
        self.assertIsNone(fake_reduce(pipeline.build(quadruped(ASLEEP))).sleep_glow)
        plain = fake_reduce(pipeline.build(quadruped()))
        self.assertIsNone(plain.sleep_body)
        self.assertIsNone(plain.sleep_glow)


class Slivers(unittest.TestCase):
    def test_islands_tell_apart_what_does_not_touch(self):
        loose = [((5, 5, 5), (6, 5, 5), (5, 6, 5))]
        of = reduce.islands(flat(tetrahedron() + loose + tetrahedron(at=10.0)))
        self.assertEqual(len(of), 9)
        self.assertEqual(len(set(of[:4].tolist())), 1)
        self.assertEqual(len(set(of[5:].tolist())), 1)
        self.assertEqual(len(set(of.tolist())), 3)

    def test_a_loose_sliver_is_dropped(self):
        # Two faces that share an edge, on their own: fewer than MIN_ISLAND_TRIS.
        pair = [((5, 5, 5), (6, 5, 5), (5, 6, 5)), ((6, 5, 5), (6, 6, 5), (5, 6, 5))]
        loose = [((8, 8, 8), (9, 8, 8), (8, 9, 8))]
        whole = flat(pair[:1] + tetrahedron() + loose + pair[1:])
        kept = reduce.without_slivers(whole)
        self.assertEqual(reduce.MIN_ISLAND_TRIS, 4)
        self.assertEqual(mesh.triangle_count(kept), 4)
        self.assertEqual(kept.triangles.tolist(), np.arange(12).reshape(4, 3).tolist())
        for field in ("positions", "normals", "colors"):
            self.assertTrue(np.array_equal(getattr(kept, field), getattr(whole, field)[3:15]), field)
            self.assertEqual(getattr(kept, field).dtype, getattr(whole, field).dtype)
        self.assertEqual(kept.triangles.dtype, np.uint32)

    def test_a_mesh_of_one_small_island_stays_whole(self):
        whole = flat([((0, 0, 0), (1, 0, 0), (0, 1, 0)), ((1, 0, 0), (1, 1, 0), (0, 1, 0))])
        kept = reduce.without_slivers(whole)
        for field in FIELDS:
            self.assertTrue(np.array_equal(getattr(kept, field), getattr(whole, field)), field)

    def test_the_biggest_island_stays_when_all_are_small(self):
        pair = [((5, 5, 5), (6, 5, 5), (5, 6, 5)), ((6, 5, 5), (6, 6, 5), (5, 6, 5))]
        kept = reduce.without_slivers(flat([((0, 0, 0), (1, 0, 0), (0, 1, 0))] + pair))
        self.assertTrue(np.array_equal(kept.positions, flat(pair).positions))


class SaveAndLoad(unittest.TestCase):
    def test_saved_meshes_load_the_same(self):
        made = unreduced(pipeline.build(quadruped(glowing())))
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / reduce.FILE
            reduce.save(made, path)
            self.assertEqual([entry.name for entry in Path(tmp).iterdir()], ["reduced.npz"])
            back = reduce.load(path)
        self.assertEqual(list(back.pieces), list(made.pieces))
        pairs = [(back.pieces[name], made.pieces[name]) for name in made.pieces]
        for loaded, saved in pairs + [(back.far_sleep, made.far_sleep), (back.far_stand, made.far_stand)]:
            for field in FIELDS:
                self.assertTrue(np.array_equal(getattr(loaded, field), getattr(saved, field)), field)
                self.assertEqual(getattr(loaded, field).dtype, getattr(saved, field).dtype, field)

    def test_saved_sleeping_meshes_load_the_same(self):
        for what, text in (("with a glow", glowing(text=ASLEEP)), ("without one", ASLEEP)):
            made = unreduced(pipeline.build(quadruped(text)))
            with tempfile.TemporaryDirectory() as tmp:
                path = Path(tmp) / reduce.FILE
                reduce.save(made, path)
                back = reduce.load(path)
            self.assertTrue(same(back.sleep_body, made.sleep_body), what)
            self.assertGreater(mesh.triangle_count(back.sleep_body), 0, what)
            self.assertEqual(made.sleep_glow is not None, what == "with a glow")
            if made.sleep_glow is None:
                self.assertIsNone(back.sleep_glow, what)
            else:
                self.assertTrue(same(back.sleep_glow, made.sleep_glow), what)
                self.assertFalse(same(back.sleep_glow, back.sleep_body), what)
            # And the rest of the creature is still there, as it was.
            self.assertEqual(list(back.pieces), list(made.pieces), what)
            for name in made.pieces:
                self.assertTrue(same(back.pieces[name], made.pieces[name]), f"{what}: {name}")
            self.assertTrue(same(back.far_sleep, made.far_sleep), what)
            self.assertTrue(same(back.far_stand, made.far_stand), what)

    def test_a_file_without_sleeping_meshes_loads_without_them(self):
        # Written here by hand, array by array, as `save` wrote a file before there was a
        # sleeping body: the files of the versions that are kept.
        made = unreduced(pipeline.build(quadruped()))
        arrays = {"names": np.asarray(list(made.pieces), dtype=np.str_)}
        named = {f"pieces/{name}": built for name, built in made.pieces.items()}
        named["far_sleep"], named["far_stand"] = made.far_sleep, made.far_stand
        for name, built in named.items():
            for field in FIELDS:
                arrays[f"{name}/{field}"] = getattr(built, field)
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / reduce.FILE
            with open(path, "wb") as handle:
                np.savez_compressed(handle, **arrays)
            back = reduce.load(path)
            # And `save` still writes that file, name by name, for a creature without one.
            again = Path(tmp) / "again.npz"
            reduce.save(made, again)
            with np.load(again) as kept:
                self.assertEqual(sorted(kept.files), sorted(arrays))
        self.assertIsNone(back.sleep_body)
        self.assertIsNone(back.sleep_glow)
        self.assertEqual(list(back.pieces), list(made.pieces))
        for name in made.pieces:
            self.assertTrue(same(back.pieces[name], made.pieces[name]), name)
        self.assertTrue(same(back.far_sleep, made.far_sleep))
        self.assertTrue(same(back.far_stand, made.far_stand))

    def test_a_file_keeps_no_uvs(self):
        # No image is laid over a mesh: nothing reads where one would go.
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / reduce.FILE
            reduce.save(fake_reduce(pipeline.build(quadruped())), path)
            with np.load(path) as arrays:
                kept = {name.rsplit("/", 1)[-1] for name in arrays.files}
        self.assertEqual(kept, {"names", *FIELDS})

    def test_a_file_that_does_not_load_is_unreadable_and_is_not_left_open(self):
        made = fake_reduce(pipeline.build(quadruped()))
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / reduce.FILE
            reduce.save(made, path)
            whole = path.read_bytes()
            # Empty, cut short, with its end scribbled over, the start of a .zip and no more,
            # and not a .zip at all.
            broken = (b"", whole[: len(whole) // 2], whole[:-200] + bytes(200), b"PK\x03\x04" + b"x" * 64, b"meshes")
            for written in broken:
                path.write_bytes(written)
                with warnings.catch_warnings(record=True) as caught:
                    warnings.simplefilter("always")
                    try:
                        reduce.load(path)
                    except reduce.Unreadable as error:
                        self.assertNotIn("\n", str(error))
                        # Still in hand, with the frames it went through: the file is closed by
                        # now, and Windows lets go of it.
                        path.unlink()
                    else:
                        self.fail(f"a file of {len(written)} bytes loaded")
                    gc.collect()
                self.assertEqual([str(warning.message) for warning in caught], [])

    def test_a_file_that_is_not_there_is_an_os_error(self):
        with tempfile.TemporaryDirectory() as tmp:
            with self.assertRaises(FileNotFoundError):
                reduce.load(Path(tmp) / reduce.FILE)


class Digest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.made = fake_reduce(pipeline.build(quadruped()))

    def test_the_digest_is_a_sha256_of_the_arrays_and_not_of_a_file(self):
        digest = reduce.digest(self.made)
        self.assertRegex(digest, r"^[0-9a-f]{64}$")
        self.assertEqual(reduce.digest(fake_reduce(pipeline.build(quadruped()))), digest)
        with tempfile.TemporaryDirectory() as tmp:
            packed, plain = Path(tmp) / "packed.npz", Path(tmp) / "plain.npz"
            reduce.save(self.made, packed)
            back = reduce.load(packed)
            # The same arrays in a file of other bytes.
            with np.load(packed) as arrays:
                np.savez(plain, **{name: arrays[name] for name in arrays.files})
            self.assertNotEqual(plain.read_bytes(), packed.read_bytes())
            self.assertEqual(reduce.digest(reduce.load(plain)), digest)
        self.assertEqual(reduce.digest(back), digest)

    def test_the_digest_does_not_depend_on_the_order_the_pieces_were_saved_in(self):
        turned = replace(self.made, pieces=dict(reversed(self.made.pieces.items())))
        self.assertNotEqual(list(turned.pieces), list(self.made.pieces))
        self.assertEqual(reduce.digest(turned), reduce.digest(self.made))
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / reduce.FILE
            reduce.save(turned, path)
            back = reduce.load(path)
        self.assertEqual(list(back.pieces), list(turned.pieces))
        self.assertEqual(reduce.digest(back), reduce.digest(self.made))

    def test_other_meshes_have_another_digest(self):
        made, pieces = self.made, self.made.pieces
        head, far = pieces["Head"], self.made.far_stand
        moved = head.positions.copy()
        moved[0, 0] += np.float32(0.001)
        dyed = head.colors.copy()
        dyed[0, 0] ^= 1
        wound = head.triangles.copy()
        wound[0] = wound[0][::-1]

        def with_head(other: mesh.Mesh) -> reduce.Reduced:
            return replace(made, pieces={**pieces, "Head": other})

        others = {
            "a corner moved": with_head(replace(head, positions=moved)),
            "a corner dyed": with_head(replace(head, colors=dyed)),
            "a triangle wound back": with_head(replace(head, triangles=wound)),
            "a triangle fewer": with_head(as_mesh_cut(head, 1)),
            "two pieces swapped": replace(made, pieces={**pieces, "LegFL": pieces["LegBL"], "LegBL": pieces["LegFL"]}),
            "the far meshes swapped": replace(made, far_sleep=made.far_stand, far_stand=made.far_sleep),
            "a far mesh moved": replace(made, far_stand=replace(far, positions=far.positions + np.float32(1.0))),
        }
        digest = reduce.digest(made)
        for what, other in others.items():
            self.assertNotEqual(reduce.digest(other), digest, what)


    def test_the_digest_of_a_creature_without_a_sleeping_body_is_what_it_was(self):
        # Meshes written out here, corner by corner, so that the figure does not depend on how a
        # creature is sculpted. It is the digest they had before there was a sleeping body: the
        # one an identity.json that is kept says of its meshes has to stay what it is.
        made = reduce.Reduced(
            pieces={"Body": flat(tetrahedron()), "Head": flat(tetrahedron(at=2.0))},
            far_sleep=flat(tetrahedron(at=4.0)),
            far_stand=flat(tetrahedron(at=6.0)),
        )
        self.assertIsNone(made.sleep_body)
        self.assertIsNone(made.sleep_glow)
        self.assertEqual(reduce.digest(made), "72431cc4b58ad6c79c6dda7d3979343bada089b9dab0cbdfd44687804498982f")

    def test_the_digest_changes_with_the_sleeping_body(self):
        made = fake_reduce(pipeline.build(quadruped(glowing(text=ASLEEP))))
        body, glow = made.sleep_body, made.sleep_glow
        dyed = glow.colors.copy()
        dyed[0, 0] ^= 1
        others = {
            "no sleeping body": replace(made, sleep_body=None, sleep_glow=None),
            "no glow": replace(made, sleep_glow=None),
            "no body": replace(made, sleep_body=None),
            "the body moved": replace(made, sleep_body=lifted(body, 0.001)),
            "a triangle fewer": replace(made, sleep_body=as_mesh_cut(body, 1)),
            "the glow moved": replace(made, sleep_glow=lifted(glow, 0.001)),
            "the glow dyed": replace(made, sleep_glow=replace(glow, colors=dyed)),
            "the body and its glow swapped": replace(made, sleep_body=glow, sleep_glow=body),
            "the glow as the body": replace(made, sleep_body=glow, sleep_glow=None),
            "the body as the far mesh": replace(made, sleep_body=made.far_sleep, far_sleep=body),
        }
        digests = {what: reduce.digest(other) for what, other in others.items()}
        digests["as it is"] = reduce.digest(made)
        self.assertEqual(len(set(digests.values())), len(digests), digests)
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / reduce.FILE
            reduce.save(made, path)
            self.assertEqual(reduce.digest(reduce.load(path)), digests["as it is"])


class Match(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.build = pipeline.build(quadruped())
        cls.made = fake_reduce(cls.build)

    def test_the_meshes_of_a_build_are_its_own(self):
        reduce.match(self.build, self.made)
        # Whatever the order they are kept in.
        reduce.match(self.build, replace(self.made, pieces=dict(reversed(self.made.pieces.items()))))

    def test_a_piece_without_its_mesh_is_named(self):
        pieces = {name: built for name, built in self.made.pieces.items() if name != "Head"}
        with self.assertRaises(reduce.Mismatch) as raised:
            reduce.match(self.build, replace(self.made, pieces=pieces))
        self.assertIn("Head", str(raised.exception))
        self.assertNotIn("\n", str(raised.exception))

    def test_a_mesh_of_no_piece_is_named(self):
        pieces = {**self.made.pieces, "Tail": self.made.pieces["Head"]}
        with self.assertRaises(reduce.Mismatch) as raised:
            reduce.match(self.build, replace(self.made, pieces=pieces))
        self.assertIn("Tail", str(raised.exception))
        self.assertNotIn("Head", str(raised.exception))
        self.assertNotIn("\n", str(raised.exception))


    def test_a_sleeping_body_without_its_mesh_is_named(self):
        build = pipeline.build(quadruped(ASLEEP))
        made = fake_reduce(build)
        self.assertIsNotNone(made.sleep_body)
        reduce.match(build, made)
        with self.assertRaises(reduce.Mismatch) as raised:
            reduce.match(build, replace(made, sleep_body=None))
        self.assertIn("sleep_body", str(raised.exception))
        self.assertNotIn("sleep_glow", str(raised.exception))
        self.assertNotIn("\n", str(raised.exception))

    def test_a_sleeping_glow_without_its_mesh_is_named(self):
        build = pipeline.build(quadruped(glowing(text=ASLEEP)))
        made = fake_reduce(build)
        self.assertIsNotNone(made.sleep_glow)
        reduce.match(build, made)
        with self.assertRaises(reduce.Mismatch) as raised:
            reduce.match(build, replace(made, sleep_glow=None))
        self.assertIn("sleep_glow", str(raised.exception))
        self.assertNotIn("sleep_body", str(raised.exception))
        self.assertNotIn("\n", str(raised.exception))

    def test_a_sleeping_mesh_of_a_creature_that_has_none_is_named(self):
        asleep = fake_reduce(pipeline.build(quadruped(glowing(text=ASLEEP))))
        # Meshes kept from when the fiche had a sleeping body, or a glow, that it has no more.
        cases = {
            "sleep_body": (self.build, replace(self.made, sleep_body=asleep.sleep_body)),
            "sleep_glow": (pipeline.build(quadruped(ASLEEP)), replace(asleep, pieces=self.made.pieces)),
        }
        for name, (build, made) in cases.items():
            with self.subTest(name):
                with self.assertRaises(reduce.Mismatch) as raised:
                    reduce.match(build, made)
                self.assertIn(name, str(raised.exception))
                self.assertNotIn("Head", str(raised.exception))
                self.assertNotIn("\n", str(raised.exception))


class WithoutBlender(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.build = pipeline.build(quadruped())

    def test_a_missing_blender_is_said_as_such(self):
        with mock.patch.object(blender, "find_blender", side_effect=blender.BlenderNotFound("no Blender")):
            with self.assertRaises(blender.BlenderNotFound):
                reduce.reduce(self.build)

    def test_a_run_that_fails_gives_nothing(self):
        with mock.patch.object(blender, "run", side_effect=blender.BlenderFailed("boom")):
            with self.assertRaises(blender.BlenderFailed):
                reduce.reduce(self.build)

    def test_a_run_that_leaves_a_mesh_out_fails_by_its_name(self):
        def half_done(script, args, timeout=0.0, outputs=()):
            np.savez(outputs[0], nothing=np.zeros(1))
            return "GEN_OK"

        with mock.patch.object(blender, "run", side_effect=half_done):
            with self.assertRaises(blender.BlenderFailed) as raised:
                reduce.reduce(self.build)
        self.assertIn("Body", str(raised.exception))

    def test_the_run_is_told_every_budget_and_what_comes_back_loses_its_slivers(self):
        lump = flat(tetrahedron() + [((5, 5, 5), (6, 5, 5), (5, 6, 5))])
        told = {}

        def with_a_sliver(script, args, timeout=0.0, outputs=()):
            told.update(json.loads(Path(args[1]).read_text(encoding="utf-8")))
            written = ("positions", "normals", "colors")
            np.savez(outputs[0], **{f"{name}/{field}": getattr(lump, field) for name in told for field in written})
            return "GEN_OK"

        with mock.patch.object(blender, "run", side_effect=with_a_sliver):
            made = reduce.reduce(self.build)
        far = reduce.far_budget(self.build.fiche)
        self.assertEqual(sorted(told.values()), sorted([*reduce.budgets(self.build).values(), far, far]))
        self.assertEqual(list(made.pieces), [piece.name for piece in self.build.pieces])
        for built in [*made.pieces.values(), made.far_sleep, made.far_stand]:
            self.assertEqual(mesh.triangle_count(built), 4)
            self.assertTrue(np.array_equal(built.positions, lump.positions[:12]))


    def test_the_run_is_told_the_sleeping_meshes_too(self):
        lump = flat(tetrahedron())
        written = ("positions", "normals", "colors")
        for what, text in (("with a glow", glowing(text=ASLEEP)), ("without one", ASLEEP), ("standing", "")):
            build = pipeline.build(quadruped(text)) if text else self.build
            told, given = {}, {}

            def as_told(script, args, timeout=0.0, outputs=()):
                with np.load(args[0]) as arrays:
                    given.update({name: arrays[name] for name in arrays.files})
                told.update(json.loads(Path(args[1]).read_text(encoding="utf-8")))
                np.savez(outputs[0], **{f"{name}/{field}": getattr(lump, field) for name in told for field in written})
                return "GEN_OK"

            with mock.patch.object(blender, "run", side_effect=as_told) as run:
                made = reduce.reduce(build)
            # One run of Blender for the pieces, the far meshes and the sleeping body.
            self.assertEqual(run.call_count, 1, what)
            lying = build.lying
            shells = {f"pieces/{piece.name}": piece.shell for piece in build.pieces}
            shells["far_sleep"], shells["far_stand"] = build.far_sleep, build.far_stand
            ceilings = {f"pieces/{name}": share for name, share in reduce.budgets(build).items()}
            ceilings["far_sleep"] = ceilings["far_stand"] = reduce.far_budget(build.fiche)
            if lying is not None:
                self.assertIs(build.far_sleep, lying.far, what)
                shells["sleep_body"] = lying.body
                ceilings.update(reduce.sleep_budgets(build))
                self.assertIn(800 - ceilings["sleep_body"] - ceilings.get("sleep_glow", 0), (0, 1), what)
            if lying is not None and lying.glow is not None:
                shells["sleep_glow"] = lying.glow
            self.assertEqual(told, ceilings, what)
            sent = ("positions", "triangles", "colors")
            self.assertEqual(sorted(given), sorted(f"{name}/{field}" for name in shells for field in sent), what)
            for name, shell in shells.items():
                for field in sent:
                    self.assertTrue(np.array_equal(given[f"{name}/{field}"], getattr(shell, field)), f"{what}: {name}")
            self.assertEqual(made.sleep_body is not None, "sleep_body" in shells, what)
            self.assertEqual(made.sleep_glow is not None, "sleep_glow" in shells, what)
        self.assertIsNone(made.sleep_body)

    def test_a_run_that_leaves_the_sleeping_body_out_fails_by_its_name(self):
        def without_it(script, args, timeout=0.0, outputs=()):
            lump, told = flat(tetrahedron()), json.loads(Path(args[1]).read_text(encoding="utf-8"))
            names = [name for name in told if name != reduce.SLEEP_BODY]
            np.savez(outputs[0], **{f"{name}/{f}": getattr(lump, f) for name in names for f in FIELDS[:3]})
            return "GEN_OK"

        with mock.patch.object(blender, "run", side_effect=without_it):
            with self.assertRaises(blender.BlenderFailed) as raised:
                reduce.reduce(pipeline.build(quadruped(ASLEEP)))
        self.assertIn("sleep_body", str(raised.exception))

    def test_the_sleeping_body_rests_at_zero(self):
        # What comes back of the body floats 0.3 studs over the ground, with a sliver far under
        # it; its glow is a stud over the ground, and the far mesh asleep and the pieces, 0.3.
        loose = [((5, -5, 5), (6, -5, 5), (5, -4, 5))]
        body, glow = lifted(flat(tetrahedron() + loose), 0.3), lifted(flat(tetrahedron(at=3.0)), 1.0)
        other = lifted(flat(tetrahedron()), 0.3)
        written = ("positions", "normals", "colors")

        def afloat(script, args, timeout=0.0, outputs=()):
            told = json.loads(Path(args[1]).read_text(encoding="utf-8"))
            back = {name: other for name in told}
            back[reduce.SLEEP_BODY], back[reduce.SLEEP_GLOW] = body, glow
            np.savez(outputs[0], **{f"{name}/{f}": getattr(built, f) for name, built in back.items() for f in written})
            return "GEN_OK"

        with mock.patch.object(blender, "run", side_effect=afloat):
            made = reduce.reduce(pipeline.build(quadruped(glowing(text=ASLEEP))))
        # The sliver is gone before the lowest point is looked for: the body is set down by the
        # 0.3 studs of what is left of it, and not lifted by the 4.7 the sliver was under.
        self.assertEqual(mesh.triangle_count(made.sleep_body), 4)
        self.assertEqual(float(made.sleep_body.positions[:, 1].min()), 0.0)
        down = np.asarray([0.0, 0.3, 0.0], dtype=np.float32)
        self.assertTrue(np.array_equal(made.sleep_body.positions, body.positions[:12] - down))
        # Its glow goes down as far as the body does, and so stays where it was on it.
        self.assertTrue(np.array_equal(made.sleep_glow.positions, glow.positions - down))
        self.assertAlmostEqual(float(made.sleep_glow.positions[:, 1].min()), 0.7, places=6)
        for moved, came in ((made.sleep_body, body), (made.sleep_glow, glow)):
            self.assertEqual(moved.positions.dtype, np.float32)
            self.assertTrue(np.array_equal(moved.normals, came.normals[: len(moved.normals)]))
            self.assertTrue(np.array_equal(moved.colors, came.colors[: len(moved.colors)]))
        # Nothing else is moved.
        for name, built in [*made.pieces.items(), ("far_sleep", made.far_sleep), ("far_stand", made.far_stand)]:
            self.assertTrue(np.array_equal(built.positions, other.positions), name)


@unittest.skipUnless(blender_available(), "needs Blender")
class Reduce(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        # Cells half the size of those of the other tests, so that every shell has several times
        # the triangles of its budget, and a second colour on a piece that glows.
        fiche = quadruped(glowing())
        cls.build = pipeline.build(replace(fiche, studs_per_brick=fiche.studs_per_brick / 2))
        cls.budgets = reduce.budgets(cls.build)
        cls.made = reduce.reduce(cls.build)

    def shells(self) -> list[tuple[str, smooth.Shell, mesh.Mesh, int]]:
        """Every mesh that was reduced: its name, its shell, what came back and its budget."""
        build, made, far = self.build, self.made, reduce.far_budget(self.build.fiche)
        found = [(piece.name, piece.shell, made.pieces[piece.name], self.budgets[piece.name]) for piece in build.pieces]
        found.append(("far_sleep", build.far_sleep, made.far_sleep, far))
        found.append(("far_stand", build.far_stand, made.far_stand, far))
        return found

    def test_every_piece_comes_back_at_or_under_its_budget(self):
        self.assertEqual(list(self.made.pieces), [piece.name for piece in self.build.pieces])
        for name, shell, built, budget in self.shells():
            self.assertGreater(len(shell.triangles), 2 * budget, name)
            self.assertLessEqual(mesh.triangle_count(built), budget, name)
            # And it is not far under it: the budget is there to be used.
            self.assertGreater(mesh.triangle_count(built), 0.8 * budget, name)

    def test_the_whole_creature_is_at_or_under_its_ceiling(self):
        near = sum(mesh.triangle_count(built) for built in self.made.pieces.values())
        self.assertLessEqual(near, self.build.fiche.triangles)
        self.assertGreater(near, 0.8 * self.build.fiche.triangles)

    def test_every_triangle_has_its_own_vertices_and_one_normal(self):
        for name, shell, built, _ in self.shells():
            count = mesh.triangle_count(built)
            self.assertEqual(len(built.positions), 3 * count, name)
            self.assertEqual(built.triangles.tolist(), np.arange(3 * count).reshape(count, 3).tolist(), name)
            self.assertEqual(
                [getattr(built, field).dtype for field in FIELDS],
                [np.float32, np.float32, np.uint8, np.uint32],
            )
            # One normal for the three corners of a triangle: a unit, the way the triangle winds.
            normals = built.normals.reshape(count, 3, 3)
            self.assertTrue((normals == normals[:, :1]).all(), name)
            a, b, c = (built.positions[built.triangles[:, i]].astype(np.float64) for i in range(3))
            facing = np.cross(b - a, c - a)
            flat_ones = np.linalg.norm(facing, axis=1) < 1e-9
            self.assertLess(int(flat_ones.sum()), 0.01 * count + 1, name)
            self.assertTrue(np.allclose(np.linalg.norm(normals[~flat_ones, 0], axis=1), 1.0, atol=1e-5), name)
            self.assertTrue((np.einsum("ij,ij->i", facing[~flat_ones], normals[~flat_ones, 0]) > 0).all(), name)
            # And the faces look outwards, round about the volume the shell had.
            had = volume_of(as_mesh(shell))
            self.assertGreater(volume_of(built), 0.6 * had, name)
            self.assertLess(volume_of(built), 1.05 * had, name)

    def test_every_triangle_is_of_one_colour_of_the_palette(self):
        palette = {tuple(colour) for colour in self.build.grid.palette}
        self.assertEqual(len(palette), 2)
        seen = set()
        for name, shell, built, _ in self.shells():
            colours = built.colors.reshape(-1, 3, 3)
            self.assertTrue((colours == colours[:, :1]).all(), name)
            worn = {tuple(colour) for colour in colours[:, 0].tolist()}
            # A piece comes back in the colours it went in.
            self.assertEqual(worn, {tuple(colour) for colour in np.unique(shell.colors, axis=0).tolist()}, name)
            seen |= worn
        self.assertEqual(seen, palette)
        self.assertEqual(len({tuple(c) for c in self.made.far_stand.colors.tolist()}), 2)

    def test_a_piece_keeps_its_box(self):
        side = self.build.grid.studs_per_brick
        for name, shell, built, _ in self.shells():
            cell = side * pipeline.FAR_COARSE if name.startswith("far") else side
            apart = np.abs(box(built.positions) - box(shell.positions))
            self.assertLess(float(apart.max()), 2.0 * cell, name)

    def test_a_shell_under_its_ceiling_keeps_every_triangle_and_is_only_smoothed(self):
        build = pipeline.build(quadruped())
        build = replace(build, fiche=replace(build.fiche, triangles=8000))
        budgets = reduce.budgets(build)
        made = reduce.reduce(build)
        for piece in build.pieces:
            self.assertLess(len(piece.shell.triangles), budgets[piece.name], piece.name)
            built = made.pieces[piece.name]
            self.assertEqual(mesh.triangle_count(built), len(piece.shell.triangles), piece.name)
            # Smoothing rounds the steps of the grid off, so the piece comes back a little smaller.
            had = volume_of(as_mesh(piece.shell))
            self.assertLess(volume_of(built), 0.99 * had, piece.name)
            self.assertGreater(volume_of(built), 0.5 * had, piece.name)

    def test_a_reduced_mesh_is_closed(self):
        # Every piece closed, also by its cut, is what leaves no way to see through a joint.
        for name, _, built, _ in self.shells():
            _, point_of = np.unique(built.positions, axis=0, return_inverse=True)
            corners = point_of.reshape(-1, 3)
            edges = np.concatenate([corners[:, [0, 1]], corners[:, [1, 2]], corners[:, [2, 0]]])
            _, uses = np.unique(np.sort(edges, axis=1), axis=0, return_counts=True)
            self.assertTrue((uses % 2 == 0).all(), name)

    def test_no_loose_sliver_is_left(self):
        for name, _, built, _ in self.shells():
            _, sizes = np.unique(reduce.islands(built), return_counts=True)
            self.assertTrue(len(sizes) == 1 or sizes.min() >= reduce.MIN_ISLAND_TRIS, name)


@unittest.skipUnless(blender_available(), "needs Blender")
class ReduceAsleep(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        # As in Reduce: cells half the size, so that the shells have several times their budget.
        fiche = quadruped(glowing(text=ASLEEP))
        cls.build = pipeline.build(replace(fiche, studs_per_brick=fiche.studs_per_brick / 2))
        cls.budgets = reduce.sleep_budgets(cls.build)
        cls.made = reduce.reduce(cls.build)

    def test_the_sleeping_body_comes_back_at_or_under_its_budget(self):
        lying, made = self.build.lying, self.made
        body, glow = self.budgets[reduce.SLEEP_BODY], self.budgets[reduce.SLEEP_GLOW]
        self.assertGreater(len(lying.body.triangles), 2 * body)
        self.assertLessEqual(mesh.triangle_count(made.sleep_body), body)
        self.assertGreater(mesh.triangle_count(made.sleep_body), 0.8 * body)
        self.assertGreater(len(lying.glow.triangles), 2 * glow)
        self.assertLessEqual(mesh.triangle_count(made.sleep_glow), glow)
        self.assertGreater(mesh.triangle_count(made.sleep_glow), 0.8 * glow)
        # The two together, under the ceiling of the fiche, as the pieces that came with them.
        asleep = mesh.triangle_count(made.sleep_body) + mesh.triangle_count(made.sleep_glow)
        self.assertLessEqual(asleep, min(self.build.fiche.triangles, checks.MAX_TRIS_NEAR))
        self.assertEqual(list(made.pieces), [piece.name for piece in self.build.pieces])
        for name, share in reduce.budgets(self.build).items():
            self.assertLessEqual(mesh.triangle_count(made.pieces[name]), share, name)

    def test_the_far_sleeping_mesh_is_at_or_under_the_far_budget(self):
        far = reduce.far_budget(self.build.fiche)
        self.assertIs(self.build.far_sleep, self.build.lying.far)
        self.assertGreater(len(self.build.lying.far.triangles), 2 * far)
        self.assertLessEqual(mesh.triangle_count(self.made.far_sleep), far)
        self.assertGreater(mesh.triangle_count(self.made.far_sleep), 0.8 * far)

    def test_the_reduced_sleeping_body_lies_on_the_ground_in_its_box_and_its_colours(self):
        lying, made, side = self.build.lying, self.made, self.build.grid.studs_per_brick
        self.assertEqual(float(made.sleep_body.positions[:, 1].min()), 0.0)
        for name, shell, built in (("body", lying.body, made.sleep_body), ("glow", lying.glow, made.sleep_glow)):
            self.assertLess(float(np.abs(box(built.positions) - box(shell.positions)).max()), 2.0 * side, name)
            worn = {tuple(colour) for colour in built.colors.tolist()}
            self.assertEqual(worn, {tuple(colour) for colour in np.unique(shell.colors, axis=0).tolist()}, name)
            self.assertEqual(len(built.positions), 3 * mesh.triangle_count(built), name)
            _, sizes = np.unique(reduce.islands(built), return_counts=True)
            self.assertTrue(len(sizes) == 1 or sizes.min() >= reduce.MIN_ISLAND_TRIS, name)
        self.assertNotEqual(
            {tuple(colour) for colour in made.sleep_body.colors.tolist()},
            {tuple(colour) for colour in made.sleep_glow.colors.tolist()},
        )


if __name__ == "__main__":
    unittest.main()
