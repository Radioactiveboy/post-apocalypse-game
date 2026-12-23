class_name WaterEvents
extends Node3D
## What happens at Nigori Mizu (NigoriMizu) while it's open and you're in it
## or just outside. Every so often (GAP), when you're not busy and nothing's
## going on out in the atrium, one of EVENTS starts, never the same one twice
## running:
##
##   burst      a pipe lets go over the shop floor: shut the valve
##   parched    a docker with no Kin and a dry throat
##   red        a bad batch comes down the main, and it's red
##   drinker    a customer finds out about the fourth bottle
##   inspector  Morami come looking for their missing water (once: what you
##              tell them settles it)
##
## Each is an AtriumEvent, for its helpers, but this runs them. Going away,
## or the shutter coming down, calls it off. None is saved half way through.

const EVENTS := {
	"burst": {"script": preload("res://scripts/water/water_burst.gd"), "weight": 1.0},
	"parched": {"script": preload("res://scripts/water/water_parched.gd"), "weight": 1.0},
	"red": {"script": preload("res://scripts/water/water_red.gd"), "weight": 0.8},
	"drinker": {"script": preload("res://scripts/water/water_drinker.gd"), "weight": 0.9},
	"inspector": {"script": preload("res://scripts/water/water_inspector.gd"), "weight": 1.3},
}
const FIRST := Vector2(10.0, 20.0)
const GAP := Vector2(50.0, 95.0)
## You're about if you're this near the middle of the shop; an event that's
## started is called off beyond LEFT.
const NEAR := 10.0
const LEFT := 26.0
## People who came in late would only be put out again.
const LAST_ORDERS := 21.0
const PREFIX := "event_"

var shop: NigoriMizu
## The event going on, or null, and which it is.
var current: AtriumEvent
var current_id := ""

var _next := 0.0
var _last := ""
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_next = _rng.randf_range(FIRST.x, FIRST.y)


func _process(delta: float) -> void:
	if current:
		if current.over or not shop.hours.is_open or _distance() > LEFT:
			call_off()
		return
	if not _can_happen():
		return
	_next -= delta
	if _next <= 0.0:
		start_any()


func _distance() -> float:
	var player := shop.find_player()
	return player.global_position.distance_to(shop.to_global(Vector3(0.0, 0.0, 2.0))) if player else INF


func _can_happen() -> bool:
	if not shop.hours.is_open or shop.keeper == null or _distance() > NEAR:
		return false
	var player := shop.find_player()
	if player.get("input_locked") or player.get("stats").dead:
		return false
	var clock := HiveClock.find(get_tree())
	if clock and clock.hour >= LAST_ORDERS:
		return false
	var atrium := AtriumEvents.find(get_tree())
	return atrium != null and atrium.town() != null and atrium.current == null


func start_any() -> void:
	var ids: Array[String] = []
	var weights := PackedFloat32Array()
	for id: String in EVENTS:
		if id != _last:
			ids.append(id)
			weights.append(EVENTS[id]["weight"])
	while not ids.is_empty():
		var i := _rng.rand_weighted(weights)
		if start(ids[i]):
			return
		ids.remove_at(i)
		weights.remove_at(i)


## Starts an event now. False if it can't happen.
func start(id: String) -> bool:
	if current:
		return false
	var event: WaterEvent = (EVENTS[id]["script"] as GDScript).new()
	event.name = id.to_pascal_case()
	event.shop = shop
	event.player = shop.find_player()
	event.director = AtriumEvents.find(get_tree())
	event.town = event.director.town()
	add_child(event)
	if not event.can_start():
		event.queue_free()
		return false
	current = event
	current_id = id
	_last = id
	event.begin()
	return true


## Clears away the event going on, finished or not.
func call_off() -> void:
	if current == null:
		return
	current.queue_free()
	current = null
	current_id = ""
	_next = _rng.randf_range(GAP.x, GAP.y)


## A choice's "do", without its "water_" (NigoriMizu.dialogue_action()).
func dialogue_action(action: String) -> String:
	if current and action.begins_with(PREFIX):
		return current.on_action(action.trim_prefix(PREFIX))
	return ""
