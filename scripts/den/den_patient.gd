class_name DenPatient
extends Npc
## Oren, on the cot in the Midnight (DrugDen), who took three Glims to be sure.
## Lies there barely breathing until somebody brings him round, then gets up
## and can be talked to.

const LINES := "den_patient"
const GET_UP_TIME := 1.4

## Set before adding him: already on his feet.
var recovered := false
## Where he lies (feet, and which way the head is) and stands, in the parent's space.
var cot := Vector3.ZERO
var head_way := Vector3.FORWARD
var stand_at := Vector3.ZERO


func _init() -> void:
	npc_id = "den_oren"
	display_name = "Oren"
	role = "Pale lad"
	voice = {"pitch": 138.0, "vowels": "oea", "rasp": 0.15, "rate": 0.85}
	idle = "Idle"
	look = {
		"outfit": ["toigo_fisherman_sweater", "toigo_wool_pants", "shoes02"],
		"skin": Color(0.82, 0.9, 1.0),
		"top": Color(0.42, 0.5, 0.52), "legs": Color(0.4, 0.4, 0.46), "hair": Color(0.5, 0.42, 0.34),
		"height": 0.97, "build": 0.86,
		"face": NpcCast.face_for({"seed": 912, "race": "caucasian", "age": 0.12}),
	}


func _ready() -> void:
	super._ready()
	if recovered:
		position = stand_at
		_on_his_feet()
	else:
		_lie()


func examine_text() -> String:
	return "Barely twenty, thin as a rail, with solder burns on his fingers. There's a bit of pink in his face. He keeps looking at his hands as if somebody's lent them to him."


## Coughs, sits up and gets off the cot.
func bring_round() -> void:
	if recovered:
		return
	recovered = true
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(self, "position", stand_at, GET_UP_TIME)
	model.play_action_smooth("crouch", GET_UP_TIME * 0.7)
	mutter(4)
	await tween.finished
	_on_his_feet()
	say("...Is there any noodles?", 3.5)


func _lie() -> void:
	collision_layer = 0
	# The spot by the cot (DrugDen) says who he is till then.
	remove_from_group(Nameplates.GROUP)
	set_physics_process(false)
	agent.avoidance_enabled = false
	position = cot
	var way := (get_parent() as Node3D).global_basis * head_way
	model.snap_facing(-way.normalized())
	model.play_action_smooth("death", 0.0, true)


func _on_his_feet() -> void:
	stop_action()
	add_to_group(Nameplates.GROUP)
	collision_layer = 1
	agent.avoidance_enabled = true
	set_physics_process(true)
	dialogue_id = LINES
	face((get_parent() as Node3D).to_global(stand_at - head_way + Vector3(2.0, 0.0, 0.0)))
	var zone := NpcTalkZone.new()
	zone.name = "TalkZone"
	zone.npc = self
	add_child(zone)
