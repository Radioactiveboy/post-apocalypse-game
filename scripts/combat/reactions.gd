class_name Reactions
extends Node
## How somebody takes a blow, for anyone with a CharacterModel: they flinch
## where it lands (Flinch), and are sent back a step, staggering or stumbling
## by how hard it was and from which side; the hardest take them off their
## feet, and they lie there a moment and get up. Killed, they go down one of
## several ways and lie limp (LimpBody).
##
## The clips are motion capture (assets/characters/reactions.glb, made by
## tools/character/hit_clips.py) and say themselves how far the body goes, so
## the feet don't slide: whoever owns this adds push() to their velocity.
##
## Owned by the body: Reactions.on(self, model), then hit() from take_hit()
## and die() when they're killed.

const NODE_NAME := "Reactions"
const CLIPS_PATH := "res://assets/characters/reactions.glb"
const LIBRARY := "reactions"
## Each way of being sent back: how fast it's played, and seconds of it until
## they've got their feet back.
const STAGGERS := {
	"hit_step": [1.15, 0.5], "stagger_back": [1.3, 0.85], "stumble_back": [1.2, 1.05],
	"stagger_left": [1.1, 0.6], "stagger_right": [1.1, 0.6], "stagger_forward": [1.2, 0.8],
}
## Each fall: how fast, and the seconds between which the clip lets go of them.
const FALLS := {
	"fall_back": [1.0, 0.45, 1.0], "fall_flat": [1.35, 0.3, 0.9], "fall_knees": [1.0, 0.85, 1.35],
	"fall_side_left": [1.0, 0.65, 1.15], "fall_side_right": [1.0, 0.65, 1.15],
}
const GET_UP_SPEED := {"get_up_back": 1.15, "get_up_face": 1.05}
## Damage from which they stagger rather than take a step, and stumble.
const STAGGER_FROM := 11.0
const STUMBLE_FROM := 20.0
## From this much a killing blow sweeps them right off their feet.
const FLATTEN_FROM := 34.0
## And throws them back this fast as well (m/s), let go of sooner.
const FLATTENED := 3.0
## A punch that flinches as far as Flinch has it.
const GOOD_PUNCH := 12.0
## Odds of being floored, from nothing at the first of these damages to MOST_ODDS at the second.
const FLOOR_FROM := 13.0
const FLOOR_SURE := 34.0
const MOST_ODDS := 0.7
## Once floored, not again for this long (s).
const FLOOR_REST := 12.0
## Seconds on the floor before they start to get up.
const LIE := Vector2(0.45, 1.1)
## Easing out of the way they lie into the clip of getting up (s).
const RISE_BLEND := 0.55
## A body that's been killed goes on moving for this long (s).
const SETTLE := 5.0
## Someone on the floor is this high to hit (m).
const LOW := 0.8

## Where the blow being dealt right now lands, or Vector3.INF: Wounds.strike()
## says, for as long as it's calling take_hit().
static var landing := Vector3.INF

## False for anyone who doesn't go down short of being killed.
var can_be_floored := true

var _body: CharacterBody3D
var _model: CharacterModel
var _limp: LimpBody
var _action := ""
var _time := 0.0
var _ends := 0.0
var _playback := 1.0
var _pushing := Vector3.ZERO
## "", "falling", "rising" or "dead".
var _phase := ""
var _left := 0.0
var _rested := 0.0
var _landed := false
var _drives := false
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _thump: AudioStreamPlayer3D
var _capsule: CapsuleShape3D
var _capsule_node: CollisionShape3D
var _stood := Vector2.ZERO  # The capsule's height, and how high it sits.
var _was_layer := -1


## The Reactions of `body`, made if there are none. Null if its model hasn't
## the skeleton for them.
static func on(body: CharacterBody3D, model: CharacterModel) -> Reactions:
	var there := body.get_node_or_null(NODE_NAME) as Reactions
	if there:
		return there
	var skeleton := model.get_skeleton()
	if skeleton == null or skeleton.find_bone("spine_02") == -1:
		return null
	there = Reactions.new()
	there.name = NODE_NAME
	there._body = body
	there._model = model
	model.add_clip_library(CLIPS_PATH, LIBRARY)
	for key: String in STAGGERS.keys() + FALLS.keys() + GET_UP_SPEED.keys():
		model.add_action(key, ["fall_back" if key == "fall_flat" else key], false, true)
	var limp := LimpBody.new()
	limp.name = "LimpBody"
	skeleton.add_child(limp)
	if limp.setup(skeleton):
		limp.exclude = [body.get_rid()]
		there._limp = limp
	else:
		limp.queue_free()
	body.add_child(there)
	return there


## True while `who` is on the floor and not dead, or getting up from it.
static func is_floored(who: Node) -> bool:
	var there := who.get_node_or_null(NODE_NAME) as Reactions if is_instance_valid(who) else null
	return there != null and there._phase in ["falling", "rising"]


## True while `who` is on the floor for any reason, or getting up from it.
static func is_down(who: Node) -> bool:
	var there := who.get_node_or_null(NODE_NAME) as Reactions if is_instance_valid(who) else null
	return there != null and there._phase != ""


func _ready() -> void:
	_thump = AudioStreamPlayer3D.new()
	_thump.bus = &"SFX"
	_thump.stream = CombatSounds.hit(true)
	_thump.pitch_scale = 0.55
	_thump.volume_db = -6.0
	_body.add_child.call_deferred(_thump)
	for child in _body.get_children():
		var node := child as CollisionShape3D
		if node and node.shape is CapsuleShape3D:
			_capsule_node = node
			_capsule = node.shape
			_stood = Vector2(_capsule.height, node.position.y)
			break


# --- Taking it --------------------------------------------------------------------

## A blow of `damage` going `direction`: flinches, and is sent back. Returns
## how long they're reeling from it (s).
func hit(damage: float, direction: Vector3) -> float:
	flinch(damage, direction)
	if _phase != "":
		return 0.0
	var way := _side_of(direction)
	var key := "hit_step"
	if way == "left" or way == "right":
		key = "stagger_" + way
	elif way == "ahead":
		key = "stagger_forward"
	elif damage >= STUMBLE_FROM:
		key = "stumble_back"
	elif damage >= STAGGER_FROM:
		key = "stagger_back"
	return stagger(key)


## Only the flinch, on their feet where they are.
func flinch(damage: float, direction: Vector3) -> void:
	_model.flinch(direction, landing, clampf(damage / GOOD_PUNCH, 0.35, 1.7))


## Plays one of STAGGERS. Returns how long it is until they've their feet back.
func stagger(key: String) -> float:
	if _phase != "" or not _model.has_action(key):
		return 0.0
	_playback = STAGGERS[key][0]
	_begin(key, float(STAGGERS[key][1]))
	return _ends / _playback


## Whether a blow of `damage` should take them off their feet, with `share`
## of their health left (0 to 1).
func should_fall(damage: float, share: float, rng: RandomNumberGenerator) -> bool:
	if not can_be_floored or _phase != "" or _rested > 0.0 or _limp == null or damage < FLOOR_FROM or not _body.is_on_floor():
		return false
	var odds := remap(clampf(damage, FLOOR_FROM, FLOOR_SURE), FLOOR_FROM, FLOOR_SURE, 0.08, MOST_ODDS)
	return rng.randf() < odds * (1.35 if share < 0.35 else 1.0)


## Off their feet, but not out: drive advance() until they're up.
func knock_down(damage: float, direction: Vector3) -> void:
	flinch(damage, direction)
	_fall(damage, direction)
	_phase = "falling"
	_left = _length() / _playback + randf_range(LIE.x, LIE.y)
	_rested = FLOOR_REST
	_lower(true)


## Killed (or out cold): goes down and stays there. The body's moved from here
## unless the owner goes on doing that itself, with push() (`driven`).
func die(damage: float, direction: Vector3, driven := false) -> void:
	if _phase == "falling" or _model.current_action().begins_with("fall_"):
		pass  # On the floor already.
	else:
		if _phase == "rising":
			_lower(false)
		flinch(damage, direction)
		_fall(damage, direction)
	_phase = "dead"
	_drives = not driven
	_left = SETTLE
	if _drives:
		# In nobody's way, but the walls are still in his.
		_was_layer = _body.collision_layer
		_body.collision_layer = 0


## Back to standing at once, as if nothing had happened.
func reset() -> void:
	if _limp:
		_limp.stop()
	if _phase in ["falling", "rising"]:
		_lower(false)
	if _was_layer != -1:
		_body.collision_layer = _was_layer
		_was_layer = -1
	if _phase != "" or _action != "":
		_model.end_action()
	_phase = ""
	_action = ""
	_pushing = Vector3.ZERO


## Breaks off a stagger (to dodge out of it).
func stop() -> void:
	if _phase == "":
		_action = ""
		_pushing = Vector3.ZERO


## True while they're being sent back, or are down.
func is_reeling() -> bool:
	return _action != "" or _phase != ""


## Out cold on the floor, comes round and gets up. advance() says when it's done.
func come_round() -> void:
	if _limp == null:
		reset()
		return
	if _was_layer != -1:
		_body.collision_layer = _was_layer
		_was_layer = -1
	_rise()


# --- Moving with it ---------------------------------------------------------------

## Once every physics frame, from whoever moves the body: how fast this has
## it going (m/s, in the world). Turns the model as well, if the clip does.
func push(delta: float) -> Vector3:
	_rested = maxf(_rested - delta, 0.0)
	_pushing = Vector3.ZERO
	if _action == "" or delta <= 0.0:
		return _pushing
	var before := _model.travel_at(_action, _time)
	_time += delta * _playback
	var after := _model.travel_at(_action, _time)
	_model.rotation.y += after.y - before.y
	var moved := Vector3(after.x - before.x, 0.0, after.z - before.z)
	# As the clip faced at the start, turned by as much as it has turned since.
	var facing := Basis(Vector3.UP, _model.global_rotation.y - after.y)
	_pushing = facing * moved * _model.global_basis.get_scale().z / delta
	if not _landed and FALLS.has(_action) and _time >= float(FALLS[_action][1]):
		_landed = true
		_thump.play()
	if _time >= _ends:
		if STAGGERS.has(_action):
			_model.end_action()
		_action = ""
	return _pushing


## Once every physics frame while floored. True once they're back on their feet.
func advance(delta: float) -> bool:
	match _phase:
		"falling":
			_left -= delta
			if _left <= 0.0:
				_rise()
		"rising":
			_left -= delta
			if _left <= _length() / _playback * 0.35 and _is_low():
				_lower(false)
			if _left <= 0.0:
				_phase = ""
				_action = ""
				_model.end_action()
	return _phase == ""


func _physics_process(delta: float) -> void:
	if _phase != "dead" or not _drives:
		return
	_left -= delta
	var going := push(delta)
	_body.velocity = Vector3(going.x, 0.0 if _body.is_on_floor() else _body.velocity.y - _gravity * delta, going.z)
	_body.move_and_slide()
	if _left <= 0.0:
		_drives = false
		_body.velocity = Vector3.ZERO
		if _capsule_node:
			_capsule_node.disabled = true


# --- Saves ------------------------------------------------------------------------

## How a body lies, for its owner's save_state().
func save_state() -> Dictionary:
	if _phase != "dead" or _limp == null:
		return {}
	return {"fall": _model.current_action(), "lies": _limp.save_state()}


## Lying dead as it was saved; `saved` is empty in a save from before bodies
## fell more than the one way.
func load_state(saved: Dictionary) -> void:
	_phase = "dead"
	_drives = false
	var fall: String = saved.get("fall", "")
	if not FALLS.has(fall) or _limp == null:
		_model.hold_end("death")
		return
	_model.hold_end(fall)
	_limp.load_state(saved["lies"])


# --- Inside -----------------------------------------------------------------------

func _begin(key: String, ends: float) -> void:
	_action = key
	_time = 0.0
	_ends = ends
	_model.play_action(key, _playback)


func _length() -> float:
	return _model.action_length()


func _fall(damage: float, direction: Vector3) -> void:
	var keys: Array[String] = []
	match _side_of(direction):
		"ahead":
			keys = ["fall_knees"]
		"left":
			keys = ["fall_side_left", "fall_side_left", "fall_knees"]
		"right":
			keys = ["fall_side_right", "fall_side_right", "fall_knees"]
		_:
			keys = ["fall_back", "fall_back", "fall_side_left", "fall_side_right", "fall_knees"]
			if damage >= FLATTEN_FROM:
				keys = ["fall_flat", "fall_back"]
	var key: String = keys.pick_random()
	_playback = FALLS[key][0]
	_landed = false
	_begin(key, INF)
	_ends = _length()
	if _limp:
		_limp.drop(float(FALLS[key][1]) / _playback, float(FALLS[key][2]) / _playback, direction.normalized() * FLATTENED if key == "fall_flat" else Vector3.ZERO)


func _rise() -> void:
	# From wherever the body slid to, facing whichever way it lies.
	var hips := _limp.where(LimpBody.PELVIS)
	var neck := _limp.where(LimpBody.NECK)
	var back := _limp.on_back()
	if hips != Vector3.INF:
		var away := Vector3(hips.x - _body.global_position.x, 0.0, hips.z - _body.global_position.z)
		if away.length() < 1.5:
			_body.move_and_collide(away)
		var lies := neck - hips
		if back:
			lies = -lies
		if Vector2(lies.x, lies.z).length() > 0.05:
			_model.snap_facing(lies)
	_phase = "rising"
	var key := "get_up_back" if back else "get_up_face"
	_playback = GET_UP_SPEED[key]
	_begin(key, INF)
	_ends = _length()
	_left = _length() / _playback - CharacterModel.BLEND_TIME
	_limp.release(RISE_BLEND)


## Which way it sends them, against where they face.
func _side_of(direction: Vector3) -> String:
	direction.y = 0.0
	var local := _model.global_basis.orthonormalized().inverse() * direction
	if absf(local.x) > absf(local.z) * 1.2:
		return "right" if local.x > 0.0 else "left"
	return "back" if local.z >= 0.0 else "ahead"


func _is_low() -> bool:
	return _capsule != null and _capsule.height <= LOW + 0.01


func _lower(low: bool) -> void:
	if _capsule == null:
		return
	_capsule.height = LOW if low else _stood.x
	_capsule_node.position.y = LOW * 0.5 if low else _stood.y
