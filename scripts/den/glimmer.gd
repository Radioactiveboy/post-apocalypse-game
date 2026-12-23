class_name Glimmer
extends CanvasLayer
## What Glim does to the player's eyes (shaders/glimmer.gdshader): lights
## with gold edges and a picture that breathes while it lasts, then a grey
## comedown. Reads the running medicines (SurvivalStats.boosts), and follows
## the "screen effects" setting. While it's working the flag HIGH_FLAG is set,
## for the people who only make sense then (DenLines).

const ITEM := "glim"
const COMEDOWN := "glim_comedown"
const HIGH_FLAG := "den_high"
## Comes on, and goes off again, over this many seconds.
const EASE_IN := 3.0
const EASE_OUT := 8.0
const LOW_EASE := 10.0

var _player: Node
var _material: ShaderMaterial
var _rect: ColorRect
var _amount := 0.0
var _low := 0.0
var _clock := 0.0
var _last_left := 0.0
var _breath: AudioStreamPlayer


func bind(player: Node) -> void:
	_player = player


func _ready() -> void:
	# Over the world and its grime, with Tipsy, under the HUD.
	layer = 0
	_material = ShaderMaterial.new()
	_material.shader = preload("res://shaders/glimmer.gdshader")
	_rect = ColorRect.new()
	_rect.material = _material
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.visible = false
	add_child(_rect)
	_breath = AudioStreamPlayer.new()
	_breath.bus = &"SFX"
	_breath.stream = WorldSounds.one("glim_breathe")
	_breath.volume_db = -6.0
	add_child(_breath)


func _process(delta: float) -> void:
	if _player == null:
		return
	var stats: SurvivalStats = _player.get("stats")
	if stats == null:
		return
	var high := stats.boosts.has(ITEM) and not stats.dead
	if high != DialogueState.has_flag(HIGH_FLAG):
		if high:
			DialogueState.set_flag(HIGH_FLAG)
		else:
			DialogueState.clear_flag(HIGH_FLAG)
	var left: float = stats.boosts[ITEM]["left"] if high else 0.0
	# A fresh dose, rather than one carried on from a save.
	if left > _last_left and left > float(Items.DEFS[ITEM]["boost"]["seconds"]) - 1.0:
		_breath.play()
		if _last_left > 0.0:
			_player.emit_signal("message", "Too much. Your heart trips over itself")
	_last_left = left
	var low_left: float = stats.boosts[COMEDOWN]["left"] if stats.boosts.has(COMEDOWN) and not stats.dead else 0.0
	_amount = move_toward(_amount, clampf(left / EASE_OUT, 0.0, 1.0), delta / EASE_IN)
	_low = move_toward(_low, clampf(low_left / LOW_EASE, 0.0, 1.0), delta / EASE_IN)
	var shown := GameSettings.screen_effects
	_rect.visible = (_amount > 0.0 or _low > 0.0) and shown > 0.0
	if not _rect.visible:
		return
	_clock += delta
	_material.set_shader_parameter("amount", _amount * shown)
	_material.set_shader_parameter("low", _low * shown)
	_material.set_shader_parameter("clock", _clock)
