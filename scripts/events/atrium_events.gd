class_name AtriumEvents
extends Node3D
## Things that happen on the ground floor while you're about. Every minute or
## two (GAP), with you on the atrium floor or the concourses and not busy, one
## of EVENTS starts, never one of the last few again:
##
##   pickpocket  somebody has your Kin and runs; catch him
##   shakedown   two thugs squeeze a shopper: fight them, pay, join in, watch
##   brawl       a King and a docker, a crowd and a bookmaker
##   robbery     Ozzo's or Grue's takings go across the concourse at a run
##   protection  the Kings' collector does his rounds, and somebody's short
##   blackout    a warning on the PA, then nothing but red lamps and yours
##   falling     something, or someone, comes down the shaft
##   preacher    a sermon, till the PA breaks it up
##   busker      a tune, and a hat
##   lost_child  who needs walking back to a parent across the concourse
##   courier     who's dropped something
##   stickup     after curfew: two of them, and they want your Kin
##   cold_night  while the block's heating is off (LiftPower): somebody sits down
##               by the fountain, and may not get up
##   turf_war    after curfew: Kings and local thugs, and no referee
##
## After curfew the townsfolk are at home, and only the ones marked "night"
## happen; the ones marked "day": false only happen then. Going
## indoors calls off whatever's going on, bar the blackout. Each is an
## AtriumEvent in this folder. In debug builds F9 starts the next one.
##
## Saved: how long till the next one, and a body that's fallen and hasn't been
## collected. Whatever is half way through when you save isn't.

const GROUP := "atrium_events"
const EVENTS := {
	"pickpocket": {"script": preload("res://scripts/events/pickpocket.gd"), "weight": 1.0},
	"shakedown": {"script": preload("res://scripts/events/shakedown.gd"), "weight": 1.0, "night": true},
	"brawl": {"script": preload("res://scripts/events/brawl.gd"), "weight": 0.9},
	"robbery": {"script": preload("res://scripts/events/robbery.gd"), "weight": 0.9},
	"protection": {"script": preload("res://scripts/events/protection.gd"), "weight": 0.8},
	"blackout": {"script": preload("res://scripts/events/blackout.gd"), "weight": 0.7, "night": true},
	"falling": {"script": preload("res://scripts/events/falling.gd"), "weight": 0.9, "night": true},
	"preacher": {"script": preload("res://scripts/events/preacher.gd"), "weight": 0.9},
	"busker": {"script": preload("res://scripts/events/busker.gd"), "weight": 0.9},
	"lost_child": {"script": preload("res://scripts/events/lost_child.gd"), "weight": 0.8},
	"courier": {"script": preload("res://scripts/events/courier.gd"), "weight": 0.9},
	"cold_night": {"script": preload("res://scripts/events/cold_night.gd"), "weight": 1.6, "night": true},
	"stickup": {"script": preload("res://scripts/events/stickup.gd"), "weight": 1.2, "night": true, "day": false},
	"turf_war": {"script": preload("res://scripts/events/turf_war.gd"), "weight": 1.2, "night": true, "day": false},
}
## Seconds before the first, between them, and between them at night.
const FIRST := Vector2(45.0, 75.0)
const GAP := Vector2(60.0, 120.0)
const NIGHT_GAP := Vector2(70.0, 130.0)
## If nothing can happen where you are, look again this much later.
const RETRY := 6.0
## How many others have to happen before one comes round again, and at night,
## when there are fewer to go round.
const REMEMBER := 5
const REMEMBER_NIGHT := 2
## You're on the ground floor below this height, and near enough to the
## atrium inside this far from its middle.
const GROUND_BELOW := 3.0
const NEARBY := 34.0
## Townsfolk start for home before the curfew itself, and people coming in
## then would only meet them on the way out.
const LAST_ORDERS := 21.2
const MORNING := 6.3
## Dialogue flags and words starting with this last as long as an event does.
const TEMPORARY := "event_"
## What a dropped parcel might hold, and what to say about it.
const PARCEL: Array[Dictionary] = [
	{"items": {"moramend": 1}, "text": "a course of Moramend"},
	{"items": {"imperial_kin": 16}, "text": "16 Kin, folded into a love letter"},
	{"items": {"lockpick": 4}, "text": "four very good lockpicks"},
	{"items": {"batteries": 2, "ration_bar": 1}, "text": "batteries and somebody's lunch"},
	{"items": {"brass_lighter": 1}, "text": "a brass lighter, engraved to a Captain Orlo"},
	{"items": {"scrap": 1}, "text": "a brick. A note on it says LAST WARNING"},
]
const TAKINGS := Vector2i(14, 18)
const SHOPS: Array[String] = ["ozzo", "grue"]
const RETURN_FEE := 10

## You've undone the string (open_package()).
signal package_opened(id: String)

var player: Node3D
var loader: AreaLoader
## The event going on, or null, and which it is.
var current: AtriumEvent
var current_id := ""
## Somebody who fell and hasn't been taken away, or the wreck of something.
var fallen: FallenThing

var _next := 0.0
var _recent: Array[String] = []
var _rng := RandomNumberGenerator.new()


func bind(the_player: Node3D, area_loader: AreaLoader) -> void:
	player = the_player
	loader = area_loader
	loader.moving.connect(func() -> void:
		if current:
			current.on_moving())
	loader.area_changed.connect(_on_area_changed)


func _on_area_changed(area: String) -> void:
	if current == null:
		return
	if current.goes_with_you():
		current.on_area(area)
	elif area != "megablock":
		call_off()


static func find(tree: SceneTree) -> AtriumEvents:
	return tree.get_first_node_in_group(GROUP) as AtriumEvents


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(DialogueBox.ACTION_GROUP)
	add_to_group(SaveGame.GROUP)
	_rng.randomize()
	_next = _rng.randf_range(FIRST.x, FIRST.y)
	_forget_temporary()


## What's gone on here lately, oldest first (for the news: NewsDesk).
func recent() -> Array[String]:
	return _recent


func town() -> Townsfolk:
	return get_parent().get_node_or_null("Townsfolk") as Townsfolk


func _process(delta: float) -> void:
	if current:
		if current.over:
			call_off()
		return
	if not _can_happen():
		return
	_next -= delta
	if _next <= 0.0:
		start_any()


func _unhandled_input(event: InputEvent) -> void:
	if OS.is_debug_build() and event.is_action_pressed("debug_next_event") and current == null:
		start_any()


## You're about on the ground floor, on your feet and with nothing else on.
func _can_happen() -> bool:
	if player == null or town() == null or loader.current != "megablock" or loader.is_busy():
		return false
	if player.input_locked or player.stats.dead or player.global_position.y > GROUND_BELOW:
		return false
	if maxf(absf(player.global_position.x), absf(player.global_position.z)) > NEARBY:
		return false
	for enemy in get_tree().get_nodes_in_group(GameMusic.ENEMY_GROUP):
		if enemy.has_method("is_engaged") and enemy.call("is_engaged"):
			return false
	return true


## Too late for the townsfolk to be about.
func is_night() -> bool:
	var clock := HiveClock.find(get_tree())
	return clock != null and (clock.hour >= LAST_ORDERS or clock.hour < MORNING)


## Starts one that can happen here and now and hasn't lately; if there isn't
## one, looks again in a bit.
func start_any() -> void:
	var night := is_night()
	var ids: Array[String] = []
	var weights: Array[float] = []
	for id: String in EVENTS:
		if not _recent.has(id) and EVENTS[id].get("night" if night else "day", not night):
			ids.append(id)
			weights.append(EVENTS[id]["weight"])
	while not ids.is_empty():
		var i := _rng.rand_weighted(PackedFloat32Array(weights))
		if start(ids[i]):
			return
		ids.remove_at(i)
		weights.remove_at(i)
	_next = RETRY
	if not _recent.is_empty():
		_recent.pop_front()


func _make(id: String) -> AtriumEvent:
	var event: AtriumEvent = (EVENTS[id]["script"] as GDScript).new()
	event.name = id.to_pascal_case()
	event.director = self
	event.player = player
	event.town = town()
	return event


## Starts an event now, whatever's just been on. False if it can't happen
## where you are.
func start(id: String) -> bool:
	if current:
		return false
	var event := _make(id)
	add_child(event)
	if not event.can_start():
		event.queue_free()
		return false
	_recent.append(id)
	while _recent.size() > (REMEMBER_NIGHT if is_night() else REMEMBER):
		_recent.pop_front()
	current = event
	current_id = id
	event.begin()
	return true


## Clears away the event going on, finished or not.
func call_off() -> void:
	if current == null:
		return
	current.queue_free()
	current = null
	current_id = ""
	_forget_temporary()
	var gap := NIGHT_GAP if is_night() else GAP
	_next = _rng.randf_range(gap.x, gap.y)


## Drops the flags only an event needs, and what's been said to its people, so
## the next one starts fresh.
func _forget_temporary() -> void:
	for flag: String in DialogueState.flags.keys():
		if flag.begins_with(TEMPORARY) or flag.begins_with("said:" + TEMPORARY):
			DialogueState.clear_flag(flag)
	for word: String in DialogueState.words.keys():
		if word.begins_with(TEMPORARY):
			DialogueState.words.erase(word)


# --- Conversations (DialogueBox.ACTION_GROUP) --------------------------------------

func dialogue_action(action: String, _by: Node) -> String:
	if not action.begins_with(TEMPORARY):
		return ""
	action = action.trim_prefix(TEMPORARY)
	for shop in SHOPS:
		if action == "takings_" + shop:
			_takings_returned(shop)
			return ""
	return current.on_action(action) if current else ""


## Whose takings you've got in your bag, any time after the robbery.
func _takings_returned(shop: String) -> void:
	DialogueState.clear_flag("takings_" + shop)
	player.inventory.add(AtriumEvent.KIN, RETURN_FEE)
	player.message.emit("Received %d Kin" % RETURN_FEE)
	player.karma.record("Took %s's stolen takings back" % shop.capitalize(), 4)
	player.relations.change("heights_dwellers", 5)


# --- Things that aren't yours ----------------------------------------------------------

## Opens a parcel or a bag of takings from the player's backpack (one has
## already been taken out). What's inside goes in instead.
static func open_package(id: String, by: Node) -> void:
	var inside := {}
	var text := ""
	if Items.DEFS[id]["opens"] == "takings":
		var amount := randi_range(TAKINGS.x, TAKINGS.y)
		inside = {AtriumEvent.KIN: amount}
		text = "%d Kin, and somebody's shopping list" % amount
		for shop in SHOPS:
			DialogueState.clear_flag("takings_" + shop)
		by.karma.record("Kept a shop's stolen takings", -3)
	else:
		var parcel: Dictionary = PARCEL.pick_random()
		inside = parcel["items"]
		text = parcel["text"]
		by.karma.record("Opened a parcel that wasn't yours", -2)
	by.message.emit("Inside: %s" % text)
	for item: String in inside:
		var left := int(inside[item]) - int(by.inventory.add(item, inside[item]))
		if left > 0:
			var pickup := Pickup.new()
			pickup.item_id = item
			pickup.amount = left
			by.get_parent().add_child(pickup)
			pickup.global_position = by.global_position + Vector3(0.6, 0.0, 0.6)
	var events := find(by.get_tree())
	if events:
		events.package_opened.emit(id)


# --- Saves (SaveGame) ------------------------------------------------------------------

func save_key() -> String:
	return "atrium_events"


func save_state() -> Dictionary:
	var state := {"next": _next, "recent": _recent.duplicate()}
	if is_instance_valid(fallen) and fallen.is_body() and fallen.landed and not fallen.is_queued_for_deletion():
		state["body"] = fallen.save_body()
	if current and not current.over and current.owed() > 0:
		state["owed"] = current.owed()
	return state


func load_state(state: Dictionary) -> void:
	_next = float(state.get("next", _next))
	_recent.assign(state.get("recent", []))
	if int(state.get("owed", 0)) > 0:
		player.inventory.add(AtriumEvent.KIN, int(state["owed"]))
	if state.has("body"):
		fallen = FallenThing.new()
		fallen.restore(state["body"])
		add_child(fallen)
