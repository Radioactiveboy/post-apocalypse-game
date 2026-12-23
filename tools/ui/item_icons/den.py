"""Icon for what they sell in the squat behind Arata Denki (see render.py):
Glim, a stub of glass tube full of something that shouldn't glow.

builders(kit) takes the render module for its shapes and materials.
"""

from __future__ import annotations

import math

import bpy


def builders(kit) -> dict:
    def glim(paths):
        """The sawn-off end of a light tube, half full of lit violet dust,
        its brass cap and pins at one end and a twist of rag in the other."""
        r, h = 0.013, 0.07
        glass = kit.lathe("Tube", [(0.0, 0.012), (r, 0.012), (r, 0.03), (r, 0.05), (r, h)], 96)
        wall = glass.modifiers.new("Wall", "SOLIDIFY")
        wall.thickness = 0.0012
        g = kit.Mat("TubeGlass")
        g.set(Base_Color=(0.86, 0.84, 0.95, 1), IOR=1.45, Roughness=0.05)
        g.bsdf.inputs["Transmission Weight"].default_value = 1.0
        kit.assign(glass, g.mat)
        lump = lambda th, z: 1.0 + 0.03 * math.sin(th * 5 + z * 400)
        dust = kit.lathe("Dust", [(0.0, 0.013), (r * 0.86, 0.013), (r * 0.86, 0.044), (r * 0.5, 0.049), (0.0, 0.051)], 96, radial=lump)
        d = kit.Mat("Dust")
        grain = d.noise(900, 3)
        d.feed("Base Color", d.mix(d.mask(grain, 0.4, 0.65), (0.1, 0.015, 0.4), (0.45, 0.15, 0.9)))
        d.feed("Emission Color", d.mix(d.mask(grain, 0.42, 0.62), (0.16, 0.02, 0.9), (0.7, 0.3, 1.0)))
        d.set(Emission_Strength=0.9, Roughness=0.9)
        kit.assign(dust, d.mat)
        cap = kit.lathe("Cap", [(0.0, 0.0), (r * 1.02, 0.0), (r * 1.1, 0.002), (r * 1.1, 0.015), (r * 1.02, 0.017), (0.0, 0.017)], 96)
        brass = kit.brass("TubeBrass", 0.6, 160.0)
        kit.assign(cap, brass)
        parts = [glass, dust, cap]
        for x in (-0.0055, 0.0055):
            pin = kit.lathe("Pin", [(0.0, -0.007), (0.0011, -0.0068), (0.0013, 0.0), (0.0, 0.001)], 24)
            pin.location.x = x
            kit.assign(pin, brass)
            parts.append(pin)
        rag = kit.lathe("Rag", [(0.0, h - 0.012), (r * 0.9, h - 0.012), (r * 0.96, h), (r * 1.25, h + 0.004), (r * 0.8, h + 0.01), (r * 1.1, h + 0.018), (0.0, h + 0.014)], 96,
                        radial=lambda th, z: 1.0 + 0.13 * math.sin(th * 7) * max(0.0, (z - h + 0.004) / 0.02))
        kit.assign(rag, kit.leather("RagCloth", (0.2, 0.05, 0.04), (0.42, 0.2, 0.14), 0.95, 0.7))
        parts.append(rag)
        pivot = bpy.data.objects.new("GlimPivot", None)
        bpy.context.scene.collection.objects.link(pivot)
        for part in parts:
            part.parent = pivot
        pivot.rotation_euler = (0, math.radians(32), 0)
        return parts, dict(azimuth=0, elevation=14)

    return {"glim": glim}
