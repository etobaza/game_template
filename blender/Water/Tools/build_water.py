import math
import sys
from pathlib import Path

import bmesh
import bpy
import numpy as np

ASSET = Path(__file__).resolve().parents[1]
HALF = 1000.0
UV_PERIOD = 40.0
SEGMENTS = 80
INNER = 3.0
SQUARE_FROM = 250.0
TILE_CUTS = 4
BONE_RINGS = [
    (6, 8),
    (13, 12),
    (22, 16),
    (33, 16),
    (47, 20),
    (64, 24),
    (85, 24),
    (112, 28),
    (145, 32),
    (188, 32),
    (242, 32),
    (310, 32),
    (400, 32),
]
ANCHOR_RINGS = [(560, 24), (760, 24), (HALF, 32)]


def square_scale(angle):
    return 1.0 / max(abs(math.cos(angle)), abs(math.sin(angle)))


def smooth(t):
    t = min(max(t, 0.0), 1.0)
    return t * t * (3 - 2 * t)


def place(radius, angle):
    blend = smooth((radius - SQUARE_FROM) / (HALF - SQUARE_FROM))
    reach = radius * (1 + (square_scale(angle) - 1) * blend)
    return (math.cos(angle) * reach, math.sin(angle) * reach, 0.0)


def ring_radii():
    radii = []
    radius = INNER
    growth = 1 + 2 * math.pi / SEGMENTS
    while radius < HALF / growth:
        radii.append(radius)
        radius *= growth
    radii.append(HALF)
    return radii


def build_surface():
    bm = bmesh.new()
    radii = ring_radii()
    center = bm.verts.new((0.0, 0.0, 0.0))
    rings = []
    for index, radius in enumerate(radii):
        last = index == len(radii) - 1
        offset = 0.0 if last or index % 2 == 0 else 0.5
        rings.append([bm.verts.new(place(radius, 2 * math.pi * (j + offset) / SEGMENTS)) for j in range(SEGMENTS)])
    if len(radii) % 2 == 0:
        pass
    for j in range(SEGMENTS):
        k = (j + 1) % SEGMENTS
        bm.faces.new((center, rings[0][j], rings[0][k]))
    for inner, outer in zip(rings, rings[1:]):
        for j in range(SEGMENTS):
            k = (j + 1) % SEGMENTS
            bm.faces.new((inner[j], outer[j], outer[k]))
            bm.faces.new((inner[j], outer[k], inner[k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for face in bm.faces:
        if face.normal.z < 0:
            face.normal_flip()
    return finish("WaterSurface", bm)


def build_tile():
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=TILE_CUTS, y_segments=TILE_CUTS, size=HALF)
    for face in bm.faces:
        if face.normal.z < 0:
            face.normal_flip()
    return finish("WaterTile", bm)


def finish(name, bm):
    uv = bm.loops.layers.uv.new("UVMap")
    for face in bm.faces:
        for loop in face.loops:
            loop[uv].uv = (loop.vert.co.x / UV_PERIOD, loop.vert.co.y / UV_PERIOD)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj["qa_allow"] = "open"
    return obj


def bone_points():
    points = [(0.0, 0.0, 0.0)]
    for radius, count in BONE_RINGS + ANCHOR_RINGS:
        last = radius == HALF
        for j in range(count):
            offset = 0.0 if last else 0.5 * (len(points) % 2)
            points.append(place(radius, 2 * math.pi * (j + offset) / count))
    return points


def build_rig(points):
    data = bpy.data.armatures.new("WaterRig")
    rig = bpy.data.objects.new("WaterRig", data)
    bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    root = data.edit_bones.new("Root")
    root.head = (0, 0, -2)
    root.tail = (0, 0, -1)
    names = []
    for index, point in enumerate(points):
        bone = data.edit_bones.new(f"Wave{index:03d}")
        bone.head = point
        bone.tail = (point[0], point[1], point[2] + 1)
        bone.parent = root
        bone.use_deform = True
        names.append(bone.name)
    root.use_deform = False
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig, names


def skin(surface, rig, names, points):
    bones = np.array(points)
    spacing = np.empty(len(bones))
    for index in range(len(bones)):
        distance = np.linalg.norm(bones[:, :2] - bones[index, :2], axis=1)
        distance[index] = np.inf
        spacing[index] = distance.min()
    groups = [surface.vertex_groups.new(name=name) for name in names]
    coords = np.empty(len(surface.data.vertices) * 3)
    surface.data.vertices.foreach_get("co", coords)
    coords = coords.reshape(-1, 3)
    for vertex, co in enumerate(coords):
        distance = np.linalg.norm(bones[:, :2] - co[:2], axis=1)
        nearest = np.argsort(distance)[:4]
        sigma = spacing[nearest[0]]
        weights = np.exp(-((distance[nearest] / sigma) ** 2))
        weights /= weights.sum()
        for bone, weight in zip(nearest, weights):
            if weight > 1e-4:
                groups[bone].add([vertex], float(weight), "REPLACE")
    modifier = surface.modifiers.new("Armature", "ARMATURE")
    modifier.object = rig
    surface.parent = rig


def build():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "NONE"
    scene.unit_settings.scale_length = 1.0
    material = bpy.data.materials.new("Water")
    material.diffuse_color = (0.1, 0.35, 0.5, 1.0)
    surface = build_surface()
    tile = build_tile()
    for obj in (surface, tile):
        obj.data.materials.append(material)
    tile.location = (2 * HALF + 200, 0, 0)
    points = bone_points()
    rig, names = build_rig(points)
    skin(surface, rig, names, points)
    out = Path(sys.argv[sys.argv.index("--") + 1]) if "--" in sys.argv else ASSET / "Source" / "Water.blend"
    out.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out), relative_remap=True)
    print(f"[build] surface {len(surface.data.polygons)} faces, {len(surface.data.vertices)} verts")
    print(f"[build] tile {len(tile.data.polygons)} faces, bones {len(names)}")


build()
