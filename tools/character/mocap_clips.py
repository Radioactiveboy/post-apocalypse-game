"""Builds assets/characters/motion.glb: the everyday movement of every
character (standing, walking, running, waiting about), from real motion
capture. See mocap.py for how a take becomes a clip.

python mocap_clips.py -- player.glb CMU_DIR out.glb

CMU_DIR holds the takes named in CLIPS as <take>.bvh, from the CMU Graphics
Lab Motion Capture Database (free for any use) in Bruce Hahne's .bvh
conversion, e.g. https://github.com/una-dinosauria/cmu-mocap (data/035/35_01.bvh).
Missing takes are downloaded from there.

Steps to the side, backwards and round on the spot come from the 100STYLE
dataset by Ian Mason (CC BY 4.0, https://www.ianxmason.com/100style/). Its
takes have no digits at the front of their names; missing ones are read out of
the zip on Zenodo without downloading the rest of it.
"""
import sys, os, io, zipfile, urllib.request
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import mocap

MIRROR = "https://raw.githubusercontent.com/una-dinosauria/cmu-mocap/master/data/%03d/%s.bvh"

STYLES = "https://zenodo.org/api/records/8127870/files/100STYLE.zip/content"

# clip: (take, how to cut it, cut arguments, bake options)
#   cycle: the best single stride (shortest, longest, from, to seconds)
#   step: a stride towards some other side, in degrees (90 left, -90 right,
#     180 back, None turning on the spot)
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
	"Walk_Left": ("Neutral_SW", "step", (90, 0.7, 1.4, 5.0, None, 0.75), {}),
	"Walk_Right": ("Neutral_SW", "step", (-90, 0.7, 1.4, 5.0, None, 0.75), {}),
	"Walk_Back": ("Neutral_BW", "step", (180, 0.7, 1.4, 5.0, None, 0.9), {}),
	"Jog_Left": ("Neutral_SR", "step", (90, 0.4, 0.9, 5.0, None, 1.6), {}),
	"Jog_Right": ("Neutral_SR", "step", (-90, 0.4, 0.9, 5.0, None, 1.6), {}),
	"Jog_Back": ("Neutral_BR", "step", (180, 0.4, 0.9, 5.0, None, 1.6, 0.0, "Right"), {}),
	"Turn_Left": ("Neutral_TR1", "step", (None, 0.7, 1.4, 5.0, None, None, 50.0), {}),
	"Turn_Right": ("Neutral_TR1", "step", (None, 0.7, 1.4, 5.0, None, None, -50.0), {}),
}


class Remote(io.RawIOBase):
	"""A file on a web server, read a piece at a time."""

	def __init__(self, url):
		with urllib.request.urlopen(urllib.request.Request(url, headers={"Range": "bytes=0-0"})) as reply:
			self.size = int(reply.headers["Content-Range"].split("/")[1])
		self.url, self.at = url, 0

	def seekable(self):
		return True

	def readable(self):
		return True

	def tell(self):
		return self.at

	def seek(self, offset, whence=0):
		self.at = {0: 0, 1: self.at, 2: self.size}[whence] + offset
		return self.at

	def readinto(self, buffer):
		if self.at >= self.size or not len(buffer):
			return 0
		end = min(self.size, self.at + len(buffer)) - 1
		with urllib.request.urlopen(urllib.request.Request(self.url, headers={"Range": "bytes=%d-%d" % (self.at, end)})) as reply:
			data = reply.read()
		buffer[:len(data)] = data
		self.at += len(data)
		return len(data)


def fetch(take, path):
	if take[0].isdigit():
		urllib.request.urlretrieve(MIRROR % (int(take.split("_")[0]), take), path)
		return
	with zipfile.ZipFile(io.BufferedReader(Remote(STYLES), 1 << 20)) as pack:
		data = pack.read("100STYLE/%s/%s.bvh" % (take.split("_")[0], take))
	with open(path, "wb") as f:
		f.write(data)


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
				fetch(take, path)
			takes[take] = mocap.Take(path)
		clip = getattr(takes[take], cut)(*cut_args)
		actions.append(mocap.bake(arm, clip, name, **options))
	mocap.export(arm, actions, out)
	print("TURNS", {a.name: round(a["turning"], 0) for a in actions if abs(a["turning"]) > 40.0 and a["speed"] < 0.1})
	print("SPEEDS", {a.name: round(a["speed"], 2) for a in actions if a["speed"] > 0.1})


if __name__ == "__main__":
	main()
