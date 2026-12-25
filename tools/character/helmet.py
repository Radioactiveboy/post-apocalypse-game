"""Exports assets/characters/helmet/miners_helmet.glb: the miner's helmet as
worn, from the same model as its icon (tools/ui/item_icons/armour.py), with
its textures baked like the weapons'.

    /tmp/bpyvenv/bin/python tools/character/helmet.py
"""

from __future__ import annotations

import os
import sys

import bpy

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "ui", "item_icons"))
sys.path.insert(0, os.path.join(ROOT, "tools", "weapons"))
import armour  # noqa: E402
import export_models  # noqa: E402
import render  # noqa: E402

OUT = os.path.join(ROOT, "assets", "characters", "helmet", "miners_helmet.glb")
DECIMATE = 0.3


def main() -> None:
    render.reset()
    bpy.context.scene.cycles.samples = 16
    parts, _ = armour.builders(render)["miners_helmet"]({}, posed=False)
    for part in parts:
        if part.type == "MESH" and len(part.data.polygons) > 300:
            mod = part.modifiers.new("Fewer", "DECIMATE")
            mod.ratio = DECIMATE
    bpy.context.view_layer.update()
    obj = export_models.join("miners_helmet", parts)
    export_models.bake_weapon("miners_helmet", obj)
    print("baked", len(obj.data.polygons), "faces")
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True, export_yup=True,
        export_image_format="JPEG", export_jpeg_quality=88, export_materials="EXPORT")
    print("EXPORTED", OUT)


if __name__ == "__main__":
    main()
