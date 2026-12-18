import bpy, os, sys
args = sys.argv[sys.argv.index("--")+1:]
src, out_blend, out_glb, UAL = args
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
bpy.ops.wm.open_mainfile(filepath=src)
T = "/tmp/character-build/tex/"
TEX = {"shirt-knit": T + "survivor_sweater_diffuse.png",
       "PantsViking": T + "survivor_pants_diffuse.png",
       "BootsViking": T + "survivor_boots_diffuse.png",
       "tex2": T + "survivor_wraps_diffuse.png",
       "middleage_lightskinned_male_diffuse": T + "survivor_skin_diffuse.png",
       "brown_eye": T + "survivor_eye.png"}
ALPHA_PARTS = ("short02", "eyebrow", "eyelashes", "fisherman_sweater", "viking_pants")

# --- Materials: plain Principled BSDF with direct texture links (exports cleanly to glTF).
for mat in bpy.data.materials:
    nt = mat.node_tree
    bsdf = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
    diffuse = next((n for n in nt.nodes if n.type == 'TEX_IMAGE' and n.name.lower().startswith("diffuse")), None)
    if diffuse:
        key = bpy.path.basename(diffuse.image.filepath).rsplit(".", 1)[0]
        if key in TEX:
            img = bpy.data.images.load(TEX[key]); diffuse.image = img
        nt.links.new(diffuse.outputs["Color"], bsdf.inputs["Base Color"])
    for n in list(nt.nodes):
        if n.name in ("aoMix", "diffuseIntensity", "AlphaMapTexture"):
            nt.nodes.remove(n)
    alpha_in = bsdf.inputs["Alpha"]
    if any(p in mat.name for p in ALPHA_PARTS) and diffuse:
        nt.links.new(diffuse.outputs["Alpha"], alpha_in)
    else:
        for l in list(alpha_in.links): nt.links.remove(l)
        alpha_in.default_value = 1.0
    bsdf.inputs["Roughness"].default_value = 0.85 if "body" not in mat.name else 0.55
    if "high-poly" in mat.name:
        bsdf.inputs["Roughness"].default_value = 0.12  # wet, glossy eyes
    bsdf.inputs["Metallic"].default_value = 0.0
    # Clothing detail maps at 1K are plenty at game distance and keep the
    # web download down.
    for n in nt.nodes:
        if n.type == 'TEX_IMAGE' and n.image and n.image.size[0] > 1024 and mat.name.split(".", 1)[1] not in ("body", "short02", "teeth_base"):
            n.image.scale(1024, 1024)

# --- Rags: tear the jumper's hem and cut its sleeves off raggedly below the
# elbow, through the texture's alpha (the body underneath is kept, so skin
# shows through). Positions are baked from the mesh into texture space first.
import numpy as np
def tatter(obj, keep, res=512):
    mat = obj.active_material
    tex = next(n for n in mat.node_tree.nodes if n.type == 'TEX_IMAGE' and n.name.lower().startswith("diffuse"))
    img = tex.image
    w, h = img.size
    pos = np.full((res, res, 3), np.nan, np.float32)
    me = obj.data
    me.calc_loop_triangles()
    uv = me.uv_layers.active.data
    for tri in me.loop_triangles:
        p = np.array([me.vertices[v].co for v in tri.vertices], np.float32)
        t = np.array([uv[l].uv for l in tri.loops], np.float32) * res
        t[:, 1] = res - t[:, 1]
        x0, y0 = np.floor(t.min(0)).astype(int).clip(0, res - 1)
        x1, y1 = np.ceil(t.max(0)).astype(int).clip(0, res - 1)
        ys, xs = np.mgrid[y0:y1 + 1, x0:x1 + 1]
        q = np.stack([xs + 0.5, ys + 0.5], -1)
        a, b, c = t
        den = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(den) < 1e-9:
            continue
        l0 = ((b[1] - c[1]) * (q[..., 0] - c[0]) + (c[0] - b[0]) * (q[..., 1] - c[1])) / den
        l1 = ((c[1] - a[1]) * (q[..., 0] - c[0]) + (a[0] - c[0]) * (q[..., 1] - c[1])) / den
        l2 = 1 - l0 - l1
        inside = (l0 >= -0.02) & (l1 >= -0.02) & (l2 >= -0.02)
        val = l0[..., None] * p[0] + l1[..., None] * p[1] + l2[..., None] * p[2]
        pos[ys[inside], xs[inside]] = val[inside]
    # Upsample to the texture size, filling gaps with the nearest baked value.
    from PIL import Image
    chans = []
    for k in range(3):
        ch = pos[..., k]
        filled = np.where(np.isnan(ch), np.nanmean(ch), ch)
        chans.append(np.asarray(Image.fromarray(filled).resize((w, h), Image.BILINEAR)))
    full = np.stack(chans, -1)
    rng = np.random.default_rng(11)
    def nz(scales):
        o = np.zeros((h, w), np.float32)
        for sc, wt in scales:
            o += np.asarray(Image.fromarray(rng.random((sc, sc)).astype(np.float32)).resize((w, h), Image.BICUBIC)) * wt
        return o
    ragged = nz(((12, .55), (48, .3), (400, .15)))
    cut = keep(full, ragged)  # True where the cloth stays
    px = np.array(img.pixels[:], np.float32).reshape(h, w, 4)[::-1]
    px[..., 3] = np.minimum(px[..., 3], cut.astype(np.float32))
    out_path = T + obj.name.split(".", 1)[1] + "_tattered.png"
    rag = Image.fromarray((px.clip(0, 1) * 255).astype(np.uint8), "RGBA")
    rag.resize((min(w, 1024), min(h, 1024)), Image.LANCZOS).save(out_path)  # PNG keeps alpha; 1K keeps it small
    tex.image = bpy.data.images.load(out_path)
    mat.node_tree.links.new(tex.outputs["Alpha"], next(n for n in mat.node_tree.nodes if n.type == 'BSDF_PRINCIPLED').inputs["Alpha"])

sweater = next(o for o in bpy.data.objects if o.name.endswith("fisherman_sweater"))
hem = min(v.co.z for v in sweater.data.vertices)
tatter(sweater, lambda p, n: (p[..., 2] > hem - 0.01 + n * 0.05) & (np.abs(p[..., 0]) < 0.47 - n * 0.07))

# --- Eyes: MPFB's eye mesh has a cornea shell whose texture area is
# transparent. glTF can't keep that cheaply, so the shell would render as a pale
# film over the iris. Drop the cornea faces and make the eyeball itself glossy.
eyes = next(o for o in bpy.data.objects if o.name.endswith("high-poly"))
uv = eyes.data.uv_layers.active.data
img = next(n.image for n in eyes.active_material.node_tree.nodes if n.type == 'TEX_IMAGE')
w, h = img.size
px = img.pixels[:]
def alpha_at(u, v):
    x = min(w - 1, max(0, int(u * w))); y = min(h - 1, max(0, int(v * h)))
    return px[(y * w + x) * 4 + 3]
import bmesh
bm = bmesh.new(); bm.from_mesh(eyes.data)
layer = bm.loops.layers.uv.active
cornea = [f for f in bm.faces if sum(alpha_at(*l[layer].uv) for l in f.loops) / len(f.loops) < 0.5]
bmesh.ops.delete(bm, geom=cornea, context='FACES')
bm.to_mesh(eyes.data); bm.free()
print("EYES: removed", len(cornea), "cornea faces")

# --- Animations: Quaternius' Universal Animation Library, retargeted.
import retarget
FPS = 30
bpy.context.scene.render.fps = FPS
arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
src = retarget.import_source(UAL)
# UAL's jog pumps its arms hard and leans in; calm it to a steadier run.
# {bone prefix: (share of swing kept, share of average pose eased back to rest)}
CALM_RUN = {
    "clavicle": (0.5, 0.4), "upperarm": (0.55, 0.35), "lowerarm": (0.65, 0.4), "hand": (0.7, 0.0),
    "spine": (0.7, 0.5), "neck": (0.6, 0.5), "head": (0.5, 0.5), "pelvis": (0.75, 0.3),
    "thigh": (0.85, 0.0), "calf": (0.75, 0.2), "pelvis_bob": (0.65, 0.0),
}
CLIPS = [  # (UAL clip, our name, loops[, {bone: degrees to tilt up}[, soften]])
    ("Idle_Loop", "Idle", True, {"neck_01": 4, "head": 10}),  # UAL's idle looks at the floor
    ("Walk_Loop", "Walk", True),
    ("Jog_Fwd_Loop", "Run", True, None, CALM_RUN),
    ("Sprint_Loop", "Sprint", True),
    ("Jump_Start", "Jump_Start", False),
    ("Jump_Loop", "Jump", True),
    ("Jump_Land", "Jump_Land", False),
    ("Crouch_Idle_Loop", "Crouch_Loop", True),
    ("Crouch_Fwd_Loop", "Crouch_Walk", True),
    ("PickUp_Table", "Pick_Up", False),
    ("Interact", "Interact", False),
    ("Roll", "Roll", False),
    ("Hit_Chest", "Hit", False),
    ("Death01", "Death", False),
]
ours = [retarget.retarget(arm, src, *clip) for clip in CLIPS]
bpy.data.objects.remove(src, do_unlink=True)
for act in list(bpy.data.actions):
    if act not in ours:
        bpy.data.actions.remove(act)
retarget._set_action(arm, bpy.data.actions["Idle"])
bpy.context.scene.frame_set(1)
bpy.ops.wm.save_as_mainfile(filepath=out_blend)

# --- Export
for o in bpy.data.objects: o.select_set(True)
bpy.ops.export_scene.gltf(filepath=out_glb, export_format='GLB', export_apply=True,
    export_animations=True, export_animation_mode='ACTIONS', export_force_sampling=True,
    export_morph=False, export_skins=True, export_yup=True, export_image_format='JPEG',
    export_jpeg_quality=88)
print("EXPORTED")
