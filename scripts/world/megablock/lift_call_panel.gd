class_name LiftCallPanel
extends Area3D
## The call button beside one of the hab lifts (LiftFront), three in the north
## lobby and Lift 2's on the galleries above. None of them work to begin with:
## using one tells the player so, and finding that out moves the "get home"
## quest on to finding another way up (see QuestLog). Once Lift 2's been
## mended (LiftWorks), its panels bring up the floor buttons (FloorPanel).
## The node sits on the floor in front of the lift; `size` is the box where the
## prompt shows.

@export var lift_number := 1
## The lift whose doors were forced apart on an empty shaft.
@export var forced := false
## The floor it's on.
var stop := 0
var front: LiftFront
@export var size := Vector3(1.8, 2.4, 1.8)

const MESSAGES: Array[String] = [
	"Hab Lift 1. You thumb the call button. Nothing. Not a click, not a hum.",
	"Hab Lift 2. Its floor light glows red, stuck. You lean on the button and nothing moves in the shaft. A card in the frame says ENQUIRIES: LIFT WORKS, ALONG THE CONCOURSE.",
]
const FORCED_MESSAGE := "Hab Lift 3. The doors have been jemmied apart on a black shaft. No car, no cables, just cold air coming down."


func _ready() -> void:
	monitoring = false
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = size.y / 2.0
	add_child(collision)


func prompt() -> String:
	if _runs():
		return "[E] Ride Lift 2"
	return "[E] Look into the shaft" if forced else "[E] Call the lift"


func _runs() -> bool:
	return lift_number == 2 and front != null and LiftService.is_running()


func interact(player: Node) -> void:
	if _runs():
		FloorPanel.open_for(player, stop, front)
		return
	var text := FORCED_MESSAGE if forced else MESSAGES[clampi(lift_number - 1, 0, MESSAGES.size() - 1)]
	if player.has_signal("message"):
		player.emit_signal("message", text)
	var quests := player.get("quests") as QuestLog
	if quests:
		quests.set_stage("get_home", "find_way_up")
