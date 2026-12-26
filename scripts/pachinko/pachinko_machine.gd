class_name PachinkoMachine
extends Area3D
## Somewhere to sit at one of Tengoku's machines (TengokuParlour builds the
## machine itself). The node is on the floor under the machine's front, facing
## the player along +Z. The interact key opens PachinkoScreen.
##
## It keeps its board between goes, so spins waiting, or the rounds of a
## jackpot you got up from, are there when you sit down again. New nails in the
## morning, and it starts afresh.

var number := 1
var model := {}
var parlour: TengokuParlour

var _board: PachinkoBoard
var _board_day := -1


func _ready() -> void:
	monitoring = false
	var shape := BoxShape3D.new()
	shape.size = Vector3(TengokuKit.MACHINE.x, 1.5, 0.75)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, 0.85, 0.32)
	add_child(collision)


func board() -> PachinkoBoard:
	if _board == null or _board_day != Tengoku.day():
		_board = PachinkoBoard.new(model, Tengoku.nails(number))
		_board.spring = Tengoku.spring(number)
		_board_day = Tengoku.day()
	return _board


## Paid out all it's going to today, once any jackpot's been played out.
func is_done() -> bool:
	return Tengoku.is_full(number) and not board().in_fever()


func has_power() -> bool:
	return parlour == null or parlour.has_power()


func prompt() -> String:
	return "[E] Play No. %d" % number


func prompt_info() -> Dictionary:
	if not has_power():
		return {"verb": "Look at", "name": "No. %d, dark" % number, "tag": "NO POWER", "tag_color": Color(0.7, 0.3, 0.25)}
	if is_done():
		return {"verb": "Look at", "name": "No. %d %s" % [number, model["name"]], "tag": "SHUT TILL MORNING", "tag_color": Color(1.0, 0.35, 0.25)}
	return {"verb": "Play", "name": "No. %d %s" % [number, model["name"]], "tag": model["tag"], "tag_color": (model["color"] as Color).lerp(Color.WHITE, 0.3)}


func marker_position() -> Vector3:
	return global_position + global_basis * Vector3(0.0, 1.15, 0.06)


func marker_radius() -> float:
	return 0.35


func interact(player: Node) -> void:
	if not has_power():
		player.emit_signal("message", "Dead. The balls have stopped where they were.")
	elif is_done():
		player.emit_signal("message", "A card's been slipped behind the glass: PAID OUT. SEE YOU TOMORROW.")
	else:
		PachinkoScreen.open_for(self, player)
