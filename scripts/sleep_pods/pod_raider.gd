class_name PodRaider
extends NightThug
## One of the thugs who come for the sleep pods at night (PodRaid). He makes
## straight for the door and has it out with whoever's minding it, unless he
## runs into you first. With nobody minding it he hangs about outside.

const RAIDER_LEVELS := Vector2i(2, 4)
## He goes for the guard from this far.
const GUARD_SIGHT := 9.0
const RAID_LINES: Array[String] = ["Boots off, eyes shut, pockets full. Come on!", "He's only one man!", "Get past him! Get the drawers!"]
const RAID_BODY := "He came to go through people's boots while they slept. He's got a nail or two in him that say he didn't."

var guard: Thug
## You've had a hand in it.
var struck_by_player := false


func _init() -> void:
	super._init()
	display_name = "Pod raider"
	level = randi_range(RAIDER_LEVELS.x, RAIDER_LEVELS.y)
	body_description = RAID_BODY
	loot = {"imperial_kin": 5, "scrap": 1}


func _lurk() -> Vector3:
	if guard and guard.state != State.DOWN and guard.is_visible_in_tree() and global_position.distance_to(guard.global_position) < GUARD_SIGHT and _can_see(guard):
		go_for(guard)
		return Vector3.ZERO
	return super()


func go_for(foe: Node3D) -> void:
	var lines := ambush_lines
	ambush_lines = RAID_LINES
	super.go_for(foe)
	ambush_lines = lines


func take_hit(damage: float, attacker: Node3D, direction: Vector3) -> void:
	if attacker and attacker.is_in_group("player"):
		struck_by_player = true
	super.take_hit(damage, attacker, direction)
