class_name PodGuard
extends KingsEnforcer
## The Kronos King Crake pays to stand outside the sleep pod shop (SleepPods)
## with a bat, so nobody robs people with their boots off. The toll gate's
## fighting brain in a leaner body: he hits hard but he can be beaten, if
## you're ready for him.
##
## The bat is brandished: held up in front of him, tapping, off guard; swung
## round at you in a fight. Press the interact key to talk to him (PodGuardTalk).

const GUARD_HEALTH := 230.0
const GUARD_DAMAGE := 1.45
const BAT_REACH := 0.95
const BAT_RADIUS := 0.55
## What the Kings think of you for starting on him.
const FIGHT_STANDING := -10
const NAME := "Dozer"

var _slap := 0.0
var _grip: BatGrip


func _init() -> void:
	super._init()
	max_health = GUARD_HEALTH
	damage_scale = GUARD_DAMAGE
	display_name = NAME
	crew = "sleep_pod_guard"
	body_description = "Dozer, the Kronos King who minded the sleep pods, flat on his back outside them. First proper lie down he's had all week."
	loot = {"imperial_kin": 14, "canned_food": 1}
	voice_pitch = 0.74
	ambush_lines = ["Wrong shop, rat.", "People are SLEEPING.", "Bedtime."]
	hurt_lines = ["Oof.", "Cheeky.", "I felt that one."]
	armor_lines = ["Batter up.", "ENOUGH.", "Right."]
	taunt_lines = ["I'll tuck you in.", "Lie down. Go on.", "Need a pod? I'll fold you to fit.", "Shh. You'll wake them."]
	dodge_lines = ["Strike one.", "Nope.", "Swing and a miss."]
	haymaker_lines = ["LIGHTS OUT!", "NIGHTY NIGHT!"]
	win_lines = ["Sweet dreams.", "Put it on Crake's tab.", "Out like a light."]
	give_up_lines = ["Yeah, off you trot.", "Don't wake them on the way out."]


## Puts him on his post by the shop's door: `at` and `facing` in the shop's
## frame. Returns null with no player to guard it from.
static func post(shop: Node3D, at: Vector3, facing: Vector3) -> PodGuard:
	var level := shop.get_parent()
	while level and not level is Megablock:
		level = level.get_parent()
	if level == null:
		return null
	var result := PodGuard.new()
	result.name = "PodGuard"
	result.look = {
		"outfit": ["rehmanpolanski_viking_tunic", "rehmanpolanski_viking_pants", "rehmanpolanski_viking_boots", "learning_mma_fighting_gloves"],
		"hair": Color(0.16, 0.13, 0.12), "wraps": Color(0.8, 0.25, 0.2),
		"height": 1.06, "build": 1.22,
		"gear": [["pauldron", BrutalistKit.KINGS_RED]],
		"face": NpcCast.face_for({"seed": 73, "race": "african", "age": 0.35}),
	}
	result.home = shop.to_global(at)
	result.lurk_facing = (shop.global_basis * facing).normalized()
	result.position = result.home
	result.add_to_group(GameMusic.ENEMY_GROUP)
	level.add_child(result)
	var player := shop.get_tree().get_first_node_in_group("player") as Node3D
	if player:
		result.bind(player, player.get("stats"))
	var talk := PodGuardTalk.new()
	talk.name = "Talk"
	talk.guard = result
	result.add_child(talk)
	var bar := EnemyHealthBar.new()
	bar.name = "PodGuardBar"
	level.add_child(bar)
	bar.bind(result)
	return result


func _ready() -> void:
	super._ready()
	_fists.reach = BAT_REACH
	_fists.hit_radius = BAT_RADIUS


## The first blow of a fight costs you with the Kings, whoever throws it.
func _on_engaged_changed(engaged: bool) -> void:
	super._on_engaged_changed(engaged)
	if engaged and _player:
		var relations: Relations = _player.get("relations")
		if relations:
			relations.change("kronos_kings", FIGHT_STANDING)


## A bat somebody turned from a table leg: taped grip, a fat barrel dark
## with use, and a ring of nails through the end of it.
func _attach_pole(skeleton: Skeleton3D) -> void:
	super._attach_pole(skeleton)
	if _pole == null:
		return
	_pole.name = "Bat"
	_grip = BatGrip.new()
	_grip.name = "BatGrip"
	_grip.character = _model
	skeleton.add_child(_grip)
	_grip.gripped.connect(_hold_bat)
	for child in _pole.get_children():
		child.queue_free()
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.36, 0.22, 0.12)
	wood.roughness = 0.62
	var stained := StandardMaterial3D.new()
	stained.albedo_color = Color(0.2, 0.09, 0.06)
	stained.roughness = 0.5
	var tape := StandardMaterial3D.new()
	tape.albedo_color = Color(0.07, 0.07, 0.08)
	tape.roughness = 0.95
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.45, 0.43, 0.4)
	iron.metallic = 0.8
	iron.roughness = 0.4
	# Along +Y from the grip: [material, from, to, radius there, radius here].
	for part: Array in [[tape, -0.1, 0.2, 0.016, 0.017], [wood, -0.13, -0.1, 0.028, 0.023], [wood, 0.2, 0.46, 0.017, 0.031], [wood, 0.46, 0.66, 0.031, 0.04], [stained, 0.66, 0.84, 0.04, 0.041], [stained, 0.84, 0.865, 0.041, 0.028]]:
		var mesh := CylinderMesh.new()
		mesh.bottom_radius = part[3]
		mesh.top_radius = part[4]
		mesh.height = part[2] - part[1]
		mesh.radial_segments = 14
		mesh.rings = 1
		mesh.material = part[0]
		var piece := MeshInstance3D.new()
		piece.mesh = mesh
		piece.position.y = (part[1] + part[2]) / 2.0
		_pole.add_child(piece)
	for i in 9:
		var nail := _rod(iron, 0.0035, 0.11, Transform3D.IDENTITY)
		nail.transform = Transform3D(Basis(Vector3.UP, i * 2.4) * Basis(Vector3.BACK, PI / 2.0 + 0.2 * sin(i * 3.0)), Vector3(0.0, 0.62 + i * 0.024, 0.0))
		_pole.add_child(nail)


## Says where the bat should point; BatGrip gets his arm and hand there, and
## _hold_bat() puts the bat in them.
func _aim_pole(delta: float) -> void:
	if _pole == null or _grip == null:
		return
	var facing := _pole_facing()
	var right := facing.cross(Vector3.UP).normalized()
	var fighting := _engaged and state != State.DOWN
	_guard_blend = move_toward(_guard_blend, 1.0 if fighting else 0.0, delta * 5.0)
	_slap += delta
	_grip.holding = state != State.DOWN
	_grip.raise = 1.0 - _guard_blend
	# Off guard it's up in front of him where you can see it, bobbing as he
	# weighs it in his hand.
	var bob := maxf(sin(_slap * 2.6), 0.0) * (0.5 + 0.5 * sin(_slap * 0.7))
	var ready := (Vector3.UP * (0.95 - 0.2 * bob) + facing * (0.42 + 0.3 * bob) + right * 0.22).normalized()
	# In a fight: cocked back over the shoulder, then through with the fist.
	var swing := 0.0
	if _fists and _fists.is_swinging():
		swing = smoothstep(0.02, 0.24, _fists._time)
	var cocked := (Vector3.UP * 0.8 - facing * 0.45 + right * 0.35).normalized()
	var through := (facing * 0.95 - right * 0.3 + Vector3.DOWN * 0.12).normalized()
	_grip.axis = ready.slerp(cocked.slerp(through, swing), smoothstep(0.0, 1.0, _guard_blend))


func _hold_bat(handle: Transform3D) -> void:
	if _pole == null:
		return
	if state == State.DOWN:
		# Out of his hand and flat on the floor beside it.
		handle.basis = _basis_along(_pole_facing())
		handle.origin.y = global_position.y + 0.045
	_pole.global_transform = handle
