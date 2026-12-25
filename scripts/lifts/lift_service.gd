class_name LiftService
extends RefCounted
## Lift 2, once it's been mended (LiftWorks): where it stops, whether you may
## get off there, and the ride. A new floor needs a line in STOPS, a front
## (LiftFront) to step out of, and a case in _set_off() if it's an area of its
## own. The buttons are FloorPanel.

## By floor: the name on the panel, and a flag that has to be set to get off
## there ("" for none) with what the attendant says till it is.
const STOPS := {
	0: {"name": "Ground floor", "place": "Lift lobby, north side", "needs": "", "refused": ""},
	1: {"name": "Floor 1", "place": "First floor gallery, north side", "needs": "", "refused": ""},
	2: {"name": "Floor 2", "place": "Kronos Kings territory", "needs": KingsToll.PAID_FLAG, "refused": "The Kings have a man on those doors. Pay your toll at their stair once, and he'll let the gate open."},
}
## How far out from the doors you step.
const STEP_OUT := 1.7


static func is_running() -> bool:
	return DialogueState.has_flag("lift_running")


static func may_stop(stop: int) -> bool:
	var needs: String = STOPS[stop]["needs"]
	return needs == "" or DialogueState.has_flag(needs)


## Out of the doors at `stop`, back to them (world space).
static func landing(stop: int) -> Transform3D:
	var frame := LiftFront.frame(2, stop)
	var facing := frame.basis * Vector3.BACK
	return Transform3D(Basis.looking_at(facing), frame * Vector3(0.0, 0.1, STEP_OUT))


## Rides from one floor to another. True if it set off.
static func ride(player: Node, from: int, to: int) -> bool:
	var loader := player.get_tree().get_first_node_in_group(AreaLoader.GROUP) as AreaLoader
	if from == to or loader == null or loader.is_busy() or not may_stop(to):
		return false
	_set_off(loader, to, RideScreen.lift(from, to))
	DialogueState.set_flag("lift_rode")
	var quests := player.get("quests") as QuestLog
	if quests and quests.is_active(LiftQuest.QUEST):
		quests.set_stage(LiftQuest.QUEST, "done")
		(player.get("relations") as Relations).change("heights_dwellers", 8)
	return true


static func _set_off(loader: AreaLoader, to: int, film: RideScreen) -> void:
	var stop: Dictionary = STOPS[to]
	if to == 2:
		var floor_two := FloorTwo.new()
		floor_two.name = "FloorTwo"
		floor_two.by_lift = true
		loader.enter(FloorTwo.AREA, floor_two, FloorTwo.TITLE, FloorTwo.SUBTITLE, loader._outside_floor_two(), "Back down the Kings' stair", film)
	elif loader.current == "megablock":
		loader.carry(landing(to), "%s  //  %s" % [AreaLoader.BLOCK_TITLE, stop["name"]], stop["place"], film)
	else:
		loader.leave_by(landing(to), "%s, by Lift 2" % stop["name"], film)
