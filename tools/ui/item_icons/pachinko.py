"""The two Heaven plaques from Tengoku's prize counter (see render.py): a
stamped bar of silver, or gold, sealed in clear resin on a lacquer backing.

builders(kit) takes the render module for its shapes and materials.
"""

from __future__ import annotations

import math
import os

import bpy
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
FONT = os.path.join(HERE, "..", "..", "..", "assets", "fonts", "DelaGothicOne-Tengoku.ttf")
TEX = "/tmp/item-tex"


def plaque_art(name: str, back, line) -> str:
    """The backing card: lacquer, a double rule, clouds, and heaven."""
    os.makedirs(TEX, exist_ok=True)
    w, h = 720, 1080
    img = Image.new("RGB", (w, h), back)
    d = ImageDraw.Draw(img)
    for inset, thick in ((34, 12), (58, 4)):
        d.rounded_rectangle((inset, inset, w - inset, h - inset), 44, outline=line, width=thick)
    d.text((w / 2, 196), "天国", font=ImageFont.truetype(FONT, 190), fill=line, anchor="mm")
    d.text((w / 2, 948), "TENGOKU", font=ImageFont.truetype(FONT, 76), fill=line, anchor="mm")
    for y, x0, x1 in ((330, 110, 330), (356, 170, 420), (822, 390, 610), (848, 300, 540)):
        d.rounded_rectangle((x0, y, x1, y + 15), 8, fill=line)
    path = os.path.join(TEX, name + ".png")
    img.save(path)
    return path


def builders(kit) -> dict:
    rad = math.radians

    def plaque(name, back, line, metal, clouded):
        parts = []
        card = kit.Mat(name + "Card")
        art = card.image(plaque_art(name, back, line), card.coord("Generated"), extension="EXTEND")
        card.feed("Base Color", art.outputs["Color"])
        card.set(Roughness=0.18)
        slab = kit.box("Backing", (0.064, 0.096, 0.005), 0.0012, 4)
        kit.assign(slab, card.mat)
        parts.append(slab)
        gleam = kit.Mat(name + "Metal")
        gleam.set(Base_Color=(*metal, 1.0), Metallic=1.0)
        gleam.feed("Roughness", gleam.mixf(gleam.noise(180.0, 8), 0.16, clouded))
        bar = kit.box("Bar", (0.036, 0.03, 0.0036), 0.0009, 5, (0.0, -0.004, 0.0042))
        kit.assign(bar, gleam.mat)
        parts.append(bar)
        # Stamped with a rising sun: a disc, and rays either side of it.
        disc = kit.lathe("Sun", [(0.0, 0.0), (0.0058, 0.0), (0.0055, 0.0009), (0.0, 0.0011)], 64)
        disc.location = (0.0, -0.008, 0.006)
        kit.assign(disc, gleam.mat)
        parts.append(disc)
        for i in range(7):
            a = rad(12 + i * 26)
            ray = kit.box("Ray", (0.0058, 0.0013, 0.0009), 0.0003, 2, (math.cos(a) * 0.0108, -0.008 + math.sin(a) * 0.0108, 0.0063))
            ray.rotation_euler = (0, 0, a)
            kit.assign(ray, gleam.mat)
            parts.append(ray)
        rim = kit.Mat(name + "Rim")
        rim.set(Base_Color=(*metal, 1.0), Metallic=1.0, Roughness=0.3)
        for x, y, sx, sy in ((0.0, 0.0485, 0.069, 0.0028), (0.0, -0.0485, 0.069, 0.0028), (0.0326, 0.0, 0.0028, 0.097), (-0.0326, 0.0, 0.0028, 0.097)):
            edge = kit.box("Rim", (sx, sy, 0.0078), 0.0009, 4, (x, y, 0.0008))
            kit.assign(edge, rim.mat)
            parts.append(edge)
        pivot = bpy.data.objects.new("Pivot", None)
        bpy.context.scene.collection.objects.link(pivot)
        for o in parts:
            o.parent = pivot
        pivot.rotation_euler = (rad(62), rad(-6), rad(20))
        return parts, dict(azimuth=0, elevation=12)

    return {
        "heaven_plaque": lambda paths: plaque("heaven_plaque", (52, 10, 12), (205, 205, 212), (0.86, 0.87, 0.9), 0.4),
        "heaven_plaque_gold": lambda paths: plaque("heaven_plaque_gold", (10, 9, 12), (238, 186, 74), (1.0, 0.68, 0.2), 0.3),
    }
