class_name Flashlight
extends Node3D
## The player's flashlight (item "flashlight"): F switches it on and off while
## it's in the backpack. It hangs on the chest, so both hands stay free, and
## its beam goes where the camera looks, or where a raised gun points.
##
## The lamp sits right behind the hands and whatever's in them, so the beam
## itself passes over the player (CharacterModel.PLAYER_LAYER): lit by it, a
## gun burns out white and throws a shadow over half the view. A small, soft
## light of its own, the spill, lights the arms and the gun instead.
##
## A set of batteries (item "batteries") lasts LIFE seconds of light. Below LOW
## percent the beam dims, below FLICKER it stutters, more and more often, and
## at 0 it cuts out until the batteries are changed: F with spares in the
## backpack, or using the batteries from the backpack at any charge.
##
## The charge belongs to the player rather than the item, as backpack stacks
## carry nothing but a count.

## Switched on or off, a whole percent used up, fresh batteries, or the
## flashlight gained or lost.
signal changed
## Something to tell the player.
signal message(text: String)

const ITEM := "flashlight"
const BATTERIES := "batteries"
const FULL := 100.0
## Seconds of light in a set of batteries.
const LIFE := 480.0
## Percent left when the beam starts to dim, and when it starts to flicker.
const LOW := 25.0
const FLICKER := 12.0
## Share of full brightness left in the beam just before it dies.
const DIMMEST := 0.2
## How long changing the batteries takes (s).
const SWAP_TIME := 1.1

const ENERGY := 22.0
const RANGE := 30.0
const ANGLE := 36.0
const COLOR := Color(1.0, 0.9, 0.72)
## The web renderer adds the beam on top of a finished picture, which makes it
## brighter and its edge harder, so there it's weaker, and falls off faster
## towards the edge (the higher, the softer).
const WEB_ENERGY := 17.0
const EDGE := 1.6
const WEB_EDGE := 5.0
## Lights only the player: how strong and how far (m).
const SPILL_ENERGY := 0.35
const SPILL_RANGE := 1.6
## Where the spill is from the lamp: out to the right and ahead, so it catches the
## side of the gun that the camera sees.
const SPILL_AT := Vector3(0.35, 0.0, -0.2)
## Weak batteries burn yellower.
const WEAK_COLOR := Color(1.0, 0.68, 0.36)
## Where the beam starts: chest height, just clear of the body (m).
const HEIGHT := 1.4
const CROUCHED_HEIGHT := 0.95
## How quickly it gets from one to the other (m/s).
const CROUCH_SPEED := 2.2
const FORWARD := 0.3
## The beam meets the middle of the view this far out from the camera (m).
const AIM_DISTANCE := 14.0
## With a gun raised it meets what that's pointed at, no nearer than this from the lamp (m).
const AIM_NEAREST := 3.0
## How quickly the beam catches up with the view.
const AIM_SPEED := 16.0
const SOUND_DIR := "res://assets/audio/sfx/"

var charge := FULL
var is_on := false

var _inventory: Inventory
var _camera: Camera3D
var _light: SpotLight3D
var _spill: OmniLight3D
var _energy := ENERGY
var _gun: Gun
var _height := HEIGHT
var _model: FlashlightModel
var _sound: AudioStreamPlayer
## Counts down while the batteries are being changed.
var _swapping := 0.0
## The flicker: seconds until the next stutter, seconds left of this one and
## how much light gets through it.
var _next_dip := 0.0
var _dip_left := 0.0
var _dip := 1.0
var _carried := false
## Left of a fright: the beam gutters, whatever's in the batteries (spook()).
var _spooked := 0.0


func _ready() -> void:
	top_level = true
	_light = SpotLight3D.new()
	_light.name = "Beam"
	_light.spot_range = RANGE
	_light.spot_angle = ANGLE
	_light.spot_angle_attenuation = EDGE
	_light.spot_attenuation = 0.8
	_light.light_specular = 0.4
	_light.light_volumetric_fog_energy = 1.5
	_light.shadow_enabled = true
	_light.shadow_bias = 0.05
	_light.light_cull_mask &= ~CharacterModel.PLAYER_LAYER
	_light.shadow_caster_mask &= ~CharacterModel.PLAYER_LAYER
	_light.visible = false
	add_child(_light)
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		_energy = WEB_ENERGY
		_light.spot_angle_attenuation = WEB_EDGE
	_spill = OmniLight3D.new()
	_spill.name = "Spill"
	_spill.position = SPILL_AT
	_spill.omni_range = SPILL_RANGE
	_spill.light_specular = 0.3
	_spill.light_volumetric_fog_energy = 0.0
	_spill.light_cull_mask = CharacterModel.PLAYER_LAYER
	_spill.visible = false
	add_child(_spill)
	_sound = AudioStreamPlayer.new()
	_sound.bus = &"SFX"
	_sound.volume_db = -8.0
	add_child(_sound)


## `camera` is what the beam follows; `body` is who wears it.
func bind(inventory: Inventory, camera: Camera3D, body: CharacterModel) -> void:
	_inventory = inventory
	_camera = camera
	_model = FlashlightModel.new()
	_model.wear(body)
	inventory.changed.connect(_on_inventory_changed)
	_on_inventory_changed()


## The beam goes where this gun points while it's raised.
func follow(gun: Gun) -> void:
	_gun = gun


## Moves it out to sit on armour `depth` metres thick.
func wear_over(depth: float) -> void:
	_model.stand_out(depth)


func is_carried() -> bool:
	return _carried


func is_flat() -> bool:
	return charge <= 0.0


## The charge as shown: only a dead flashlight reads 0.
func percent() -> int:
	return ceili(charge)


## Spare sets in the backpack.
func spares() -> int:
	return _inventory.count(BATTERIES) if _inventory else 0


## F: on or off, or a change of batteries if they're flat.
func toggle() -> void:
	if _swapping > 0.0:
		return
	if not _carried:
		message.emit("You haven't got a flashlight")
	elif is_on:
		_switch(false)
		_play("flashlight_off")
	elif not is_flat():
		_switch(true)
		_play("flashlight_on")
	elif spares() > 0:
		change_batteries()
		is_on = true
		changed.emit()
	else:
		_play("flashlight_off")
		message.emit("The flashlight's dead. You need batteries")


## Fits a set from the backpack, throwing out whatever was left in the old
## ones. False if there's no point or nothing to fit.
func change_batteries() -> bool:
	if _swapping > 0.0:
		return false
	if not _carried:
		message.emit("You've nothing to put them in")
		return false
	if percent() >= int(FULL):
		message.emit("The batteries in your flashlight are still fresh")
		return false
	if not _inventory.remove(BATTERIES):
		message.emit("No batteries left")
		return false
	charge = FULL
	_swapping = SWAP_TIME
	_play("flashlight_batteries")
	var left := spares()
	message.emit("Changed the flashlight's batteries, %s" % ("%d spare" % left if left > 0 else "no spares left"))
	changed.emit()
	return true


## Makes the beam stutter and all but go out for `seconds` (Floor 4).
func spook(seconds: float) -> void:
	_spooked = seconds


func switch_off() -> void:
	if is_on:
		_switch(false)


## Off, with fresh batteries, for a new life.
func reset() -> void:
	charge = FULL
	_swapping = 0.0
	_switch(false)


## How bright the beam is at a charge, before any flicker: 0 to 1.
static func brightness(at_charge: float) -> float:
	if at_charge <= 0.0:
		return 0.0
	return lerpf(DIMMEST, 1.0, clampf(at_charge / LOW, 0.0, 1.0))


func _process(delta: float) -> void:
	if _swapping > 0.0:
		_swapping -= delta
	var lit := is_on and _swapping <= 0.0
	if lit:
		_drain(delta)
		lit = is_on
	var level := brightness(charge) * _flicker(delta) if lit else 0.0
	_light.visible = level > 0.0
	_spill.visible = _light.visible
	if _model:
		_model.set_glow(level)
	if level <= 0.0:
		return
	_light.light_energy = _energy * level
	_spill.light_energy = SPILL_ENERGY * level
	_light.light_color = WEAK_COLOR.lerp(COLOR, clampf(charge / LOW, 0.0, 1.0))
	_spill.light_color = _light.light_color
	_aim(delta)


func _drain(delta: float) -> void:
	var before := percent()
	charge = maxf(charge - FULL / LIFE * delta, 0.0)
	if is_flat():
		_switch(false)
		_play("flashlight_dies")
		message.emit("The flashlight's dead. Press [F] to change the batteries" if spares() > 0 else "The flashlight's dead. You need batteries")
	elif percent() != before:
		changed.emit()


## 1 while it burns steadily; drops for a moment at a time as the batteries
## give out.
func _flicker(delta: float) -> float:
	if _spooked > 0.0:
		_spooked -= delta
		return 0.02 if fmod(_spooked, 0.37) < 0.29 else 0.6
	if charge > FLICKER:
		return 1.0
	if _dip_left > 0.0:
		_dip_left -= delta
		return _dip
	_next_dip -= delta
	if _next_dip <= 0.0:
		var worn := 1.0 - charge / FLICKER
		_next_dip = randf_range(0.05, lerpf(2.5, 0.35, worn))
		_dip_left = randf_range(0.03, lerpf(0.08, 0.22, worn))
		_dip = randf_range(0.0, lerpf(0.6, 0.25, worn))
	return 1.0


func _aim(delta: float) -> void:
	if _camera == null:
		return
	var forward := -_camera.global_basis.z
	var body := get_parent() as Node3D
	var flat := Vector3(forward.x, 0.0, forward.z).normalized()
	_height = move_toward(_height, CROUCHED_HEIGHT if Crouch.is_crouching(body) else HEIGHT, CROUCH_SPEED * delta)
	global_position = body.global_position + Vector3.UP * _height + flat * FORWARD
	var target := _camera.global_position + forward * AIM_DISTANCE
	if _gun and _gun.is_up():
		var eye := _camera.global_position
		var nearest := eye.distance_to(global_position) + AIM_NEAREST
		target = eye + forward * maxf(eye.distance_to(_gun.aim_point()), nearest)
	var wanted := Basis.looking_at(target - global_position).get_rotation_quaternion()
	global_basis = Basis(global_basis.get_rotation_quaternion().slerp(wanted, 1.0 - exp(-AIM_SPEED * delta)))


func _switch(on: bool) -> void:
	is_on = on
	_next_dip = 0.0
	_dip_left = 0.0
	changed.emit()


func _on_inventory_changed() -> void:
	var carried := _inventory.count(ITEM) > 0
	_model.visible = carried
	if carried != _carried:
		_carried = carried
		if not carried:
			is_on = false
	changed.emit()


func _play(sound: String) -> void:
	_sound.stream = load(SOUND_DIR + sound + ".ogg")
	_sound.play()


# --- Saves -------------------------------------------------------------------------

func save_state() -> Dictionary:
	return {"charge": charge, "on": is_on}


## After the inventory has been put back, as it can't be on without one.
func load_state(state: Dictionary) -> void:
	charge = clampf(state.get("charge", FULL), 0.0, FULL)
	_switch(bool(state.get("on", false)) and _carried and not is_flat())
