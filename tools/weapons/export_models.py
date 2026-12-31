"""Exports assets/weapons/weapons.glb: one mesh per melee weapon, in its grip
frame (see models.py), named by item id.

    /tmp/bpyvenv/bin/python tools/weapons/export_models.py

The node materials the icons use can't go into glTF, so each weapon is joined
into one mesh, unwrapped, and its base colour, roughness and metalness baked
into two small textures (colour, and occlusion/roughness/metal) with Cycles.
"""

from __future__ import annotations

import os
import sys

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "tools", "ui", "item_icons"))
sys.path.insert(0, HERE)
import render  # noqa: E402
import shop_textures  # noqa: E402
import textures  # noqa: E402
import models  # noqa: E402

OUT = os.path.join(ROOT, "assets", "weapons", "weapons.glb")
TEX = "/tmp/item-tex"
BAKE = os.environ.get("BAKE_DIR", "/tmp/weapon-bake")
## Texels per side; the long weapons get more so the shaft isn't blurred.
SIZE = {"scaffold_pole": 1024, "nail_bat": 1024}
DEFAULT_SIZE = 512


def to_mesh(obj):
    """Applies modifiers, and turns curves (wires, nails) into meshes."""
    obj = render.bake(obj)
    obj.matrix_world = obj.matrix_world.copy()
    return obj


def join(name: str, parts):
    meshes = [to_mesh(p) for p in parts]
    bpy.ops.object.select_all(action="DESELECT")
    for m in meshes:
        m.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = name
    obj.data.name = name
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    for uv in list(obj.data.uv_layers):
        obj.data.uv_layers.remove(uv)
    obj.data.uv_layers.new(name="UVMap")
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=0.01)
    bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def bake_input(obj, socket_name: str, image, fallback) -> None:
    """Bakes what feeds each material's Principled `socket_name` into `image`
    by routing it through an emission shader."""
    restore = []
    for slot in obj.material_slots:
        nt = slot.material.node_tree
        bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        out = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
        emit = nt.nodes.new("ShaderNodeEmission")
        sock = bsdf.inputs[socket_name]
        if sock.is_linked:
            nt.links.new(sock.links[0].from_socket, emit.inputs["Color"])
        else:
            value = sock.default_value
            emit.inputs["Color"].default_value = tuple(value) if hasattr(value, "__len__") else (value, value, value, 1.0)
        old = out.inputs["Surface"].links[0].from_socket
        nt.links.new(emit.outputs["Emission"], out.inputs["Surface"])
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = image
        nt.nodes.active = tex
        restore.append((nt, out, old, emit, tex))
    bpy.ops.object.bake(type="EMIT", margin=6, use_clear=True)
    for nt, out, old, emit, tex in restore:
        nt.links.new(old, out.inputs["Surface"])
        nt.nodes.remove(emit)
        nt.nodes.remove(tex)


def bake_weapon(weapon: str, obj) -> None:
    size = SIZE.get(weapon, DEFAULT_SIZE)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    colour = bpy.data.images.new(weapon + "_albedo", size, size)
    bake_input(obj, "Base Color", colour, (0.5, 0.5, 0.5, 1.0))
    rough = bpy.data.images.new(weapon + "_rough", size, size, is_data=True)
    bake_input(obj, "Roughness", rough, 0.5)
    metal = bpy.data.images.new(weapon + "_metal", size, size, is_data=True)
    bake_input(obj, "Metallic", metal, 0.0)
    # glTF wants roughness in green and metalness in blue of one texture.
    orm = bpy.data.images.new(weapon + "_orm", size, size, is_data=True)
    r = list(rough.pixels)
    m = list(metal.pixels)
    px = [0.0] * len(r)
    for i in range(0, len(r), 4):
        px[i] = 1.0
        px[i + 1] = r[i]
        px[i + 2] = m[i]
        px[i + 3] = 1.0
    orm.pixels = px
    os.makedirs(BAKE, exist_ok=True)
    for img in (colour, orm):
        img.filepath_raw = os.path.join(BAKE, img.name + ".png")
        img.file_format = "PNG"
        img.save()

    mat = bpy.data.materials.new(weapon)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tex_c = nt.nodes.new("ShaderNodeTexImage")
    tex_c.image = colour
    tex_o = nt.nodes.new("ShaderNodeTexImage")
    tex_o.image = orm
    sep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(tex_c.outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(tex_o.outputs["Color"], sep.inputs["Color"])
    nt.links.new(sep.outputs["Green"], bsdf.inputs["Roughness"])
    nt.links.new(sep.outputs["Blue"], bsdf.inputs["Metallic"])
    obj.data.materials.clear()
    obj.data.materials.append(mat)


def main() -> None:
    paths = textures.make_all(TEX)
    paths.update(shop_textures.make_all(TEX))
    render.reset()
    scene = bpy.context.scene
    scene.cycles.samples = 16
    scene.render.bake.margin = 6
    done = []
    for weapon in models.ORDER:
        before = set(bpy.data.objects)
        parts = models.build(weapon, paths)
        bpy.context.view_layer.update()
        # Builders may add helper objects; only meshes and curves are kept.
        parts = [o for o in set(bpy.data.objects) - before if o.type in ("MESH", "CURVE")]
        obj = join(weapon, parts)
        bake_weapon(weapon, obj)
        # Park it out of the way of the next one's bake.
        obj.hide_render = True
        done.append(obj)
        print("baked", weapon, len(obj.data.polygons), "faces")
    bpy.ops.object.select_all(action="DESELECT")
    for obj in done:
        obj.hide_render = False
        obj.select_set(True)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True, export_yup=True,
        export_image_format="JPEG", export_jpeg_quality=88, export_materials="EXPORT")
    print("EXPORTED", OUT)


if __name__ == "__main__":
    main()
