"""Builds assets/characters/player_moves.glb: what only the player does,
from real motion capture. Creeping about crouched and stepping about with a
gun up, in every direction; jumping, landing and rolling out of the way.

python player_moves.py -- player.glb TAKES_DIR out.glb

Takes come from the CMU Graphics Lab Motion Capture Database and, for names
that don't start with a digit, Ian Mason's 100STYLE dataset (CC BY 4.0); see
mocap_clips.py, which fetches missing ones the same way. Prints the ground
speeds and turning speeds that go in scripts/character/player_moves.gd.
"""
import sys, os, copy
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
import numpy as np
import mocap
from mocap_clips import fetch

FPS = mocap.FPS

# Down low: 100STYLE's crouch isn't as low as the game's, so it's sunk until
# the hips are this far below standing (metres).
LOW = {"low": 0.4, "lean": 24.0, "elbows": 35.0}
# clip: (take, how to cut it, arguments, bake options), as in mocap_clips.py.
CLIPS = {
	"Creep": ("Crouched_ID", "window", (4.0, 7.0, 10.0, 21.0), dict(LOW)),
	"Creep_Ahead": ("Crouched_FR", "step", (0, 0.55, 1.2, 8.0, None, 1.4), dict(LOW)),
	"Creep_Left": ("Crouched_SR", "step", (90, 0.55, 1.2, 8.0, None, 1.4), dict(LOW)),
	"Creep_Right": ("Crouched_SR", "step", (-90, 0.55, 1.2, 8.0, None, 1.4), dict(LOW)),
	"Creep_Back": ("Crouched_BR", "step", (180, 0.55, 1.2, 8.0, None, 1.4), dict(LOW)),
	"Creep_Turn_Left": ("Crouched_TR1", "step", (None, 0.7, 1.4, 8.0, None, None, 50.0), dict(LOW)),
	"Creep_Turn_Right": ("Crouched_TR1", "step", (None, 0.7, 1.4, 8.0, None, None, -50.0), dict(LOW)),
	# Weapon up, knees bent, one foot ahead of the other. The arms are
	# GunArms' to place.
	"Aim": ("Swat_ID", "window", (4.0, 8.0, 10.0, 24.0), {}),
	"Aim_Ahead": ("Swat_FW", "step", (0, 0.7, 1.4, 8.0, None, 1.4), {}),
	"Aim_Left": ("Swat_SR", "step", (90, 0.55, 1.2, 8.0, None, 1.5), {}),
	# He never steps off to his right for long: the steps to his left, run
	# backwards.
	"Aim_Right": ("Swat_SR", "step", (90, 0.55, 1.2, 8.0, None, 1.5), {"reverse": True}),
	"Aim_Back": ("Swat_BR", "step", (180, 0.55, 1.2, 8.0, None, 1.5), {}),
}

# Defence's dodge, which this has to keep up with: time, speed off the mark
# and at the end, and where in the clip and how fast it's played.
DODGE_TIME, DODGE_FROM, DODGE_TO = 0.55, 7.2, 2.6
ROLL_SKIP, ROLL_PLAYBACK = 0.12, 2.0


def rolled(t):
	"""How far a dodge has gone `t` seconds in (m)."""
	t = np.clip(t, 0.0, DODGE_TIME)
	return DODGE_FROM * t + (DODGE_TO - DODGE_FROM) * t ** 3 / (3 * DODGE_TIME ** 2)


def retime(take, stamps, heading, upright=1.0):
	"""A one-shot clip whose frames show the take at `stamps` (seconds)."""
	whole = mocap.Clip(take, 0, take.frames - 1, heading=heading, loop=False, upright=upright)
	at = np.clip(np.asarray(stamps) * FPS, 0, take.frames - 1.001)
	low = at.astype(int)
	share = at - low
	clip = copy.copy(whole)
	clip.rot = {j: [q[a].slerp(q[a + 1], float(w)) for a, w in zip(low, share)] for j, q in whole.rot.items()}
	clip.hips = whole.hips[low] * (1 - share[:, None]) + whole.hips[low + 1] * share[:, None]
	return clip


def backwards(clip):
	"""Runs a stride in reverse, from where the left foot comes down."""
	n = len(clip) - 1
	clip.direction = (clip.direction + 360.0) % 360.0 - 180.0
	reach = [(clip.rot["LeftUpLeg"][n - i] @ mocap.Vector((0, 0, 1))).x for i in range(n)]
	first = int(np.argmax(reach))  # A thigh leaning this way has its foot out to the right.
	order = [n - (first + i) % n for i in range(n)]
	order.append(order[0])
	clip.rot = {j: [q[i] for i in order] for j, q in clip.rot.items()}
	clip.hips = clip.hips[order]


def pace(keys, length):
	"""Take time for every frame of a clip `length` seconds long, by way of
	`keys`: (clip seconds, take seconds), smoothed so speed doesn't jump."""
	t = np.arange(int(round(length * FPS)) + 1) / FPS
	at = np.interp(t, [k[0] for k in keys], [k[1] for k in keys])
	inside = mocap._smooth(np.concatenate([2 * at[:1] - at[6:0:-1], at, 2 * at[-1:] - at[-2:-8:-1]])[:, None], 1.5)[6:-6, 0]
	return inside


def way(take, start, end):
	"""Heading of travel between two moments."""
	d = take.pos["Hips"][int(end * FPS)] - take.pos["Hips"][int(start * FPS)]
	return float(np.arctan2(d[0], -d[1]))


def roll(arm, take):
	"""Subject 127 diving over something into a roll and up onto his feet."""
	keys = [(0.0, 0.33), (0.12, 0.47), (0.45, 0.86), (0.75, 1.21), (1.1, 1.62), (1.7, 2.12)]
	stamps = pace(keys, 1.7)
	clip = retime(take, stamps, way(take, 0.4, 1.5), upright=0.0)
	size = (arm.data.bones["pelvis"].head_local.z - arm.data.bones["foot_l"].head_local.z) / take.leg
	# The game moves the body along; what's left is where the actor was
	# ahead of or behind that.
	t = (np.arange(len(stamps)) / FPS - ROLL_SKIP) / ROLL_PLAYBACK
	gone = rolled(t) / size
	ahead = -clip.hips[:, 1]
	first = int(ROLL_SKIP * FPS)
	ahead = ahead - ahead[first]
	last = int((ROLL_SKIP + DODGE_TIME * ROLL_PLAYBACK) * FPS)
	rate = gone[last] / ahead[last]
	print("ROLL the actor went %.2f m, the game goes %.2f m" % (ahead[last] * size, rolled(DODGE_TIME)))
	ahead[last:] = ahead[last]
	clip.hips[:, 1] = -(ahead * rate - gone)
	clip.hips[:, 0] -= np.linspace(clip.hips[0, 0], clip.hips[-1, 0], len(stamps))
	return mocap.bake(arm, clip, "Dodge_Roll", ground="level", plant=False)


def jump(arm, take, name, keys, length, off, heading, air=None, down=None, lean=0.0):
	"""A leap. The game moves the body up and down, so the hips keep level
	from when the feet leave the floor (clip seconds `off`) till `down`."""
	clip = retime(take, pace(keys, length), heading)
	clip.hips[:, :2] = 0.0
	t = np.arange(len(clip)) / FPS

	def ground(lows, hips):
		on_floor = -mocap._smooth(lows[:, None], 1.0)[:, 0]
		if off is None:
			return on_floor
		level = -0.02 - hips
		share = np.clip((t - off + 0.05) / 0.1, 0.0, 1.0)
		if down is not None:
			share = np.minimum(share, np.clip((down + 0.05 - t) / 0.1, 0.0, 1.0))
		share = share * share * (3 - 2 * share)
		return on_floor * (1 - share) + level * share
	return mocap.bake(arm, clip, name, ground=ground, plant=False, lean=lean)


def wave(clip_length, low, high):
	"""Keys that go from one moment of a take to another and back, to loop."""
	t = np.arange(int(clip_length * FPS) + 1) / FPS
	return [(a, low + (high - low) * (0.5 - 0.5 * np.cos(2 * np.pi * a / clip_length))) for a in t]


def main():
	args = sys.argv[sys.argv.index("--") + 1:]
	model, folder, out = args[:3]
	bpy.ops.wm.read_factory_settings(use_empty=True)
	bpy.ops.import_scene.gltf(filepath=model)
	arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
	bpy.context.scene.render.fps = FPS
	for action in list(bpy.data.actions):
		bpy.data.actions.remove(action)
	takes, actions = {}, []

	def take_of(name):
		if name not in takes:
			path = os.path.join(folder, name + ".bvh")
			if not os.path.exists(path):
				fetch(name, path)
			takes[name] = mocap.Take(path)
		return takes[name]

	for name, (take, cut, cut_args, options) in CLIPS.items():
		clip = getattr(take_of(take), cut)(*cut_args)
		options = dict(options)
		if options.pop("reverse", False):
			backwards(clip)
		if "low" in options:
			size = (arm.data.bones["pelvis"].head_local.z - arm.data.bones["foot_l"].head_local.z) / clip.take.leg
			options["sink"] = options.pop("low") + float((clip.hips[:, 2] - clip.tpose_hips_z).mean()) * size
			print("  sunk by %.2f m" % options["sink"])
		actions.append(mocap.bake(arm, clip, name, **options))
	actions.append(roll(arm, take_of("127_23")))
	# Subject 13 jumping on the spot. JUMP_VELOCITY keeps the player up for a
	# good second, longer than anyone real, so the flight's slowed.
	up = take_of("13_41")
	facing = float(up._facing()[int(1.2 * FPS)])
	actions.append(jump(arm, up, "Leap", [(0.0, 1.28), (0.15, 1.38), (0.3, 1.5), (0.6, 1.7), (1.0, 1.93)], 1.0, 0.2, facing))
	actions.append(jump(arm, up, "Leap_Air", wave(1.2, 1.9, 1.97), 1.2, 0.0, facing))
	actions.append(jump(arm, up, "Leap_Land", [(0.0, 2.05), (0.12, 2.17), (0.45, 2.5), (0.85, 3.0)], 0.85, None, facing))
	# Subject 127 leaping at a run, off the left foot.
	stride = take_of("127_21")
	ahead = way(stride, 0.3, 1.1)
	actions.append(jump(arm, stride, "Stride_Leap", [(0.0, 0.5), (0.15, 0.6), (0.3, 0.7), (0.65, 0.88), (1.05, 1.06)], 1.05, 0.2, ahead))
	actions.append(jump(arm, stride, "Stride_Leap_Air", wave(1.2, 1.02, 1.08), 1.2, 0.0, ahead))
	mocap.export(arm, actions, out)
	print("TURNS", {a.name: round(a["turning"], 0) for a in actions if abs(a["turning"]) > 40.0 and a["speed"] < 0.1})
	print("SPEEDS", {a.name: round(a["speed"], 2) for a in actions if a["speed"] > 0.1})


main()
