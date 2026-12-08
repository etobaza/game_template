import math

import bmesh
import bpy


def setup_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "NONE"
    scene.unit_settings.scale_length = 1.0


def collection(name):
    coll = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(coll)
    return coll


def finish(name, bm, coll=None):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    (coll or bpy.context.scene.collection).objects.link(obj)
    return obj


def _cap(bm, loop, flip):
    cx = sum(v.co.x for v in loop) / len(loop)
    cy = sum(v.co.y for v in loop) / len(loop)
    cz = sum(v.co.z for v in loop) / len(loop)
    loops = [loop]
    for scale in (0.66, 0.33):
        loops.append([bm.verts.new((cx + (v.co.x - cx) * scale, cy + (v.co.y - cy) * scale, cz + (v.co.z - cz) * scale)) for v in loop])
    center = bm.verts.new((cx, cy, cz))
    n = len(loop)
    for a, b in zip(loops, loops[1:]):
        for i in range(n):
            j = (i + 1) % n
            quad = (a[i], a[j], b[j], b[i])
            bm.faces.new(tuple(reversed(quad)) if flip else quad)
    inner = loops[-1]
    for i in range(n):
        j = (i + 1) % n
        tri = (inner[i], inner[j], center)
        bm.faces.new(tuple(reversed(tri)) if flip else tri)


def loft(name, rings, coll=None, cap_start=True, cap_end=True):
    bm = bmesh.new()
    loops = [[bm.verts.new(p) for p in r] for r in rings]
    n = len(rings[0])
    for a, b in zip(loops, loops[1:]):
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], a[j], b[j], b[i]))
    if cap_start:
        _cap(bm, loops[0], True)
    if cap_end:
        _cap(bm, loops[-1], False)
    return finish(name, bm, coll)


def circle(radius, z, segments, rx=None, ry=None, cx=0.0, cy=0.0, phase=0.0):
    rx = radius if rx is None else rx
    ry = radius if ry is None else ry
    return [
        (cx + rx * math.cos(2 * math.pi * (i + phase) / segments), cy + ry * math.sin(2 * math.pi * (i + phase) / segments), z)
        for i in range(segments)
    ]


def lathe(name, profile, segments=24, coll=None, center=(0, 0, 0)):
    rings = []
    for index, (radius, z) in enumerate(profile):
        rings.append(circle(radius, center[2] + z, segments, cx=center[0], cy=center[1], phase=0.5 * (index % 2)))
    return loft(name, rings, coll)


def box(name, center, size, radius=0.0, coll=None, spacing=None):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = (center[0] + v.co.x * size[0], center[1] + v.co.y * size[1], center[2] + v.co.z * size[2])
    if radius > 0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=radius, segments=2, affect="EDGES", profile=0.5)
    if spacing:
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
    return finish(name, bm, coll)


def sphere(name, center, radius, coll=None, subdivisions=3, scale=(1, 1, 1)):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdivisions, radius=radius)
    for v in bm.verts:
        v.co = (center[0] + v.co.x * scale[0], center[1] + v.co.y * scale[1], center[2] + v.co.z * scale[2])
    return finish(name, bm, coll)


def torus(name, center, major, minor, coll=None, segments=24, sides=10, axis="Z", arc=1.0):
    rings = []
    count = segments if arc >= 1.0 else segments + 1
    for i in range(count):
        a = 2 * math.pi * arc * i / segments
        ring = []
        for j in range(sides):
            b = 2 * math.pi * j / sides
            r = major + minor * math.cos(b)
            p = [r * math.cos(a), r * math.sin(a), minor * math.sin(b)]
            if axis == "X":
                p = [p[2], p[0], p[1]]
            elif axis == "Y":
                p = [p[0], p[2], p[1]]
            ring.append((center[0] + p[0], center[1] + p[1], center[2] + p[2]))
        rings.append(ring)
    bm = bmesh.new()
    loops = [[bm.verts.new(p) for p in r] for r in rings]
    pairs = list(zip(loops, loops[1:]))
    if arc >= 1.0:
        pairs.append((loops[-1], loops[0]))
    for a, b in pairs:
        for i in range(sides):
            j = (i + 1) % sides
            bm.faces.new((a[i], a[j], b[j], b[i]))
    if arc < 1.0:
        _cap(bm, loops[0], True)
        _cap(bm, loops[-1], False)
    return finish(name, bm, coll)


def prism(name, outline, z0, z1, coll=None):
    return loft(name, [[(x, y, z0) for x, y in outline], [(x, y, z1) for x, y in outline]], coll)


def union(target, others, solver="MANIFOLD"):
    for other in others:
        mod = target.modifiers.new("Union", "BOOLEAN")
        mod.operation = "UNION"
        mod.solver = solver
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


def difference(target, cutter, solver="MANIFOLD"):
    mod = target.modifiers.new("Cut", "BOOLEAN")
    mod.operation = "DIFFERENCE"
    mod.solver = solver
    mod.object = cutter
    depsgraph = bpy.context.evaluated_depsgraph_get()
    mesh = bpy.data.meshes.new_from_object(target.evaluated_get(depsgraph))
    old = target.data
    target.modifiers.clear()
    target.data = mesh
    bpy.data.meshes.remove(old)
    bpy.data.meshes.remove(cutter.data)
    mesh.name = target.name
    return target


def shade(obj, angle=35):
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


def material(obj, name, color):
    mat = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    mat.diffuse_color = (*color, 1.0)
    obj.data.materials.append(mat)


def vertex_colors(obj, color_of):
    mesh = obj.data
    attribute = mesh.color_attributes.new("Color", "BYTE_COLOR", "CORNER")
    for loop in mesh.loops:
        vertex = mesh.vertices[loop.vertex_index]
        attribute.data[loop.index].color = (*color_of(vertex.co, vertex.normal), 1.0)
    mesh.color_attributes.active_color = attribute
    mesh.color_attributes.render_color_index = mesh.color_attributes.active_color_index
