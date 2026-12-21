class_name PodTerminal
extends Area3D
## A free pod's cogitator in the Wesland Working Terminus. Once checked in at
## reception, the player can log in and work a shift (TerminalShift), paid
## in Imperial Kin. The node sits on the pod floor in front of the desk.

var pod_number := 1
var _shifts := 0


func _ready() -> void:
	monitoring = false
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.8, 2.0, 1.2)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 1.0
	add_child(collision)


func prompt() -> String:
	if not DialogueState.has_flag(WeslandTerminus.CHECKED_IN_FLAG):
		return "[E] Use the terminal"
	return "[E] Log in to pod %02d" % pod_number if _shifts == 0 else "[E] Work another shift"


func interact(player: Node) -> void:
	if not DialogueState.has_flag(WeslandTerminus.CHECKED_IN_FLAG):
		if player.has_signal("message"):
			player.emit_signal("message", "LABOURER NOT RECOGNISED. Check in at reception.")
		return
	_shifts += 1
	TerminalShift.open_for(player, pod_number * 31 + _shifts, pod_number)
