"""What Fuku-Man sells: a steamed bun, a rice ball, a grilled skewer and a cup
of barley tea (see render.py).

builders(kit) takes the render module for its shapes and materials.
"""

from __future__ import annotations

import math
import random

from mathutils import Vector


def builders(kit) -> dict:
    rad = math.radians

    def soft(name, color, dark, scale=60.0, roughness=0.6, scatter=0.35):
        """Dough, rice, meat: a mottled colour that lets a little light in."""
        m = kit.Mat(name)
        m.feed("Base Color", m.mix(m.mask(m.noise(scale, 6), 0.4, 0.8), color, dark))
        m.set(Roughness=roughness)
        m.bsdf.inputs["Subsurface Weight"].default_value = scatter
        m.bsdf.inputs["Subsurface Radius"].default_value = (0.006, 0.004, 0.003)
        m.feed("Normal", m.bump(m.noise(scale * 4, 4), 0.12, 0.0004))
        return m.mat

    def build_bun(paths):
        # A fat white bun, pleated up to a twist, on its square of paper.
        profile = [(0.0, 0.0), (0.034, 0.0), (0.041, 0.003)]
        for i in range(1, 40):
            a = -0.38 + (math.pi / 2 + 0.34) * i / 39
            profile.append((0.046 * math.cos(a) ** 0.82, 0.02 + 0.036 * math.sin(a)))
        profile += [(0.0035, 0.058), (0.0, 0.0585)]

        def pleats(theta, z):
            up = max(0.0, (z - 0.02) / 0.037)
            return 1.0 + 0.085 * up * math.cos(theta * 15 + up * 2.6)

        bun = kit.lathe("Bun", profile, 240, radial=pleats)
        kit.assign(bun, soft("Dough", (0.84, 0.78, 0.66), (0.74, 0.64, 0.48), 34.0, 0.5))
        paper = kit.grid_sheet("Paper", 0.105, 0.105, 40, 40, lambda x, y: 0.0022 * math.sin(x * 90) * math.cos(y * 70) + 1.6 * (x * x + y * y) * 0.9, 0.0004)
        paper.location.z = -0.003
        paper.rotation_euler.z = rad(38)
        kit.assign(paper, soft("BunPaper", (0.62, 0.45, 0.24), (0.42, 0.27, 0.12), 50.0, 0.85, 0.1))
        # The red stamp that says it's a lucky one.
        stamp = kit.lathe("Stamp", [(0.0, 0.0), (0.0075, 0.0), (0.0075, 0.0012), (0.0, 0.0012)], 48)
        stamp.location = (0.0085, -0.0335, 0.0405)
        stamp.rotation_euler = (rad(50), 0, rad(14))
        kit.assign(stamp, kit.Mat("StampRed").set(Base_Color=(0.62, 0.03, 0.02, 1), Roughness=0.7).mat)
        return [bun, paper, stamp], dict(azimuth=16, elevation=26)

    def build_rice_ball(paths):
        # A rounded triangle packed with grains, a strip of nori round the foot.
        rng = random.Random(8)
        size, depth = 0.043, 0.017
        corners = [Vector((math.cos(a), math.sin(a))) * size * 0.56 for a in (rad(90), rad(210), rad(330))]

        def inside(x, y):
            """Distance outside the rounded triangle (negative inside)."""
            p = Vector((x, y))
            best, sign = 1.0, True
            for i in range(3):
                a, b = corners[i], corners[(i + 1) % 3]
                ab, ap = b - a, p - a
                t = max(0.0, min(1.0, ap.dot(ab) / ab.dot(ab)))
                best = min(best, (ap - ab * t).length)
                sign = sign and (ab.x * ap.y - ab.y * ap.x) >= 0
            return (-best if sign else best) - size * 0.38

        rice = soft("Rice", (0.86, 0.83, 0.74), (0.72, 0.67, 0.55), 80.0, 0.35)
        parts = []
        core = kit.outline_slab("Core", [(c.x * 1.35, c.y * 1.35) for c in corners], depth * 1.5, 0.002)
        core.rotation_euler = (rad(90), 0, 0)
        core.location.y = depth * 0.75
        kit.assign(core, rice)
        parts.append(core)
        grain = kit.lathe("Grain", [(0.0, -0.0036), (0.0011, -0.003), (0.0017, -0.001), (0.0017, 0.001), (0.0011, 0.003), (0.0, 0.0036)], 10)
        kit.assign(grain, rice)
        import bpy
        made = 0
        while made < 2300:
            x, y = rng.uniform(-0.05, 0.05), rng.uniform(-0.045, 0.05)
            d = inside(x, y)
            if d > 0:
                continue
            # The faces, rounding over to the edge.
            bulge = depth * math.sqrt(max(0.0, 1.0 - max(0.0, 1.0 + d / 0.011) ** 2))
            z = bulge * rng.choice((-1, 1)) if d < -0.0015 else rng.uniform(-depth, depth) * 0.6
            o = bpy.data.objects.new("Grain", grain.data)
            bpy.context.scene.collection.objects.link(o)
            o.location = (x, z, y)
            o.rotation_euler = (rng.uniform(0, 6.3), rng.uniform(0, 6.3), rng.uniform(0, 6.3))
            parts.append(o)
            made += 1
        grain.location = (0.0, 0.0, 0.0)
        parts.append(grain)
        nori = kit.box("Nori", (0.031, depth * 2 + 0.0055, 0.036), 0.002, 3, (0.0, 0.0, -0.0215))
        m = kit.Mat("Nori")
        m.feed("Base Color", m.mix(m.mask(m.noise(160, 8), 0.4, 0.7), (0.008, 0.02, 0.01), (0.03, 0.06, 0.025)))
        m.set(Roughness=0.42)
        m.feed("Normal", m.bump(m.noise(260, 6), 0.5, 0.0006))
        kit.assign(nori, m.mat)
        parts.append(nori)
        return parts, dict(azimuth=24, elevation=16)

    def build_skewer(paths):
        # Two sticks of something, charred at the corners and glazed.
        rng = random.Random(3)
        wood = kit.Mat("Skewer").set(Base_Color=(0.55, 0.36, 0.17, 1), Roughness=0.7).mat
        m = kit.Mat("Glaze")
        char = m.mask(m.noise(75, 7, 0.65), 0.44, 0.62)
        m.feed("Base Color", m.mix(char, (0.42, 0.13, 0.03), (0.035, 0.014, 0.008)))
        m.feed("Roughness", m.mixf(char, 0.16, 0.6))
        m.set(Coat_Weight=0.7, Coat_Roughness=0.08)
        m.feed("Normal", m.bump(m.noise(110, 6), 0.5, 0.0012))
        leek = soft("Leek", (0.42, 0.55, 0.16), (0.7, 0.72, 0.42), 40.0, 0.4)
        parts = []
        for k, (dx, lean) in enumerate(((-0.014, 58), (0.014, 50))):
            pivot = Vector((dx, k * -0.016, 0.0))
            along = Vector((math.cos(rad(lean)), 0.0, math.sin(rad(lean))))
            parts.append(kit.tube("Stick", [tuple(pivot + along * s) for s in (-0.085, 0.0, 0.074)], 0.0016, wood))
            for i in range(5):
                at = pivot + along * (-0.034 + i * 0.0225)
                green = i % 2 == 1
                size = (0.012, 0.021, 0.021) if green else (0.02 + rng.uniform(0, 0.002), 0.025, 0.026 + rng.uniform(-0.002, 0.003))
                chunk = kit.box("Chunk", size, 0.006 if not green else 0.0055, 5, tuple(at))
                chunk.rotation_euler = (rng.uniform(-0.4, 0.4), -rad(lean), 0.0)
                kit.assign(chunk, leek if green else m.mat)
                parts.append(chunk)
        return parts, dict(azimuth=14, elevation=20)

    def build_tea(paths):
        # A ribbed handleless cup, chipped, full of brown tea.
        r, h = 0.034, 0.078
        profile = [(0.0, 0.0), (0.022, 0.0), (0.023, 0.004), (0.0265, 0.006)]
        for i in range(1, 30):
            t = i / 29
            profile.append((0.0265 + (r - 0.0265) * math.sin(t * math.pi / 2), 0.006 + (h - 0.006) * t))
        profile += [(r - 0.001, h + 0.0012), (r - 0.003, h)]
        for i in range(1, 12):
            t = i / 11
            profile.append((r - 0.003 - 0.006 * t, h - (h - 0.012) * t))
        profile.append((0.0, 0.011))
        cup = kit.lathe("Cup", profile, 144, radial=lambda theta, z: 1.0 + (0.012 * math.cos(theta * 20) if 0.012 < z < h * 0.72 else 0.0))
        m = kit.Mat("CupGlaze")
        sep = m.node("ShaderNodeSeparateXYZ")
        m.link(m.coord("Object"), sep.inputs[0])
        drip = m.math("ADD", sep.outputs["Z"], m.math("MULTIPLY", m.noise(55, 4), 0.022))
        glaze = m.mask(drip, 0.052, 0.056)
        speck = m.mask(m.noise(330, 3), 0.66, 0.7)
        body = m.mix(speck, (0.36, 0.24, 0.14), (0.05, 0.03, 0.02))
        m.feed("Base Color", m.mix(glaze, body, (0.09, 0.22, 0.2)))
        m.feed("Roughness", m.mixf(glaze, 0.65, 0.12))
        m.set(Coat_Weight=0.4, Coat_Roughness=0.1)
        kit.assign(cup, m.mat)
        tea = kit.lathe("Tea", [(0.0, h - 0.009), (r - 0.0035, h - 0.009)], 96)
        kit.assign(tea, kit.Mat("Tea").set(Base_Color=(0.24, 0.075, 0.012, 1), Roughness=0.03, Coat_Weight=1.0).mat)
        return [cup, tea], dict(azimuth=20, elevation=34)

    return {"steamed_bun": build_bun, "rice_ball": build_rice_ball, "grilled_skewer": build_skewer, "barley_tea": build_tea}
