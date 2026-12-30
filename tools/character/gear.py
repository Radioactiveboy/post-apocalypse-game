"""Makes the strapped-on gear (NpcGear.FITTED) as skinned meshes shaped from
the body itself: each piece is a sheet wrapped round what's under it (skin,
hair, shirts), set off by its own thickness, and it bends with whatever part
of the body it lies on. So a belt sits on a waist and a plate on a shoulder.
Writes gear.glb, and each piece into shapes.json/.bin so bake_face_shapes.gd
can make it follow faces. Run after gymwear.py:
/tmp/bpyvenv/bin/python gear.py -- OUT/wardrobe.blend OUT/gymwear.glb ../../assets/characters/wardrobe.glb OUT/gear.glb OUT/

Blender's axes in the rest pose: x to his left, -y forward, z up. Material
slots are named for what NpcGear paints them with (its MATERIALS)."""
import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common, bpy, bmesh  # noqa: E401
import numpy as np
from math import sin, cos, pi, radians
from mathutils import Vector
from mathutils.bvhtree import BVHTree

src, gymwear, wardrobe, out_glb, shapes_dir = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.open_mainfile(filepath=src)
arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
body = next(o for o in bpy.data.objects if o.name.endswith(".body"))
BODY_VERTS = 13380  # MakeHuman's body proper; the rest is helpers
key = body.shape_key_add(name="fitnow", from_mix=True)
bco = [Vector(d.co) for d in key.data][:BODY_VERTS]
body.shape_key_remove(key)
faces = [p.vertices[:] for p in body.data.polygons if max(p.vertices) < BODY_VERTS]
hair = [v.co.copy() for v in next(o for o in bpy.data.objects if o.name.endswith(".short02")).data.vertices]
groups = [g.name for g in body.vertex_groups]
bones = {b.name for b in arm.data.bones if b.use_deform}
pull = [{groups[g.group]: g.weight for g in v.groups if groups[g.group] in bones and g.weight > 0.001} for v in body.data.vertices[:BODY_VERTS]]


def tree_of(points, polys):
    return BVHTree.FromPolygons(points, polys)


def on(vertex, *names):
    return sum(w for b, w in pull[vertex].items() if b in names)


skin = tree_of(bco, faces)
tri = [t for f in faces for t in ((f[0], f[1], f[2]), (f[0], f[2], f[3]))[:len(f) - 2]]
skin_tris = tree_of(bco, tri)
worn = {}  # clothes as they are in the game
for path in (gymwear, wardrobe):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    for o in set(bpy.data.objects) - before:
        if o.type == 'MESH':
            w = o.matrix_world
            worn[o.name.split(".")[1] if "." in o.name else o.name] = tree_of([w @ v.co for v in o.data.vertices], [p.vertices[:] for p in o.data.polygons])
        bpy.data.objects.remove(o, do_unlink=True)
SHIRTS = [worn[n] for n in ("gym_singlet", "gym_stringer", "gym_tee")]
SLEEVES = [worn[n] for n in ("gym_tee", "sweatshirt", "cutoff_sweatshirt", "toigo_fisherman_sweater")]


# --- Sheets ------------------------------------------------------------------
def hull(points):
    """The points with a skin stretched over them, to throw rays at."""
    bm = bmesh.new()
    for p in points:
        bm.verts.new(p)
    made = bmesh.ops.convex_hull(bm, input=bm.verts[:])
    bmesh.ops.delete(bm, geom=[v for v in set(made["geom_interior"] + made["geom_unused"]) if isinstance(v, bmesh.types.BMVert)], context='VERTS')
    bm.normal_update()
    tree = BVHTree.FromBMesh(bm)
    bm.free()
    return tree


def reach(trees, start, way, far=0.4):
    """How far out from `start` the outermost of `trees` is."""
    best = 0.0
    for tree in trees:
        hit = tree.ray_cast(start + way * far, -way, far)[0]
        if hit is not None:
            best = max(best, (hit - start).dot(way))
    return best


def smooth(grid, times, round_u=False):
    for _ in range(times):
        old = [row[:] for row in grid]
        for i, row in enumerate(old):
            for j, p in enumerate(row):
                near = [old[i][k % len(row)] for k in (j - 1, j + 1) if round_u or 0 <= k < len(row)]
                near += [old[k][j] for k in (i - 1, i + 1) if 0 <= k < len(old)]
                if len(near) == 4:
                    grid[i][j] = p * 0.5 + sum(near, Vector()) / 8
    return grid


class Piece:
    """One piece of gear, in as many sheets as it takes. "ride" is the bone it
    all hangs off, or None to go with the skin under each point."""

    def __init__(self, name, ride=None):
        self.name, self.ride = name, ride
        self.verts, self.faces, self.shade, self.uv, self.rides = [], [], [], [], []

    def add(self, points, quads, material, shade, uv, ride=None):
        base = len(self.verts)
        self.verts += points
        self.faces += [([base + i for i in q], material) for q in quads]
        self.shade += shade
        self.uv += uv
        self.rides += [ride or self.ride] * len(points)

    def sheet(self, grid, material, thick=0.004, round_u=False, out=None, roll=0.0, ride=None):
        """A grid of points (rows of columns), `thick` deep, outwards. `out`
        says which way that is from a point; `roll` turns its rim into a bead."""
        rows, cols = len(grid), len(grid[0])
        normal = []
        for i in range(rows):
            line = []
            for j in range(cols):
                a = grid[i][(j - 1) % cols if round_u else max(j - 1, 0)]
                b = grid[i][(j + 1) % cols if round_u else min(j + 1, cols - 1)]
                c, d = grid[max(i - 1, 0)][j], grid[min(i + 1, rows - 1)][j]
                n = (b - a).cross(d - c)
                n = n.normalized() if n.length > 1e-9 else Vector((0, 0, 1))
                line.append(n if n.dot(out(grid[i][j])) >= 0 else -n)
            normal.append(line)
        points, shade, uv = [], [], []
        for layer in (1, 0):
            for i in range(rows):
                along = 0.0
                for j in range(cols):
                    if j:
                        along += (grid[i][j] - grid[i][j - 1]).length
                    rim = i in (0, rows - 1) or (not round_u and j in (0, cols - 1))
                    points.append(grid[i][j] + normal[i][j] * (thick * layer + (roll if rim else 0.0) * layer))
                    shade.append((1.0 if rim else 0.82) if layer else 0.4)
                    uv.append((along, sum((grid[k][j] - grid[k - 1][j]).length for k in range(1, i + 1))))
        at = lambda layer, i, j: (0 if layer else rows * cols) + i * cols + j % cols
        flip = (grid[0][1] - grid[0][0]).cross(grid[1][0] - grid[0][0]).dot(normal[0][0]) < 0
        quads = []
        last = cols if round_u else cols - 1
        for i in range(rows - 1):
            for j in range(last):
                quads.append([at(1, i, j), at(1, i, j + 1), at(1, i + 1, j + 1), at(1, i + 1, j)])
                quads.append([at(0, i, j), at(0, i + 1, j), at(0, i + 1, j + 1), at(0, i, j + 1)])
        for j in range(last):
            quads.append([at(1, 0, j), at(0, 0, j), at(0, 0, j + 1), at(1, 0, j + 1)])
            quads.append([at(1, rows - 1, j), at(1, rows - 1, j + 1), at(0, rows - 1, j + 1), at(0, rows - 1, j)])
        if not round_u:
            for i in range(rows - 1):
                quads.append([at(1, i, 0), at(1, i + 1, 0), at(0, i + 1, 0), at(0, i, 0)])
                quads.append([at(1, i, cols - 1), at(0, i, cols - 1), at(0, i + 1, cols - 1), at(1, i + 1, cols - 1)])
        self.add(points, [q[::-1] for q in quads] if flip else quads, material, shade, uv, ride)
        return normal

    def rivet(self, at, normal, size, material="iron", ride=None):
        side = normal.orthogonal().normalized()
        up = normal.cross(side)
        points = [at + normal * size * 0.6]
        for r, h in ((0.7, 0.4), (1.0, -0.1)):
            points += [at + (side * cos(a) + up * sin(a)) * size * r + normal * size * h for a in (k * pi / 3 for k in range(6))]
        quads = [[0, 1 + k, 1 + (k + 1) % 6] for k in range(6)]
        quads += [[1 + k, 7 + k, 7 + (k + 1) % 6, 1 + (k + 1) % 6] for k in range(6)]
        self.add(points, quads, material, [1.0] * 13, [(p.x, p.z) for p in points], ride)

    def tube(self, path, radius, material, closed=False, ride=None, sides=8, flat=1.0):
        """`radius` can be a list, one for each point of the path."""
        n = len(path)
        points, uv = [], []
        up = Vector((0, 0, 1))
        for i, p in enumerate(path):
            way = (path[(i + 1) % n if closed else min(i + 1, n - 1)] - path[(i - 1) % n if closed else max(i - 1, 0)]).normalized()
            side = way.cross(up)
            side = side.normalized() if side.length > 0.05 else way.orthogonal().normalized()
            over = side.cross(way)
            r = radius[i] if isinstance(radius, list) else radius
            points += [p + (side * cos(a) + over * sin(a) * flat) * r for a in (k * 2 * pi / sides for k in range(sides))]
            uv += [(i * 0.02, k * 0.01) for k in range(sides)]
        quads = [[i * sides + k, i * sides + (k + 1) % sides, (i + 1) % n * sides + (k + 1) % sides, (i + 1) % n * sides + k] for i in range(n if closed else n - 1) for k in range(sides)]
        if not closed:
            quads += [list(range(sides))[::-1], [(n - 1) * sides + k for k in range(sides)]]
        self.add(points, quads, material, [0.85] * len(points), uv, ride)

    def weights(self):
        """Per vertex, {bone: weight}: what the body under it does."""
        out = []
        for p, ride in zip(self.verts, self.rides):
            if ride and not callable(ride):
                out.append({ride: 1.0} if isinstance(ride, str) else ride)
                continue
            at, _, f, _ = (ride() if ride else skin_tris).find_nearest(p)
            out.append(blend(at, tri[f] if not ride else ride.tris[f]))
        return out


def corners(at, ids):
    a, b, c = (bco[i] for i in ids)
    n = (b - a).cross(c - a)
    area = n.length_squared or 1e-12
    u = (c - b).cross(at - b).dot(n) / area
    v = (a - c).cross(at - c).dot(n) / area
    w = np.clip([u, v, 1 - u - v], 0, 1)
    return w / w.sum()


def blend(at, ids):
    mix = {}
    for i, w in zip(ids, corners(at, ids)):
        for b, g in pull[i].items():
            mix[b] = mix.get(b, 0) + g * w
    return mix


def around(trees, centre, heights, gap, count=48, start=0.0, end=2 * pi, tilt=0.0, flare=None):
    """Rows at `heights`, a point every so far round from the front (0) by his
    left, `gap` off the outermost of `trees`. `tilt`: metres the front drops."""
    whole = abs(end - start - 2 * pi) < 1e-6
    grid = []
    for h in heights:
        row = []
        for j in range(count):
            a = start + (end - start) * j / (count if whole else count - 1)
            way = Vector((sin(a), -cos(a), 0))
            at = Vector((centre[0], centre[1], h - tilt * cos(a)))
            row.append(at + way * (reach(trees, at, way) + gap + (flare(h, a) if flare else 0.0)))
        grid.append(row)
    return grid


def away(x, y):
    return lambda p: Vector((p.x - x, p.y - y, 0.0)) + Vector((0, 0, 1e-4))


def steps(a, b, n):
    return [a + (b - a) * i / (n - 1) for i in range(n)]


pieces = []


def piece(name, ride=None):
    pieces.append(Piece(name, ride))
    return pieces[-1]


# --- Shoulder: three plates lapped like a lobster's tail ----------------------
JOINT = Vector((0.206, -0.02, 1.496))
DOWN = (Vector((0.386, -0.022, 1.29)) - JOINT).normalized()
FORE = Vector((0, -1, 0))
UP = DOWN.cross(FORE).normalized()
UP = UP if UP.x > 0 else -UP
ARM = ("upperarm_l", "clavicle_l", "lowerarm_l")


class ArmSkin:
    """Only the arm and shoulder, so nothing takes after the ribs beside it."""
    def __init__(self):
        self.tris = [t for t in tri if all(on(i, *ARM) > 0.5 for i in t)]
        self.tree = tree_of(bco, self.tris)

    def __call__(self):
        return self.tree


arm_skin = ArmSkin()


def shoulder(s, turn, gap, trees):
    """A point `s` metres down the arm from the joint, `turn` round from its top."""
    way = UP * cos(turn) + FORE * sin(turn)
    at = JOINT + DOWN * s
    return at + way * (reach(trees, at, way, 0.2) + gap)


over_arm = [i for i in range(BODY_VERTS) if on(i, *ARM) > 0.5 and -0.07 < (bco[i] - JOINT).dot(DOWN) < 0.17]
cloth_over = []
for tree in SLEEVES:
    for i in over_arm:
        out = (bco[i] - JOINT - DOWN * (bco[i] - JOINT).dot(DOWN)).normalized()
        d = reach([tree], JOINT + DOWN * (bco[i] - JOINT).dot(DOWN), out, 0.16)
        if d and out.dot(UP) > -0.2:
            cloth_over.append(JOINT + DOWN * (bco[i] - JOINT).dot(DOWN) + out * d)
arm_hull = hull([bco[i] for i in over_arm] + cloth_over)

pad = piece("pauldron", arm_skin)
OUT_OF_ARM = lambda p: p - JOINT - DOWN * (p - JOINT).dot(DOWN)
# [from, to, how far round, off the arm, flare at the bottom]
LAMES = [(0.075, 0.15, 74, 0.006, 0.003), (0.03, 0.105, 86, 0.0115, 0.004), (-0.05, 0.06, 94, 0.017, 0.007)]
for n, (top, foot, wide, gap, flare) in enumerate(LAMES):
    rows, cols = 9, 25
    grid = []
    for i in range(rows):
        t = i / (rows - 1)
        s = top + (foot - top) * t
        # The corners are cut round.
        half = radians(wide) * (1 - 0.3 * max(0, 1 - t * 3) ** 2 - 0.14 * max(0, t * 4 - 3) ** 2)
        grid.append([shoulder(s, -half + 2 * half * j / (cols - 1), gap + flare * t ** 3, [arm_hull]) for j in range(cols)])
    smooth(grid, 5)
    normal = pad.sheet(grid, "paint" if n == 1 else "steel", 0.003, out=OUT_OF_ARM, roll=0.0025)
    # Rolled bottom edge, and rivets down each side.
    pad.tube([grid[-1][j] + normal[-1][j] * 0.002 for j in range(cols)], 0.0038, "steel", sides=6)
    for j in (2, cols - 3):
        for i in (3, 6):
            pad.rivet(grid[i][j] + normal[i][j] * 0.004, normal[i][j], 0.0055)
    if n == 2:
        for j in (8, cols // 2, cols - 9):
            pad.rivet(grid[1][j] + normal[1][j] * 0.004, normal[1][j], 0.0055)
# The straps that hold it: round the arm under the last plate, and a tab over
# the collarbone.
ring = [[shoulder(0.165 + 0.022 * i, 2 * pi * j / 36, 0.0035, [arm_skin.tree]) for j in range(36)] for i in (0, 0.5, 1)]
pad.sheet(smooth(ring, 2, True), "leather", 0.003, round_u=True, out=OUT_OF_ARM)
buckle = [[p + OUT_OF_ARM(p).normalized() * 0.0035 for p in row[3:7]] for row in ring]
pad.sheet(buckle, "iron", 0.002, out=OUT_OF_ARM)
for turn in (-38, 38):  # and a strap down each side from the plates to it
    pad.sheet([[shoulder(s, radians(turn + d), 0.004, [arm_skin.tree]) for d in (-9, 0, 9)] for s in steps(0.1, 0.185, 6)], "leather", 0.003, out=OUT_OF_ARM)

# --- Waist ---------------------------------------------------------------------
belt = piece("weight_belt")
MIDDLE = (0.0, 0.03)
heights = steps(1.083, 1.178, 7)
torso = [skin] + SHIRTS
rings = []
for h in heights:
    row = around(torso, MIDDLE, [h], 0.0, 64)[0]
    # Pulled tight, it goes straight over the hollows.
    tight = hull([Vector((p.x, p.y, p.z + d)) for p in row for d in (-0.01, 0.01)])
    rings.append(around([tight], MIDDLE, [h], 0.004, 64)[0])
smooth(rings, 6, True)
# Deeper behind than in front, as they're cut.
for i, row in enumerate(rings):
    for j, p in enumerate(row):
        behind = 0.5 - 0.5 * cos(2 * pi * j / 64)
        p.z = 1.13 + (heights[i] - 1.13) * (0.72 + 0.38 * behind)
normal = belt.sheet(rings, "leather", 0.007, round_u=True, out=away(*MIDDLE), roll=-0.002)
for i, lift in ((1, 0.0072), (5, 0.0072)):  # stitching
    belt.sheet([[p + n * lift for p, n in zip(rings[i], normal[i])], [p + n * lift + Vector((0, 0, 0.003)) for p, n in zip(rings[i], normal[i])]], "thread", 0.0008, round_u=True, out=away(*MIDDLE))
for i, wide in ((3, 0.011),):  # the strap round the outside
    belt.sheet([[p + n * 0.0072 + Vector((0, 0, d)) for p, n in zip(rings[i], normal[i])] for d in (-wide, 0, wide)], "dark", 0.0035, round_u=True, out=away(*MIDDLE))
front = rings[3][0] + Vector((0, -0.013, 0))
frame = [front + Vector((x, y, z)) for x, y, z in ((-0.026, 0.002, -0.021), (0.026, 0.002, -0.021), (0.026, 0.002, 0.021), (-0.026, 0.002, 0.021))]
belt.tube([frame[k].lerp(frame[(k + 1) % 4], t) for k in range(4) for t in (0.0, 0.33, 0.67)], 0.0036, "iron", closed=True, sides=6)
belt.tube([front + Vector((-0.024, -0.003, 0)), front + Vector((0.03, -0.003, 0))], 0.0026, "iron", sides=6)

def settle(p, trees, gap):
    """Down onto the skin, then out till it's clear of every shirt."""
    at, n, _, _ = skin.find_nearest(p)
    q = at + n * gap
    for _ in range(3):
        for tree in trees:
            hit = tree.ray_cast(at + n * 0.09, -n, 0.09)[0]
            if hit is not None and (hit - at).dot(n) + gap > (q - at).dot(n):
                q = at + n * ((hit - at).dot(n) + gap)
    return q


# An apron: a bib on a neck strap, a skirt to above the knee, tied behind. Hung
# off a hull, so it falls straight from the chest and belly like stiff cloth.
apron = piece("apron")
APRON_SHIRTS = SHIRTS + [worn[n] for n in ("toigo_basic_tucked_t-shirt", "male_casualsuit01")]
BIB_TOP, WAIST, HEM = 1.375, 1.09, 0.62
front = [p for p in bco if HEM - 0.1 < p.z < BIB_TOP + 0.06 and p.y < 0.03 and abs(p.x) < 0.2]
for h in steps(HEM, BIB_TOP + 0.04, 24):
    for x in steps(-0.16, 0.16, 17):
        for tree in APRON_SHIRTS + [worn["toigo_wool_pants"]]:
            hit = tree.ray_cast(Vector((x, -0.5, h)), Vector((0, 1, 0)), 0.55)[0]
            if hit is not None:
                front.append(hit)
fall = hull(front)


def apron_at(x, h):
    hit = fall.ray_cast(Vector((x, -0.6, h)), Vector((0, 1, 0)), 0.7)[0]
    # Past the hull's edge it wraps on round him.
    y = hit.y if hit is not None else 0.02
    return Vector((x, y - 0.008, h))


def apron_half(h):
    if h > WAIST:
        return 0.105 + 0.085 * ((BIB_TOP - h) / (BIB_TOP - WAIST)) ** 2.2
    return 0.19 + 0.012 * (WAIST - h) / (WAIST - HEM)


grid = []
for h in steps(BIB_TOP, HEM, 22):
    half = apron_half(h)
    row = []
    for j in range(21):
        u = -1 + 2 * j / 20
        p = apron_at(half * u * 0.93, h)
        # The sides fold back round the hips, and the skirt hangs in soft pleats.
        if h < WAIST + 0.03:
            p.y += 0.055 * max(0.0, abs(u) - 0.55) / 0.45
            p.y -= 0.024 * min(1.0, max(0.0, WAIST - h) / 0.12)
            p.y -= 0.005 * sin(u * 9.5) * min(1.0, (WAIST - h + 0.03) / 0.3)
        row.append(p)
    grid.append(row)
smooth(grid, 5)
apron.sheet(grid, "cloth", 0.0035, out=away(0.0, 0.1), roll=0.0015)
band = around([skin] + APRON_SHIRTS + [worn["toigo_wool_pants"]], MIDDLE, steps(WAIST - 0.014, WAIST + 0.014, 3), 0.011, 64)
apron.sheet(smooth(band, 5, True), "dark", 0.003, round_u=True, out=away(*MIDDLE))
for side in (-1, 1):  # the neck strap, up from the bib's corners and round behind
    path = [apron_at(side * 0.09, BIB_TOP - 0.02) + Vector((0, -0.003, 0))]
    for z in steps(BIB_TOP + 0.02, 1.47, 5):
        at = Vector((side * (0.09 - 0.12 * (z - BIB_TOP)), 0.0, z))
        path.append(at + Vector((0, -1, 0)) * (reach([skin] + APRON_SHIRTS, at, Vector((0, -1, 0)), 0.3) + 0.009))
    for a in steps(radians(52), radians(180), 12):
        way = Vector((side * sin(a), -cos(a), 0))
        at = Vector((0, 0, 1.56)) + way * 0.085
        path.append(settle(Vector((at.x, at.y, 1.61 - 0.03 * max(cos(a), 0))), APRON_SHIRTS, 0.007))
    for _ in range(3):
        path[1:-1] = [path[k] * 0.5 + (path[k - 1] + path[k + 1]) * 0.25 for k in range(1, len(path) - 1)]
    apron.tube(path, 0.0085, "dark", sides=6, flat=0.4)
# The pocket.
pocket = [[apron_at(x, h) + Vector((0, -0.032, 0)) for x in steps(-0.075, 0.075, 7)] for h in steps(0.99, 0.87, 5)]
apron.sheet(smooth(pocket, 2), "dark", 0.002, out=away(0.0, 0.1))

# Below the waist it hangs from the belly and is pushed along by both legs,
# so it doesn't split into a pair of trousers.
apron.follow = {}
for n, p in enumerate(apron.verts):
    if p.z < WAIST - 0.02:
        down = (WAIST - 0.02 - p.z) / (WAIST - 0.02 - HEM)
        left = min(max(0.5 + p.x / 0.26, 0.0), 1.0)
        apron.rides[n] = {"pelvis": 1 - 0.7 * down, "thigh_l": 0.7 * down * left, "thigh_r": 0.7 * down * (1 - left)}
        apron.follow[n] = Vector((p.x, p.y, max(p.z, WAIST - 0.06)))

# --- Heads ---------------------------------------------------------------------
HEAD = (0.0, -0.058)
head = [p for i, p in enumerate(bco) if on(i, "head", "neck_01") > 0.5]
ears = lambda p: abs(p.x) > 0.072 and 1.7 < p.z < 1.8 and -0.08 < p.y < 0.02
bare = [p for p in head if not ears(p)]
FROM_HEAD = away(*HEAD)
SKULL = Vector((0.0, -0.05, 1.79))
FROM_SKULL = lambda p: p - SKULL


def dome(trees, gap, rim, rows=9, cols=32, top=1.0):
    """Over the crown, down to height rim(turn) at the bottom."""
    grid = []
    for i in range(rows):
        row = []
        for j in range(cols):
            a = 2 * pi * j / cols
            flat = Vector((sin(a), -cos(a), 0))
            low = Vector((SKULL.x, SKULL.y, rim(a)))
            foot = low + flat * reach(trees, low, flat)
            lowest = (foot - SKULL).normalized()
            up = Vector((0, 0, 1))
            way = lowest.slerp(up, (1 - i / (rows - 1)) * 0.985 * top)
            row.append(SKULL + way * (reach(trees, SKULL, way) + gap))
        grid.append(row)
    return grid


def loop(p, tree, y, gap, top, wide=0.009, material="dark", lean=0.0):
    """A chin strap: down from height `top` one side, under the jaw, up the other."""
    centre = Vector((0, 0, 1.73))
    grid = []
    for d in (-wide, 0, wide):
        row = []
        for a in steps(-0.5 * pi - 0.45, 0.5 * pi + 0.45, 33):
            way = Vector((sin(a), 0, -cos(a)))
            at = centre + Vector((0, y + d, 0))
            hit = reach([tree], at, way, 0.3) + gap
            q = at + way * hit
            if q.z > top:
                q.z = top
            q.y += lean * (q.z - 1.66)
            row.append(q)
        grid.append(row)
    smooth(grid, 2)
    p.sheet(grid, material, 0.0025, out=lambda q: Vector((q.x, 0, q.z - 1.75)))


jaw = hull([p for p in head if p.y < -0.03 and 1.6 < p.z < 1.82 and not ears(p) and p.y > -0.13])
crown_hair = hull(hair + [p for p in bare if p.z > 1.77])
crown_bare = hull([p for p in bare if p.z > 1.74])
crown_ears = hull(hair + [p for p in head if p.z > 1.69])

helm = piece("strap_helmet", "head")
BROW = 1.8
shell = smooth(dome([crown_hair], 0.007, lambda a: BROW, 9, 36), 3, True)
helm.sheet(shell, "steel", 0.003, round_u=True, out=FROM_SKULL)
band = around([hull([p for row in shell for p in row])], HEAD, (BROW - 0.016, BROW - 0.002, BROW + 0.013), 0.004, 48)
bn = helm.sheet(band, "iron", 0.0035, round_u=True, out=FROM_HEAD, roll=0.0005)
over = [hull([p for row in shell for p in row])]
for way in (Vector((0, -1, 0)), Vector((1, 0, 0))):  # strap iron over the top
    side = way.cross(Vector((0, 0, 1)))
    strip = []
    for d in (-0.013, 0, 0.013):
        row = []
        for a in steps(0.03, pi - 0.03, 25):
            ray = way * cos(a) + Vector((0, 0, 1)) * sin(a)
            at = SKULL + Vector((0, 0, 0.01)) + side * d
            row.append(at + ray * (reach(over, at, ray) + 0.0035))
        strip.append(row)
    sn = helm.sheet(strip, "iron", 0.003, out=FROM_SKULL)
    for j in (4, 20):
        helm.rivet(strip[1][j] + sn[1][j] * 0.003, sn[1][j], 0.0055, "steel")
for j in range(0, 48, 6):
    helm.rivet(band[1][j] + bn[1][j] * 0.004, bn[1][j], 0.0055, "steel")
for side in (-1, 1):  # cheeks
    a, b = radians(58), radians(112)
    grid = []
    for i, h in enumerate(steps(BROW - 0.008, 1.695, 8)):
        t = i / 7
        lo, hi = a + 0.16 * t, b - 0.34 * t ** 2
        grid.append(around([crown_ears], HEAD, [h if h > 1.7 else 1.7], 0.008, 11, side * lo, side * hi)[0])
        for p in grid[-1]:
            p.z = h
    smooth(grid, 3)
    cn = helm.sheet(grid, "steel", 0.003, out=FROM_HEAD, roll=0.001)
    for j in (2, 8):
        helm.rivet(grid[2][j] + cn[2][j] * 0.003, cn[2][j], 0.0045)
nape = around([crown_ears], HEAD, steps(BROW - 0.008, 1.715, 7), 0.007, 19, radians(122), radians(238), flare=lambda h, a: 0.16 * (BROW - h) ** 1.3)
helm.sheet(smooth(nape, 3), "steel", 0.003, out=FROM_HEAD, roll=0.001)
loop(helm, jaw, -0.075, 0.003, 1.73)

pot = piece("pot_helmet", "head")
rim_at = around([crown_hair], HEAD, [1.806], 0.0, 48)[0]
wide = max(abs(p.x) for p in rim_at) + 0.006
deep = (max(p.y for p in rim_at) - min(p.y for p in rim_at)) / 2 + 0.006
cy = (max(p.y for p in rim_at) + min(p.y for p in rim_at)) / 2
top_z = max(p.z for p in hair) + 0.012


def oval(h, grow=0.0, count=40):
    lean = 0.05 * (h - 1.8)
    return [Vector((sin(a) * (wide + grow), cy + lean - cos(a) * (deep + grow), h - 0.004 * cos(a))) for a in (2 * pi * j / count for j in range(count))]


walls = [oval(h, g) for h, g in ((1.796, 0.0), (1.80, 0.0), (1.83, 0.001), (1.86, 0.0005), (top_z - 0.012, 0.001), (top_z - 0.003, -0.002), (top_z, -0.012))]
walls += [oval(top_z + d, -wide * g) for g, d in ((0.35, -0.0015), (0.7, -0.0005), (0.995, -0.0005))]
pot.sheet(walls, "steel", 0.0025, round_u=True, out=lambda p: p - Vector((0, cy, 1.8)))
pot.tube(oval(1.797, 0.002), 0.0045, "steel", closed=True, sides=6)
for side in (-1, 1):
    root = Vector((side * (wide + 0.002), cy, 1.868))
    pot.tube([root + Vector((side * 0.03 * sin(a), 0.034 * cos(a), 0.004 * sin(a))) for a in steps(0, pi, 9)], 0.0045, "iron", sides=6)
    for d in (-0.034, 0.034):
        pot.rivet(root + Vector((0, d, 0)), Vector((side, 0, 0)), 0.008)
loop(pot, jaw, -0.07, 0.003, 1.80)

band_piece = piece("headband", "head")
strip = smooth(around([crown_hair], HEAD, steps(1.786, 1.822, 5), 0.0015, 48, tilt=-0.008), 3, True)
hn = band_piece.sheet(strip, "cloth", 0.004, round_u=True, out=FROM_HEAD, roll=-0.0015)
tie = strip[2][24]
band_piece.tube([tie + Vector((x, 0.007, 0)) for x in (-0.012, -0.005, 0.005, 0.012)], [0.005, 0.0095, 0.0095, 0.005], "cloth", flat=1.2)
neck_back = [hull(hair + [p for p in head if p.z > 1.6])]
for side, drop in ((-1, 0.075), (1, 0.1)):
    tail = []
    for t in steps(0, 1, 6):
        h = tie.z - 0.004 - drop * t
        x = side * (0.004 + 0.022 * t)
        y = cy
        at = Vector((x, y, h))
        q = at + Vector((0, 1, 0)) * (reach(neck_back, at, Vector((0, 1, 0))) + 0.006)
        tail.append([q + Vector((d, 0, 0)) for d in (-0.011 - 0.003 * t, 0, 0.011 + 0.003 * t)])
    band_piece.sheet(tail, "cloth", 0.002, out=lambda p: Vector((0, 1, 0)))

guard = piece("headguard", "head")
PADDED = 0.013


def padded(grid, material="cloth", **more):
    """Stuffed: thickest in the middle, rounded off at the rim."""
    rows, cols = len(grid), len(grid[0])
    whole = more.get("round_u", False)
    lifted = guard.sheet(grid, material, 0.004, out=FROM_SKULL, roll=-0.002, **more)
    puffed = []
    for i in range(rows):
        line = []
        for j in range(cols):
            edge = min(i, rows - 1 - i) / (rows - 1) * 2
            if not whole:
                edge = min(edge, min(j, cols - 1 - j) / (cols - 1) * 2)
            line.append(grid[i][j] + lifted[i][j] * (0.001 + PADDED * (1 - (1 - min(edge * 1.3, 1)) ** 2) ** 0.5))
        puffed.append(line)
    guard.sheet(puffed, material, 0.001, out=FROM_SKULL, **more)
    return puffed, lifted


brow, brown = padded(smooth(around([crown_hair], HEAD, steps(1.782, 1.838, 9), 0.002, 48), 3, True), round_u=True)
guard.sheet([[p + n * 0.0012 for p, n in zip(brow[i], brown[i])] for i in (3, 4, 5)], "tape", 0.0008, round_u=True, out=FROM_SKULL)
strip = []
for d in steps(-0.022, 0.022, 5):
    row = []
    for a in steps(0.28, pi - 0.28, 21):
        ray = Vector((1, 0, 0)) * cos(a) + Vector((0, 0, 1)) * sin(a)
        at = SKULL + Vector((0, d + 0.01, 0))
        row.append(at + ray * (reach([crown_hair], at, ray) + 0.002))
    strip.append(row)
padded(strip)
for side in (-1, 1):
    ear = around([crown_ears], HEAD, steps(1.80, 1.692, 9), 0.002, 11, side * radians(80), side * radians(122))
    padded(smooth(ear, 2))
    cheeks = [hull([p for p in head if p.z > 1.67])]
    padded(smooth(around(cheeks, HEAD, steps(1.765, 1.69, 9), 0.002, 9, side * radians(44), side * radians(84)), 2))
padded(smooth(around([crown_ears], HEAD, steps(1.80, 1.725, 9), 0.002, 13, radians(140), radians(220)), 2))
loop(guard, jaw, -0.08, 0.004, 1.71, 0.011, "cloth")

wool = piece("beanie", "head")
rim = lambda a: 1.779 + 0.013 * cos(a)
cap = smooth(dome([crown_bare], 0.006, rim, 12, 36), 2, True)
for i in range(4):  # slack at the crown
    for p in cap[i]:
        p.z += 0.006 * (1 - i / 4)
        p.y += 0.004
wool.sheet(cap, "knit", 0.004, round_u=True, out=FROM_SKULL)
cuff = []
under_cap = [hull([p for row in cap for p in row])]
for d in steps(-0.007, 0.032, 6):
    row = []
    for j in range(48):
        a = 2 * pi * j / 48
        at = Vector((0, HEAD[1], rim(a) + d))
        way = Vector((sin(a), -cos(a), 0))
        row.append(at + way * (max(reach(under_cap, at, way), reach([crown_bare], at, way) + 0.006) + 0.003))
    cuff.append(row)
wool.sheet(smooth(cuff, 3, True), "knit", 0.005, round_u=True, out=FROM_HEAD, roll=-0.002)

hood = piece("hood_wrap", "head")
nape_hull = [hull([p for p in head if p.z > 1.58])]
fall = lambda a: 1.81 - 0.2 * min(max((abs((a if a < pi else a - 2 * pi)) - radians(62)) / radians(62), 0), 1) ** 1.5
top = dome([crown_ears], 0.008, lambda a: 1.80, 9, 48)
skirt = []
for i in range(1, 9):
    row = []
    for j in range(48):
        a = 2 * pi * j / 48
        h = 1.80 + (fall(a) - 0.006 - 1.80) * i / 8
        at = Vector((0, HEAD[1], h))
        way = Vector((sin(a), -cos(a), 0))
        fold = 0.0035 * sin(a * 11) * min(max(1.76 - h, 0) / 0.08, 1)
        row.append(at + way * (reach(nape_hull + [crown_ears], at, way) + 0.006 + 0.007 * abs(sin(a)) ** 4 + 0.012 * max(-cos(a), 0) ** 4 + fold + 0.05 * max(1.72 - h, 0)))
    skirt.append(row)
hood.sheet(smooth(top + skirt, 3, True), "cloth", 0.003, round_u=True, out=FROM_SKULL)
tie_row = smooth(around([hull([p for row in top[4:] for p in row])], HEAD, (1.803, 1.812, 1.821), 0.0015, 48), 2, True)
hood.sheet(tie_row, "dark", 0.003, round_u=True, out=FROM_HEAD)

rag = piece("face_rag", "head")
muzzle = [hull([p for p in head if 1.63 < p.z < 1.765 and not ears(p)])]
grid = []
for i, h in enumerate(steps(1.752, 1.638, 9)):
    row = []
    for j in range(48):
        a = 2 * pi * j / 48
        # High over the nose, under the ears, knotted at the nape.
        z = 1.715 + (h - 1.715) * (0.35 + 0.65 * max(cos(a), 0) ** 0.7) if cos(a) > 0 else 1.705 + (h - 1.695) * 0.35
        at = Vector((0, HEAD[1], z))
        way = Vector((sin(a), -cos(a), 0))
        row.append(at + way * (reach(muzzle, at, way) + 0.004 + 0.007 * max(cos(a), 0) ** 6 + 0.002 * sin(a * 9 + i)))
    grid.append(row)
rag.sheet(smooth(grid, 3, True), "cloth", 0.003, round_u=True, out=FROM_HEAD)
knot = grid[4][24]
rag.tube([knot + Vector((x, 0.007, 0)) for x in (-0.016, -0.007, 0.007, 0.016)], [0.006, 0.011, 0.011, 0.006], "cloth", flat=1.2)
for side in (-1, 1):
    tail = []
    for t in steps(0, 1, 6):
        at = Vector((side * (0.006 + 0.02 * t), HEAD[1], knot.z - 0.005 - 0.085 * t))
        q = at + Vector((0, 1, 0)) * (reach([skin], at, Vector((0, 1, 0))) + 0.008)
        tail.append([q + Vector((d, 0, 0)) for d in (-0.012, 0, 0.012)])
    rag.sheet(tail, "cloth", 0.002, out=lambda p: Vector((0, 1, 0)))

# --- Round the neck --------------------------------------------------------------
over_shirts = [skin] + [worn[n] for n in ("gym_singlet", "gym_stringer", "gym_tee", "sweatshirt", "cutoff_sweatshirt")]
over_wool = over_shirts + [worn[n] for n in worn if any(k in n for k in ("sweater", "t-shirt", "casualsuit01"))]


def draped(p, trees, gap, ends, wide, material, thick):
    """A length of cloth round the back of the neck with both ends down his
    front; `ends` is how low each hangs."""
    NAPE = Vector((0, 0.0, 1.56))
    grid = []
    for t in steps(0, 1, 7):  # across the width
        row = []
        for side in (1, -1):
            hang = []
            for z in steps(ends[0 if side > 0 else 1], 1.47, 10):
                x = side * (0.048 + wide * t)
                hang.append(front_at(x, z, trees, gap))
            turn = []
            for a in steps(radians(48), radians(180), 14):
                way = Vector((side * sin(a), -cos(a), 0))
                z = 1.60 - 0.055 * t - 0.03 * max(cos(a), 0)
                start = NAPE + way * (0.07 + wide * t * 0.95)
                turn.append(settle(Vector((start.x, start.y, z + 0.03)), trees, gap))
            row.append(hang + turn)
        grid.append(row[0] + row[1][::-1][1:])
    smooth(grid, 8)
    p.sheet(grid, material, thick, out=lambda q: q - Vector((0, 0.0, 1.45 if q.z > 1.5 else q.z)), roll=-0.001)
    return grid


def front_at(x, z, trees, gap):
    at = Vector((x, 0.0, z))
    return at + Vector((0, -1, 0)) * (reach(trees, at, Vector((0, -1, 0)), 0.3) + gap)


towel = piece("towel")
sheet = draped(towel, over_shirts, 0.007, (1.24, 1.31), 0.075, "cloth", 0.006)
for i0 in (2, len(sheet[0]) - 4):  # woven stripe at each end
    towel.sheet([[row[i0 + d] + Vector((0, -0.0072, 0)) for d in (0, 1)] for row in sheet], "dark", 0.0006, out=lambda q: Vector((0, -1, 0)))

scarf = piece("scarf")
throat = [hull([p for p in head if 1.55 < p.z < 1.66])]
for turn, (h, r, gap) in enumerate(((1.575, 0.021, 0.022), (1.608, 0.019, 0.016))):
    path = []
    for j in range(32):
        a = 2 * pi * j / 32
        at = Vector((0, -0.02, h - 0.018 * cos(a)))
        way = Vector((sin(a), -cos(a), 0))
        path.append(at + way * (reach(throat, at, way) + gap + 0.003 * sin(a * 5 + turn)))
    scarf.tube(path, [r + 0.003 * sin(j * 1.7 + turn) for j in range(32)], "cloth", closed=True, sides=10, flat=1.15)
for x, low, tilt in ((0.03, 1.32, 0.03), (-0.012, 1.4, -0.03)):
    tail = []
    for t in steps(0, 1, 9):
        z = 1.565 + (low - 1.565) * t
        tail.append([front_at(x + tilt * t + d, min(z, 1.5), over_wool, 0.007 if x < 0 else 0.013) + Vector((0, -0.02 * max(1 - t * 3, 0), max(z - 1.5, 0))) for d in (-0.03, -0.01, 0.01, 0.03)])
    scarf.sheet(smooth(tail, 2), "cloth" if x > 0 else "dark", 0.004, out=lambda q: Vector((0, -1, 0)))

satchel = piece("satchel")
OVER, UNDER = Vector((-0.115, 0.0, 1.56)), Vector((0.19, 0.03, 1.02))  # right shoulder, left hip
slope = (UNDER - OVER).normalized()
middle = (OVER + UNDER) / 2
strap = []
for d in (-0.018, 0, 0.018):
    row = []
    edge = Vector((0, -1, 0)).cross(slope).normalized()
    for j in range(64):
        a = 2 * pi * j / 64
        way = slope * cos(a) + Vector((0, -1, 0)) * sin(a)
        at = middle + edge * d
        row.append(at + way * (reach(over_wool, at, way, 0.5) + 0.004))
    strap.append(row)
tight = hull([p for row in strap for p in row])  # stretched over the hollows
strap = [[middle + edge * d + (p - middle - edge * d).normalized() * (reach([tight], middle + edge * d * 0.98, (p - middle - edge * d).normalized(), 0.5) + 0.002) for p in row] for d, row in zip((-0.018, 0, 0.018), strap)]
satchel.sheet(smooth(strap, 3, True), "dark", 0.003, round_u=True, out=lambda p: p - middle)
hip = Vector((0.2, 0.0, 0.98))
hip.x = reach([worn[n] for n in worn if "pants" in n or n == "joggers"] + over_wool, Vector((0, 0.02, 0.99)), Vector((1, 0, 0))) + 0.012
sag = []
for i, z in enumerate(steps(1.06, 0.87, 9)):
    t = i / 8
    ring = []
    for j in range(24):
        a = 2 * pi * j / 24
        c, q = cos(a), sin(a)
        box = max(abs(c), abs(q)) ** 0.75  # a rounded oblong
        ring.append(Vector((hip.x + 0.04 + 0.036 * c / box * (0.75 + 0.3 * sin(pi * min(t + 0.25, 1))), 0.02 + 0.125 * q / box, z)))
    sag.append(ring)
base = [[hip + Vector((0.04, 0.02 - hip.y, 0)) + (p - Vector((hip.x + 0.04, 0.02, 0.87))) * k + Vector((0, 0, 0.87 - hip.z - 0.004)) for p in sag[-1]] for k in (0.8, 0.4, 0.02)]
lid = [[Vector((hip.x + 0.04, 0.02, 1.066)) + (p - Vector((hip.x + 0.04, 0.02, 1.06))) * k for p in sag[0]] for k in (0.02, 0.5, 0.85)]
satchel.sheet(smooth(lid + sag + base, 1, True), "cloth", 0.003, round_u=True, out=lambda p: p - Vector((hip.x + 0.04, 0.02, 0.965)), ride={"pelvis": 1.0})
flap = [[Vector((hip.x + 0.04 + x, 0.02 + y, z)) for y in steps(-0.128, 0.128, 9)] for x, z in ((-0.02, 1.069), (0.015, 1.071), (0.034, 1.066), (0.043, 1.05), (0.045, 1.02), (0.047, 0.985))]
satchel.sheet(flap, "dark", 0.004, out=lambda p: Vector((1, 0, 0.6)), ride={"pelvis": 1.0})

goggles = piece("goggles", "head")
webbing = smooth(around([crown_ears, hull([p for row in top for p in row])], HEAD, (1.806, 1.816, 1.826), 0.004, 48, tilt=-0.006), 3, True)
goggles.sheet(webbing, "rubber", 0.003, round_u=True, out=FROM_HEAD)
for side in (-1, 1):
    at = webbing[1][0] + Vector((side * 0.033, 0.004, 0.0))
    way = Vector((side * 0.22, -1, 0.12)).normalized()
    goggles.tube([at, at + way * 0.012, at + way * 0.022], [0.031, 0.029, 0.026], "iron", sides=16)
    goggles.tube([at + way * 0.0225, at + way * 0.0235], [0.022, 0.021], "lens", sides=16)
goggles.tube([webbing[1][0] + Vector((x, -0.012, 0)) for x in (-0.01, 0.01)], 0.006, "iron")

mask = piece("respirator", "head")
grid = []
for i, h in enumerate(steps(1.735, 1.645, 9)):
    row = []
    for j in range(17):
        a = radians(-62 + 124 * j / 16) * (1 - 0.4 * abs(i / 8 - 0.62) ** 1.2 * 1.6)
        at = Vector((0, HEAD[1], h))
        way = Vector((sin(a), -cos(a), 0))
        inner = min(i, 8 - i, j, 16 - j)
        row.append(at + way * (reach(muzzle, at, way) + 0.004 + 0.009 * min(inner / 2.5, 1)))
    grid.append(row)
mask.sheet(smooth(grid, 2), "rubber", 0.004, out=FROM_HEAD, roll=0.002)
for side in (-1, 1):
    at = grid[5][8 + side * 5]
    way = Vector((side * 0.75, -0.85, -0.18)).normalized()
    mask.tube([at - way * 0.004, at + way * 0.012, at + way * 0.013, at + way * 0.034], [0.02, 0.02, 0.027, 0.027], "iron", sides=16)
    mask.tube([at + way * 0.0335, at + way * 0.037], [0.022, 0.02], "cloth", sides=16)
at = grid[5][8]
mask.tube([at + Vector((0, 0.004, 0)), at + Vector((0, -0.014, -0.003))], [0.016, 0.013], "iron", sides=12)
for low, high in ((1.70, 1.715), (1.672, 1.70)):  # straps, round behind the neck
    row = []
    for j in range(33):
        a = radians(52 + 256 * j / 32)
        at = Vector((0, HEAD[1], low + (high - low) * (0.5 - 0.5 * cos(a))))
        way = Vector((sin(a), -cos(a), 0))
        row.append(at + way * (reach(nape_hull + [crown_ears], at, way) + 0.003))
    mask.sheet([[p + Vector((0, 0, d)) for p in row] for d in (-0.006, 0, 0.006)], "rubber", 0.0025, out=FROM_HEAD)

# --- Out ---------------------------------------------------------------------------
header = json.load(open(os.path.join(shapes_dir, "shapes.json")))
blob = open(os.path.join(shapes_dir, "shapes.bin"), "rb").read()
if "gear" in header.get("_made", {}):  # a second go: drop the first
    blob = blob[:header["_made"]["gear"]]
    for name in [k for k in header if k.startswith("gear_")]:
        del header[name]
header["_made"] = {"gear": len(blob)}


def put(a, kind):
    global blob
    at = len(blob)
    blob += np.asarray(a, kind).tobytes()
    return at


for o in list(bpy.data.objects):
    if o is not arm:
        bpy.data.objects.remove(o, do_unlink=True)
for p in pieces:
    name = "gear_" + p.name
    me = bpy.data.meshes.new("survivor." + name)
    me.from_pydata(p.verts, [], [f for f, _ in p.faces])
    slots = sorted({m for _, m in p.faces})
    for m in slots:
        me.materials.append(bpy.data.materials.get("gear." + m) or bpy.data.materials.new("gear." + m))
    for poly, (_, m) in zip(me.polygons, p.faces):
        poly.material_index = slots.index(m)
        poly.use_smooth = True
    uv = me.uv_layers.new(name="UVMap")
    colour = me.color_attributes.new("Color", 'BYTE_COLOR', 'CORNER')
    for l in me.loops:
        uv.data[l.index].uv = p.uv[l.vertex_index]
        s = p.shade[l.vertex_index]
        colour.data[l.index].color_srgb = (s, s, s, 1)
    me.set_sharp_from_angle(angle=radians(42))
    o = bpy.data.objects.new("survivor." + name, me)
    bpy.context.scene.collection.objects.link(o)
    made = {}
    for i, w in enumerate(p.weights()):
        for b, g in sorted(w.items(), key=lambda e: -e[1])[:4]:
            if b not in made:
                made[b] = o.vertex_groups.new(name=b)
            made[b].add([i], g, 'REPLACE')
    o.parent = arm
    o.modifiers.new("Armature", 'ARMATURE').object = arm
    # How each point follows a face: with the nearest bit of skin.
    ids, ws = [], []
    for n, v in enumerate(p.verts):
        at, _, f, _ = skin_tris.find_nearest(getattr(p, "follow", {}).get(n, v))
        ids += tri[f]
        ws += list(corners(at, tri[f]))
    header[name] = {"count": len(p.verts), "pos": put([(v.x, v.z, -v.y) for v in p.verts], np.float32), "shapes": {}, "ref": {"idx": put(ids, np.int32), "w": put(ws, np.float32)}}
    print("GEAR", p.name, len(p.verts), slots)
json.dump(header, open(os.path.join(shapes_dir, "shapes.json"), "w"))
open(os.path.join(shapes_dir, "shapes.bin"), "wb").write(blob)
for o in bpy.data.objects:
    o.select_set(True)
bpy.ops.export_scene.gltf(filepath=out_glb, export_format='GLB', export_apply=True, export_animations=False, export_morph=False,
    export_skins=True, export_yup=True, export_vertex_color='ACTIVE', export_all_vertex_colors=True)
print("EXPORTED", os.path.getsize(out_glb))
