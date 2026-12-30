class_name PodRaid
extends Node
## Every night, some time after curfew, three or four thugs (PodRaider) try the
## sleep pods, and whoever's on the door (PodGuard; Dozer, at that hour) has to see them off. It waits for you to be
## about on the ground floor; sleep through the hours it could happen in and it
## passes you by. Lend a hand and Dozer sees you right.
##
## The raiders are built with the level and kept switched off till they're
## wanted, like the NightProwlers. Any left standing go in the morning.
##
## Add it to the world, then bind() it with the player.

enum Phase { WAITING, ON, OWED, OVER }

const HOURS := Vector2(22.7, 26.5)
## Later than this it doesn't happen (05:00).
const LAST_CALL := 29.0
const CREW := Vector2i(3, 4)
## Where they come from, in world space: the lift lobby and the east side.
const WAYS_IN: Array[Vector3] = [Vector3(8.0, 0.0, -28.5), Vector3(28.5, 0.0, -9.0)]
## You're near enough for it to matter, and to hear it.
const AUDIENCE := 48.0
const GROUND_BELOW := 3.0
const REWARD := 12
const THANKS_RANGE := 7.0
const THANKS_LINES: Array[String] = ["You didn't have to do that. Here. Out of Crake's tin.", "Matron likes you. Crake's paying. Don't tell him."]
const ALONE_LINES: Array[String] = ["And they never even woke up.", "Fifteen in. Fifteen still in."]

var phase := Phase.WAITING

var _player: Node3D
var _pods: SleepPods
var _clock: HiveClock
var _raiders: Array[PodRaider] = []
var _hour := 0.0
var _check := 0.0


func _ready() -> void:
	add_to_group(SaveGame.GROUP)
	_hour = randf_range(HOURS.x, HOURS.y)


func bind(player: Node3D) -> void:
	_player = player
	_set_up.call_deferred()


## Once the pods have their guard, whose navigation mesh they borrow.
func _set_up() -> void:
	_pods = SleepPods.find(get_tree())
	_clock = HiveClock.find(get_tree())
	if _pods == null or _clock == null:
		return
	_clock.curfew_changed.connect(_on_curfew_changed)
	while _raiders.size() < CREW.y:
		_raiders.append(null)
	_muster()


func _process(delta: float) -> void:
	_check -= delta
	if _check > 0.0 or _raiders.is_empty():
		return
	_check = 0.5
	match phase:
		Phase.WAITING:
			var hour := _clock.hour + (24.0 if _clock.hour < 12.0 else 0.0)
			if _clock.curfew and hour >= _hour and hour < LAST_CALL and _has_audience():
				start()
		Phase.ON:
			if _raiders.all(func(raider: PodRaider) -> bool: return not raider.visible or raider.state == Thug.State.DOWN):
				_won()
		Phase.OWED:
			_pay_up()
	if not _clock.curfew:
		_clear_off()


## You're on the ground floor, near enough, and not in the middle of something.
func _has_audience() -> bool:
	if _player.get("input_locked") or (_player.get("stats") as SurvivalStats).dead or _player.global_position.y > GROUND_BELOW:
		return false
	return _pods.is_visible_in_tree() and _player.global_position.distance_to(_pods.global_position) < AUDIENCE


## Here they come, from whichever way is further from you.
func start() -> void:
	phase = Phase.ON
	var from := WAYS_IN[0]
	for way in WAYS_IN:
		if _player.global_position.distance_to(way) > _player.global_position.distance_to(from):
			from = way
	var count := randi_range(CREW.x, CREW.y)
	for i in count:
		var raider := _raiders[i]
		raider.process_mode = Node.PROCESS_MODE_INHERIT
		raider.show()
		raider.guard = _pods.guard
		raider.reset_to_home()
		raider.global_position = from + Vector3(1.3 * (i % 2), 0.0, 1.1 * i)
		raider.add_to_group(GameMusic.ENEMY_GROUP)
	_player.emit_signal("message", "Shouting, over by the sleep pods")


func _won() -> void:
	phase = Phase.OVER
	var guard := _guard()
	if guard == null:
		return
	if _raiders.any(func(raider: PodRaider) -> bool: return raider.struck_by_player):
		phase = Phase.OWED
	else:
		CombatText.say(guard, ALONE_LINES.pick_random())


## Dozer squares up with you once he's got his breath and you're beside him.
func _pay_up() -> void:
	var guard := _guard()
	if guard == null:
		phase = Phase.OVER
		return
	if guard.is_brawling() or guard.in_conversation or _player.get("input_locked") or guard.global_position.distance_to(_player.global_position) > THANKS_RANGE:
		return
	phase = Phase.OVER
	guard.face_toward(_player)
	CombatText.say(guard, THANKS_LINES.pick_random())
	(_player.get("inventory") as Inventory).add("imperial_kin", REWARD)
	_player.emit_signal("message", "%s hands you %d Kin" % [guard.display_name, REWARD])
	DialogueState.set_flag("pod_raid_helped")
	_player.get("karma").record("Stood with %s against the pod raiders" % guard.display_name, 4)
	var relations: Relations = _player.get("relations")
	relations.change("kronos_kings", 3)
	relations.change("heights_dwellers", 3)


## Whoever's on the door, if he's still with us.
func _guard() -> PodGuard:
	return _pods.guard if is_instance_valid(_pods.guard) and _pods.guard.state != Thug.State.DOWN else null


func _on_curfew_changed(curfew: bool) -> void:
	if not curfew:
		return
	if phase != Phase.OWED:
		phase = Phase.WAITING
	_hour = randf_range(HOURS.x, HOURS.y)
	_muster()


## Fresh ones for any who were lost last time, switched off till they're wanted.
func _muster() -> void:
	for i in _raiders.size():
		if _raiders[i] and _raiders[i].state != Thug.State.DOWN:
			_raiders[i].struck_by_player = false
			continue
		var raider := PodRaider.new()
		raider.name = "PodRaider%d" % (i + 1)
		var front := _pods.global_basis
		raider.home = _pods.to_global(Vector3(-2.1 + i * 1.4, 0.0, -2.2))
		raider.lurk_facing = front.z.normalized()
		for x: float in [-3.0, 3.0]:
			raider.patrol.append(_pods.to_global(Vector3(x, 0.0, -2.0 - i * 0.6)))
		raider.position = raider.home
		raider.dress_unlike(_raiders)
		raider.guard = _pods.guard
		raider.mate = _pods.guard
		get_parent().add_child(raider, true)
		raider.bind(_player, _player.get("stats"))
		_switch_off(raider)
		_raiders[i] = raider
	for raider in _raiders:
		raider.pack = []
		raider.pack.assign(_raiders)


## Morning: any still about go once they're not in the middle of something and
## you're not near.
func _clear_off() -> void:
	for raider in _raiders:
		if raider.visible and raider.state != Thug.State.DOWN and not raider.is_brawling() and raider.global_position.distance_to(_player.global_position) > 14.0:
			_switch_off(raider)
	if phase == Phase.ON and _raiders.all(func(raider: PodRaider) -> bool: return not raider.visible):
		phase = Phase.OVER


func _switch_off(raider: PodRaider) -> void:
	raider.remove_from_group(GameMusic.ENEMY_GROUP)
	raider.hide()
	raider.process_mode = Node.PROCESS_MODE_DISABLED


# --- Saves (SaveGame) ------------------------------------------------------------

func save_key() -> String:
	return "pod_raid"


## Whether tonight's has been, and whether Dozer owes you for it. One that's
## half way through isn't saved: they've gone when you come back.
func save_state() -> Dictionary:
	if phase == Phase.WAITING:
		return {}
	return {"owed": phase == Phase.OWED}


func load_state(state: Dictionary) -> void:
	phase = Phase.OWED if state.get("owed", false) else Phase.OVER
