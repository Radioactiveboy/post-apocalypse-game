class_name CrewBoss
extends Npc
## Rurik Vetch, who runs crews for Dagbore from the transit gate to the
## bottom of the shaft. There's one of him at the gate and one in the depot;
## you only ever see the one. In the depot he walks you round: lead() gives
## him points to visit in turn, and he waits when you lag behind.

signal led

const WAIT_DISTANCE := 6.5
const HURRY_LINES: Array[String] = ["This way.", "Keep up.", "It won't come to you."]
const LEAD_SPEED := 1.75

var _route: Array[Vector3] = []
var _hurried := 0.0


func _init() -> void:
	npc_id = "vetch"
	display_name = "Rurik Vetch"
	role = "Dagbore crew boss"
	dialogue_id = "crew_boss"
	faction = "dagbore"
	idle = "Idle_Hands_On_Hips"
	voice = {"pitch": 88.0, "vowels": "aou", "rasp": 0.5, "rate": 0.95}
	look = {
		"outfit": ["male_worksuit01", "rehmanpolanski_viking_boots", "toigo_gloves_short", "rehmanpolanski_moustache_viking", "culturalibre_motorcycle_helmet"],
		"face": NpcCast.face_for({"seed": 2207, "race": "caucasian", "age": 0.66}),
		"hair": Color(0.6, 0.56, 0.5), "top": Color(0.62, 0.38, 0.18), "boots": Color(0.25, 0.2, 0.16), "hat": Color(1.0, 0.68, 0.22),
		"height": 1.05, "build": 1.16,
		"gear": [["pauldron", Color(0.6, 0.4, 0.2)]],
	}


## Walks to each point in turn (world space), then says so with `led`.
func lead(points: Array[Vector3]) -> void:
	_route = points.duplicate()


func is_leading() -> bool:
	return not _route.is_empty()


func _physics_process(delta: float) -> void:
	if _route.is_empty() or in_conversation:
		super._physics_process(delta)
		return
	var to_next := _route[0] - global_position
	to_next.y = 0.0
	if to_next.length() < 0.25:
		_route.pop_front()
		if _route.is_empty():
			if _player:
				face(_player.global_position)
			led.emit()
		return
	velocity.y = 0.0 if is_on_floor() else velocity.y - _gravity * delta
	var wanted := to_next.normalized() * LEAD_SPEED
	_hurried -= delta
	if _player and global_position.distance_to(_player.global_position) > WAIT_DISTANCE:
		wanted = Vector3.ZERO
		face(_player.global_position)
		if _hurried <= 0.0:
			_hurried = 9.0
			say(HURRY_LINES.pick_random(), 2.2)
	velocity.x = move_toward(velocity.x, wanted.x, ACCELERATION * delta)
	velocity.z = move_toward(velocity.z, wanted.z, ACCELERATION * delta)
	move_and_slide()
	_turn_and_animate(Vector3(velocity.x, 0.0, velocity.z), delta)
