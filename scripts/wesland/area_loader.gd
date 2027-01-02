class_name AreaLoader
extends Node
## Moves the player between areas that aren't drawn at the same time, behind
## a LoadingScreen. The megablock stays loaded (everyone in it carries
## on as they were) but is hidden, so not drawn, while the player is in an
## interior; the interior is built when entered and freed on leaving, so it
## costs nothing the rest of the time.
##
## Areas: "megablock" (the ground floor, see Megablock), "wesland" (the
## Wesland Working Terminus, see WeslandTerminus), "kings_gym" (the
## Kronos Kings' gym on Floor 2, see KingsGym), "floor_two" (Floor 2:
## the gallery and the Kings' quarter, up their stair, see FloorTwo), "sabos"
## (the food shop on Floor 2, see Sabos), "floor_three" (the turf war up the
## next stair, see FloorThree), "floor_four" (the plant deck above that, see
## FloorFour), "laundrette" (Fenn's Wash &
## Fold on Floor 1, see Laundrette), "baseline_boozer" (the bar on the south
## concourse, see BaselineBoozer), "boozer_toilets" (out the back of it, see
## BoozerToilets), "underhive_sewers" (down the hole in those, see Sewers),
## "dagbore_depot" and "shaft_7" (out through the transit gate, see
## DagboreShift), "foundry_9" (through the depot's foundry door, see
## FoundryShift). AreaDoor calls travel(). One interior can lead to
## another.
## Other interiors are handed to enter() ready-made, with where leaving puts
## the player (the first-floor flats, see ApartmentDoor).

const GROUP := "area_loader"
## Where interiors are built: well away from the megablock, so it can stay
## loaded without anything showing through.
const INTERIOR_ORIGIN := Vector3(400.0, 0.0, 400.0)
## The shortest a loading card stays up, so it reads as a place change.
const MIN_LOAD_TIME := 1.1
## This far below an interior built in place (m) is out of it.
const DROP := 2.0
## Below this (world y) there's nothing to land on. Saves made on the way down
## start here too.
const VOID := -30.0
## The block itself, on the card for going back out to it.
const BLOCK_TITLE := "Happy Heights Megablock 1"
const BLOCK_ZONE := "Zone I-22"

signal area_changed(area: String)
## A loading card has just covered the screen; nothing's been built or freed yet.
signal moving

var player: CharacterBody3D
var megablock: Node3D
var current := "megablock"
## The name of the interior the player is in, as on its loading card.
var current_title := ""

var _screen: LoadingScreen
var _interior: Node3D
var _busy := false
## Where leaving the current interior puts the player, and the card's line.
var _outside := Transform3D.IDENTITY
var _leaving := ""
## The current interior is built in place, over the block (see enter()).
var _in_place := false
## Its floor (world y): floor_y(), for the ones built in place. Not where you
## came in, which might be the top of a stair down to it.
var _floor_at := 0.0
## The player's shut in the lift between floors (PassengerLift): areas change
## round them with no card up, and nobody moves them or holds them still.
var _aboard := false
var _unseen: UnseenScreen


## No card at all, for changing areas where the player can't see out.
class UnseenScreen extends LoadingScreen:
	func _ready() -> void:
		pass

	func _process(_delta: float) -> void:
		pass

	func show_card(_title: String, _subtitle: String, _line := "") -> void:
		pass

	func progress(_to: float, _over: float) -> void:
		pass

	func hide_card() -> void:
		pass


func _ready() -> void:
	add_to_group(GROUP)
	_screen = LoadingScreen.new()
	_screen.name = "LoadingScreen"
	add_child(_screen)
	_unseen = UnseenScreen.new()
	_unseen.name = "UnseenScreen"
	add_child(_unseen)


## Shut in the lift, and then out of it again at the landing it's got to.
func board() -> void:
	_aboard = true


func alight() -> void:
	_aboard = false
	if player.has_method("refresh_prompt"):
		player.call("refresh_prompt")


func bind(the_player: CharacterBody3D, level: Node3D) -> void:
	player = the_player
	megablock = level


func travel(area: String) -> void:
	match area:
		"wesland":
			var terminus := WeslandTerminus.new()
			terminus.name = "WeslandTerminus"
			enter(area, terminus, WeslandTerminus.TITLE, "Happy Heights // East Mezzanine", _outside_wesland(), "Leaving the Wesland Working Terminus")
		KingsGym.AREA:
			var gym := KingsGym.new()
			gym.name = "KingsGym"
			enter(area, gym, KingsGym.TITLE, KingsGym.SUBTITLE, _outside_gym(), "Leaving the Kings' gym")
		FloorTwo.AREA:
			var floor_two := FloorTwo.new()
			floor_two.name = "FloorTwo"
			floor_two.from_stair3 = current == FloorThree.AREA
			floor_two.from_sabos = current == Sabos.AREA
			enter(area, floor_two, FloorTwo.TITLE, FloorTwo.SUBTITLE, _outside_floor_two(), "Back down the Kings' stair")
		Sabos.AREA:
			enter(area, Sabos.new(), Sabos.TITLE, Sabos.SUBTITLE, _outside_floor_two(), "Back down the Kings' stair")
		FloorThree.AREA:
			var floor_three := FloorThree.new()
			floor_three.name = "FloorThree"
			floor_three.from_stair4 = current == FloorFour.AREA
			enter(area, floor_three, FloorThree.TITLE, FloorThree.SUBTITLE, _outside_floor_two(), "Back down the Kings' stair", RideScreen.climb() if current == FloorTwo.AREA else null)
		FloorFour.AREA:
			enter(area, FloorFour.new(), FloorFour.TITLE, FloorFour.SUBTITLE, _outside_floor_two(), "Back down the Kings' stair")
		Laundrette.AREA:
			var laundrette := Laundrette.new()
			laundrette.name = "Laundrette"
			enter(area, laundrette, Laundrette.TITLE, Laundrette.SUBTITLE, Laundrette.outside(), "Back out onto the gallery")
		BaselineBoozer.AREA:
			var boozer := BaselineBoozer.new()
			boozer.name = "BaselineBoozer"
			boozer.from_toilets = current == BoozerToilets.AREA
			enter(area, boozer, BaselineBoozer.TITLE, BaselineBoozer.SUBTITLE, BoozerFront.outside(), "Back out into the hive")
		DagboreDepot.AREA:
			enter(area, DagboreDepot.new(), DagboreDepot.TITLE, DagboreDepot.SUBTITLE, TransitGate.set_down(), "Back through the transit gate")
		MineWorkings.AREA:
			enter(area, MineWorkings.today(), MineWorkings.TITLE, MineWorkings.SUBTITLE, TransitGate.set_down(), "Back through the transit gate")
		FoundryFloor.AREA:
			enter(area, FoundryFloor.new(), FoundryFloor.TITLE, FoundryFloor.SUBTITLE, TransitGate.set_down(), "Back through the transit gate")
		BoozerToilets.AREA:
			var toilets := BoozerToilets.new()
			toilets.name = "BoozerToilets"
			toilets.from_sewers = current == Sewers.AREA
			enter(area, toilets, BoozerToilets.TITLE, BoozerToilets.SUBTITLE, BoozerFront.outside(), "Back out into the hive")
		Sewers.AREA:
			enter(area, Sewers.new(), Sewers.TITLE, Sewers.SUBTITLE, BoozerFront.outside(), "Back out into the hive")
		"megablock":
			leave()


## Moving between areas right now.
func is_busy() -> bool:
	return _busy or _aboard


## Shut in the lift: nothing covers the screen while the areas change.
func is_aboard() -> bool:
	return _aboard


## True if `node` is part of the interior the player is in.
func is_inside(node: Node) -> bool:
	return _interior != null and _interior.is_ancestor_of(node)


## The interior the player is in, or null out in the block.
func interior() -> Node3D:
	return _interior


## Where leaving the current interior puts the player (world space).
func way_out() -> Transform3D:
	return _outside


## Into the area a save was made in, by its name in `current` (SaveRestorer).
func go_back_to(area: String) -> void:
	for node in megablock.find_children("*", "", true, false):
		var door := node as ApartmentDoor
		if door and Apartments.area_name(door.unit_id) == area:
			door.enter()
			return
	travel(area)


## Takes the player into `interior` (not yet in the tree; it must have an
## arrival() -> Transform3D for where they appear), named `area`, behind a
## loading card reading `title` and `subtitle`. Leaving puts them at
## `outside` (world space, looking along its -Z) with `leaving` on the card.
## An interior with a loading_line() -> String has its own line on the card.
## A `ride` shows in place of the card, and is freed after.
func enter(area: String, interior: Node3D, title: String, subtitle: String, outside: Transform3D, leaving: String, ride: RideScreen = null) -> void:
	if _busy or area == current or player == null:
		interior.free()
		if ride:
			ride.free()
		return
	_busy = true
	var card := _card_for(ride)
	if _aboard:
		ride = null
	else:
		player.set("input_locked", true)
	_outside = outside
	_leaving = leaving
	current_title = title
	await card.show_card(title, subtitle, interior.call("loading_line") if interior.has_method("loading_line") else "")
	moving.emit()
	var started := Time.get_ticks_msec()
	var least := ride.seconds if ride else 0.0 if _aboard else MIN_LOAD_TIME
	card.progress(0.35 if ride == null else 0.06, 0.3)
	# Most interiors are built off at INTERIOR_ORIGIN with the block hidden;
	# one with in_place() (FloorTwo) goes where it stands, the block drawn
	# round it.
	_in_place = interior.has_method("in_place") and interior.call("in_place")
	_set_megablock_active(_in_place)
	if _interior:  # Straight from one interior into another.
		_interior.queue_free()
		_interior = null
	await get_tree().process_frame
	_interior = interior
	_interior.position = Vector3.ZERO if _in_place else INTERIOR_ORIGIN
	get_parent().add_child(_interior)
	_set_indoor_atmosphere(not _in_place)
	await card.progress(0.8 if ride == null else 0.12, 0.35)
	var arrival: Transform3D = _interior.call("arrival")
	_floor_at = _interior.call("floor_y") if _in_place else arrival.origin.y
	_place_player(arrival)
	# A couple of frames for the new area's shaders and lights.
	for i in 3:
		await get_tree().process_frame
	var waited := (Time.get_ticks_msec() - started) / 1000.0
	await card.progress(1.0, maxf(least - waited, 0.2))
	await _arrive(area, card)


## The card to show: the ride, if there is one, or the usual one.
func _card_for(ride: RideScreen) -> LoadingScreen:
	if ride and _aboard:
		ride.free()
		return _unseen
	if ride == null:
		return _unseen if _aboard else _screen
	ride.name = "RideScreen"
	add_child(ride)
	return ride


## Back out to the megablock, where the player went in.
func leave(ride: RideScreen = null) -> void:
	if _busy or current == "megablock" or player == null:
		if ride:
			ride.free()
		return
	_busy = true
	if not _aboard:
		player.set("input_locked", true)
	var card := _card_for(ride)
	await card.show_card(BLOCK_TITLE, "%s  //  %s" % [BLOCK_ZONE, _leaving])
	moving.emit()
	card.progress(0.6 if ride == null else 0.06, 0.4)
	_set_megablock_active(true)
	_place_player(_outside)
	await get_tree().physics_frame
	_leave_interior()
	await card.progress(1.0, ride.seconds if ride else 0.7)
	await _arrive("megablock", card)


func _arrive(area: String, card: LoadingScreen) -> void:
	current = area
	area_changed.emit(area)
	if not _aboard:
		player.set("input_locked", false)
	await card.hide_card()
	if card != _screen and card != _unseen:
		card.queue_free()
	_busy = false


func _physics_process(_delta: float) -> void:
	# Died inside (respawning puts the player back at the gate), or dropped
	# off Floor 2: bring the megablock back without a loading card.
	if current != "megablock" and not _busy and not _aboard and _interior and _is_outside():
		_leave_interior()
		current = "megablock"
		area_changed.emit(current)
	if current == "megablock" and not _busy and player and player.global_position.y < VOID:
		player.call("back_to_gate")
		area_changed.emit(current)


## The player's got out of the interior without using its door.
func _is_outside() -> bool:
	if _in_place:
		return player.global_position.y < _floor_at - DROP
	return player.global_position.distance_to(_interior.global_position) > 200.0


func _leave_interior() -> void:
	if _interior:
		_interior.queue_free()
		_interior = null
	_in_place = false
	_set_indoor_atmosphere(false)
	_set_megablock_active(true)
	# Anyone left open from the interior (a terminal) shouldn't outlive it.
	var shift := get_tree().get_first_node_in_group("terminal_shift")
	if shift and shift.has_method("is_open") and shift.is_open() and shift.has_method("abandon"):
		shift.abandon()


func _set_megablock_active(active: bool) -> void:
	if megablock == null:
		return
	# Only hidden, not paused: pausing would take its floor out of the
	# physics world from under everyone else standing on it.
	megablock.visible = active


## Indoors: no sun or sky light coming through the walls, thinner fog
## (Atmosphere.set_indoors).
func _set_indoor_atmosphere(indoor: bool) -> void:
	var atmosphere := get_tree().get_first_node_in_group("atmosphere") as Atmosphere
	if atmosphere:
		atmosphere.set_indoors(indoor)


## On the landing outside the Wesland door, facing the stairs.
func _outside_wesland() -> Transform3D:
	var local := Vector3(EastStair.WESLAND_DOOR_X, EastStair.LANDING_Y + 0.1, EastStair.DOOR_Z - 2.2)
	var frame := Megablock.side_frame(EastStair.SIDE)
	var facing := frame.basis * Vector3(0.0, 0.0, -1.0)
	return Transform3D(Basis.looking_at(facing), frame * local)


## On the Floor 2 landing of the Kings' stair, outside the gym doors.
func _outside_gym() -> Transform3D:
	var stair := megablock.get_node_or_null("KingsStair") as KingsStair if megablock else null
	return stair.gym_exit() if stair else Transform3D.IDENTITY


## On the Floor 2 landing of the Kings' stair, inside the Floor 2 doors.
func _outside_floor_two() -> Transform3D:
	var stair := megablock.get_node_or_null("KingsStair") as KingsStair if megablock else null
	return stair.f2_exit() if stair else Transform3D.IDENTITY


## Puts the player at `xform`'s origin with the camera looking along its -Z.
func _place_player(xform: Transform3D) -> void:
	if _aboard:
		return
	player.global_position = xform.origin
	player.velocity = Vector3.ZERO
	var forward := -xform.basis.z
	var pivot := player.get("_pivot") as Node3D
	if pivot:
		pivot.rotation.y = atan2(-forward.x, -forward.z)
	var model := player.get("_model") as Node3D
	if model:
		model.global_rotation.y = atan2(-forward.x, -forward.z)
	# Sets where the prompt points, now that the surroundings changed.
	if player.has_method("refresh_prompt"):
		player.call("refresh_prompt")
