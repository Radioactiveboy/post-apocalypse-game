class_name PassengerLift
extends Node3D
## Lift 1, running: the car (LiftCar), who's in it, and where it's going. You
## walk in, press for a floor (LiftPanel), the doors shut, and you stand there
## while it goes, with whoever else got on (LiftRiders).
##
## Only the floor you're on is ever built (AreaLoader), so the car doesn't
## climb through the block: once the doors are shut it's taken, with everyone
## in it just as they're standing, to a length of shaft of its own (LiftShaft)
## a long way off. What goes past the window there is the ride; meanwhile the
## floors are changed over, unseen, and then it's put behind the landing doors
## of the one it's for. Nobody in it can tell.
##
## It belongs to the world, not to any floor, and remembers where it was left.

const GROUP := "passenger_lift"
const RIDE_AT := Vector3(-420.0, 20.0, -420.0)
## The speed it gets up to (m/s of what's going past), and how it gets there.
const TOP_SPEED := 9.0
const GATHER := 3.2
const PER_STOREY := 1.15
const LEAST := 4.6
const DWELL := 14.0

enum State { WAITING, MOVING, OPEN }

signal arrived(floor_id: String)
signal left(floor_id: String)

var car: LiftCar
var shaft: LiftShaft
var riders: LiftRiders
var at := "4"
var going := ""
var state := State.WAITING
## Somebody's aboard with the floors changing over: the player.
var riding := false

var _loader: AreaLoader
var _player: CharacterBody3D
var _busy := false
var _next := ""
var _storey := 4.0
var _gone := 0.0
var _dwell := 0.0


static func find(tree: SceneTree) -> PassengerLift:
	return tree.get_first_node_in_group(GROUP) as PassengerLift if tree else null


func bind(player: CharacterBody3D, loader: AreaLoader) -> void:
	_player = player
	_loader = loader


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(SaveGame.GROUP)
	shaft = LiftShaft.new()
	shaft.name = "RideShaft"
	shaft.transform = Transform3D(Megablock.side_frame(LiftCore.SIDE).basis, RIDE_AT)
	add_child(shaft)
	car = LiftCar.new()
	car.name = "Car"
	add_child(car)
	var spot := DagboreSpot.new()
	spot.name = "PanelSpot"
	spot.verb = "Use"
	spot.label = "Lift panel"
	spot.size = Vector3(1.5, 2.0, 1.5)
	spot.position = Vector3(0.66, 0.0, -0.5)
	spot.marker = LiftCar.PANEL - spot.position + Vector3(-0.1, 0.35, 0.0)
	spot.use = func(player: Node) -> void: LiftPanel.open_for(self, player)
	car.add_child(spot)
	riders = LiftRiders.new()
	riders.name = "Riders"
	riders.lift = self
	car.add_child(riders)
	_stand_at(at)
	_show()


func is_running() -> bool:
	return DialogueState.has_flag(LiftStops.RUNNING)


## Standing at a floor, and not on its way anywhere.
func is_at(id: String) -> bool:
	return at == id and going == ""


func is_coming(id: String) -> bool:
	return going == id or _next == id


## What the boards say: the floor it's passing.
func shown_floor() -> String:
	var nearest := roundi(_storey)
	return "G" if nearest == 0 else str(nearest)


func holds_player() -> bool:
	return _player != null and car.holds(_player.global_position)


## Everything there is to see of it is on the floor the player's on.
func _process(delta: float) -> void:
	_show()
	if state == State.OPEN and not _busy:
		_dwell -= delta
		if _dwell <= 0.0 and not holds_player() and not _in_the_way() and not riders.is_boarding():
			_shut()


func _show() -> void:
	var here: bool = riding or (is_running() and _loader != null and LiftStops.at(at)["area"] == _loader.current and going == "")
	if car.visible != here:
		car.visible = here
		car.process_mode = Node.PROCESS_MODE_INHERIT if here else Node.PROCESS_MODE_DISABLED


func _stand_at(id: String) -> void:
	at = id
	_storey = LiftStops.at(id)["storey"]
	car.global_transform = LiftStops.car_frame(id)
	car.show_motion(_gone, 0.0, _storey)
	car.show_floor(shown_floor(), 0, _line(id))


## What runs along the board over its doors.
func _line(id: String) -> String:
	var stop := LiftStops.at(id)
	return "%s %s   %s      " % [stop["kanji"], String(stop["name"]).to_upper(), String(stop.get("note", "")).to_upper()]


func _in_the_way() -> bool:
	return (_player != null and car.blocks_doors(_player.global_position)) or riders.in_doorway()


# --- Being told where to go -------------------------------------------------------------

## The button on a landing.
func call_to(id: String) -> void:
	if not is_running():
		return
	if _busy:
		if going != id and not riding:
			_next = id
		return
	if at == id:
		_open()
		return
	_go(id)


## The panel. "" if it's off, or why it isn't.
func send(id: String) -> String:
	var stop := LiftStops.at(id)
	if not LiftStops.is_open(stop):
		return stop.get("why", "No power.")
	if at == id and going == "":
		return "You're on it."
	if _busy:
		return "Doors are moving."
	if fighting():
		return "Not with somebody trying to kill you. The doors won't shut on a fight."
	if _loader.is_busy():
		return "Wait."
	_go(id)
	return ""


func fighting() -> bool:
	for enemy in get_tree().get_nodes_in_group(GameMusic.ENEMY_GROUP):
		if enemy.has_method("is_engaged") and enemy.call("is_engaged") and (enemy as Node3D).is_inside_tree() and (enemy as Node3D).global_position.distance_to(_player.global_position) < 30.0:
			return true
	return false


func _open() -> void:
	if state == State.OPEN:
		_dwell = DWELL
		return
	_busy = true
	var landing := LiftLanding.find(get_tree(), at)
	if landing:
		landing.move_doors(true)
	await car.move_doors(true)
	state = State.OPEN
	_dwell = DWELL
	_busy = false
	arrived.emit(at)
	riders.change(at)


func _shut() -> void:
	_busy = true
	var landing := LiftLanding.find(get_tree(), at)
	if landing:
		landing.move_doors(false)
	await car.move_doors(false)
	state = State.WAITING
	_busy = false
	if _next != "" and _next != at:
		var to := _next
		_next = ""
		_go(to)


## The whole of a journey, with the player in it or without.
func _go(to: String) -> void:
	_busy = true
	if state == State.OPEN:
		# Not on anybody.
		var patience := 6.0
		while _in_the_way() and patience > 0.0:
			if patience > 5.9:
				_player.message.emit("Stand clear of the doors")
			await _wait(0.2)
			patience -= 0.2
		if _in_the_way():
			_busy = false
			return
		await _shut()
		_busy = true
	going = to
	left.emit(at)
	var way := 1 if float(LiftStops.at(to)["storey"]) > _storey else -1
	var aboard := holds_player()
	if aboard:
		# A lock-off: they can look and walk about, and that's all.
		_loader.board()
		riding = true
		_shift(shaft.global_transform)
		shaft.begin(way)
	car.chime(false)
	await _travel(to, way, aboard)
	going = ""
	if aboard:
		_shift(LiftStops.car_frame(to))
		shaft.visible = false
		riding = false
		_loader.alight()
	_stand_at(to)
	_show()
	riders.meet(to, aboard)
	car.chime()
	await _wait(0.35)
	_busy = false
	await _open()


## Runs the shaft past the window, or only the numbers if there's nobody in it
## to see, until it's there and so is the floor.
func _travel(to: String, way: int, aboard: bool) -> void:
	var from := _storey
	var target := float(LiftStops.at(to)["storey"])
	var least := maxf(LEAST, absf(target - from) * PER_STOREY + 2.4) if aboard else absf(target - from) * 0.9 + 1.0
	var area: String = LiftStops.at(to)["area"]
	var loaded := not aboard or _loader.current == area
	if not loaded:
		# Once it's properly under way, so a hitch is lost in the noise.
		_change_over.call_deferred(area)
	var time := 0.0
	var speed := 0.0
	var line := "%s %s      " % ["上" if way > 0 else "下", String(LiftStops.at(to)["name"]).to_upper()]
	while true:
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		var delta := get_physics_process_delta_time()
		time += delta
		if not loaded:
			loaded = _loader.current == area and not _loader._busy
		var braking := loaded and time > least - TOP_SPEED / GATHER
		speed = move_toward(speed, 0.0 if braking else TOP_SPEED, GATHER * delta)
		var step := speed * delta * way
		_gone += step
		# The numbers keep pace with the time there is.
		var share := smoothstep(0.0, 1.0, minf(time / least, 1.0 if loaded else 0.85))
		_storey = lerpf(from, target, share)
		car.show_motion(_gone, speed / TOP_SPEED, _storey)
		car.show_floor(shown_floor(), way, line)
		if aboard:
			shaft.show_at(_gone, step)
			_sway(speed / TOP_SPEED, time)
		if loaded and time > least * 0.5 and speed <= 0.02:
			break
	_storey = target


func _change_over(area: String) -> void:
	await _wait(0.9)
	_loader.travel(area)


## It isn't perfectly quiet on its rails.
func _sway(rush: float, time: float) -> void:
	shaft.position = RIDE_AT + Vector3(sin(time * 7.3), 0.0, cos(time * 5.9)) * 0.007 * rush


## Takes the car, and the player with it, from where it is to `to`: they stay
## exactly where they were in it.
func _shift(to: Transform3D) -> void:
	var from := car.global_transform
	var place := from.affine_inverse() * _player.global_position
	car.global_transform = to
	_player.global_position = to * place
	_player.reset_physics_interpolation()
	car.reset_physics_interpolation()


func _wait(seconds: float) -> void:
	var pause := create_tween()
	pause.tween_interval(maxf(seconds, 0.01))
	await pause.finished


# --- Saves (SaveGame) ---------------------------------------------------------------------

func save_key() -> String:
	return "passenger_lift"


func save_state() -> Dictionary:
	return {"at": at} if is_running() else {}


func load_state(saved: Dictionary) -> void:
	_stand_at(saved.get("at", "4"))
