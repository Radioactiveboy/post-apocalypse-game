class_name PlantGas
extends Node3D
## What's in the air on the dark side of Floor 4 (FloorFour, NightWatch) till
## the fan's running: a sickly haze, thinner out on the gallery and thickest
## on the stair to Floor 5. Without a mask it kills you in half a minute, and
## the coughing tells the whole deck where you are.
##
## The Boyz' respirator ("plant_respirator") keeps it out for as long as its
## filter lasts (`charge`). A spent one's changed for the next in your bag
## ("plant_filter"), which takes a moment and makes a noise. You put the mask
## on without being told, going in, if it's in your bag.
##
## `charge` is kept with the floor (FloorFour.state).

const MASK := "plant_respirator"
const FILTER := "plant_filter"
## How long a filter lasts indoors, standing about (s), and how much faster
## it goes when you're running.
const LASTS := 210.0
const RUNNING := 1.7
## What no filter costs you each second, indoors.
const HARM := 4.2
const CHANGE_TIME := 1.9
const CHANGE_NOISE := 5.0
const COUGH_NOISE := 12.0
## How thick it is: out on the gallery, in the rooms, on the stair.
const THIN := 0.45
const ROOMS := 1.0
const THICK := 1.6
## What a mask that's made for dust is worth in it, for each part of a filter.
const DUST_MASK := 0.45
const CLEARS_IN := 9.0
const SICKLY := Color(0.2, 0.23, 0.066)

var watch: NightWatch
## 0 to 1, what's left in the filter that's in.
var charge := 1.0
## How much of it there is where the player's standing, 0 and up.
var thickness := 0.0
## 1 till the fan's running.
var left := 1.0

var _player: CharacterBody3D
var _stats: SurvivalStats
var _clearing := false
var _inside := false
var _changing := 0.0
var _cough_in := 1.0
var _harm := 0.0
var _poison := 0.0
var _seen := 0.0
var _breath := 0.0
var _told := {}
var _haze: CPUParticles3D
var _creep: CPUParticles3D
var _rasp: AudioStreamPlayer
var _view: ColorRect
var _plate: PanelContainer
var _bar: ProgressBar
var _spare: Label
var _blink := 0.0


func _ready() -> void:
	add_to_group(SaveGame.GROUP)
	_player = get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as CharacterBody3D
	if NightWatch.has("four_air"):
		left = 0.0
	_haze = _cloud("Haze", 46, 2.8, 0.16, Vector3(8.0, 1.5, 8.0), 9.0)
	_creep = _cloud("Creep", 34, 2.4, 0.3, Vector3(7.0, 0.25, 7.0), 8.0)
	_rasp = AudioStreamPlayer.new()
	_rasp.name = "Rasp"
	var stream := PlantKit.sound("mask_loop").duplicate() as AudioStreamOggVorbis
	stream.loop = true
	_rasp.stream = stream
	_rasp.bus = &"SFX"
	_rasp.volume_db = -60.0
	add_child(_rasp)
	_overlay()
	if _player:
		_stats = _player.get("stats") as SurvivalStats


func _exit_tree() -> void:
	var atmosphere := get_tree().get_first_node_in_group("atmosphere") as Atmosphere
	if atmosphere:
		atmosphere.set_gas(0.0)


func save_key() -> String:
	return "plant_gas"


func save_state() -> Dictionary:
	return {"charge": charge}


func load_state(saved: Dictionary) -> void:
	charge = saved.get("charge", 1.0)


## How thick it is at `who`, with the fan off.
func thickness_at(who: Vector3) -> float:
	if watch.is_boyz_side(who) or watch.area_of("south", who) == "Wick":
		return 0.0
	if watch.area_of("east", who) == "Stair5":
		return THICK
	for called: String in ["north", "east", "south", "west"]:
		if watch.area_of(called, who) != "":
			return ROOMS
	var local := watch.floor_four.to_local(who)
	return THIN if absf(local.y - FourthFloor.FLOOR_Y) < 4.0 else 0.0


func is_masked() -> bool:
	return _worn() == MASK and charge > 0.0 and _changing <= 0.0


## The fan's got hold of it.
func clear() -> void:
	_clearing = true


static func owns_mask(player: Node) -> bool:
	return (player.get("equipment") as Equipment).get_item("face") == MASK or (player.get("inventory") as Inventory).count(MASK) > 0


## Out of the bag and onto their face. Says whether it's there now.
static func put_on(player: Node) -> bool:
	var equipment := player.get("equipment") as Equipment
	if equipment.get_item("face") == MASK:
		return true
	var bag := player.get("inventory") as Inventory
	for index in Inventory.SLOT_COUNT:
		if bag.get_slot(index).get("id", "") == MASK:
			return equipment.equip_from(bag, index, "face")
	return false


func _worn() -> String:
	return (_player.get("equipment") as Equipment).get_item("face")


func _process(delta: float) -> void:
	if _player == null or watch == null:
		return
	if _clearing:
		left = move_toward(left, 0.0, delta / CLEARS_IN)
	var there := thickness_at(_player.global_position) * left
	thickness = move_toward(thickness, there, delta * 1.2)
	var inside := there > 0.02
	if inside != _inside:
		_inside = inside
		_go_in() if inside else _come_out()
	_cloud_over(delta)
	if _stats == null or _stats.dead:
		_poison = 0.0
	elif inside:
		_breathe(there, delta)
	else:
		_poison = move_toward(_poison, 0.0, delta * 0.35)
	_show(delta)


func _go_in() -> void:
	if _worn() != MASK and put_on(_player):
		PlantKit.once(self, "filter_change", _player.global_position + Vector3.UP * 1.6, -4.0, 4.0)
		_tell("mask", "You pull the respirator down and the straps tight. It smells of somebody else's fear. The air outside it's the colour of old teeth.")


func _come_out() -> void:
	_cough_in = 1.0


func _breathe(there: float, delta: float) -> void:
	var running := Vector2(_player.velocity.x, _player.velocity.z).length() > 3.2
	var gets_in := 1.0
	if _worn() == MASK:
		if _changing > 0.0:
			_changing -= delta
			gets_in = 0.0
			if _changing <= 0.0:
				charge = 1.0
		elif charge > 0.0:
			charge = maxf(charge - there * (RUNNING if running else 1.0) * delta / LASTS, 0.0)
			gets_in = 0.0
			if charge < 0.2:
				_tell("low", "The filter's ticking. It's nearly done. %s" % ("There's another in your bag." if _spares() > 0 else "And there isn't another."))
		else:
			_change()
			gets_in = 0.0 if _changing > 0.0 else 1.0
	else:
		var filter := BadAir.filter_of(_player)
		gets_in = 1.0 - filter * DUST_MASK
		if filter > 0.0:
			_tell("dust", "Your mask's made for dust. This comes straight through it.")
		else:
			_tell("bare", "It tastes of pear drops and coins, and your throat shuts on it. You can't be in this without a mask.")
	_poison = move_toward(_poison, gets_in * clampf(0.35 + there * 0.5, 0.0, 1.0), delta * (0.6 if gets_in > 0.0 else 0.5))
	if gets_in <= 0.0:
		_harm = 0.0
		return
	_harm += delta
	if _harm > 0.5:
		_harm -= 0.5
		_stats.damage(HARM * 0.5 * there * gets_in)
	_cough_in -= delta
	if _cough_in <= 0.0:
		_cough_in = randf_range(2.6, 4.4)
		PlantKit.once(self, "choke", _player.global_position + Vector3.UP * 1.6, 0.0, 6.0, randf_range(0.92, 1.08))
		watch.noise(_player.global_position, COUGH_NOISE)


func _change() -> void:
	var bag := _player.get("inventory") as Inventory
	if not bag.remove(FILTER, 1):
		_tell("out", "The filter's dead, and there isn't another. Get out of it.")
		return
	_changing = CHANGE_TIME
	_told.erase("low")
	_told.erase("out")
	PlantKit.once(self, "filter_change", _player.global_position + Vector3.UP * 1.5, 1.0, 5.0)
	watch.noise(_player.global_position, CHANGE_NOISE)
	_player.emit_signal("message", "You hold your breath, spin the dead filter off and the new one on. %s left." % ["None", "One", "Two", "Three", "Four", "Five", "Six"][mini(_spares(), 6)])


func _spares() -> int:
	return (_player.get("inventory") as Inventory).count(FILTER)


func _tell(key: String, text: String) -> void:
	if _told.has(key):
		return
	_told[key] = true
	_player.emit_signal("message", text)


# --- What it looks like -------------------------------------------------------------------

func _cloud(called: String, amount: int, size: float, alpha: float, extents: Vector3, life: float) -> CPUParticles3D:
	var cloud := CPUParticles3D.new()
	cloud.name = called
	cloud.amount = amount
	cloud.lifetime = life
	cloud.preprocess = life
	cloud.local_coords = false
	cloud.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	cloud.emission_box_extents = extents
	cloud.gravity = Vector3.ZERO
	cloud.direction = Vector3(1.0, 0.1, 0.4)
	cloud.spread = 180.0
	cloud.initial_velocity_min = 0.04
	cloud.initial_velocity_max = 0.22
	cloud.angle_max = 360.0
	cloud.angular_velocity_min = -5.0
	cloud.angular_velocity_max = 5.0
	cloud.scale_amount_min = 0.7
	cloud.scale_amount_max = 1.5
	cloud.color_ramp = AtmosphereFx.fade_ramp(Color(SICKLY, alpha), 0.3, 0.6)
	var material := AtmosphereFx.particle_material(AtmosphereFx.soft_dot(), false)
	# Not in your face, and not cut off square where it meets a wall.
	material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	material.distance_fade_min_distance = 0.6
	material.distance_fade_max_distance = 3.2
	material.proximity_fade_enabled = true
	material.proximity_fade_distance = 0.9
	cloud.mesh = AtmosphereFx.quad(size, material)
	cloud.visible = false
	add_child(cloud)
	return cloud


func _cloud_over(_delta: float) -> void:
	var on := thickness > 0.03
	_haze.emitting = on
	_creep.emitting = on
	_haze.visible = thickness > 0.01
	_creep.visible = _haze.visible
	if on:
		var here := _player.global_position
		_haze.global_position = here + Vector3.UP * 1.6
		_creep.global_position = here + Vector3.UP * 0.25
		for cloud: CPUParticles3D in [_haze, _creep]:
			cloud.transparency = 1.0 - clampf(thickness / THICK * 0.6 + 0.4, 0.0, 1.0)
	var atmosphere := get_tree().get_first_node_in_group("atmosphere") as Atmosphere
	if atmosphere:
		atmosphere.set_gas(snappedf(clampf(thickness, 0.0, THICK) / THICK, 0.02))


func _overlay() -> void:
	var under := CanvasLayer.new()
	under.name = "MaskView"
	under.layer = 0
	add_child(under)
	_view = ColorRect.new()
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = preload("res://shaders/mask_view.gdshader")
	_view.material = material
	_view.visible = false
	under.add_child(_view)
	var over := CanvasLayer.new()
	over.name = "FilterGauge"
	over.layer = 2
	add_child(over)
	_plate = PanelContainer.new()
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.045, 0.04, 0.82)
	style.border_color = Color(0.4, 0.46, 0.16)
	style.set_border_width_all(1)
	style.border_width_left = 3
	style.set_corner_radius_all(2)
	style.content_margin_left = 10.0
	style.content_margin_right = 12.0
	style.content_margin_top = 5.0
	style.content_margin_bottom = 5.0
	_plate.add_theme_stylebox_override("panel", style)
	_plate.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_KEEP_SIZE, 16)
	_plate.offset_top -= 84.0
	_plate.offset_bottom -= 84.0
	_plate.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_plate.visible = false
	over.add_child(_plate)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(row)
	row.add_child(_text("FILTER", MenuStyle.STEEL))
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(96.0, 9.0)
	_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_bar.show_percentage = false
	_bar.max_value = 1.0
	_bar.step = 0.001
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Array in [["background", Color(0.0, 0.0, 0.0, 0.6)], ["fill", Color(0.66, 0.76, 0.3)]]:
		var flat := StyleBoxFlat.new()
		flat.bg_color = part[1]
		_bar.add_theme_stylebox_override(part[0], flat)
	row.add_child(_bar)
	_spare = _text("", MenuStyle.STEEL)
	row.add_child(_spare)


func _text(text: String, color: Color) -> Label:
	var label := MenuStyle.label(text, 12, color, 700, 1)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return label


func _show(delta: float) -> void:
	var masked := _worn() == MASK and thickness > 0.02 and not _stats.dead
	var own_eyes: bool = _player.get("_first_person").is_inside()
	_seen = move_toward(_seen, (1.0 if own_eyes else 0.5) if masked else 0.0, delta * 1.6)
	# In for a second and a half, out for two.
	var hurry := 1.0 + 0.9 * clampf(Vector2(_player.velocity.x, _player.velocity.z).length() / 5.0, 0.0, 1.0)
	_breath = fposmod(_breath + delta * hurry / 3.5, 1.0)
	_view.visible = _seen > 0.01 or _poison > 0.01
	if _view.visible:
		var glass := _view.material as ShaderMaterial
		glass.set_shader_parameter("worn", _seen)
		glass.set_shader_parameter("breath", pow(maxf(sin((_breath - 0.4) * TAU * 0.8), 0.0), 0.7))
		glass.set_shader_parameter("poison", _poison)
	_rasp.volume_db = move_toward(_rasp.volume_db, -11.0 if masked and _changing <= 0.0 else -60.0, delta * 60.0)
	_rasp.pitch_scale = lerpf(_rasp.pitch_scale, 0.92 + 0.22 * (hurry - 1.0), minf(delta * 2.0, 1.0))
	if _rasp.volume_db > -59.0 and not _rasp.playing:
		_rasp.play()
	elif _rasp.volume_db <= -59.0 and _rasp.playing:
		_rasp.stop()
	_plate.visible = masked and not _player.get("input_locked")
	if _plate.visible:
		_blink += delta
		_bar.value = 1.0 - _changing / CHANGE_TIME if _changing > 0.0 else charge
		_bar.modulate = Color.WHITE if charge > 0.2 or fmod(_blink, 0.7) < 0.45 else Color(1.6, 0.35, 0.2)
		_spare.text = "+%d" % _spares()
