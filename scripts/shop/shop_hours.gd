class_name ShopHours
extends Node
## Opens and shuts a trading shop with the hive's curfew (HiveClock). When
## curfew starts its shutters roll down and it stops trading (ShopWindow
## asks is_trading()); when curfew lifts they roll back up. A shutter won't
## come down on the player: if they're still in the shop or under its
## shutters, the keeper tells them to get out, and it waits till they have.
##
## Make the shop's shutters `scripted` RollerShutters, then add one of these
## as a child of the shop's Node3D with them in `shutters`.

## The shop has opened (true) or shut (false), once its shutters are moving.
## Also sent as the level starts.
signal changed(open: bool)

const GROUP := "shop_hours"
## How often a shutter waiting on the player looks again, in seconds.
const RETRY := 0.5

## The Traders id this shop deals as, if it trades through ShopWindow.
@export var trader := ""
## Shown as the keeper's words when the player's in the way at closing.
@export var hurry_message := ""
## A door (AreaDoor) that's locked while the shop's shut, and what it says.
@export var door_shut_message := "Shut for curfew."

var shutters: Array[RollerShutter] = []
## Where the player mustn't be when the shutters come down, in the parent's
## space (the shop's floor and the strip under its shutters).
var keep_clear := AABB()
var door: AreaDoor

var is_open := true

var _want_open := true
var _retry := 0.0
var _hurried := false
var _door_message := ""
var _door_label := ""


## False if `trader` has a shop that's shut right now.
static func is_trading(tree: SceneTree, trader_id: String) -> bool:
	for node in tree.get_nodes_in_group(GROUP):
		var hours := node as ShopHours
		if hours and hours.trader == trader_id:
			return hours.is_open
	return true


func _ready() -> void:
	add_to_group(GROUP)
	set_process(false)
	if door:
		_door_message = door.locked_message
		_door_label = door.label
	# Once the clock is surely in the tree.
	_bind_clock.call_deferred()


func _bind_clock() -> void:
	var clock := HiveClock.find(get_tree())
	if clock == null:
		return
	clock.curfew_changed.connect(_on_curfew_changed)
	_want_open = not clock.curfew
	_set_open(_want_open, false)


func _on_curfew_changed(curfew: bool) -> void:
	_want_open = not curfew
	_hurried = false
	_retry = 0.0
	set_process(true)


func _process(delta: float) -> void:
	_retry -= delta
	if _retry > 0.0:
		return
	_retry = RETRY
	if _want_open == is_open:
		set_process(false)
		return
	if not _want_open and _player_in_the_way():
		if not _hurried and hurry_message != "":
			_hurried = true
			var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP)
			if player and player.has_signal("message"):
				player.emit_signal("message", hurry_message)
		return
	_set_open(_want_open, true)
	set_process(false)


func _set_open(open: bool, animate: bool) -> void:
	is_open = open
	for shutter in shutters:
		if is_instance_valid(shutter):
			shutter.set_open(open, animate)
	if door:
		door.locked_message = _door_message if open else door_shut_message
		door.label = _door_label if open else "Try the door"
	changed.emit(open)


func _player_in_the_way() -> bool:
	var parent := get_parent() as Node3D
	var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	if parent == null or player == null or keep_clear.size == Vector3.ZERO:
		return false
	var local := parent.global_transform.affine_inverse() * player.global_position
	return keep_clear.has_point(local)
