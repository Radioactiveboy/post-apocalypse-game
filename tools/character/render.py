import sys, math, bpy
from mathutils import Vector
args = sys.argv[sys.argv.index("--")+1:]
blend, out = args[0], args[1]
frame = int(args[2]) if len(args) > 2 else None
action = args[3] if len(args) > 3 else None
bpy.ops.wm.open_mainfile(filepath=blend)
sc = bpy.context.scene
if action:
    arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
    arm.animation_data_create(); arm.animation_data.action = bpy.data.actions[action]
if frame is not None: sc.frame_set(frame)
def add_light(name, loc, energy, size=2.0):
    d = bpy.data.lights.new(name, 'AREA'); d.energy = energy; d.size = size
    o = bpy.data.objects.new(name, d); sc.collection.objects.link(o); o.location = loc
    o.rotation_euler = (Vector((0, 0, 1.0)) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
add_light("key", (2.0, -2.5, 2.8), 600)
add_light("fill", (-2.5, -1.5, 1.6), 200)
add_light("rim", (0.5, 3.0, 2.5), 400)
cam_d = bpy.data.cameras.new("cam"); cam_d.lens = 50
cam = bpy.data.objects.new("cam", cam_d); sc.collection.objects.link(cam)
import os
cam.location = (-4.5, -0.3, 1.0) if os.environ.get("SIDE") else (1.6, -4.2, 1.15)
cam.rotation_euler = (Vector((0, 0, 0.92)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
sc.camera = cam
w = bpy.data.worlds.new("w"); w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.25, 0.23, 0.2, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 0.5
sc.world = w
sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.cycles.use_denoising = True; sc.cycles.device = 'CPU'
sc.render.resolution_x = 640; sc.render.resolution_y = 800
sc.render.filepath = out
bpy.ops.render.render(write_still=True)
