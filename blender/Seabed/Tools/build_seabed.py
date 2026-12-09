import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

ASSET = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ASSET.parents[1] / "tools" / "blender"))
import shapes  # noqa: E402

SPACING = 34.0
ROCK = (0.46, 0.43, 0.40)
ROCK_DARK = (0.24, 0.23, 0.22)
STONE = (0.62, 0.58, 0.52)
KELP_BASE = (0.20, 0.26, 0.10)
KELP_TOP = (0.55, 0.62, 0.22)
GRASS_BASE = (0.16, 0.34, 0.16)
GRASS_TOP = (0.45, 0.72, 0.36)
FISH_BACK = (0.35, 0.38, 0.42)
FISH_BELLY = (0.95, 0.95, 0.92)


def mix(a, b, t):
    t = min(max(t, 0.0), 1.0)
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def blob(bm, center, radius, scale, seed, subdivisions=2, roughness=0.28, frequency=0.9, flat=None):
    result = bmesh.ops.create_icosphere(bm, subdivisions=subdivisions, radius=1.0)
    offset = Vector((seed * 7.31, seed * 3.17, seed * 5.53))
    for v in result["verts"]:
        direction = v.co.normalized()
        bump = noise.noise(direction * frequency * 2.0 + offset) + 0.45 * noise.noise(direction * frequency * 5.0 + offset)
        r = 1.0 + roughness * bump
        co = Vector((direction.x * r * scale[0], direction.y * r * scale[1], direction.z * r * scale[2])) * radius
        if flat is not None:
            co.z = max(co.z, -flat * radius * scale[2])
        v.co = Vector(center) + co
    return result["verts"]


def mesh_from(name, bm, coll):
    return shapes.finish(name, bm, coll)


def join(target, others):
    bm = bmesh.new()
    bm.from_mesh(target.data)
    for other in others:
        bm.from_mesh(other.data)
    bm.to_mesh(target.data)
    bm.free()
    for other in others:
        mesh = other.data
        bpy.data.objects.remove(other)
        bpy.data.meshes.remove(mesh)
    return target


def ground(obj):
    mesh = obj.data
    xs = [v.co.x for v in mesh.vertices]
    ys = [v.co.y for v in mesh.vertices]
    zs = [v.co.z for v in mesh.vertices]
    shift = Vector(((min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, min(zs)))
    for v in mesh.vertices:
        v.co -= shift
    return max(zs) - min(zs)


def rock_color(height, seed):
    def color_of(co, normal):
        n = noise.noise(co * 0.7 + Vector((seed, seed * 2, 0))) * 0.5 + 0.5
        base = mix(ROCK_DARK, ROCK, 0.45 + 0.55 * n)
        shade = min(max(co.z / max(height * 0.5, 0.01), 0.0), 1.0)
        return mix(mix(ROCK_DARK, base, 0.55), base, shade)

    return color_of


def finish_rock(obj, seed, angle=38):
    height = ground(obj)
    shapes.shade(obj, angle)
    shapes.vertex_colors(obj, rock_color(height, seed))
    shapes.material(obj, "Rock", (1, 1, 1))
    return obj


def rock(name, coll, radius, scale, seed, subdivisions=2):
    bm = bmesh.new()
    blob(bm, (0, 0, 0), radius, scale, seed, subdivisions + 1, flat=0.35)
    return finish_rock(mesh_from(name, bm, coll), seed)


def crag(name, coll, pieces, seed):
    parts = []
    for index, (center, radius, scale) in enumerate(pieces):
        bm = bmesh.new()
        blob(bm, center, radius, scale, seed + index * 1.7, 4, roughness=0.22, frequency=0.8, flat=0.5)
        parts.append(mesh_from(f"{name}_{index}", bm, coll))
    shapes.union(parts[0], parts[1:])
    parts[0].name = name
    parts[0]["qa_allow"] = "notch"
    parts[0].data.name = name
    return finish_rock(parts[0], seed, 42)


def spire(bm, base, height, radius, seed, lean=(0.0, 0.0), segments=12, rings=9):
    loops = []
    for i in range(rings):
        t = i / (rings - 1)
        r = radius * (1 - t) ** 1.35 + 0.06
        bend = t * t
        cx = base[0] + lean[0] * bend
        cy = base[1] + lean[1] * bend
        z = base[2] + height * t
        ring = []
        for j in range(segments):
            a = 2 * math.pi * (j + 0.5 * (i % 2)) / segments
            wobble = 1 + 0.18 * noise.noise(Vector((math.cos(a) * 1.5, math.sin(a) * 1.5, t * 4 + seed)))
            ring.append(bm.verts.new((cx + math.cos(a) * r * wobble, cy + math.sin(a) * r * wobble, z)))
        loops.append(ring)
    for a, b in zip(loops, loops[1:]):
        for j in range(segments):
            k = (j + 1) % segments
            bm.faces.new((a[j], a[k], b[k], b[j]))
    bottom = loops[0]
    center = bm.verts.new((base[0], base[1], base[2]))
    for j in range(segments):
        bm.faces.new((bottom[(j + 1) % segments], bottom[j], center))
    tip = loops[-1]
    top = bm.verts.new((base[0] + lean[0], base[1] + lean[1], base[2] + height + 0.12))
    for j in range(segments):
        bm.faces.new((tip[j], tip[(j + 1) % segments], top))


def stalagmite(name, coll, spires, seed):
    parts = []
    for index, (base, height, radius, lean) in enumerate(spires):
        bm = bmesh.new()
        spire(bm, base, height, radius, seed + index, lean)
        parts.append(mesh_from(f"{name}_{index}", bm, coll))
    bm = bmesh.new()
    blob(bm, (0, 0, 0.1), spires[0][2] * 1.25, (1.0, 1.0, 0.45), seed + 9, 3, roughness=0.2, flat=0.2)
    parts.append(mesh_from(f"{name}_Base", bm, coll))
    shapes.union(parts[0], parts[1:])
    parts[0].name = name
    parts[0].data.name = name
    parts[0]["qa_allow"] = "notch"
    height = ground(parts[0])
    shapes.shade(parts[0], 40)

    def color_of(co, normal):
        t = co.z / height
        n = noise.noise(co * 1.3 + Vector((seed, 0, 0))) * 0.5 + 0.5
        return mix(mix(ROCK_DARK, STONE, 0.3 + 0.3 * n), STONE, t)

    shapes.vertex_colors(parts[0], color_of)
    shapes.material(parts[0], "Rock", (1, 1, 1))
    return parts[0]


def pebbles(name, coll, count, spread, seed):
    bm = bmesh.new()
    for i in range(count):
        a = 2 * math.pi * i / count + seed
        d = spread * (0.35 + 0.65 * ((i * 0.618 + seed) % 1.0))
        r = 0.35 + 0.35 * ((i * 0.37 + seed * 0.5) % 1.0)
        blob(bm, (math.cos(a) * d, math.sin(a) * d, r * 0.25), r, (1.2, 1.0, 0.6), seed + i * 2.3, 2, roughness=0.18, flat=0.4)
    obj = mesh_from(name, bm, coll)
    height = ground(obj)
    shapes.shade(obj, 50)
    shapes.vertex_colors(obj, rock_color(height, seed))
    shapes.material(obj, "Rock", (1, 1, 1))
    return obj


def blade(bm, points, widths, thickness, twist=0.0):
    loops = []
    for index, point in enumerate(points):
        p = Vector(point)
        ahead = Vector(points[min(index + 1, len(points) - 1)]) - Vector(points[max(index - 1, 0)])
        forward = ahead.normalized()
        side = forward.cross(Vector((0, 0, 1)))
        if side.length < 1e-4:
            side = Vector((1, 0, 0))
        side = side.normalized()
        rot = Matrix.Rotation(twist * index, 3, forward)
        side = rot @ side
        normal = side.cross(forward).normalized()
        w = widths[index]
        t = thickness * (0.4 + 0.6 * w / max(widths))
        ring = [p + side * w, p + normal * t, p - side * w, p - normal * t]
        loops.append([bm.verts.new(c) for c in ring])
    for a, b in zip(loops, loops[1:]):
        for j in range(4):
            k = (j + 1) % 4
            bm.faces.new((a[j], a[k], b[k], b[j]))
    bm.faces.new(tuple(reversed(loops[0])))
    bm.faces.new(tuple(loops[-1]))


def kelp(name, coll, height, leaves, seed):
    parts = []
    bm = bmesh.new()
    steps = 12
    stalk = [
        (0.45 * math.sin(i / steps * 3.6 + seed), 0.3 * math.sin(i / steps * 2.4 + seed * 2), height * i / steps)
        for i in range(steps + 1)
    ]
    rings = []
    for i, (x, y, z) in enumerate(stalk):
        r = 0.2 - 0.1 * i / steps
        rings.append(shapes.circle(r, z, 8, cx=x, cy=y, phase=0.5 * (i % 2)))
    parts.append(shapes.loft(f"{name}_Stalk", rings, coll))
    for i in range(leaves):
        t = 0.18 + 0.8 * i / leaves
        base = Vector(stalk[round(t * steps)]) + Vector((0, 0, 0.037))
        a = seed + i * 1.9
        out = Vector((math.cos(a), math.sin(a), 0))
        length = 2.2 + 1.2 * math.sin(i * 1.7 + seed)
        points = []
        for k in range(6):
            u = k / 5
            droop = 0.9 * u * u
            points.append(base + out * (length * u) + Vector((0, 0, length * 0.55 * u - droop)))
        widths = [0.1, 0.45, 0.55, 0.5, 0.32, 0.08]
        bm = bmesh.new()
        blade(bm, points, widths, 0.07, 0.08)
        parts.append(mesh_from(f"{name}_Leaf{i}", bm, coll))
    join(parts[0], parts[1:])
    obj = parts[0]
    obj.name = name
    obj.data.name = name
    total = ground(obj)
    shapes.shade(obj, 60)
    shapes.vertex_colors(obj, lambda co, no: mix(KELP_BASE, KELP_TOP, co.z / total))
    shapes.material(obj, "Kelp", (1, 1, 1))
    return obj


def seagrass(name, coll, count, height, seed):
    parts = []
    bm = bmesh.new()
    blob(bm, (0, 0, 0), 0.7, (1.0, 1.0, 0.4), seed, 3, roughness=0.15, flat=0.1)
    parts.append(mesh_from(f"{name}_Base", bm, coll))
    for i in range(count):
        a = 2 * math.pi * i / count + seed
        lean = Vector((math.cos(a), math.sin(a), 0))
        h = height * (0.65 + 0.35 * ((i * 0.618 + seed) % 1.0))
        start = lean * 0.3 + Vector((0, 0, 0.05))
        points = [start + lean * (0.9 * (k / 6) ** 2 * h * 0.35) + Vector((0, 0, h * k / 6)) for k in range(7)]
        widths = [0.08, 0.12, 0.12, 0.1, 0.08, 0.05, 0.02]
        bm = bmesh.new()
        blade(bm, points, widths, 0.05, 0.12)
        parts.append(mesh_from(f"{name}_Blade{i}", bm, coll))
    shapes.union(parts[0], parts[1:])
    obj = parts[0]
    obj.name = name
    obj.data.name = name
    total = ground(obj)
    shapes.shade(obj, 60)
    shapes.vertex_colors(obj, lambda co, no: mix(GRASS_BASE, GRASS_TOP, co.z / total))
    shapes.material(obj, "Kelp", (1, 1, 1))
    return obj


def fish(name, coll):
    profile = [
        (-0.7, 0.03, 0.04, 0.0),
        (-0.6, 0.12, 0.16, 0.0),
        (-0.4, 0.18, 0.26, 0.01),
        (-0.15, 0.2, 0.3, 0.02),
        (0.1, 0.17, 0.26, 0.02),
        (0.32, 0.11, 0.17, 0.02),
        (0.48, 0.06, 0.09, 0.02),
        (0.56, 0.04, 0.06, 0.02),
    ]
    segments = 12
    rings = []
    for index, (y, rx, rz, cz) in enumerate(profile):
        phase = 0.5 * (index % 2)
        rings.append(
            [
                (rx * math.cos(2 * math.pi * (i + phase) / segments), y, cz + rz * math.sin(2 * math.pi * (i + phase) / segments))
                for i in range(segments)
            ]
        )
    body = shapes.loft(f"{name}_Body", rings, coll)
    tail = shapes.loft(
        f"{name}_Tail",
        [
            [(-0.04, y, z) for y, z in [(0.38, 0.0), (0.9, 0.32), (0.8, 0.0), (0.9, -0.32)]],
            [(0.04, y, z) for y, z in [(0.38, 0.0), (0.9, 0.32), (0.8, 0.0), (0.9, -0.32)]],
        ],
        coll,
    )
    dorsal = shapes.loft(
        f"{name}_Dorsal",
        [
            [(-0.04, y, z) for y, z in [(-0.2, 0.22), (0.0, 0.42), (0.22, 0.17)]],
            [(0.04, y, z) for y, z in [(-0.2, 0.22), (0.0, 0.42), (0.22, 0.17)]],
        ],
        coll,
    )
    join(body, [tail, dorsal])
    body.name = name
    body.data.name = name
    shapes.shade(body, 45)
    shapes.vertex_colors(body, lambda co, no: mix(FISH_BELLY, FISH_BACK, (co.z + 0.08) / 0.22))
    shapes.material(body, "Fish", (1, 1, 1))
    return body


MODELS = {
    "Rock_A": lambda c: rock("Rock_A", c, 2.4, (1.15, 1.0, 0.75), 1.0),
    "Rock_B": lambda c: rock("Rock_B", c, 1.6, (1.4, 1.0, 0.5), 2.0),
    "Rock_C": lambda c: rock("Rock_C", c, 4.0, (1.0, 1.2, 0.9), 3.0, 3),
    "Crag_A": lambda c: crag(
        "Crag_A",
        c,
        [((0, 0, 3.5), 6.5, (1.15, 1.0, 0.75)), ((1.3, 0.6, 8.5), 5.0, (0.8, 0.75, 1.25)), ((0.3, -0.2, 13.5), 3.6, (0.75, 0.7, 1.45))],
        4.0,
    ),
    "Crag_B": lambda c: crag(
        "Crag_B",
        c,
        [((-4, 0, 2.5), 5.0, (1.0, 0.9, 0.7)), ((3.5, 1, 3), 5.5, (1.0, 1.0, 0.8)), ((0, 0.5, 7.5), 4.2, (1.4, 0.8, 0.6))],
        7.0,
    ),
    "Stalagmite_A": lambda c: stalagmite(
        "Stalagmite_A", c, [((0, 0, 0), 12.0, 1.6, (0.4, 0.2)), ((1.4, 0.6, 0), 6.0, 0.9, (0.6, 0.3))], 1.0
    ),
    "Stalagmite_B": lambda c: stalagmite(
        "Stalagmite_B",
        c,
        [((0, 0, 0), 8.0, 1.2, (-0.3, 0.2)), ((-1.0, 0.8, 0), 5.0, 0.8, (-0.4, 0.5)), ((0.9, -0.7, 0), 3.5, 0.6, (0.4, -0.3))],
        5.0,
    ),
    "Stalagmite_C": lambda c: stalagmite("Stalagmite_C", c, [((0, 0, 0), 16.0, 2.0, (0.8, -0.4))], 9.0),
    "Pebbles": lambda c: pebbles("Pebbles", c, 7, 1.8, 2.0),
    "Kelp_A": lambda c: kelp("Kelp_A", c, 14.0, 12, 1.0),
    "Kelp_B": lambda c: kelp("Kelp_B", c, 8.0, 8, 4.0),
    "SeaGrass": lambda c: seagrass("SeaGrass", c, 9, 3.2, 1.0),
    "Fish": lambda c: fish("Fish", c),
}


def build():
    shapes.setup_scene()
    for index, (name, make) in enumerate(MODELS.items()):
        coll = shapes.collection(name)
        obj = make(coll)
        obj.location = ((index % 5) * SPACING, (index // 5) * SPACING, 0)
        d = obj.dimensions
        print(f"[build] {obj.name}: {len(obj.data.polygons)} faces, {d.x:.2f} x {d.y:.2f} x {d.z:.2f}")
    out = Path(sys.argv[sys.argv.index("--") + 1]) if "--" in sys.argv else ASSET / "Source" / "Seabed.blend"
    out.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out), relative_remap=True)


build()
