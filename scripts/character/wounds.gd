class_name Wounds
extends Node
## What fights leave on people: bruises that turn from red to purple to yellow,
## split skin, slashes, bullet holes, burns, bites, black eyes, bloody noses
## and split lips, on whichever part of them was hit. They show on skin,
## through torn and bloodied clothes, and as scores on armour; blood runs down,
## soaks in and dries. Same for the player and for anybody else on the
## survivor's skeleton.
##
## Whoever deals a blow calls Wounds.strike() in place of take_hit(), which
## leaves a mark only if it hurt: not through a block, or somebody shrugging
## it off. Wounds close as health comes back, and slowly by themselves.
##
## Each is a picture shone onto the body by shaders/wounds.gdshader, as an
## overlay on just the meshes it falls on. BloodFx does the blood that leaves
## the body.

signal changed

const NODE_NAME := "Wounds"
const SHEET := "res://assets/characters/wounds/wounds.png"
const POINTS := "res://assets/characters/wounds/body_points.res"
const SHADER := preload("res://shaders/wounds.gdshader")
## As many as show at once (MOST in the shader). The slightest makes room.
const MOST := 12

## Each kind: its cell in the sheet, how big (m), where in the cell the blow
## landed, and how much it bleeds.
const KINDS := {
	"bruise": {"cell": 0, "size": 0.15, "middle": Vector2(0.5, 0.5), "bleeds": 0.0},
	"bruise_2": {"cell": 1, "size": 0.15, "middle": Vector2(0.5, 0.5), "bleeds": 0.0},
	"knuckles": {"cell": 2, "size": 0.15, "middle": Vector2(0.5, 0.45), "bleeds": 0.3},
	"split": {"cell": 3, "size": 0.12, "middle": Vector2(0.5, 0.36), "bleeds": 0.8},
	"split_2": {"cell": 4, "size": 0.12, "middle": Vector2(0.5, 0.38), "bleeds": 0.8},
	"slash": {"cell": 5, "size": 0.24, "middle": Vector2(0.5, 0.36), "bleeds": 1.0},
	"stab": {"cell": 6, "size": 0.14, "middle": Vector2(0.5, 0.33), "bleeds": 1.0},
	"bullet": {"cell": 7, "size": 0.15, "middle": Vector2(0.5, 0.36), "bleeds": 1.0},
	"shot": {"cell": 8, "size": 0.27, "middle": Vector2(0.5, 0.4), "bleeds": 1.0},
	"burn": {"cell": 9, "size": 0.2, "middle": Vector2(0.5, 0.5), "bleeds": 0.0},
	"bite": {"cell": 10, "size": 0.12, "middle": Vector2(0.5, 0.4), "bleeds": 0.7},
	"graze": {"cell": 11, "size": 0.15, "middle": Vector2(0.5, 0.45), "bleeds": 0.35},
	"nosebleed": {"cell": 12, "size": 0.105, "middle": Vector2(0.5, 0.2), "bleeds": 0.7},
	"black_eye": {"cell": 13, "size": 0.082, "middle": Vector2(0.5, 0.45), "bleeds": 0.0},
	"split_lip": {"cell": 14, "size": 0.062, "middle": Vector2(0.49, 0.4), "bleeds": 0.6},
	"spatter": {"cell": 15, "size": 0.2, "middle": Vector2(0.5, 0.45), "bleeds": 0.0},
}
## Where the face's features are at rest (bake_body_points.gd prints them).
## One of each at most: hit there again, it gets worse.
const FACE := {
	"eye_l": Vector3(0.033, 1.74, 0.148),
	"eye_r": Vector3(-0.033, 1.74, 0.148),
	"nose": Vector3(0.0, 1.692, 0.172),
	"lip_l": Vector3(0.012, 1.667, 0.163),
	"lip_r": Vector3(-0.012, 1.667, 0.163),
}
const FACE_KINDS := {"eye_l": "black_eye", "eye_r": "black_eye", "nose": "nosebleed", "lip_l": "split_lip", "lip_r": "split_lip"}
## A blow this near one of those does it (m).
const FACE_REACH := 0.045
## Punches this hard (health lost) break skin, and bloody a nose.
const HARD := 9.0
## Health lost that makes a wound as bad as they get.
const WORST := 26.0
## How deep a wound's picture reaches into the body and out over the clothes (m).
const DEPTH := 0.075
const DEPTH_FACE := 0.04
## Another as close as this to one of the same sort makes it worse instead (m).
const SAME_PLACE := 0.045

## Seconds for blood to run its course, and to dry.
const RUN_TIME := 5.0
const DRY_FROM := 25.0
const DRY_TIME := 110.0
## Seconds for a bruise to go purple, and then to turn yellow.
const PURPLE_AFTER := 60.0
const YELLOW_AFTER := 700.0
## Seconds for the worst of wounds to go with no help.
const GONE_AFTER := 1500.0
## This share of all somebody's health, got back, closes every wound.
const HEALTH_TO_CLOSE := 0.7
## How fast they're seen to close (a second).
const CLOSE_SPEED := 0.35
## Seconds between looking after all that.
const TICK := 0.25
## Further from the camera than this, nobody can tell (m).
const SEEN_FROM := 32.0
## Below this share of health somebody bleeding leaves a trail, a drop every so
## many metres.
const DRIPS_BELOW := 0.4
const DRIP_EVERY := 0.9
## Seconds a body takes to fall and be still.
const LIE_STILL := 3.0

const SKIN := 0
const CLOTH := 1
const HARD_SURFACE := 2
## Meshes on these bones are held, not worn.
const HANDS: Array[String] = ["hand_l", "hand_r"]
## Never marked: eyes, teeth, and hair too thin to paint on.
const LEFT_ALONE: Array[String] = ["high-poly", "low-poly", "eyebrow", "eyelash", "teeth", "tongue", "short0", "beard", "moustache", "goatee"]

## Every wound: {"kind", "at", "out", "down" (at rest), "bones", "weights",
## "flip", "bad" (0 to 1), "age" (s), "blood" (0 to 1), "place" (a key of FACE, or "")}.
var list: Array[Dictionary] = []

static var _points: BodyPoints
## Bone -> the points that go with it.
static var _by_bone := {}
static var _sheet: Texture2D

## Whoever's hurt: has the health. Null on a copy (mirror()).
var _who: Node3D
var _skeleton: Skeleton3D
var _source: Wounds
## [surface, its texture, mesh if it's not skinned, how far it's grown, its
## colour, whether it has holes] -> ShaderMaterial.
var _materials := {}
var _covered: Array[MeshInstance3D] = []
var _tick := 0.0
var _last_health := NAN
## How much closing is still to be shown.
var _to_close := 0.0
var _last_drip := Vector3.INF
var _pool_laid := false
var _shown := true
var _stale := true
## Laid down some time ago (a loaded save).
var _old := false


# --- Getting hurt ---------------------------------------------------------------

## Deals a blow as take_hit() does, and leaves its mark if it hurt. `how` is
## one of KINDS, or left out for whatever `attacker` hits with; `at` is where
## it landed in the world, if it's known. How much it hurts depends on the part
## of them that is (HitZones) and what they've on there (Armour); whoever deals
## it can say which with `zones`, each one's share of `damage`.
static func strike(target: Node3D, damage: float, attacker: Node3D, direction: Vector3, how := "", at := Vector3.INF, zones := {}) -> void:
	var before := _health_of(target)
	if at == Vector3.INF:
		at = _somewhere_on(target)
	# Caught on their arms, it's no worse for being meant for the head.
	var guarded: bool = target.has_method("guards_against") and target.call("guards_against", attacker, direction)
	var worst := HitZones.ARM
	var stopped := 0.0
	if not guarded:
		if zones.is_empty():
			zones = {HitZones.at_point(target, at, direction): damage}
		worst = zones.keys()[0]
		var what := Armour.kind_of(attacker)
		var whole := 0.0
		var through := 0.0
		for zone: String in zones:
			var there: float = zones[zone] * HitZones.scale(zone, what)
			whole += there
			# The player's own clothes are seen to in Player.take_hit().
			through += there * (1.0 - (0.0 if target.get("equipment") is Equipment else Armour.of_person(target, zone, what)))
			if there > float(zones[worst]) * HitZones.scale(worst, what):
				worst = zone
		damage = through
		stopped = 1.0 - through / whole if whole > 0.0 else 0.0
	var kind := Armour.kind_of(attacker)
	# The player's own is taken off in Player.take_hit().
	var took := Armour.at(target.get("equipment"), worst, kind) if target.get("equipment") is Equipment else stopped
	# Rolled out from under it (Player.take_hit()).
	var slipped: bool = target.is_in_group("player") and target.call("is_evading") and Defence.is_fighter(attacker)
	Reactions.landing = at
	HitZones.struck = worst
	target.call("take_hit", damage, attacker, direction)
	HitZones.struck = ""
	Reactions.landing = Vector3.INF
	if slipped:
		if how in ["bullet", "shot"]:
			CombatAudio.play(attacker, "whizz", at, 3.0, 20.0)
	elif how in ["bullet", "shot"]:
		CombatAudio.body(attacker, target, worst, took, at)
	elif not guarded and took >= Armour.SHOWS and kind != Armour.BITE:
		CombatAudio.clang(attacker, target, worst, kind, _what_with(attacker) != "fist", at)
	if not is_instance_valid(target) or not target.is_inside_tree():
		return
	var lost := damage if is_nan(before) else before - _health_of(target)
	if lost > 0.05:
		mark(target, lost, attacker, direction, how, at)
		if attacker and attacker.is_in_group("player") and not guarded:
			_call_out(target, worst, stopped)


## Tells the player they found a weak spot, or that what's worn there took it.
static func _call_out(target: Node3D, zone: String, stopped: float) -> void:
	var above := 2.3 if target is SecurityOfficer else 2.0
	if stopped >= Armour.SHOWS:
		CombatText.popup(target, "ARMOUR", Color(0.66, 0.7, 0.74), 0.5, above)
	elif HitZones.CALLED.has(zone):
		CombatText.popup(target, HitZones.CALLED[zone], Color(1.0, 0.5, 0.25), 0.55, above)


## Where a blow lands when nobody's said: the middle of them, more or less.
static func _somewhere_on(target: Node3D) -> Vector3:
	return target.global_position + Vector3(randf_range(-0.15, 0.15), randf_range(1.0, 1.5), randf_range(-0.15, 0.15))


## Leaves the mark of a blow that's already been dealt, and took `lost` health.
static func mark(target: Node3D, lost: float, attacker: Node3D, direction: Vector3, how := "", at := Vector3.INF) -> void:
	if at == Vector3.INF:
		at = _somewhere_on(target)
	if direction.length_squared() < 0.0001:
		direction = Vector3.FORWARD
	direction = direction.normalized()
	if how == "":
		how = _what_with(attacker)
	var plated := target is SecurityOfficer
	var wounds := on(target)
	var bled := 0.0
	if wounds:
		# Plate takes the blow: a score on it, nothing under it.
		bled = wounds._hurt("graze" if plated and how != "burn" else how, lost * (3.0 if plated else 1.0), direction, at, not plated)
	elif target is SubRat:
		bled = 0.5
	if bled > 0.15 and not plated:
		BloodFx.spray(target, at, direction, bled)
		var theirs := on(attacker) if attacker is CharacterBody3D and bled > 0.45 and attacker.global_position.distance_to(at) < 1.6 else null
		if theirs:
			theirs._splash_arm(at)


## The Wounds of `target`, made if they've none; null if they aren't on the
## survivor's skeleton.
static func on(target: Node) -> Wounds:
	var skeleton := skeleton_of(target)
	if skeleton == null:
		return null
	var wounds := skeleton.get_node_or_null(NODE_NAME) as Wounds
	if wounds == null:
		wounds = Wounds.new()
		wounds.name = NODE_NAME
		wounds._who = target as Node3D
		wounds._skeleton = skeleton
		wounds._last_health = _health_of(target)
		skeleton.add_child(wounds)
	return wounds


## Those of `target` if they've any, else null.
static func find(target: Node) -> Wounds:
	var skeleton := skeleton_of(target)
	return skeleton.get_node_or_null(NODE_NAME) as Wounds if skeleton else null


## Shows `target`'s wounds on another model of them (a portrait, a preview),
## and keeps them the same. Null if there's no telling them apart from nobody.
static func mirror(target: Node, model: Node) -> Wounds:
	var source := on(target)
	var copy := on(model)
	if source == null or copy == null or copy == source:
		return null
	copy._who = null
	copy._source = source
	copy.list = source.list
	source.changed.connect(copy._refresh)
	copy._refresh()
	return copy


static func skeleton_of(target: Node) -> Skeleton3D:
	if target == null:
		return null
	for node in target.find_children("*", "Skeleton3D", true, false):
		if (node as Skeleton3D).find_bone("spine_02") != -1 and (node as Skeleton3D).find_bone("ball_r") != -1:
			return node
	return null


## Their health, or NAN if they keep none.
static func _health_of(target: Node) -> float:
	var stats := target.get("stats") as SurvivalStats
	if stats:
		return stats.health
	var health: Variant = target.get("_health")
	return health if health is float else NAN


## One of KINDS, by what's in the attacker's hand, or their teeth.
static func _what_with(attacker: Node) -> String:
	if attacker == null or not is_instance_valid(attacker):
		return "graze"
	var fists := attacker.get_node_or_null("Fists") as Fists
	match Armour.kind_of(attacker):
		Armour.BITE:
			return "bite"
		Armour.BULLET:
			return "bullet"
		Armour.BLADE:
			return "stab" if fists and fists.weapon == "shiv" else "slash"
	if fists and fists.weapon == "nail_bat":
		return "shot"
	return "club" if fists and fists.weapon != "" else "fist"


## Works out where on the body it landed and what it does there. Returns how
## much it bleeds, 0 to 1.
func _hurt(how: String, lost: float, direction: Vector3, at: Vector3, bleeds := true) -> float:
	_last_health = _health_of(_who)
	var spot := _nearest(at, direction)
	if spot == -1:
		return 0.0
	var points := _load_points()
	var where := points.at[spot]
	var bad := clampf(lost / WORST, 0.12, 1.0)
	var kind := how
	var place := ""
	if how in ["fist", "club"]:
		place = _feature_near(where)
		var hard := lost >= (HARD if how == "fist" else HARD * 0.7)
		var head := where.y > 1.6
		if place != "":
			kind = FACE_KINDS[place]
			bad = maxf(bad, 0.4)
			# A tap only bruises a nose; the second one bloodies it.
			if place == "nose" and not hard and not _has_place(place) and randf() < 0.6:
				place = ""
				kind = "bruise"
		elif head and hard:
			kind = ["split", "split_2"].pick_random()
		elif how == "club":
			kind = "graze" if hard and randf() < 0.45 else ["bruise", "bruise_2"].pick_random()
		else:
			kind = ["bruise", "bruise_2", "knuckles"].pick_random()
	if not KINDS.has(kind):
		kind = "bruise"
	if place != "":
		where = FACE[place]
	var wound := _add(kind, where, points.out[spot] if place == "" else Vector3(signf(where.x) * 0.25, 0.0, 1.0).normalized(), spot, bad, place, _down_at(spot, place != "" or where.y > 1.6))
	if not bleeds:
		wound["blood"] = 0.0
	return float(KINDS[kind]["bleeds"]) * clampf(bad * 1.6, 0.3, 1.0) if bleeds else 0.0


## Somebody else's blood, up the arm that did it.
func _splash_arm(at: Vector3) -> void:
	for wound in list:
		if wound["kind"] == "spatter":
			wound["blood"] = 1.0
			wound["age"] = minf(wound["age"], RUN_TIME)
			_refresh()
			return
	var nearest := ""
	var best := INF
	for bone: String in ["lowerarm_l", "lowerarm_r"]:
		var away := (_skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone(bone))).origin.distance_to(at)
		if away < best:
			best = away
			nearest = bone
	var arm := _skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone(nearest)) .origin
	var spot := _nearest(arm.lerp(at, 0.45), (arm - at).normalized())
	if spot != -1:
		var points := _load_points()
		_add("spatter", points.at[spot], points.out[spot], spot, 0.5, "", _down_at(spot, false))


func _add(kind: String, where: Vector3, out: Vector3, spot: int, bad: float, place: String, down: Vector3) -> Dictionary:
	for wound in list:
		var same: bool = wound["place"] == place if place != "" else wound["kind"] == kind and (wound["at"] as Vector3).distance_to(where) < SAME_PLACE
		if same:
			wound["bad"] = minf(float(wound["bad"]) + bad * 0.6, 1.0)
			wound["blood"] = 1.0
			wound["age"] = minf(wound["age"], RUN_TIME * 0.5)
			_refresh()
			return wound
	if list.size() >= MOST:
		var least := 0
		for i in list.size():
			if float(list[i]["bad"]) < float(list[least]["bad"]):
				least = i
		list.remove_at(least)
	var points := _load_points()
	var wound := {
		"kind": kind, "at": where, "out": out, "down": down, "place": place,
		"bones": points.bones.slice(spot * 4, spot * 4 + 4), "weights": points.weights.slice(spot * 4, spot * 4 + 4),
		"flip": randf() < 0.5 and place == "", "bad": bad, "age": 0.0, "blood": 1.0,
	}
	list.append(wound)
	_refresh()
	return wound


## The point of the body nearest to `at`, on the side the blow came from; -1
## if there's none.
func _nearest(at: Vector3, direction: Vector3) -> int:
	var points := _load_points()
	var into := _skeleton.global_transform.affine_inverse()
	var here := into * at
	var way := (into.basis * direction).normalized()
	var best := -1
	var best_score := INF
	for bone: int in _by_bone:
		var back := _skeleton.get_bone_global_rest(bone) * LimpBody.pose_of(_skeleton, bone).affine_inverse()
		var p := back * here
		var w := (back.basis * way).normalized()
		for i: int in _by_bone[bone]:
			var score := p.distance_to(points.at[i]) + 0.14 * (1.0 + points.out[i].dot(w))
			if score < best_score:
				best_score = score
				best = i
	return best


## Which way is down for a run of blood at `spot`, in the body at rest.
func _down_at(spot: int, upright: bool) -> Vector3:
	if upright:
		return Vector3.DOWN
	var bone := _load_points().bones[spot * 4]
	var pose := _skeleton.global_transform * _skeleton.get_bone_global_pose(bone)
	return ((_skeleton.get_bone_global_rest(bone) * pose.affine_inverse()).basis * Vector3.DOWN).normalized()


static func _feature_near(where: Vector3) -> String:
	var best := ""
	var nearest := FACE_REACH
	for place: String in FACE:
		var away := where.distance_to(FACE[place])
		if away < nearest:
			nearest = away
			best = place
	return best


func _has_place(place: String) -> bool:
	return list.any(func(wound: Dictionary) -> bool: return wound["place"] == place)


static func _load_points() -> BodyPoints:
	if _points == null:
		_points = load(POINTS) as BodyPoints
		for i in _points.at.size():
			var bone := _points.bones[i * 4]
			if not _by_bone.has(bone):
				_by_bone[bone] = PackedInt32Array()
			_by_bone[bone].append(i)
	return _points


# --- Getting better ------------------------------------------------------------------

## All of it gone, at once.
func clear() -> void:
	list.clear()
	_to_close = 0.0
	_last_health = _health_of(_who) if _who else NAN
	_pool_laid = false
	_refresh()


## Washes the blood off. The wounds are still there. True if there was any.
func wash() -> bool:
	var bloody := false
	for i in range(list.size() - 1, -1, -1):
		var wound := list[i]
		if float(wound["blood"]) > 0.0 and (float(KINDS[wound["kind"]]["bleeds"]) > 0.0 or wound["kind"] == "spatter"):
			bloody = true
		wound["blood"] = 0.0
		if wound["kind"] == "spatter":
			list.remove_at(i)
	_refresh()
	return bloody


## True while any of them is still bleeding.
func is_bleeding() -> bool:
	return list.any(func(wound: Dictionary) -> bool:
		return float(wound["age"]) < DRY_FROM * 2.0 and float(wound["blood"]) > 0.0 and float(KINDS[wound["kind"]]["bleeds"]) * float(wound["bad"]) > 0.25)


func _process(delta: float) -> void:
	_tick += delta
	if _tick >= TICK:
		_look_after(_tick)
		_tick = 0.0


func _look_after(delta: float) -> void:
	if _source:
		return
	if not is_instance_valid(_who):
		return
	var stats := _who.get("stats") as SurvivalStats
	var dead := stats != null and stats.dead
	var health := _health_of(_who)
	if not is_nan(health):
		if health > _last_health and not dead:
			_to_close += (health - _last_health) / maxf(_most_health(stats) * HEALTH_TO_CLOSE, 1.0)
		_last_health = health
	if list.is_empty():
		_to_close = 0.0
		return
	var closing := 0.0
	if not dead:
		closing = minf(_to_close, CLOSE_SPEED * delta)
		_to_close -= closing
		closing += delta / GONE_AFTER
	for i in range(list.size() - 1, -1, -1):
		var wound := list[i]
		wound["age"] = float(wound["age"]) + delta
		wound["bad"] = float(wound["bad"]) - closing
		if closing > 0.005:
			wound["blood"] = maxf(float(wound["blood"]) - closing * 2.0, 0.0)
		if float(wound["bad"]) <= 0.02:
			list.remove_at(i)
	if dead:
		_lie_bleeding()
	elif stats and health < _most_health(stats) * DRIPS_BELOW and is_bleeding():
		if _last_drip == Vector3.INF or _last_drip.distance_to(_who.global_position) > DRIP_EVERY:
			_last_drip = _who.global_position
			BloodFx.drip(_who, _who.global_position + Vector3(randf_range(-0.15, 0.15), 0.5, randf_range(-0.15, 0.15)))
	_refresh()


func _most_health(stats: SurvivalStats) -> float:
	var most: Variant = _who.get("max_health")
	return most if most is float else (stats.max_health if stats else SurvivalStats.MAX_VALUE)


## Once they've come to rest, blood pools under the worst of it.
func _lie_bleeding() -> void:
	if _pool_laid:
		return
	var worst: Dictionary = {}
	for wound in list:
		if float(KINDS[wound["kind"]]["bleeds"]) >= 0.6 and (worst.is_empty() or float(wound["bad"]) > float(worst["bad"])):
			worst = wound
	if worst.is_empty() or (_who.get("stats") as SurvivalStats).time_dead < (0.0 if _old else LIE_STILL):
		return
	_pool_laid = true
	var at := _skeleton.global_transform * _frame(worst).origin
	BloodFx.pool(_who, at, 0.35 + 0.75 * float(worst["bad"]) * float(KINDS[worst["kind"]]["bleeds"]), _old)


# --- Saves ---------------------------------------------------------------------------

## `target`'s wounds, for its own save_state().
static func save_of(target: Node) -> Array:
	var wounds := find(target)
	return wounds.list.duplicate(true) if wounds else []


static func load_onto(target: Node, saved: Array) -> void:
	if saved.is_empty() and find(target) == null:
		return
	var wounds := on(target)
	if wounds == null:
		return
	wounds.clear()
	for wound: Dictionary in saved:
		if KINDS.has(wound.get("kind", "")) and wounds.list.size() < MOST:
			wounds.list.append(wound.duplicate(true))
	wounds._old = true
	wounds._refresh()


# --- Showing it ------------------------------------------------------------------------

func _ready() -> void:
	if _sheet == null:
		_sheet = load(SHEET)
	_skeleton.skeleton_updated.connect(_follow)
	_skeleton.child_entered_tree.connect(func(_node: Node) -> void: _stale = true)


func _exit_tree() -> void:
	_uncover()


## Something about them has changed: puts it on the materials.
func _refresh() -> void:
	if not is_inside_tree():
		return
	var camera := get_viewport().get_camera_3d()
	_shown = _source != null or camera == null or camera.global_position.distance_to(_skeleton.global_position) < SEEN_FROM
	if list.is_empty() or not _shown:
		_uncover()
	else:
		_cover()
		var kinds: Array[Vector4] = []
		var looks: Array[Vector4] = []
		for wound in list:
			var def: Dictionary = KINDS[wound["kind"]]
			var age: float = wound["age"]
			var bruise := 0.4 * smoothstep(0.0, PURPLE_AFTER, age) + 0.6 * smoothstep(PURPLE_AFTER * 2.0, YELLOW_AFTER, age)
			# Closing, it yellows as well.
			bruise = maxf(bruise, 0.8 * smoothstep(0.3, 0.05, wound["bad"]))
			var flow := 1.0 - pow(1.0 - clampf(age / RUN_TIME, 0.0, 1.0), 2.0)
			# A slight one doesn't run far.
			flow *= lerpf(0.45, 1.0, clampf(float(wound["bad"]) * 2.0, 0.0, 1.0)) if wound["kind"] != "spatter" else 1.0
			kinds.append(Vector4(def["cell"], wound["bad"], maxf(flow, 0.1), wound["blood"]))
			looks.append(Vector4(bruise, smoothstep(DRY_FROM, DRY_TIME, age), _size(wound), DEPTH_FACE if wound["place"] != "" else DEPTH))
		for i in range(list.size(), MOST):
			kinds.append(Vector4.ZERO)
			looks.append(Vector4.ONE)
		for material: ShaderMaterial in _materials.values():
			material.set_shader_parameter("count", list.size())
			material.set_shader_parameter("kind", kinds)
			material.set_shader_parameter("looks", looks)
		_follow()
	if _source == null:
		changed.emit()


## Keeps every wound on the flesh it's in, as the body moves.
func _follow() -> void:
	if list.is_empty() or not _shown or _materials.is_empty():
		return
	if _stale:
		_cover()
	var across: Array[Vector4] = []
	var down: Array[Vector4] = []
	var out: Array[Vector4] = []
	for wound in list:
		var back := _frame(wound).affine_inverse()
		var b := back.basis
		across.append(Vector4(b.x.x, b.y.x, b.z.x, back.origin.x))
		down.append(Vector4(b.x.y, b.y.y, b.z.y, back.origin.y))
		out.append(Vector4(b.x.z, b.y.z, b.z.z, back.origin.z))
	for i in range(list.size(), MOST):
		for rows: Array[Vector4] in [across, down, out]:
			rows.append(Vector4.ZERO)
	for key: Array in _materials:
		var material: ShaderMaterial = _materials[key]
		material.set_shader_parameter("across", across)
		material.set_shader_parameter("down", down)
		material.set_shader_parameter("out_of", out)
		if is_instance_valid(key[2]) and key[2] is MeshInstance3D:
			material.set_shader_parameter("to_skeleton", Transform3D(_skeleton.global_transform.affine_inverse() * (key[2] as MeshInstance3D).global_transform))


static func _size(wound: Dictionary) -> float:
	var size: float = KINDS[wound["kind"]]["size"]
	return size if wound["place"] != "" else size * lerpf(0.75, 1.15, wound["bad"])


## The wound's picture in the skeleton's space as it's posed: X across it, Y
## down it, Z out of the body, its corner at the origin.
func _frame(wound: Dictionary) -> Transform3D:
	var out: Vector3 = wound["out"]
	var down: Vector3 = wound["down"]
	down = down - out * down.dot(out)
	down = down.normalized() if down.length_squared() > 0.01 else out.cross(Vector3.RIGHT).normalized()
	# Looking at it, with down downwards, across goes right.
	var across := out.cross(down) * (-1.0 if wound["flip"] else 1.0)
	across = -across
	var size := _size(wound)
	var middle: Vector2 = KINDS[wound["kind"]]["middle"]
	var rest := Transform3D(Basis(across * size, down * size, out), (wound["at"] as Vector3) - across * size * middle.x - down * size * middle.y)
	# Carried by the bones just as the skin there is.
	var x := Vector3.ZERO
	var y := Vector3.ZERO
	var z := Vector3.ZERO
	var origin := Vector3.ZERO
	for i in 4:
		var weight: float = wound["weights"][i]
		if weight < 0.01:
			continue
		var bone: int = wound["bones"][i]
		var posed := _skeleton.get_bone_global_pose(bone) * _skeleton.get_bone_global_rest(bone).affine_inverse() * rest
		x += posed.basis.x * weight
		y += posed.basis.y * weight
		z += posed.basis.z * weight
		origin += posed.origin * weight
	return Transform3D(Basis(x, y, z), origin)


## Puts the overlay on every mesh a wound falls on, and takes it off the rest.
func _cover() -> void:
	_stale = false
	var wanted: Array[MeshInstance3D] = []
	for node in _skeleton.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.mesh != null and part.mesh.get_surface_count() > 0 and part.visible and not _is_held(part) and _falls_on(part):
			wanted.append(part)
	for part in _covered:
		if is_instance_valid(part) and not part in wanted:
			_lift(part)
	_covered = wanted
	var used := {}
	for part in wanted:
		var key := _key_of(part)
		if not _materials.has(key):
			_materials[key] = _make(key, part)
		used[key] = true
		var material: ShaderMaterial = _materials[key]
		if part.material_overlay != material:
			# Something else on them already (ShockJolt) goes on over this.
			material.next_pass = part.material_overlay if not _is_ours(part.material_overlay) else part.material_overlay.next_pass
			part.material_overlay = material
	for key: Array in _materials.keys():
		if not used.has(key):
			_materials.erase(key)


func _uncover() -> void:
	for part in _covered:
		if is_instance_valid(part):
			_lift(part)
	_covered.clear()
	_materials.clear()


static func _lift(part: MeshInstance3D) -> void:
	if _is_ours(part.material_overlay):
		part.material_overlay = part.material_overlay.next_pass


static func _is_ours(material: Material) -> bool:
	return material is ShaderMaterial and (material as ShaderMaterial).shader == SHADER


static func _is_held(part: MeshInstance3D) -> bool:
	var part_name := part.name.to_lower()
	for each in LEFT_ALONE:
		if part_name.contains(each):
			return true
	var above := part.get_parent()
	while above != null and not above is Skeleton3D:
		if above is BoneAttachment3D:
			return (above as BoneAttachment3D).bone_name in HANDS
		above = above.get_parent()
	return false


## Whether any wound's picture reaches the mesh, by its box at rest.
func _falls_on(part: MeshInstance3D) -> bool:
	if part.skin == null:
		return true
	var box := part.mesh.get_aabb().grow(0.03)
	for wound in list:
		var size := _size(wound)
		if box.intersects(AABB((wound["at"] as Vector3) - Vector3.ONE * size * 0.7, Vector3.ONE * size * 1.4)):
			return true
	return false


## What makes one overlay different from another; meshes alike in it share one.
func _key_of(part: MeshInstance3D) -> Array:
	var base := part.get_active_material(0) as BaseMaterial3D
	var fixed: Variant = part if part.skin == null else null
	if base == null:
		return [HARD_SURFACE, null, fixed, 0.0, Color.GRAY, false]
	var surface := CLOTH
	if base.resource_name.to_lower().contains("body") or part.get_meta("look_key", "") == "skin":
		surface = SKIN
	elif base.metallic > 0.35:
		surface = HARD_SURFACE
	var holed := base.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
	return [surface, base.albedo_texture, fixed, base.grow_amount if base.grow else 0.0, base.albedo_color, holed]


func _make(key: Array, part: MeshInstance3D) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("sheet", _sheet)
	material.set_shader_parameter("surface", key[0])
	material.set_shader_parameter("grow", key[3])
	material.set_shader_parameter("under_tint", key[4])
	material.set_shader_parameter("holed", key[5])
	if key[5]:
		# Cloth cut out of its texture is drawn with the see-through things in
		# Forward+, and would go over this.
		material.render_priority = 1
	if key[1] != null:
		material.set_shader_parameter("under", key[1])
		material.set_shader_parameter("under_scale", (part.get_active_material(0) as BaseMaterial3D).uv1_scale)
	if part.skin != null:
		material.set_shader_parameter("to_skeleton", part.transform)
	return material
