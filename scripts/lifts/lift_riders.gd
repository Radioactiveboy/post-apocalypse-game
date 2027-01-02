class_name LiftRiders
extends Node3D
## The other people in the lift. Whoever's waiting when it gets somewhere gets
## in after those getting out; whoever's in it stands looking at the doors,
## says the sort of thing people say in lifts, and gets out at their floor.
##
## Nobody's ever seen to appear: they're put in the car before its doors open
## on you, or out on the landing before they open for you.
##
## A child of the car, so it takes them with it.

## Where they stand, in the car's space, clear of the panel.
const PLACES: Array[Vector3] = [Vector3(-0.92, 0.0, -0.1), Vector3(-0.62, 0.0, 0.72), Vector3(0.72, 0.0, 0.86)]
## Where they wait, on a landing and in its space, and where they go off to.
const WAITING: Array[Vector3] = [Vector3(0.75, 0.0, -1.5), Vector3(-0.55, 0.0, -1.9)]
const OFF_TO: Array[Vector3] = [Vector3(-3.4, 0.0, -2.0), Vector3(-5.2, 0.0, -1.5)]
const DOORWAY := -1.9  # The landing's, from the middle of the car.
const SOMEBODY := 0.75
const TWO := 0.4

const LINES := {
	"any": ["Is this going up? ...It's going.", "I'd forgotten it had a window.", "Don't look down. I looked down.", "All those stairs. I thought I'd DIE on those stairs.", "Who mended it, then? Somebody must've.", "Hold the... oh. Thank you.", "I keep thinking it'll stop.", "You can hear the whole block, going by."],
	"heating": ["It's perishing out there.", "They found Mrs Aldous this morning. In her coat.", "Lift's working. Heating's not. Funny, that.", "My breath's freezing on the glass."],
	"kings_lab": ["Lights are out behind the gym. The Kings are going spare.", "Have you seen the Kings today? They're... smaller.", "No Kronos on two. It's gone very quiet."],
	"floor_six": ["I rang my sister on six. It just rings.", "Six is dark. You can see it from the gallery. Nobody's saying why.", "Somebody said you can hear six shouting, going past. I couldn't."],
}
const KING := ["Going up. Like me.", "Is there a weight limit? I hope not. I hope SO.", "I could've carried it up."]
const BOY := ["Hear that? Third pulley. I'd have greased that.", "She runs lovely. We always said she would.", "Don't thank me. Nobody ever does."]

var lift: PassengerLift

var _people: Array[LiftRider] = []
var _bound := {}
var _boarding := 0
var _count := 0
var _talk := 4.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func is_boarding() -> bool:
	return _boarding > 0


func in_doorway() -> bool:
	for who in _everyone():
		if lift.car.blocks_doors(who.global_position):
			return true
	return false


func _everyone() -> Array[LiftRider]:
	_people.assign(_people.filter(func(who: Variant) -> bool: return is_instance_valid(who) and not (who as Node).is_queued_for_deletion()))
	return _people


func _aboard() -> Array[LiftRider]:
	var result: Array[LiftRider] = []
	for who in _everyone():
		if who.get_parent() == self:
			result.append(who)
	return result


func _process(delta: float) -> void:
	_talk -= delta
	if _talk > 0.0:
		return
	_talk = _rng.randf_range(6.0, 12.0)
	var here := _aboard()
	if not here.is_empty() and lift.holds_player():
		(here.pick_random() as LiftRider).remark()


# --- Coming and going -----------------------------------------------------------------

## The car's at a floor with its doors still shut.
func meet(floor_id: String, player_aboard: bool) -> void:
	# Whoever's been left on some other landing has gone about their day.
	for who in _everyone():
		if who.get_parent() != self and not who.is_going():
			who.queue_free()
	if not _busy_here(floor_id) or _rng.randf() > SOMEBODY:
		return
	var some := 2 if _rng.randf() < TWO else 1
	if not player_aboard:
		for who in _aboard():
			who.queue_free()
		for k in some:
			var rider := _somebody(floor_id)
			rider.position = PLACES[k]
			add_child(rider)
			_settle(rider, Vector3.FORWARD)
			_bound[rider.get_instance_id()] = floor_id
		return
	var landing := LiftLanding.find(get_tree(), floor_id)
	if landing == null:
		return
	for k in mini(some, PLACES.size() - _staying(floor_id)):
		var rider := _somebody(floor_id)
		rider.position = WAITING[k]
		landing.add_child(rider)
		_settle(rider, Vector3.BACK)


func _settle(rider: LiftRider, toward: Vector3) -> void:
	var way := (rider.get_parent() as Node3D).global_basis * toward
	rider.model.snap_facing(way)
	rider.face(rider.global_position + way * 3.0)


func _staying(floor_id: String) -> int:
	return _aboard().filter(func(who: LiftRider) -> bool: return _bound.get(who.get_instance_id(), "") != floor_id).size()


## Its doors are open: out first, then in.
func change(floor_id: String) -> void:
	var landing := LiftLanding.find(get_tree(), floor_id)
	if landing == null:
		return
	_boarding += 1
	var out := 0
	for who in _aboard():
		if _bound.get(who.get_instance_id(), "") != floor_id:
			continue
		who.reparent(landing)
		var points: Array[Vector3] = [Vector3(clampf(who.position.x, -0.5, 0.5), 0.0, 1.0), Vector3(0.15 * (1 - 2 * out), 0.0, -0.9), OFF_TO[out % 2]]
		who.go(points, Vector3.FORWARD)
		out += 1
		await _wait(0.8)
	var waiting := _everyone().filter(func(who: LiftRider) -> bool: return who.get_parent() == landing and not who.is_going() and who.position.x > -2.0)
	if not waiting.is_empty():
		await _wait(1.0 + 1.3 * out)
	for who: LiftRider in waiting:
		var place := _free_place()
		if place == Vector3.INF or not is_instance_valid(who) or lift.state != PassengerLift.State.OPEN:
			break
		_bound[who.get_instance_id()] = _somewhere(floor_id)
		who.reparent(self)
		var points: Array[Vector3] = [Vector3(0.1, 0.0, DOORWAY - 0.7), Vector3(-0.1, 0.0, -0.95), place]
		who.go(points, Vector3.FORWARD)
		await who.there
	_boarding -= 1


func _free_place() -> Vector3:
	var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	for place in PLACES:
		var clear := player == null or (global_transform * place).distance_to(player.global_position) > 0.75
		for who in _aboard():
			clear = clear and who.position.distance_to(place) > 0.6
		if clear:
			return place
	return Vector3.INF


func _somewhere(but: String) -> String:
	var open := LiftStops.LIST.filter(func(stop: Dictionary) -> bool: return stop["id"] != but and LiftStops.is_open(stop) and _busy_here(stop["id"]))
	return open.pick_random()["id"] if not open.is_empty() else "g"


## Whether anybody uses the lift at a floor: not through a riot, or a war.
func _busy_here(floor_id: String) -> bool:
	match floor_id:
		"g":
			return DialogueState.has_flag(LiftStops.QUEUE)
		"3":
			return DialogueState.has_flag(WarCrew.WAR_OVER)
	return true


# --- Who ---------------------------------------------------------------------------------

func _somebody(floor_id: String) -> LiftRider:
	var rider := LiftRider.new()
	_count += 1
	rider.name = "Rider%d" % _count
	rider.npc_id = "lift_rider"
	rider.display_name = "Resident"
	rider.role = "Resident"
	rider.look = NpcCast.random_look(_rng)
	rider.voice = {"pitch": _rng.randf_range(95.0, 170.0), "vowels": "aeo", "rasp": _rng.randf_range(0.1, 0.4), "rate": 1.15}
	rider.lines = LINES["any"] + LINES.get(LiftPower.choice(), [])
	if floor_id == "2" and _rng.randf() < 0.6:
		rider.role = "Kronos King"
		rider.faction = WarFighter.KINGS
		rider.look = KingsLook.gym(_count, {"height": 1.06, "build": 1.16, "face": NpcCast.face_for({"seed": 9100 + _count, "race": "caucasian", "age": 0.3})})
		rider.lines = KING
	elif floor_id in ["3", "4"] and _rng.randf() < 0.7:
		rider.role = "Mechanicator"
		rider.faction = WarFighter.BOYZ
		rider.look = BoyzLook.boy(_count)
		rider.lines = BOY
	rider.display_name = rider.role
	_people.append(rider)
	return rider


func _wait(seconds: float) -> void:
	var pause := create_tween()
	pause.tween_interval(seconds)
	await pause.finished
