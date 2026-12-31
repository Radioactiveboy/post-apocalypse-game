class_name RideStage
extends Node3D
## The set a RideScreen films: a small world of its own, with a vehicle, a
## camera and a list of shots. RideScreen adds it to a viewport and calls
## move() every frame with how far along the ride is.

## Dips to black between shots, 0 to 1. RideScreen draws it.
var blink := 0.0
var camera: Camera3D
var environment: Environment
## Seconds since the start.
var time := 0.0
## How hard the ride's throwing you about just now.
var rough := 1.0
## Filmed out in the game's world, which has its own air, not on a set.
var on_location := false

var _shot := -1


func _init() -> void:
	name = "RideStage"


func _ready() -> void:
	if not on_location:
		_make_air()
	camera = Camera3D.new()
	camera.name = "RideCamera"
	camera.far = 3000.0
	camera.near = 0.08
	add_child(camera)
	_build()
	if not on_location:
		camera.make_current()


func _make_air() -> void:
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.glow_enabled = true
	environment.glow_intensity = 0.7
	environment.glow_bloom = 0.06
	environment.fog_enabled = true
	environment.fog_sky_affect = 1.0
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)


## Builds the set. For each kind of ride.
func _build() -> void:
	pass


## Puts the vehicle and the camera where they are `along` (0 to 1) the way.
func move(along: float, delta: float) -> void:
	time += delta
	blink = move_toward(blink, 0.0, delta * 3.2)
	_film(along, delta)


func _film(_along: float, _delta: float) -> void:
	pass


## The film's over, and the game's about to show again.
func finish() -> void:
	pass


## Says which shot this is. True the first time, when it's cut to.
func _cut_to(shot: int) -> bool:
	if shot == _shot:
		return false
	if _shot >= 0:
		blink = 1.0
	_shot = shot
	return true


## A rattle for a camera that's riding along.
func _rattle(amount: float) -> Vector3:
	var t := time * 17.0
	var jolt := exp(-fmod(time, 1.7) * 7.0) * 2.2
	return Vector3(sin(t * 1.31) + sin(t * 2.7) * 0.5, sin(t * 1.9) + cos(t * 3.1) * 0.6 + jolt, 0.0) * 0.012 * amount * rough


## Fixes the grain of everything under `root` to it. The kits' materials are
## laid on by where things are in the world, which crawls on a thing that moves.
static func pin(root: Node) -> void:
	var pinned := {}
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.material_override:
			part.material_override = _pinned(part.material_override, pinned)
		for i in part.get_surface_override_material_count():
			var material := part.get_active_material(i)
			if material is BaseMaterial3D and (material as BaseMaterial3D).uv1_world_triplanar:
				part.set_surface_override_material(i, _pinned(material, pinned))


static func _pinned(material: Material, done: Dictionary) -> Material:
	var base := material as BaseMaterial3D
	if base == null or not base.uv1_world_triplanar:
		return material
	if not done.has(base):
		var copy := base.duplicate() as BaseMaterial3D
		copy.uv1_world_triplanar = false
		done[base] = copy
	return done[base]


## Someone from the crew, standing on `pos` under `parent`.
static func hand(parent: Node3D, pos: Vector3, facing_deg: float, rng_seed: int, idle: String) -> CharacterModel:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var model := CharacterModel.new()
	model.model_path = Npc.MODEL_PATH
	model.extra_clips_path = Npc.CLIPS_PATH
	model.position = pos
	parent.add_child(model)
	var look := NpcCast.random_look(rng)
	look["face"] = NpcCast.face_for({"seed": rng_seed, "age": rng.randf()})
	look["outfit"] = ["male_worksuit01", "toigo_ankle_boots_male"] + (["jujube_newsboy_cap"] if rng.randf() < 0.5 else ["culturalibre_motorcycle_helmet"])
	look["top"] = [Color(0.45, 0.3, 0.18), Color(0.3, 0.32, 0.34), Color(0.36, 0.33, 0.24)][rng.randi() % 3]
	NpcLook.apply(model, look)
	model.use_clip("idle", idle)
	model.scatter_phase()
	model.rotation_degrees.y = facing_deg
	return model


static func lamp(parent: Node3D, pos: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.position = pos
	parent.add_child(light)
	return light


## Fire and smoke off the top of a stack.
static func flare(parent: Node3D, pos: Vector3, size: float) -> void:
	for smoke: bool in [false, true]:
		var puffs := CPUParticles3D.new()
		puffs.amount = 26
		puffs.lifetime = 5.0 if smoke else 1.3
		puffs.preprocess = 5.0
		puffs.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		puffs.emission_sphere_radius = size * 0.3
		puffs.direction = Vector3(0.25, 1.0, 0.1)
		puffs.spread = 14.0
		puffs.gravity = Vector3.ZERO
		puffs.initial_velocity_min = size * (1.2 if smoke else 2.0)
		puffs.initial_velocity_max = size * (2.0 if smoke else 3.2)
		puffs.scale_amount_min = size * (1.6 if smoke else 0.9)
		puffs.scale_amount_max = size * (3.4 if smoke else 1.7)
		puffs.color = Color(0.1, 0.06, 0.04, 0.5) if smoke else Color(1.0, 0.42, 0.1, 0.85)
		puffs.color_ramp = AtmosphereFx.fade_ramp(Color.WHITE, 0.1, 0.4)
		puffs.mesh = ShiftFx.puff_mesh() if smoke else ShiftFx.fire_mesh()
		puffs.position = pos + Vector3.UP * (size * 1.5 if smoke else 0.0)
		puffs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(puffs)
