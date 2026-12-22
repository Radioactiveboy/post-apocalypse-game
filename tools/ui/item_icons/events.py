"""Icons for what changes hands in the atrium's random events (scripts/events):
the takings snatched from a shop, and a courier's parcel.

builders(kit) takes the render module for its shapes and materials.
"""

from __future__ import annotations

import math
import random

import bpy


def builders(kit) -> dict:
    rad = math.radians

    def sacking(name, light, dark):
        m = kit.Mat(name)
        m.feed("Base Color", m.mix(m.mask(m.noise(90, 6), 0.35, 0.7), dark, light))
        m.set(Roughness=0.9)
        return m.mat

    def till_takings(paths):
        """A canvas money bag, tied at the neck, with chits spilt round it."""
        canvas = sacking("Canvas", (0.42, 0.34, 0.22), (0.16, 0.12, 0.075))
        profile = [(0.0, 0.0), (0.05, 0.001), (0.068, 0.012), (0.075, 0.035), (0.07, 0.062), (0.05, 0.086),
                   (0.026, 0.1), (0.019, 0.108), (0.024, 0.118), (0.038, 0.134), (0.034, 0.137), (0.016, 0.118), (0.0, 0.112)]
        # Pleats gathered in towards the string.
        bag = kit.lathe("Bag", profile, 128, radial=lambda a, z: 1.0 + (0.02 + 0.1 * max(0.0, (z - 0.05) / 0.09)) * math.sin(a * 11.0) * 0.6 + 0.02 * math.sin(a * 3.0 + 1.0))
        kit.soften(bag, 2, 1)
        kit.assign(bag, canvas)
        cord = kit.Mat("Cord").set(Base_Color=(0.35, 0.05, 0.035, 1), Roughness=0.8).mat
        parts = [bag]
        for k in range(2):
            loop = [(0.0215 * math.cos(a), 0.0215 * math.sin(a), 0.1065 + k * 0.0045) for a in [i * math.tau / 32 for i in range(33)]]
            parts.append(kit.tube("Cord%d" % k, loop, 0.0026, cord))
        parts.append(kit.tube("Tail", [(0.0, -0.022, 0.108), (0.01, -0.034, 0.098), (0.014, -0.05, 0.078), (0.02, -0.067, 0.06)], 0.0022, cord))
        chit = kit.brass("Chits", 0.3, 300.0)
        rng = random.Random(5)
        for i, (x, y) in enumerate([(0.075, -0.05), (0.062, -0.072), (0.09, -0.06), (-0.06, -0.075), (0.03, -0.095), (-0.085, -0.045)]):
            coin = kit.lathe("Coin", [(0.0, 0.0), (0.0125, 0.0), (0.0125, 0.0025), (0.0, 0.0025)], 48)
            coin.location = (x, y, 0.004 if i == 2 else 0.001)
            coin.rotation_euler = (rad(rng.uniform(-8, 8)), rad(rng.uniform(-8, 8)), 0)
            kit.assign(coin, chit)
            parts.append(coin)
        return parts, dict(azimuth=0, elevation=24)

    def courier_parcel(paths):
        """A box in brown paper, taped, tied and stamped URGENT in red."""
        w, d, h = 0.17, 0.12, 0.085
        body = kit.box("Parcel", (w, d, h), 0.005, 4, (0, 0, h / 2))
        kit.assign(body, sacking("Paper", (0.46, 0.31, 0.17), (0.3, 0.19, 0.1)))
        parts = [body]
        tape = kit.Mat("Tape").set(Base_Color=(0.62, 0.5, 0.26, 1), Roughness=0.3).mat
        strip = kit.box("Strip", (w + 0.0012, 0.026, h + 0.0012), 0.004, 3, (0, 0.012, h / 2))
        kit.assign(strip, tape)
        parts.append(strip)
        string = kit.Mat("String").set(Base_Color=(0.7, 0.64, 0.5, 1), Roughness=0.9).mat
        e = 0.0015
        for name, ring in [
            ("Round", [(0.03, -d / 2 - e, 0), (0.03, -d / 2 - e, h + e), (0.03, d / 2 + e, h + e), (0.03, d / 2 + e, 0)]),
            ("Along", [(-w / 2 - e, -0.022, 0), (-w / 2 - e, -0.022, h + e), (w / 2 + e, -0.022, h + e), (w / 2 + e, -0.022, 0)]),
        ]:
            for a, b in zip(ring, ring[1:]):
                parts.append(kit.tube(name, [a, b], 0.0018, string))
        for side in (-1, 1):
            bow = [(0.03 + side * 0.028 * math.sin(t), -0.022 + 0.011 * math.sin(2 * t), h + 0.004 + 0.008 * math.sin(t)) for t in [i * math.pi / 16 for i in range(17)]]
            parts.append(kit.tube("Bow", bow, 0.0016, string))
        # A label and a red stamp on the front.
        label = kit.box("Label", (0.062, 0.0012, 0.044), 0.0005, 1, (-0.038, -d / 2 - 0.0006, h * 0.52))
        kit.assign(label, kit.Mat("LabelPaper").set(Base_Color=(0.8, 0.75, 0.63, 1), Roughness=0.8).mat)
        parts.append(label)
        ink = kit.Mat("Ink").set(Base_Color=(0.05, 0.045, 0.05, 1), Roughness=0.7).mat
        red = kit.Mat("Red").set(Base_Color=(0.6, 0.03, 0.02, 1), Roughness=0.6).mat
        for text, size, x, z, mat in [("BLOCK 9", 0.0095, -0.038, h * 0.62, ink), ("FL. 31", 0.0085, -0.038, h * 0.44, ink), ("URGENT", 0.0135, 0.0555, h * 0.2, red)]:
            curve = bpy.data.curves.new("Text", "FONT")
            curve.body = text
            curve.size = size * 1.3
            curve.extrude = 0.0002
            curve.align_x = "CENTER"
            obj = bpy.data.objects.new("Text", curve)
            bpy.context.scene.collection.objects.link(obj)
            obj.location = (x if mat is ink else 0.0, -d / 2 - 0.0016, z - size * 0.5)
            if mat is red:
                obj.location = (0.052, -d / 2 - 0.0008, h * 0.12)
            obj.rotation_euler = (rad(90), 0, 0)
            curve.materials.append(mat)
            parts.append(kit.bake(obj))
        pivot = bpy.data.objects.new("ParcelPivot", None)
        bpy.context.scene.collection.objects.link(pivot)
        for part in parts:
            part.parent = pivot
        pivot.rotation_euler = (0, 0, rad(-28))
        return parts, dict(azimuth=0, elevation=32)

    return {"till_takings": till_takings, "courier_parcel": courier_parcel}
