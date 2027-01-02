"""What Drax Industries' contractors wear, built in Blender and baked, one mesh
a piece: ceramic plates painted bone over a quilted black suit, webbing and
buckles holding it on, a rubberised coat off the belt, two gas bottles on a
frame, and the six-sided hood that makes the badge of them. New kit that's been
worn to work: chipped to the composite on the edges, dirty where nobody wipes.

    /tmp/bpyvenv/bin/python tools/drax/armour.py [piece ...]
    /tmp/bpyvenv/bin/python tools/drax/armour.py --preview /tmp/x.png [piece ...]

Writes assets/drax/armour.glb, which DraxArmour hangs on bones. The name on the
chest and the badge on the back are baked into the paint, so they can't come
off it or slide. Limbs are built for the left side and mirrored in the game.

Everything's built where it's worn, in the survivor's rest pose, and written
down the way the game has it: x his left, y up, z ahead of him, in metres.
"""

from __future__ import annotations

import math
import os
import sys

import bpy
import bmesh  # noqa: I001 (only there once bpy is)
from mathutils import Matrix, Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
for place_ in (("tools", "ui", "item_icons"), ("tools", "weapons"), ("tools", "world"), ("tools", "character")):
    sys.path.insert(0, os.path.join(ROOT, *place_))
import export_models  # noqa: E402
import mechanicators as shop  # noqa: E402
import render  # noqa: E402
from mechanicators import steps, sup  # noqa: E402

OUT = os.path.join(ROOT, "assets", "drax", "armour.glb")
ART = os.path.join(ROOT, "assets", "drax", "%s.png")
SIZE = {"drax_chest": 2048, "drax_pack": 1024, "drax_belt": 1024, "drax_hood": 1024, "drax_shoulder": 1024, "drax_forearm": 1024, "drax_tail": 1024, "drax_shin": 1024}

SHOULDER, ELBOW, WRIST = Vector((.206, 1.496, .02)), Vector((.386, 1.29, .022)), Vector((.525, 1.157, .22))
HIP, KNEE, ANKLE = Vector((.115, 1.006, -.004)), Vector((.157, .538, .031)), Vector((.205, .077, .013))
HOOD, HOOD_SIZE = Vector((0, 1.742, 0)), .144
UP = Vector((0, 1, 0))


def g(p):
    """From the game's axes to Blender's."""
    return Vector((p[0], -p[2], p[1]))


# --- What it's made of --------------------------------------------------------------------

def stretched(m, scale, seed=0.0):
    n = m.node("ShaderNodeMapping")
    n.inputs["Scale"].default_value = scale
    n.inputs["Location"].default_value = (seed, seed * .7, seed * 1.3)
    m.link(m.coord("Object"), n.inputs["Vector"])
    return n.outputs["Vector"]


def height_of(m):
    parts = m.node("ShaderNodeSeparateXYZ")
    m.link(m.coord("Object"), parts.inputs["Vector"])
    return parts


def printed(m, art, centre, wide, back=False):
    """A picture painted on, straight from in front (or behind): its colour and where it is."""
    where = height_of(m)
    flat = m.node("ShaderNodeCombineXYZ")
    x = m.math("DIVIDE", m.math("SUBTRACT", where.outputs["X"], centre[0]), -wide if back else wide)
    m.link(m.math("ADD", x, .5), flat.inputs["X"])
    m.link(m.math("ADD", m.math("DIVIDE", m.math("SUBTRACT", where.outputs["Z"], centre[1]), wide), .5), flat.inputs["Y"])
    picture = m.image(ART % art, flat.outputs["Vector"], extension="CLIP")
    return picture.outputs["Color"], picture.outputs["Alpha"]


def enamel(name, light, dark, wear=.5, art=None, dust=True, rim=.0022):
    """Paint on ceramic: chipped through the primer to the composite along the
    edges, scratched, run down by whatever drips, and filthy in the corners. `rim` is how far in
    from an edge it's knocked about: less than the thing is thick."""
    m = render.Mat(name)
    big, fine, grit = m.noise(5.5, 5, .6), m.noise(75.0, 10, .72, distortion=.3), m.noise(320.0, 5, .65)
    edge, crease = m.edges(rim, True), m.math("SUBTRACT", 1.0, m.edges(.022, False))
    colour = m.mix(m.mask(big, .36, .66), light, dark)
    colour = m.mix(m.math("MULTIPLY", m.mask(grit, .42, .75), .22), colour, tuple(c * .5 for c in dark))
    worn = m.math("ADD", m.math("MULTIPLY", edge, .95), m.math("MULTIPLY", fine, .6))
    worn = m.math("ADD", worn, m.math("MULTIPLY", m.mask(big, .5, .75), .05))
    primer, bare = m.mask(worn, .70 - wear * .14, .715 - wear * .14), m.mask(worn, .74 - wear * .14, .755 - wear * .14)
    if art:
        ink, there = printed(m, *art)
        colour = m.mix(m.math("MULTIPLY", there, m.mask(fine, .72, .6)), colour, ink)
    # Scratches, mostly the way things brush past him.
    lines = m.noise(1.0, 3, .5, stretched(m, (16, 16, 330), 3.1))
    more = m.noise(1.0, 3, .5, stretched(m, (260, 260, 22), 8.3))
    scratch = m.math("MULTIPLY", m.math("MAXIMUM", m.mask(lines, .655, .69), m.mask(more, .665, .70)), m.mask(big, .44, .6))
    colour = m.mix(m.math("MULTIPLY", scratch, .8), colour, tuple(c * .42 for c in dark))
    colour = m.mix(primer, colour, (.235, .225, .19))
    colour = m.mix(bare, colour, m.mix(grit, (.028, .029, .028), (.075, .076, .073)))
    # Runs, then what's collected in the corners.
    runs = m.math("MULTIPLY", m.mask(m.noise(1.0, 6, .6, stretched(m, (46, 46, 3.2), 1.7)), .5, .74), m.mask(m.noise(7.0, 4), .4, .66))
    colour = m.mix(m.math("MULTIPLY", runs, .8), colour, (.15, .118, .07))
    colour = m.mix(m.mask(m.math("ADD", m.math("MULTIPLY", crease, .9), m.math("MULTIPLY", fine, .3)), .25, .85), colour, (.05, .042, .03))
    rough = m.mixf(m.mask(fine, .3, .7), .34, .56)
    if dust:
        low = m.math("MULTIPLY", m.mask(m.math("MULTIPLY", height_of(m).outputs["Z"], -1.0), -.62, -.06), m.mask(fine, .28, .62))
        colour = m.mix(m.math("MULTIPLY", low, .72), colour, (.15, .115, .075))
        rough = m.mixf(low, rough, .9)
    rough = m.mixf(bare, m.mixf(m.math("MAXIMUM", runs, crease), rough, .82), .62)
    m.feed("Base Color", colour)
    m.feed("Roughness", rough)
    dents = m.math("MULTIPLY", m.mask(m.noise(17.0, 3, .5), .32, .5), 1.0)
    relief = m.math("ADD", m.math("MULTIPLY", dents, .9), m.math("MULTIPLY", grit, .12))
    relief = m.math("SUBTRACT", relief, m.math("ADD", m.math("MULTIPLY", primer, .25), m.math("ADD", m.math("MULTIPLY", bare, .35), m.math("MULTIPLY", scratch, .2))))
    m.feed("Normal", m.bump(relief, .75, .0016))
    return m.mat


def white(name="DraxWhite", art=None):
    return enamel(name, (.47, .46, .395), (.29, .28, .22), .95, art, rim=.0074)


def green(name="DraxGreen"):
    return enamel(name, (.31, .5, .012), (.2, .34, .01), .62)


def dark_plate(name="DraxDark", art=None):
    return enamel(name, (.04, .043, .041), (.022, .024, .023), .35, art)


def cloth(name, tone, weave, folds=.5, shine=.72):
    """Thick, woven and proofed: dull, creased, grey with dust along the creases."""
    m = render.Mat(name)
    grain = m.math("MULTIPLY", m.noise(1.0, 2, .5, stretched(m, (weave, weave, weave * .25), 1.0)), m.noise(1.0, 2, .5, stretched(m, (weave * .25, weave * .25, weave), 5.0)))
    crumple = m.noise(7.5, 3, .5, distortion=.35)
    ridge = m.math("SUBTRACT", 1.0, m.math("MULTIPLY", m.math("ABSOLUTE", m.math("SUBTRACT", crumple, .5)), 7.0))
    patch = m.noise(6.0, 6, .62)
    colour = m.mix(m.mask(patch, .35, .7), tone, tuple(c * 1.6 + .002 for c in tone))
    rubbed = m.math("ADD", m.math("MULTIPLY", m.edges(.005, True), .9), m.math("MULTIPLY", m.mask(ridge, .7, 1.0), .07))
    colour = m.mix(m.mask(m.math("ADD", rubbed, m.math("MULTIPLY", m.noise(90.0, 6, .7), .35)), .42, .8), colour, (.1, .098, .088))
    colour = m.mix(m.mask(m.math("SUBTRACT", 1.0, m.edges(.02, False)), .2, .9), colour, (.004, .004, .004))
    low = m.math("MULTIPLY", m.mask(m.math("MULTIPLY", height_of(m).outputs["Z"], -1.0), -.85, -.3), m.mask(m.noise(24.0, 8, .7), .36, .66))
    colour = m.mix(m.math("MULTIPLY", low, .6), colour, (.13, .1, .068))
    m.feed("Base Color", colour)
    m.feed("Roughness", m.mixf(m.mask(patch, .35, .7), shine - .12, shine + .14))
    m.feed("Normal", m.bump(m.math("ADD", m.math("MULTIPLY", grain, .5), m.math("MULTIPLY", ridge, folds)), .8, .0022))
    return m.mat


def coat():
    return cloth("DraxCoat", (.016, .018, .017), 900.0, .55, .58)


def suit():
    return cloth("DraxSuit", (.013, .014, .014), 700.0, .3, .82)


def webbing():
    return cloth("DraxWebbing", (.035, .036, .031), 1100.0, .1, .88)


def rubber(name="DraxRubber"):
    return shop.rubber(name)


def steel(name="DraxSteel"):
    return shop.steel(name, .16, .22)


def glass(name="DraxGlass"):
    m = render.Mat(name)
    smear = m.noise(26.0, 6, .65, distortion=1.5)
    m.feed("Base Color", m.mix(m.mask(smear, .45, .75), (.003, .005, .004), (.02, .024, .018)))
    m.feed("Roughness", m.mixf(m.mask(smear, .42, .72), .05, .32))
    return m.mat


# --- Shapes -------------------------------------------------------------------------------

def solid(name, verts, faces, material, bevel=.0022, segments=2, limit=40):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(g(v)) for v in verts], [], faces)
    work = bmesh.new()
    work.from_mesh(mesh)
    bmesh.ops.remove_doubles(work, verts=work.verts, dist=1e-6)
    bmesh.ops.recalc_face_normals(work, faces=work.faces)
    work.to_mesh(mesh)
    work.free()
    for face in mesh.polygons:
        face.use_smooth = True
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    if bevel:
        mod = obj.modifiers.new("Bevel", "BEVEL")
        mod.width, mod.segments, mod.limit_method, mod.angle_limit = bevel, segments, "ANGLE", math.radians(limit)
    render.assign(obj, material)
    return obj


def sheet(name, surface, us, vs, thick, material, lift=0.0, bevel=.0022, loop=False):
    """A plate over surface(u, v, out): `thick` of it, from `lift` off the surface. `loop` joins its sides up."""
    n, rows = len(us), len(vs)
    verts = [surface(u, v, lift + thick * k) for k in (0, 1) for v in vs for u in us]

    def at(k, j, i):
        return k * n * rows + j * n + i % n
    faces = []
    across = n if loop else n - 1
    for j in range(rows - 1):
        for i in range(across):
            faces.append((at(1, j, i), at(1, j, i + 1), at(1, j + 1, i + 1), at(1, j + 1, i)))
            faces.append((at(0, j, i), at(0, j + 1, i), at(0, j + 1, i + 1), at(0, j, i + 1)))
    for i in range(across):
        for j in (0, rows - 1):
            faces.append((at(0, j, i), at(0, j, i + 1), at(1, j, i + 1), at(1, j, i)))
    if not loop:
        for j in range(rows - 1):
            for i in (0, n - 1):
                faces.append((at(0, j, i), at(0, j + 1, i), at(1, j + 1, i), at(1, j, i)))
    return solid(name, verts, faces, material, bevel)


def cut(surface, left, right, low, high, top=.0, bottom=.0):
    """The same surface over -1..1 each way, its corners taken off: `top` and
    `bottom` are how much narrower (0..1) it is by the end, over the last quarter."""
    def f(u, v, out):
        t = (v + 1) / 2
        slim = 1 - top * max(0.0, (t - .72) / .28) - bottom * max(0.0, (.28 - t) / .28)
        mid = (left + right) / 2
        return surface(mid + (right - left) / 2 * u * slim, low + (high - low) * t, out)
    return f


SPAN = [-1, -.97, -.8, -.6, -.4, -.2, 0, .2, .4, .6, .8, .97, 1]
RISE = [-1, -.94, -.72, -.44, -.15, .15, .44, .72, .94, 1]


def table(rows, at):
    """Straight between the rows, eased."""
    if at <= rows[0][0]:
        return rows[0][1:]
    for a, b in zip(rows, rows[1:]):
        if at <= b[0]:
            t = (at - a[0]) / (b[0] - a[0])
            t = t * t * (3 - 2 * t) * .5 + t * .5
            return [p + (q - p) * t for p, q in zip(a[1:], b[1:])]
    return rows[-1][1:]


TRUNK = [(.94, .195, .17, .128), (1.035, .182, .178, .125), (1.06, .15, .166, .1), (1.2, .158, .186, .122), (1.3, .174, .2, .138), (1.4, .18, .206, .146), (1.49, .158, .176, .138), (1.555, .114, .13, .102), (1.6, .1, .112, .096)]


def trunk(u, y, out=0.0):
    """Round him: u degrees from the front to his left. Boxier in front than a man is."""
    wide, front, back = table(TRUNK, y)
    a = math.radians(u)
    deep = front if math.cos(a) > 0 else back
    return Vector(((wide + out) * sup(math.sin(a), .78), y, (deep + out) * sup(math.cos(a), .72)))


def limb(a, b, ahead, rows, squash=.86):
    """Round a limb: phi degrees from `ahead`, t of the way down, and rows of (t, across, deep)."""
    along = (b - a).normalized()
    side = along.cross(ahead).normalized()
    front = side.cross(along).normalized()
    if side.x < 0:
        side = -side

    def f(phi, t, out=0.0):
        across, deep = table(rows, t)
        p = math.radians(phi)
        return a.lerp(b, t) + front * sup(math.cos(p), squash) * (deep + out) + side * sup(math.sin(p), squash) * (across + out)
    return f


def normal(surface, u, v):
    return (surface(u, v, .01) - surface(u, v, 0.0)).normalized()


def bolts(surface, spots, lift, material, radius=.0055):
    return [shop.rivet(g(surface(u, v, lift - .0005)), g(normal(surface, u, v)), material, radius) for u, v in spots]


def rod(a, b, radius, material, sides=12):
    return shop.rod(g(a), g(b), radius, material, sides)


def drum(a, b, profile, material, sides=28):
    obj = shop.drum(g(a), g(b), profile, material, sides)
    for face in obj.data.polygons:
        face.use_smooth = True
    return obj


def block(at, size, material, right=Vector((1, 0, 0)), up=UP, bevel=.003):
    """A box, its size along `right`, `up` and out."""
    right, up = Vector(right).normalized(), Vector(up)
    up = (up - right * up.dot(right)).normalized()
    out = right.cross(up)
    verts = [Vector(at) + right * size[0] * i / 2 + up * size[1] * j / 2 + out * size[2] * k / 2 for i in (-1, 1) for j in (-1, 1) for k in (-1, 1)]
    return solid("Block", verts, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], material, bevel)


def corrugated(points, radius, material, every=.011):
    """A breathing hose: ribbed all the way along."""
    path = []
    for i in range(len(points) - 1):
        p0, p1, p2, p3 = (Vector(points[max(i - 1, 0)]), Vector(points[i]), Vector(points[i + 1]), Vector(points[min(i + 2, len(points) - 1)]))
        for k in range(12):
            t = k / 12
            path.append(.5 * ((2 * p1) + (p2 - p0) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t + (3 * p1 - p0 - 3 * p2 + p3) * t ** 3))
    path.append(Vector(points[-1]))
    far = [0.0]
    for a, b in zip(path, path[1:]):
        far.append(far[-1] + (b - a).length)
    rings, count, j = [], int(far[-1] / every) * 2, 0
    for k in range(count + 1):
        want = far[-1] * k / count
        while j < len(path) - 2 and far[j + 1] < want:
            j += 1
        t = (want - far[j]) / max(far[j + 1] - far[j], 1e-9)
        way = (path[j + 1] - path[j]).normalized()
        side = way.cross(Vector((.3, .2, 1))).normalized()
        over = side.cross(way)
        r = radius * (1.0 if k % 2 else .8)
        rings.append([path[j].lerp(path[j + 1], t) + (side * math.cos(a) + over * math.sin(a)) * r for a in (math.tau * i / 12 for i in range(12))])
    faces = [(k * 12 + i, k * 12 + (i + 1) % 12, (k + 1) * 12 + (i + 1) % 12, (k + 1) * 12 + i) for k in range(len(rings) - 1) for i in range(12)]
    return solid("Hose", [p for ring in rings for p in ring], faces, material, 0)


def buckle(surface, u, v, material, lift, size=(.034, .03)):
    """A side-release clip, lying on a strap that runs round."""
    out, right = normal(surface, u, v), (surface(u + 2, v, 0) - surface(u - 2, v, 0)).normalized()
    at = surface(u, v, lift)
    up = out.cross(right)
    return [block(at, (size[0], size[1], .009), material, right, up, .0025), block(at + out * .004, (size[0] * .45, size[1] * .55, .006), material, right, up, .002)]


def drop(wide, tall, n=14):
    """A drop, point up at nought, its round end at the bottom."""
    r = wide / 2
    c = tall - r
    sweep = math.pi - math.acos(r / c)
    return [(0.0, 0.0)] + [(r * math.sin(t), -c - r * math.cos(t)) for t in steps(-sweep, sweep, n)]


def pressed(name, outline, at, depth, material, bevel=.003, tilt=0.0):
    """An outline standing out `depth` ahead of `at`."""
    n = len(outline)
    lean = Matrix.Rotation(tilt, 3, "X")
    verts = [Vector(at) + lean @ Vector((x, y, z)) for z in (0, depth) for x, y in outline]
    return solid(name, verts, [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], material, bevel)


# --- The pieces -----------------------------------------------------------------------------

def build_chest():
    plate, name_plate, under, strap, metal, black = white(), white("DraxName", ("chest", (0, 1.3), .182)), suit(), webbing(), steel(), dark_plate()
    parts = [sheet("Suit", trunk, steps(-180, 172, 44), steps(1.185, 1.6, 12), .004, under, 0, 0, True)]
    # Quilting under the arms, where there's no plate.
    for s in (-1, 1):
        for k in range(7):
            y = 1.215 + k * .034
            parts.append(sheet("Quilt", cut(trunk, s * 64, s * 116, y, y + .029, .12, .12), SPAN[::2], [-1, -.6, 0, .6, 1], .006, under, .002, .003))
    parts.append(sheet("Breast", cut(trunk, -57, 57, 1.196, 1.402, .1, .2), SPAN, RISE, .009, name_plate, .012, .0034))
    for s in (-1, 1):
        parts.append(sheet("Collarbone", cut(trunk, s * 5, s * 60, 1.41, 1.522, .34, .0), SPAN, RISE, .009, plate, .01, .0034))
        parts += bolts(trunk, [(s * 50, 1.385), (s * 47, 1.222), (s * 13, 1.424), (s * 49, 1.424), (s * 40, 1.492)], .0205, metal)
        # Gills, over each lung.
        for k in range(3):
            parts.append(sheet("Gill", cut(trunk, s * 37, s * 51, 1.318 + k * .018, 1.326 + k * .018), [-1, 0, 1], [-1, 1], .003, black, .0195, .001))
    parts.append(sheet("Sternum", cut(trunk, -3.4, 3.4, 1.41, 1.515), [-1, 0, 1], RISE, .006, black, .01, .002))
    parts.append(sheet("Back", cut(trunk, 122, 238, 1.2, 1.515, .25, .18), SPAN, RISE, .01, plate, .008, .0034))
    parts.append(sheet("Spine", cut(trunk, 172, 188, 1.21, 1.5), [-1, 0, 1], RISE, .006, black, .018, .002))
    for s in (-1, 1):
        for y in (1.245, 1.345):
            parts.append(sheet("Strap", cut(trunk, s * 46, s * 132, y - .013, y + .013), SPAN, [-1, 1], .003, strap, .0135, .0008))
            parts += buckle(trunk, s * 82, y, black, .019)
        # Over the shoulder, from the back plate to the front.
        way = [Vector((s * x, y, z)) for x, y, z in ((.1, 1.47, .165), (.106, 1.535, .11), (.112, 1.57, .03), (.108, 1.55, -.06), (.1, 1.48, -.125))]

        def over(u, v, out, way=way):
            k = min(int(v), 3)
            p = way[k].lerp(way[k + 1], v - k)
            return p + Vector((u * .019, 0, 0)) + (p - Vector((p.x, 1.42, 0))).normalized() * out
        parts.append(sheet("Brace", over, [-1, 0, 1], steps(0, 3.999, 16), .007, strap, .003, .0015))
        parts.append(block(over(0, .55, .011), (.046, .03, .008), metal, (1, 0, 0), way[1] - way[0], .002))
    # A padded collar the hood turns in, and the seal on top of it.
    for low, high, out, mat, bulge in ((1.545, 1.583, .016, under, .008), (1.583, 1.6, .012, black, .002), (1.596, 1.606, .016, green(), .001)):
        parts.append(sheet("Collar", lambda u, t, o, a=low, b=high, w=out, f=bulge: trunk(u, 1.56, o + w + f * math.sin(math.pi * t)) + Vector((0, a + (b - a) * t - 1.56, 0)), steps(-180, 172, 44), steps(0, 1, 4), .012, mat, 0, .002, True))
    return parts


def build_pack():
    """The bottles, and the frame they're strapped to."""
    plate, dark, under, strap, metal, hose, paint = white("PackWhite"), dark_plate("PackDark"), suit(), webbing(), steel(), rubber(), green()
    marked = dark_plate("PackBadge", ("badge_two", (0, 1.37), .105, True))
    parts = [block((0, 1.36, -.163), (.2, .29, .03), dark, bevel=.008), block((0, 1.37, -.186), (.128, .15, .018), marked, bevel=.006)]
    parts += [shop.rivet(g((x, 1.37 + y, -.195)), g((0, 0, -1)), metal, .005) for x in (-.055, .055) for y in (-.066, .066)]
    for y in (1.235, 1.475):
        parts.append(rod((-.14, y, -.18), (.14, y, -.18), .009, metal))
    for s in (-1, 1):
        lean = Vector((-s * .1, 1, 0)).normalized()
        mid = Vector((s * .094, 1.352, -.222))
        foot, top = mid - lean * .215, mid + lean * .215
        parts.append(drum(foot, top, [(0, 0), (.04, 0), (.05, .012), (.0585, .05), (.0605, .09), (.0605, .84), (.057, .9), (.045, .955), (.026, .985), (.022, 1), (0, 1)], plate))
        parts.append(drum(mid + lean * .1, mid + lean * .135, [(.0605, 0), (.0622, .05), (.0622, .95), (.0605, 1)], paint))
        parts.append(drum(foot - lean * .008, foot + lean * .022, [(0, 0), (.052, 0), (.0645, .2), (.0645, .9), (.061, 1)], hose))
        parts.append(drum(top - lean * .006, top + lean * .034, [(.027, 0), (.027, .45), (.018, .5), (.018, 1), (0, 1)], metal, 8))
        # A wheel to turn it on, and a dial to say how much is left.
        wheel = top + lean * .038
        parts.append(drum(wheel, wheel + lean * .009, [(0, 0), (.027, 0), (.03, .3), (.03, .7), (.027, 1), (0, 1)], paint, 10))
        dial = top + lean * .014 + Vector((s * .012, 0, -.018))
        parts += [drum(dial, dial + Vector((s * .012, .004, -.014)), [(0, 0), (.016, 0), (.018, .3), (.018, 1), (.0145, 1), (.0145, .8), (0, .8)], metal, 18)]
        for d in (-.1, .05):
            at = mid + lean * d
            parts.append(drum(at - lean * .012, at + lean * .012, [(.061, 0), (.0636, .06), (.0636, .94), (.061, 1)], strap))
            parts.append(block(at + Vector((s * .02, 0, -.064)), (.032, .03, .009), dark, (1, 0, -s * .3), lean, .0025))
            parts.append(block(at + Vector((-s * .045, 0, .03)), (.05, .024, .04), dark, (1, 0, 0), lean, .004))
        # Over his shoulder and in at the collar.
        parts.append(corrugated([top + lean * .016 + Vector((0, 0, .018)), (s * .158, 1.63, -.15), (s * .166, 1.632, -.07), (s * .158, 1.592, .03), (s * .13, 1.548, .098), (s * .112, 1.522, .122)], .0135, hose))
        parts.append(drum((s * .119, 1.53, .112), (s * .108, 1.514, .134), [(0, 0), (.0175, 0), (.0195, .2), (.0195, .7), (.0165, 1), (0, 1)], metal, 12))
    return parts


def bellows(low, high, count):
    """Where he bends: a concertina of proofed cloth."""
    def f(u, t, out):
        turn = t * count * math.pi
        return trunk(u, low + (high - low) * t, out - .009 + .016 * abs(math.sin(turn)) ** .7 + .0025 * math.sin(math.radians(u * 9) + math.floor(t * count) * 2.1))
    return [sheet("Bellows", f, steps(-180, 174, 60), steps(0, 1, count * 6), .004, suit(), .004, 0, True)]


def build_ribs():
    return bellows(1.135, 1.21, 2)


def build_waist():
    return bellows(1.025, 1.145, 3)


def build_belt():
    plate, dark, strap, metal, tail, paint = white("BeltWhite"), dark_plate("BeltDark"), webbing(), steel(), coat(), green()
    parts = [sheet("Belt", trunk, steps(-180, 172, 44), [.958, .963, 1.0, 1.033, 1.038], .007, strap, .01, .0015, True)]
    for a, b in ((24, 58), (64, 84), (-58, -24), (130, 168), (192, 230)):
        parts.append(sheet("Hip", cut(trunk, a, b, .952, 1.044, .12, .12), SPAN[::2], RISE[::3], .008, plate, .018, .003))
        parts += bolts(trunk, [(a + 5, .998), (b - 5, .998)], .026, metal, .0045)
    # The buckle, which is the badge's outline.
    hexagon = [(math.cos(math.radians(60 * k + 30)) * .05, math.sin(math.radians(60 * k + 30)) * .05) for k in range(6)]
    parts.append(pressed("Buckle", hexagon, (0, .998, .19), .014, metal, .003))
    parts.append(pressed("Face", [(x * .84, y * .84) for x, y in hexagon], (0, .998, .2), .007, dark_plate("BeltBadge", ("badge_two", (0, .998), .066)), .002))

    # The front of the coat, hanging from it.
    def apron(u, t, out):
        wide = .088 * (1 + .14 * t)
        return Vector((u * wide * (1 - max(0.0, t - .86) * 1.9), .96 - .33 * t, .176 + .02 * t - .02 * u * u + .005 * math.sin(u * 5 + t * 2) * t + out))
    parts.append(sheet("Apron", apron, steps(-1, 1, 14), steps(0, 1, 12), .004, tail, .002, .001))
    parts.append(sheet("Piping", lambda u, t, o: apron(u, .96 + .035 * t, o), steps(-1, 1, 14), [0, 1], .0065, paint, .001, .0015))

    # And the back of it, between the two tails.
    def vent(u, t, out):
        wide = .11 * (1 + .25 * t)
        return Vector((u * wide, .96 - .42 * t, -.128 - .035 * t + .012 * u * u - .006 * math.sin(u * 6 + 1 + t) * t - out))
    parts.append(sheet("Vent", vent, steps(-1, 1, 16), steps(0, 1, 12), .004, tail, .002, .001))
    parts.append(sheet("VentPiping", lambda u, t, o: vent(u, .975 + .03 * t, o), steps(-1, 1, 16), [0, 1], .0065, paint, .001, .0015))
    # Samples in a bandolier on one hip, and a case for more on the other.
    for k in range(4):
        u = 62 + k * 11
        at, out = trunk(u, .985, .046), normal(trunk, u, .985)
        parts.append(drum(at - UP * .036, at + UP * .036, [(0, 0), (.0125, 0), (.0125, 1), (0, 1)], paint if k != 2 else glass(), 16))
        parts.append(drum(at + UP * .034, at + UP * .056, [(.0155, 0), (.0155, .7), (.013, 1), (0, 1)], metal, 12))
        parts.append(drum(at - UP * .046, at - UP * .03, [(0, 0), (.0135, 0), (.0155, .3), (.0155, 1)], dark, 12))
        parts.append(block(at - out * .004, (.034, .016, .034), strap, out.cross(UP), UP, .002))
    at, out = trunk(-88, .95, .042), normal(trunk, -88, .95)
    side = out.cross(UP)
    parts.append(block(at, (.13, .125, .055), dark, side, UP, .009))
    parts.append(block(at + UP * .04 + out * .003, (.136, .05, .06), plate, side, UP, .009))
    parts.append(block(at + out * .034 + UP * .016, (.024, .034, .008), metal, side, UP, .002))
    return parts


def build_hood():
    plate, dark, metal, seal, under, paint, dim = white("HoodWhite"), dark_plate("HoodDark"), steel(), rubber(), suit(), green(), glass()

    def six(z, size, n=6):
        """Round the hexagon, its sides a little full, n points to a side."""
        ring = []
        for k in range(6):
            a, b = (Vector((math.cos(math.radians(60 * j + 30)), math.sin(math.radians(60 * j + 30)), 0)) for j in (k, k + 1))
            for i in range(n):
                p = a.lerp(b, i / n)
                p *= 1 + .035 * math.sin(math.pi * i / n)
                ring.append(HOOD + Vector((p.x * HOOD_SIZE * size, p.y * HOOD_SIZE * size, z)))
        return ring

    def tube(name, rows, material, bevel=.006, limit=24, back=False, front=False):
        rings = [six(z, s) for z, s in rows]
        n = len(rings[0])
        faces = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(len(rings) - 1) for i in range(n)]
        if back:
            faces.append(tuple(range(n)))
        if front:
            faces.append(tuple(range((len(rings) - 1) * n, len(rings) * n)))
        return solid(name, [p for ring in rings for p in ring], faces, material, bevel, 3, limit)
    # The shell, in two halves with a seam, domed behind.
    parts = [tube("Shell", [(-.142, .3), (-.136, .5), (-.118, .72), (-.086, .9), (-.04, .985), (.014, 1.0), (.017, .955)], plate, .007, 24, True),
             tube("Band", [(.006, .965), (.03, .965)], seal, 0),
             tube("Face", [(.022, .955), (.025, 1.005), (.13, 1.01), (.176, .965), (.196, .9), (.2, .84), (.196, .76), (.176, .745)], plate, .006),
             tube("Gasket", [(.19, .775), (.194, .745), (.188, .7), (.176, .69)], seal, .002),
             tube("Glass", [(.172, .72), (.181, .6), (.186, .3)], dim, 0, 24, False, True)]
    # Screws round the face, a rail down each side, and a lamp nobody's lit.
    for k in range(6):
        a = math.radians(60 * k + 60)
        way = Vector((math.cos(a), math.sin(a), 0))
        for side in (-.26, .26):
            b = a + side
            p = Vector((math.cos(b), math.sin(b), 0)) * HOOD_SIZE * .865 * math.cos(math.radians(30)) / math.cos(side) * 1.02
            parts.append(shop.rivet(g(HOOD + p + Vector((0, 0, .1955))), g((way.x * .3, way.y * .3, 1)), metal, .0045))
    for s in (-1, 1):
        for k, angle in enumerate((0,)):
            at = HOOD + Vector((s * HOOD_SIZE * .895, 0, .085))
            parts.append(block(at, (.05, .1, .012), dark, (0, 0, -s), UP, .004))
            parts += [block(at + Vector((s * .006, y, 0)), (.04, .012, .006), seal, (0, 0, -s), UP, .002) for y in (-.03, 0, .03)]
        # Where the eyes sit. DraxArmour puts the lights in.
        away = Vector((math.cos(math.pi / 6) * s, math.sin(math.pi / 6), 0))
        tip = HOOD + away * .2 * HOOD_SIZE + Vector((0, 0, .181))
        turn = Matrix.Rotation(math.atan2(away.x, -away.y), 3, "Z")
        outline = [(turn @ Vector((x, y, 0))) for x, y in drop(.06, .081)]
        parts.append(pressed("Socket", [(p.x, p.y) for p in outline], tip - away * .007, .009, metal, .0025))
    # What he breathes through: the drop that got out.
    parts.append(pressed("Mask", drop(.112, .215), HOOD + Vector((0, .032, .168)), .046, seal, .011))
    parts.append(pressed("Drop", drop(.08, .18), HOOD + Vector((0, .008, .206)), .022, paint, .008))
    nose = HOOD + Vector((0, -.131, .222))
    ahead = Vector((0, -.12, 1)).normalized()
    parts.append(drum(nose, nose + ahead * .03, [(.034, 0), (.034, .5), (.031, .8), (.0265, 1), (.0265, .8), (0, .8)], dark, 24))
    for k in range(-2, 3):
        half = math.sqrt(max(.0255 ** 2 - (k * .0095) ** 2, 1e-5))
        parts.append(rod(nose + ahead * .028 + Vector((-half, k * .0095, 0)), nose + ahead * .028 + Vector((half, k * .0095, 0)), .0022, metal, 6))
    for s in (-1, 1):
        cheek = HOOD + Vector((s * .05, -.108, .188))
        parts.append(drum(cheek, cheek + Vector((s * .02, -.012, .012)), [(0, 0), (.021, 0), (.023, .2), (.023, .75), (.019, 1), (0, 1)], dark, 18))
    # The neck of it, tucked down into the collar.
    parts.append(sheet("Neck", lambda u, t, o: trunk(u, 1.56, o - .012 + .005 * math.sin(t * 9)) + Vector((0, .018 + .07 * t, 0)), steps(-180, 172, 32), steps(0, 1, 8), .004, under, 0, 0, True))
    return parts


def build_shoulder():
    plate, dark, strap, metal, under = white("ShoulderWhite"), dark_plate("ShoulderDark"), webbing(), steel(), suit()
    out = Vector((.75, .66, 0))
    arm = limb(SHOULDER, ELBOW, out, [(-.42, .04, .05), (-.3, .07, .075), (-.14, .088, .093), (.15, .092, .098), (.4, .08, .088), (.6, .066, .07), (.9, .06, .063)], .84)
    # Each one over the last, like the scales of something.
    parts = [sheet("Cap", cut(arm, -104, 104, .2, -.38, .42, .0), SPAN, RISE, .009, plate, .008, .0034),
             sheet("Lame", cut(arm, -98, 98, .36, .12, 0, .0), SPAN, RISE[::2] + [1], .008, plate, -.001, .003),
             sheet("LameLow", cut(arm, -92, 92, .52, .31, 0, .1), SPAN, RISE[::2] + [1], .008, plate, -.006, .003),
             sheet("Ridge", cut(arm, -7, 7, .17, -.24), [-1, 0, 1], RISE, .006, dark, .0165, .002)]
    parts += bolts(arm, [(-82, .14), (82, .14), (-84, .33), (84, .33), (-50, -.18), (50, -.18)], .0165, metal)
    # The quilted sleeve, and a plate on the outside of the arm.
    parts.append(sheet("Sleeve", lambda p, t, o: arm(p, t, o - .016 + .006 * abs(math.sin(t * 21))), steps(-180, 168, 30), steps(.1, .9, 26), .004, under, 0, 0, True))
    parts.append(sheet("Upper", cut(arm, -62, 62, .86, .6, .15, .2), SPAN, RISE, .008, plate, 0, .003))
    for t in (.655, .8):
        parts.append(sheet("Strap", lambda p, v, o, t=t: arm(p, t + v, o), steps(-180, 168, 30), [-.035, .035], .003, strap, -.005, .0008, True))
        parts += buckle(arm, 112, t, dark, .002, (.026, .022))
    return parts


def ball(at, radius, material, tall=1.0):
    """Padding in the crook of a joint, so there's never a hole there."""
    return sheet("Ball", lambda u, v, o: Vector(at) + Vector((math.cos(math.radians(v)) * math.sin(math.radians(u)), math.sin(math.radians(v)) * tall, math.cos(math.radians(v)) * math.cos(math.radians(u)))) * (radius + o), steps(-180, 165, 23), steps(-84, 84, 12), .002, material, 0, 0, True)


def build_forearm():
    plate, dark, strap, metal, paint, under = white("ArmWhite"), dark_plate("ArmDark"), webbing(), steel(), green(), suit()
    out = Vector((.69, .72, 0))
    arm = limb(ELBOW, WRIST, out, [(-.12, .05, .054), (.08, .053, .058), (.34, .056, .062), (.84, .042, .046), (1.0, .039, .043)], .84)
    parts = [sheet("Vambrace", cut(arm, -106, 106, .84, .08, .2, .12), SPAN, RISE, .008, plate, .005, .003),
             sheet("Guard", cut(arm, -40, 40, .7, .16, .3, .22), SPAN[::2], RISE, .007, plate, .0125, .003),
             sheet("Stripe", cut(arm, -98, 98, .825, .77), SPAN, [-1, 1], .003, paint, .012, .001),
             sheet("Sleeve", lambda p, t, o: arm(p, t, o - .004 + .004 * abs(math.sin(t * 24))), steps(-180, 168, 30), steps(-.1, .95, 26), .003, under, 0, 0, True),
             sheet("Cuff", arm, steps(-180, 168, 30), [.86, .88, .93, .95], .006, rubber(), .003, .002, True)]
    parts.append(ball(ELBOW, .0515, under))
    for t in (.24, .62):
        parts.append(sheet("Strap", lambda p, v, o, t=t: arm(p, t + v, o), steps(96, 264, 16), [-.04, .04], .003, strap, .006, .0008))
        parts += buckle(arm, 150, t, dark, .011, (.026, .022))
    parts += bolts(arm, [(-30, .24), (30, .24), (-26, .6), (26, .6), (-88, .14), (88, .14)], .0195, metal, .0045)
    parts += bolts(arm, [(-84, .7), (84, .7)], .013, metal, .0045)
    return parts


def build_tail():
    """Half of the coat's skirts. It hangs off the thigh, so they part as he walks."""
    hide, paint, strap, metal = coat(), green(), webbing(), steel()

    def skirt(u, t, out):
        p = math.radians(u)
        sway = (.006 * math.sin(u * .105 + 1.3) + .004 * math.sin(u * .19 + t * 3.0)) * (.25 + 1.5 * t)
        wide, deep = .116 + .036 * t, .146 + .034 * t
        at = HIP.lerp(KNEE, t * .98 + .07)
        return at + Vector((math.sin(p) * (wide + sway + out), 0, math.cos(p) * (deep + sway + out) + .012))
    us = steps(-24, 200, 52)
    parts = [sheet("Skirt", skirt, us, steps(0, 1, 16), .004, hide, 0, .0012),
             sheet("Hem", lambda u, t, o: skirt(u, .935 + .055 * t, o), us, [0, .5, 1], .0065, hide, -.001, .0012),
             sheet("Piping", lambda u, t, o: skirt(u, .99 + .016 * t, o), us, [0, 1], .009, paint, -.002, .002),
             sheet("Flap", lambda u, t, o: skirt(u, .14 + .3 * t, o), steps(66, 122, 12), steps(0, 1, 6), .012, hide, .003, .003),
             sheet("Lid", lambda u, t, o: skirt(u, .11 + .12 * t, o), steps(63, 125, 12), steps(0, 1, 3), .006, hide, .014, .002)]
    at = skirt(94, .245, .024)
    parts.append(drum(at, at + normal(skirt, 94, .245) * .006, [(0, 0), (.009, 0), (.009, .5), (.006, 1), (0, 1)], metal, 12))
    for u in (-17, 192):
        parts.append(sheet("Seam", lambda v, t, o, u=u: skirt(u + v * 2.2, t, o), [-1, 1], steps(0, .93, 14), .006, hide, .001, .001))
    return parts


def build_shin():
    plate, dark, strap, metal, gaiter = white("ShinWhite"), dark_plate("ShinDark"), webbing(), steel(), coat()
    shift = Vector((.014, 0, -.022))
    leg = limb(KNEE + shift, ANKLE + shift, Vector((0, 0, 1)), [(-.05, .078, .094), (.14, .078, .096), (.34, .088, .106), (.62, .086, .106), (.84, .086, .112), (.95, .084, .112)], .88)
    parts = [sheet("Gaiter", lambda p, t, o: leg(p, t, o + .0035 * math.sin(p * .14 + t * 11) * t), steps(-180, 172, 44), steps(.1, .93, 22), .004, gaiter, 0, 0, True),
             sheet("Hem", leg, steps(-180, 172, 44), [.9, .92, .95], .007, rubber(), .001, .002, True),
             sheet("Greave", cut(leg, -86, 86, .86, .17, .1, .18), SPAN, RISE, .01, plate, .007, .0036),
             sheet("Keel", cut(leg, -13, 13, .8, .25, .4, .3), [-1, -.5, 0, .5, 1], RISE, .008, plate, .0165, .003),
             sheet("Calf", cut(leg, 128, 232, .7, .24, .25, .25), SPAN, RISE, .008, plate, .006, .003)]
    for t in (.32, .6):
        for s in (-1, 1):
            parts.append(sheet("Strap", lambda p, v, o, t=t: leg(p, t + v, o), steps(s * 78, s * 136, 10), [-.03, .03], .003, strap, .011, .0008))
            parts += buckle(leg, s * 106, t, dark, .017, (.03, .026))
    parts += bolts(leg, [(-70, .26), (70, .26), (-72, .76), (72, .76), (-34, .8), (34, .8)], .017, metal)
    # The knee's six-sided, like everything else of theirs, and domed.
    knee = KNEE + Vector((.002, -.008, .07))
    for size, depth, mat, bevel in ((.082, .016, dark, .005), (.07, .034, plate, .011), (.036, .039, dark, .003)):
        parts.append(pressed("Knee", [(math.cos(math.radians(60 * k + 30)) * size, math.sin(math.radians(60 * k + 30)) * size) for k in range(6)], knee, depth, mat, bevel, .08))
    parts.append(sheet("KneeStrap", lambda p, v, o: leg(p, .02 + v, o), steps(40, 320, 24), [-.03, .03], .004, strap, .004, .001))
    return parts


BUILDERS = {"drax_chest": build_chest, "drax_pack": build_pack, "drax_ribs": build_ribs, "drax_waist": build_waist, "drax_belt": build_belt, "drax_hood": build_hood,
            "drax_shoulder": build_shoulder, "drax_forearm": build_forearm, "drax_tail": build_tail, "drax_shin": build_shin}


def finish(name, parts):
    """One mesh of them, its flat faces shaded flat and its edges round."""
    obj = export_models.join(name, parts)
    obj.data.set_sharp_from_angle(angle=math.radians(50))
    mod = obj.modifiers.new("Flat", "WEIGHTED_NORMAL")
    mod.keep_sharp, mod.weight = True, 60
    bpy.ops.object.modifier_apply(modifier="Flat")
    return obj


def preview(path, names):
    scene = bpy.context.scene
    objects = []
    for name in names:
        parts = BUILDERS[name]()
        bpy.context.view_layer.update()
        obj = finish(name, parts)
        objects.append(obj)
        print(name, sum(len(p.vertices) - 2 for p in obj.data.polygons), "triangles", flush=True)
    scene.cycles.samples = 16
    scene.render.resolution_x, scene.render.resolution_y = 620, 900
    render.light("Front", (-1.4, -2.4, 3.0), 110, (1, .95, .9), .8)
    render.light("Back", (1.4, 2.2, 2.6), 90, (.8, .9, 1), .8)
    render.light("Side", (2.4, -1.0, 1.4), 45, (.7, .9, 1), .8)
    for k, turn in enumerate((-24, 150)):
        for camera in [o for o in scene.objects if o.type == "CAMERA"]:
            bpy.data.objects.remove(camera)
        render.frame_camera(objects, turn, 6, 1.05)
        scene.render.filepath = path.replace(".png", "-%d.png" % k)
        bpy.ops.render.render(write_still=True)


def main():
    args = sys.argv[1:]
    render.reset()
    if args and args[0] == "--preview":
        return preview(args[1], args[2:] or list(BUILDERS))
    export_models.SIZE = SIZE
    shop.SIZE = SIZE
    bpy.context.scene.cycles.samples = 12
    done = []
    for name in args or BUILDERS:
        parts = BUILDERS[name]()
        bpy.context.view_layer.update()
        obj = finish(name, parts)
        shop.bake(name, obj)
        obj.hide_render = True
        done.append(obj)
        print("baked", name, sum(len(p.vertices) - 2 for p in obj.data.polygons), "triangles", flush=True)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in done:
        obj.hide_render = False
        obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True, export_yup=True, export_tangents=True,
        export_image_format="JPEG", export_jpeg_quality=88, export_materials="EXPORT")
    print("EXPORTED", OUT, flush=True)


if __name__ == "__main__":
    main()
