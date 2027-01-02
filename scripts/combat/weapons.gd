class_name Weapons
extends RefCounted
## Melee weapons: how each one fights, and its model in the hand.
##
## A weapon is an item worn in the "weapon" equipment slot (see Items). While
## one is held, Fists swings it instead of throwing punches: each weapon has
## its own pair of moves, chained into a combo like the jab and cross, with
## its own animations (assets/characters/weapon_clips.glb, made by
## tools/weapons/animate.py) and its own reach. The models are in
## assets/weapons/weapons.glb (tools/weapons/export_models.py), one mesh per
## weapon named by item id, built round the grip: +Y runs up the shaft and
## +Z is the striking side.

const MODELS_PATH := "res://assets/weapons/weapons.glb"
## What RuneTech sells: guns, ammunition, armour and the baton (tools/weapons/export_runetech.py).
const RUNETECH_PATH := "res://assets/weapons/runetech.glb"
const BOYZ_PATH := "res://assets/weapons/boyz.glb"
## Drax's rifle (tools/weapons/drax.py).
const DRAX_PATH := "res://assets/weapons/drax.glb"
## The tools from Dagbore's outlet (tools/weapons/export_dagbore.py).
const DAGBORE_PATH := "res://assets/weapons/dagbore.glb"
## Things that are another's model in different metal: id -> [whose, tint].
const RETINTED := {
	"tempered_pick": ["dagbore_pick", Color(0.62, 0.74, 1.05)],
	"site_plate": ["plate_vest", Color(1.75, 1.05, 0.5)],
}
const CLIPS_PATH := "res://assets/characters/weapon_clips.glb"
const CLIP_LIBRARY := "weapons"
## Where the grip sits in a closed fist, from the knuckles: into the palm and
## back towards the wrist (metres). Same numbers as tools/weapons/animate.py.
const GRIP_PALM := 0.024
const GRIP_BACK := 0.012
## The shaft crosses the palm on a slant, its head tilted this far from
## square-on towards the fingertips (degrees), so a weapon in a hanging hand
## points down and forward. Same as animate.py.
const GRIP_TILT := 35.0

## Per weapon: the moves in combo order. Each move is named after its clip
## and has, like Fists.MOVES: damage, stamina, impact, chain and length (clip
## seconds), and its reach and hit radius (metres). `playback` speeds the
## clips up; `sound` is the kind of blow ("blade", "blunt" or "heavy");
## `two_handed` brings the left hand onto it too; `second_grip` is how far up
## the shaft (+Y) the left hand holds, as animate.py keys it. `step` is how
## far the body steps into the blow (m), and `hold` how it's carried about
## (WeaponArms.HOLDS).
const DEFS := {
	"shiv": {
		"hold": "knife",
		"moves": {
			"Shiv_Stab": {"damage": 14.0, "stamina": 6.0, "impact": 0.3, "chain": 0.44, "length": 0.7, "reach": 0.85, "radius": 0.4},
			"Shiv_Rip": {"damage": 18.0, "stamina": 8.0, "impact": 0.3, "chain": 0.44, "length": 0.75, "reach": 0.8, "radius": 0.5},
		},
		"playback": 1.2,
		"sound": "blade",
	},
	"lead_pipe": {
		"hold": "club",
		"moves": {
			"Pipe_Swing": {"damage": 20.0, "stamina": 12.0, "impact": 0.42, "chain": 0.58, "length": 0.95, "reach": 1.0, "radius": 0.55, "step": 0.15},
			"Pipe_Backhand": {"damage": 18.0, "stamina": 11.0, "impact": 0.4, "chain": 0.56, "length": 0.9, "reach": 1.0, "radius": 0.55, "step": 0.2},
		},
		"playback": 1.1,
		"sound": "blunt",
	},
	"meat_cleaver": {
		"hold": "club",
		"moves": {
			"Cleaver_Chop": {"damage": 24.0, "stamina": 12.0, "impact": 0.46, "chain": 0.6, "length": 0.95, "reach": 0.9, "radius": 0.45},
			"Cleaver_Hack": {"damage": 20.0, "stamina": 10.0, "impact": 0.34, "chain": 0.5, "length": 0.85, "reach": 0.9, "radius": 0.5, "step": 0.2},
		},
		"playback": 1.1,
		"sound": "blade",
	},
	"pipe_wrench": {
		"hold": "heavy",
		"moves": {
			"Wrench_Slam": {"damage": 34.0, "stamina": 20.0, "impact": 0.6, "chain": 0.8, "length": 1.25, "reach": 0.95, "radius": 0.45},
			"Wrench_Hook": {"damage": 28.0, "stamina": 17.0, "impact": 0.46, "chain": 0.66, "length": 1.1, "reach": 0.95, "radius": 0.55},
		},
		"playback": 1.05,
		"sound": "heavy",
	},
	"nail_bat": {
		"hold": "bat",
		"moves": {
			"Bat_Swing": {"damage": 30.0, "stamina": 18.0, "impact": 0.44, "chain": 0.62, "length": 1.05, "reach": 1.15, "radius": 0.65, "step": 0.35},
			"Bat_Overhead": {"damage": 34.0, "stamina": 20.0, "impact": 0.5, "chain": 0.7, "length": 1.1, "reach": 1.1, "radius": 0.5},
		},
		"playback": 1.05,
		"sound": "heavy",
		"two_handed": true,
		"second_grip": -0.1,
	},
	"scaffold_pole": {
		"hold": "pole",
		"moves": {
			"Pole_Thrust": {"damage": 22.0, "stamina": 14.0, "impact": 0.38, "chain": 0.55, "length": 0.95, "reach": 1.5, "radius": 0.45},
			"Pole_Sweep": {"damage": 26.0, "stamina": 18.0, "impact": 0.5, "chain": 0.72, "length": 1.2, "reach": 1.3, "radius": 0.8},
		},
		"playback": 1.1,
		"sound": "blunt",
		"two_handed": true,
		"second_grip": -0.38,
	},
	# From Dagbore's outlet: the bat's and the pipe's moves. A pick's point goes
	# in like a blade does.
	"dagbore_pick": {
		"hold": "bat",
		"moves": {
			"Bat_Overhead": {"damage": 36.0, "stamina": 21.0, "impact": 0.5, "chain": 0.72, "length": 1.1, "reach": 1.1, "radius": 0.45},
			"Bat_Swing": {"damage": 29.0, "stamina": 19.0, "impact": 0.44, "chain": 0.64, "length": 1.05, "reach": 1.1, "radius": 0.6, "step": 0.35},
		},
		"playback": 1.0,
		"sound": "heavy",
		"kind": Armour.BLADE,
		"two_handed": true,
		"second_grip": -0.1,
	},
	"tempered_pick": {
		"hold": "bat",
		"moves": {
			"Bat_Overhead": {"damage": 44.0, "stamina": 19.0, "impact": 0.5, "chain": 0.7, "length": 1.1, "reach": 1.1, "radius": 0.45},
			"Bat_Swing": {"damage": 35.0, "stamina": 17.0, "impact": 0.44, "chain": 0.62, "length": 1.05, "reach": 1.1, "radius": 0.6, "step": 0.35},
		},
		"playback": 1.1,
		"sound": "heavy",
		"kind": Armour.BLADE,
		"two_handed": true,
		"second_grip": -0.1,
	},
	"pry_bar": {
		"hold": "club",
		"moves": {
			"Pipe_Swing": {"damage": 22.0, "stamina": 12.0, "impact": 0.42, "chain": 0.58, "length": 0.95, "reach": 1.0, "radius": 0.55, "step": 0.15},
			"Pipe_Backhand": {"damage": 20.0, "stamina": 11.0, "impact": 0.4, "chain": 0.56, "length": 0.9, "reach": 1.0, "radius": 0.55, "step": 0.2},
		},
		"playback": 1.12,
		"sound": "blunt",
	},
	# RuneTech's telescopic baton: a pipe's moves, quicker and lighter.
	"rune_baton": {
		"hold": "club",
		"moves": {
			"Pipe_Swing": {"damage": 19.0, "stamina": 8.0, "impact": 0.42, "chain": 0.52, "length": 0.95, "reach": 1.05, "radius": 0.5, "step": 0.15},
			"Pipe_Backhand": {"damage": 17.0, "stamina": 7.0, "impact": 0.4, "chain": 0.5, "length": 0.9, "reach": 1.05, "radius": 0.5, "step": 0.2},
		},
		"playback": 1.35,
		"sound": "blunt",
	},
}

## Over what part of the time to the blow a step is taken. Same as animate.py.
const STEP_FROM := 0.15
const STEP_TO := 1.35

static var _meshes := {}  # weapon id -> Mesh


static func is_weapon(id: String) -> bool:
	return DEFS.has(id)


## The weapon's moves in combo order.
static func combo(id: String) -> Array[String]:
	var names: Array[String] = []
	for move: String in DEFS.get(id, {}).get("moves", {}):
		names.append(move)
	return names


## Lowest and highest damage of its moves, for the item tooltip.
static func damage_range(id: String) -> Vector2:
	var low := INF
	var high := 0.0
	for move: Dictionary in DEFS.get(id, {}).get("moves", {}).values():
		low = minf(low, move["damage"])
		high = maxf(high, move["damage"])
	return Vector2(low, high)


## The kind of damage it does (see Armour): its "kind" if it has one, else
## what its sound says. Blunt for bare fists ("").
static func kind(id: String) -> String:
	var def: Dictionary = DEFS.get(id, {})
	return def.get("kind", Armour.BLADE if def.get("sound", "") == "blade" else Armour.BLUNT)


static func reach(id: String) -> float:
	var best := 0.0
	for move: Dictionary in DEFS.get(id, {}).get("moves", {}).values():
		best = maxf(best, move["reach"])
	return best


## How fast the body steps forward `time` seconds of clip into a move (m a
## second of clip). The clips are made to stay under it.
static func step_speed(id: String, move: String, time: float) -> float:
	var def: Dictionary = DEFS.get(id, {}).get("moves", {}).get(move, {})
	if not def.has("step"):
		return 0.0
	var span: float = float(def["impact"]) * (STEP_TO - STEP_FROM)
	var share := (time - float(def["impact"]) * STEP_FROM) / span
	return float(def["step"]) * 6.0 * share * (1.0 - share) / span if share > 0.0 and share < 1.0 else 0.0


## The mesh for a weapon, or anything else in runetech.glb; null if there
## isn't one.
static func mesh(id: String) -> Mesh:
	if _meshes.is_empty():
		for path: String in [MODELS_PATH, RUNETECH_PATH, DAGBORE_PATH, BOYZ_PATH, DRAX_PATH]:
			var scene := load(path) as PackedScene if ResourceLoader.exists(path) else null
			if scene == null:
				continue
			var root := scene.instantiate()
			for node in root.find_children("*", "MeshInstance3D", true, false):
				_meshes[String(node.name)] = (node as MeshInstance3D).mesh
			root.free()
		for made: String in RETINTED:
			if _meshes.has(RETINTED[made][0]):
				_meshes[made] = _retint(_meshes[RETINTED[made][0]], RETINTED[made][1])
	return _meshes.get(id)


static func _retint(source: Mesh, tint: Color) -> Mesh:
	var copy := source.duplicate() as Mesh
	for i in copy.get_surface_count():
		var material := copy.surface_get_material(i).duplicate() as BaseMaterial3D
		material.albedo_color *= tint
		copy.surface_set_material(i, material)
	return copy


## A MeshInstance3D of the weapon in its grip frame (the grip at the origin).
static func make_model(id: String) -> MeshInstance3D:
	var model := MeshInstance3D.new()
	model.name = id.to_pascal_case()
	model.mesh = mesh(id)
	return model


## The weapon's grip frame in the `side` ("r" or "l") hand bone's space,
## worked out from the rest pose the same way animate.py does: the shaft
## runs out of the fist past the index finger, the striking side faces the
## way the knuckles do. A gun (GunArms) sits square: no tilt. Identity if the skeleton lacks the hand bones.
static func grip_in_hand(skeleton: Skeleton3D, side := "r", tilt_degrees := GRIP_TILT) -> Transform3D:
	var bones := {}
	for part: String in ["hand", "index_01", "pinky_01", "middle_01", "thumb_03"]:
		var bone := skeleton.find_bone("%s_%s" % [part, side])
		if bone == -1:
			return Transform3D.IDENTITY
		bones[part] = bone
	var hand: Vector3 = skeleton.get_bone_global_rest(bones["hand"]).origin
	var index: Vector3 = skeleton.get_bone_global_rest(bones["index_01"]).origin
	var pinky: Vector3 = skeleton.get_bone_global_rest(bones["pinky_01"]).origin
	var middle: Vector3 = skeleton.get_bone_global_rest(bones["middle_01"]).origin
	var thumb: Vector3 = skeleton.get_bone_global_rest(bones["thumb_03"]).origin
	var along := (index - pinky).normalized()
	var knuckles := (index + pinky) / 2.0
	var d := middle - hand
	var strike := (d - along * d.dot(along)).normalized()
	var palm := along.cross(strike)
	# The thumb's tip lies to the palm's side; its root is level with the knuckles.
	if palm.dot(thumb - knuckles) < 0.0:
		palm = -palm
	var origin := knuckles + palm * GRIP_PALM - strike * GRIP_BACK
	var tilt := deg_to_rad(tilt_degrees)
	var slanted := along * cos(tilt) + strike * sin(tilt)
	strike = strike * cos(tilt) - along * sin(tilt)
	along = slanted
	var grip := Transform3D(Basis(along.cross(strike), along, strike), origin)
	return skeleton.get_bone_global_rest(bones["hand"]).affine_inverse() * grip
