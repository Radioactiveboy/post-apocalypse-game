class_name TunnelMarket
extends Node3D
## The night market (TunnelFolk's five with a "stall"): out on blankets at the
## bottom of the Drip once the curfew's rung, or in the Sump if that's what
## you've talked Dolly into. Until something's done about whoever's telling
## Dagbore, a patrol comes through each night you're there to see it: the
## children whistle, it's all gone in a few breaths, and then it comes back.

## Seconds you've to have been there, and how long the patrol takes to turn up.
const BEFORE := Vector2(28.0, 50.0)
const WARNING := 9.0
const ALL_CLEAR := 7.0
const REACH := 15.0
const PATROL_WAY: Array[Vector2] = [Vector2(4.5, 30.9), Vector2(18.4, 31.0), Vector2(25.6, 31.2), Vector2(31.3, 26.0), Vector2(31.3, 14.0)]
const DONE := ["tun_market_free", "tun_market_kings", "tun_market_false"]

enum Raid { NONE, SCATTER, PATROL, CLEAR }

var life: TunnelLife
var _goods: Array[Node3D] = []
var _lights: Array[OmniLight3D] = []
var _raid := Raid.NONE
var _timer := 0.0
var _next := 0.0
var _been := 0.0
var _raided_tonight := false
var _guards: Array[BoozerPatron] = []
var _leg := 0
var _line := 0
var _whistle: AudioStreamPlayer3D


func _ready() -> void:
	for k in 5:
		var goods := Node3D.new()
		goods.name = "Stall%d" % k
		goods.visible = false
		add_child(goods)
		TunnelProps.stall(goods, k)
		_goods.append(goods)
		if k in [0, 2, 4]:
			var light := OmniLight3D.new()
			light.name = "StallLamp"
			light.light_color = [Color(1.0, 0.55, 0.22), Color(0.5, 0.9, 1.0), Color(1.0, 0.7, 0.4)][k / 2]
			light.light_energy = 2.8
			light.omni_range = 6.0
			light.position = Vector3(0.0, 1.0, 0.2)
			goods.add_child(light)
			_lights.append(light)
	_whistle = AudioStreamPlayer3D.new()
	_whistle.name = "Whistle"
	_whistle.stream = TunnelProps.whistle()
	_whistle.unit_size = 14.0
	_whistle.max_distance = 60.0
	add_child(_whistle)
	_next = randf_range(BEFORE.x, BEFORE.y)
	_lay_out()


## Where each stall's spread, which is in front of whoever's minding it.
func _lay_out() -> void:
	var venue := "sump_%d" if DialogueState.has_flag("tun_market_false") else "stall_%d"
	for k in _goods.size():
		var it: Dictionary = TunnelFolk.PLACES[venue % k]
		var at: Vector2 = it["at"]
		var out := ((it["look"] as Vector2) - at).normalized()
		_goods[k].position = Vector3(at.x + out.x * 0.95, TunnelLooks.Y + (TunnelLooks.BOARDS if venue.begins_with("sump") else 0.0), at.y + out.y * 0.95)
		_goods[k].rotation.y = atan2(out.x, out.y)
	life.ways.lit_from_here(self)


func is_raided() -> bool:
	return _raid != Raid.NONE


func is_open() -> bool:
	return _goods.any(func(goods: Node3D) -> bool: return goods.visible)


func middle() -> Vector2:
	return Vector2(50.5, 33.4) if DialogueState.has_flag("tun_market_false") else DripWell.MIDDLE


func _process(delta: float) -> void:
	var night := life.hour() >= 22.0 or life.hour() < 5.8
	if not night:
		_raided_tonight = false
		if _raid != Raid.NONE:
			_call_back()
	_lay_out()
	for k in _goods.size():
		var seller := _seller(k)
		_goods[k].visible = seller != null and seller.is_there() and seller.place.get_slice("_", 0) in ["stall", "sump"]
	match _raid:
		Raid.NONE:
			_wait_for_it(delta, night)
		Raid.SCATTER:
			_timer -= delta
			if _timer <= 0.0:
				_send_patrol()
		Raid.PATROL:
			_follow_patrol(delta)
		Raid.CLEAR:
			_timer -= delta
			if _timer <= 0.0:
				_call_back()


func _seller(k: int) -> TunnelRoutine:
	for routine in life.routines:
		if routine.spec.get("stall", -1) == k:
			return routine
	return null


func _at_market() -> Array[TunnelRoutine]:
	var found: Array[TunnelRoutine] = []
	for routine in life.routines:
		if (routine.spec.has("stall") or routine.spec.has("browse") or routine.spec.get("child", false)) and not routine.is_gone():
			found.append(routine)
	return found


func _wait_for_it(delta: float, night: bool) -> void:
	if not night or _raided_tonight or life.walking or not is_open() or DONE.any(DialogueState.has_flag):
		return
	var at := life.player_at()
	if Vector2(at.x, at.z).distance_to(middle()) > REACH or life.player().get("input_locked"):
		return
	_been += delta
	if _been > _next:
		raid()


func raid() -> void:
	_been = 0.0
	_raided_tonight = true
	_raid = Raid.SCATTER
	_timer = WARNING
	var wren := life.person("tun_wren")
	_whistle.position = to_local(wren.global_position) + Vector3.UP if wren else Vector3(27.4, TunnelLooks.Y + 1.5, 29.0)
	_whistle.play()
	var told := 0
	for routine in _at_market():
		routine.called = "hide_%d" % (absi(hash(routine.person.npc_id)) % 5)
		routine.run = true
		if told < 4:
			told += 1
			get_tree().create_timer(0.35 * told, false).timeout.connect(routine.person.say.bind(TunnelLines.SCATTER[told % TunnelLines.SCATTER.size()], 2.2))


func _send_patrol() -> void:
	_raid = Raid.PATROL
	_leg = 0
	_line = 0
	_timer = 3.0
	for routine in life.routines:
		if routine.called.begins_with("hide_"):
			routine.put_at(routine.called)
	for k in 2:
		var guard := BoozerPatron.new()
		guard.name = "Patrol%d" % k
		guard.npc_id = "tun_patrol_%d" % k
		guard.role = "Dagbore patrol"
		guard.display_name = guard.role
		guard.faction = "dagbore"
		guard.walk = "Walk_Heavy"
		guard.examine = "Dagbore plate, with a torch and a bag for evidence. The bag's got a bowl in it."
		guard.voice = {"pitch": 82.0 + k * 20, "vowels": "oau", "rasp": 0.4, "rate": 0.95}
		guard.look = {"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short"], "top": Color(0.3, 0.26, 0.22), "height": 1.04 + k * 0.03, "build": 1.1, "face": NpcCast.face_for({"seed": 9501 + k * 11, "age": 0.4})}
		guard.position = life.world(Vector3(PATROL_WAY[0].x - k * 1.2, TunnelLooks.Y + 0.05, PATROL_WAY[0].y - k * 0.5))
		life.bring(guard)
		SecurityArmour.apply(guard.model, "dagbore")
		_guards.append(guard)
	_march()


func _march() -> void:
	for k in _guards.size():
		var to := PATROL_WAY[_leg + 1]
		_guards[k].walk_to(life.world(Vector3(to.x - k * 0.9, TunnelLooks.Y + 0.05, to.y + k * 0.7)))
	_next = 26.0


func _follow_patrol(delta: float) -> void:
	_timer -= delta
	_next -= delta
	if _timer <= 0.0 and _line < TunnelLines.PATROL.size() and _leg >= 1:
		var line: Array = TunnelLines.PATROL[_line]
		_guards[line[0]].say(line[1], 2.8)
		_line += 1
		_timer = 3.3
	if not _guards[0].is_walking() or _next <= 0.0:
		_leg += 1
		if _leg < PATROL_WAY.size() - 1:
			_march()
			return
		for guard in _guards:
			guard.queue_free()
		_guards = []
		_raid = Raid.CLEAR
		_timer = ALL_CLEAR


func _call_back() -> void:
	_raid = Raid.NONE
	_next = randf_range(BEFORE.x, BEFORE.y)
	for guard in _guards:
		guard.queue_free()
	_guards = []
	var told := 0
	for routine in life.routines:
		if routine.called.begins_with("hide_"):
			routine.called = ""
			routine.run = false
			if routine.spec.has("stall") and told < TunnelLines.RETURN.size():
				get_tree().create_timer(4.0 + told * 1.8, false).timeout.connect(routine.person.say.bind(TunnelLines.RETURN[told], 2.6))
				told += 1
	life.did("tun_raided")
