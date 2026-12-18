class_name ScreenEffects
extends CanvasLayer
## The full-screen grime pass (shaders/screen_grime.gdshader): lens fringing
## and dirt, colour grade, vignette, flicker, scanlines and film grain. Sits
## under the HUD (layer -1), so menus and the character card stay clean.
## Atmosphere feeds it the grade from the current preset. It is in group
## "screen_effects", so a settings menu can set `intensity` on it.

const SHADER := preload("res://shaders/screen_grime.gdshader")
const GRIME_SIZE := 256

## Master strength, 0 (off) to 1.
@export_range(0.0, 1.0) var intensity := 1.0:
	set(value):
		intensity = value
		if _material:
			_material.set_shader_parameter("intensity", value)
			_rect.visible = value > 0.0

var _material: ShaderMaterial
var _rect: ColorRect


func _ready() -> void:
	layer = -1
	add_to_group("screen_effects")
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.set_shader_parameter("grime_texture", _grime_texture())
	_material.set_shader_parameter("intensity", intensity)

	_rect = ColorRect.new()
	_rect.name = "Grime"
	_rect.material = _material
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.visible = intensity > 0.0
	add_child(_rect)


## Copies the grade (tints, saturation, contrast, grain, vignette) from a preset.
func apply(preset: AtmospherePreset) -> void:
	_material.set_shader_parameter("shadow_tint", preset.shadow_tint)
	_material.set_shader_parameter("highlight_tint", preset.highlight_tint)
	_material.set_shader_parameter("tint_strength", preset.tint_strength)
	_material.set_shader_parameter("saturation", preset.saturation)
	_material.set_shader_parameter("contrast", preset.contrast)
	_material.set_shader_parameter("grain", preset.grain)
	_material.set_shader_parameter("vignette", preset.vignette)


## Sets any other shader uniform (aberration, grime, flicker, scanlines).
func set_parameter(param: StringName, value: Variant) -> void:
	_material.set_shader_parameter(param, value)


## Smudges for the dirty lens, generated once (synchronously, as the web
## build has no worker threads).
static func _grime_texture() -> Texture2D:
	var noise := FastNoiseLite.new()
	noise.seed = 4242
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.012
	noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves = 5
	noise.fractal_gain = 0.6
	var image := noise.get_seamless_image(GRIME_SIZE, GRIME_SIZE)
	return ImageTexture.create_from_image(image)
