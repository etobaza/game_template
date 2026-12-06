import math
import sys
from pathlib import Path

import bmesh
import bpy

ASSET = Path(__file__).resolve().parents[1]
SEGMENTS = 32
BOWL_Y = -0.35


def ring(z, rx, ry_front, ry_back, cy):
    points = []
    for i in range(SEGMENTS):
        t = 2 * math.pi * i / SEGMENTS
        s = math.sin(t)
        ry = ry_front if s < 0 else ry_back
        points.append((rx * math.cos(t), cy + ry * s, z))
    return points


def loft(name, rings):
    bm = bmesh.new()
    loops = [[bm.verts.new(p) for p in r] for r in rings]
    for a, b in zip(loops, loops[1:]):
        for i in range(SEGMENTS):
            j = (i + 1) % SEGMENTS
            bm.faces.new((a[i], a[j], b[j], b[i]))
    cap(bm, loops[0], rings[0], True)
    cap(bm, loops[-1], rings[-1], False)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return finish(name, bm)


def cap(bm, outer, points, flip):
    cx = sum(p[0] for p in points) / len(points)
    cy = sum(p[1] for p in points) / len(points)
    z = points[0][2]
    loops = [outer]
    for scale in (0.66, 0.33):
        loops.append([bm.verts.new((cx + (p[0] - cx) * scale, cy + (p[1] - cy) * scale, z)) for p in points])
    center = bm.verts.new((cx, cy, z))
    for a, b in zip(loops, loops[1:]):
        for i in range(SEGMENTS):
            j = (i + 1) % SEGMENTS
            quad = (a[i], a[j], b[j], b[i])
            bm.faces.new(tuple(reversed(quad)) if flip else quad)
    inner = loops[-1]
    for i in range(SEGMENTS):
        j = (i + 1) % SEGMENTS
        tri = (inner[i], inner[j], center)
        bm.faces.new(tuple(reversed(tri)) if flip else tri)


def rounded_box(name, center, size, radius, spacing=0.3):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = (
            center[0] + v.co.x * size[0],
            center[1] + v.co.y * size[1],
            center[2] + v.co.z * size[2],
        )
    bmesh.ops.bevel(bm, geom=list(bm.edges), offset=radius, segments=3, affect="EDGES", profile=0.5)
    for axis in range(3):
        flat = size[axis] - 2 * radius
        cuts = round(flat / spacing)
        for i in range(1, cuts):
            co = [0.0, 0.0, 0.0]
            no = [0.0, 0.0, 0.0]
            co[axis] = center[axis] - flat / 2 + flat * i / cuts
            no[axis] = 1.0
            geom = list(bm.verts) + list(bm.edges) + list(bm.faces)
            bmesh.ops.bisect_plane(bm, geom=geom, plane_co=co, plane_no=no, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return finish(name, bm)


def finish(name, bm):
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def union(target, others):
    for other in others:
        mod = target.modifiers.new("Union", "BOOLEAN")
        mod.operation = "UNION"
        mod.solver = "MANIFOLD"
        mod.object = other
    depsgraph = bpy.context.evaluated_depsgraph_get()
    mesh = bpy.data.meshes.new_from_object(target.evaluated_get(depsgraph))
    old = target.data
    target.modifiers.clear()
    target.data = mesh
    bpy.data.meshes.remove(old)
    for other in others:
        bpy.data.meshes.remove(other.data)
    mesh.name = target.name
    return target


def material(name, color, metallic=0.0, roughness=0.4):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1.0)
    mat.metallic = metallic
    mat.roughness = roughness
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (*color, 1.0)
        bsdf.inputs["Metallic"].default_value = metallic
        bsdf.inputs["Roughness"].default_value = roughness
    return mat


def shade(obj, mat, angle=40):
    obj.data.materials.append(mat)
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    for f in bm.faces:
        f.smooth = True
    limit = math.radians(angle)
    for e in bm.edges:
        if len(e.link_faces) == 2 and e.calc_face_angle(0) > limit:
            e.smooth = False
    bm.to_mesh(obj.data)
    bm.free()


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "NONE"
    scene.unit_settings.scale_length = 1.0

    body = loft(
        "Toilet_Body",
        [
            ring(0.0, 0.62, 0.78, 0.62, -0.22),
            ring(0.1, 0.56, 0.72, 0.58, -0.22),
            ring(0.25, 0.46, 0.62, 0.5, -0.22),
            ring(0.6, 0.44, 0.62, 0.5, -0.26),
            ring(0.95, 0.6, 0.9, 0.66, BOWL_Y),
            ring(1.22, 0.7, 1.0, 0.78, BOWL_Y),
            ring(1.36, 0.66, 0.96, 0.74, BOWL_Y),
        ],
    )
    deck = rounded_box("Deck", (0.007, 0.45, 1.175), (1.1, 0.95, 0.28), 0.08)
    tank = rounded_box("Tank", (0, 0.92, 1.9), (1.8, 0.72, 1.5), 0.12)
    tank_lid = rounded_box("TankLid", (0.004, 0.927, 2.66), (1.92, 0.84, 0.22), 0.06)
    union(body, [deck, tank, tank_lid])

    seat = loft(
        "Toilet_Seat",
        [
            ring(1.3, 0.77, 1.07, 0.84, BOWL_Y),
            ring(1.42, 0.77, 1.07, 0.84, BOWL_Y),
            ring(1.44, 0.75, 1.05, 0.82, BOWL_Y),
        ],
    )
    lid = loft(
        "Lid",
        [
            ring(1.4, 0.73, 1.02, 0.79, BOWL_Y - 0.01),
            ring(1.5, 0.73, 1.02, 0.79, BOWL_Y - 0.01),
            ring(1.54, 0.7, 0.99, 0.76, BOWL_Y - 0.01),
        ],
    )
    union(seat, [lid])


    handle = rounded_box("Toilet_Handle", (-0.5, 0.52, 2.35), (0.42, 0.2, 0.14), 0.05)

    shade(body, material("Porcelain", (0.92, 0.92, 0.9), roughness=0.25))
    shade(seat, material("Seat", (0.95, 0.95, 0.95), roughness=0.35))
    shade(handle, material("Chrome", (0.75, 0.75, 0.78), metallic=1.0, roughness=0.2))

    out = Path(sys.argv[sys.argv.index("--") + 1]) if "--" in sys.argv else ASSET / "Source" / "Toilet.blend"
    out.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out), relative_remap=True)
    for obj in bpy.data.objects:
        dims = obj.dimensions
        print(f"[build] {obj.name}: {len(obj.data.polygons)} faces, {dims.x:.2f} x {dims.y:.2f} x {dims.z:.2f}")


build()
