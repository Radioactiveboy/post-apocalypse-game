"""The clothes Dagbore's company outlet sells: the work jacket, trousers and
pit boots (see render.py). The same colours and bands as the cloth the game
puts on you (tools/character/workwear_tex.py).

builders(kit) takes the render module for its shapes and materials.
"""

from __future__ import annotations

import math

import bpy

import armour
from armour import _pivot

ORANGE = ((0.5, 0.15, 0.015), (0.16, 0.045, 0.006))
CHARCOAL = ((0.05, 0.048, 0.05), (0.013, 0.012, 0.013))
BRONZE = ((0.13, 0.062, 0.012), (0.035, 0.015, 0.003))
BLACK = ((0.009, 0.0085, 0.009), (0.0025, 0.0025, 0.0025))


def builders(kit):
    def tape_mat():
        """Silver reflective tape, scuffed."""
        m = kit.Mat("Tape")
        n = m.noise(40.0, 5, 0.6)
        m.feed("Base Color", m.mix(m.mask(n, 0.45, 0.75), (0.62, 0.63, 0.6), (0.25, 0.24, 0.22)))
        m.set(Roughness=0.32, Metallic=0.35)
        return m.mat

    def laid_on(body, name, corners, material, lift=0.002, voxel=0.0035):
        """A flat piece sewn on: it follows the cloth under it."""
        patch = kit.outline_slab(name, corners, 0.003, voxel)
        for v in patch.data.vertices:
            v.co.z += kit.surface_z(body, v.co.x, v.co.y) + lift
        kit.assign(patch, material)
        return patch

    def dagbore_jacket(paths, base=CHARCOAL, top=ORANGE):
        wool = kit.cloth("JacketWool", paths["twill"], 13.0, *base, grime=0.45, bump=0.7, seed=61.0)
        yoke_mat = kit.cloth("Yoke", paths["weave"], 18.0, *top, grime=0.45, bump=0.5, seed=67.0)
        steel = kit.brass("JacketButton", 0.4, 150.0)
        outline = kit.mirror_outline([(0.0, -0.34), (0.255, -0.34), (0.265, 0.1), (0.375, -0.2), (0.475, -0.155), (0.3, 0.3), (0.11, 0.35), (0.06, 0.31), (0.0, 0.3)])

        def folds(x, y):
            z = 0.012 * math.sin(x * 8 + y * 5) + 0.008 * math.sin(y * 19 - x * 4)
            return z + (0.012 * math.sin(y * 28 + x * 9) if abs(x) > 0.26 else 0.0)
        body = kit.outline_slab("Jacket", outline, 0.032, 0.006)
        kit.crumple(body, folds, 0.018, 0.09, 3.0)
        kit.assign(body, wool)
        kit.soften(body, 4, 1)
        body = kit.bake(body)
        parts = [body]
        # The yoke over the shoulders, stopping short of the edges of the cloth.
        yoke = kit.mirror_outline([(0.0, 0.13), (0.27, 0.13), (0.335, 0.2), (0.292, 0.29), (0.115, 0.336), (0.066, 0.3), (0.0, 0.29)])
        parts.append(laid_on(body, "Yoke", yoke, yoke_mat, 0.001))
        silver = tape_mat()
        for name, quad in (("Belly", [(-0.247, -0.13), (0.247, -0.13), (0.247, -0.082), (-0.247, -0.082)]),
                           ("ArmL", [(-0.452, -0.115), (-0.437, -0.075), (-0.352, -0.112), (-0.367, -0.152)]),
                           ("ArmR", [(0.367, -0.152), (0.352, -0.112), (0.437, -0.075), (0.452, -0.115)])):
            parts.append(laid_on(body, "Tape" + name, quad, silver, 0.002))
        collar_ring = [(0.08 + 0.02 * math.cos(a / 16 * math.tau), 0.02 * math.sin(a / 16 * math.tau)) for a in range(17)]
        collar = kit.lathe("Collar", collar_ring, 96)
        collar.scale = (1.0, 0.55, 1.0)
        collar.location = (0.0, 0.3, kit.surface_z(body, 0.0, 0.25))
        kit.assign(collar, wool)
        parts.append(collar)
        placket = [(0.004, 0.25 - 0.57 * i / 30, kit.surface_z(body, 0.004, 0.25 - 0.57 * i / 30) + 0.0035) for i in range(31)]
        parts.append(kit.tube("Placket", placket, 0.0025, wool))
        stud = [(0.0, 0.0), (0.0115, 0.0), (0.0105, 0.004), (0.006, 0.0055), (0.0, 0.005)]
        for i in range(5):
            y = 0.2 - i * 0.115
            button = kit.lathe("Button", stud, 24)
            button.location = (0.022, y, kit.surface_z(body, 0.022, y) + 0.004)
            kit.assign(button, steel)
            parts.append(button)
        for side in (-1.0, 1.0):
            pocket = [(side * 0.14 - 0.06, -0.3), (side * 0.14 + 0.06, -0.3), (side * 0.14 + 0.06, -0.19), (side * 0.14 - 0.06, -0.19)]
            parts.append(laid_on(body, "Pocket", pocket, wool, 0.004))
        return _pivot("DagboreJacketPivot", parts, -8), dict(azimuth=0, elevation=60)

    def dagbore_trousers(paths):
        canvas = kit.cloth("WorkCanvas", paths["twill"], 15.0, (0.075, 0.066, 0.055), (0.02, 0.017, 0.014), grime=0.5, bump=0.6, rotate=0.4, seed=71.0)
        knee_mat = kit.cloth("KneeCanvas", paths["weave"], 18.0, *ORANGE, grime=0.6, bump=0.6, seed=73.0)
        belt = kit.leather("WorkBelt", (0.022, 0.014, 0.009), (0.11, 0.07, 0.04), 0.55, 0.3)
        outline = [(-0.25, -0.52), (-0.06, -0.52), (0.0, 0.06), (0.06, -0.52), (0.25, -0.52), (0.215, 0.2), (0.205, 0.40), (-0.205, 0.40), (-0.215, 0.2)]

        def folds(x, y):
            return 0.01 * math.sin(y * 13 + x * 8) + 0.006 * math.sin(x * 32 - y * 7)
        legs = kit.outline_slab("WorkTrousers", outline, 0.026, 0.006)
        kit.crumple(legs, folds, 0.012, 0.08, 6.0)
        kit.assign(legs, canvas)
        kit.soften(legs, 4, 1)
        legs = kit.bake(legs)
        waist = kit.outline_slab("Waist", [(-0.212, 0.395), (0.212, 0.395), (0.212, 0.455), (-0.212, 0.455)], 0.036, 0.005)
        kit.assign(waist, belt)
        parts = [legs, waist]
        buckle = kit.box("Buckle", (0.05, 0.048, 0.006), 0.004, 3, (0.0, 0.425, 0.04))
        kit.assign(buckle, kit.brass("WorkBuckle", 0.35, 150.0))
        parts.append(buckle)
        silver = tape_mat()
        for side in (-1.0, 1.0):
            def at(across, y):
                # Down the middle of the leg, which leans out.
                return (side * (0.128 - 0.075 * (y + 0.05)) + across, y)
            parts.append(laid_on(legs, "Knee", [at(-0.06, -0.24), at(0.06, -0.24), at(0.06, -0.08), at(-0.06, -0.08)], knee_mat))
            for y in (-0.41, -0.34):
                parts.append(laid_on(legs, "LegTape", [at(-0.079, y), at(0.079, y), at(0.079, y + 0.036), at(-0.079, y + 0.036)], silver, 0.0025))
        return _pivot("DagboreTrousersPivot", parts, -10), dict(azimuth=0, elevation=60)

    def pit_boots(paths):
        hide = kit.leather("PitHide", (0.05, 0.026, 0.012), (0.17, 0.1, 0.055), 0.5, 0.25)
        rubber = kit.leather("PitSole", (0.012, 0.011, 0.01), (0.04, 0.036, 0.032), 0.75, 0.2)
        nail = kit.rust_metal("PitNail", (0.5, 0.48, 0.45), 0.3, 300.0, 0.35)
        lace = kit.Mat("PitLace").set(Base_Color=(0.45, 0.13, 0.015, 1), Roughness=0.8).mat
        cap_mat = kit.rust_metal("ToeCap", (0.46, 0.45, 0.43), 0.2, 45.0, 0.26)
        parts = []
        for name, turn, at in (("PitA", -28.0, (0.0, 0.075, 0.036)), ("PitB", -46.0, (0.025, -0.075, 0.036))):
            pivot, mine = kit.make_boot(name, hide, rubber, nail, lace)
            # The steel over the toes, outside the hide where it can be seen.
            cap = kit.blob(name + "Cap", [((0.098, 0.0, 0.03), (0.0445, 0.0425, 0.0285)), ((0.07, 0.0, 0.034), (0.03, 0.0445, 0.034))], 0.002)
            keep = kit.box(name + "Keep", (0.12, 0.2, 0.2), 0.0, 1, (0.133, 0.0, 0.105))
            cut = cap.modifiers.new("Cut", "BOOLEAN")
            cut.operation = "INTERSECT"
            cut.object = keep
            cut.solver = "EXACT"
            bpy.context.view_layer.update()
            cap = kit.bake(cap)
            bpy.data.objects.remove(keep)
            kit.assign(cap, cap_mat)
            cap.parent = pivot
            pivot.location = at
            pivot.rotation_euler = (0, 0, math.radians(turn))
            parts += mine + [cap]
        return parts, dict(azimuth=-10, elevation=34)

    def foreman_coat(paths):
        return dagbore_jacket(paths, BLACK, BRONZE)

    def foundry_gauntlets(paths):
        """The rigger's gloves, in silvered hide with orange palms."""
        shades = {"Hide": ((0.13, 0.13, 0.128), (0.3, 0.3, 0.29)), "Palm": ORANGE[::-1]}
        silvered = type("Silvered", (), {k: staticmethod(v) if callable(v) else v for k, v in vars(kit).items() if not k.startswith("__")})
        silvered.leather = staticmethod(lambda name, base, scuff, rough=0.5, wear=0.5: kit.leather(name, *shades[name], rough * 0.6, wear))
        return armour.builders(silvered)["work_gloves"](paths)

    return {"dagbore_jacket": dagbore_jacket, "dagbore_trousers": dagbore_trousers, "pit_boots": pit_boots,
            "foreman_coat": foreman_coat, "foundry_gauntlets": foundry_gauntlets}


def tinted(builder, tint):
    """The same thing in different metal, as Weapons.RETINTED does in the game."""
    def build(paths):
        parts, view = builder(paths)
        for mat in {slot.material for part in parts for slot in part.material_slots if slot.material}:
            nt = mat.node_tree
            for bsdf in [n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"]:
                socket = bsdf.inputs["Base Color"]
                mix = nt.nodes.new("ShaderNodeVectorMath")
                mix.operation = "MULTIPLY"
                mix.inputs[1].default_value = tint
                if socket.is_linked:
                    nt.links.new(socket.links[0].from_socket, mix.inputs[0])
                else:
                    mix.inputs[0].default_value = tuple(socket.default_value)[:3]
                nt.links.new(mix.outputs[0], socket)
        return parts, view
    return build
