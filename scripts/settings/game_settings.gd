extends Node
## Autoload "GameSettings": player options that last between runs (volumes,
## display, mouse, screen effects), saved to user://settings.cfg.
##
## Audio buses: Master, plus Music, SFX, Ambience and Voices (dialogue),
## which all send to Master.
## They are laid out in res://default_bus_layout.tres; any that are missing
## are also created here, so a stream can always rely on those bus names.

signal changed

const PATH := "user://settings.cfg"
const BUSES: Array[String] = ["Master", "Music", "SFX", "Ambience", "Voices"]
const DEFAULT_VOLUMES := {"Master": 0.8, "Music": 0.7, "SFX": 0.8, "Ambience": 0.8, "Voices": 0.8}
## Wait this long after the last change before writing the file, so dragging
## a slider doesn't save on every step.
const SAVE_DELAY := 0.6
const QUALITY_LEVELS: Array[String] = ["low", "medium", "high"]

## Linear volume per bus, 0 to 1.
var volumes: Dictionary[String, float] = {}
var fullscreen := false
## Multiplies the player's base mouse-look speed.
var mouse_sensitivity := 1.0
## Seen from the player's own eyes rather than over the shoulder (FirstPerson).
var first_person := false
## 0 turns the full-screen grime pass (group "screen_effects") off, 1 is full.
var screen_effects := 1.0
## Graphics preset, "low", "medium" or "high" (see Atmosphere.apply_quality).
## The web build starts on medium, desktop on high.
var graphics_quality := "medium" if OS.has_feature("web") else "high"

var _save_timer: Timer


func _ready() -> void:
	_ensure_buses()
	for bus: String in BUSES:
		volumes[bus] = DEFAULT_VOLUMES[bus]
	_load()
	_apply_all()
	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.wait_time = SAVE_DELAY
	_save_timer.timeout.connect(save)
	add_child(_save_timer)
	get_tree().scene_changed.connect(_apply_screen_effects)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _save_timer and not _save_timer.is_stopped():
		save()


func set_volume(bus: String, value: float) -> void:
	volumes[bus] = clampf(value, 0.0, 1.0)
	_apply_volume(bus)
	_changed()


func get_volume(bus: String) -> float:
	return volumes.get(bus, 1.0)


func set_fullscreen(value: bool) -> void:
	fullscreen = value
	_apply_fullscreen()
	_changed()


func set_mouse_sensitivity(value: float) -> void:
	mouse_sensitivity = clampf(value, 0.2, 3.0)
	_changed()


func set_first_person(value: bool) -> void:
	first_person = value
	_changed()


func set_screen_effects(value: float) -> void:
	screen_effects = clampf(value, 0.0, 1.0)
	_apply_screen_effects()
	_changed()


func set_graphics_quality(value: String) -> void:
	if not value in QUALITY_LEVELS:
		return
	graphics_quality = value
	_apply_graphics_quality()
	_changed()


func save() -> void:
	var config := ConfigFile.new()
	for bus: String in BUSES:
		config.set_value("audio", bus.to_lower(), volumes[bus])
	config.set_value("display", "fullscreen", fullscreen)
	config.set_value("display", "screen_effects", screen_effects)
	config.set_value("display", "graphics_quality", graphics_quality)
	config.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	config.set_value("display", "first_person", first_person)
	var error := config.save(PATH)
	if error != OK:
		push_warning("Couldn't save settings: %s" % error_string(error))


func _load() -> void:
	var config := ConfigFile.new()
	if config.load(PATH) != OK:
		return
	for bus: String in BUSES:
		volumes[bus] = clampf(float(config.get_value("audio", bus.to_lower(), volumes[bus])), 0.0, 1.0)
	fullscreen = bool(config.get_value("display", "fullscreen", fullscreen))
	first_person = bool(config.get_value("display", "first_person", first_person))
	screen_effects = clampf(float(config.get_value("display", "screen_effects", screen_effects)), 0.0, 1.0)
	var quality := String(config.get_value("display", "graphics_quality", graphics_quality))
	if quality in QUALITY_LEVELS:
		graphics_quality = quality
	mouse_sensitivity = clampf(float(config.get_value("controls", "mouse_sensitivity", mouse_sensitivity)), 0.2, 3.0)


func _changed() -> void:
	changed.emit()
	if _save_timer:
		_save_timer.start()


func _ensure_buses() -> void:
	for bus: String in BUSES:
		if AudioServer.get_bus_index(bus) != -1:
			continue
		AudioServer.add_bus()
		var index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus)
		AudioServer.set_bus_send(index, &"Master")


func _apply_all() -> void:
	for bus: String in BUSES:
		_apply_volume(bus)
	# Browsers only allow full screen after a click, so the web build only
	# switches when the player toggles it.
	if not OS.has_feature("web"):
		_apply_fullscreen()
	_apply_screen_effects()


func _apply_volume(bus: String) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index == -1:
		return
	var value: float = volumes[bus]
	AudioServer.set_bus_volume_linear(index, value)
	AudioServer.set_bus_mute(index, value <= 0.001)


func _apply_fullscreen() -> void:
	var mode := DisplayServer.window_get_mode()
	var is_full := mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
	if fullscreen != is_full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


func _apply_graphics_quality() -> void:
	get_tree().call_group("atmosphere", "apply_quality", graphics_quality)


func _apply_screen_effects() -> void:
	# Deferred, so nodes that join the group in their _ready are included.
	get_tree().call_group.call_deferred("screen_effects", "set", "intensity", screen_effects)
