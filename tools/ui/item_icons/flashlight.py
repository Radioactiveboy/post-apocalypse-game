"""The flashlight and its batteries: models for the icons (see render.py) and
for the game (tools/flashlight/export_model.py).

builders(kit) takes the render module for its shapes and materials. The
flashlight stands on its end up +Z with its lamp turned to face -Y and a belt
clip behind (+Y), so in the game it hangs on a chest strap looking forwards.
"""

from __future__ import annotations

import math
import os

import bpy
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
FONT = os.path.join(HERE, "..", "..", "..", "assets", "fonts", "Orbitron-Variable.ttf")
TEX = "/tmp/item-tex"
## Where the middle of the lens is, in metres (LENS in flashlight_model.gd).
HEAD_Z = 0.118
LENS_Y = -0.034
LENS_R = 0.0225


def _font(size: int, weight: int):
    f = ImageFont.truetype(FONT, size)
    try:
        f.set_variation_by_axes([weight])
    except Exception:
        pass
    return f


def cell_label() -> str:
    """The wrapper round a cell: a black foot, an amber band, the maker's name
    running up the side twice so one always faces out."""
    os.makedirs(TEX, exist_ok=True)
    w, h = 1024, 640  # Round the cell, and up it.
    img = Image.new("RGB", (w, h), (24, 22, 20))
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, w, 210), fill=(206, 122, 22))
    d.rectangle((0, 210, w, 222), fill=(228, 214, 180))
    d.rectangle((0, h - 40, w, h - 30), fill=(206, 122, 22))
    for k in range(2):
        cx = w * (0.25 + 0.5 * k)
        d.text((cx, 62), "+", font=_font(96, 900), fill=(24, 22, 20), anchor="mm")
        # A lightning bolt.
        bolt = [(18, -62), (-34, 12), (-4, 12), (-18, 62), (36, -14), (6, -14)]
        d.polygon([(cx + x, 145 + y * 0.85) for x, y in bolt], fill=(24, 22, 20))
        d.text((cx, 330), "VOLTEX", font=_font(76, 900), fill=(228, 214, 180), anchor="mm")
        d.text((cx, 405), "HEAVY CELL", font=_font(38, 700), fill=(206, 122, 22), anchor="mm")
        d.text((cx, 470), "SECTOR 14", font=_font(28, 600), fill=(150, 142, 124), anchor="mm")
        d.text((cx, 545), "-", font=_font(80, 900), fill=(228, 214, 180), anchor="mm")
    path = os.path.join(TEX, "cell_label.png")
    img.save(path)
    return path


def builders(kit) -> dict:
    rad = math.radians

    def rubber(name):
        m = kit.Mat(name)
        m.feed("Base Color", m.mix(m.mask(m.noise(220, 6), 0.4, 0.75), (0.018, 0.018, 0.02), (0.07, 0.064, 0.056)))
        m.set(Roughness=0.8)
        return m.mat

    def turned(name, profile, segments=96, radial=None):
        """A lathe spun round the lamp's axis: z in the profile is how far
        forward (-Y) of the body it is."""
        obj = kit.lathe(name, profile, segments, radial=radial)
        obj.rotation_euler = (rad(90), 0, 0)
        obj.location = (0, 0, HEAD_Z)
        return obj

    def build_flashlight(paths, lit=True):
        paint = kit.painted_metal("TorchPaint", (0.13, 0.15, 0.075), 0.55, 0.36, 60.0)
        steel = kit.rust_metal("TorchSteel", (0.6, 0.59, 0.56), 0.1, 220.0, 0.3, 0.0015)
        black = rubber("TorchRubber")
        r = 0.0175
        # Barrel, with a knurled grip.
        grip = lambda th, z: 1.0 + (0.035 * abs(math.sin(th * 14)) ** 2 if 0.024 < z < 0.074 else 0.0)
        barrel = kit.lathe("Barrel", [(0.0, 0.006), (r, 0.006), (r, 0.022), (r * 0.96, 0.024)] + [(r * 0.98, 0.026 + 0.046 * i / 12) for i in range(13)] + [(r * 0.96, 0.074), (r, 0.076), (r, 0.1), (r * 0.92, 0.104), (0.0, 0.104)], 140, radial=grip)
        kit.assign(barrel, paint)
        cap = kit.lathe("Cap", [(0.0, -0.008), (r * 0.9, -0.008), (r * 1.1, -0.005), (r * 1.12, 0.006), (r * 1.04, 0.009), (0.0, 0.009)], 120, radial=lambda th, z: 1.0 + 0.04 * max(0.0, math.cos(th * 20)))
        kit.assign(cap, steel)
        ring = kit.lathe("Ring", [(0.0, 0.098), (r * 1.08, 0.098), (r * 1.1, 0.1), (r * 1.1, 0.104), (r * 1.04, 0.106), (0.0, 0.106)], 96)
        kit.assign(ring, steel)
        # The lamp: a drum turned forwards, flaring to a steel bezel.
        head = turned("Head", [(0.0, -0.02), (0.014, -0.0195), (0.0185, -0.015), (0.0195, -0.006), (0.0195, 0.012), (0.0235, 0.021), (0.0255, 0.026), (0.0255, 0.03), (0.0, 0.03)])
        kit.assign(head, paint)
        bezel = turned("Bezel", [(0.0232, 0.028), (0.0278, 0.028), (0.0284, 0.03), (0.0284, 0.036), (0.0272, 0.0385), (0.0236, 0.0385), (0.0232, 0.036), (0.0232, 0.028)], 120, radial=lambda th, z: 1.0 + (0.022 * max(0.0, math.cos(th * 18)) if z < 0.0362 else 0.0))
        kit.assign(bezel, steel)
        # The reflector, a bright dish, and the bulb in it.
        dish = turned("Dish", [(0.004, 0.0305)] + [(0.004 + 0.019 * i / 10, 0.0305 + 0.0045 * (i / 10) ** 2) for i in range(1, 11)])
        dm = kit.Mat("Dish").set(Base_Color=(0.85, 0.82, 0.74, 1), Metallic=1.0, Roughness=0.18)
        bulb = turned("Bulb", [(0.0045, 0.0305), (0.0045, 0.0325), (0.003, 0.0345), (0.0, 0.035)], 32)
        bm = kit.Mat("Bulb").set(Base_Color=(1.0, 0.85, 0.6, 1), Roughness=0.2)
        parts = [barrel, cap, ring, head, bezel, dish, bulb]
        if lit:
            dm.set(Emission_Color=(1.0, 0.5, 0.12, 1), Emission_Strength=1.5)
            bm.set(Emission_Color=(1.0, 0.86, 0.62, 1), Emission_Strength=22.0)
            glow = bpy.data.lights.new("LampGlow", "POINT")
            glow.energy = 0.25
            glow.color = (1.0, 0.75, 0.42)
            glow.shadow_soft_size = 0.012
            go = bpy.data.objects.new("LampGlow", glow)
            bpy.context.scene.collection.objects.link(go)
        kit.assign(dish, dm.mat)
        kit.assign(bulb, bm.mat)
        # A slide switch in a rubber boot, and a band of red insulating tape.
        boot = kit.box("Boot", (0.0125, 0.006, 0.024), 0.0018, 3, (0, -r, 0.087))
        kit.assign(boot, black)
        thumb = kit.box("Thumb", (0.007, 0.005, 0.009), 0.0012, 3, (0, -r - 0.0035, 0.091))
        kit.assign(thumb, kit.Mat("Thumb").set(Base_Color=(0.42, 0.03, 0.015, 1), Roughness=0.5).mat)
        tape = kit.lathe("Tape", [(r * 1.0, 0.011), (r * 1.045, 0.011), (r * 1.045, 0.0205), (r * 1.0, 0.0205)], 96)
        tm = kit.Mat("Tape")
        tm.feed("Base Color", tm.mix(tm.mask(tm.noise(160, 6), 0.45, 0.75), (0.4, 0.05, 0.02), (0.16, 0.03, 0.015)))
        tm.set(Roughness=0.55)
        kit.assign(tape, tm.mat)
        # The belt clip down the back.
        clip = kit.box("Clip", (0.012, 0.0016, 0.07), 0.0006, 2, (0, r + 0.0075, 0.062))
        root = kit.box("ClipRoot", (0.012, 0.009, 0.006), 0.0008, 2, (0, r + 0.004, 0.096))
        for o in (clip, root):
            kit.assign(o, steel)
        parts += [boot, thumb, tape, clip, root]
        if lit:  # The icon: leaning, the lamp turned towards us.
            pivot = bpy.data.objects.new("TorchPivot", None)
            bpy.context.scene.collection.objects.link(pivot)
            for o in parts:
                o.parent = pivot
            go.parent = pivot
            go.location = (0, LENS_Y - 0.012, HEAD_Z)
            pivot.rotation_euler = (rad(8), rad(36), rad(-40))
        return parts, dict(azimuth=0, elevation=14)

    def build_batteries(paths, lit=True):
        """Two fat cells taped side by side."""
        label = cell_label()
        r, h = 0.0165, 0.058
        lm = kit.Mat("CellLabel")
        img = lm.image(label, lm.coord("UV"), extension="EXTEND")
        scuff = lm.mask(lm.math("ADD", lm.noise(95, 10, 0.7), lm.math("MULTIPLY", lm.edges(0.0015, True), 0.4)), 0.66, 0.72)
        lm.feed("Base Color", lm.mix(scuff, img.outputs["Color"], (0.36, 0.33, 0.28)))
        lm.feed("Metallic", lm.mixf(scuff, 0.0, 0.7))
        lm.set(Roughness=0.42, Coat_Weight=0.3, Coat_Roughness=0.25)
        steel = kit.rust_metal("CellSteel", (0.7, 0.68, 0.63), 0.14, 240.0, 0.26, 0.0012)
        seal = rubber("CellSeal")
        nub = kit.brass("CellNub", 0.2, 260.0)
        parts = []
        for k, x in enumerate((-r * 1.02, r * 1.02)):
            made = []
            skin = kit.lathe("Skin", [(r, 0.003 + (h - 0.006) * i / 10) for i in range(11)], 128, v_scale=1.0 / (h - 0.006))
            kit.assign(skin, lm.mat)
            # Turn a name to the front (-Y).
            skin.rotation_euler.z = rad(180 + (14 if k else -10))
            foot = kit.lathe("Foot", [(0.0, 0.0), (r * 0.9, 0.0), (r * 1.01, 0.0015), (r * 1.01, 0.0032), (0.0, 0.0032)], 96)
            top = kit.lathe("Top", [(0.0, h - 0.0032), (r * 1.01, h - 0.0032), (r * 1.01, h - 0.0012), (r * 0.93, h), (r * 0.86, h - 0.001), (0.0, h - 0.001)], 96)
            ring = kit.lathe("Seal", [(0.0, h - 0.0008), (r * 0.62, h - 0.0008), (r * 0.6, h + 0.0004), (0.0, h + 0.0004)], 64)
            tip = kit.lathe("Tip", [(0.0, h), (r * 0.34, h), (r * 0.33, h + 0.0032), (r * 0.25, h + 0.004), (0.0, h + 0.004)], 48)
            for o, mat in ((foot, steel), (top, steel), (ring, seal), (tip, nub)):
                kit.assign(o, mat)
            made += [skin, foot, top, ring, tip]
            for o in made:
                o.location.x += x
            parts += made
        # Grey cloth tape round the pair, low down.
        bpy.context.view_layer.update()
        n, pts = 20, []
        for side in (1, -1):
            for i in range(n + 1):
                a = rad(-90 + 180 * i / n) if side == 1 else rad(90 + 180 * i / n)
                pts.append((side * r * 1.02 + math.cos(a) * r * 1.03, math.sin(a) * r * 1.03))
        zs = (0.0065, 0.0145)
        mesh = bpy.data.meshes.new("Band")
        count = len(pts)
        mesh.from_pydata([(x, y, z) for z in zs for x, y in pts], [], [(i, (i + 1) % count, count + (i + 1) % count, count + i) for i in range(count)])
        band = bpy.data.objects.new("Band", mesh)
        bpy.context.scene.collection.objects.link(band)
        thick = band.modifiers.new("Thick", "SOLIDIFY")
        thick.thickness = 0.0007
        thick.offset = 1.0
        for p in mesh.polygons:
            p.use_smooth = True
        bm = kit.Mat("Band")
        bm.feed("Base Color", bm.mix(bm.mask(bm.noise(140, 8), 0.35, 0.75), (0.3, 0.3, 0.29), (0.13, 0.12, 0.1)))
        bm.set(Roughness=0.7)
        bm.feed("Normal", bm.bump(bm.noise(700, 3), 0.25, 0.0003))
        kit.assign(band, bm.mat)
        parts.append(band)
        if lit:
            pivot = bpy.data.objects.new("CellPivot", None)
            bpy.context.scene.collection.objects.link(pivot)
            for o in parts:
                o.parent = pivot
            pivot.rotation_euler = (0, rad(9), rad(-20))
        return parts, dict(azimuth=0, elevation=24)

    return {"flashlight": build_flashlight, "batteries": build_batteries}
