class_name Tipsy
extends CanvasLayer
## What drink does to the player: SurvivalStats.drunk (about one per draft)
## makes the picture sway and double (shaders/tipsy.gdshader) and the camera
## roll, wearing off as they sober up. It follows the "screen effects"
## setting, so it can be turned down or off with the rest.

## Drunk enough to notice, and as bad as it gets.
const FROM := 0.8
const FULL := 6.0
const ROLL := deg_to_rad(4.0)
const EASE := 0.6

var _player: Node
var _material: ShaderMaterial
var _rect: ColorRect
var _amount := 0.0
var _clock := 0.0


func bind(player: Node) -> void:
	_player = player


func _ready() -> void:
	# Over the world and its grime (ScreenEffects), under the HUD.
	layer = 0
	_material = ShaderMaterial.new()
	_material.shader = preload("res://shaders/tipsy.gdshader")
	_rect = ColorRect.new()
	_rect.material = _material
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.visible = false
	add_child(_rect)


func _process(delta: float) -> void:
	if _player == null:
		return
	var stats: SurvivalStats = _player.get("stats")
	var camera: Camera3D = _player.get("_camera")
	if stats == null or camera == null:
		return
	var wanted := clampf(inverse_lerp(FROM, FULL, stats.drunk), 0.0, 1.0) * GameSettings.screen_effects
	if wanted <= 0.0 and _amount <= 0.0:
		return
	_amount = move_toward(_amount, wanted, delta * EASE)
	_clock += delta
	_rect.visible = _amount > 0.0
	_material.set_shader_parameter("amount", _amount)
	_material.set_shader_parameter("clock", _clock)
	camera.rotation.z = sin(_clock * 0.6) * ROLL * _amount
