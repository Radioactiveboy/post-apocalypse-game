"""Icons for what the Morami Corporation dispenses (see render.py): white
card, jade and gold, all of it spotless, unlike everything else you carry.

builders(kit) takes the render module for its shapes and materials.
"""

from __future__ import annotations

import math
import os

import bpy
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
FONT = os.path.join(HERE, "..", "..", "..", "assets", "fonts", "Orbitron-Variable.ttf")
TEX = "/tmp/item-tex"
JADE = (0.0, 0.3, 0.18)
GOLD = (0.83, 0.55, 0.2)
INK = (24, 40, 42, 255)
GOLD_INK = (168, 118, 44, 255)


def _font(size: int, weight: int):
    f = ImageFont.truetype(FONT, size)
    try:
        f.set_variation_by_axes([weight])
    except Exception:
        pass
    return f


def crest(draw: ImageDraw.ImageDraw, cx: float, cy: float, r: float, ink) -> None:
    """The camellia, as MoramiKit.crest draws it."""
    draw.ellipse((cx - r, cy - r, cx + r, cy + r), outline=ink, width=max(2, int(r * 0.07)))
    petal = [(0.0, 0.2), (0.17, 0.34), (0.29, 0.54), (0.28, 0.72), (0.15, 0.84), (0.0, 0.76),
             (-0.15, 0.84), (-0.28, 0.72), (-0.29, 0.54), (-0.17, 0.34)]
    for i in range(5):
        a = math.tau * i / 5
        draw.polygon([(cx + r * (x * math.cos(a) - y * math.sin(a)), cy - r * (x * math.sin(a) + y * math.cos(a))) for x, y in petal], fill=ink)
    draw.ellipse((cx - r * 0.12, cy - r * 0.12, cx + r * 0.12, cy + r * 0.12), fill=ink)


def print_label(name: str, w: int, h: int, title: str, band, title_size: int, ink=INK, crest_ink=GOLD_INK) -> str:
    """A clear label: the crest, a name, a coloured band along the foot."""
    os.makedirs(TEX, exist_ok=True)
    img = Image.new("RGBA", (w, h), (255, 255, 255, 0))
    d = ImageDraw.Draw(img)
    r = min(w, h) * 0.24
    crest(d, w / 2, h * 0.34, r, crest_ink)
    f = _font(title_size, 800)
    d.text((w / 2, h * 0.72), title, font=f, fill=ink, anchor="mm")
    if band:
        d.rectangle((0, int(h * 0.86), w, int(h * 0.95)), fill=band)
    path = os.path.join(TEX, "morami_%s.png" % name)
    img.save(path)
    return path


def builders(kit) -> dict:
    def plastic(name, colour, rough=0.3, coat=0.4):
        m = kit.Mat(name).set(Base_Color=(*colour, 1), Roughness=rough, Coat_Weight=coat, Coat_Roughness=0.1)
        return m.mat

    def metal(name, colour, rough=0.22):
        return kit.Mat(name).set(Base_Color=(*colour, 1), Metallic=1.0, Roughness=rough).mat

    def glow(name, colour, strength):
        return kit.Mat(name).set(Base_Color=(*colour, 1), Emission_Color=(*colour, 1), Emission_Strength=strength, Roughness=0.15).mat

    def decal(name, path, w, h, loc, rot=(0, 0, 0)):
        """The printed label on a plane in XY, facing +Z."""
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata([(-w / 2, -h / 2, 0), (w / 2, -h / 2, 0), (w / 2, h / 2, 0), (-w / 2, h / 2, 0)], [], [(0, 1, 2, 3)])
        uv = mesh.uv_layers.new(name="UVMap")
        for loop, co in zip(uv.data, ((0, 0), (1, 0), (1, 1), (0, 1))):
            loop.uv = co
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        obj.location = loc
        obj.rotation_euler = rot
        m = kit.Mat(name)
        img = m.image(path, m.coord("UV"), extension="CLIP")
        m.feed("Base Color", img.outputs["Color"])
        m.feed("Alpha", img.outputs["Alpha"])
        m.set(Roughness=0.4)
        kit.assign(obj, m.mat)
        return obj

    def turned(parts, rotation):
        pivot = bpy.data.objects.new("Pivot", None)
        bpy.context.scene.collection.objects.link(pivot)
        for p in parts:
            p.parent = pivot
        pivot.rotation_euler = tuple(math.radians(a) for a in rotation)
        return parts

    def capsule(name, r, length, a, b, loc, rot):
        """A two-tone capsule lying along its own X."""
        out = []
        for side, mat in ((1, a), (-1, b)):
            rr = r if side > 0 else r * 0.95
            prof = [(rr, 0.0), (rr, length / 2 - rr)] + [(rr * math.cos(t * math.pi / 24), length / 2 - rr + rr * math.sin(t * math.pi / 24)) for t in range(1, 12)] + [(0.0, length / 2)]
            half = kit.lathe(name, prof, 64)
            half.location = loc
            half.rotation_mode = "XYZ"
            half.rotation_euler = (0, math.radians(90 if side > 0 else -90), math.radians(rot))
            kit.assign(half, mat)
            out.append(half)
        return out

    def hydrasol(paths):
        """A foil sachet, crimped top and bottom, blue to match."""
        w, h = 0.075, 0.1

        def puff(x, y):
            u, v = abs(x) / (w / 2), abs(y) / (h / 2)
            return 0.0 if v > 0.86 else 0.009 * (max(0.0, 1 - u ** 3) * max(0.0, 1 - (v / 0.86) ** 3)) ** 0.6
        parts = []
        foil = kit.Mat("Sachet")
        sep = foil.node("ShaderNodeSeparateXYZ")
        foil.link(foil.coord("Object"), sep.inputs[0])
        blue = foil.mask(sep.outputs["Y"], -0.018, -0.0175)
        foil.feed("Base Color", foil.mix(blue, (0.01, 0.12, 0.5), (0.62, 0.66, 0.68)))
        foil.set(Metallic=0.55, Roughness=0.3)
        ridges = foil.math("SINE", foil.math("MULTIPLY", sep.outputs["Y"], 2600.0))
        crimp = foil.mask(foil.math("ABSOLUTE", sep.outputs["Y"]), h * 0.43, h * 0.435)
        foil.feed("Normal", foil.bump(foil.math("ADD", foil.math("MULTIPLY", ridges, crimp), foil.math("MULTIPLY", foil.noise(70, 3), 1.2)), 0.5, 0.0009))
        sheet = kit.grid_sheet("Sachet", w, h, 60, 80, puff, 0.0008)
        kit.assign(sheet, foil.mat)
        parts.append(sheet)
        label = print_label("hydrasol", 512, 512, "HYDRASOL", None, 68)
        parts.append(decal("SachetLabel", label, 0.056, 0.056, (0, 0.012, 0.0105)))
        return turned(parts, (0, 0, -14)), dict(azimuth=0, elevation=62)

    def moramend(paths):
        """A blister strip of ten jade tablets."""
        w, h = 0.105, 0.052
        card = kit.box("Card", (w, h, 0.0012), 0.0005, 2)
        kit.assign(card, metal("BlisterFoil", (0.82, 0.86, 0.86), 0.32))
        parts = [card]
        jade = plastic("Tablet", JADE, 0.45, 0.2)
        dome = kit.Mat("Blister").set(Base_Color=(0.95, 1, 1, 1), Transmission_Weight=1.0, Roughness=0.03, IOR=1.2).mat
        for i in range(5):
            for j in range(2):
                x, y = (i - 2) * 0.0195, (j - 0.5) * 0.023
                pill = kit.lathe("Tablet", [(0, 0.0008), (0.0062, 0.0008), (0.007, 0.0016), (0.007, 0.0032), (0.0058, 0.0044), (0, 0.0048)], 48)
                pill.location = (x, y, 0)
                kit.assign(pill, jade)
                bubble = kit.lathe("Bubble", [(0.0093, 0.0006), (0.0086, 0.004), (0.0068, 0.0062), (0, 0.0068)], 48)
                bubble.location = (x, y, 0)
                kit.assign(bubble, dome)
                parts += [pill, bubble]
        label = print_label("moramend", 512, 512, "MORAMEND", None, 66)
        # The carton it slid out of, behind.
        carton = kit.box("Carton", (0.112, 0.062, 0.016), 0.0008, 2, (0.006, 0.03, -0.011))
        kit.assign(carton, plastic("CartonCard", (0.62, 0.66, 0.67), 0.5, 0.2))
        stripe = kit.box("Stripe", (0.1124, 0.006, 0.0163), 0.0004, 1, (0.006, 0.052, -0.011))
        kit.assign(stripe, plastic("CartonJade", JADE, 0.4))
        parts += [carton, stripe, decal("CartonLabel", label, 0.03, 0.03, (0.042, 0.043, -0.0028))]
        return turned(parts, (0, 0, 22)), dict(azimuth=0, elevation=48)

    def vigoril(paths):
        """A white bottle with a gold cap, two gold capsules at its foot."""
        r = 0.024
        body = kit.lathe("Bottle", [(0, 0), (r * 0.92, 0), (r, 0.002), (r, 0.052), (r * 0.94, 0.057), (r * 0.72, 0.061), (r * 0.72, 0.064), (0, 0.064)], 96)
        kit.assign(body, plastic("BottleWhite", (0.62, 0.66, 0.67), 0.28))
        cap = kit.lathe("Cap", [(0, 0.063), (r * 0.84, 0.063), (r * 0.86, 0.065), (r * 0.86, 0.079), (r * 0.8, 0.081), (0, 0.081)], 128,
                        radial=lambda th, z: 1.0 + (0.018 * math.cos(th * 40) if 0.064 < z < 0.08 else 0.0))
        gold = metal("Gold", GOLD)
        kit.assign(cap, gold)
        band = kit.lathe("Band", [(r * 1.003, 0.006), (r * 1.008, 0.0062), (r * 1.008, 0.011), (r * 1.003, 0.0112)], 96)
        kit.assign(band, plastic("BandAmber", (0.62, 0.18, 0.0), 0.35))
        path = print_label("vigoril", 512, 512, "VIGORIL", None, 84)
        label = kit.lathe("Label", [(r * 1.004, 0.014 + 0.036 * i / 4) for i in range(5)], 96)
        m = kit.Mat("LabelMat")
        sep = m.node("ShaderNodeSeparateXYZ")
        m.link(m.coord("UV"), sep.inputs[0])
        comb = m.node("ShaderNodeCombineXYZ")
        # One print, a quarter of the way round, on the near side.
        m.link(m.math("MULTIPLY", m.math("SUBTRACT", sep.outputs["X"], 0.63), 4.2), comb.inputs["X"])
        m.link(m.math("MULTIPLY", sep.outputs["Y"], 1 / 0.036), comb.inputs["Y"])
        img = m.image(path, comb.outputs["Vector"], extension="CLIP")
        m.feed("Base Color", m.mix(img.outputs["Alpha"], (0.62, 0.66, 0.67), img.outputs["Color"]))
        m.set(Roughness=0.4)
        kit.assign(label, m.mat)
        amber = plastic("CapsuleGold", (0.7, 0.22, 0.0), 0.12, 1.0)
        white = plastic("CapsuleWhite", (0.62, 0.66, 0.67), 0.12, 1.0)
        parts = [body, cap, band, label]
        parts += capsule("CapsuleA", 0.0062, 0.026, amber, white, (0.026, -0.03, 0.0062), 24)
        parts += capsule("CapsuleB", 0.0062, 0.026, amber, white, (-0.018, -0.036, 0.0062), -32)
        return parts, dict(azimuth=0, elevation=24)

    def numbrel(paths):
        """A flat dispenser of violet strips, one pushed half out."""
        w, h = 0.05, 0.078
        case = kit.box("Case", (w, h, 0.011), 0.0035, 5)
        kit.assign(case, plastic("CaseWhite", (0.62, 0.66, 0.67), 0.25))
        trim = kit.box("Trim", (w * 1.01, 0.006, 0.0114), 0.0034, 4, (0, h * 0.3, 0))
        kit.assign(trim, metal("TrimGold", GOLD))
        violet = kit.Mat("Strip").set(Base_Color=(0.1, 0.035, 0.5, 1), Emission_Color=(0.2, 0.06, 1.0, 1), Emission_Strength=0.12, Roughness=0.2).mat
        strip = kit.box("Strip", (w * 0.66, 0.05, 0.0016), 0.0007, 2, (0, h / 2 + 0.008, 0))
        kit.assign(strip, violet)
        foot = kit.box("Foot", (w * 1.01, 0.008, 0.0114), 0.0034, 4, (0, -h * 0.37, 0))
        kit.assign(foot, violet)
        path = print_label("numbrel", 512, 512, "NUMBREL", None, 80)
        label = decal("NumbLabel", path, 0.043, 0.043, (0, -0.004, 0.0057))
        return turned([case, trim, strip, foot, label], (0, 0, -24)), dict(azimuth=0, elevation=58)

    def renewal_serum(paths):
        """A white and gold injector around a glass ampoule of living light."""
        r = 0.0125
        white = plastic("InjectorWhite", (0.62, 0.66, 0.67), 0.22, 0.8)
        gold = metal("InjectorGold", GOLD, 0.18)

        def turn(name, prof, mat):
            obj = kit.lathe(name, prof, 96)
            kit.assign(obj, mat)
            return obj
        parts = [
            turn("Nose", [(0, 0), (r * 0.4, 0), (r * 0.5, 0.004), (r * 0.95, 0.02), (r, 0.024), (r, 0.034), (0, 0.034)], white),
            turn("RingA", [(0, 0.034), (r * 1.12, 0.034), (r * 1.12, 0.039), (0, 0.039)], gold),
            turn("Dose", [(0, 0.039), (r * 0.8, 0.039), (r * 0.8, 0.086), (0, 0.086)], glow("DoseJade", (0.0, 0.75, 0.35), 0.75)),
            turn("RingB", [(0, 0.086), (r * 1.12, 0.086), (r * 1.12, 0.091), (0, 0.091)], gold),
            turn("Grip", [(0, 0.091), (r, 0.091), (r, 0.128), (r * 1.25, 0.131), (r * 1.25, 0.135), (0, 0.137)], white),
            turn("Plunger", [(0, 0.136), (r * 0.5, 0.136), (r * 0.5, 0.146), (r * 0.85, 0.147), (r * 0.85, 0.152), (0, 0.153)], gold),
        ]
        for i in range(4):
            a = math.tau * (i + 0.5) / 4
            rib = kit.box("Rib", (0.0018, 0.0018, 0.048), 0.0006, 2, (math.cos(a) * r * 1.0, math.sin(a) * r * 1.0, 0.0625))
            kit.assign(rib, gold)
            parts.append(rib)
        lamp = bpy.data.lights.new("DoseGlow", "POINT")
        lamp.energy = 0.35
        lamp.color = (0.2, 1.0, 0.7)
        lamp.shadow_soft_size = 0.01
        obj = bpy.data.objects.new("DoseGlow", lamp)
        bpy.context.scene.collection.objects.link(obj)
        obj.location = (0.0, -0.05, 0.03)
        return turned(parts, (90, -28, -44)), dict(azimuth=0, elevation=40)

    return {"hydrasol": hydrasol, "moramend": moramend, "vigoril": vigoril, "numbrel": numbrel, "renewal_serum": renewal_serum}
