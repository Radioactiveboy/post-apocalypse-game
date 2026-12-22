class_name BoozerBrawler
extends Occupant
## Goda, who comes into the Baseline Boozer already drunk and picks
## someone to square up to (BoozerEvents, "trouble"). Talk him round, stand
## him a drink, or fight him: he hits like a docker and tires like a drunk.
## At YIELD_AT of his health he's had enough, gives up and staggers out, so
## nobody gets killed over a spilt drink unless you really insist.

## The fight's gone out of him: he's leaving.
signal yielded

const UNIT := "boozer_trouble"
const YIELD_AT := 0.3
const STAGGER_WALK := 1.15
const SPEC := {
	"name": "Goda", "role": "Belligerent drunk",
	"look": {
		"outfit": ["toigo_basic_tucked_t-shirt", "cortu_cargo_pants", "toigo_ankle_boots_male", "wdg_scruffy_beard"],
		"top": Color(0.5, 0.36, 0.3), "legs": Color(0.32, 0.3, 0.28), "hair": Color(0.4, 0.3, 0.24),
		"height": 1.05, "build": 1.2,
	},
	"face": {"seed": 8126, "race": "asian", "age": 0.5},
	"voice": {"pitch": 88.0, "vowels": "aou", "rasp": 0.5, "rate": 0.8, "wobble": 0.7},
	"temper": "fight",
	"level": 2, "health": 1.0, "damage": 0.85, "speed": 2.9, "cooldown": Vector2(0.9, 1.9), "combo": 0.35,
	"examine": "Big, red and swaying slightly, like a crane in a crosswind. Loader's shoulders, a split lip that's a day old and knuckles that match it. He's having trouble deciding which of you to look at.",
	"body": "Goda, flat on the floor of the Baseline Boozer. He came in looking for this and he found it.",
	"loot": {"imperial_kin": 9, "draft_bottle": 1},
	"wear": {"hands": "knuckle_wraps"},
	"bribe": 0,
	"lines": {
		"break_in": ["You. Yes, you."], "back": ["You again."], "cower": [], "near": [], "bribe": [],
		"fight": ["Come on! COME ON!", "I load freight! You're not even freight!", "Both of you! I'll take both of you!", "Hold still!"],
		"hurt": ["Oof!", "That's my good lip!", "Hngh!"],
		"win": ["And that's... that's what you get.", "Anyone else? No?"],
		"yield": ["All right! All right. You win. You always win.", "Enough! I'm going. I'm going."],
	},
}

var _way_to := Vector3.INF
var _beaten := false


func _init() -> void:
	setup("drunk", UNIT)


func spec_for(_occupant_kind: String) -> Dictionary:
	return SPEC


## Walks (not very straight) to a point, then turns up `arrived`.
func stagger_to(target: Vector3) -> void:
	_way_to = target
	agent.target_position = target


func is_beaten() -> bool:
	return _beaten


func _calm() -> Vector3:
	if _way_to == Vector3.INF or in_conversation:
		return Vector3.ZERO
	if _flat_distance(_way_to) < 0.5:
		_way_to = Vector3.INF
		arrived.emit()
		return Vector3.ZERO
	var step := agent.get_next_path_position() - global_position
	step.y = 0.0
	if step.length_squared() < 0.001:
		step = _way_to - global_position
		step.y = 0.0
	var weave := sin(Time.get_ticks_msec() * 0.0021) * 0.35
	var way := step.normalized().rotated(Vector3.UP, weave)
	model.face_direction(way, get_physics_process_delta_time() * 0.6)
	return way * STAGGER_WALK


func start_fight(foe: Node3D) -> void:
	if _beaten:
		return
	_way_to = Vector3.INF
	super.start_fight(foe)


func take_hit(damage: float, attacker: Node3D, direction: Vector3) -> void:
	if _beaten or mood == Mood.DOWN:
		return
	if stats.health - damage > max_health * YIELD_AT:
		super.take_hit(damage, attacker, direction)
		return
	stats.health = max_health * YIELD_AT
	CombatText.popup(self, "%d" % roundi(damage), Color(1.0, 0.85, 0.4))
	health_changed.emit(stats.health, max_health)
	_beaten = true
	dialogue_id = ""
	_fists.cancel()
	_combo_in = -1.0
	_set_engaged(false)
	remove_from_group(GameMusic.ENEMY_GROUP)
	if is_instance_valid(_zone):
		_zone.queue_free()
	mood = Mood.CALM
	model.play_action("hit")
	_say("yield", 3.0)
	yielded.emit()
