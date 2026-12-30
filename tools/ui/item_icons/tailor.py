"""What Orie Kasuga sells: a sashiko coat and a porter's pack (see render.py).

builders(kit) takes the render module for its shapes and materials.
"""

from __future__ import annotations

import math
import os

import bpy


def builders(kit):
    def sashiko(name: str, tile: float):
        """The coat's own cloth (tools/tailor/cloth.py), darned in white."""
        m = kit.Mat(name)
        path = os.path.join(kit.ROOT, "assets", "tailor", "sashiko.png")
        tex = m.image(path, kit.mapped(m, tile), non_color=False)
        dirt = m.mask(m.noise(6.0, 6, 0.55), 0.5, 0.8)
        col = m.mix(m.math("MULTIPLY", dirt, 0.4), tex.outputs["Color"], (0.34, 0.3, 0.24), "MULTIPLY")
        crev = m.edges(0.02, False)
        col = m.mix(m.math("SUBTRACT", 1.0, crev), col, (0.03, 0.035, 0.06), "MULTIPLY")
        m.feed("Base Color", col)
        m.set(Roughness=0.92, Sheen_Weight=0.15, Sheen_Roughness=0.5)
        m.feed("Normal", m.bump(tex.outputs["Color"], 0.7, 0.002))
        return m.mat

    def pivot(name, parts, degrees):
        holder = bpy.data.objects.new(name, None)
        bpy.context.scene.collection.objects.link(holder)
        for part in parts:
            if part.parent is None:
                part.parent = holder
        holder.rotation_euler = (0, 0, math.radians(degrees))
        return parts

    def sashiko_coat(paths):
        cloth = sashiko("Sashiko", 3.6)
        plain = kit.cloth("CoatBand", paths["weave"], 16.0, (0.022, 0.028, 0.06), (0.006, 0.008, 0.02), grime=0.4, bump=0.6, seed=12.0)
        lining = kit.cloth("CoatLining", paths["weave"], 16.0, (0.3, 0.05, 0.03), (0.09, 0.015, 0.01), grime=0.4, bump=0.6, seed=15.0)
        # Square sleeves, held a little below the shoulder.
        outline = kit.mirror_outline([(0.0, -0.4), (0.25, -0.4), (0.225, 0.02), (0.245, 0.04), (0.45, -0.045), (0.5, 0.19), (0.24, 0.31), (0.09, 0.345), (0.0, 0.33)])

        def folds(x, y):
            return 0.011 * math.sin(x * 26 + y * 5) * max(0.0, 0.5 - y) + 0.008 * math.sin(y * 17 + abs(x) * 12)
        body = kit.outline_slab("Coat", outline, 0.028, 0.006)
        kit.crumple(body, folds, 0.01, 0.12, 4.0)
        kit.assign(body, cloth)
        kit.soften(body, 3, 1)
        parts = [body]

        def strip(name, corners, lift, material, thick=0.014):
            piece = kit.outline_slab(name, corners, thick, 0.005)
            for v in piece.data.vertices:
                v.co.z += lift + folds(v.co.x, v.co.y)
            kit.assign(piece, material)
            kit.soften(piece, 2, 1)
            parts.append(piece)
        # The V of the lining at the neck, then the band, left over right.
        strip("Lining", [(-0.075, 0.33), (0.0, 0.08), (0.075, 0.33)], 0.021, lining, 0.012)
        strip("BandRight", [(0.06, 0.345), (0.1, 0.345), (0.0, -0.005), (-0.03, 0.045)], 0.027, plain)
        strip("BandLeft", [(-0.1, 0.345), (-0.06, 0.345), (0.09, -0.06), (0.09, -0.4), (0.048, -0.4), (0.048, -0.07)], 0.033, plain)
        strip("CuffRight", [(0.425, -0.036), (0.455, -0.05), (0.508, 0.187), (0.478, 0.2)], 0.012, plain, 0.024)
        strip("CuffLeft", [(-0.455, -0.05), (-0.425, -0.036), (-0.478, 0.2), (-0.508, 0.187)], 0.012, plain, 0.024)
        # Tied shut with a cord.
        cord = kit.Mat("Cord").set(Base_Color=(0.55, 0.47, 0.32, 1), Roughness=0.85).mat
        for ends in ([(0.07, -0.13), (0.1, -0.17), (0.085, -0.25)], [(0.07, -0.13), (0.04, -0.18), (0.055, -0.23)],
                     [(0.07, -0.13), (0.12, -0.105), (0.125, -0.14), (0.07, -0.13)], [(0.07, -0.13), (0.02, -0.1), (0.015, -0.135), (0.07, -0.13)]):
            parts.append(kit.tube("Tie", [(x, y, 0.05 + folds(x, y)) for x, y in ends], 0.0055, cord))
        return pivot("CoatPivot", parts, -8), dict(azimuth=0, elevation=58)

    def porters_pack(paths):
        canvas = kit.cloth("PackCanvas", paths["weave"], 13.0, (0.16, 0.115, 0.055), (0.04, 0.028, 0.014), grime=0.7, bump=0.7, seed=22.0)
        patch = sashiko("PackPatch", 5.0)
        hide = kit.leather("PackStrap", (0.045, 0.022, 0.01), (0.16, 0.09, 0.045), 0.6, 0.35)
        brass = kit.brass("PackBuckle", 0.4, 120.0)
        blanket = kit.cloth("PackRoll", paths["knit"], 12.0, (0.2, 0.045, 0.03), (0.05, 0.012, 0.008), grime=0.5, bump=0.8, seed=27.0)
        parts = []

        def bag(name, size, at, material, wobble=0.012, seed=3.0):
            piece = kit.box(name, size, min(size) * 0.3, 6)
            sub = piece.modifiers.new("Fine", "SUBSURF")
            sub.levels = sub.render_levels = 3
            tex = bpy.data.textures.new(name, "CLOUDS")
            tex.noise_scale = 0.11 + seed * 0.004
            push = piece.modifiers.new("Lumps", "DISPLACE")
            push.texture = tex
            push.strength = wobble * 2
            piece.location = at
            kit.assign(piece, material)
            for poly in piece.data.polygons:
                poly.use_smooth = True
            parts.append(piece)
            return piece
        bag("Body", (0.38, 0.19, 0.46), (0, 0, 0), canvas)
        bag("Lid", (0.4, 0.225, 0.13), (0, -0.012, 0.205), canvas, 0.009, 6.0)
        bag("Front", (0.27, 0.08, 0.2), (0, -0.125, -0.09), canvas, 0.008, 9.0)
        bag("FrontLid", (0.285, 0.095, 0.07), (0, -0.128, 0.005), canvas, 0.005, 11.0)
        for side in (-1, 1):
            bag("Side", (0.08, 0.14, 0.24), (side * 0.215, 0, -0.08), canvas, 0.008, 7.0)
        roll = kit.lathe("Roll", [(0.0, -0.25), (0.05, -0.25), (0.066, -0.24), (0.068, 0.0), (0.066, 0.24), (0.05, 0.25), (0.0, 0.25)], 48)
        roll.rotation_euler = (0, math.radians(90), 0)
        roll.location = (0, -0.005, 0.315)
        kit.assign(roll, blanket)
        parts.append(roll)
        # A square of somebody's coat over the hole.
        mend = kit.box("Mend", (0.11, 0.008, 0.1), 0.002, 2)
        mend.location = (0.085, -0.172, -0.115)
        mend.rotation_euler = (0, math.radians(7), 0)
        kit.assign(mend, patch)
        parts.append(mend)
        for x in (-0.1, 0.1):
            strap = kit.box("LidStrap", (0.03, 0.007, 0.26), 0.002, 2)
            strap.location = (x, -0.134, 0.13)
            kit.assign(strap, hide)
            parts.append(strap)
            round_roll = kit.lathe("RollStrap", [(0.071, -0.014), (0.076, -0.014), (0.076, 0.014), (0.071, 0.014), (0.071, -0.014)], 48)
            round_roll.rotation_euler = (0, math.radians(90), 0)
            round_roll.location = (x, -0.005, 0.315)
            kit.assign(round_roll, hide)
            parts.append(round_roll)
            for z in (0.07,):
                w, h = 0.022, 0.018
                loop = [(x - w, -0.142, z - h), (x + w, -0.142, z - h), (x + w, -0.142, z + h), (x - w, -0.142, z + h), (x - w, -0.142, z - h)]
                for a, b in zip(loop, loop[1:]):
                    parts.append(kit.tube("Buckle", [a, tuple((p + q) / 2 for p, q in zip(a, b)), b], 0.0035, brass))
        for side in (-1, 1):
            strap = [(side * 0.09, 0.1, 0.2), (side * 0.13, 0.19, 0.17), (side * 0.17, 0.22, 0.0), (side * 0.18, 0.18, -0.15), (side * 0.17, 0.1, -0.2)]
            parts.append(kit.tube("ShoulderStrap", strap, 0.014, hide))
        return pivot("PackPivot", parts, 28), dict(azimuth=0, elevation=18)

    return {"sashiko_coat": sashiko_coat, "porters_pack": porters_pack}
