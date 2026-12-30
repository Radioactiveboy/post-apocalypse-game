class_name BloodScreen
extends ColorRect
## What being hurt looks like from behind your own eyes: a hard blow throws
## spots of blood on the edges of the screen, which run a little and fade, and
## badly hurt, the edges darken red with your heartbeat. The middle stays clear.

## Seconds for the spots to go.
const FADE_TIME := 6.0
## Health lost in one go for the most of them, and the least worth any.
const FULL_BLOW := 30.0
const LEAST_BLOW := 5.0
## Below this share of health the edges start to close in.
const LOW := 0.35

const SHADER := "
shader_type canvas_item;
uniform sampler2D splashes : filter_linear_mipmap, hint_default_transparent;
uniform float spots = 0.0;
uniform float low = 0.0;
uniform float run = 0.0;
uniform float aspect = 1.78;
uniform vec2 shift = vec2(0.0);

float spot(vec2 at) {
	// The sheet's second quarter, over and over.
	vec2 cell = fract(at);
	return texture(splashes, vec2(0.5, 0.0) + cell * 0.5).a;
}

void fragment() {
	vec2 from = abs(UV - 0.5) * 2.0;
	float edge = pow(from.x, 5.0) + pow(from.y, 5.0);
	vec2 at = vec2(UV.x * aspect, UV.y) + shift;
	float drops = max(spot(at * 1.7), spot(at.yx * 3.1 + 0.37));
	// Each drags a thin trail down as it goes.
	drops = max(drops, spot(vec2(at.x, at.y - run * 0.02) * 1.7) * 0.7);
	float blood = drops * smoothstep(1.05 - spots * 0.75, 1.35 - spots * 0.55, edge + drops * 0.12) * min(spots * 1.6, 1.0);
	float dark = smoothstep(0.25, 1.6, edge) * low;
	vec3 color = mix(vec3(0.16, 0.0, 0.0), vec3(0.24, 0.005, 0.005), blood);
	COLOR = vec4(color, max(blood * 0.8, dark * 0.75));
}
"

var _stats: SurvivalStats
var _spots := 0.0
var _beat := 0.0
var _drawn := Vector2(-1.0, -1.0)


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var paint := ShaderMaterial.new()
	paint.shader = Shader.new()
	paint.shader.code = SHADER
	paint.set_shader_parameter("splashes", load(BloodFx.SPLASHES))
	material = paint


func bind(stats: SurvivalStats) -> void:
	_stats = stats


func splash(damage: float) -> void:
	if damage < LEAST_BLOW:
		return
	if _spots < 0.1:
		(material as ShaderMaterial).set_shader_parameter("shift", Vector2(randf(), randf()))
	_spots = clampf(_spots + 0.3 + 0.7 * damage / FULL_BLOW, 0.0, 1.0)


func _process(delta: float) -> void:
	_spots = maxf(_spots - delta / FADE_TIME, 0.0)
	var low := 0.0
	if _stats and not _stats.dead:
		var share := _stats.health / _stats.max_health
		if share < LOW:
			var bad := 1.0 - share / LOW
			_beat = fmod(_beat + delta * lerpf(1.0, 1.7, bad), 1.0)
			# Two beats close together, then a gap.
			var thud := exp(-_beat * 9.0) + 0.7 * exp(-absf(_beat - 0.24) * 14.0)
			low = bad * (0.45 + 0.4 * thud) + 0.08
	elif _stats:
		_spots = 0.0
	visible = _spots > 0.0 or low > 0.0
	if not visible or _drawn == Vector2(_spots, low):
		return
	_drawn = Vector2(_spots, low)
	var paint := material as ShaderMaterial
	paint.set_shader_parameter("spots", _spots)
	paint.set_shader_parameter("run", 1.0 - _spots)
	paint.set_shader_parameter("low", low)
	paint.set_shader_parameter("aspect", size.x / maxf(size.y, 1.0))
