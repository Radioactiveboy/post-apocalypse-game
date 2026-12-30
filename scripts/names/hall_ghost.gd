class_name HallGhost
extends Node3D
## The projector in the middle of the Hall of Names: an iron drum with a ring
## of lenses, and whoever's being played standing over it in light. When
## nobody's asked for anyone it plays somebody who's paid up, now and then, to
## show it still can. Stand it on the floor; the recording faces its +Z.

const TOP := 0.42
const STAY := 9.0
const FADE := 0.7
## It only bothers with somebody near enough to see.
const SEEN_FROM := 16.0
const IDLE_EVERY := Vector2(7.0, 16.0)
## Making somebody takes long enough to feel, so it only ever plays a few on its
## own account, and keeps everybody it's made up to `KEEP`.
const REGULARS := 3
const KEEP := 6

## Who's up, or -1.
var who := -1

var _figure: CharacterModel
## Everybody made so far, hidden when they're not up: person to [CharacterModel, their materials].
var _made: Dictionary[int, Array] = {}
var _regulars: Array[int] = []
var _materials: Array[ShaderMaterial] = []
var _light: OmniLight3D
var _left := 0.0
var _shown := 0.0
var _rest := 4.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	for i in REGULARS:
		_regulars.append(_rng.randi() % HallFaces.BRANNICK)
	var batch := MeshBatch.new()
	var iron := FukuGrime.dirty(Color(0.1, 0.09, 0.085), 0.55)
	var rust := FukuGrime.dirty(Color(0.2, 0.09, 0.045), 0.85)
	batch.lathe(iron, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.86, 0.0), Vector2(0.86, 0.1), Vector2(0.74, 0.14), Vector2(0.68, 0.32), Vector2(0.76, 0.36), Vector2(0.76, TOP), Vector2(0.6, TOP), Vector2(0.56, 0.36), Vector2(0.0, 0.36)]), Transform3D.IDENTITY, 24)
	batch.add_solid(Vector3(1.4, TOP, 1.4), Transform3D(Basis.IDENTITY, Vector3(0.0, TOP / 2.0, 0.0)))
	for i in 12:
		var way := Basis(Vector3.UP, TAU * i / 12.0)
		batch.bevel_box(rust, Vector3(0.13, 0.1, 0.12), Transform3D(way, way * Vector3(0.0, 0.33, 0.7)), 0.015, false)
		# Two of the lenses have gone.
		batch.cylinder(MegablockKit.glow(HallKit.GHOST, 1.8) if not i in [3, 8] else MegablockKit.flat(Color(0.02, 0.03, 0.03), 0.2), 0.035, 0.02, Transform3D(way, way * Vector3(0.0, TOP + 0.005, 0.66)), true, false, 10)
	batch.cylinder(MegablockKit.glow(HallKit.GHOST, 0.5), 0.5, 0.012, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.37, 0.0)), true, false, 24)
	batch.build(self, "Projector")
	_light = HallKit.lamp(self, "GhostLight", Vector3(0.0, 1.7, 0.35), HallKit.GHOST, 1.5, 5.0, PracticalLight.Kind.NEON)
	_light.visible = false


## Somebody stands up and says `line`. Returns false if they're already up.
func play(person: int, line := "", stay := STAY) -> bool:
	if who == person and _left > FADE:
		return false
	_clear()
	who = person
	_left = stay
	if not _made.has(person):
		_make(person)
	_figure = _made[person][0]
	_materials = _made[person][1]
	_figure.process_mode = Node.PROCESS_MODE_INHERIT
	_figure.visible = true
	_light.visible = true
	_shown = 0.0
	_apply()
	HallKit.play(self, "ghost", Vector3(0.0, 1.6, 0.0), -7.0)
	if line != "":
		OverheardLines.hear(self, line, stay - 1.5)
	return true


func _make(person: int) -> void:
	for other: int in _made.keys():
		if _made.size() < KEEP:
			break
		if not other in _regulars:
			(_made[other][0] as Node).queue_free()
			_made.erase(other)
	var figure := HallFaces.person(self, person)
	figure.position.y = TOP
	var materials: Array[ShaderMaterial] = []
	for node in figure.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in part.mesh.get_surface_count() if part.mesh else 0:
			var light := HallKit.ghostly(part.get_active_material(i))
			part.set_surface_override_material(i, light)
			materials.append(light)
	_made[person] = [figure, materials]


func stop() -> void:
	_left = minf(_left, FADE)


func nameplate_info() -> Dictionary:
	return {"title": NamesLines.name_of(who), "faction": ""}


func _process(delta: float) -> void:
	if who < 0:
		_rest -= delta
		if _rest <= 0.0:
			_rest = _rng.randf_range(IDLE_EVERY.x, IDLE_EVERY.y)
			var player := get_tree().get_first_node_in_group("player") as Node3D
			if player and player.global_position.distance_to(global_position) < SEEN_FROM:
				play(_regulars[_rng.randi() % REGULARS], "", 7.0)
		return
	_left -= delta
	if _left <= 0.0:
		_clear()
		return
	_shown = move_toward(_shown, clampf(_left / FADE, 0.0, 1.0), delta / FADE)
	_apply()


func _apply() -> void:
	for material in _materials:
		material.set_shader_parameter("shown", _shown)


func _clear() -> void:
	if _figure:
		_figure.visible = false
		_figure.process_mode = Node.PROCESS_MODE_DISABLED
		_figure = null
	_materials = []
	who = -1
	_light.visible = false
