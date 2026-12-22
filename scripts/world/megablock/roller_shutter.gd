class_name RollerShutter
extends Area3D
## A heavy roller shutter over a shop entrance. The player raises and lowers
## it with the interact key; a locked one just rattles. The node sits at the
## bottom centre of the opening, with the shutter facing +Z (out to the
## concourse). The curtain rolls up into its housing, and its collision
## slides up with it. It clatters as it rolls, knocks into the housing at the
## top and slams onto the floor at the bottom (WorldSounds).
##
## A `scripted` shutter belongs to a trading shop (ShopHours): the player
## can't touch it, it goes up and down with the shop's hours (set_open()),
## and while it's down it's locked, with `locked_message` when tried.

const ROLL_TIME := 1.6
## How much of the curtain stays showing under the housing when open.
const OPEN_LIP := 0.25
const ROLL_DB := -2.0
const RATTLE_DB := -4.0

@export var width := 4.0
@export var height := 3.6
@export var locked := false
@export var start_open := false
## Worked by the shop (set_open()), not the player.
@export var scripted := false
## Said when the player tries it while it's locked.
@export var locked_message := "Locked tight. Bolted from the inside."

var is_open := false
## Whether it was locked when it was built.
var _was_locked := false
var _roll: Node3D
var _body: AnimatableBody3D
var _tween: Tween
var _sound: AudioStreamPlayer3D


func _ready() -> void:
	add_to_group(SaveGame.GROUP)
	_was_locked = locked
	monitoring = false
	var zone := BoxShape3D.new()
	zone.size = Vector3(width, 2.0, 3.0)
	var zone_collision := CollisionShape3D.new()
	zone_collision.shape = zone
	zone_collision.position.y = 1.0
	add_child(zone_collision)

	# The curtain hangs from a pivot at the top of the opening, so scaling
	# the pivot rolls it up into the housing.
	_roll = Node3D.new()
	_roll.name = "Roll"
	_roll.position.y = height
	add_child(_roll)
	var curtain := MegablockKit.shutter(width, height)
	curtain.position.y = -height
	_roll.add_child(curtain)

	_body = AnimatableBody3D.new()
	_body.name = "Body"
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, height, 0.12)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = height / 2.0
	_body.add_child(collision)
	add_child(_body)

	MegablockKit.shutter_housing(self, Vector3(0.0, height, 0.0), width, 0.0, height)
	_sound = WorldSounds.emitter(self, ROLL_DB, height * 0.7, 35.0)
	_sound.position.z = 0.2
	if start_open or is_open:
		is_open = true
		_apply(1.0)


func prompt() -> String:
	if scripted and is_open:
		return ""
	if locked:
		return "[E] Try shutter"
	return "[E] Lower shutter" if is_open else "[E] Raise shutter"


## The interact marker rides on the bottom edge of the curtain, so it goes up
## and down with it.
func marker_position() -> Vector3:
	var shown := _roll.scale.y * height
	var y := _body.position.y + minf(0.6, shown * 0.5)
	return to_global(Vector3(0.0, y, 0.12) + _roll.position * Vector3(0, 0, 1))


func interact(player: Node) -> void:
	if locked:
		if player.has_signal("message"):
			player.message.emit(locked_message)
		var rattle := create_tween()
		for i in 3:
			rattle.tween_property(_roll, "position:z", 0.03, 0.04)
			rattle.tween_property(_roll, "position:z", 0.0, 0.04)
		_play(WorldSounds.one("shutter_rattle"), RATTLE_DB)
		return
	if scripted:
		return
	_roll_to(not is_open)


## Raises or lowers it, rolling (with its sound) or, with `animate` off,
## straight away. Locked while it's down if `scripted`.
func set_open(open: bool, animate := true) -> void:
	if scripted:
		locked = not open
	if open == is_open:
		return
	if not animate or not is_inside_tree():
		is_open = open
		if _tween:
			_tween.kill()
		if _roll:
			_apply(1.0 if open else 0.0)
		return
	_roll_to(open)


## A shop's own shutters follow its hours, so they aren't saved.
func save_key() -> String:
	return "" if scripted else SaveGame.place_key("shutter", self)


func save_state() -> Dictionary:
	if is_open == start_open and locked == _was_locked:
		return {}
	return {"open": is_open, "locked": locked}


func load_state(state: Dictionary) -> void:
	locked = state["locked"]
	set_open(state["open"], false)


func _roll_to(open: bool) -> void:
	is_open = open
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var from := _openness()
	var time := ROLL_TIME * absf((1.0 if is_open else 0.0) - from)
	_tween.tween_method(_apply, from, 1.0 if is_open else 0.0, time)
	# The sound is a full roll ending in a knock or a slam at ROLL_TIME; a
	# shorter roll (turned back part way) starts it late, so the end lines up.
	_play(WorldSounds.one("shutter_up" if is_open else "shutter_down"), ROLL_DB, maxf(ROLL_TIME - time, 0.0))


func _openness() -> float:
	return clampf(1.0 - _roll.scale.y, 0.0, 1.0) / (1.0 - OPEN_LIP / height)


func _play(sound: AudioStream, volume_db: float, from := 0.0) -> void:
	_sound.stream = sound
	_sound.volume_db = volume_db
	_sound.play(from)


## 0 is closed, 1 is fully rolled up.
func _apply(amount: float) -> void:
	var shown := lerpf(1.0, OPEN_LIP / height, amount)
	_roll.scale.y = shown
	_body.position.y = (1.0 - shown) * height
