"""Renders the anatomical scan on the Mora-Doc's screen: real bones and, down
one side, the muscles over them, as a glowing see-through figure.

    pip install bpy==5.3.1 pillow numpy myo-sim mujoco
    python3 tools/morami/anatomy.py

The bones and muscle paths come from MyoSim's full-body musculoskeletal model
(https://github.com/MyoHub/myo_sim, Apache License 2.0).
"""

import math
import os

import bpy
import mujoco
import numpy as np
from myo_sim.build.compose import build_spec
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "signs", "morami_anatomy.png")
RAW = "/tmp/morami_anatomy.png"
SIZE = (640, 1280)
BONE = (0.5, 1.0, 0.86)
MUSCLE = (0.1, 0.85, 0.5)
HEART = (1.0, 0.3, 0.14)
# Muscle force per area of its cross-section (N per square metre).
TENSION = 6.0e5


def pose():
    """The model standing, arms held a little off the body."""
    model = build_spec("myofullbody").compile()
    data = mujoco.MjData(model)
    for side in "rl":
        for joint, angle in (("shoulder_elv_", 0.2), ("elbow_flexion_", 0.12), ("pro_sup_", -0.9)):
            data.qpos[model.joint(joint + side).qposadr[0]] = angle
    # Finds where the shoulder blades and collar bones go with that.
    for i in range(model.neq):
        if model.eq_type[i] != mujoco.mjtEq.mjEQ_JOINT or model.eq_obj2id[i] < 0:
            continue
        a, b = (model.jnt_qposadr[j] for j in (model.eq_obj1id[i], model.eq_obj2id[i]))
        x = data.qpos[b] - model.qpos0[b]
        data.qpos[a] = model.qpos0[a] + sum(c * x ** k for k, c in enumerate(model.eq_data[i][:5]))
    mujoco.mj_forward(model, data)
    return model, data


def material(name, colour, core, rim, power, alpha):
    """Glows more where the surface turns away, like an X-ray's edges."""
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    nt.nodes.clear()
    facing = nt.nodes.new("ShaderNodeLayerWeight")
    facing.inputs["Blend"].default_value = 0.5
    curve = nt.nodes.new("ShaderNodeMath")
    curve.operation = "POWER"
    curve.inputs[1].default_value = power
    span = nt.nodes.new("ShaderNodeMapRange")
    span.inputs["To Min"].default_value = core
    span.inputs["To Max"].default_value = rim
    glow = nt.nodes.new("ShaderNodeEmission")
    glow.inputs["Color"].default_value = (*colour, 1)
    clear = nt.nodes.new("ShaderNodeBsdfTransparent")
    mix = nt.nodes.new("ShaderNodeMixShader")
    cover = nt.nodes.new("ShaderNodeMapRange")
    cover.inputs["To Min"].default_value = alpha
    cover.inputs["To Max"].default_value = 1.0
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    link = nt.links.new
    link(facing.outputs["Facing"], curve.inputs[0])
    link(curve.outputs[0], span.inputs["Value"])
    link(curve.outputs[0], cover.inputs["Value"])
    link(span.outputs[0], glow.inputs["Strength"])
    link(cover.outputs[0], mix.inputs["Fac"])
    link(clear.outputs[0], mix.inputs[1])
    link(glow.outputs[0], mix.inputs[2])
    link(mix.outputs[0], out.inputs["Surface"])
    return mat


def add_mesh(name, verts, faces, mat):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(v) for v in verts], [], [tuple(int(i) for i in f) for f in faces])
    mesh.polygons.foreach_set("use_smooth", [True] * len(mesh.polygons))
    mesh.materials.append(mat)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)


def without_logo(verts, faces, skull):
    """The faces of the rib cage, less the project's badge on its breastbone."""
    _, point = np.unique(verts.round(5), axis=0, return_inverse=True)
    point = point.ravel()
    parent = list(range(point.max() + 1))

    def root(i):
        while parent[i] != i:
            parent[i] = parent[parent[i]]
            i = parent[i]
        return i
    for a, b, c in point[faces]:
        parent[root(a)] = root(b)
        parent[root(b)] = root(c)
    piece = np.array([root(i) for i in point])
    keep = np.ones(len(verts), bool)
    for k in np.unique(piece):
        part = verts[piece == k] - skull
        low, high = part.min(axis=0), part.max(axis=0)
        if low[0] > -0.085 and high[0] < 0.06 and low[2] > -0.375 and high[2] < -0.245 and high[1] < -0.05:
            keep[piece == k] = False
    return faces[keep[faces[:, 0]]]


def add_bones(model, data, mat):
    points = []
    for g in range(model.ngeom):
        if model.geom_type[g] != mujoco.mjtGeom.mjGEOM_MESH:
            continue
        m = model.geom_dataid[g]
        v0, vn = model.mesh_vertadr[m], model.mesh_vertnum[m]
        f0, fn = model.mesh_faceadr[m], model.mesh_facenum[m]
        verts = model.mesh_vert[v0:v0 + vn] @ data.geom_xmat[g].reshape(3, 3).T + data.geom_xpos[g]
        faces = model.mesh_face[f0:f0 + fn]
        if model.geom(g).name == "torso_geom_13":
            faces = without_logo(verts, faces, data.geom_xpos[model.geom("hat_skull").id])
        add_mesh("Bone", verts, faces, mat)
        points.append(verts)
    return np.concatenate(points)


def add_muscles(model, data, mat, middle):
    """Each muscle as a spindle along its path, on the figure's left only."""
    for a in range(model.nu):
        if model.actuator_trntype[a] != mujoco.mjtTrn.mjTRN_TENDON:
            continue
        t = model.actuator_trnid[a][0]
        start, count = data.ten_wrapadr[t], data.ten_wrapnum[t]
        path = data.wrap_xpos.reshape(-1, 3)[start:start + count]
        if count < 2 or path[:, 0].mean() < middle + 0.004:
            continue
        force = abs(model.actuator_gainprm[a][2])
        belly = min(max(math.sqrt(force / TENSION / math.pi), 0.0025), 0.019)
        steps = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
        if steps[-1] < 0.01:
            continue
        curve = bpy.data.curves.new("Muscle", "CURVE")
        curve.dimensions = "3D"
        curve.bevel_depth = 1.0
        curve.bevel_resolution = 3
        spline = curve.splines.new("POLY")
        spline.points.add(17)
        for i, p in enumerate(spline.points):
            s = i / 17
            at = [np.interp(s * steps[-1], steps, path[:, k]) for k in range(3)]
            p.co = (*at, 1.0)
            p.radius = max(belly * math.sin(math.pi * s) ** 0.7, 0.0012)
        curve.materials.append(mat)
        bpy.context.scene.collection.objects.link(bpy.data.objects.new("Muscle", curve))


def add_heart(model, data, mat, middle):
    at = data.geom_xpos[model.geom("hat_skull").id]
    chest = np.array([middle + 0.018, at[1] - 0.045, at[2] - 0.335])
    balls = bpy.data.metaballs.new("Heart")
    balls.resolution = balls.render_resolution = 0.004
    for x, z, r in ((0.0, 0.0, 0.062), (0.02, -0.022, 0.058), (-0.02, 0.026, 0.046), (0.008, 0.042, 0.038), (0.034, -0.04, 0.036), (-0.012, 0.062, 0.026)):
        ball = balls.elements.new()
        ball.co = (x, 0, z)
        ball.radius = r
    balls.materials.append(mat)
    obj = bpy.data.objects.new("Heart", balls)
    obj.location = chest
    bpy.context.scene.collection.objects.link(obj)


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    model, data = pose()
    points = add_bones(model, data, material("Bone", BONE, 0.16, 1.5, 1.6, 0.5))
    low, high = points.min(axis=0), points.max(axis=0)
    middle = data.geom_xpos[model.geom("hat_skull").id][0]
    add_muscles(model, data, material("Muscle", MUSCLE, 0.05, 0.75, 1.4, 0.35), middle)
    add_heart(model, data, material("Heart", HEART, 0.7, 2.2, 1.2, 0.8), middle)
    camera = bpy.data.cameras.new("Camera")
    camera.type = "ORTHO"
    camera.ortho_scale = (high[2] - low[2]) * 1.04
    view = bpy.data.objects.new("Camera", camera)
    view.location = (middle, low[1] - 3.0, (low[2] + high[2]) / 2)
    view.rotation_euler = (math.radians(90), 0, 0)
    scene = bpy.context.scene
    scene.collection.objects.link(view)
    scene.camera = view
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 32
    scene.cycles.use_denoising = False
    scene.cycles.transparent_max_bounces = 48
    scene.render.film_transparent = True
    scene.render.resolution_x, scene.render.resolution_y = SIZE
    scene.view_settings.view_transform = "Standard"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.filepath = RAW
    bpy.ops.render.render(write_still=True)
    Image.open(RAW).convert("RGBA").resize((SIZE[0] // 5 * 4, SIZE[1] // 5 * 4), Image.LANCZOS).save(OUT)


main()
