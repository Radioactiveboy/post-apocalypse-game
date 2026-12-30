"""What only the Dag-Mart sells: a Dag-Bento, a mystery rice ball and a can of
Overtime (see render.py).

builders(kit) takes the render module for its shapes and materials.
"""

from __future__ import annotations

import math
import os
import random

from mathutils import Vector
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..", "..")
FONT = os.path.join(ROOT, "assets", "fonts", "Orbitron-Variable.ttf")


def _font(size: int) -> ImageFont.FreeTypeFont:
    f = ImageFont.truetype(FONT, size)
    f.set_variation_by_axes([900])
    return f


def _words(draw, at, text, size, fill) -> None:
    draw.text(at, text, font=_font(size), fill=fill, anchor="mm")


def builders(kit) -> dict:
    rad = math.radians

    def printed(name, path, coord="UV", rough=0.35):
        m = kit.Mat(name)
        m.feed("Base Color", m.image(path, m.coord(coord), extension="EXTEND").outputs["Color"])
        m.set(Roughness=rough, Coat_Weight=0.4, Coat_Roughness=0.1)
        return m.mat

    def plain(name, color, rough=0.4, coat=0.0, bumps=0.0):
        m = kit.Mat(name).set(Base_Color=(*color, 1), Roughness=rough, Coat_Weight=coat, Coat_Roughness=0.08)
        if bumps:
            m.feed("Normal", m.bump(m.noise(120, 6), 0.6, bumps))
        return m.mat

    def scatter(rng, obj, count, spot):
        import bpy
        out = []
        for _ in range(count):
            o = bpy.data.objects.new(obj.name, obj.data)
            bpy.context.scene.collection.objects.link(o)
            o.location = spot()
            o.rotation_euler = [rng.uniform(0, 6.3) for _ in range(3)]
            out.append(o)
        return out

    def build_bento(paths):
        rng = random.Random(4)
        black = plain("Tray", (0.012, 0.009, 0.008), 0.25, 0.5)
        parts = [kit.box("Floor", (0.19, 0.13, 0.006), 0.002, 3)]
        for x in (-0.095, 0.012, 0.095):
            parts.append(kit.box("Wall", (0.005, 0.13, 0.03), 0.0015, 3, (x, 0, 0.012)))
        for y in (-0.065, 0.065):
            parts.append(kit.box("Wall", (0.195, 0.005, 0.03), 0.0015, 3, (0, y, 0.012)))
        for p in parts:
            kit.assign(p, black)
        rice = plain("Rice", (0.84, 0.81, 0.73), 0.4)
        bed = kit.box("Bed", (0.1, 0.12, 0.018), 0.006, 4, (-0.042, 0, 0.011))
        kit.assign(bed, rice)
        grain = kit.lathe("Grain", [(0.0, -0.0036), (0.0014, -0.0026), (0.0018, 0.0), (0.0014, 0.0026), (0.0, 0.0036)], 10)
        kit.assign(grain, rice)
        grain.location = (-0.04, 0, 0.018)
        parts += [bed, grain] + scatter(rng, grain, 900, lambda: (rng.uniform(-0.09, 0.008), rng.uniform(-0.06, 0.06), 0.02 + rng.uniform(0, 0.0025)))
        plum = kit.lathe("Plum", [(0.0, -0.009), (0.008, -0.006), (0.0105, 0.0), (0.008, 0.006), (0.0, 0.0085)], 40)
        plum.location = (-0.042, 0.018, 0.026)
        kit.assign(plum, plain("Plum", (0.5, 0.02, 0.015), 0.25, 0.4, 0.001))
        parts.append(plum)
        # Fried somethings, each a different shape and all of them brown.
        batter = kit.Mat("Batter")
        batter.feed("Base Color", batter.mix(batter.mask(batter.noise(90, 7, 0.65), 0.4, 0.65), (0.5, 0.2, 0.04), (0.13, 0.035, 0.008)))
        batter.set(Roughness=0.45, Coat_Weight=0.3)
        batter.feed("Normal", batter.bump(batter.noise(170, 8), 0.8, 0.0025))
        for i, (x, y) in enumerate([(0.035, 0.042), (0.072, 0.036), (0.05, 0.012), (0.08, 0.004), (0.032, -0.012)]):
            lump = kit.box("Lump", (0.034, 0.031, 0.028), 0.0125, 6, (x, y, 0.026 + 0.004 * (i % 2)))
            lump.rotation_euler = (rng.uniform(-0.4, 0.4), rng.uniform(-0.4, 0.4), rng.uniform(0, 3))
            kit.assign(lump, batter.mat)
            parts.append(lump)
        # The paper band with the name on.
        label = Image.new("RGB", (1024, 200), (240, 158, 40))
        d = ImageDraw.Draw(label)
        d.rectangle((0, 168, 1024, 200), fill=(175, 34, 24))
        _words(d, (512, 84), "DAG-BENTO", 118, (28, 24, 22))
        os.makedirs(kit.TEX, exist_ok=True)
        path = os.path.join(kit.TEX, "bento_band.png")
        label.save(path)
        band = kit.grid_sheet("Band", 0.2, 0.039, 20, 4, lambda x, y: 0.0, 0.0006)
        # (grid_sheet's UVs run 0 to 1 along its longer side.)
        m = kit.Mat("Band")
        scale = m.node("ShaderNodeMapping")
        scale.inputs["Scale"].default_value = (1.0, 0.2 / 0.039, 1.0)
        m.link(m.coord("UV"), scale.inputs["Vector"])
        m.feed("Base Color", m.image(path, scale.outputs["Vector"], extension="EXTEND").outputs["Color"])
        m.set(Roughness=0.5)
        kit.assign(band, m.mat)
        band.location = (0, -0.044, 0.044)
        parts.append(band)
        front = kit.box("BandFront", (0.2, 0.0008, 0.044), 0.0002, 1, (0, -0.0685, 0.022))
        kit.assign(front, plain("BandSide", (0.72, 0.29, 0.02), 0.5))
        parts.append(front)
        return parts, dict(azimuth=22, elevation=44)

    def build_mystery(paths):
        corners = [Vector((math.cos(a), math.sin(a))) for a in (rad(90), rad(210), rad(330))]
        outline = []
        for i, c in enumerate(corners):
            for k in range(9):
                a = rad(90 + i * 120 - 60 + k * 15)
                outline.append((c.x * 0.032 + math.cos(a) * 0.019, c.y * 0.032 + math.sin(a) * 0.019))
        body = kit.outline_slab("Body", outline, 0.032, 0.0012)
        kit.soften(body, 10, 1)
        body.rotation_euler.x = rad(90)
        body.location.y = 0.016
        m = kit.Mat("Film")
        m.feed("Base Color", m.mix(m.mask(m.noise(60, 6), 0.4, 0.75), (0.008, 0.018, 0.012), (0.03, 0.06, 0.035)))
        m.set(Roughness=0.3, Coat_Weight=1.0, Coat_Roughness=0.06)
        m.feed("Normal", m.bump(m.noise(45, 5, 0.6, distortion=1.5), 0.5, 0.0022))
        kit.assign(body, m.mat)
        label = Image.new("RGB", (512, 1024), (84, 60, 150))
        d = ImageDraw.Draw(label)
        d.rectangle((0, 0, 512, 90), fill=(240, 158, 40))
        _words(d, (256, 480), "?", 560, (246, 241, 228))
        _words(d, (256, 900), "RICE", 150, (240, 158, 40))
        os.makedirs(kit.TEX, exist_ok=True)
        path = os.path.join(kit.TEX, "mystery_band.png")
        label.save(path)
        band = kit.grid_sheet("Label", 0.034, 0.068, 6, 24, lambda x, y: 0.0, 0.0005)
        lm = kit.Mat("Label")
        scale = lm.node("ShaderNodeMapping")
        scale.inputs["Scale"].default_value = (2.0, 1.0, 1.0)
        lm.link(lm.coord("UV"), scale.inputs["Vector"])
        lm.feed("Base Color", lm.image(path, scale.outputs["Vector"], extension="EXTEND").outputs["Color"])
        lm.set(Roughness=0.35, Coat_Weight=0.6)
        kit.assign(band, lm.mat)
        band.rotation_euler.x = rad(90)
        band.location = (0, -0.0182, 0.004)
        return [body, band], dict(azimuth=20, elevation=14)

    def build_overtime(paths):
        w, h = 1536, 860
        label = Image.new("RGB", (w, h), (252, 200, 20))
        d = ImageDraw.Draw(label)
        d.rectangle((0, 560, w, 720), fill=(26, 22, 20))
        for k in range(3):
            cx = 256 + k * 512
            bolt = [(60, -230), (-130, 60), (-10, 60), (-70, 260), (130, -50), (15, -50)]
            d.polygon([(cx + x, 290 + y) for x, y in bolt], fill=(26, 22, 20))
            _words(d, (cx, 640), "OVERTIME", 80, (252, 200, 20))
        os.makedirs(kit.TEX, exist_ok=True)
        path = os.path.join(kit.TEX, "overtime_label.png")
        label.save(path)
        r, tall = 0.027, 0.142
        prof = [(0.0, 0.005), (0.017, 0.005), (0.019, 0.001), (0.022, 0.0), (0.025, 0.004), (r, 0.013)]
        prof += [(r, 0.013 + (tall - 0.03) * i / 20) for i in range(1, 21)]
        prof += [(0.0225, tall - 0.004), (0.0215, tall), (0.0203, tall - 0.0005), (0.02, tall - 0.004), (0.0, tall - 0.004)]
        can = kit.lathe("Can", prof, 128)
        kit.assign(can, kit.rust_metal("CanSteel", (0.8, 0.8, 0.8), 0.04, 90.0, 0.2))
        lab = kit.lathe("CanLabel", [(r * 1.004, 0.014 + (tall - 0.033) * i / 20) for i in range(21)], 128, v_scale=1.0 / (tall - 0.033))
        kit.assign(lab, printed("CanPrint", path, rough=0.3))
        ring = kit.lathe("Ring", [(0.005, tall - 0.0035), (0.0075, tall - 0.0035), (0.0075, tall - 0.0025), (0.005, tall - 0.0025)], 48)
        ring.location.x = 0.007
        kit.assign(ring, kit.rust_metal("RingSteel", (0.75, 0.75, 0.74), 0.03, 300.0, 0.25))
        # Turned so a bolt faces the camera.
        for o in (can, lab, ring):
            o.rotation_euler.z = rad(210)
        return [can, lab, ring], dict(azimuth=0, elevation=18)

    return {"dag_bento": build_bento, "mystery_rice": build_mystery, "overtime_can": build_overtime}
