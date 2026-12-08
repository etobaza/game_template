import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

ASSET = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ASSET.parents[1] / "tools" / "blender"))
import shapes  # noqa: E402

BOW_Y = -36.0
LENGTH = 68.0
BEAM = 11.0
WALL = 2.2
WALL_THICK = 0.55
CROWN = 0.45
COCKPIT_START = -9.0
COCKPIT_END = 31.5
STATIONS = 48
WALL_LEVELS = [1.7, 0.7]
BANDS = [0.25, 0.45, 0.55, 0.68, 1.0]
WINDOWS = (-27.0, -12.5)
HARDTOP_Z = 10.65
LADDER_X = 8.0
LADDER_Y = 36.35

WHITE = (0.95, 0.96, 0.97)
STRIPE = (0.10, 0.25, 0.45)
BOTTOM = (0.07, 0.11, 0.20)
WINDOW = (0.06, 0.08, 0.11)
TEAK = (0.62, 0.44, 0.27)


def beam(t):
    if t < 0.5:
        return 0.35 + (BEAM - 0.35) * math.sin(math.pi / 2 * t / 0.5) ** 0.75
    return BEAM - 0.6 * ((t - 0.5) / 0.5) ** 2


def deck(t):
    return 2.5 + 2.0 * max(0.0, 1 - t / 0.42) ** 2


def keel(t):
    return -3.0 + 5.6 * max(0.0, 1 - t / 0.35) ** 2


def chine(t):
    bc = 0.9 * beam(t)
    rise = 0.38 + 0.6 * max(0.0, 1 - t / 0.5) ** 1.5
    return bc, min(keel(t) + rise * bc, deck(t) - 0.8)


def station_y(t):
    return BOW_Y + LENGTH * t


def t_of(y):
    return min(max((y - BOW_Y) / LENGTH, 0.0), 1.0)


def top_at(t, x=None):
    b = beam(t)
    crown = 0.0 if x is None else CROWN * (1 - (x / b) ** 2)
    return deck(t) + WALL + crown


def hull_ring(t):
    b, zd, zk = beam(t), deck(t), keel(t)
    bc, zc = chine(t)
    across = []
    for i in range(11):
        x = -b + 2 * b * i / 10
        across.append((x, top_at(t, x)))
    side = [(b, zd + level) for level in WALL_LEVELS] + [(b, zd)]
    for s in BANDS:
        side.append((bc + (b - bc) * (1 - s) ** 0.7, zd + (zc - zd) * s))
    inner = max(bc - 0.6, 0.75 * bc)
    zi = zc - 0.1
    side.append((inner, zi))
    for j in (1, 2, 3):
        x = inner * (1 - j / 4)
        side.append((x, zk + (zi - zk) * (x / inner) ** 1.1))
    side.append((0.0, zk))
    port = [(-x, z) for x, z in reversed(side[:-1])]
    y = station_y(t)
    return [(x, y, z) for x, z in across + side + port[:-1]]


def cockpit_ring(t):
    bi = beam(t) - WALL_THICK
    zd = deck(t)
    floor = []
    for i in range(11):
        x = -bi + 2 * bi * i / 10
        floor.append((x, zd + 0.15 * (1 - (x / bi) ** 2)))
    high = top_at(t, 0) + 2.0
    y = station_y(t)
    return [(x, y, z) for x, z in floor + [(bi, high), (0.0, high + 0.4), (-bi, high)]]


def hull(coll):
    ts = [(k / STATIONS) ** 1.15 for k in range(STATIONS + 1)]
    obj = shapes.loft("Speedboat_Hull", [hull_ring(t) for t in ts], coll)
    start, end = t_of(COCKPIT_START), t_of(COCKPIT_END)
    cutter = shapes.loft("Cockpit", [cockpit_ring(start + (end - start) * k / 30) for k in range(31)], coll)
    shapes.difference(obj, cutter)
    for x in (-7.2, 7.2):
        sill = deck(1.0) + 0.45
        shapes.difference(obj, shapes.box("Door", (x, 32.0, sill + 1.5), (4.4, 2.0, 3.0), 0.0, coll))
    return obj


def hull_color(co, normal):
    t = t_of(co.y)
    zd = deck(t)
    if normal.z > 0.6:
        inside = COCKPIT_START + 0.2 < co.y < COCKPIT_END + 0.2 and co.z < top_at(t, 0) - 0.3
        return TEAK if inside else WHITE
    if normal.y > 0.9 and co.y > 31.9:
        return BOTTOM if co.z < -0.2 else WHITE
    height = co.z - zd
    if WINDOWS[0] < co.y < WINDOWS[1] and WALL_LEVELS[1] < height < WALL_LEVELS[0] and abs(normal.z) < 0.6:
        return WINDOW
    _, zc = chine(t)
    s = -height / max(zd - zc, 0.01)
    if s < 0.45:
        return WHITE
    if s < 0.55:
        return STRIPE
    if s < 0.68:
        return WHITE
    return BOTTOM


def face_colors(obj, color_of):
    mesh = obj.data
    attribute = mesh.color_attributes.new("Color", "BYTE_COLOR", "CORNER")
    for poly in mesh.polygons:
        color = color_of(poly.center, poly.normal)
        for index in poly.loop_indices:
            attribute.data[index].color_srgb = (*color, 1.0)
    mesh.color_attributes.active_color = attribute
    mesh.color_attributes.render_color_index = mesh.color_attributes.active_color_index


def tube(name, points, radius, coll, sides=10):
    rings = []
    for index, point in enumerate(points):
        p = Vector(point)
        before = Vector(points[max(index - 1, 0)])
        after = Vector(points[min(index + 1, len(points) - 1)])
        tangent = (after - before).normalized()
        side = tangent.cross(Vector((0, 0, 1)))
        if side.length < 0.1:
            side = tangent.cross(Vector((1, 0, 0)))
        side.normalize()
        up = side.cross(tangent).normalized()
        phase = 0.5 * (index % 2)
        ring = []
        for k in range(sides):
            a = 2 * math.pi * (k + phase) / sides
            ring.append(tuple(p + (side * math.cos(a) + up * math.sin(a)) * radius))
        rings.append(ring)
    bm = bmesh.new()
    loops = [[bm.verts.new(p) for p in ring] for ring in rings]
    for a, b in zip(loops, loops[1:]):
        for k in range(sides):
            j = (k + 1) % sides
            bm.faces.new((a[k], a[j], b[j], b[k]))
    for loop, point in ((loops[0], points[0]), (loops[-1], points[-1])):
        center = bm.verts.new(point)
        for k in range(sides):
            bm.faces.new((loop[k], loop[(k + 1) % sides], center))
    return shapes.finish(name, bm, coll)


def windshield(coll):
    half, thick = 9.2, 0.25
    def ring(f):
        y_base = -10.2 + 4.0 * f
        z = 4.2 + (HARDTOP_Z + 0.05 - 4.2) * f
        width = half * (1 - 0.14 * f)
        front, back = [], []
        for i in range(13):
            u = -1 + 2 * i / 12
            x = u * width
            y = y_base + 1.6 * u * u
            front.append((x, y - thick / 2, z))
            back.append((x, y + thick / 2, z))
        return front + list(reversed(back))
    return shapes.loft("Speedboat_Glass", [ring(k / 6) for k in range(7)], coll)


def body(coll):
    hardtop = shapes.box("Speedboat_Body", (0, 1.2, HARDTOP_Z + 0.2), (17.2, 15.6, 0.4), 0.18, coll, 1.0)
    parts = [
        shapes.box("Console", (3.0, -3.4, 3.9), (4.4, 2.4, 3.2), 0.25, coll, 0.8),
        shapes.loft(
            "Dash",
            [
                [(4.85, -4.3, 5.0), (1.15, -4.3, 5.0), (1.15, -2.5, 5.0), (4.85, -2.5, 5.0)],
                [(4.85, -4.3, 6.1), (1.15, -4.3, 6.1), (1.15, -3.3, 5.4), (4.85, -3.3, 5.4)],
            ],
            coll,
        ),
        shapes.box("HelmSeatBase", (3.0, 1.4, 3.25), (5.0, 2.2, 1.9), 0.2, coll, 0.8),
        shapes.box("Counter", (-7.6, 19.0, 3.8), (3.2, 4.4, 3.0), 0.2, coll, 0.8),
        shapes.box("BenchStarboard", (8.3, 25.0, 3.3), (2.6, 8.0, 2.0), 0.2, coll, 0.8),
        shapes.box("BenchPort", (-8.3, 25.0, 3.3), (2.6, 8.0, 2.0), 0.2, coll, 0.8),
        shapes.lathe(
            "Radar",
            [(1.1, HARDTOP_Z + 0.3), (1.25, HARDTOP_Z + 0.7), (1.1, HARDTOP_Z + 1.1), (0.6, HARDTOP_Z + 1.4), (0.2, HARDTOP_Z + 1.5)],
            20,
            coll,
            (0, 4.0, 0),
        ),
    ]
    obj = shapes.union(hardtop, parts)
    shapes.difference(obj, shapes.box("Sink", (-7.6, 19.0, 5.25), (1.8, 2.4, 0.6), 0.1, coll))
    return obj



def metal(coll):
    posts = []
    for x in (-8.2, 8.2):
        for y in (-5.4, 8.4):
            posts.append(shapes.lathe(f"Post{x}{y}", [(0.24, 2.0), (0.22, 2.6), (0.22, HARDTOP_Z), (0.24, HARDTOP_Z + 0.3)], 14, coll, (x, y, 0)))
    obj = posts[0]
    obj.name = "Speedboat_Metal"
    pieces = posts[1:]
    pieces.append(shapes.torus("Wheel", (3.0, -2.9, 6.3), 0.55, 0.07, coll, 20, 8, "Y"))
    column = tube("Column", [(3.0, -3.35, 5.6), (3.0, -2.94, 6.35)], 0.08, coll)
    pieces.append(column)
    for x in (LADDER_X - 0.6, LADDER_X + 0.6):
        rail = [(x, LADDER_Y, -3.0), (x, LADDER_Y, 1.55), (x, LADDER_Y - 0.12, 1.88), (x, LADDER_Y - 0.42, 2.05)]
        rail += [(x, LADDER_Y - 0.72, 1.88), (x, LADDER_Y - 0.84, 1.55), (x, LADDER_Y - 0.84, 1.02)]
        pieces.append(tube(f"Rail{x}", rail, 0.11, coll))
    for z in (-2.2, -1.1, 0.0):
        pieces.append(shapes.box(f"Rung{z}", (LADDER_X, LADDER_Y, z), (1.3, 0.12, 0.12), 0.03, coll))
    shapes.union(obj, pieces)
    obj.data.name = obj.name
    return obj



def seats(coll):
    cushions = [
        shapes.box("Speedboat_Seats", (3.0, 1.4, 4.45), (4.8, 2.0, 0.5), 0.2, coll, 0.8),
        shapes.box("HelmBack", (3.0, 2.5, 5.45), (4.6, 0.5, 1.6), 0.2, coll, 0.8),
        shapes.box("SeatStarboard", (8.3, 25.0, 4.5), (2.4, 7.8, 0.5), 0.2, coll, 0.8),
        shapes.box("BackStarboard", (9.5, 25.0, 5.6), (0.55, 7.6, 1.8), 0.2, coll, 0.8),
        shapes.box("SeatPort", (-8.3, 25.0, 4.5), (2.4, 7.8, 0.5), 0.2, coll, 0.8),
        shapes.box("BackPort", (-9.5, 25.0, 5.6), (0.55, 7.6, 1.8), 0.2, coll, 0.8),
    ]
    return shapes.union(cushions[0], cushions[1:])


def platform(coll):
    port = shapes.box("PlatformPort", (-7.8, 33.8, 0.85), (4.4, 4.4, 0.5), 0.12, coll, 0.8)
    return shapes.union(shapes.box("Speedboat_Platform", (7.8, 33.8, 0.85), (4.4, 4.4, 0.5), 0.12, coll, 0.8), [port])


def outboard(name, x, coll):
    cowl = shapes.box(name, (x, 34.6, 4.4), (2.3, 3.3, 3.4), 0.6, coll, 0.7)
    prop = shapes.loft(
        f"{name}Prop",
        [
            [(x + 0.28 * math.cos(2 * math.pi * i / 12), 35.6, -2.4 + 0.28 * math.sin(2 * math.pi * i / 12)) for i in range(12)],
            [(x + 0.3 * math.cos(2 * math.pi * (i + 0.5) / 12), 36.0, -2.4 + 0.3 * math.sin(2 * math.pi * (i + 0.5) / 12)) for i in range(12)],
            [(x + 0.12 * math.cos(2 * math.pi * i / 12), 36.4, -2.4 + 0.12 * math.sin(2 * math.pi * i / 12)) for i in range(12)],
        ],
        coll,
    )
    parts = [
        shapes.box(f"{name}Bracket", (x, 32.9, 3.3), (1.6, 2.2, 1.6), 0.2, coll),
        shapes.box(f"{name}Mid", (x, 34.3, 2.0), (1.4, 2.1, 2.0), 0.25, coll, 0.7),
        shapes.box(f"{name}Leg", (x, 34.45, -0.6), (0.7, 1.5, 3.6), 0.2, coll, 0.7),
        shapes.box(f"{name}Plate", (x, 34.65, -0.9), (1.7, 2.6, 0.25), 0.08, coll, 0.6),
        shapes.sphere(f"{name}Torpedo", (x, 34.55, -2.4), 0.5, coll, 3, (0.8, 2.2, 0.8)),
        prop,
    ]
    return shapes.union(cowl, parts)


def engines(coll):
    obj = outboard("Speedboat_Engines", 2.7, coll)
    shapes.union(obj, [outboard("EngineB", -2.7, coll)])
    return obj


def build():
    shapes.setup_scene()
    coll = shapes.collection("Speedboat")
    hull_obj = hull(coll)
    face_colors(hull_obj, hull_color)
    shapes.shade(hull_obj, 30)
    shapes.material(hull_obj, "HullPaint", (1, 1, 1))
    for maker, mat, color in (
        (body, "Fiberglass", WHITE),
        (windshield, "TintedGlass", (0.1, 0.14, 0.18)),
        (metal, "Steel", (0.75, 0.77, 0.8)),
        (seats, "Cushion", (0.9, 0.86, 0.78)),
        (platform, "Teak", TEAK),
        (engines, "EngineCowl", (0.08, 0.09, 0.1)),
    ):
        obj = maker(coll)
        shapes.shade(obj, 35)
        shapes.material(obj, mat, color)
    for obj in coll.objects:
        lo = [min(v.co[i] for v in obj.data.vertices) for i in range(3)]
        hi = [max(v.co[i] for v in obj.data.vertices) for i in range(3)]
        center = [(a + b) / 2 for a, b in zip(lo, hi)]
        size = [b - a for a, b in zip(lo, hi)]
        print(f"[build] {obj.name}: {len(obj.data.polygons)} faces, center ({center[0]:.3f}, {center[1]:.3f}, {center[2]:.3f}), size {size[0]:.2f} x {size[1]:.2f} x {size[2]:.2f}")
    out = Path(sys.argv[sys.argv.index("--") + 1]) if "--" in sys.argv else ASSET / "Source" / "Speedboat.blend"
    out.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out), relative_remap=True)


build()
