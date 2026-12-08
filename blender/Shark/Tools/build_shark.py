import math
import sys
from pathlib import Path

import bpy

ASSET = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ASSET.parents[1] / "tools" / "blender"))
import shapes  # noqa: E402

SEGMENTS = 20
PROFILE = [
    (-5.0, 0.12, 0.1, -0.1),
    (-4.7, 0.38, 0.32, -0.08),
    (-4.1, 0.72, 0.62, -0.02),
    (-3.1, 1.05, 0.95, 0.0),
    (-1.8, 1.25, 1.15, 0.02),
    (-0.5, 1.25, 1.12, 0.02),
    (0.8, 1.0, 0.95, 0.02),
    (2.0, 0.65, 0.62, 0.02),
    (2.9, 0.36, 0.4, 0.02),
    (3.5, 0.22, 0.3, 0.02),
]
TOP = (115 / 255, 128 / 255, 140 / 255)
BELLY = (228 / 255, 232 / 255, 236 / 255)


def body(coll):
    rings = []
    for index, (y, rx, rz, cz) in enumerate(PROFILE):
        phase = 0.5 * (index % 2)
        rings.append(
            [
                (rx * math.cos(2 * math.pi * (i + phase) / SEGMENTS), y, cz + rz * math.sin(2 * math.pi * (i + phase) / SEGMENTS))
                for i in range(SEGMENTS)
            ]
        )
    return shapes.loft("Shark_Body", rings, coll)


def fin(name, outline, thickness, coll, axis="X", taper=0.35):
    half = thickness / 2
    cx = sum(p[0] for p in outline) / len(outline)
    cy = sum(p[1] for p in outline) / len(outline)
    def lift(points, offset, scale):
        result = []
        for a, b in points:
            a2, b2 = cx + (a - cx) * scale, cy + (b - cy) * scale
            if axis == "X":
                result.append((offset, a2, b2))
            else:
                result.append((a2, b2, offset))
        return result
    rings = [lift(outline, -half, 1.0), lift(outline, half, 1.0)]
    return shapes.loft(name, rings, coll)


def build():
    shapes.setup_scene()
    coll = shapes.collection("Shark")
    shark = body(coll)
    parts = [
        fin("Dorsal", [(-1.3, 0.75), (0.5, 0.75), (1.0, 2.6)], 0.3, coll),
        fin("TailUpper", [(2.75, -0.15), (3.3, 0.55), (4.0, 1.4), (4.75, 2.35), (4.55, 1.25), (4.05, 0.05)], 0.26, coll),
        fin("TailLower", [(2.85, 0.12), (3.5, -0.5), (4.3, -1.5), (4.25, -0.6), (3.95, 0.1)], 0.26, coll),
        fin("FinLeft", [(-0.45, -1.75), (-0.45, -0.45), (-2.9, 0.4)], 0.2, coll, axis="Z"),
        fin("FinRight", [(0.45, -1.75), (0.45, -0.45), (2.9, 0.4)], 0.2, coll, axis="Z"),
    ]
    for side in ("FinLeft", "FinRight"):
        obj = bpy.data.objects[side]
        for v in obj.data.vertices:
            v.co.z += -0.55 - abs(v.co.x) * 0.25
    shapes.union(shark, parts)
    shapes.shade(shark, 40)
    shapes.vertex_colors(shark, lambda co, no: tuple(BELLY[i] + (TOP[i] - BELLY[i]) * min(max((co.z + 0.2) / 0.45, 0), 1) for i in range(3)))
    shapes.material(shark, "SharkSkin", (1, 1, 1))
    eye_left = shapes.sphere("Shark_Eyes", (-0.8, -3.55, 0.32), 0.15, coll, 2)
    eye_right = shapes.sphere("EyeRight", (0.8, -3.55, 0.32), 0.15, coll, 2)
    shapes.union(eye_left, [eye_right])
    shapes.shade(eye_left, 80)
    shapes.material(eye_left, "SharkEye", (0.02, 0.02, 0.03))
    out = Path(sys.argv[sys.argv.index("--") + 1]) if "--" in sys.argv else ASSET / "Source" / "Shark.blend"
    out.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out), relative_remap=True)
    for obj in coll.objects:
        d = obj.dimensions
        print(f"[build] {obj.name}: {len(obj.data.polygons)} faces, {d.x:.2f} x {d.y:.2f} x {d.z:.2f}")


build()
