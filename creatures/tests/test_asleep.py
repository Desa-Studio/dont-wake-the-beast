import unittest
from dataclasses import replace

import numpy as np

from gen import asleep, clips, mesh, pipeline, sculpt, smooth
from gen.fiche import Asleep, Bend, Fiche, Joint
from gen.grid import Grid

from .helpers import ASLEEP, fiche_of, glowing, grid_from, groups, quadruped, vol

# ASLEEP up to its posture, which is the end of its text, and what the table of each joint says.
SKELETON, *_TABLES = ASLEEP.split("\n[asleep.pose.")
POSE = dict(table.strip().split("]\n", 1) for table in _TABLES)

SPARK, EYE = (255, 204, 0), (0, 255, 255)
# Eyes that glow, of a colour nothing else of the creature has.
EYES = """
[materials.eye]
main = "#00FFFF"
glow = true

[[bone]]
name = "Eyes"
parent = "Head"
pivot = [0.0, 1.3, -1.6]
glow = true

[[volume]]
name = "eye"
bone = "Eyes"
shape = "box"
a = [0.0, 1.35, -1.6]
radii = [0.4, 0.2, 0.2]
material = "eye"
"""
# The far level of the tests: cells twice the size, as `pipeline.FAR_COARSE`.
FAR = 2


def posed(**bends: str) -> Fiche:
    """ASLEEP in its posture, but for the joints of `bends`: each is left as its table says here."""
    tables = {**POSE, **bends}
    return quadruped(SKELETON + "".join(f"\n[asleep.pose.{joint}]\n{how}\n" for joint, how in tables.items()))


def standing() -> Fiche:
    """ASLEEP with its skeleton and no posture: not one joint is turned."""
    return quadruped(SKELETON)


def at(matrix: np.ndarray, point) -> np.ndarray:
    """Where a 4 x 4 matrix leaves a point."""
    return (matrix @ np.append(np.asarray(point, dtype=np.float64), 1.0))[:3]


def box(*shells: smooth.Shell) -> tuple[np.ndarray, np.ndarray]:
    """The lowest and the highest corner of the box that holds every one of `shells`."""
    corners = np.concatenate([made.positions for made in shells]).astype(np.float64)
    return corners.min(axis=0), corners.max(axis=0)


def centres(grid: Grid) -> np.ndarray:
    """The centre of every cell of a grid, in studs: an array of shape (nx, ny, nz, 3)."""
    shape = grid.occ.shape
    axes = [(np.arange(shape[i]) + 0.5 - grid.origin[i]) * grid.studs_per_brick for i in range(3)]
    return np.stack(np.meshgrid(*axes, indexing="ij"), axis=-1)


def far_cells(fiche: Fiche) -> sculpt.Sculpt:
    """The creature lying, in cells FAR times bigger: the ones its far mesh is made of."""
    return sculpt.sculpt(asleep.rig(fiche), pose=asleep.matrices(fiche), coarse=FAR, ground=asleep.GROUND)


def flat_on_the_ground(made: smooth.Shell) -> tuple[np.ndarray, np.ndarray]:
    """Which triangles of a shell have their three corners at y = 0, and the corners of those."""
    corners = made.positions[made.triangles].astype(np.float64)
    flat = (corners[:, :, 1] == 0.0).all(axis=1)
    return flat, corners[flat]


def has_colour(made: smooth.Shell, colour: tuple[int, int, int]) -> bool:
    return bool((made.colors == np.asarray(colour, dtype=np.uint8)).all(axis=1).any())


def buried_leg() -> Fiche:
    """A ball on the ground with a leg that dives under it and a hoof that comes up again, a stud ahead.

    The leg goes down and forward at 45 degrees from inside the ball, and where it ends, nine tenths
    of a stud under the ground, the hoof turns up at 45 degrees: all that joins it to the rest of
    the creature is under the ground.
    """
    joints = (
        Joint("Trunk", None, (0.0, 1.0, 0.0)),
        Joint("Arm", "Trunk", (0.0, 1.0, -0.8)),
        Joint("Hoof", "Arm", (0.0, 1.0, -2.8)),
    )
    pose = {
        "Trunk": Bend(shift=(0.0, -0.5, 0.0)),
        "Arm": Bend(turns=(("x", -45.0),)),
        "Hoof": Bend(turns=(("x", 90.0),)),
    }
    thin = (0.3, 0.3, 0.3)
    volumes = [
        replace(vol("body"), asleep="Trunk"),
        replace(vol("leg", shape="capsule", a=(0.0, 1.0, -0.8), b=(0.0, 1.0, -2.8), radii=thin), asleep="Arm"),
        replace(vol("hoof", shape="capsule", a=(0.0, 1.0, -2.8), b=(0.0, 1.0, -4.4), radii=thin), asleep="Hoof"),
    ]
    return replace(fiche_of(volumes), asleep=Asleep("A leg under the ground", "left", joints, pose))


class Rig(unittest.TestCase):
    def test_the_rig_hangs_every_volume_from_its_joint_and_cuts_at_the_ground(self):
        fiche = quadruped(ASLEEP + EYES)
        rig = asleep.rig(fiche)
        # Its bones are the joints, and one more that never moves: the ground.
        joints = [(joint.name, joint.parent, joint.pivot) for joint in fiche.asleep.joints]
        bones = [(bone.name, bone.parent, bone.pivot) for bone in rig.bones]
        self.assertEqual(bones, joints + [("Ground", None, (0.0, 0.0, 0.0))])
        self.assertFalse(any(bone.glow for bone in rig.bones))
        self.assertEqual(asleep.GROUND, "Ground")
        # Every volume hangs from its joint; the ones of the eyes are left out.
        self.assertIn("eye", [volume.name for volume in fiche.volumes])
        hung = [(volume.name, volume.asleep) for volume in fiche.volumes if volume.name != "eye"]
        self.assertEqual([(volume.name, volume.bone) for volume in rig.volumes[:-1]], hung)
        # The last one is the ground: a cut that takes away everything under y = 0.
        ground = rig.volumes[-1]
        self.assertEqual((ground.name, ground.bone, ground.cut, ground.shape), ("Ground", "Ground", True, "box"))
        self.assertEqual(ground.a[1] + ground.radii[1], 0.0)
        # The fiche is as it was.
        self.assertEqual(fiche, quadruped(ASLEEP + EYES))

    def test_a_fiche_without_a_sleeping_skeleton_has_no_rig(self):
        makers = {"rig": asleep.rig, "matrices": asleep.matrices, "lie": lambda fiche: asleep.lie(fiche, FAR)}
        for name, make in makers.items():
            with self.subTest(name):
                with self.assertRaises(ValueError) as caught:
                    make(quadruped())
                self.assertIn("[asleep]", str(caught.exception))

    def test_the_names_of_the_sleeping_meshes(self):
        self.assertEqual((asleep.BODY, asleep.GLOW), ("SleepBody", "SleepGlow"))


class Matrices(unittest.TestCase):
    def test_there_is_a_matrix_for_every_joint_and_it_moves_nothing_when_nothing_is_turned(self):
        fiche = standing()
        self.assertEqual(fiche.asleep.pose, {})
        moves = asleep.matrices(fiche)
        self.assertEqual(list(moves), [joint.name for joint in fiche.asleep.joints])
        for joint, move in moves.items():
            with self.subTest(joint):
                self.assertTrue(np.array_equal(move, np.eye(4)))

    def test_a_joint_carries_its_children(self):
        fiche = posed(Trunk="", ArmL="rx = 90.0")
        shoulder, wrist = (-0.5, 0.8, -0.7), (-0.5, 0.3, -0.7)
        moves = asleep.matrices(fiche)
        # The wrist hangs half a stud under the shoulder. The arm turned 90 degrees forward, the
        # pivot of the hoof ends half a stud in front of the shoulder, which is -z, and level with it.
        self.assertTrue(np.allclose(at(moves["HoofL"], wrist), (-0.5, 0.8, -1.2)))
        # The shoulder itself stays, and the other arm is as its own table says: 80 degrees forward.
        self.assertTrue(np.allclose(at(moves["ArmL"], shoulder), shoulder))
        lift, reach = 0.5 * np.cos(np.radians(80.0)), 0.5 * np.sin(np.radians(80.0))
        self.assertTrue(np.allclose(at(moves["ArmR"], (0.5, 0.3, -0.7)), (0.5, 0.8 - lift, -0.7 - reach)))
        # The root carries everything: let down, the shoulder and the wrist go down with it.
        lower = asleep.matrices(posed(Trunk="ty = -0.65", ArmL="rx = 90.0"))
        self.assertTrue(np.allclose(at(lower["ArmL"], shoulder), (-0.5, 0.15, -0.7)))
        self.assertTrue(np.allclose(at(lower["HoofL"], wrist), (-0.5, 0.15, -1.2)))

    def test_turns_are_made_in_the_order_they_are_written(self):
        pivot, nose = np.asarray((0.0, 1.3, -1.0)), (0.0, 1.3, -2.0)

        def head(turns: str) -> np.ndarray:
            return asleep.matrices(posed(Trunk="", Head=f"turns = {turns}"))["Head"]

        # The nose is a stud in front of the pivot. Turned to the creature's left, which is -x,
        # the turn about x that comes after spins it on itself and leaves it there.
        self.assertTrue(np.allclose(at(head('[["y", 90.0], ["x", 90.0]]'), nose), pivot + (-1.0, 0.0, 0.0)))
        # Lifted first, it points up, and the turn about y that comes after leaves it there.
        self.assertTrue(np.allclose(at(head('[["x", 90.0], ["y", 90.0]]'), nose), pivot + (0.0, 1.0, 0.0)))

    def test_a_turn_by_rx_ry_and_rz_is_the_one_of_a_clip(self):
        head = asleep.matrices(posed(Trunk="", Head="rx = 20.0\nry = -35.0\nrz = 50.0"))["Head"]
        self.assertTrue(np.allclose(head[:3, :3], clips._turn(20.0, -35.0, 50.0)))
        self.assertTrue(np.allclose(at(head, (0.0, 1.3, -1.0)), (0.0, 1.3, -1.0)))
        # Each axis alone, too: the same way round as in a clip.
        for axis, angles in (("x", (30.0, 0.0, 0.0)), ("y", (0.0, 30.0, 0.0)), ("z", (0.0, 0.0, 30.0))):
            with self.subTest(axis):
                alone = asleep.matrices(posed(Trunk="", Head=f'turns = [["{axis}", 30.0]]'))["Head"]
                self.assertTrue(np.allclose(alone[:3, :3], clips._turn(*angles)))

    def test_a_soft_part_is_scaled_about_its_pivot(self):
        moves = asleep.matrices(posed(Trunk="sy = 0.5"))
        pivot = (0.0, 1.2, 0.0)
        self.assertTrue(np.allclose(at(moves["Trunk"], pivot), pivot))
        # Half as tall over its pivot and under it, and as wide and as long as it was.
        self.assertTrue(np.allclose(at(moves["Trunk"], (0.3, 1.8, 0.5)), (0.3, 1.5, 0.5)))
        self.assertTrue(np.allclose(at(moves["Trunk"], (0.3, 0.2, 0.5)), (0.3, 0.7, 0.5)))
        # What hangs from it is flattened with it: the pivot of the head was a tenth of a stud over
        # the one of the trunk, and is half of that over it.
        self.assertTrue(np.allclose(at(moves["Head"], (0.0, 1.3, -1.0)), (0.0, 1.25, -1.0)))

    def test_a_joint_is_shifted_where_it_stands_after_it_turns(self):
        head = asleep.matrices(posed(Trunk="", Head="rx = 90.0\ntz = -0.25"))["Head"]
        # The pivot goes a quarter of a stud forward, whatever the turn.
        self.assertTrue(np.allclose(at(head, (0.0, 1.3, -1.0)), (0.0, 1.3, -1.25)))


class Lie(unittest.TestCase):
    def test_with_nothing_turned_it_is_the_standing_creature(self):
        fiche = standing()
        lying = asleep.lie(fiche, FAR)
        # ASLEEP has no eyes and nothing of it glows, so its sleeping body is the whole creature.
        self.assertIsNone(lying.glow)
        grid, _ = grid_from(fiche)
        side = fiche.studs_per_brick
        self.assertEqual(lying.grid.studs_per_brick, side)
        # Its cells are the ones of the creature standing: all of them, as none is under the ground.
        cells = np.round(centres(grid)[grid.occ], 4)
        self.assertGreater(float(cells[:, 1].min()), 0.0)
        self.assertEqual(np.round(centres(lying.grid)[lying.grid.occ], 4).tolist(), cells.tolist())
        # And its box, the one of the standing creature made smooth: within a cell, as the ground
        # cuts the half tenth of a stud that the round feet go under it.
        low, high = box(lying.body)
        there_low, there_high = box(smooth.shell(fiche, grid, grid.occ))
        self.assertLess(float(np.abs(low - there_low).max()), side)
        self.assertLess(float(np.abs(high - there_high).max()), side)
        self.assertTrue(np.allclose(high, there_high, atol=1e-6))
        self.assertTrue(np.allclose(low[[0, 2]], there_low[[0, 2]], atol=1e-6))

    def test_what_is_under_the_ground_is_cut_flat(self):
        lying = asleep.lie(quadruped(ASLEEP), FAR)
        for name, made in (("body", lying.body), ("far", lying.far)):
            with self.subTest(name):
                self.assertEqual(float(made.positions[:, 1].min()), 0.0)
                flat, corners = flat_on_the_ground(made)
                self.assertTrue(flat.any())
                # The faces on the ground are of its skin, and they look down.
                self.assertTrue(made.outer[flat].all())
                normals = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
                self.assertTrue((normals[:, 1] < 0.0).all())
                self.assertTrue(np.allclose(normals[:, [0, 2]], 0.0))

    def test_no_corner_of_the_mesh_ends_under_the_ground(self):
        # Let down until only the top of its back and of its head are left, the skin meets the
        # ground at a shallow slope: the corners brought onto it there overshoot, and are put back.
        lying = asleep.lie(posed(Trunk="ty = -1.5"), FAR)
        for name, made in (("body", lying.body), ("far", lying.far)):
            with self.subTest(name):
                self.assertEqual(float(made.positions[:, 1].min()), 0.0)

    def test_it_rests_on_the_far_cells_that_touch_the_ground(self):
        fiche = quadruped(ASLEEP)
        lying = asleep.lie(fiche, FAR)
        near, far = lying.grid, far_cells(fiche)
        self.assertEqual(far.studs_per_brick, FAR * near.studs_per_brick)
        # The cells of the lowest layer of a grid touch the ground: each rests on its face. They
        # are counted on the far cells, as what the ground cut is: 20 of them, of 0.375 studs.
        touching = int(far.occ[:, 0, :].sum())
        self.assertEqual(touching, 20)
        self.assertAlmostEqual(lying.rests, touching * far.studs_per_brick**2)
        self.assertAlmostEqual(lying.rests, 2.8125)
        # The cells of the near level are not the measure: of those, 82 touch it.
        on_near = int(near.occ[:, 0, :].sum()) * near.studs_per_brick**2
        self.assertEqual(int(near.occ[:, 0, :].sum()), 82)
        self.assertNotAlmostEqual(lying.rests, on_near)
        self.assertAlmostEqual(asleep.lie(fiche, 1).rests, on_near)
        # It lies on more than a tenth of what it takes up.
        self.assertGreater(lying.rests, 0.1 * lying.footprint[0] * lying.footprint[1])

    def test_the_flat_faces_are_under_the_cells_it_rests_on(self):
        fiche = quadruped(ASLEEP)
        lying = asleep.lie(fiche, FAR)
        # The flat faces of each mesh are under the cells of its grid that touch the ground, and
        # are fewer: at the rim the skin is round, and the corners of a cell there go up onto it.
        for name, made, occ, side, origin in (
            ("body", lying.body, lying.grid.occ, lying.grid.studs_per_brick, lying.grid.origin),
            ("far", lying.far, (far := far_cells(fiche)).occ, far.studs_per_brick, far.origin),
        ):
            with self.subTest(name):
                _, corners = flat_on_the_ground(made)
                under = np.floor(corners.mean(axis=1) / side + np.asarray(origin)).astype(int)
                self.assertTrue(occ[under[:, 0], 0, under[:, 2]].all())
                twice = np.cross(corners[:, 1] - corners[:, 0], corners[:, 2] - corners[:, 0])
                area = float(np.linalg.norm(twice, axis=1).sum() / 2.0)
                self.assertGreater(area, 0.0)
                self.assertLess(area, float(occ[:, 0, :].sum()) * side * side)
        # Nothing of it is in the air, and its box is the one of its near mesh.
        self.assertEqual(lying.adrift, 0)
        low, high = box(lying.body)
        self.assertTrue(np.allclose(lying.footprint, (high[0] - low[0], high[2] - low[2])))

    def test_a_hoof_cut_off_by_the_ground_still_lies_there(self):
        lying = asleep.lie(buried_leg(), FAR)
        grid = lying.grid
        hoof = grid.occ & (grid.bone == grid.bones.index("Hoof"))
        self.assertTrue(hoof.any())
        # Over the ground it is joined to nothing: the leg that carries it is under it.
        self.assertEqual(groups(grid.occ), 2)
        self.assertEqual(groups(hoof), 1)
        self.assertEqual(groups(grid.occ & ~hoof), 1)
        # Its cells are in the mesh, near and far: they reach as far forward as the hoof does.
        front = float(centres(grid)[hoof][:, 2].min())
        self.assertLess(front, -3.0)
        self.assertLess(float(lying.body.positions[:, 2].min()), front)
        self.assertLess(float(lying.far.positions[:, 2].min()), front + FAR * grid.studs_per_brick)
        # It lies on the ground, so it is not adrift.
        self.assertEqual(lying.adrift, 0)

    def test_the_eyes_are_left_out(self):
        fiche = quadruped(ASLEEP + EYES)
        # Standing it has them.
        self.assertIn(EYE, pipeline.build(fiche).grid.palette)
        lying = asleep.lie(fiche, FAR)
        self.assertNotIn(EYE, lying.grid.palette)
        self.assertNotIn("Eyes", lying.grid.bones)
        for name, made in (("body", lying.body), ("far", lying.far)):
            with self.subTest(name):
                self.assertFalse(has_colour(made, EYE))
        # Nothing else of it glows.
        self.assertIsNone(lying.glow)

    def test_what_glows_is_a_mesh_apart(self):
        with self.subTest("a spark on the head"):
            lying = asleep.lie(quadruped(glowing(text=ASLEEP)), FAR)
            self.assertIsInstance(lying.glow, smooth.Shell)
            self.assertTrue((lying.glow.colors == np.asarray(SPARK, dtype=np.uint8)).all())
            self.assertFalse(has_colour(lying.body, SPARK))
            # The spark stands on the head, which the posture lets down with the trunk.
            low, high = box(lying.glow)
            self.assertTrue(np.allclose((low + high) / 2.0, (0.0, 1.9 - 0.65, -1.3), atol=lying.grid.studs_per_brick))
            # Far it is one mesh, with the spark in it.
            self.assertTrue(has_colour(lying.far, SPARK))
            self.assertTrue(lying.far.outer.all())
            # The two meshes are cut against each other, and the box is of both.
            self.assertFalse(lying.glow.outer.all())
            low, high = box(lying.body, lying.glow)
            self.assertTrue(np.allclose(lying.footprint, (high[0] - low[0], high[2] - low[2])))
        with self.subTest("a spark and eyes"):
            lying = asleep.lie(quadruped(glowing(text=ASLEEP) + EYES), FAR)
            self.assertTrue((lying.glow.colors == np.asarray(SPARK, dtype=np.uint8)).all())
            self.assertFalse(has_colour(lying.body, SPARK) or has_colour(lying.body, EYE))
        with self.subTest("nothing that glows"):
            self.assertIsNone(asleep.lie(quadruped(ASLEEP), FAR).glow)

    def test_the_far_one_has_cells_twice_the_size(self):
        lying = asleep.lie(quadruped(ASLEEP), FAR)
        far_cell = FAR * lying.grid.studs_per_brick
        # The same creature in the same posture: the box of one is within a far cell of the other.
        low, high = box(lying.body)
        far_low, far_high = box(lying.far)
        self.assertLess(float(np.abs(low - far_low).max()), far_cell)
        self.assertLess(float(np.abs(high - far_high).max()), far_cell)
        # It is whole, and of fewer faces.
        self.assertTrue(lying.far.outer.all())
        self.assertLess(len(lying.far.triangles), len(lying.body.triangles) / 2)
        # With cells of the same size it has the faces of the near one.
        self.assertEqual(len(asleep.lie(quadruped(ASLEEP), 1).far.triangles), len(lying.body.triangles))

    def test_the_snout_goes_with_its_joint(self):
        with self.subTest("let down with the trunk"):
            fiche = quadruped(ASLEEP)
            lying = asleep.lie(fiche, FAR)
            self.assertTrue(np.allclose(lying.snout, (0.0, 1.3 - 0.65, -1.75)))
        with self.subTest("the head tipped nose down"):
            fiche = posed(Head="rx = -30.0")
            lying = asleep.lie(fiche, FAR)
            # Three quarters of a stud in front of the pivot of the head, turned 30 degrees down
            # about it, and let down with the trunk.
            self.assertTrue(np.allclose(lying.snout, (0.0, 1.3 - 0.375 - 0.65, -1.0 - 0.75 * np.cos(np.radians(30.0)))))
            self.assertTrue(np.allclose(lying.snout, at(asleep.matrices(fiche)["Head"], fiche.points["snout"][1])))
            self.assertIsInstance(lying.snout, tuple)
        with self.subTest("on a joint that is not the one of its bone"):
            # Its bone is the head, but asleep it hangs from the trunk: the head tips without it.
            text = SKELETON.replace('bone = "Head"\nasleep = "Head"\nat', 'bone = "Head"\nasleep = "Trunk"\nat')
            self.assertNotEqual(text, SKELETON)
            fiche = quadruped(text + "\n[asleep.pose.Trunk]\nty = -0.65\n\n[asleep.pose.Head]\nrx = -30.0\n")
            self.assertEqual(fiche.points["snout"][0], "Head")
            self.assertTrue(np.allclose(asleep.lie(fiche, FAR).snout, (0.0, 1.3 - 0.65, -1.75)))
        with self.subTest("a creature without a snout"):
            text = ASLEEP.replace('[points.snout]\nbone = "Head"\nasleep = "Head"\nat = [0.0, 1.3, -1.75]\n', "")
            self.assertNotEqual(text, ASLEEP)
            self.assertIsNone(asleep.lie(quadruped(text), FAR).snout)

    def test_what_the_ground_cut_is_counted_on_the_far_cells(self):
        fiche = quadruped(ASLEEP)
        # Sculpted without a ground, 2 of its 56 far cells have their centre under it.
        self.assertAlmostEqual(asleep.lie(fiche, FAR).sunk, 2 / 56)
        # The cells of the near level are not the measure: of those, 32 of 448 are under it.
        self.assertAlmostEqual(asleep.lie(fiche, 1).sunk, 32 / 448)
        # Standing on the ground, nothing of it is cut.
        self.assertEqual(asleep.lie(standing(), FAR).sunk, 0.0)

    def test_a_creature_let_down_too_far_is_mostly_sunk(self):
        lying = asleep.lie(posed(Trunk="ty = -1.5"), FAR)
        self.assertGreater(lying.sunk, 0.3)
        self.assertLessEqual(lying.sunk, 1.0)
        # What is left over the ground lies on it.
        self.assertGreater(lying.rests, 0.0)
        self.assertEqual(lying.adrift, 0)

    def test_a_creature_held_over_the_ground_rests_on_nothing(self):
        lying = asleep.lie(posed(Trunk="ty = 1.0"), FAR)
        self.assertEqual(lying.rests, 0.0)
        # Every one of its cells is adrift.
        self.assertGreater(lying.adrift, 0)
        self.assertEqual(lying.adrift, int(lying.grid.occ.sum()))
        self.assertEqual(lying.sunk, 0.0)
        self.assertGreater(float(lying.body.positions[:, 1].min()), 0.5)

    def test_a_part_held_over_the_ground_is_adrift(self):
        # The spark taken off the head: two studs over where it stood.
        fiche = quadruped(glowing(text=ASLEEP))
        spark = next(index for index, volume in enumerate(fiche.volumes) if volume.name == "spark")
        volumes = list(fiche.volumes)
        volumes[spark] = replace(volumes[spark], a=(0.0, 3.9, -1.3))
        lying = asleep.lie(replace(fiche, volumes=tuple(volumes)), FAR)
        cells = lying.grid.occ & (centres(lying.grid)[..., 1] > 2.5)
        self.assertGreater(int(cells.sum()), 0)
        self.assertEqual(lying.adrift, int(cells.sum()))

    def test_a_creature_wholly_under_the_ground_is_told_what_to_raise(self):
        with self.assertRaises(mesh.EmptyPiece) as raised:
            asleep.lie(posed(Trunk="ty = -10.0"), FAR)
        self.assertIn("[asleep] leaves nothing of it over the ground", str(raised.exception))
        self.assertIn("raise the `ty` of its root joint, Trunk", str(raised.exception))

    def test_a_creature_with_only_its_glow_over_the_ground_is_told_what_to_raise(self):
        # A spark two studs over the head is the only thing left when the rest goes under.
        fiche = quadruped(glowing(text=SKELETON + "\n[asleep.pose.Trunk]\nty = -2.5\n"))
        volumes = [replace(v, a=(0.0, 3.9, -1.3)) if v.name == "spark" else v for v in fiche.volumes]
        with self.assertRaises(mesh.EmptyPiece) as raised:
            asleep.lie(replace(fiche, volumes=tuple(volumes)), FAR)
        self.assertIn("[asleep] leaves only what glows of it over the ground", str(raised.exception))
        self.assertIn("raise the `ty` of its root joint, Trunk", str(raised.exception))

    def test_every_cell_says_the_bone_it_hangs_from_awake(self):
        fiche = quadruped(glowing(text=ASLEEP))
        lying = asleep.lie(fiche, FAR)
        self.assertEqual(lying.bone.shape, lying.grid.occ.shape)
        found = {fiche.bones[index].name for index in np.unique(lying.bone[lying.grid.occ])}
        self.assertEqual(found, {bone.name for bone in fiche.bones})
        # The spark and the head hang from one joint, and are told apart by their bones.
        joint = lying.grid.bone == lying.grid.bones.index("Head")
        for name in ("Head", "Spark"):
            cells = lying.grid.occ & (lying.bone == fiche.bone_index(name))
            self.assertTrue(cells.any() and joint[cells].all(), name)


if __name__ == "__main__":
    unittest.main()
