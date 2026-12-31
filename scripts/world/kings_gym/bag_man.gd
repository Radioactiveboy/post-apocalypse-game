class_name BagMan
extends Npc
## A King at a heavy bag in the gym: combinations, on their guard, and the bag
## swings with every one that lands.

const LULL := Vector2(1.0, 2.6)
const MOVES: Array[String] = ["punch_jab", "punch_cross", "punch_hook", "punch_body", "punch_body_cross", "punch_haymaker"]
## How far from the bag's middle they stand (m).
const STAND_OFF := 1.0

var bag: HeavyBag

var _next := 1.0
var _combo := 0
var _due := -1.0
var _push := 0.0


func _ready() -> void:
	super._ready()
	Spar.ready(model)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if bag == null or in_conversation:
		return
	if _due >= 0.0:
		_due -= delta
		if _due < 0.0:
			bag.knock((bag.global_position - global_position) * Vector3(1.0, 0.0, 1.0), _push)
	_next -= delta
	if _next > 0.0:
		return
	if _combo <= 0:
		_combo = randi_range(1, 5)
	_combo -= 1
	var move: String = MOVES.pick_random()
	var def: Dictionary = Fists.MOVES[move]
	_due = float(def["impact"]) / Fists.PLAYBACK
	_push = float(def["damage"]) / 10.0
	model.play_action(move, Fists.PLAYBACK)
	var strike := model.get_skeleton().get_node_or_null("StrikeReach") as StrikeReach
	if strike:
		var toward := (global_position - bag.global_position) * Vector3(1.0, 0.0, 1.0)
		var high: float = 1.12 if String(def["aim"]) == "ribs" else 1.42
		strike.point = bag.skin(toward.normalized(), global_position.y + high)
		strike.start(def["limb"], _due)
	_next = maxf(_due + 0.2, 0.45) if _combo > 0 else randf_range(LULL.x, LULL.y)
