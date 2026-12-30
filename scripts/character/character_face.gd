class_name CharacterFace
extends Node
## Brings a character's face to life: they blink, look about and at people,
## move their mouths with what they say, scowl in a fight, wince when hit and
## go slack when they're out cold. CharacterModel makes one for every model.
##
## The movement is blend shapes from MakeHuman (FaceExpressions). Only faces
## near the camera have them (WAKE, and MOST at a time): the head's meshes are
## copied with the shapes in, a little each frame, and put back as they were
## when the camera leaves. The skin of the face is cut out of the body for it,
## as a mesh of its own, so the rest of the body doesn't carry the shapes.
##
## Mostly it works out what to do from the character: whether they're fighting,
## hurt, dead, talking. To tell it something, find it with of() (anything the
## character owns will do) and set `mood`, or call wince(), speak() or talk().

const EXPRESSIONS_PATH := "res://assets/characters/face_expressions.res"
const PARTS: Array[String] = ["survivor_eyebrow002", "survivor_eyelashes02", "survivor_high-poly", "survivor_teeth_base", "survivor_tongue01"]
const BODIES: Array[String] = ["survivor_npcbody", "survivor_body"]
const SHAPES: Array[String] = [
	"blink", "blink_half", "squint", "wide", "look_up", "look_down", "look_left", "look_right",
	"brow_down", "brow_in", "brow_out", "sneer", "jaw", "smile", "smirk", "frown", "stretch", "bare", "press",
	"say_aa", "say_E", "say_I", "say_O", "say_U", "say_PP", "say_FF", "say_SS", "say_CH", "say_DD",
]
## The ones speech needs the use of, and how much of a mood's it leaves.
const MOUTH := {"jaw": 0.3, "smile": 0.6, "smirk": 0.6, "frown": 0.6, "stretch": 0.5, "bare": 0.5, "press": 0.0}

## How a feeling looks. "lids" is how far shut the eyes stay.
const MOODS := {
	"calm": {},
	"friendly": {"smile": 0.28, "squint": 0.15, "brow_out": 0.12},
	"stern": {"brow_down": 0.45, "squint": 0.25, "press": 0.25, "frown": 0.15},
	"angry": {"brow_down": 1.0, "squint": 0.55, "sneer": 0.75, "frown": 0.12, "bare": 0.3, "press": 0.2},
	"scared": {"wide": 0.8, "brow_in": 0.9, "brow_out": 0.35, "stretch": 0.45, "jaw": 0.1},
	"hurting": {"brow_down": 0.4, "brow_in": 0.55, "squint": 0.4, "stretch": 0.35, "jaw": 0.12, "bare": 0.2, "lids": 0.15},
	"asleep": {"lids": 1.0, "jaw": 0.06},
	"dead": {"lids": 0.72, "jaw": 0.2, "brow_in": 0.15},
	# These two come and go with a blow, given or taken.
	"effort": {"brow_down": 1.0, "squint": 0.6, "sneer": 0.8, "bare": 0.9, "stretch": 0.5, "jaw": 0.12},
	"pain": {"brow_down": 0.8, "brow_in": 0.35, "squint": 1.0, "sneer": 0.6, "stretch": 0.9, "bare": 0.7, "jaw": 0.28, "lids": 0.75},
}

## Vowel (DialogueVoice.VOWELS) -> [mouth shape, how much, how far the jaw drops besides].
const VOWEL_MOUTHS := {
	"a": ["say_aa", 0.8, 0.1], "e": ["say_E", 1.0, 0.14], "i": ["say_I", 0.9, 0.05],
	"o": ["say_O", 1.2, 0.14], "u": ["say_U", 1.3, 0.05], "@": ["say_E", 0.7, 0.1],
}
## Consonant (DialogueVoice.CONSONANTS) -> mouth shape.
const CONSONANT_MOUTHS := {
	"b": "say_PP", "p": "say_PP", "m": "say_PP", "f": "say_FF", "v": "say_FF", "s": "say_SS", "z": "say_SS", "c": "say_SS", "x": "say_SS",
	"sh": "say_CH", "j": "say_CH", "r": "say_CH", "d": "say_DD", "t": "say_DD", "n": "say_DD", "l": "say_DD",
	"g": "say_E", "k": "say_E", "q": "say_U", "w": "say_U", "y": "say_I",
}
## Seconds a mouth stays on a vowel for the next syllable to come, and takes to shut.
const VOWEL_HOLD := 0.1

## Metres from the camera a face starts, and stops, being worth moving.
const WAKE := 9.0
const SLEEP := 11.0
const MOST := 8
const MOST_WEB := 5
## Milliseconds a frame that go on getting a face ready.
const BUILD_MS := 1.5
## Kept from one judgement of how they feel to the next (seconds).
const JUDGE_EVERY := 0.15

## The eyes: how far a full look_* turns them, and as far as they'll go.
const LOOK_FULL := deg_to_rad(25.0)
const LOOK_YAW := deg_to_rad(33.0)
const LOOK_PITCH := deg_to_rad(22.0)
## Something further round than this isn't watched out of the corner of an eye.
const LOOK_GIVE_UP := deg_to_rad(58.0)
const SACCADE := deg_to_rad(480.0)
## People this near are worth a glance.
const GLANCE_DISTANCE := 7.0
## Lids don't have to meet all the way along: the lashes close the rest.
const LASHES := 0.85
const BLINK_SHUT := 0.07
const BLINK_HOLD := 0.03
const BLINK_OPEN := 0.15

## Seconds they stay worked up after a blow, either way.
const RILED := 6.0
const OWNER_META := &"character_face"
## Worn over the mouth: it moves less under these.
const MUFFLES: Array[String] = ["mouth_protection", "ski_mask", "facerag", "respirator", "wornmask"]

static var _expressions: FaceExpressions
static var _index := {}  # shape -> its place in SHAPES
static var _poses := {}  # mood -> PackedFloat32Array
static var _place := PackedInt32Array()  # body vertex -> its place in the face's skin, or -1
static var _splits := {}  # hash of a body's triangles -> [face's, the rest's]
static var _awake: Array[CharacterFace] = []
static var _building: CharacterFace
## The longest one step of getting a face ready has taken, in microseconds.
static var slowest_job := 0

## A key of MOODS to hold, whatever's going on; "" to work it out.
var mood := ""

var _model: CharacterModel
var _skeleton: Skeleton3D
var _watch: HeadWatch
var _head_bone := -1
var _owner: Node
var _engaged := false

## What's been swapped: [MeshInstance3D, its own mesh, the mesh put in].
var _swapped: Array[Array] = []
## [MeshInstance3D, PackedInt32Array of places in SHAPES, by blend shape].
var _parts: Array[Array] = []
var _skin_of: MeshInstance3D
var _skin: MeshInstance3D
var _jobs: Array[Callable] = []
var _ready_to_move := false
var _far_check := 0.0
## How much of a full "blink" it takes to shut this face's eyes.
var _lid_reach := 1.0
var _muffle := 1.0

var _rest := PackedFloat32Array()  # their face when nothing's going on
var _feel := PackedFloat32Array()
var _say := PackedFloat32Array()
var _shown := PackedFloat32Array()
var _rest_lids := 0.0
var _lids := 0.0
var _judge := 0.0
var _state := "calm"
var _pain := 0.0
var _effort := 0.0
var _riled := 0.0
var _last_action := ""
var _accent := 0.0

var _aim := Vector2.ZERO  # yaw to their left, pitch up
var _aim_to := Vector2.ZERO
var _drift := Vector2.ZERO
var _next_look := 0.0
var _next_drift := 0.0
var _averted := 0.0
var _glance: Node3D
var _next_blink := 1.0
var _blink := -1.0
var _blinks_left := 0

var _syllable := {}
var _syllable_time := 0.0
var _loud := 1.0
var _talking := 0.0
var _script: Array[Dictionary] = []  # talk(): syllables still to come
var _script_time := 0.0


## Notes where the head really ends up once the other modifiers (looking round,
## mostly) have moved it: a skeleton only tells its modifiers.
class HeadWatch extends SkeletonModifier3D:
	var bone := -1
	var head := Transform3D.IDENTITY

	func _process_modification_with_delta(_delta: float) -> void:
		head = get_skeleton().get_bone_global_pose(bone)


## The face of whoever `node` is or belongs to, or null.
static func of(node: Node) -> CharacterFace:
	while node != null:
		if node.has_meta(OWNER_META):
			var found: Variant = node.get_meta(OWNER_META)
			return found as CharacterFace if is_instance_valid(found) else null
		node = node.get_parent()
	return null


func setup(model: CharacterModel, skeleton: Skeleton3D) -> void:
	_model = model
	_skeleton = skeleton
	_head_bone = skeleton.find_bone("head")
	_owner = model.get_parent()
	model.set_meta(OWNER_META, self)
	if _owner is CollisionObject3D:
		_owner.set_meta(OWNER_META, self)
		if _owner.has_signal("engaged_changed"):
			_owner.connect("engaged_changed", func(engaged: bool) -> void: _engaged = engaged)
	if _index.is_empty():
		for i in SHAPES.size():
			_index[SHAPES[i]] = i
		for name: String in MOODS:
			_poses[name] = _pose(MOODS[name])
	for array: PackedFloat32Array in [_rest, _feel, _say, _shown]:
		array.resize(SHAPES.size())
	_far_check = randf() * 0.5
	_next_blink = randf_range(0.5, 4.0)


func _exit_tree() -> void:
	_let_go()


static func _pose(shapes: Dictionary) -> PackedFloat32Array:
	var pose := PackedFloat32Array()
	pose.resize(SHAPES.size())
	for shape: String in shapes:
		if _index.has(shape):
			pose[_index[shape]] = shapes[shape]
	return pose


# --- Being told things ---------------------------------------------------------

## A blow landed on them.
func wince() -> void:
	_pain = 1.0
	_riled = RILED
	_script.clear()


## Moves the mouth to a syllable of DialogueVoice's as it's played.
func speak(syllable: AudioStream, pitch := 1.0, db := 0.0) -> void:
	if syllable != null and syllable.has_meta(DialogueVoice.MOUTH_META):
		_script.clear()
		_start_syllable(syllable.get_meta(DialogueVoice.MOUTH_META), pitch, db)


## Mouths `text` with no voice to go by (what's shouted in a fight).
func talk(text: String, voice := {}) -> void:
	_script.clear()
	_script_time = 0.0
	var pace := DialogueVoice.chars_per_second(voice) * 0.7
	for said in DialogueVoice.plan(text, voice):
		var at: int = said["at"]
		var mouth := {"onset": "", "vowel": "@", "to": "", "coda": false, "onset_len": 0.05, "vowel_len": 0.09}
		var i := at
		while i < text.length() and text[i].to_lower() != text[i].to_upper():
			var letter := text[i].to_lower()
			if letter in "aeiou":
				mouth["vowel"] = letter
				break
			if mouth["onset"] == "":
				mouth["onset"] = "sh" if text.substr(i, 2).to_lower() in ["sh", "ch"] else letter
			i += 1
		_script.append({"at": at / pace, "mouth": mouth, "pitch": said["pitch"], "db": said["db"]})


## Puts every mesh back as it was, before they're dressed or given another face.
func reset() -> void:
	_let_go()
	_far_check = 0.0


func _start_syllable(mouth: Dictionary, pitch: float, db: float) -> void:
	_syllable = mouth
	_syllable_time = 0.0
	_loud = clampf(1.0 + db * 0.06, 0.6, 1.35)
	_talking = 1.0
	if pitch > 1.07 or db > 2.5:
		_accent = maxf(_accent, clampf((pitch - 1.0) * 4.0 + db * 0.05, 0.3, 0.8))


# --- Every frame ---------------------------------------------------------------

func _process(delta: float) -> void:
	_far_check -= delta
	if _far_check <= 0.0:
		_far_check = randf_range(0.25, 0.4)
		_check_distance()
	if not _jobs.is_empty():
		_build()
	if not _ready_to_move:
		return
	# Nothing to see from behind them, or behind the camera.
	delta = minf(delta, 0.1)
	if not _still_dressed():
		reset()
		return
	_judge -= delta
	if _judge <= 0.0:
		_judge = JUDGE_EVERY
		_state = _how_they_feel()
	_feelings(delta)
	_mouth(delta)
	_eyes(delta)
	_show()


## Wakes up when the camera's near enough and there's room, and lets go when it
## isn't.
func _check_distance() -> void:
	var distance := _distance()
	if _ready_to_move or not _jobs.is_empty():
		if distance > SLEEP:
			_let_go()
		return
	if distance > WAKE or _head_bone == -1 or not _model.is_visible_in_tree():
		return
	var most := MOST_WEB if OS.has_feature("web") else MOST
	if _awake.size() >= most:
		var furthest := _awake[0]
		for face in _awake:
			if face._distance() > furthest._distance():
				furthest = face
		if furthest._distance() < distance + 1.5:
			return
		furthest._let_go()
	_wake()


func _distance() -> float:
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	return camera.global_position.distance_to(_model.global_position + Vector3.UP * 1.6) if camera else INF


func _how_they_feel() -> String:
	var action := _model.current_action()
	var acting := action != "" and not _model.is_action_done()
	if acting and action != _last_action:
		if action.begins_with("hit"):
			wince()
		elif _is_blow(action):
			_effort = 1.0
			_riled = RILED
	_last_action = action if acting else ""
	var stats: Variant = _owner.get("stats") if is_instance_valid(_owner) else null
	if stats is SurvivalStats and (stats as SurvivalStats).dead:
		return "dead"
	if mood != "":
		return mood
	if action == "death":
		return "asleep" if stats == null else "dead"
	if _engaged or _model.get("fighting") == true:
		return "angry"
	if stats is SurvivalStats and (stats as SurvivalStats).health < 30.0 and _owner.is_in_group(Npc.PLAYER_GROUP):
		return "hurting"
	if _riled > 0.0:
		return "stern"
	if is_instance_valid(_owner) and _owner.get("in_conversation") == true:
		return "stern" if _owner is Thug else "friendly"
	return "calm"


static func _is_blow(action: String) -> bool:
	for start: String in ["punch", "kick", "swing", "strike", "slam", "jab"]:
		if action.contains(start):
			return true
	return false


func _feelings(delta: float) -> void:
	_riled = maxf(_riled - delta, 0.0)
	_pain = maxf(_pain - delta / 0.75, 0.0)
	_effort = maxf(_effort - delta / 0.45, 0.0)
	_accent = maxf(_accent - delta / 0.6, 0.0)
	var still := _state in ["dead", "asleep"]
	var pose: PackedFloat32Array = _poses[_state]
	var ease := 1.0 - exp(-(3.0 if still else 7.0) * delta)
	var pain := 0.0 if still else smoothstep(0.0, 0.55, _pain)
	var effort := 0.0 if still else smoothstep(0.0, 0.6, _effort) * (1.0 - pain)
	var hurt: PackedFloat32Array = _poses["pain"]
	var push: PackedFloat32Array = _poses["effort"]
	# A blow shows at once; a mood comes on gradually.
	var quick := 1.0 - exp(-28.0 * delta)
	var own := 0.3 if still else 1.0
	for i in SHAPES.size():
		var to := maxf(_rest[i] * own, pose[i])
		var rate := ease
		if pain > 0.0:
			to = lerpf(to, hurt[i], pain)
			rate = quick
		if effort > 0.0:
			to = lerpf(to, push[i], effort)
			rate = quick
		_feel[i] += (to - _feel[i]) * rate
	if _accent > 0.0 and not still:
		var brow: int = _index["brow_down" if _state in ["angry", "stern"] else "brow_out"]
		_feel[brow] = maxf(_feel[brow], _accent * 0.8)
	var lids: float = maxf(_rest_lids, MOODS[_state].get("lids", 0.0))
	if pain > 0.0:
		lids = lerpf(lids, MOODS["pain"]["lids"], pain)
	_lids += (lids - _lids) * (quick if pain > 0.0 else ease)


func _mouth(delta: float) -> void:
	if not _script.is_empty():
		_script_time += delta
		while not _script.is_empty() and float(_script[0]["at"]) <= _script_time:
			var said: Dictionary = _script.pop_front()
			_start_syllable(said["mouth"], said["pitch"], said["db"])
	var shape := -1
	var amount := 0.0
	var jaw := 0.0
	if not _syllable.is_empty():
		_syllable_time += delta
		var t := _syllable_time
		var onset: float = _syllable["onset_len"]
		var vowel: float = _syllable["vowel_len"]
		var first: String = _syllable["onset"]
		if t < onset and CONSONANT_MOUTHS.has(first):
			shape = _index[CONSONANT_MOUTHS[first]]
			amount = 1.15
		elif t < onset + vowel + VOWEL_HOLD:
			var second: String = _syllable["to"]
			var mouth: Array = VOWEL_MOUTHS[second if second != "" and t > onset + vowel * 0.6 else _syllable["vowel"]]
			var fade := 1.0 - 0.6 * smoothstep(onset + vowel, onset + vowel + VOWEL_HOLD, t)
			shape = _index[mouth[0]]
			amount = float(mouth[1]) * _loud * fade
			jaw = float(mouth[2]) * _loud * fade
			if _syllable["coda"] and t > onset + vowel:
				shape = _index["say_DD"]
				amount = 0.8
				jaw *= 0.4
		else:
			_syllable = {}
	if _state in ["dead", "asleep"]:
		amount = 0.0
		jaw = 0.0
	elif _syllable.is_empty():
		_talking = maxf(_talking - delta / 0.35, 0.0)
	var on := 1.0 - exp(-38.0 * delta)
	var off := 1.0 - exp(-20.0 * delta)
	for i in range(_index["say_aa"], SHAPES.size()):
		var to := amount if i == shape else 0.0
		_say[i] += (to - _say[i]) * (on if to > _say[i] else off)
	var drop: int = _index["jaw"]
	_say[drop] += (jaw - _say[drop]) * (on if jaw > _say[drop] else off)


## Where they look, in the head's own terms, and the blinking.
func _eyes(delta: float) -> void:
	if _state in ["dead", "asleep"]:
		_blink = -1.0
		return
	var goal := _model.look_goal()
	var watched := Vector2.INF
	if goal != Vector3.INF:
		watched = _angles_to(goal)
		# A look straight ahead is only where the head points.
		if absf(watched.x) > LOOK_GIVE_UP:
			watched = Vector2.INF
	_next_drift -= delta
	if _next_drift <= 0.0:
		_next_drift = randf_range(0.35, 1.4)
		_drift = Vector2(randfn(0.0, 1.3), randfn(0.0, 0.9)) * (PI / 180.0)
	_next_look -= delta
	_averted = maxf(_averted - delta, 0.0)
	if watched != Vector2.INF:
		if _next_look <= 0.0:
			_next_look = randf_range(2.5, 6.0)
			# Nobody holds a stare for ever, unless they mean it.
			if _state not in ["angry", "scared"]:
				_averted = randf_range(0.35, 1.1)
				_drift = Vector2(deg_to_rad(randf_range(8.0, 18.0)) * (1.0 if randf() < 0.5 else -1.0), deg_to_rad(randf_range(-12.0, 6.0)))
				_next_drift = _averted
		_aim_to = watched + _drift
	else:
		if _next_look <= 0.0:
			_look_about()
		if is_instance_valid(_glance) and _glance.is_inside_tree():
			var there := _angles_to(_glance.global_position + Vector3.UP * 1.6)
			if absf(there.x) < LOOK_GIVE_UP:
				_aim_to = there + _drift
	_aim_to = _aim_to.clamp(Vector2(-LOOK_YAW, -LOOK_PITCH), Vector2(LOOK_YAW, LOOK_PITCH))
	# Eyes jump rather than slide, but keep steady on what they're on.
	var far := _aim.distance_to(_aim_to)
	if far > deg_to_rad(14.0) and _blink < 0.0 and randf() < 0.2:
		_start_blink()
	_aim = _aim.move_toward(_aim_to, SACCADE * delta)

	_next_blink -= delta
	if _next_blink <= 0.0:
		_start_blink()
		_blinks_left = 1 if randf() < 0.14 else 0
	if _blink >= 0.0:
		_blink += delta
		if _blink > BLINK_SHUT + BLINK_HOLD + BLINK_OPEN:
			_blink = 0.0 if _blinks_left > 0 else -1.0
			_blinks_left = 0


func _start_blink() -> void:
	_blink = 0.0
	# Mostly a few seconds apart, now and then a good while.
	var gap := clampf(exp(randfn(1.15, 0.5)), 0.9, 9.0)
	_next_blink = gap * (1.6 if _state == "angry" else 1.0) * (0.8 if _talking > 0.0 else 1.0)


## Somewhere else to look: about the place, or at somebody.
func _look_about() -> void:
	_next_look = clampf(exp(randfn(0.55, 0.55)), 0.5, 6.0)
	_glance = null
	if randf() < 0.3:
		var around: Array[Node3D] = []
		for person: Node in get_tree().get_nodes_in_group("npcs") + get_tree().get_nodes_in_group(Npc.PLAYER_GROUP):
			if person != _owner and person is Node3D and (person as Node3D).global_position.distance_to(_model.global_position) < GLANCE_DISTANCE:
				if absf(_angles_to((person as Node3D).global_position + Vector3.UP * 1.6).x) < LOOK_YAW:
					around.append(person)
		if not around.is_empty():
			_glance = around.pick_random()
			return
	var wide := 6.0 if _model.is_moving() else 11.0
	_aim_to = Vector2(deg_to_rad(randfn(0.0, wide)), deg_to_rad(randfn(-3.0, 4.5)))


## Yaw (to their left) and pitch (up) from straight ahead of the head to a
## point in the world.
func _angles_to(point: Vector3) -> Vector2:
	# How the head has turned from its rest pose, where it faces +Z.
	var turned := _skeleton.global_transform * _watch.head * _skeleton.get_bone_global_rest(_head_bone).affine_inverse()
	var to := turned.affine_inverse() * point - _expressions.eyes
	return Vector2(atan2(to.x, to.z), atan2(to.y, Vector2(to.x, to.z).length()))


## Adds everything up and moves the meshes.
func _show() -> void:
	var out := _feel.duplicate()
	var talk := _talking
	for shape: String in MOUTH:
		var i: int = _index[shape]
		out[i] *= lerpf(1.0, MOUTH[shape], talk)
	for i in range(_index["say_aa"], SHAPES.size()):
		out[i] += _say[i]
	out[_index["jaw"]] += _say[_index["jaw"]]
	if _muffle < 1.0:
		for i in range(_index["jaw"], SHAPES.size()):
			out[i] *= _muffle

	var shut := 0.0
	if _blink >= 0.0:
		if _blink < BLINK_SHUT:
			shut = smoothstep(0.0, BLINK_SHUT, _blink)
		else:
			shut = 1.0 - smoothstep(BLINK_SHUT + BLINK_HOLD, BLINK_SHUT + BLINK_HOLD + BLINK_OPEN, _blink)
	shut = 1.0 - (1.0 - clampf(_lids, 0.0, 1.0)) * (1.0 - shut)
	var open := 1.0 - shut
	out[_index["blink"]] = shut * _lid_reach
	out[_index["blink_half"]] = 4.0 * shut * _lid_reach * maxf(1.0 - shut * _lid_reach, 0.0)
	out[_index["squint"]] *= 0.4 + 0.6 * open
	out[_index["wide"]] *= open
	# The eyes' own mesh turns all the way; the lids only while they're open.
	var turn := _aim / LOOK_FULL
	out[_index["look_left"]] = maxf(turn.x, 0.0)
	out[_index["look_right"]] = maxf(-turn.x, 0.0)
	out[_index["look_up"]] = maxf(turn.y, 0.0)
	out[_index["look_down"]] = maxf(-turn.y, 0.0)

	for part in _parts:
		var mesh := part[0] as MeshInstance3D
		var places: PackedInt32Array = part[1]
		var lids: bool = part[2]
		for b in places.size():
			var i := places[b]
			var value := out[i]
			if lids and i >= _index["look_up"] and i <= _index["look_right"]:
				value *= open
			if absf(value) < 0.004:
				value = 0.0
			if value != mesh.get_blend_shape_value(b):
				mesh.set_blend_shape_value(b, value)
	_match_skin()


# --- Getting a face ready ------------------------------------------------------

func _wake() -> void:
	if _expressions == null:
		_expressions = load(EXPRESSIONS_PATH) as FaceExpressions
		if _expressions == null:
			push_warning("CharacterFace: nothing at " + EXPRESSIONS_PATH)
			set_process(false)
			return
	_awake.append(self)
	_temperament()
	_muffle = 1.0
	for node in _skeleton.get_children():
		if node is not MeshInstance3D and node is not BoneAttachment3D:
			continue
		var called := str(node.name).to_lower()
		for muffle in MUFFLES:
			if called.contains(muffle) and (node as Node3D).visible:
				_muffle = 0.45
		if node is MeshInstance3D and (node as MeshInstance3D).mesh is ArrayMesh and (node as MeshInstance3D).visible:
			var instance := node as MeshInstance3D
			var shapes := _shapes_for(instance)
			if str(node.name) in BODIES:
				_skin_of = instance
				_jobs.append(_split_body.bind(instance))
			elif not shapes.is_empty():
				_add_part(instance, shapes)
	if _skin_of == null:
		# A capsule, or something not made like the survivor.
		_let_go()
		set_process(false)
		return
	_jobs.append(_finish)


func _shapes_for(instance: MeshInstance3D) -> Array:
	var called := str(instance.get_meta("shaped_as", str(instance.name)))
	return _expressions.meshes.get(called, [])


## Builds for a moment each frame, one face at a time.
func _build() -> void:
	if _building != null and _building != self and is_instance_valid(_building) and not _building._jobs.is_empty():
		return
	_building = self
	var until := Time.get_ticks_usec() + int(BUILD_MS * 1000.0)
	while not _jobs.is_empty() and Time.get_ticks_usec() < until:
		var job: Callable = _jobs.pop_front()
		var began := Time.get_ticks_usec()
		job.call()
		slowest_job = maxi(slowest_job, Time.get_ticks_usec() - began)


func _finish() -> void:
	_building = null
	for swap in _swapped:
		if not is_instance_valid(swap[0]):
			reset()
			return
	for swap in _swapped:
		var instance := swap[0] as MeshInstance3D
		if swap[2] != null:
			instance.mesh = swap[2]
	if _skin:
		_skin.visible = true
	if _watch == null:
		_watch = HeadWatch.new()
		_watch.name = "HeadWatch"
		_watch.bone = _head_bone
		_watch.head = _skeleton.get_bone_global_pose(_head_bone)
		_skeleton.add_child(_watch)
	_watch.active = true
	_state = _how_they_feel()
	_ready_to_move = true
	_match_skin()


## Puts the meshes back as they were.
func _let_go() -> void:
	_awake.erase(self)
	_jobs.clear()
	if _building == self:
		_building = null
	_ready_to_move = false
	for swap in _swapped:
		if is_instance_valid(swap[0]) and swap[2] != null and (swap[0] as MeshInstance3D).mesh == swap[2]:
			(swap[0] as MeshInstance3D).mesh = swap[1]
	_swapped.clear()
	_parts.clear()
	if is_instance_valid(_skin):
		_skin.queue_free()
	_skin = null
	_skin_of = null
	if is_instance_valid(_watch):
		_watch.active = false


## False once somebody's changed what they have on under us.
func _still_dressed() -> bool:
	for swap in _swapped:
		if not is_instance_valid(swap[0]) or (swap[0] as MeshInstance3D).mesh != swap[2]:
			return false
	return is_instance_valid(_skin)


## The face looks like the rest of the skin whatever's done to it: tattoos,
## scars, a jolt of electricity.
func _match_skin() -> void:
	if not is_instance_valid(_skin) or not is_instance_valid(_skin_of):
		return
	if _skin.visible != _skin_of.visible:
		_skin.visible = _skin_of.visible
	if _skin.layers != _skin_of.layers:
		_skin.layers = _skin_of.layers
	if _skin.cast_shadow != _skin_of.cast_shadow:
		_skin.cast_shadow = _skin_of.cast_shadow
	if _skin.material_override != _skin_of.material_override:
		_skin.material_override = _skin_of.material_override
	if _skin.material_overlay != _skin_of.material_overlay:
		_skin.material_overlay = _skin_of.material_overlay
	if _skin.transparency != _skin_of.transparency:
		_skin.transparency = _skin_of.transparency
	var skin := _skin_of.get_surface_override_material(0)
	if _skin.get_surface_override_material(0) != skin:
		_skin.set_surface_override_material(0, skin)


## Everyone's face rests a little differently.
func _temperament() -> void:
	var who: Variant = _owner.get("npc_id") if is_instance_valid(_owner) else null
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(who) if who is String and who != "" else get_instance_id()
	var rest := {}
	for habit: Array in [["brow_down", 0.3], ["brow_in", 0.22], ["squint", 0.25], ["frown", 0.3], ["press", 0.25], ["smile", 0.16]]:
		rest[habit[0]] = maxf(rng.randfn(0.35, 0.35), 0.0) * float(habit[1])
	if rng.randf() < 0.3:
		rest["smirk"] = rng.randf_range(0.08, 0.2)
	if _owner is Thug:
		rest["brow_down"] += 0.3
		rest["squint"] += 0.15
	_rest = _pose(rest)
	_rest_lids = maxf(rng.randfn(0.04, 0.05), 0.0)


## Queues up a copy of a mesh with its shapes in.
func _add_part(instance: MeshInstance3D, surfaces: Array) -> void:
	var source := instance.mesh as ArrayMesh
	var names: Array[String] = []
	for shape in SHAPES:
		if surfaces.any(func(surface: Dictionary) -> bool: return surface.has(shape)):
			names.append(shape)
	if names.is_empty():
		return
	var mesh := _new_mesh(names)
	var plain := instance.get_meta("unshaped", source) as ArrayMesh
	for s in source.get_surface_count():
		var given := {}
		_jobs.append(func() -> void: given["arrays"] = source.surface_get_arrays(s))
		_queue_shapes(given, surfaces[s] if s < surfaces.size() else {}, names)
		_jobs.append(func() -> void:
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, given["arrays"], given["shapes"], NpcOutfit.lods_of(plain, s), source.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
			mesh.surface_set_material(s, source.surface_get_material(s))
			mesh.surface_set_name(s, source.surface_get_name(s)))
	_swapped.append([instance, source, mesh])
	_parts.append([instance, _places(names), not str(instance.name).contains("high-poly")])


static func _new_mesh(names: Array[String]) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	for shape in names:
		mesh.add_blend_shape(shape)
	return mesh


static func _places(names: Array[String]) -> PackedInt32Array:
	var places := PackedInt32Array()
	for shape in names:
		places.append(_index[shape])
	return places


## Works out given["shapes"] from given["arrays"], a shape to a job.
func _queue_shapes(given: Dictionary, moves: Dictionary, names: Array[String]) -> void:
	given["shapes"] = [] as Array[Array]
	for shape in names:
		_jobs.append(func() -> void:
			var arrays: Array = given["arrays"]
			# Copies: taken as they are, they'd still be the mesh's own.
			var vertices := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
			var normals := (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
			if moves.has(shape):
				var ids: PackedInt32Array = moves[shape][0]
				var by: PackedVector3Array = moves[shape][1]
				var turns: PackedVector3Array = moves[shape][2]
				for j in ids.size():
					vertices[ids[j]] += by[j]
				for j in turns.size():
					normals[ids[j]] = (normals[ids[j]] + turns[j]).normalized()
			(given["shapes"] as Array).append([vertices, normals, arrays[Mesh.ARRAY_TANGENT]]))


## Cuts the face's skin out of the body, and queues up its shapes.
func _split_body(instance: MeshInstance3D) -> void:
	var source := instance.mesh as ArrayMesh
	var arrays := source.surface_get_arrays(0)
	if _place.is_empty():
		_place.resize((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
		_place.fill(-1)
		for i in _expressions.skin.size():
			_place[_expressions.skin[i]] = i
	_reach_of_lids(arrays[Mesh.ARRAY_VERTEX])
	var plain := NpcOutfit.lods_of(source, 0)
	var levels := {0.0: arrays[Mesh.ARRAY_INDEX]}
	levels.merge(plain)
	var jobs: Array[Callable] = []
	var halves := {}
	for level: float in levels:
		jobs.append(func() -> void: halves[level] = _split(levels[level]))
	var given := {}
	jobs.append(func() -> void: given["arrays"] = _patch(arrays))
	var names: Array[String] = []
	for shape in SHAPES:
		if (_expressions.meshes[BODIES[0]][0] as Dictionary).has(shape):
			names.append(shape)
	var face := _new_mesh(names)
	var rest := ArrayMesh.new()
	# Both have to be the same size, or they'd be simplified at different
	# distances and come apart at the join. Room for them lying down, too.
	for mesh: ArrayMesh in [face, rest]:
		mesh.custom_aabb = AABB(Vector3(-2.1, -0.6, -2.1), Vector3(4.2, 3.2, 4.2))
	var queued := _jobs
	_jobs = []
	_queue_shapes(given, _expressions.meshes[BODIES[0]][0], names)
	jobs.append_array(_jobs)
	jobs.append(func() -> void:
		var lods := {}
		for level: float in plain:
			if not (halves[level][0] as PackedInt32Array).is_empty() and not (halves[level][1] as PackedInt32Array).is_empty():
				lods[level] = halves[level]
		given["lods"] = lods
		given["arrays"][Mesh.ARRAY_INDEX] = halves[0.0][0]
		var simpler := {}
		for level: float in lods:
			simpler[level] = lods[level][0]
		face.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, given["arrays"], given["shapes"], simpler)
		face.surface_set_material(0, source.surface_get_material(0)))
	jobs.append(func() -> void:
		arrays[Mesh.ARRAY_INDEX] = halves[0.0][1]
		var simpler := {}
		for level: float in given["lods"]:
			simpler[level] = given["lods"][level][1]
		rest.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], simpler)
		rest.surface_set_material(0, source.surface_get_material(0))
		_skin = MeshInstance3D.new()
		_skin.name = "FaceSkin"
		_skin.visible = false
		_skin.mesh = face
		_skin.skin = instance.skin
		_skeleton.add_child(_skin)
		_skin.skeleton = _skin.get_path_to(_skeleton)
		_swapped.append([instance, source, rest])
		_parts.append([_skin, _places(names), true]))
	_jobs = jobs + queued


## Triangles that are all in the face's patch, by their places in it, and the rest.
static func _split(indices: PackedInt32Array) -> Array:
	var key := hash(indices)
	if _splits.has(key):
		return _splits[key]
	var face := PackedInt32Array()
	var rest := PackedInt32Array()
	face.resize(indices.size())
	rest.resize(indices.size())
	var f := 0
	var r := 0
	for t in range(0, indices.size() - 2, 3):
		var a := _place[indices[t]]
		var b := _place[indices[t + 1]]
		var c := _place[indices[t + 2]]
		if a >= 0 and b >= 0 and c >= 0:
			face[f] = a
			face[f + 1] = b
			face[f + 2] = c
			f += 3
		else:
			rest[r] = indices[t]
			rest[r + 1] = indices[t + 1]
			rest[r + 2] = indices[t + 2]
			r += 3
	face.resize(f)
	rest.resize(r)
	_splits[key] = [face, rest]
	return _splits[key]


## The body's arrays, for the face's vertices alone.
static func _patch(arrays: Array) -> Array:
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	var ids := _expressions.skin
	var count := (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	for kind in Mesh.ARRAY_INDEX:
		if arrays[kind] == null:
			continue
		var from: Variant = arrays[kind]
		var to: Variant = from.duplicate()
		var each: int = from.size() / count
		to.resize(ids.size() * each)
		if each == 1:
			for i in ids.size():
				to[i] = from[ids[i]]
		else:
			for i in ids.size():
				for k in each:
					to[i * each + k] = from[ids[i] * each + k]
		out[kind] = to
	return out


## Faces differ in how wide the eyes open, so the lids have further to go, or
## less far.
func _reach_of_lids(vertices: PackedVector3Array) -> void:
	var reach := 0.0
	var lids := _expressions.lids
	for i in _expressions.lid_travel.size():
		reach = maxf(reach, (vertices[lids[i * 2]].y - vertices[lids[i * 2 + 1]].y) / _expressions.lid_travel[i])
	_lid_reach = clampf(reach * LASHES, 0.4, 1.0)
