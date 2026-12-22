class_name PodGuard
extends KingsEnforcer
## The Kronos King Crake pays to stand outside the sleep pod shop (SleepPods)
## with a bat, so nobody robs people with their boots off. The toll gate's
## fighting brain in a leaner body: he hits hard but he can be beaten, if
## you're ready for him.
##
## The bat is brandished: held up in front of him, tapping, off guard; swung
## round at you in a fight. Press the interact key to talk to him, look him over
## or pick a fight (NpcActionMenu; his lines are "pod_guard" in DialogueLibrary).

## 230 health and 1.45 times Fists.MOVES' damage (EnemyLevel).
const GUARD_LEVEL := 8
const GUARD_HEALTH_BUILD := 1.53
const GUARD_DAMAGE_BUILD := 1.38
const BAT_REACH := 0.95
const BAT_RADIUS := 0.55
## What the Kings think of you for starting on him.
const FIGHT_STANDING := -10
const NAME := "Dozer"
const EXAMINE := "Shoulders like a doorframe, Kings' red on one of them, eyes half shut. The bat never stops moving, and somebody's taken care over the nails. He might be bored. He's not asleep."

var _slap := 0.0
var _grip: BatGrip


func _init() -> void:
	super._init()
	level = GUARD_LEVEL
	health_build = GUARD_HEALTH_BUILD
	damage_build = GUARD_DAMAGE_BUILD
	nameplate_detail = "Minding the pods"
	display_name = NAME
	npc_id = "dozer"
	role = "Sleep pod guard"
	dialogue_id = "pod_guard"
	examine = EXAMINE
	# Low and half asleep.
	voice = {"pitch": 84.0, "vowels": "oua", "rasp": 0.4, "rate": 0.8}
	crew = "sleep_pod_guard"
	body_description = "Dozer, the Kronos King who minded the sleep pods, flat on his back outside them. First proper lie down he's had all week."
	loot = {"imperial_kin": 14, "canned_food": 1, "nail_bat": 1}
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
	return result


func _ready() -> void:
	super._ready()
	_fists.reach = BAT_REACH
	_fists.hit_radius = BAT_RADIUS


func prompt_tag() -> Array:
	return ["KINGS", BrutalistKit.KINGS_RED]


## The first blow of a fight costs you with the Kings, whoever throws it.
func _on_engaged_changed(engaged: bool) -> void:
	super._on_engaged_changed(engaged)
	if engaged and _player:
		var relations: Relations = _player.get("relations")
		if relations:
			relations.change("kronos_kings", FIGHT_STANDING)


## The nail bat (Weapons), which is his to lose: it's on him when you search
## him.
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
	_pole.add_child(Weapons.make_model("nail_bat"))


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
