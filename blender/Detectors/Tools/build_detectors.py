import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix

ASSET = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ASSET.parents[1] / "tools" / "blender"))
import shapes  # noqa: E402

SPACING = 3.0
GRAPHITE = (0.09, 0.1, 0.11)
ORANGE = (0.95, 0.45, 0.08)
STEEL = (0.7, 0.72, 0.75)


def revolve(name, profile, coll, axis="Y", center=(0.0, 0.0, 0.0), segments=24):
    bm = bmesh.new()
    rings = []
    for radius, t in profile:
        ring = []
        for k in range(segments):
            a = 2 * math.pi * k / segments
            u, v = radius * math.cos(a), radius * math.sin(a)
            if axis == "Y":
                ring.append(bm.verts.new((center[0] + u, center[1] - t, center[2] + v)))
            else:
                ring.append(bm.verts.new((center[0] + u, center[1] + v, center[2] + t)))
        rings.append(ring)
    for a, b in zip(rings, rings[1:]):
        for k in range(segments):
            j = (k + 1) % segments
            bm.faces.new((a[k], a[j], b[j], b[k]))
    for ring, (_, t) in ((rings[0], profile[0]), (rings[-1], profile[-1])):
        if axis == "Y":
            middle = bm.verts.new((center[0], center[1] - t, center[2]))
        else:
            middle = bm.verts.new((center[0], center[1], center[2] + t))
        for k in range(segments):
            bm.faces.new((ring[k], ring[(k + 1) % segments], middle))
    return shapes.finish(name, bm, coll)


def hot_cold(coll):
    grip = revolve(
        "HotCold_Grip",
        [(0.09, -0.36), (0.12, -0.33), (0.13, -0.26), (0.122, -0.1), (0.122, 0.1), (0.13, 0.22), (0.155, 0.28), (0.155, 0.34)],
        coll,
    )
    body = revolve(
        "HotCold_Body",
        [(0.1, 0.3), (0.105, 0.42), (0.098, 0.75), (0.12, 0.9), (0.165, 1.0), (0.17, 1.1), (0.155, 1.14)],
        coll,
    )
    lamp = revolve("HotCold_Lamp", [(0.11, 1.1), (0.14, 1.15), (0.135, 1.2), (0.11, 1.25), (0.06, 1.285)], coll)
    return [(grip, ORANGE), (body, GRAPHITE), (lamp, (0.3, 0.6, 1.0))]


def direction(coll):
    body = shapes.box("Direction_Body", (0, -0.42, 0), (0.62, 1.0, 0.2), 0.06, coll, 0.12)
    cutter = revolve("Cut", [(0.2, -0.3), (0.2, 0.3)], coll, "Z", (0, -0.55, 0))
    shapes.difference(body, cutter)
    bezel = shapes.torus("Direction_Bezel", (0, -0.55, 0.1), 0.235, 0.035, coll, 32, 8)
    antenna = revolve("Antenna", [(0.05, 0.9), (0.05, 1.02), (0.07, 1.08), (0.07, 1.14)], coll)
    shapes.union(bezel, [antenna])
    screen = revolve("Direction_Screen", [(0.205, -0.13), (0.205, 0.13)], coll, "Z", (0, -0.55, 0))
    needle = shapes.prism("Direction_Needle", [(0, -0.72), (0.06, -0.55), (0, -0.44), (-0.06, -0.55)], 0.17, 0.2, coll)
    return [(body, GRAPHITE), (bezel, ORANGE), (screen, (0.1, 0.9, 0.8)), (needle, (1.0, 0.25, 0.2))]


def radar(coll):
    body = shapes.box("Radar_Body", (0, -0.55, 0), (0.82, 0.8, 0.16), 0.06, coll, 0.12)
    cutter = revolve("Cut", [(0.3, -0.3), (0.3, 0.3)], coll, "Z", (0, -0.55, 0))
    shapes.difference(body, cutter)
    handle = shapes.box("Radar_Handle", (0, 0.08, 0), (0.26, 0.52, 0.24), 0.07, coll)
    rim = shapes.torus("Radar_Rim", (0, -0.55, 0.08), 0.33, 0.04, coll, 32, 8)
    shapes.union(rim, [handle])
    screen = revolve("Radar_Screen", [(0.305, -0.11), (0.305, 0.11)], coll, "Z", (0, -0.55, 0))
    sweep = shapes.box("Radar_Sweep", (0, -0.69, 0.16), (0.05, 0.27, 0.03), 0.0, coll, 0.05)
    return [(body, GRAPHITE), (rim, ORANGE), (screen, (0.1, 0.85, 0.3)), (sweep, (0.85, 1.0, 0.85))]


DETECTORS = {"HotCold": hot_cold, "Direction": direction, "Radar": radar}


def build():
    shapes.setup_scene()
    for index, (name, maker) in enumerate(DETECTORS.items()):
        coll = shapes.collection(name)
        for obj, color in maker(coll):
            obj.data.transform(Matrix.Translation((index * SPACING, 0, 0)))
            obj.data.name = obj.name
            shapes.shade(obj, 35)
            shapes.material(obj, obj.name, color)
            lo = [min(v.co[i] for v in obj.data.vertices) for i in range(3)]
            hi = [max(v.co[i] for v in obj.data.vertices) for i in range(3)]
            center = [(a + b) / 2 - (index * SPACING if i == 0 else 0) for i, (a, b) in enumerate(zip(lo, hi))]
            print(f"[build] {obj.name}: {len(obj.data.polygons)} faces, grip-relative center ({center[0]:.3f}, {center[1]:.3f}, {center[2]:.3f})")
    out = Path(sys.argv[sys.argv.index("--") + 1]) if "--" in sys.argv else ASSET / "Source" / "Detectors.blend"
    out.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out), relative_remap=True)


build()
