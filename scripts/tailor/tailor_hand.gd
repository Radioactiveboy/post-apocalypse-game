class_name TailorHand
extends Npc
## One of the people who sew for Kasuga the tailor (TailorCrew puts them where
## they belong): at a machine, at their dinner, or in a bunk. They stay put,
## can be talked to and examined, and say things to nobody in particular.

## How far the feet are in front of the middle of the seat (SEAT_BACK in
## tools/character/npc_motion.py).
const SEAT_BACK := 0.47

var examine := ""
var lines: Array = []

var pose: SewingPose
var _lying := false


func examine_text() -> String:
	return examine


## Sits them at a machine: `hips` is the middle of the seat on the floor, `needle` the
## needle, both in the parent's space. `phase` keeps them out of step.
func sew(hips: Vector3, needle: Vector3, phase: float) -> void:
	var home := get_parent() as Node3D
	var way := (needle - hips) * Vector3(1.0, 0.0, 1.0)
	var ahead := Vector3(0.0, 0.0, signf(way.z))
	perch(home.to_global(hips + ahead * SEAT_BACK), home.to_global(hips + ahead * 3.0), "sit_forward", true)
	position.y = hips.y
	var skeleton := model.get_skeleton()
	if skeleton == null:
		return
	pose = SewingPose.new()
	pose.name = "SewingPose"
	pose.character = model
	pose.away = home.global_basis * ahead
	# Facing -Z their left is -X.
	var right := ahead.cross(Vector3.UP)
	pose.left_hand = home.to_global(needle - right * 0.13 - ahead * 0.17 + Vector3.UP * 0.045)
	pose.right_hand = home.to_global(needle + right * 0.1 - ahead * 0.19 + Vector3.UP * 0.045)
	pose.seam = 2.0 + fposmod(phase * 3.7, 1.2)
	pose.phase = phase
	skeleton.add_child(pose)


## Puts them down on their back, the head end toward `head` (parent's space).
func lie(head: Vector3) -> void:
	_lying = true
	var way := head - position
	# Feet at the foot of the bed, face up.
	basis = Basis(Vector3.UP, atan2(way.x, way.z)) * Basis(Vector3.RIGHT, PI / 2.0)
	model.rotation = Vector3.ZERO
	collision_layer = 0
	for part in model.get_skeleton().get_children():
		if part is FootPlanter or part is TwoBoneIK3D:
			# They'd have their feet on the boards.
			(part as SkeletonModifier3D).active = false


func _physics_process(delta: float) -> void:
	if _lying:
		if model.face and model.face.mood == "":
			model.face.mood = "asleep"
		return
	super._physics_process(delta)
	if pose:
		pose.working = not in_conversation


## Something to say while nobody's asking. False if they've nothing.
func remark() -> bool:
	if lines.is_empty() or in_conversation or _lying:
		return false
	say(lines.pick_random())
	return true

