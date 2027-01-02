class_name DraxContractor
extends WarFighter
## One of Drax Industries' armed contractors ("Field Assurance"): bone-white
## plate over a black suit (DraxArmour), gas on his back and no mask on, and a
## rifle nobody in the block can buy. He doesn't shout, and he doesn't hurry.
##
## They come with the sales rep (DraxVisit) and stand where they're put. Hit
## one and the rest turn round. They're good: they can be beaten, and it'll
## cost you.

const FACTION := "drax"
const CREW := "drax_squad"
const GUN := "drax_carbine"
const LEVEL_OF := 18
const LOOK := {
	"height": 1.07, "build": 1.16, "body": BodyShape.NONE,
	"outfit": ["male_worksuit01", "toigo_fisherman_sweater", "toigo_ankle_boots_male", "toigo_gloves_short"],
	"top": Color(0.09, 0.1, 0.1), "boots": Color(0.1, 0.1, 0.1), "wraps": Color(0.1, 0.1, 0.1),
}
## The two who come with the rep, by where they stand (DraxVisit.GUARDS): the
## same two every time.
const MEN: Array[Dictionary] = [
	{"hair": Color(0.35, 0.26, 0.19), "face": {"seed": 5209, "race": "caucasian", "age": 0.3}},
	{"bald": true, "face": {"seed": 5342, "race": "asian", "age": 0.5}},
]
const EXAMINE := "White plate, buckled on over black quilting, and chipped along every edge. It's been worn to work. Somebody's wiped the name on the chest and not the rest. There are two bottles of gas on his back, and he hasn't brought a mask. So it isn't for him. There's no name on him anywhere but theirs. He's turned his head to look at you, and then he's gone on looking."

## How fast they walk (m/s).
const ESCORT_PACE := 1.7

var _with: Node3D
var _side := 0.0
var _heading := Vector3.ZERO
## Where he's walking to, or INF.
var _spot := Vector3.INF


func _init() -> void:
	super._init()
	piece = GUN
	armed = false
	crew = CREW
	faction = FACTION
	level = LEVEL_OF
	health_build = 1.5
	damage_build = 1.3
	display_name = "Drax contractor"
	role = "Drax contractor"
	nameplate_detail = "Field Assurance"
	examine = EXAMINE
	look = LOOK.duplicate(true)
	voice_pitch = 0.84
	voice = {"pitch": 96.0, "vowels": "aeo", "rasp": 0.3, "rate": 0.9}
	body_description = "A Drax contractor. Without the rifle he's just somebody about your age. There's a tag round his neck with a number on it and, where the name goes, PROPERTY OF."
	loot = {"imperial_kin": 45, GUN: 1, "pistol_rounds": 24}
	ambush_lines = ["Asset is hostile.", "Begin assurance.", "Contact. One. Local."]
	hurt_lines = ["Noted.", "Suit breach.", "Contact."]
	armor_lines = ["Plate holding.", "Continue."]
	taunt_lines = ["Hold still, please.", "This is being recorded.", "Good stock. Bad temper.", "Do not run. It spoils the sample."]
	dodge_lines = ["No.", "Missed."]
	haymaker_lines = ["Stand by."]
	win_lines = ["Tag it.", "Sample secured.", "Somebody get the case."]
	give_up_lines = ["Asset has left the area.", "Let it run. We have the address."]


## Which of MEN he is. Say so before he's in the tree.
func be(who: int) -> void:
	var man := MEN[who % MEN.size()].duplicate(true)
	man["face"] = NpcCast.face_for(man["face"])
	look.merge(man, true)


func _ready() -> void:
	if not look.has("face"):
		be(0)
	fx = WarFx.new()
	fx.name = "Fx"
	add_child(fx)
	ground = func() -> RID: return get_world_3d().navigation_map
	super._ready()
	_model.use_clip("idle", "Idle")


func _apply_look(shown: Node3D) -> void:
	super._apply_look(shown)
	if shown is CharacterModel:
		DraxArmour.apply(shown as CharacterModel)

# --- Walking with him -------------------------------------------------------------

## Keeps a step and a half behind `who`, `side` metres off to one side.
func escort(who: Node3D, side: float) -> void:
	_with = who
	_side = side
	_spot = Vector3.INF


## Walks to `at` and stands there, looking `facing`.
func take_post(at: Vector3, facing: Vector3) -> void:
	_with = null
	_spot = at
	home = at
	post = at
	post_facing = facing


func _lurk() -> Vector3:
	if is_instance_valid(_with):
		return _keep_up()
	if _spot == Vector3.INF:
		_model.face_direction(post_facing, get_physics_process_delta_time())
		return super._lurk()
	var to_spot := _flat(_spot - global_position)
	if to_spot.length() < 0.12:
		_spot = Vector3.INF
		lurk_facing = post_facing
		return Vector3.ZERO
	return _stride(to_spot.normalized() * clampf(to_spot.length() * 1.6, 0.35, ESCORT_PACE))


func _keep_up() -> Vector3:
	# Where he is now is where he goes back to, if it comes to a fight.
	home = global_position
	var going := _flat((_with as CharacterBody3D).velocity)
	if going.length() > 0.3:
		_heading = _heading.lerp(going.normalized(), 0.08).normalized() if _heading != Vector3.ZERO else going.normalized()
	var behind := _with.global_position - _heading * 1.5 + _heading.cross(Vector3.UP) * _side
	var off := _flat(behind - global_position)
	if off.length() > 4.5 and absf(_with.global_position.z) < 31.0:
		# Left behind: by the way round, and quicker.
		return _stride(_path_direction(_with.global_position) * RUN_IN)
	var wanted := going + off * 1.4
	if wanted.length() < 0.3:
		if _heading != Vector3.ZERO:
			lurk_facing = _heading
			_model.face_direction(_heading, get_physics_process_delta_time())
		return Vector3.ZERO
	return _stride(wanted.limit_length(ESCORT_PACE * 1.5))


func _stride(wanted: Vector3) -> Vector3:
	if wanted.length() > 0.2:
		lurk_facing = wanted.normalized()
		_model.face_direction(lurk_facing, get_physics_process_delta_time())
	return wanted
