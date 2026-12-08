import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

ASSET = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ASSET.parents[1] / "tools" / "blender"))
import shapes  # noqa: E402

SPACING = 4.0


def rotate(obj, axis, degrees, pivot=(0, 0, 0)):
    p = Vector(pivot)
    obj.data.transform(Matrix.Translation(p) @ Matrix.Rotation(math.radians(degrees), 4, axis) @ Matrix.Translation(-p))
    obj.data.update()
    return obj


def bend(obj, amount, half):
    for v in obj.data.vertices:
        v.co.z += amount * (v.co.x / half) ** 2
    obj.data.update()
    return obj


def coin(c, radius):
    return shapes.lathe("Body", [(radius, -0.08), (radius * 1.03, 0.0), (radius, 0.08), (radius * 0.84, 0.085), (radius * 0.8, 0.055)], 28, c)


def shard(c):
    return bend(shapes.box("Body", (0, 0, 0), (1.2, 1.0, 0.22), 0.05, c, 0.2), 0.25, 0.6)


def mosaic(c):
    slab = shapes.box("Body", (0, 0, 0), (1.4, 1.4, 0.22), 0.04, c, 0.11)
    tiles = []
    for i in (-1, 0, 1):
        for j in (-1, 0, 1):
            tiles.append(shapes.box(f"Tile{i}{j}", (i * 0.44, j * 0.44, 0.12), (0.36, 0.36, 0.13), 0.03, c))
    return shapes.union(slab, tiles)


def amphora(c):
    body = shapes.lathe(
        "Body",
        [(0.22, 0), (0.42, 0.12), (0.6, 0.55), (0.54, 0.95), (0.3, 1.2), (0.17, 1.32), (0.17, 1.52), (0.24, 1.57), (0.19, 1.62)],
        24,
        c,
    )
    handles = [
        shapes.torus("HandleA", (0.3, 0, 1.25), 0.2, 0.05, c, 16, 8, "Y", 0.55),
        rotate(shapes.torus("HandleB", (0.3, 0, 1.25), 0.2, 0.05, c, 16, 8, "Y", 0.55), "Z", 180),
    ]
    for handle in handles:
        rotate(handle, "Y", -20, (0.3 if handle.name == "HandleA" else -0.3, 0, 1.25))
    return shapes.union(body, handles)


def tablet(c):
    return shapes.box("Body", (0, 0, 0), (1.6, 2.0, 0.35), 0.08, c, 0.4)


def statuette(c):
    body = shapes.lathe(
        "Body",
        [(0.4, 0), (0.4, 0.22), (0.3, 0.27), (0.2, 0.32), (0.27, 0.9), (0.24, 1.2), (0.14, 1.42), (0.12, 1.5)],
        20,
        c,
    )
    head = shapes.sphere("Head", (0, 0, 1.68), 0.22, c, 3)
    return shapes.union(body, [head])


def crown(c):
    band = shapes.lathe("Body", [(0.75, 0), (0.78, 0.25), (0.75, 0.5)], 32, c)
    shapes.difference(band, shapes.lathe("Hole", [(0.65, -0.2), (0.65, 0.7)], 32, c))
    spikes = []
    for i in range(8):
        a = 2 * math.pi * i / 8
        spikes.append(shapes.lathe(f"Spike{i}", [(0.11, 0.3), (0.1, 0.55), (0.02, 0.85)], 8, c, (math.cos(a) * 0.7, math.sin(a) * 0.7, 0)))
    return shapes.union(band, spikes)


def orb(c):
    ball = shapes.sphere("Body", (0, 0, 0), 0.62, c, 3)
    ring = shapes.torus("Ring", (0, 0, 0), 0.6, 0.07, c, 32, 8)
    return shapes.union(ball, [ring])


def nail(c):
    square = lambda r, z: [(r, r, z), (-r, r, z), (-r, -r, z), (r, -r, z)]
    shank = shapes.loft("Body", [square(0.02, -0.7), square(0.09, -0.45), square(0.1, 0.55)], c)
    head = shapes.box("Head", (0, 0, 0.6), (0.38, 0.38, 0.12), 0.03, c)
    return shapes.union(shank, [head])


def bottle(c):
    body = shapes.lathe(
        "Body", [(0.26, 0), (0.3, 0.05), (0.3, 0.75), (0.14, 1.0), (0.1, 1.15), (0.1, 1.32), (0.13, 1.36), (0.1, 1.4)], 20, c
    )
    return rotate(body, "Y", 90, (0, 0, 0.3))


def compass(c):
    case = shapes.lathe("Body", [(0.68, 0), (0.7, 0.12), (0.66, 0.3), (0.56, 0.31), (0.54, 0.24)], 28, c)
    needle = shapes.loft(
        "Needle", [[(0.06, 0, 0.2), (0, 0.48, 0.2), (-0.06, 0, 0.2), (0, -0.48, 0.2)], [(0.06, 0, 0.33), (0, 0.48, 0.33), (-0.06, 0, 0.33), (0, -0.48, 0.33)]], c
    )
    knob = shapes.box("Knob", (0, 0.74, 0.15), (0.14, 0.16, 0.14), 0.03, c)
    return shapes.union(case, [needle, knob])


def astrolabe(c):
    ring = shapes.torus("Body", (0, 0, 0.9), 0.82, 0.08, c, 32, 8, "Y")
    bars = [
        shapes.box("BarA", (0, 0, 0.9), (1.62, 0.12, 0.12), 0.02, c, 0.1),
        rotate(shapes.box("BarB", (0, 0, 0.9), (1.62, 0.1, 0.1), 0.02, c, 0.1), "Y", 60, (0, 0, 0.9)),
        shapes.torus("Hanger", (0, 0, 1.86), 0.12, 0.04, c, 12, 6, "Y"),
    ]
    return shapes.union(ring, bars)


def chest(c):
    base = shapes.box("Body", (0, 0, 0.45), (2.4, 1.6, 0.9), 0.06, c, 0.15)
    lid = shapes.loft(
        "Lid",
        [[(x, 0.78 * math.cos(a), 0.8 + 0.6 * math.sin(a)) for a in [math.pi * k / 8 for k in range(9)]] for x in [-1.2 + 0.15 * k for k in range(17)]],
        c,
    )
    bands = [shapes.box(f"Band{i}", (x, 0, 0.75), (0.16, 1.68, 1.5), 0.03, c, 0.15) for i, x in enumerate((-0.7, 0.7))]
    return shapes.union(base, [lid] + bands)


def goblet(c):
    return shapes.lathe(
        "Body",
        [(0.4, 0), (0.42, 0.05), (0.12, 0.14), (0.08, 0.55), (0.12, 0.62), (0.42, 0.85), (0.5, 1.35), (0.44, 1.38), (0.38, 1.12)],
        24,
        c,
    )


def emerald(c):
    return shapes.lathe("Body", [(0.04, -0.42), (0.45, 0.0), (0.34, 0.22), (0.24, 0.26)], 8, c)


def spoon(c):
    bowl = shapes.sphere("Body", (0, -0.42, 0), 0.5, c, 3, (0.62, 1.0, 0.24))
    handle = shapes.box("Handle", (0, 0.35, 0.05), (0.14, 1.0, 0.07), 0.03, c, 0.08)
    return shapes.union(bowl, [handle])


def button(c):
    return shapes.lathe("Body", [(0.35, 0), (0.36, 0.06), (0.34, 0.11), (0.27, 0.12), (0.25, 0.08)], 20, c)


def lantern(c):
    square = lambda r, z: [(r, r, z), (-r, r, z), (-r, -r, z), (r, -r, z)]
    base = shapes.box("Body", (0, 0, 0.08), (1.0, 1.0, 0.16), 0.03, c, 0.2)
    glass = shapes.box("Glass", (0, 0, 0.7), (0.8, 0.8, 1.2), 0.04, c, 0.2)
    roof = shapes.loft("Roof", [square(0.5, 1.22), square(0.08, 1.62)], c)
    handle = shapes.torus("Handle", (0, 0, 1.76), 0.18, 0.04, c, 12, 6, "Y")
    return shapes.union(base, [glass, roof, handle])


def pocket_watch(c):
    case = shapes.lathe("Body", [(0.52, 0), (0.55, 0.12), (0.5, 0.26), (0.44, 0.27), (0.42, 0.22)], 28, c)
    rotate(case, "X", 90, (0, 0, 0.13))
    crown_knob = shapes.lathe("Crown", [(0.09, 0.45), (0.1, 0.62), (0.08, 0.68)], 10, c)
    ring = shapes.torus("Ring", (0, 0, 0.8), 0.14, 0.035, c, 12, 6, "X")
    return shapes.union(case, [crown_knob, ring])


def telegraph(c):
    column = shapes.lathe("Body", [(0.5, 0), (0.5, 0.12), (0.32, 0.2), (0.22, 0.6), (0.2, 0.95)], 20, c)
    dial = shapes.lathe("Dial", [(0.42, -0.125), (0.45, 0.0), (0.42, 0.125)], 24, c)
    rotate(dial, "X", 90)
    for v in dial.data.vertices:
        v.co.z += 1.2
    dial.data.update()
    lever = rotate(shapes.box("Lever", (0, -0.17, 1.3), (0.08, 0.08, 0.5), 0.02, c), "X", 25, (0, -0.17, 1.2))
    return shapes.union(column, [dial, lever])


def binoculars(c):
    tubes = []
    for i, x in enumerate((-0.28, 0.28)):
        tube = shapes.lathe(f"Tube{i}", [(0.2, -0.5), (0.24, -0.35), (0.2, 0.2), (0.15, 0.5)], 16, c, (x, 0, 0))
        rotate(tube, "X", 90)
        tubes.append(tube)
    bridge = shapes.box("Bridge", (0, 0, 0), (0.5, 0.3, 0.14), 0.03, c)
    return shapes.union(tubes[0], [tubes[1], bridge])


def safe(c):
    body = shapes.box("Body", (0, 0, 1.0), (2.0, 2.0, 2.0), 0.08, c, 0.5)
    dial = rotate(shapes.lathe("Dial", [(0.25, -1.0), (0.27, -1.08), (0.22, -1.14)], 20, c, (0, 0, 0)), "X", -90)
    for v in dial.data.vertices:
        v.co.z += 1.15
        v.co.x -= 0.35
    handle = shapes.box("Handle", (0.45, -1.06, 1.0), (0.12, 0.16, 0.6), 0.04, c)
    return shapes.union(body, [dial, handle])


def gold_bar(c):
    rect = lambda w, d, z: [(w, d, z), (-w, d, z), (-w, -d, z), (w, -d, z)]
    return shapes.loft("Body", [rect(0.8, 0.4, 0), rect(0.66, 0.28, 0.5)], c)


def gramophone(c):
    base = shapes.box("Body", (0, 0, 0.25), (1.4, 1.4, 0.5), 0.05, c, 0.2)
    stem = shapes.lathe("Stem", [(0.08, 0.3), (0.08, 0.8)], 12, c)
    knuckle = shapes.sphere("Knuckle", (0, 0, 0.82), 0.14, c, 2)
    horn = shapes.lathe("Horn", [(0.08, 0.0), (0.1, 0.5), (0.2, 0.8), (0.45, 1.05), (0.6, 1.15), (0.5, 1.11)], 24, c)
    rotate(horn, "X", 55)
    for v in horn.data.vertices:
        v.co.z += 0.82
    horn.data.update()
    return shapes.union(base, [stem, knuckle, horn])


ITEMS = {
    "Shard": shard,
    "Mosaic": mosaic,
    "BronzeCoin": lambda c: coin(c, 0.5),
    "Amphora": amphora,
    "Tablet": tablet,
    "SilverCoin": lambda c: coin(c, 0.55),
    "Statuette": statuette,
    "Crown": crown,
    "Orb": orb,
    "Nail": nail,
    "Bottle": bottle,
    "CopperCoin": lambda c: coin(c, 0.5),
    "Compass": compass,
    "Doubloon": lambda c: coin(c, 0.55),
    "Astrolabe": astrolabe,
    "Chest": chest,
    "Goblet": goblet,
    "Emerald": emerald,
    "Spoon": spoon,
    "Button": button,
    "Lantern": lantern,
    "PocketWatch": pocket_watch,
    "Telegraph": telegraph,
    "Binoculars": binoculars,
    "Safe": safe,
    "GoldBar": gold_bar,
    "Gramophone": gramophone,
}


def build():
    shapes.setup_scene()
    names = sys.argv[sys.argv.index("--") + 2].split(",") if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 2 else list(ITEMS)
    for index, name in enumerate(names):
        coll = shapes.collection(name)
        obj = ITEMS[name](coll)
        obj.name = name
        obj.data.name = name
        obj.data.transform(Matrix.Translation((index * SPACING, 0, 0)))
        shapes.shade(obj, 35)
        shapes.material(obj, "Loot", (0.8, 0.8, 0.8))
        d = obj.dimensions
        print(f"[build] {name}: {len(obj.data.polygons)} faces, {d.x:.2f} x {d.y:.2f} x {d.z:.2f}")
    out = Path(sys.argv[sys.argv.index("--") + 1]) if "--" in sys.argv else ASSET / "Source" / "Treasures.blend"
    out.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(out), relative_remap=True)


build()
