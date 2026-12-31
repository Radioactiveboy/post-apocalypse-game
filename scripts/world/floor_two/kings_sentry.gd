class_name KingsSentry
extends KingsEnforcer
## A Kronos King on guard on Floor 2 (KingsCrew): the enforcers off the toll
## gate, plus the lighter Reps, who fight with their fists (`armed` false).
## Everyone on the same post shares a `crew`, so a fight with one is a fight
## with all of them.
##
## They all find their way on one navigation map, KingsCrew's, instead of
## baking one each. Nobody from the Recycler Crew comes up here: once you've
## left the floor, whoever you've killed has been dragged off by the others.

const REP_LEVEL := 8
const REP_HEALTH_BUILD := 1.35
const REP_DAMAGE_BUILD := 1.15
## How far off he'll notice somebody, in front of him and behind.
const SIGHT := 13.0
const EARSHOT := 2.6

## Whether he's got a pole. Set before adding him.
var armed := true
## Where he wanders to and from when he's nothing better to do: [at, looks at,
## seconds (Vector2), how he stands there (a clip) or ""], in the world. Empty
## for a man who stays put.
var beat: Array = []
## (from, to) -> the points between (KingsCrew.way).
var way: Callable
## Things he says to nobody in particular.
var lines: Array[String] = []
## The map everyone up here shares (KingsCrew.nav_map()).
var ground: Callable


## The lighter sort: a King's Rep, on his way up.
func make_rep() -> void:
	armed = false
	level = REP_LEVEL
	health_build = REP_HEALTH_BUILD
	damage_build = REP_DAMAGE_BUILD
	display_name = "Kings Rep"
	role = "Kings Rep"
	body_description = "One of the Kings' Reps. Taped knuckles, a crown inked on his neck that hadn't finished healing."
	loot = {"imperial_kin": 9, "kronos": 1}
	voice_pitch = 0.78


var _on_beat := 0
var _stay := 0.0
var _strolling := false


func _init() -> void:
	super._init()
	nameplate_detail = "Kings of Two"
	body_description = "A Kronos King, on his back on his own floor with the pole across him. There's a crown on the wall over him. It doesn't look like it's helping."
	ambush_lines = ["Kings' floor!", "Skinny on two!", "Wrong floor, rat.", "Get him! GET HIM!"]
	taunt_lines = ["You lift, bro?", "Eight, nine, ten... eleventy.", "Pay the tax or pay the pain.", "I'll rack you like a plate.", "Should've stayed on one."]
	win_lines = ["Bin him down the shaft.", "Skinny.", "And stay down there."]
	give_up_lines = ["Yeah. Run.", "Kings' floor! KINGS'!"]


func _ready() -> void:
	super._ready()
	if not armed:
		_fists.reach = Fists.REACH
		_fists.hit_radius = Fists.HIT_RADIUS


## On to the next place on his beat once he's stood about long enough.
func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if beat.size() < 2 or is_spoken_for() or not _player_alive():
		return
	if is_on_the_way():
		return
	if _strolling:
		_strolling = false
		var stop: Array = beat[_on_beat]
		home = global_position
		lurk_facing = _flat((stop[1] as Vector3) - global_position).normalized()
		if stop[3] != "":
			_model.use_clip("idle", stop[3])
	_stay -= delta
	if _stay > 0.0 or _attend_left > 0.0:
		return
	_on_beat = (_on_beat + 1) % beat.size()
	var next: Array = beat[_on_beat]
	_stay = randf_range(next[2].x, next[2].y)
	_strolling = true
	_model.use_clip("idle", "Idle_Tough")
	var points: Array[Vector3] = []
	points.assign(way.call(global_position, next[0]))
	set_off(points, nameplate_detail)


## Gives him somewhere to go. He starts at the first of them.
func walk_beat(stops: Array, route: Callable) -> void:
	beat = stops
	way = route
	_stay = randf_range(stops[0][2].x, stops[0][2].y)


func _attach_pole(skeleton: Skeleton3D) -> void:
	if armed:
		super._attach_pole(skeleton)


func _build_navigation() -> void:
	if ground.is_valid():
		_nav_map = ground.call()


func _exit_tree() -> void:
	# The map isn't his to free.
	_nav_map = RID()
	super._exit_tree()


func _on_died() -> void:
	super._on_died()
	remove_from_group(BODY_GROUP)


## Dead, and dragged off by the time you're next up here (FloorTwo).
func save_state() -> Dictionary:
	return {"carted": true} if state == State.DOWN else {}


func is_up() -> bool:
	return state != State.DOWN


## Whether he can see the player from his post.
func sees_player() -> bool:
	if not is_up() or not _player_alive():
		return false
	var way := _flat(_player.global_position - global_position)
	var distance := way.length()
	# Creeping about, you have to be that much nearer.
	var noticed := Crouch.visibility(_player)
	if distance > SIGHT * noticed or absf(_player.global_position.y - global_position.y) > 2.5:
		return false
	var facing := -_model.global_basis.z
	if distance > EARSHOT * noticed and facing.dot(way / maxf(distance, 0.01)) < 0.1:
		return false
	return _can_see_player()


## Speaks up while nothing's going on. False if he's nothing to say.
func remark() -> bool:
	if lines.is_empty() or in_conversation or state != State.LURK:
		return false
	_say(lines)
	return true


## Says `text`, turned to the player: a warning.
func warn(text: String) -> void:
	face_toward(_player, 5.0)
	_say([text] as Array[String])


## Shouts it for the whole floor to hear.
func shout(text: String) -> void:
	_say([text] as Array[String])
