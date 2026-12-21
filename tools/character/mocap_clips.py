"""Builds assets/characters/motion.glb: the everyday movement of every
character (standing, walking, running, waiting about), from real motion
capture. See mocap.py for how a take becomes a clip.

python mocap_clips.py -- player.glb CMU_DIR out.glb

CMU_DIR holds the takes named in CLIPS as <take>.bvh, from the CMU Graphics
Lab Motion Capture Database (free for any use) in Bruce Hahne's .bvh
conversion, e.g. https://github.com/una-dinosauria/cmu-mocap (data/035/35_01.bvh).
Missing takes are downloaded from there.
"""
import sys, os, urllib.request
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import mocap

MIRROR = "https://raw.githubusercontent.com/una-dinosauria/cmu-mocap/master/data/%03d/%s.bvh"

# clip: (take, how to cut it, cut arguments, bake options)
#   cycle: the best single stride (shortest, longest, from, to seconds)
#   window: the stretch that loops best (shortest, longest, from, to seconds)
CLIPS = {
	# Subject 18 listening before a conversation: relaxed, weight settling.
	"Idle": ("18_08", "window", (5.0, 8.0, 1.3, 9.2), {}),
	# The same actor explaining something with their hands.
	"Idle_Talk": ("18_08", "window", (5.0, 8.0, 8.8, 17.0), {}),
	# Subject 137's "strong man waiting": chest out, then fists on hips, then
	# a look at his watch.
	"Idle_Tough": ("137_41", "window", (5.0, 9.0, 1.0, 11.0), {}),
	"Idle_Hands_On_Hips": ("137_41", "window", (4.0, 7.5, 29.5, 37.5), {"curl": 0.7}),
	"Idle_Check_Watch": ("137_41", "window", (8.0, 13.0, 8.0, 23.0), {}),
	# Subject 80 drinking and smoking.
	"Idle_Smoke": ("80_28", "window", (5.0, 9.0, 0.5, 10.1), {"curl": 0.6}),
	"Walk": ("35_01", "cycle", (0.8, 1.5, 0.3, None), {"lean": 2.0}),
	"Walk_Casual": ("104_19", "cycle", (0.8, 1.5, 0.3, None), {"lean": 1.0}),
	"Jog": ("16_45", "cycle", (0.55, 0.95, 0.1, None), {"lean": 6.0, "ground": "level"}),
	"Run": ("143_01", "cycle", (0.5, 0.95, 0.0, None), {"lean": 8.0, "ground": "level"}),
}


def main():
	args = sys.argv[sys.argv.index("--") + 1:]
	model, folder, out = args[:3]
	bpy.ops.wm.read_factory_settings(use_empty=True)
	bpy.ops.import_scene.gltf(filepath=model)
	arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
	bpy.context.scene.render.fps = mocap.FPS
	for action in list(bpy.data.actions):  # the model's own clips would take our names
		bpy.data.actions.remove(action)
	takes, actions = {}, []
	for name, (take, cut, cut_args, options) in CLIPS.items():
		if take not in takes:
			path = os.path.join(folder, take + ".bvh")
			if not os.path.exists(path):
				urllib.request.urlretrieve(MIRROR % (int(take.split("_")[0]), take), path)
			takes[take] = mocap.Take(path)
		clip = getattr(takes[take], cut)(*cut_args)
		actions.append(mocap.bake(arm, clip, name, **options))
	mocap.export(arm, actions, out)
	print("SPEEDS", {a.name: round(a["speed"], 2) for a in actions if a["speed"] > 0.1})


main()
