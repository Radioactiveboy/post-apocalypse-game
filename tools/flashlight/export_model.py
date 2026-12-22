"""Exports assets/flashlight/flashlight.glb: the flashlight and a pair of
batteries as in-game meshes, named by item id, from the same models as their
icons (tools/ui/item_icons/flashlight.py), textures baked like the weapons'.

    /tmp/bpyvenv/bin/python tools/flashlight/export_model.py
"""

from __future__ import annotations

import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "ui", "item_icons"))
sys.path.insert(0, os.path.join(ROOT, "tools", "weapons"))
import export_models  # noqa: E402
import flashlight  # noqa: E402
import render  # noqa: E402

OUT = os.path.join(ROOT, "assets", "flashlight", "flashlight.glb")
## It's small and seen from a few metres off: fewer faces than the icon.
DECIMATE = 0.22


def main() -> None:
    render.reset()
    bpy.context.scene.cycles.samples = 16
    done = []
    for item, build in flashlight.builders(render).items():
        before = set(bpy.data.objects)
        build({}, lit=False)
        bpy.context.view_layer.update()
        parts = [o for o in set(bpy.data.objects) - before if o.type in ("MESH", "CURVE")]
        for part in parts:
            if len(part.data.polygons) > 300 and part.name.split(".")[0] != "Skin":
                mod = part.modifiers.new("Fewer", "DECIMATE")
                mod.ratio = DECIMATE
        # The label needs its own UVs, which join() replaces, so bake it out of
        # a copy kept under another name.
        for part in parts:
            if part.data.uv_layers:
                part.data.uv_layers[0].name = "UVMap"
        obj = join_keeping_label(item, parts)
        export_models.bake_weapon(item, obj)
        obj.hide_render = True
        done.append(obj)
        print("baked", item, len(obj.data.polygons), "faces")
    bpy.ops.object.select_all(action="DESELECT")
    for obj in done:
        obj.hide_render = False
        obj.select_set(True)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True, export_yup=True,
        export_image_format="JPEG", export_jpeg_quality=88, export_materials="EXPORT")
    print("EXPORTED", OUT)


def join_keeping_label(name: str, parts):
    """Like export_models.join(), but the printed label still reads its own UVs
    ("Label") while everything bakes into a fresh unwrap ("UVMap")."""
    meshes = []
    for part in parts:
        obj = export_models.to_mesh(part)
        if obj.data.uv_layers:
            obj.data.uv_layers[0].name = "Label"
        else:
            obj.data.uv_layers.new(name="Label")
        meshes.append(obj)
    for mat in bpy.data.materials:
        if mat.name.startswith("CellLabel"):
            nt = mat.node_tree
            uv = nt.nodes.new("ShaderNodeUVMap")
            uv.uv_map = "Label"
            for n in nt.nodes:
                if n.type == "TEX_IMAGE":
                    nt.links.new(uv.outputs["UV"], n.inputs["Vector"])
    bpy.ops.object.select_all(action="DESELECT")
    for m in meshes:
        m.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = name
    obj.data.name = name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    fresh = obj.data.uv_layers.new(name="UVMap")
    obj.data.uv_layers.active = fresh
    fresh.active_render = True
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.01)
    bpy.ops.object.mode_set(mode="OBJECT")
    # Everything but the label is done with its old UVs once baked.
    return obj


if __name__ == "__main__":
    main()
