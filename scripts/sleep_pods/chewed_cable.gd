class_name ChewedCable
extends Area3D
## A place where the Sub-Rats have chewed right through the lighting run in
## the maintenance bay (PodMaintenance): two frayed ends of armoured cable,
## bright copper showing, spitting now and then. With a length of new cable
## (Crake's, "cable_loom") and the rats dealt with, the interact key swaps it
## out.
##
## The node sits on the floor below the break; the cable runs along local X
## at `height`, a little off a wall at +Z.

signal mended

const ITEM := "cable_loom"
const MEND_TIME := 2.2
const GAP := 0.46
const RADIUS := 0.035
const SHEATH := Color(0.62, 0.3, 0.1)
## Between spits, in seconds.
const SPIT := Vector2(0.7, 4.0)
const EARSHOT := 22.0

@export var height := 0.75
## Where the cable comes from and goes to, along X.
@export var reach := Vector2(-1.4, 1.4)

var is_mended := false
## Set by BadWiringQuest: false while there are rats, or nobody's asked.
var can_mend := false

var _busy := false
var _broken: Node3D
var _spit_in := 1.0
var _sparks: CPUParticles3D
var _flash: OmniLight3D
var _sound: AudioStreamPlayer3D
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	add_to_group(SaveGame.GROUP)
	monitoring = false
	var shape := SphereShape3D.new()
	shape.radius = 0.75
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, 0.7, -0.35)
	add_child(collision)
	_build()


func prompt() -> String:
	if is_mended or _busy:
		return ""
	return "[E] Replace the chewed cable" if can_mend else "[E] Look at the chewed cable"


func prompt_info() -> Dictionary:
	return {"verb": "Replace" if can_mend else "Examine", "name": "Chewed cable", "tag": "LIVE", "tag_color": Color(1.0, 0.62, 0.15)}


func marker_position() -> Vector3:
	return to_global(Vector3(0.0, height, -0.1))


func marker_radius() -> float:
	return 0.45


func interact(player: Node) -> void:
	if is_mended or _busy:
		return
	if not can_mend:
		player.message.emit("Chewed clean through, the sheath stripped off in curls. Those are not small teeth.")
		return
	if player.inventory.count(ITEM) == 0:
		player.message.emit("You need a new length of cable. Crake might have some.")
		return
	_mend(player)


func save_key() -> String:
	return SaveGame.place_key("cable", self)


func save_state() -> Dictionary:
	return {"mended": true} if is_mended else {}


func load_state(state: Dictionary) -> void:
	if is_mended or not state.get("mended", false):
		return
	is_mended = true
	_broken.queue_free()
	_broken = null
	_build_new()


func _mend(player: Node) -> void:
	_busy = true
	player.set("input_locked", true)
	var body := player as Node3D
	var model := player.get_node_or_null("Model") as CharacterModel
	if body and model:
		var to_cable := global_position - body.global_position
		to_cable.y = 0.0
		if to_cable.length_squared() > 0.01:
			model.snap_facing(to_cable.normalized())
	_spit(1.0)
	await get_tree().create_timer(MEND_TIME * 0.45).timeout
	_spit(1.4)
	_broken.queue_free()
	_broken = null
	_build_new()
	await get_tree().create_timer(MEND_TIME * 0.55).timeout
	is_mended = true
	_busy = false
	player.set("input_locked", false)
	player.inventory.remove(ITEM)
	mended.emit()


func _process(delta: float) -> void:
	if _flash.light_energy > 0.0:
		_flash.light_energy = maxf(_flash.light_energy - delta * 26.0, 0.0)
	if is_mended:
		set_process(_flash.light_energy > 0.0)
		return
	_spit_in -= delta
	if _spit_in > 0.0 or _busy:
		return
	_spit_in = _rng.randf_range(SPIT.x, SPIT.y)
	var camera := get_viewport().get_camera_3d()
	if camera and camera.global_position.distance_to(global_position) < EARSHOT:
		_spit(_rng.randf_range(0.5, 1.0))


func _spit(strength: float) -> void:
	_sparks.position.x = GAP / 2.0 * (1.0 if _rng.randf() < 0.5 else -1.0)
	_sparks.restart()
	_flash.light_energy = 3.2 * strength
	_sound.volume_db = linear_to_db(strength) - 4.0
	_sound.play()


func _build() -> void:
	_broken = Node3D.new()
	_broken.name = "Broken"
	add_child(_broken)
	var batch := MeshBatch.new()
	var sheath := MegablockKit.flat(SHEATH, 0.6)
	var bitten := MegablockKit.flat(SHEATH * 1.5, 0.95)
	var copper := MegablockKit.metal_panel(Color(0.95, 0.5, 0.25))
	var cores: Array[Color] = [Color(0.6, 0.08, 0.06), Color(0.1, 0.14, 0.4), Color(0.6, 0.55, 0.1), Color(0.06, 0.06, 0.07)]
	for side: float in [-1.0, 1.0]:
		var from := Vector3(reach.x if side < 0.0 else reach.y, height, 0.0)
		# The run sags where nothing holds it any more.
		var end := Vector3(side * GAP / 2.0, height - 0.16, -0.05)
		var middle := from.lerp(end, 0.6) + Vector3(0.0, 0.05, 0.0)
		batch.rod(sheath, RADIUS, from, middle, true)
		batch.rod(sheath, RADIUS, middle, end, true)
		var out := (end - middle).normalized()
		for i in 5:  # The sheath torn into tatters.
			var a := i * TAU / 5.0
			var flare := out * 0.06 + Vector3(0.0, cos(a), sin(a)) * 0.045
			batch.rod(bitten, 0.007, end + Vector3(0.0, cos(a), sin(a)) * RADIUS * 0.8, end + Vector3(0.0, cos(a), sin(a)) * RADIUS + flare)
		for i in 4:  # The cores hanging out of it, bare at the tips.
			var a := i * TAU / 4.0 + side
			var root := end + Vector3(0.0, cos(a), sin(a)) * 0.014
			var tip := root + Vector3(-side * _rng.randf_range(0.05, 0.1), -_rng.randf_range(0.05, 0.14), cos(a) * 0.05)
			batch.rod(MegablockKit.flat(cores[i], 0.5), 0.008, root, tip)
			for k in 3:
				batch.rod(copper, 0.0022, tip, tip + Vector3(_rng.randf_range(-0.03, 0.03), -_rng.randf_range(0.02, 0.05), _rng.randf_range(-0.03, 0.03)))
	# Curls of sheathing gnawed off onto the floor.
	for i in 16:
		var at := Vector3(_rng.randf_range(-0.6, 0.6), 0.012, _rng.randf_range(-0.7, 0.05))
		var turn := Basis(Vector3.UP, _rng.randf() * TAU) * Basis(Vector3.BACK, _rng.randf_range(-0.3, 0.3))
		batch.box(bitten, Vector3(_rng.randf_range(0.03, 0.09), 0.008, 0.016), Transform3D(turn, at), false)
	batch.build(_broken, "Cable", false)
	_sparks = CPUParticles3D.new()
	_sparks.name = "Sparks"
	_sparks.position = Vector3(0.0, height - 0.2, -0.06)
	_sparks.emitting = false
	_sparks.one_shot = true
	_sparks.amount = 26
	_sparks.lifetime = 0.55
	_sparks.explosiveness = 0.92
	_sparks.direction = Vector3(0.0, 0.4, -1.0)
	_sparks.spread = 70.0
	_sparks.initial_velocity_min = 0.8
	_sparks.initial_velocity_max = 3.4
	_sparks.gravity = Vector3(0.0, -9.0, 0.0)
	_sparks.scale_amount_min = 0.5
	_sparks.scale_amount_max = 1.2
	var spark := BoxMesh.new()
	spark.size = Vector3(0.008, 0.008, 0.03)
	spark.material = MegablockKit.glow(Color(1.0, 0.8, 0.45), 7.0)
	_sparks.mesh = spark
	_sparks.local_coords = false
	add_child(_sparks)
	_flash = OmniLight3D.new()
	_flash.name = "Flash"
	_flash.light_color = Color(0.75, 0.88, 1.0)
	_flash.light_energy = 0.0
	_flash.omni_range = 4.0
	_flash.position = Vector3(0.0, height, -0.35)
	add_child(_flash)
	_sound = WorldSounds.emitter(self, -4.0, height, EARSHOT)
	_sound.stream = WorldSounds.takes("wire_spark", 3, 1.12)


## A clean orange length between two brass clips.
func _build_new() -> void:
	var batch := MeshBatch.new()
	var sheath := MegablockKit.flat(SHEATH, 0.6)
	var fresh := MegablockKit.flat(Color(0.95, 0.42, 0.08), 0.45)
	var brass := MegablockKit.metal_panel(Color(0.85, 0.66, 0.3))
	var points: Array[Vector3] = [Vector3(reach.x, height, 0.0), Vector3(-0.5, height - 0.04, -0.02), Vector3(0.0, height - 0.09, -0.03), Vector3(0.5, height - 0.04, -0.02), Vector3(reach.y, height, 0.0)]
	for i in points.size() - 1:
		batch.rod(fresh if i in [1, 2] else sheath, RADIUS * (1.12 if i in [1, 2] else 1.0), points[i], points[i + 1], true)
	for i: int in [1, 3]:
		var along := (points[2] - points[i]).normalized()
		batch.rod(brass, RADIUS * 1.5, points[i] - along * 0.05, points[i] + along * 0.05, true)
	batch.build(self, "NewCable", false)
