class_name KingsGuardTalk
extends Area3D
## The zone round a Kronos Kings enforcer on the toll gate where the
## interact key talks to him: the toll's paid to the men, not the gate
## (KingsToll has the menu). Rides along on the enforcer (KingsEnforcer),
## and goes quiet while he's fighting or down.

const RADIUS := 1.9

var guard: KingsEnforcer
var toll: KingsToll


func _ready() -> void:
	monitoring = false
	var shape := SphereShape3D.new()
	shape.radius = RADIUS
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.9
	add_child(collision)


func prompt() -> String:
	if not _can_talk():
		return ""
	if toll.is_paid():
		return "[E] Talk to the King"
	return "[E] Talk to the Kings  (toll %d Kin)" % KingsToll.TOLL


func prompt_info() -> Dictionary:
	if toll and toll.is_paid():
		return {"verb": "Talk", "name": "Kronos Kings enforcer", "tag": "KINGS", "tag_color": BrutalistKit.KINGS_RED}
	return {"verb": "Talk", "name": "Kronos Kings enforcer", "tag": "TOLL %d KIN" % KingsToll.TOLL, "tag_color": Color(0.95, 0.32, 0.22)}


## The marker hangs over his head, and walks with him.
func marker_position() -> Vector3:
	return (guard.global_position if guard else global_position) + Vector3(0.0, 2.3, 0.0)


func marker_radius() -> float:
	return 0.6


func interact(player: Node) -> void:
	if _can_talk():
		toll.talk(player, guard)


func _can_talk() -> bool:
	return guard != null and toll != null and guard.state != Thug.State.DOWN and not guard.is_engaged()
