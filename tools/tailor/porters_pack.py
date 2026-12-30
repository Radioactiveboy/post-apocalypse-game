#!/usr/bin/env python3
"""Exports the porter's pack that's worn on the back (GearVisuals), from the
same shapes as its icon (tools/ui/item_icons/tailor.py), to
assets/tailor/porters_pack.glb. Its materials are only names: TailorTrim
gives it cloth.

    python3 tools/tailor/porters_pack.py      (needs bpy)
"""

import os
import sys

import bpy

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "ui", "item_icons"))
import render  # noqa: E402
import shop_textures  # noqa: E402

OUT = os.path.join(ROOT, "assets", "tailor", "porters_pack.glb")
# How many of its faces each part keeps.
KEEP = {"PackCanvas": 0.045, "PackRoll": 0.4, "PackStrap": 0.2, "PackBuckle": 0.06, "PackPatch": 1.0}


def main() -> None:
	render.reset()
	paths = render.textures.make_all(render.TEX)
	paths.update(shop_textures.make_all(render.TEX))
	parts, _ = render.BUILDERS["porters_pack"](paths)
	scene = bpy.context.scene
	for part in parts:
		part.parent = None
	bpy.context.view_layer.update()
	graph = bpy.context.evaluated_depsgraph_get()
	groups = {}
	for part in parts:
		mesh = bpy.data.meshes.new_from_object(part.evaluated_get(graph))
		mesh.transform(part.matrix_world)
		name = part.data.materials[0].name
		groups.setdefault(name, []).append(bpy.data.objects.new(name, mesh))
	for obj in list(scene.collection.all_objects):
		bpy.data.objects.remove(obj)
	total = 0
	for name, objects in groups.items():
		for obj in objects:
			scene.collection.objects.link(obj)
		bpy.ops.object.select_all(action="DESELECT")
		for obj in objects:
			obj.select_set(True)
		bpy.context.view_layer.objects.active = objects[0]
		if len(objects) > 1:
			bpy.ops.object.join()
		joined = bpy.context.view_layer.objects.active
		plain = bpy.data.materials.new("Plain")
		joined.data.materials.clear()
		joined.data.materials.append(plain)
		plain.name = name + "Game"
		mod = joined.modifiers.new("Fewer", "DECIMATE")
		mod.ratio = KEEP[name]
		bpy.ops.object.modifier_apply(modifier="Fewer")
		bpy.ops.object.shade_smooth()
		total += sum(len(p.vertices) - 2 for p in joined.data.polygons)
	bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_texcoords=False, export_animations=False)
	print(total, "triangles,", os.path.getsize(OUT) // 1024, "KB")


if __name__ == "__main__":
	main()
