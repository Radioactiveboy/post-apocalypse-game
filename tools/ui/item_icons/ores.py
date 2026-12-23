"""What comes out of the walls of Deep Shaft 7: iron, copper and silver ore,
and the metals nobody has a use for yet, veyrite, ossium and lachrym (see
render.py).

builders(kit) takes the render module for its shapes and materials.
"""

from __future__ import annotations

import math
import random

import bmesh
import bpy
from mathutils import Vector, noise


def _lump(name: str, radius: float, seed: int, detail: int = 4, squash=(1.0, 0.85, 0.8), rough: float = 0.35, facets: int = 14):
    """A broken stone: a ball cut by random planes, then roughened."""
    rng = random.Random(seed)
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=detail, radius=1.0)
    planes = []
    for _ in range(facets):
        way = Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1))).normalized()
        planes.append((way, rng.uniform(0.62, 0.9)))
    for v in bm.verts:
        for way, at in planes:
            over = v.co.dot(way) - at
            if over > 0:
                v.co -= way * over
        v.co += v.co.normalized() * noise.noise(v.co * 3.1 + Vector((seed, 0, 0))) * 0.1 * rough
        v.co = Vector((v.co.x * squash[0], v.co.y * squash[1], v.co.z * squash[2])) * radius
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def _crystal(name: str, radius: float, length: float, at, way, sides: int = 6):
    """A six-sided spar with a slanted point, growing out along `way`."""
    mesh = bpy.data.meshes.new(name)
    rows = [(0.0, 0.85), (0.72, 1.0), (1.0, 0.0)]
    verts, faces = [], []
    for z, r in rows[:2]:
        for k in range(sides):
            a = math.tau * k / sides
            verts.append((math.cos(a) * radius * r, math.sin(a) * radius * r, z * length + (0.18 * length * math.cos(a) if z > 0.5 else 0.0)))
    verts.append((radius * 0.25, 0.0, length * 1.12))
    for k in range(sides):
        n = (k + 1) % sides
        faces.append((k, n, sides + n, sides + k))
        faces.append((sides + k, sides + n, 2 * sides))
    mesh.from_pydata(verts, [], faces)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.location = Vector(at)
    obj.rotation_euler = Vector(way).to_track_quat("Z", "Y").to_euler()
    return obj


def builders(kit) -> dict:
    Mat, assign = kit.Mat, kit.assign

    def stone(tint):
        return Mat("Stone").set(Base_Color=(*tint, 1), Roughness=0.92).mat

    def studded(seed, rock_tint, metal, count, size):
        """Rock with metal showing through it in nuggets."""
        def build(_paths):
            rng = random.Random(seed)
            body = _lump("Rock", 0.05, seed)
            assign(body, stone(rock_tint))
            parts = [body]
            shiny = metal()
            for i in range(count):
                way = Vector((rng.uniform(-1, 1), rng.uniform(-1.2, 0.2), rng.uniform(-0.4, 1.0))).normalized()
                spot = Vector((way.x * 0.041, way.y * 0.035, way.z * 0.033))
                bit = _lump(f"Nugget{i}", size * rng.uniform(0.55, 1.3), seed + i * 7 + 1, 3, (1.0, 0.8, 1.0), 0.8, 9)
                bit.location = spot
                assign(bit, shiny)
                parts.append(bit)
            return parts, dict(azimuth=-18, elevation=24)
        return build

    def iron():
        return Mat("Iron").set(Base_Color=(0.24, 0.085, 0.045, 1), Metallic=0.7, Roughness=0.45).mat

    def copper():
        return Mat("Copper").set(Base_Color=(0.85, 0.32, 0.12, 1), Metallic=1.0, Roughness=0.28).mat

    def silver():
        return Mat("Silver").set(Base_Color=(0.85, 0.86, 0.9, 1), Metallic=1.0, Roughness=0.2).mat


    def lit(name, tint, strength, **more):
        return lambda: Mat(name).set(Base_Color=(*tint, 1), Emission_Color=(*tint, 1), Emission_Strength=strength, **more).mat

    def build_veyrite(_paths):
        rng = random.Random(41)
        body = _lump("Rock", 0.034, 41, squash=(1.25, 1.0, 0.6))
        assign(body, stone((0.05, 0.06, 0.065)))
        parts = [body]
        glassy = lit("Veyrite", (0.05, 0.75, 0.62), 0.9, Metallic=0.6, Roughness=0.12)()
        for i in range(9):
            lean = Vector((rng.uniform(-0.75, 0.75), rng.uniform(-0.6, 0.35), 1.0)).normalized()
            spar = _crystal(f"Spar{i}", rng.uniform(0.006, 0.0115), rng.uniform(0.035, 0.075), (lean.x * 0.026, lean.y * 0.02, 0.008), lean)
            assign(spar, glassy)
            parts.append(spar)
        return parts, dict(azimuth=-20, elevation=18)

    def build_ossium(_paths):
        # Bone-white, grown in knuckles.
        rng = random.Random(77)
        pale = Mat("Ossium").set(Base_Color=(0.83, 0.77, 0.63, 1), Metallic=0.55, Roughness=0.33).mat
        parts = []
        at = Vector((-0.045, 0.0, 0.0))
        for i in range(7):
            size = rng.uniform(0.014, 0.022) * (1.25 if i in (0, 6) else 0.9)
            knob = _lump(f"Knuckle{i}", size, 77 + i, 4, (1.15, 1.0, 1.0), 0.9, 5)
            knob.location = at
            assign(knob, pale)
            parts.append(knob)
            at = at + Vector((0.015, rng.uniform(-0.005, 0.005), rng.uniform(-0.008, 0.012)))
        for i in range(3):
            spur = _crystal(f"Spur{i}", 0.006, 0.032, (-0.02 + i * 0.02, -0.004, 0.012 + i * 0.004), (rng.uniform(-0.4, 0.4), -0.3, 1.0), 7)
            assign(spur, pale)
            parts.append(spur)
        return parts, dict(azimuth=-15, elevation=30)

    def build_lachrym(_paths):
        # Beads of violet metal that never quite set, in a cup of black rock.
        rng = random.Random(13)
        cup = _lump("Rock", 0.045, 13, squash=(1.2, 1.0, 0.5))
        assign(cup, stone((0.035, 0.03, 0.04)))
        parts = [cup]
        wet = lit("Lachrym", (0.36, 0.09, 0.8), 0.35, Metallic=1.0, Roughness=0.04)()
        for i in range(13):
            a, r = rng.uniform(0, math.tau), rng.uniform(0.0, 0.03)
            size = rng.uniform(0.005, 0.0155)
            bpy.ops.mesh.primitive_uv_sphere_add(segments=40, ring_count=20, radius=size, location=(math.cos(a) * r, math.sin(a) * r * 0.8, 0.018 + size * 0.6))
            bead = bpy.context.active_object
            bpy.ops.object.shade_smooth()
            assign(bead, wet)
            parts.append(bead)
        return parts, dict(azimuth=-12, elevation=34)

    return {
        "iron_ore": studded(5, (0.13, 0.075, 0.055), iron, 9, 0.016),
        "copper_ore": studded(8, (0.07, 0.085, 0.07), copper, 10, 0.014),
        "silver_ore": studded(21, (0.045, 0.045, 0.055), silver, 9, 0.013),
        "veyrite": build_veyrite,
        "ossium": build_ossium,
        "lachrym": build_lachrym,
    }
