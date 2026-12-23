"""What Nigori Mizu sells: cloudy and siphoned water in old bottles, barley
tea and a big plastic jug (see render.py).

builders(kit) takes the render module for its shapes and materials.
"""

from __future__ import annotations

import math
import os
import random

import bpy
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
FONT = os.path.join(HERE, "..", "..", "..", "assets", "fonts", "YujiBoku-Boozer.ttf")
TEX = "/tmp/item-tex"


def label_art(name: str, text: str, paper, ink, seal, seed: int) -> str:
    """A paper label that wraps right round, brushed top to bottom, so that
    some of it faces you whichever way the bottle turns."""
    os.makedirs(TEX, exist_ok=True)
    rng = random.Random(seed)
    w, h = 2048, 512
    img = Image.new("RGB", (w, h), paper)
    d = ImageDraw.Draw(img, "RGBA")
    # Water stains, and rings where it stood in a crate.
    for _ in range(46):
        x, y, r = rng.randint(0, w), rng.randint(0, h), rng.randint(20, 120)
        d.ellipse((x - r, y - r, x + r, y + r), fill=(110, 84, 40, rng.randint(6, 22)))
    d.rectangle((0, 16, w, 28), fill=ink)
    d.rectangle((0, h - 28, w, h - 16), fill=ink)
    size = 440 // len(text)
    face = ImageFont.truetype(FONT, min(size, 210))
    step = min(size, 210)
    for k in range(4):
        cx = w * (k + 0.5) / 4
        top = h / 2 - step * (len(text) - 1) / 2
        for i, letter in enumerate(text):
            d.text((cx, top + i * step), letter, font=face, fill=ink, anchor="mm", stroke_width=3, stroke_fill=ink)
        d.ellipse((cx + 118, h - 150, cx + 194, h - 74), fill=seal)
    path = os.path.join(TEX, name + ".png")
    img.save(path)
    return path


def builders(kit) -> dict:
    rad = math.radians

    def bottle_profile(r, h, shoulder, neck):
        prof = [(0.0, 0.003), (r * 0.72, 0.0), (r * 0.93, 0.002), (r, 0.009)]
        prof += [(r, 0.009 + (shoulder - 0.009) * i / 18) for i in range(1, 19)]
        rise = (h - shoulder) * 0.5
        prof += [(r - (r - neck) * (0.5 - 0.5 * math.cos(math.pi * i / 16)), shoulder + rise * i / 16) for i in range(1, 17)]
        prof += [(neck, h - 0.014), (neck * 1.18, h - 0.012), (neck * 1.18, h - 0.005), (neck, h - 0.002)]
        return prof

    def cork(name, neck, h):
        return ([(0.0, h + 0.012), (neck * 0.86, h + 0.011), (neck * 0.95, h + 0.006), (neck * 0.84, h - 0.014)], kit.leather(name, (0.36, 0.22, 0.12), (0.58, 0.42, 0.26), 0.85, 0.6))

    def build_cloudy(paths):
        art = label_art("water_cloudy", "再生", (188, 172, 132), (34, 28, 20), (150, 30, 20), 3)
        prof = bottle_profile(0.036, 0.19, 0.11, 0.0135)
        parts = kit.glass_bottle("Cloudy", prof, 0.142, (0.8, 0.86, 0.66), (0.42, 0.36, 0.13), art, (0.034, 0.092), cork("CloudyCork", 0.0135, 0.19), 9)
        # What turns over in it.
        rng = random.Random(8)
        muck = kit.leather("Muck", (0.1, 0.075, 0.03), (0.2, 0.15, 0.06), 0.9, 0.5)
        for _ in range(20):
            a, r = rng.uniform(0, math.tau), rng.uniform(0.014, 0.03)
            z = rng.choice((rng.uniform(0.008, 0.028), rng.uniform(0.096, 0.112)))
            fleck = kit.box("Fleck", (0.0028, 0.002, 0.0016), 0.0004, 1, (r * math.cos(a), r * math.sin(a), z))
            kit.assign(fleck, muck)
            fleck.parent = parts[0].parent
            parts.append(fleck)
        return parts, dict(azimuth=0, elevation=12)

    def build_siphoned(paths):
        art = label_art("water_siphoned", "水", (196, 206, 200), (20, 62, 92), (24, 96, 120), 5)
        prof = bottle_profile(0.032, 0.205, 0.118, 0.0125)
        parts = kit.glass_bottle("Siphoned", prof, 0.156, (0.72, 0.93, 0.92), (0.56, 0.84, 0.8), art, (0.036, 0.094), cork("SiphonedCork", 0.0125, 0.205), -8)
        # A turn of the hose it came through, round its neck.
        rubber = kit.leather("Hose", (0.09, 0.028, 0.016), (0.2, 0.07, 0.04), 0.5, 0.4)
        loop = [(0.0185 * math.cos(a * 0.5), 0.0185 * math.sin(a * 0.5), 0.166 + a * 0.0006) for a in range(0, 27)]
        loop += [(0.03, 0.03, 0.17), (0.044, 0.012, 0.15), (0.047, -0.004, 0.12)]
        hose = kit.tube("Hose", loop, 0.0036, rubber)
        hose.parent = parts[0].parent
        parts.append(hose)
        return parts, dict(azimuth=0, elevation=12)

    def build_tea(paths):
        art = label_art("water_tea", "麦茶", (214, 184, 118), (92, 32, 12), (150, 30, 20), 9)
        prof = bottle_profile(0.04, 0.165, 0.098, 0.015)
        cap = ([(0.0, 0.169), (0.0172, 0.168), (0.0186, 0.165), (0.0186, 0.15)], kit.painted_metal("TeaCap", (0.5, 0.28, 0.05), 0.25, 0.3, 160.0))
        return kit.glass_bottle("Tea", prof, 0.124, (0.95, 0.9, 0.8), (0.62, 0.22, 0.03), art, (0.03, 0.082), cap, 8), dict(azimuth=0, elevation=13)

    def build_jug(paths):
        r, h = 0.062, 0.2
        prof = [(0.0, 0.004), (0.05, 0.0), (0.059, 0.004), (r, 0.014)]
        # Ribs, so that it holds its shape.
        for i in range(1, 61):
            z = 0.014 + 0.116 * i / 60
            prof.append((r - 0.0022 * (0.5 + 0.5 * math.cos((z - 0.014) / 0.116 * math.tau * 4)) * min(1.0, i / 6, (61 - i) / 6), z))
        prof += [(r - (r - 0.018) * (0.5 - 0.5 * math.cos(math.pi * i / 16)), 0.13 + 0.044 * i / 16) for i in range(1, 17)]
        prof += [(0.018, h - 0.012), (0.0205, h - 0.01), (0.0205, h - 0.002), (0.018, h)]
        plastic = kit.Mat("JugPlastic")
        plastic.set(Base_Color=(0.16, 0.42, 0.68, 1), Roughness=0.22, IOR=1.45)
        plastic.bsdf.inputs["Transmission Weight"].default_value = 0.62
        body = kit.lathe("Jug", prof, 128)
        wall = body.modifiers.new("Wall", "SOLIDIFY")
        wall.thickness = 0.0024
        kit.assign(body, plastic.mat)
        inside = [(0.0, 0.007)] + [(p - 0.005, max(z, 0.007)) for p, z in prof if p > 0.02 and 0.004 < z < 0.14]
        inside += [(inside[-1][0], 0.14), (0.0, 0.14)]
        water = kit.lathe("JugWater", inside, 96)
        wet = kit.Mat("JugWater").set(Base_Color=(0.5, 0.74, 0.76, 1), IOR=1.34, Roughness=0.02)
        wet.bsdf.inputs["Transmission Weight"].default_value = 1.0
        kit.assign(water, wet.mat)
        cap = kit.lathe("JugCap", [(0.0, h + 0.012), (0.022, h + 0.011), (0.0236, h + 0.008), (0.0236, h - 0.004)], 96, radial=lambda th, z: 1.0 + 0.02 * max(0.0, math.cos(th * 24)))
        kit.assign(cap, kit.painted_metal("JugCap", (0.5, 0.07, 0.03), 0.15, 0.35, 120.0))
        rope = kit.leather("Rope", (0.32, 0.24, 0.13), (0.56, 0.46, 0.28), 0.9, 0.7)
        tie = [(0.0215 * math.cos(a * 0.4), 0.0215 * math.sin(a * 0.4), 0.181 + a * 0.0002) for a in range(0, 33)]
        handle = [(0.021, 0.0, 0.182), (0.05, -0.006, 0.206), (0.05, -0.008, 0.24), (0.0, -0.01, 0.262), (-0.05, -0.008, 0.24), (-0.05, -0.006, 0.206), (-0.021, 0.0, 0.182)]
        parts = [body, water, cap, kit.tube("Tie", tie, 0.003, rope), kit.tube("Handle", handle, 0.0038, rope)]
        pivot = bpy.data.objects.new("JugPivot", None)
        bpy.context.scene.collection.objects.link(pivot)
        for o in parts:
            o.parent = pivot
        pivot.rotation_euler = (0, rad(-5), rad(14))
        return parts, dict(azimuth=0, elevation=14)

    return {
        "recycled_water": build_cloudy,
        "siphoned_water": build_siphoned,
        "barley_tea": build_tea,
        "water_jug": build_jug,
    }
