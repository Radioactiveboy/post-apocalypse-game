extends AtriumEvent
## Dash comes through at a run with something for Floor 31, and loses it at
## your feet. Give it back while the poor sod's still turning out his bag, or
## see what's in it (AtriumEvents.open_package()).

const PARCEL := "courier_parcel"
const PASS := 2.6
const RUN_ON := 15.0
const SEARCH := 60.0
const FEE := 8

var _dash: Npc
var _pickup: Pickup
var _opened := false


func can_start() -> bool:
	return player.inventory.count(PARCEL) == 0


func run() -> void:
	director.package_opened.connect(func(id: String) -> void: _opened = _opened or id == PARCEL)
	_dash = spawn(EventLines.COURIER, entrance(player.global_position))
	hush(_dash)
	if not await _run_past():
		leave(_dash, true)
		return
	_drop()
	await _run_on()
	await _search()
	if alive(_dash):
		leave(_dash, true)


func _run_past() -> bool:
	var left := 40.0
	_dash.say(EventLines.LINES["courier_run"].pick_random())
	while left > 0.0 and alive(_dash) and not player_down():
		if to_player(_dash.global_position) < PASS and not busy():
			_dash.say("Mind your BACK!", 2.0)
			return true
		_dash.walk_to(player.global_position, true)
		await wait(0.25)
		left -= 0.25
	return false


func _drop() -> void:
	_pickup = Pickup.new()
	_pickup.item_id = PARCEL
	director.get_parent().get_parent().add_child(_pickup)
	_pickup.global_position = Vector3(_dash.global_position.x, 0.0, _dash.global_position.z)
	sound("res://assets/audio/sfx/land.ogg", _pickup.global_position, 0.0)
	tell("The courier's dropped something")


## On past you before it's missed.
func _run_on() -> void:
	var on := (player.global_position - _dash.global_position).normalized().rotated(Vector3.UP, 0.7)
	var target := Vector3.INF
	for turn: float in [0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4, PI]:
		target = on_mesh(player.global_position + on.rotated(Vector3.UP, turn) * RUN_ON, 1.0)
		if target != Vector3.INF and flat(target, Vector3.ZERO) > FOUNTAIN_CLEAR:
			break
	if target != Vector3.INF:
		await walk(_dash, target, true, 12.0)


func _search() -> void:
	if not alive(_dash):
		return
	_dash.dialogue_id = EventLines.COURIER["dialogue"]
	var zone := NpcTalkZone.new()
	zone.name = "TalkZone"
	zone.npc = _dash
	_dash.add_child(zone)
	var left := SEARCH
	var next := 0.5
	while left > 0.0 and alive(_dash) and answer == "":
		await wait(0.25)
		if _dash.in_conversation:
			continue
		left -= 0.25
		next -= 0.25
		if _opened:
			if to_player(_dash.global_position) < 10.0:
				_dash.face(player.global_position)
				await line(_dash, EventLines.LINES["courier_seen"][0])
				player.relations.change("heights_dwellers", -2)
			return
		if next <= 0.0:
			next = _rng.randf_range(5.5, 8.0)
			_dash.say(EventLines.LINES["courier_lost"].pick_random())
			_dash.play_action(["interact", "crouch"].pick_random())
		elif next < 2.5:
			_dash.stop_action()
	while alive(_dash) and _dash.in_conversation:
		await wait(0.2)
	if answer == "return":
		pay_player(FEE)
		deed("Gave a courier's parcel back", 4, {"heights_dwellers": 3})
		return
	# Never picked up: Dash finds it alone. Otherwise it's yours to live with.
	if is_instance_valid(_pickup) and not _pickup.is_queued_for_deletion():
		if await walk(_dash, _pickup.global_position, true, 20.0) and is_instance_valid(_pickup):
			_dash.play_action("pick_up")
			_pickup.queue_free()
			await line(_dash, "THERE you are. Oh, thank the Throne. Nobody saw that.", 1.0)
	else:
		await line(_dash, EventLines.LINES["courier_gone"][0], 1.0)
