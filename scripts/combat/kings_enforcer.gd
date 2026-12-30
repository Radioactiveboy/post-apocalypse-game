class_name KingsEnforcer
extends Thug
## A Kronos Kings enforcer on the toll gate at the foot of the Kings' stair
## (KingsStair): the back-alley thug's fighting brain in a far bigger body.
## Stim-pumped, half again your weight, in the Kings' gym kit, helmet and red
## pauldron (KingsLook), swinging a length of scaffold pole that reaches further and hits
## three times as hard as a fist. He soaks up punishment and calls his mates
## in when it starts: a fight on the gate is a fight with every King on it.
## For now, nobody on the ground floor can win it.
##
## He stands at `home` minding the gate and doesn't jump anyone (no
## ambush_zone): he waits to be paid, and only a menu choice or a punch
## (provoke(), take_hit()) sets him off. Everyone in the same `crew` group
## joins in when one of them is set off.
##
## Give him a `dialogue_id` and the interact key opens the same menu as on
## the Wesland officer (NpcActionMenu): talk to him in the DialogueBox,
## examine him, or fight. He's a Thug, not an Npc, so the part of Npc those
## two use is here (see "Talking").

signal talk_started
signal talk_ended

## Far above anyone else on the ground floor. With his build that's 420 health
## (EnemyLevel); you land 8 or 13 a punch.
const ENFORCER_LEVEL := 15
const ENFORCER_HEALTH_BUILD := 1.91
## Scales Fists.MOVES: a pole jab for 16, a full swing for 26, a shouted
## haymaker for over 40. The player has 100.
const ENFORCER_DAMAGE_BUILD := 1.43
const POLE_REACH := 1.15
const POLE_RADIUS := 0.6
## How much further than his fist he fights with it, and the punches that
## swing it.
const POLE_HELD := 0.3
const POLE_COMBOS: Array[Array] = [["punch_cross", "punch_haymaker"], ["punch_haymaker", "punch_cross"], ["punch_body_cross", "punch_haymaker"]]
const POLE_COLOR := Color(0.42, 0.4, 0.38)
## The pole, either side of the grip: the coupler end in front, the butt
## behind (the scaffold_pole weapon's model).
const POLE_FRONT := 1.16
const POLE_BACK := 0.55
## He's a big man: talked to from further off, the marker up on his chest.
const TALK_RADIUS := 1.9
const TALK_MARKER_HEIGHT := 1.35
const NPC_CLIPS := "res://assets/characters/npc_clips.glb"

## Group shared by every enforcer on the same post.
@export var crew := "kings_toll_crew"
## As on Npc: who he is to DialogueState, what he's called until you've been
## introduced (then it's display_name), his DialogueLibrary conversation and
## his DialogueVoice.
@export var npc_id := ""
@export var role := "Kronos Kings enforcer"
@export var dialogue_id := ""
@export var voice := {}
## What you see when you look him over.
@export_multiline var examine := ""

## True while the player's talking to him.
var in_conversation := false
var model: CharacterModel:
	get:
		return _model

var _calling_crew := false
var _pole: Node3D
var _skeleton: Skeleton3D
var _hand_bone := -1
## The grip in the hand bone's space.
var _grip_in_bone := Vector3.ZERO
## 0 leaning on the pole, 1 holding it out on guard.
var _guard_blend := 0.0
var _left_hand := -1
## Where it points on guard, eased.
var _pole_guard := Vector3.ZERO
## Who he's turned to talk to (face_toward()), and for how much longer.
var _attend: Node3D
var _attend_left := 0.0
## Where he looks during a conversation (face()).
var _face_point := Vector3.INF
## Still to walk through, going on or off shift (GuardRota).
var _legs: Array[Vector3] = []
var _leg_stuck := 0.0
## He's stepping on to his post, so near it won't do.
var _to_the_spot := false
var _post_note := ""
var _tired := false


func _init() -> void:
	level = ENFORCER_LEVEL
	health_build = ENFORCER_HEALTH_BUILD
	damage_build = ENFORCER_DAMAGE_BUILD
	display_name = "Kronos Kings enforcer"
	body_description = "A Kronos King, the size of a door, face down beside the toll gate. The pole's still in his fist. Amber stains crust round the port in his shoulder."
	loot = {"imperial_kin": 25, "scrap": 1, "scaffold_pole": 1}
	voice_pitch = 0.68
	faction = "kronos_kings"
	shows_tag = true
	nameplate_detail = "Kings' toll"
	ambush_lines = ["Toll's twenty. Pay or bleed.", "Kings' stair, rat.", "Wrong answer.", "Get him!"]
	hurt_lines = ["Heh.", "Tickles.", "That it?"]
	armor_lines = ["My turn.", "Kronos, baby!", "ENOUGH."]
	taunt_lines = ["Should've paid.", "Twenty Kin. Was it worth it?", "I'll fold you up.", "Lift, bro. Lift.", "Who let the rat up here?"]
	dodge_lines = ["Slow.", "Nope.", "Ha!"]
	haymaker_lines = ["HRRAAGH!", "CROWN HIM!"]
	win_lines = ["Toll's still twenty.", "Drag him down the stairs.", "Should've paid, rat."]
	give_up_lines = ["Yeah, run.", "Come back with twenty."]


func _ready() -> void:
	ambush_zone = AABB()
	add_to_group(crew)
	super._ready()
	_model.add_clip_library(NPC_CLIPS, "npc")
	_model.use_clip("idle", "Idle_Tough")
	_fists.reach = POLE_REACH
	_fists.hit_radius = POLE_RADIUS
	if _pole:
		# Everything with the hand the pole's in.
		_fists.held_reach = POLE_HELD
		_fists.combos = POLE_COMBOS
		_kicks = false
	engaged_changed.connect(_on_engaged_changed)
	if dialogue_id != "":
		var zone := NpcTalkZone.new()
		zone.name = "TalkZone"
		zone.npc = self
		zone.radius = TALK_RADIUS
		zone.marker_height = TALK_MARKER_HEIGHT
		add_child(zone)


func take_hit(damage: float, attacker: Node3D, direction: Vector3) -> void:
	super.take_hit(damage, attacker, direction)
	_call_crew()


func _apply_look(model: Node3D) -> void:
	var character := model as CharacterModel
	if character == null:
		return
	NpcLook.apply(character, look)
	var skeleton: Skeleton3D = null
	for node in character.find_children("*", "Skeleton3D", true, false):
		skeleton = node
		break
	if skeleton:
		_attach_pole(skeleton)


## His kit is the NPC wardrobe's, not the thug's equipment,
## so a stripped body stays dressed.
func _show_worn(_model_node: Node3D, _worn: Equipment) -> void:
	pass


func _outfit() -> Dictionary:
	return {"face": "kings_rag", "hands": "knuckle_wraps", "feet": "hobnail_boots"}


func _on_engaged_changed(engaged: bool) -> void:
	if engaged:
		_call_crew()


## Sets off everyone else on the post, if it's the player who's started.
func _call_crew() -> void:
	if _calling_crew or state == State.DOWN or _quarry != null:
		return
	_calling_crew = true
	for node in get_tree().get_nodes_in_group(crew):
		if node != self and node is Thug:
			(node as Thug).provoke()
	_calling_crew = false


## A length of scaffold pole with tape round the grip and a welded lump on
## the end. It isn't fixed to the hand bone (the punch clips would swing it
## about like a baton): it follows the right fist, and is aimed each frame
## (_aim_pole). Off guard he leans on it like a staff, its end on the floor
## beside his boot; in a fight he holds it across both fists with the end in
## your face, and thrusts or swings it with every punch.
func _attach_pole(skeleton: Skeleton3D) -> void:
	var bone := skeleton.find_bone("hand_r")
	if bone == -1 or _pole != null:
		return
	_skeleton = skeleton
	_hand_bone = bone
	_left_hand = skeleton.find_bone("hand_l")
	# The grip in the hand bone's own space, from the rest pose: through the
	# curled fingers, a little toward the thumb.
	var index := skeleton.get_bone_global_rest(skeleton.find_bone("index_01_r")).origin
	var pinky := skeleton.get_bone_global_rest(skeleton.find_bone("pinky_01_r")).origin
	var thumb := skeleton.get_bone_global_rest(skeleton.find_bone("thumb_01_r")).origin
	var grip := (index + pinky) / 2.0 + (thumb - (index + pinky) / 2.0) * 0.35
	_grip_in_bone = skeleton.get_bone_global_rest(bone).affine_inverse() * grip
	var steel := StandardMaterial3D.new()
	steel.albedo_color = POLE_COLOR
	steel.metallic = 0.7
	steel.roughness = 0.45
	var tape := StandardMaterial3D.new()
	tape.albedo_color = Color(0.35, 0.06, 0.05)
	tape.roughness = 0.95
	# Along local +Y: the grip at the origin, POLE_FRONT out to the lump.
	_pole = Node3D.new()
	_pole.name = "Pole"
	_pole.top_level = true
	add_child(_pole)
	if Weapons.mesh("scaffold_pole"):
		# The same pole the player can carry off him.
		_pole.add_child(Weapons.make_model("scaffold_pole"))
		return
	var mid := (POLE_FRONT - POLE_BACK) / 2.0
	_pole.add_child(_rod(steel, 0.022, POLE_FRONT + POLE_BACK, Transform3D(Basis.IDENTITY, Vector3(0.0, mid, 0.0))))
	_pole.add_child(_rod(tape, 0.026, 0.22, Transform3D.IDENTITY))
	_pole.add_child(_rod(steel, 0.045, 0.12, Transform3D(Basis.IDENTITY, Vector3(0.0, POLE_FRONT - 0.06, 0.0))))


func _process(delta: float) -> void:
	_aim_pole(delta)


# --- Talking (what NpcTalkZone, NpcActionMenu and DialogueBox ask of an Npc) ---

func shown_name() -> String:
	return display_name if dialogue_id == "" or DialogueState.knows(npc_id) else role


func nameplate_info() -> Dictionary:
	var info := super.nameplate_info()
	info["title"] = shown_name()
	return info


func examine_text() -> String:
	return examine


## True when he's in no state to chat: fighting, or down.
func is_fighting() -> bool:
	return _engaged or state == State.DOWN


func start_fight(_foe: Node3D) -> void:
	provoke()


func face(point: Vector3) -> void:
	_face_point = point


## Npc's: he only walks when he's fighting or going home, and
## _return_home() waits for the conversation.
func stop() -> void:
	pass


func stop_action() -> void:
	pass


func _return_home(delta: float) -> Vector3:
	# A fight on his way may have left him the wrong side of a gate.
	if in_conversation or (is_on_the_way() and not _way_is_clear()):
		return Vector3.ZERO
	# Nor may he be able to stand just where it began: under the gate, say.
	if is_on_the_way() and global_position.distance_to(home) < LEG_NEAR:
		home = global_position
	return super._return_home(delta)


## Turns to `target` and keeps an eye on them for a while: someone's
## talking to him.
func face_toward(target: Node3D, seconds := 8.0) -> void:
	_attend = target
	_attend_left = seconds


# --- Shifts (what GuardRota asks of a guard) -----------------------------------------

## Within this of a point on the way, he makes for the next.
const LEG_REACHED := 0.35
const SHIFT_PACE := 1.45
const LEG_STUCK := 1.2
## Stuck this near a point on the way, that'll do: something's on it.
const LEG_NEAR := 1.2


func report_in(at: Vector3, facing: Vector3) -> void:
	turn_out(at)
	home = at
	lurk_facing = facing
	_model.snap_facing(facing)
	if _post_note != "":
		nameplate_detail = _post_note


func turn_out(at: Vector3) -> void:
	_legs.clear()
	home = at
	global_position = at
	velocity = Vector3.ZERO
	state = State.LURK
	process_mode = Node.PROCESS_MODE_INHERIT
	show()
	add_to_group(crew)
	add_to_group(GameMusic.ENEMY_GROUP)


func turn_in() -> void:
	_legs.clear()
	tire(false)
	remove_from_group(crew)
	remove_from_group(GameMusic.ENEMY_GROUP)
	hide()
	process_mode = Node.PROCESS_MODE_DISABLED


func set_off(points: Array[Vector3], note: String) -> void:
	if _post_note == "":
		_post_note = nameplate_detail
	nameplate_detail = note if note != "" else _post_note
	_to_the_spot = note == ""
	_legs = points.duplicate()
	_leg_stuck = 0.0
	_attend_left = 0.0


func is_on_the_way() -> bool:
	return not _legs.is_empty()


func is_spoken_for() -> bool:
	return in_conversation or _engaged or state != State.LURK


func is_lost() -> bool:
	return state == State.DOWN


func tire(tired: bool) -> void:
	if tired == _tired:
		return
	_tired = tired
	_model.use_clip("idle", "npc/Idle_Weary" if tired else "Idle_Tough")


func _lurk() -> Vector3:
	return super._lurk() if _legs.is_empty() else _walk_on()


## Along the way to wherever he's been sent. A fight on the way has him come
## back to where it started, and carry on from there.
func _walk_on() -> Vector3:
	home = global_position
	var way := _flat(_legs[0] - global_position)
	while way.length() < LEG_REACHED:
		_legs.remove_at(0)
		if _legs.is_empty():
			return Vector3.ZERO
		way = _flat(_legs[0] - global_position)
	if in_conversation or not _way_is_clear():
		_leg_stuck = 0.0
		return Vector3.ZERO
	# Somebody stood in the way, or something too low for the navigation to go
	# round: round it by whichever side there's room.
	var delta := get_physics_process_delta_time()
	_leg_stuck = _leg_stuck + delta if Vector2(velocity.x, velocity.z).length() < SHIFT_PACE * 0.3 else 0.0
	if _leg_stuck > LEG_STUCK:
		_leg_stuck = 0.0
		if way.length() < LEG_NEAR and (_legs.size() > 1 or not _to_the_spot):
			_legs.remove_at(0)
			if _legs.is_empty():
				return Vector3.ZERO
		var side := way.normalized().cross(Vector3.UP)
		if _room(side, 1.5) < _room(-side, 1.5):
			side = -side
		_unstick_dir = (side - way.normalized() * 0.3).normalized()
		_unstick_left = UNSTICK_TIME
	lurk_facing = way.normalized()
	return lurk_facing * SHIFT_PACE


## Something of theirs he has to have opened for him first.
func _way_is_clear() -> bool:
	return true


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if _engaged or (state != State.LURK and not in_conversation):
		_attend_left = 0.0
		return
	var facing := lurk_facing
	if in_conversation and _face_point != Vector3.INF:
		facing = _face_point - global_position
		_model.look_at_point(_face_point + Vector3.UP * 1.6)
	elif _attend_left > 0.0 and is_instance_valid(_attend):
		_attend_left -= delta
		facing = _attend.global_position - global_position
		_model.look_at_point(_attend.global_position + Vector3.UP * 1.6)
	facing.y = 0.0
	if facing.length_squared() > 0.0001:
		_model.face_direction(facing.normalized(), delta * 0.5)


func _aim_pole(delta: float) -> void:
	if _pole == null or not is_instance_valid(_skeleton):
		return
	var grip := _skeleton.global_transform * (_skeleton.get_bone_global_pose(_hand_bone) * _grip_in_bone)
	var facing := _pole_facing()
	var right := facing.cross(Vector3.UP).normalized()
	var fighting := _engaged and state != State.DOWN
	_guard_blend = move_toward(_guard_blend, 1.0 if fighting else 0.0, delta * 4.0)
	# Off guard: straight down beside the boot, leaning out a touch.
	var staff := (Vector3.DOWN + facing * 0.12 + right * 0.1).normalized()
	# On guard: across both fists, its end out in front of him at your face.
	var guard := (facing * 0.85 - right * 0.4 + Vector3.UP * 0.12).normalized()
	if _left_hand >= 0:
		var left := _skeleton.global_transform * _skeleton.get_bone_global_pose(_left_hand).origin
		var across := left - grip
		if across.length() > 0.1 and across.dot(facing) > 0.0:
			guard = (across.normalized() + facing * 0.35 + Vector3.UP * 0.1).normalized()
	_pole_guard = _pole_guard.slerp(guard, 1.0 - exp(-14.0 * delta)) if _pole_guard != Vector3.ZERO else guard
	guard = _pole_guard
	if _fists and _fists.is_swinging():
		guard = _swung(_fists.move_name(), _fists.move_time(), guard, facing, right)
		_pole_guard = guard
	var axis := staff.slerp(guard, smoothstep(0.0, 1.0, _guard_blend))
	if state == State.DOWN:
		axis = (facing + Vector3.DOWN * 0.1).normalized()
	# Leaning on it, the hand slides down the pole until the end rests on
	# the floor.
	var origin := grip
	if axis.y < -0.2:
		var to_floor := (grip.y - global_position.y - 0.03) / -axis.y
		origin -= axis * maxf(POLE_FRONT - to_floor, 0.0)
	_pole.global_transform = Transform3D(_basis_along(axis), origin)


## Where the pole points through a swing: a thrust with a cross, and with a
## haymaker cocked back over the shoulder and brought round.
func _swung(move: String, time: float, from: Vector3, facing: Vector3, right: Vector3) -> Vector3:
	var lands: float = Fists.MOVES[move]["impact"] if Fists.MOVES.has(move) else 0.3
	var aim := (facing - right * 0.05 + Vector3.UP * (-0.25 if move == "punch_body_cross" else 0.05)).normalized()
	if move != "punch_haymaker":
		return from.slerp(aim, smoothstep(0.0, lands, time)).normalized()
	var cocked := (Vector3.UP * 0.75 - facing * 0.45 + right * 0.55).normalized()
	if time < lands * 0.55:
		return _pole_guard.slerp(cocked, smoothstep(0.0, lands * 0.55, time)).normalized()
	var around := (facing * 0.6 - right * 0.8).normalized()
	if time < lands:
		return cocked.slerp(aim, smoothstep(lands * 0.55, lands, time)).normalized()
	return aim.slerp(around, smoothstep(lands, lands + 0.2, time)).normalized()


## Which way he's squared up: at the player in a fight, else where he's
## walking, else the way he faces on his post.
func _pole_facing() -> Vector3:
	var flat := Vector3.ZERO
	if _engaged and is_instance_valid(_player):
		flat = _player.global_position - global_position
	elif Vector2(velocity.x, velocity.z).length() > 0.5:
		flat = velocity
	elif _model:
		flat = -_model.global_basis.z
	else:
		flat = lurk_facing
	flat.y = 0.0
	return flat.normalized() if flat.length_squared() > 0.0001 else Vector3.FORWARD


static func _rod(material: Material, radius: float, length: float, xform: Transform3D) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 8
	mesh.rings = 1
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.transform = xform
	return instance


## A basis whose Y axis runs along `direction` (cylinders stand along Y).
static func _basis_along(direction: Vector3) -> Basis:
	var y := direction.normalized()
	var x := y.cross(Vector3.FORWARD)
	if x.length_squared() < 0.01:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	return Basis(x, y, x.cross(y))
