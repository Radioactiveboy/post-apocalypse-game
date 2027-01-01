extends AtriumEvent
## The block's heating went to run the lift (LiftPower), and this is what that
## looks like from the ground floor. Somebody old comes in off a stair with a
## coat over a coat, and sits down by the fountain, where it used to be warm.
## Something hot, something to wrap up in or the price of a pod, and they'll
## get up again. Nobody else is going to. Left to it, they don't.
##
## It goes on happening, every so often, until the heating's been mended
## (LiftPower.MENDED), for which there's no quest yet. A body stays till the
## Recycler Crew comes for it, and is saved (AtriumEvents).

const WHO: Array[Dictionary] = [
	{
		"id": "cold_ada", "name": "Ada Fenwick", "role": "Floor 9 resident", "dialogue": "event_cold", "idle": "Idle_Weary", "body": "cold_ada",
		"face": {"seed": 9811, "race": "caucasian", "age": 1.0},
		"look": {"outfit": ["toigo_fisherman_sweater", "cortu_cargo_pants", "shoes02"], "top": Color(0.52, 0.5, 0.6), "legs": Color(0.3, 0.3, 0.34), "hair": Color(1.5, 1.5, 1.55), "height": 0.88, "build": 0.84, "gear": [["scarf", Color(0.44, 0.2, 0.2)], ["hair_bun", Color(0.7, 0.7, 0.7)]]},
		"voice": {"pitch": 176.0, "vowels": "eao", "rasp": 0.5, "rate": 0.75, "wobble": 0.7},
	},
	{
		"id": "cold_bram", "name": "Bram Oduya", "role": "Floor 12 resident", "dialogue": "event_cold", "idle": "Idle_Weary", "body": "cold_bram",
		"face": {"seed": 9822, "race": "african", "age": 0.95},
		"look": {"outfit": ["toigo_basic_tucked_t-shirt", "toigo_wool_pants", "shoes03"], "top": Color(0.5, 0.5, 0.42), "hair": Color(1.4, 1.4, 1.4), "height": 0.95, "build": 0.88, "gear": [["scarf", Color(0.3, 0.34, 0.42)], ["beanie", Color(0.32, 0.26, 0.2)]]},
		"voice": {"pitch": 108.0, "vowels": "oua", "rasp": 0.5, "rate": 0.72, "wobble": 0.6},
	},
]
const LINES := {
	"come": ["It's warmer down here. It was. It always was.", "Just for a minute. Just to sit.", "My radiator's gone. It was ticking, and it stopped."],
	"fade": ["I can't feel my hands. Isn't that funny.", "It's all right. It's stopped hurting, now.", "Is somebody... is there somebody there?", "I did ring. I rang about the heating."],
	"last": ["Oh. That's better. That's warm.", "I'll get up in a minute."],
	"around": ["Is she asleep?", "Somebody should fetch a blanket.", "Don't look. Come on. Don't look."],
	"thanks": ["I'll remember you. I don't remember much.", "You're somebody's, aren't you. Somebody brought you up nicely."],
}

## How long they last (tools/story/check_lift_quest.gd).
var lasts := 58.0

var _spot := Vector3.INF
var _who: Npc


func can_start() -> bool:
	if not LiftPower.is_cold():
		return false
	if is_instance_valid(director.fallen) and not director.fallen.is_queued_for_deletion():
		return false
	_spot = stage(2.0, 5.0, 16.0)
	return _spot != Vector3.INF


func run() -> void:
	var spec: Dictionary = WHO[_rng.randi() % WHO.size()]
	_who = spawn(spec, entrance(_spot))
	if not await walk(_who, _spot):
		return
	_who.face(Vector3(0.0, _who.global_position.y, 0.0))
	await line(_who, LINES["come"].pick_random(), 1.5)
	_who.play_action("sit_ground")
	var left := lasts
	var next := 11.0
	while left > 0.0:
		await wait(0.25)
		if not alive(_who):
			return
		if _who.in_conversation:
			continue
		if answer.begins_with("warm_"):
			await _saved()
			return
		if not _who.is_acting("sit_ground"):
			_who.play_action("sit_ground")
		left -= 0.25
		next -= 0.25
		if next <= 0.0:
			next = _rng.randf_range(12.0, 17.0)
			_who.say(LINES["fade"].pick_random(), 4.0)
	await _gone(spec["body"])


func on_action(action: String) -> String:
	answer = action
	if action == "cold_leave":
		deed("Left somebody sitting in the cold", -4)
	elif action.begins_with("warm_"):
		deed("Got somebody warm who'd have frozen", 8, {"heights_dwellers": 2})
	return ""


func _saved() -> void:
	_who.stop_action()
	_who.play_action("stand_up")
	await wait(1.6)
	await line(_who, LINES["thanks"].pick_random(), 2.0)
	leave(_who)
	await wait(1.0)


func _gone(body: String) -> void:
	hush(_who)
	await line(_who, LINES["last"].pick_random(), 3.5)
	if not alive(_who):
		return
	_who.stop_action()
	_who.play_action("death")
	await wait(2.6)
	var left := FallenThing.new()
	left.name = "Fallen"
	left.restore({
		"kind": body, "position": director.to_local(_who.global_position * Vector3(1.0, 0.0, 1.0)), "facing": _who.model.global_rotation.y,
		"contents": FallenThing.PEOPLE[body]["loot"], "worn": Equipment.new().save_state(), "searched": false,
	})
	_who.queue_free()
	director.add_child(left, true)
	director.fallen = left
	gather(_spot, 2.2, 4)
	await wait(4.0)
	heckle(LINES["around"], 4.0)
	await wait(6.0)
	if not crowd().is_empty():
		town.call_recyclers(left)
	await wait(5.0)
