"""Exports the NPC wardrobe: a full (uncut) body and every clothing item in
wardrobe.json, fitted to the survivor and skinned to its rig, as one .glb, plus
wardrobe_hides.json (the body vertices each item covers).
Run extract_faces.py -- OUT --wardrobe wardrobe.json first, then:
/tmp/bpyvenv/bin/python wardrobe.py -- OUT/wardrobe.blend wardrobe.json OUT/wardrobe.glb OUT/wardrobe_hides.json TEX_DIR [nobody]"""
import os, sys, json, subprocess
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import common, bpy  # noqa: E401

src, cfg_path, out_glb, out_hides, tex_dir = sys.argv[sys.argv.index("--") + 1:][:5]
WITHOUT_BODY = "nobody" in sys.argv  # only the items, when the body's in wardrobe.glb already
items = json.load(open(cfg_path))["items"]
os.makedirs(tex_dir, exist_ok=True)
HERE = os.path.dirname(os.path.abspath(__file__))

bpy.ops.wm.open_mainfile(filepath=src)
arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
body = next(o for o in bpy.data.objects if o.name.endswith(".body"))
keep = {body, arm}
for o in list(bpy.data.objects):
    suffix = o.name.split(".", 1)[-1]
    if o.type == 'MESH' and suffix in items:
        keep.add(o)
    elif o not in keep:
        bpy.data.objects.remove(o, do_unlink=True)

# Body vertices each item covers (MPFB's delete groups), then drop the masks:
# the game cuts the body per outfit.
hides = {}
for item in items:
    g = body.vertex_groups.get("Delete." + item)
    if g is None:
        hides[item] = []
        continue
    hides[item] = [v.index for v in body.data.vertices if any(e.group == g.index and e.weight > 0.5 for e in v.groups)]
# Many items ship without a delete group, and the groups miss spots, so also
# hide every body vertex whose outward normal runs into the item within 5 cm.
from mathutils.bvhtree import BVHTree
from mathutils import Vector
dg = bpy.context.evaluated_depsgraph_get()
key = body.shape_key_add(name="fitnow", from_mix=True)
bco = [Vector(d.co) for d in key.data]
body.shape_key_remove(key)
body.data.update()
bnorm = [v.normal.copy() for v in body.data.vertices]
for o in keep:
    item = o.name.split(".", 1)[-1]
    if o.type != 'MESH' or item not in items or items[item]["slot"] in ("beard", "hair"):
        continue
    tree = BVHTree.FromObject(o, dg)
    covered = set(hides[item])
    for i, (p, nrm) in enumerate(zip(bco, bnorm)):
        if nrm.length < 0.5:
            continue
        hit = tree.ray_cast(p + nrm * 0.001, nrm, 0.05)
        if hit[0] is not None:
            covered.add(i)
    hides[item] = sorted(covered)
for m in list(body.modifiers):
    # Keep the helper-geometry mask; drop the per-item delete masks.
    if m.type == 'MASK' and m.vertex_group.startswith("Delete."):
        body.modifiers.remove(m)
    elif m.type == 'MASK':
        print("KEEP MASK", m.name, m.vertex_group)
body.name = "survivor.npcbody"
json.dump(hides, open(out_hides, "w"))
print("HIDES", {k: len(v) for k, v in hides.items()})

# Materials: plain Principled + one weathered 1K diffuse (glTF-friendly).
for o in keep:
    if o.type != 'MESH':
        continue
    item = o.name.split(".", 1)[-1]
    spec = items.get(item, {})
    for slot in o.material_slots:
        mat = slot.material
        if mat is None or mat.get("_done"):
            continue
        mat["_done"] = True
        nt = mat.node_tree
        bsdf = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
        diffuse = next((n for n in nt.nodes if n.type == 'TEX_IMAGE' and n.name.lower().startswith("diffuse")), None)
        keep_name = diffuse.name if diffuse else None
        for n in list(nt.nodes):
            if n.type == 'TEX_IMAGE' and n.name != keep_name:
                nt.nodes.remove(n)
            elif n.name in ("aoMix", "diffuseIntensity", "AlphaMapTexture") or n.type == 'NORMAL_MAP':
                nt.nodes.remove(n)
        # Removing nodes can leave old Python references dangling; look again.
        bsdf = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
        diffuse = nt.nodes.get(keep_name) if keep_name else None
        has_alpha = False
        if diffuse and o is not body:
            path = bpy.path.abspath(diffuse.image.filepath)
            dst = os.path.join(tex_dir, item)
            ramp = 0.3 if spec.get("slot") in ("top", "full", "legs") else 0.0
            res = subprocess.run(["python3", os.path.join(HERE, "wardrobe_tex.py"), path, dst, json.dumps(spec.get("tone")),
                                  str(spec.get("grime", 0.5)), str(ramp), "cutout" if spec.get("alpha") else spec.get("slot", "")], capture_output=True, text=True, check=True)
            has_alpha = res.stdout.strip() == "alpha"
            diffuse.image = bpy.data.images.load(dst + (".png" if has_alpha else ".jpg"))
            nt.links.new(diffuse.outputs["Color"], bsdf.inputs["Base Color"])
        elif diffuse:
            diffuse.image.scale(512, 512)  # the game swaps in its own skin textures
            nt.links.new(diffuse.outputs["Color"], bsdf.inputs["Base Color"])
        for l in list(bsdf.inputs["Alpha"].links):
            nt.links.remove(l)
        bsdf.inputs["Alpha"].default_value = 1.0
        if has_alpha:
            nt.links.new(diffuse.outputs["Alpha"], bsdf.inputs["Alpha"])
        for l in list(bsdf.inputs["Normal"].links):
            nt.links.remove(l)
        bsdf.inputs["Roughness"].default_value = 0.6 if "helmet" in item else 0.85
        bsdf.inputs["Metallic"].default_value = 0.0
    # Heavy meshes (helmets, some boots) are cut down for the game.
    n = len(o.data.vertices)
    if o is not body and n > 6000:
        d = o.modifiers.new("Decimate", 'DECIMATE')
        d.ratio = 5000 / n
        print("DECIMATE", item, n)

if WITHOUT_BODY:
    bpy.data.objects.remove(body, do_unlink=True)
for o in bpy.data.objects:
    o.select_set(True)
bpy.ops.export_scene.gltf(filepath=out_glb, export_format='GLB', export_apply=True, export_animations=False,
    export_morph=False, export_skins=True, export_yup=True, export_image_format='AUTO')
print("EXPORTED", os.path.getsize(out_glb))
