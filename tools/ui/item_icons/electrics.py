"""What Arata Denki sells besides batteries: ceramic fuses, a copper coil, a
circuit board, a soldering iron and a pocket vox (see render.py).

builders(kit) takes the render module for its shapes and materials.
"""

from __future__ import annotations

import math
import os
import random

import bpy
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
FONT = os.path.join(HERE, "..", "..", "..", "assets", "fonts", "Orbitron-Variable.ttf")
TEX = "/tmp/item-tex"


def _font(size: int, weight: int):
    f = ImageFont.truetype(FONT, size)
    try:
        f.set_variation_by_axes([weight])
    except Exception:
        pass
    return f


def board_art() -> str:
    """The face of the circuit board: green mask, tracks and pads."""
    os.makedirs(TEX, exist_ok=True)
    rng = random.Random(14)
    w, h = 1024, 1024
    img = Image.new("RGB", (w, h), (14, 62, 40))
    d = ImageDraw.Draw(img)
    for _ in range(90):
        x, y = rng.randrange(0, w, 24), rng.randrange(0, h, 24)
        for _ in range(rng.randint(2, 5)):
            step = rng.randrange(48, 240, 24) * rng.choice((-1, 1))
            nx, ny = (x + step, y) if rng.random() < 0.5 else (x, y + step)
            d.line((x, y, nx, ny), fill=(44, 122, 72), width=9)
            x, y = nx, ny
        d.ellipse((x - 11, y - 11, x + 11, y + 11), fill=(206, 164, 82))
        d.ellipse((x - 4, y - 4, x + 4, y + 4), fill=(16, 16, 16))
    d.text((60, 60), "DAGBORE 7E-4", font=_font(38, 700), fill=(214, 220, 206))
    path = os.path.join(TEX, "electrics_board.png")
    img.save(path)
    return path


def vox_art() -> str:
    """The pocket vox's tuning dial, lit from behind."""
    os.makedirs(TEX, exist_ok=True)
    w, h = 768, 256
    img = Image.new("RGB", (w, h), (232, 150, 50))
    d = ImageDraw.Draw(img)
    for i in range(41):
        x = 34 + i * 17.5
        d.line((x, 120, x, 176 if i % 5 == 0 else 150), fill=(40, 18, 6), width=5)
    for i, name in enumerate(("54", "70", "90", "120", "160")):
        d.text((90 + i * 147, 76), name, font=_font(48, 800), fill=(40, 18, 6), anchor="mm")
    d.line((470, 20, 470, 236), fill=(190, 14, 8), width=10)
    path = os.path.join(TEX, "electrics_dial.png")
    img.save(path)
    return path


def builders(kit) -> dict:
    rad = math.radians

    def pivoted(parts, rotation):
        pivot = bpy.data.objects.new("Pivot", None)
        bpy.context.scene.collection.objects.link(pivot)
        for o in parts:
            o.parent = pivot
        pivot.rotation_euler = tuple(rad(a) for a in rotation)
        return parts

    def plastic(name, color, roughness=0.45):
        m = kit.Mat(name)
        dark = tuple(c * 0.45 for c in color)
        m.feed("Base Color", m.mix(m.mask(m.noise(110, 7), 0.45, 0.8), color, dark))
        m.set(Roughness=roughness)
        return m.mat

    def flat_image(name, path, **values):
        m = kit.Mat(name)
        img = m.image(path, m.coord("Generated"), extension="EXTEND")
        m.feed("Base Color", img.outputs["Color"])
        m.set(**values)
        return m, img

    def build_fuses(paths):
        ceramic = plastic("Ceramic", (0.72, 0.68, 0.58), 0.3)
        brass = kit.brass("FuseBrass", 0.2, 260.0)
        red = plastic("FuseBand", (0.55, 0.05, 0.03))
        parts = []
        spots = [(-0.021, 0.0, 0.0, 4), (0.0, 0.006, 0.0, -3), (0.021, 0.0, 0.0, 5), (0.004, -0.024, 0.0, 82)]
        for x, y, z, lean in spots:
            r, h = 0.0085, 0.052
            body = kit.lathe("Body", [(0.0, 0.004), (r, 0.004), (r, h - 0.004), (0.0, h - 0.004)], 72)
            kit.assign(body, ceramic)
            band = kit.lathe("Band", [(r * 1.01, 0.022), (r * 1.03, 0.0225), (r * 1.03, 0.0295), (r * 1.01, 0.03)], 72)
            kit.assign(band, red)
            made = [body, band]
            for z0 in (0.0, h - 0.012):
                cap = kit.lathe("Cap", [(0.0, z0), (r * 1.05, z0), (r * 1.14, z0 + 0.001), (r * 1.14, z0 + 0.011), (r * 1.05, z0 + 0.012), (0.0, z0 + 0.012)], 72)
                kit.assign(cap, brass)
                made.append(cap)
            for o in made:
                o.location = (x, y, z + (r * 1.14 if lean == 82 else 0.0))
                o.rotation_euler = (0, rad(90 if lean == 82 else lean * 0.4), rad(24 if lean == 82 else 0))
                if lean == 82:
                    o.location.x -= 0.026
                    o.location.y -= 0.012
            parts += made
        return parts, dict(azimuth=18, elevation=30)

    def build_coil(paths):
        iron = kit.rust_metal("CoilIron", (0.3, 0.29, 0.28), 0.3, 200.0, 0.45, 0.001)
        wire = kit.Mat("CoilWire").set(Base_Color=(0.86, 0.33, 0.12, 1), Metallic=1.0, Roughness=0.24).mat
        card = plastic("CoilCard", (0.24, 0.15, 0.08), 0.8)
        parts = []
        core = kit.lathe("Core", [(0.004, -0.006), (0.009, -0.006), (0.009, 0.066), (0.004, 0.066)], 64)
        kit.assign(core, iron)
        parts.append(core)
        for z in (0.0, 0.056):
            end = kit.lathe("End", [(0.009, z), (0.027, z), (0.0275, z + 0.001), (0.0275, z + 0.003), (0.027, z + 0.004), (0.009, z + 0.004)], 96)
            kit.assign(end, card)
            parts.append(end)
        rows = 21
        profile = [(0.009, 0.0042)]
        for i in range(rows * 6 + 1):
            z = 0.0045 + 0.051 * i / (rows * 6)
            profile.append((0.0215 + 0.0011 * abs(math.sin(math.pi * i / 6)), z))
        profile.append((0.009, 0.056))
        winding = kit.lathe("Winding", profile, 128)
        kit.assign(winding, wire)
        parts.append(winding)
        parts.append(kit.tube("Lead", [(0.021, 0, 0.05), (0.032, -0.006, 0.052), (0.038, -0.012, 0.036), (0.034, -0.02, 0.016), (0.044, -0.024, 0.004)], 0.0011, wire))
        return pivoted(parts, (0, 58, -28)), dict(azimuth=0, elevation=22)

    def build_board(paths):
        m, _ = flat_image("BoardFace", board_art(), Roughness=0.35)
        parts = []
        slab = kit.box("Board", (0.1, 0.1, 0.0024), 0.0004, 2)
        kit.assign(slab, m.mat)
        parts.append(slab)
        chip = plastic("Chip", (0.02, 0.02, 0.022), 0.5)
        silver = kit.rust_metal("Leg", (0.7, 0.7, 0.68), 0.05, 200.0, 0.25, 0.0004)
        amber = plastic("Resistor", (0.6, 0.36, 0.14))
        blue = plastic("Capacitor", (0.04, 0.09, 0.3), 0.25)
        for x, y, sx, sy in ((-0.014, 0.01, 0.034, 0.034), (0.03, 0.03, 0.016, 0.026), (-0.034, -0.032, 0.022, 0.011)):
            o = kit.box("Chip", (sx, sy, 0.005), 0.0006, 2, (x, y, 0.0045))
            kit.assign(o, chip)
            parts.append(o)
            legs = int(sx / 0.004)
            for i in range(legs):
                for s in (-1, 1):
                    leg = kit.box("Leg", (0.0016, 0.003, 0.0022), 0.0, 1, (x - sx / 2 + (i + 0.5) * sx / legs, y + s * (sy / 2 + 0.001), 0.0024))
                    kit.assign(leg, silver)
                    parts.append(leg)
        for x, y, r, h in ((0.034, -0.004, 0.0068, 0.02), (0.034, -0.022, 0.0068, 0.02), (0.018, -0.034, 0.005, 0.014)):
            c = kit.lathe("Cap", [(0.0, 0.001), (r, 0.001), (r, h - 0.001), (r * 0.9, h), (0.0, h)], 48)
            c.location = (x, y, 0)
            kit.assign(c, blue)
            t = kit.lathe("CapTop", [(0.0, h + 0.0002), (r * 0.86, h + 0.0002), (0.0, h + 0.0004)], 48)
            t.location = (x, y, 0)
            kit.assign(t, silver)
            parts += [c, t]
        for i in range(4):
            o = kit.lathe("Resistor", [(0.0, -0.006), (0.0022, -0.005), (0.0018, 0.0), (0.0022, 0.005), (0.0, 0.006)], 32)
            o.rotation_euler = (0, rad(90), 0)
            o.location = (-0.036 + i * 0.0, 0.036 - i * 0.008, 0.0036)
            kit.assign(o, amber)
            parts.append(o)
        gold = kit.brass("Edge", 0.1, 260.0)
        for i in range(12):
            o = kit.box("Contact", (0.0045, 0.009, 0.0003), 0.0, 1, (-0.036 + i * 0.0065, -0.0445, 0.0013))
            kit.assign(o, gold)
            parts.append(o)
        return pivoted(parts, (38, 0, 24)), dict(azimuth=0, elevation=26)

    def build_iron(paths):
        grip = plastic("IronGrip", (0.5, 0.06, 0.03), 0.5)
        steel = kit.rust_metal("IronSteel", (0.62, 0.6, 0.57), 0.12, 240.0, 0.28, 0.0008)
        rubber = plastic("IronLead", (0.02, 0.02, 0.02), 0.7)
        parts = []
        handle = kit.lathe("Handle", [(0.0, -0.07), (0.007, -0.07), (0.0088, -0.066), (0.0095, -0.03), (0.0078, -0.01), (0.0086, 0.008), (0.0125, 0.012), (0.0125, 0.016), (0.007, 0.018), (0.0, 0.018)], 96, radial=lambda th, z: 1.0 + (0.05 * max(0.0, math.cos(th * 10)) if -0.06 < z < -0.014 else 0.0))
        kit.assign(handle, grip)
        shaft = kit.lathe("Shaft", [(0.0, 0.016), (0.0052, 0.016), (0.0052, 0.062), (0.0042, 0.065), (0.0026, 0.067), (0.0026, 0.079), (0.0004, 0.094), (0.0, 0.094)], 64)
        kit.assign(shaft, steel)
        hot = kit.Mat("IronTip").set(Base_Color=(0.9, 0.3, 0.08, 1), Metallic=0.6, Roughness=0.4, Emission_Color=(1.0, 0.25, 0.04, 1), Emission_Strength=5.0)
        tip = kit.lathe("Tip", [(0.0028, 0.0795), (0.00055, 0.0945), (0.0, 0.0955)], 48)
        kit.assign(tip, hot.mat)
        lead = kit.tube("Lead", [(0, 0, -0.068), (0, 0, -0.082), (0.012, 0, -0.092), (0.03, 0, -0.078), (0.034, 0, -0.05), (0.024, 0, -0.03), (0.03, 0, -0.008)], 0.0026, rubber)
        parts += [handle, shaft, tip, lead]
        return pivoted(parts, (0, 48, 0)), dict(azimuth=0, elevation=8)

    def build_vox(paths):
        shell = kit.painted_metal("VoxShell", (0.05, 0.16, 0.15), 0.5, 0.34, 60.0)
        steel = kit.rust_metal("VoxSteel", (0.66, 0.64, 0.6), 0.1, 240.0, 0.26, 0.0008)
        black = plastic("VoxBlack", (0.02, 0.02, 0.02), 0.6)
        dial_mat = kit.Mat("VoxDial")
        img = dial_mat.image(vox_art(), dial_mat.coord("UV"), extension="EXTEND")
        dial_mat.feed("Base Color", img.outputs["Color"])
        dial_mat.feed("Emission Color", img.outputs["Color"])
        dial_mat.set(Emission_Strength=1.6, Roughness=0.2)
        parts = []
        body = kit.box("Body", (0.078, 0.026, 0.112), 0.006, 5, (0, 0, 0.056))
        kit.assign(body, shell)
        trim = kit.box("Trim", (0.0795, 0.02, 0.0035), 0.001, 2, (0, 0, 0.07))
        kit.assign(trim, steel)
        parts += [body, trim]
        plate = kit.box("Plate", (0.064, 0.002, 0.05), 0.0012, 3, (0, -0.0134, 0.038))
        kit.assign(plate, black)
        parts.append(plate)
        for i in range(9):
            slat = kit.box("Slat", (0.058, 0.0022, 0.0024), 0.0006, 2, (0, -0.0148, 0.018 + i * 0.005))
            kit.assign(slat, steel)
            parts.append(slat)
        mesh = bpy.data.meshes.new("Dial")
        x, z0, z1, y = 0.03, 0.079, 0.099, -0.0142
        mesh.from_pydata([(-x, y, z0), (x, y, z0), (x, y, z1), (-x, y, z1)], [], [(0, 1, 2, 3)])
        uv = mesh.uv_layers.new(name="UVMap")
        for loop, co in zip(uv.data, ((0, 0), (1, 0), (1, 1), (0, 1))):
            loop.uv = co
        dial = bpy.data.objects.new("Dial", mesh)
        bpy.context.scene.collection.objects.link(dial)
        kit.assign(dial, dial_mat.mat)
        frame = kit.box("Frame", (0.066, 0.0016, 0.026), 0.0008, 2, (0, -0.0131, 0.089))
        kit.assign(frame, steel)
        parts += [dial, frame]
        for z in (0.05, 0.09):
            knob = kit.lathe("Knob", [(0.0, 0.0), (0.009, 0.0), (0.009, 0.006), (0.008, 0.007), (0.0, 0.007)], 72, radial=lambda th, h: 1.0 + 0.05 * max(0.0, math.cos(th * 22)))
            knob.rotation_euler = (0, rad(90), 0)
            knob.location = (0.0385, 0, z)
            kit.assign(knob, steel)
            parts.append(knob)
        aerial = kit.lathe("Aerial", [(0.0, 0.108), (0.0022, 0.108), (0.0022, 0.13), (0.0016, 0.131), (0.0016, 0.152), (0.001, 0.153), (0.001, 0.17), (0.0024, 0.171), (0.0024, 0.175), (0.0, 0.176)], 32)
        aerial.location = (-0.03, 0.004, 0)
        kit.assign(aerial, steel)
        parts.append(aerial)
        return pivoted(parts, (0, 7, 26)), dict(azimuth=0, elevation=14)

    return {
        "fuse_pack": build_fuses,
        "copper_coil": build_coil,
        "circuit_board": build_board,
        "soldering_iron": build_iron,
        "pocket_vox": build_vox,
    }
