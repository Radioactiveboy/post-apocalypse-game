class_name DenSleep
extends CanvasLayer
## A few hours on the spare mattress in the Midnight (DrugDen): eyes shut, the
## clock runs on, eyes open. It's free, and it's worth half what a pod is
## (PodSleep): it mends half as much, and unless they've reason to look out for
## you somebody may well have been through your pockets.

const HOURS := 4.0
const MEND := 0.5
const CLOCK_TIME := 2.6
const ROB_CHANCE := 0.5
## Share of your Kin that goes, and the most they dare take.
const ROB_SHARE := Vector2(0.15, 0.4)
const ROB_MOST := 25

var _player: Node3D
var _safe := false
var _lids: ShaderMaterial
var _clock_label: Label


## Puts `player` to sleep unless something's after them. `safe`: nobody will
## touch their pockets.
static func begin(player: Node, safe: bool) -> DenSleep:
	if PodSleep.asleep:
		return null
	for enemy in player.get_tree().get_nodes_in_group(GameMusic.ENEMY_GROUP):
		if enemy.has_method("is_engaged") and enemy.call("is_engaged"):
			player.message.emit("Not with someone trying to kill you")
			return null
	var sleep := DenSleep.new()
	sleep.name = "DenSleep"
	sleep._player = player as Node3D
	sleep._safe = safe
	player.get_tree().current_scene.add_child(sleep)
	return sleep


## What four hours on it leaves someone with.
static func outcome(stats: SurvivalStats) -> Dictionary:
	var result := PodSleep.outcome(stats, HOURS)
	result["health"] = lerpf(stats.health, result["health"], MEND)
	return result


## Kin that goes missing from `kin` on a bad night: `luck` is 0 to 1.
static func stolen(kin: int, luck: float) -> int:
	return clampi(roundi(kin * lerpf(ROB_SHARE.x, ROB_SHARE.y, luck)), mini(kin, 1), ROB_MOST)


func _ready() -> void:
	layer = 7
	PodSleep.asleep = true
	_player.set("input_locked", true)
	_player.set("velocity", Vector3.ZERO)
	(_player.get("flashlight") as Flashlight).switch_off()
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shader := Shader.new()
	shader.code = PodSleep.EYELIDS
	_lids = ShaderMaterial.new()
	_lids.shader = shader
	shade.material = _lids
	add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centre)
	_clock_label = MenuStyle.label("00:00", 64, Color(0.68, 0.55, 0.95), 500, 6)
	_clock_label.modulate.a = 0.0
	centre.add_child(_clock_label)
	_run()


func _exit_tree() -> void:
	PodSleep.asleep = false


## No keys while you're asleep.
func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		get_viewport().set_input_as_handled()


func _run() -> void:
	GameMusic.duck(get_tree(), true)
	await _close_eyes(1.0, 1.4)
	var stats: SurvivalStats = _player.get("stats")
	var result := outcome(stats)
	var clock := HiveClock.find(get_tree())
	var before := clock.hour if clock else 0.0
	_clock_label.text = HiveClock.format(before)
	create_tween().tween_property(_clock_label, "modulate:a", 1.0, 0.4)
	var done := 0.0
	var time := 0.0
	while time < CLOCK_TIME:
		await get_tree().process_frame
		time += get_process_delta_time()
		var through := smoothstep(0.0, 1.0, minf(time / CLOCK_TIME, 1.0)) * HOURS
		if clock:
			clock.sleep(through - done)
		done = through
		_clock_label.text = HiveClock.format(before + done)
	stats.rest(result["health"], result["hunger"], result["thirst"])
	# Whatever you'd taken wore off hours ago.
	stats.boosts.clear()
	var lost := 0
	var inventory: Inventory = _player.get("inventory")
	if not _safe and randf() < Luck.bad(ROB_CHANCE):
		lost = stolen(inventory.count(Traders.KIN), randf())
		if lost > 0:
			inventory.remove(Traders.KIN, lost)
	create_tween().tween_property(_clock_label, "modulate:a", 0.0, 0.4)
	GameMusic.duck(get_tree(), false)
	await _close_eyes(0.75, 0.8)
	await _close_eyes(0.92, 0.35)
	await _close_eyes(0.0, 0.8)
	_player.set("input_locked", false)
	if lost > 0:
		_player.message.emit("Slept %d hours. Your pockets are %d Kin lighter." % [int(HOURS), lost])
	else:
		_player.message.emit("Slept %d hours. Your back may never forgive you." % int(HOURS))
	AutoSave.request(get_tree())
	queue_free()


func _close_eyes(shut: float, time: float) -> void:
	var from: Variant = _lids.get_shader_parameter("shut")
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(func(value: float) -> void: _lids.set_shader_parameter("shut", value), float(from) if from != null else 0.0, shut, time)
	await tween.finished
