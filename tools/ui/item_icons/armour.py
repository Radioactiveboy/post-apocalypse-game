"""Cheap protective clothes: a miner's helmet, a quilted jacket, rigger's
gloves and plated trousers (see render.py).

builders(kit) takes the render module for its shapes and materials.
"""

from __future__ import annotations

import math

import bpy


def _pivot(name: str, parts, degrees: float):
    pivot = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(pivot)
    for part in parts:
        if part.parent is None:
            part.parent = pivot
    pivot.rotation_euler = (0, 0, math.radians(degrees))
    return parts


def builders(kit):
    def miners_helmet(paths, posed=True):
        """Life size, sized to the survivor's head and hair: the middle of
        the rim at the origin, facing -y (tools/character/helmet.py exports it)."""
        paint = kit.painted_metal("PitYellow", (0.4, 0.16, 0.008), 0.45, 0.5, 9.0)
        iron = kit.rust_metal("Bracket", (0.3, 0.28, 0.26), 0.5, 60.0, 0.4)
        hide = kit.leather("Band", (0.035, 0.02, 0.011), (0.14, 0.085, 0.05), 0.6, 0.25)
        wide, deep, tall = 0.109, 0.134, 0.13

        def shell_at(theta, up, out=0.0):
            """A point on the shell: round it, 0 to 1 up it, `out` off it."""
            r = max(0.0, 1.0 - up ** 2.25) ** 0.5
            return kit.Vector((math.cos(theta) * (wide * r + out), math.sin(theta) * (deep * r + out), tall * up))
        # Up the outside from the rolled lip of the brim, over, and back down inside.
        prof = [(1.0, "lip", 0.0)] + [(1.0, "brim", t) for t in (1.0, 0.85, 0.6, 0.35, 0.15, 0.0)]
        prof += [(1.0, "out", (i / 26) ** 0.8) for i in range(1, 27)] + [(1.0, "in", 1.0 - (i / 14) ** 1.2) for i in range(1, 15)]
        prof += [(1.0, "under", t) for t in (0.0, 0.4, 0.8, 1.0)] + [(1.0, "lip", 0.0)]
        rows = [(1.0, float(i)) for i in range(len(prof))]
        dents = [((0.062, -0.052, 0.098), 0.034, 0.011), ((-0.085, 0.05, 0.062), 0.026, 0.006), ((0.03, 0.105, 0.06), 0.02, 0.005)]

        def shape(co, theta, t):
            _, part, along = prof[round(t * (len(prof) - 1))]
            front, back = max(0.0, -math.sin(theta)) ** 2.5, max(0.0, math.sin(theta)) ** 2.5
            reach = 0.02 + 0.024 * front + 0.012 * back
            if part in ("brim", "under", "lip"):
                on = shell_at(theta, 0.0, 0.004 + (reach + (0.0022 if part == "lip" else 0.0)) * (1.0 if part == "lip" else along))
                on.z = 0.003 - reach * (0.42 if part == "lip" else 0.42 * along ** 1.6)
                on.z += {"brim": 0.0013, "under": -0.0013, "lip": 0.0}[part]
                return on
            on = shell_at(theta, along)
            # Pressed ribs, front to back over the crown: a tall one between two low.
            rise = min(1.0, max(0.0, (along - 0.42) / 0.25))
            lift = 0.0075 * math.exp(-(on.x / 0.0085) ** 4) + 0.004 * (math.exp(-((on.x - 0.036) / 0.0055) ** 4) + math.exp(-((on.x + 0.036) / 0.0055) ** 4))
            if part == "out":
                on += kit.Vector((on.x / wide ** 2, on.y / deep ** 2, on.z / tall ** 2)).normalized() * lift * rise
            for at, size, depth in dents:
                off = kit.Vector(at)
                on -= off.normalized() * depth * math.exp(-((on - off).length / size) ** 2)
            if part == "in":  # The lining's dented along with it.
                return kit.Vector((on.x * 0.965, on.y * 0.965, on.z - 0.004 * along))
            return on
        shell = kit.lathe("Shell", rows, 160, deform=shape)
        kit.assign(shell, paint)
        parts = [shell]

        def ring(name, low, high, off, thick, material):
            """A band round the shell, inside it if `off` is negative."""
            section = [(low, off), (low, off + thick), (high, off + thick), (high, off), (low, off)]
            band = kit.lathe(name, [(1.0, float(i)) for i in range(5)], 128,
                             deform=lambda co, theta, t: shell_at(theta, section[round(t * 4)][0], section[round(t * 4)][1]))
            kit.assign(band, material)
            return band
        parts.append(ring("HatBand", 0.03, 0.17, 0.0004, 0.0024, hide))
        parts.append(ring("SweatBand", 0.0, 0.26, -0.0085, 0.0028, hide))

        def fix(obj, theta, up, off):
            """Stands an object made facing -y on the shell."""
            at = shell_at(theta, up)
            out = kit.Vector((at.x / wide ** 2, at.y / deep ** 2, 1.1 * max(0.0, up) ** 1.25 / tall))
            obj.rotation_mode = "QUATERNION"
            obj.rotation_quaternion = out.to_track_quat("-Y", "Z")
            obj.location = at + out.normalized() * off
            bpy.context.view_layer.update()
            return obj
        front = -math.pi / 2
        plate = kit.box("LampPlate", (0.044, 0.004, 0.042), 0.0014, 3)
        kit.assign(plate, iron)
        fix(plate, front, 0.42, 0.003)
        parts.append(plate)
        turn, at = plate.rotation_quaternion, plate.location.copy()
        for x in (-0.013, 0.013):
            hook = kit.tube("Hook", [at + turn @ kit.Vector(p) for p in ((x, -0.001, -0.01), (x, -0.012, -0.0105), (x, -0.0125, 0.004))], 0.0021, iron)
            parts.append(hook)
        stud = [(0.0, 0.0), (0.0034, 0.0), (0.0031, 0.0011), (0.002, 0.0019), (0.0, 0.0022)]

        def rivet(where, way):
            head = kit.lathe("Rivet", stud, 16)
            head.rotation_mode = "QUATERNION"
            head.rotation_quaternion = way.to_track_quat("Z", "Y")
            head.location = where
            kit.assign(head, iron)
            parts.append(head)
        for x in (-0.017, 0.017):
            for z in (-0.016, 0.016):
                rivet(at + turn @ kit.Vector((x, -0.0019, z)), turn @ kit.Vector((0, -1, 0)))
        for side in (0.0, math.pi):
            for step in (-0.16, 0.16):
                on = shell_at(side + step, 0.3)
                way = kit.Vector((on.x / wide ** 2, on.y / deep ** 2, on.z / tall ** 2)).normalized()
                rivet(on, way)
        # The clip at the back that kept the lamp's cable tidy.
        clip = kit.box("CableClip", (0.016, 0.005, 0.024), 0.0015, 3)
        kit.assign(clip, iron)
        parts.append(fix(clip, math.pi / 2, 0.32, 0.003))
        if not posed:
            return parts, None
        return _pivot("HelmetPivot", parts, 32), dict(azimuth=0, elevation=22)

    def quilted_jacket(paths):
        quilt = kit.cloth("Quilt", paths["weave"], 16.0, (0.06, 0.075, 0.035), (0.014, 0.018, 0.008), grime=0.7, bump=0.6, seed=41.0)
        rib = kit.cloth("JacketRib", paths["knit"], 14.0, (0.06, 0.05, 0.035), (0.012, 0.01, 0.007), grime=0.6, bump=0.9, seed=43.0)
        brass = kit.brass("Zip", 0.4, 120.0)
        outline = kit.mirror_outline([(0.0, -0.3), (0.25, -0.3), (0.265, 0.1), (0.37, -0.16), (0.47, -0.115), (0.3, 0.3), (0.11, 0.35), (0.06, 0.31), (0.0, 0.3)])

        def pad(x, y):
            # Fat squares, sunk along the stitching.
            u, v = abs(math.sin(math.pi * x / 0.088)), abs(math.sin(math.pi * y / 0.088))
            return 0.03 * (u * v) ** 0.38
        body = kit.outline_slab("Jacket", outline, 0.03, 0.0055)
        kit.crumple(body, pad, 0.014, 0.12, 6.0)
        kit.assign(body, quilt)
        kit.soften(body, 2, 1)
        parts = [body]
        for name, quad in (("Hem", [(-0.25, -0.35), (0.25, -0.35), (0.25, -0.295), (-0.25, -0.295)]),
                           ("CuffL", [(-0.38, -0.215), (-0.495, -0.165), (-0.47, -0.11), (-0.365, -0.155)]),
                           ("CuffR", [(0.38, -0.215), (0.495, -0.165), (0.47, -0.11), (0.365, -0.155)])):
            band = kit.outline_slab(name, quad if name != "CuffL" else quad[::-1], 0.034, 0.005)
            kit.crumple(band, lambda x, y: 0.0, 0.01, 0.07, 2.0)
            kit.assign(band, rib)
            kit.soften(band, 3, 1)
            parts.append(band)
        ring = [(0.078 + 0.022 * math.cos(a / 16 * math.tau), 0.022 * math.sin(a / 16 * math.tau)) for a in range(17)]
        collar = kit.lathe("Collar", ring, 96)
        collar.scale = (1.0, 0.55, 0.9)
        collar.location = (0.0, 0.3, kit.surface_z(body, 0.0, 0.25))
        kit.assign(collar, rib)
        parts.append(collar)
        zip_line = [(0.0, 0.25 - 0.59 * i / 24, kit.surface_z(body, 0.0, max(0.25 - 0.59 * i / 24, -0.28)) + 0.004) for i in range(25)]
        parts.append(kit.tube("Zip", zip_line, 0.0055, brass))
        return _pivot("JacketPivot", parts, -8), dict(azimuth=0, elevation=58)

    def work_gloves(paths):
        hide = kit.leather("Hide", (0.13, 0.05, 0.012), (0.3, 0.16, 0.06), 0.7, 0.4)
        palm = kit.leather("Palm", (0.04, 0.017, 0.007), (0.13, 0.065, 0.03), 0.7, 0.4)
        thread = kit.Mat("GloveThread").set(Base_Color=(0.45, 0.36, 0.2, 1), Roughness=0.8).mat
        parts = []
        for side, x0, turn, lift in ((1.0, -0.075, 14.0, 0.0), (-1.0, 0.085, -20.0, 0.012)):
            blobs = [((0.0, 0.0, 0.022), (0.047, 0.055, 0.02))]
            for i, (fx, length) in enumerate(((-0.034, 0.05), (-0.012, 0.062), (0.011, 0.058), (0.033, 0.043))):
                for k in range(4):
                    blobs.append(((fx * (1.0 + 0.12 * k), 0.045 + length * k / 3, 0.021 - 0.002 * k), (0.0125, 0.016, 0.0125)))
            for k in range(4):
                blobs.append(((-side * (0.042 + 0.012 * k), -0.012 + 0.017 * k, 0.02), (0.014, 0.016, 0.0135)))
            hand = kit.blob("Hand", blobs, 0.0028)
            kit.assign(hand, hide)
            cuff = kit.lathe("Cuff", [(0.04, 0.0), (0.047, -0.03), (0.056, -0.075), (0.053, -0.075), (0.044, -0.03), (0.037, 0.0)], 64)
            cuff.rotation_euler = (math.radians(-90), 0, 0)
            cuff.scale = (1.08, 0.42, 1.0)
            cuff.location = (0.0, -0.035, 0.022)
            kit.assign(cuff, hide)
            # A second layer over the knuckles, sewn on.
            corners = [(-0.036, -0.022), (0.036, -0.022), (0.036, 0.034), (-0.036, 0.034)]
            patch = kit.outline_slab("Patch", corners, 0.003, 0.0022)
            for v in patch.data.vertices:
                v.co.z += kit.surface_z(hand, v.co.x, v.co.y)
            kit.assign(patch, palm)
            loop = [(x * 0.88, y * 0.88 + 0.001) for x, y in corners]
            sewn = kit.stitches("GloveStitch", [(x, y, kit.surface_z(hand, x, y) + 0.003) for x, y in loop], 0.006, 0.004, thread)
            mine = [hand, cuff, patch] + sewn
            holder = bpy.data.objects.new("Glove", None)
            bpy.context.scene.collection.objects.link(holder)
            for part in mine:
                part.parent = holder
            holder.location = (x0, 0.0, lift)
            holder.rotation_euler = (0, 0, math.radians(turn))
            parts += mine
        return parts, dict(azimuth=0, elevation=60)

    def plated_trousers(paths):
        canvas = kit.cloth("PlatedCanvas", paths["twill"], 15.0, (0.085, 0.06, 0.034), (0.02, 0.014, 0.008), grime=0.8, bump=0.6, rotate=0.4, seed=53.0)
        belt = kit.leather("Belt", (0.03, 0.017, 0.009), (0.13, 0.08, 0.045), 0.55, 0.3)
        steel = kit.rust_metal("Ducting", (0.42, 0.4, 0.37), 0.45, 16.0, 0.38, 0.003)
        rivet = kit.rust_metal("ShinRivet", (0.55, 0.52, 0.48), 0.4, 200.0, 0.35)
        outline = [(-0.25, -0.52), (-0.06, -0.52), (0.0, 0.06), (0.06, -0.52), (0.25, -0.52), (0.215, 0.2), (0.205, 0.40), (-0.205, 0.40), (-0.215, 0.2)]

        def folds(x, y):
            return 0.01 * math.sin(y * 15 + x * 7) + 0.006 * math.sin(x * 30 - y * 9)
        legs = kit.outline_slab("Trousers", outline, 0.026, 0.006)
        kit.crumple(legs, folds, 0.012, 0.08, 9.0)
        kit.assign(legs, canvas)
        kit.soften(legs, 4, 1)
        waist = kit.outline_slab("Waist", [(-0.212, 0.395), (0.212, 0.395), (0.212, 0.455), (-0.212, 0.455)], 0.036, 0.005)
        kit.assign(waist, belt)
        parts = [legs, waist]
        stud = [(0.0, 0.0), (0.008, 0.0), (0.007, 0.003), (0.005, 0.005), (0.0, 0.0055)]
        for side in (-1.0, 1.0):
            turn = math.radians(side * 4.0)
            cx, cy = side * 0.143, -0.27

            def curve(x, y):
                return 0.034 * max(0.0, 1 - (x / 0.085) ** 2) + 0.002 * math.sin(y * 45)
            plate = kit.grid_sheet("ShinPlate", 0.135, 0.34, 40, 80, curve, 0.004)
            plate.location = (cx, cy, 0.036)
            plate.rotation_euler = (0, 0, turn)
            kit.assign(plate, steel)
            parts.append(plate)
            for sy in (-0.1, 0.1):
                band = kit.grid_sheet("Strap", 0.2, 0.03, 48, 6, lambda x, y: 0.04 * max(0.0, 1 - (x / 0.1) ** 2) + 0.004, 0.004)
                band.location = (cx - math.sin(turn) * sy, cy + sy, 0.036)
                band.rotation_euler = (0, 0, turn)
                kit.assign(band, belt)
                parts.append(band)
            for sx in (-0.05, 0.05):
                for sy in (-0.15, 0.0, 0.15):
                    head = kit.lathe("Rivet", stud, 24)
                    head.location = (cx + sx * math.cos(turn) - sy * math.sin(turn), cy + sy * math.cos(turn) + sx * math.sin(turn), 0.036 + curve(sx, sy) + 0.002)
                    kit.assign(head, rivet)
                    parts.append(head)
        return _pivot("PlatedPivot", parts, -10), dict(azimuth=0, elevation=60)

    return {
        "miners_helmet": miners_helmet,
        "quilted_jacket": quilted_jacket,
        "work_gloves": work_gloves,
        "plated_trousers": plated_trousers,
    }
