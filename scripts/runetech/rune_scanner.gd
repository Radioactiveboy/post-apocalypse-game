class_name RuneScanner
extends Node3D
## The arch just inside RuneTech's door. Everyone who walks through it is
## scanned: green for nothing to declare, amber if they're armed, which here
## is only a matter of record, and red if they're barred. The node sits on
## the floor in the middle of the arch, facing the way in (+Z).

## Somebody's walked through, on the way in: is it armed?
signal scanned(armed: bool)

const WIDTH := 1.7
const HEIGHT := 2.45
const DEEP := 0.5
const HOLD := 4.0

## Set by RuneTech: this one isn't welcome.
var barred := false

var _strips: Array[MeshInstance3D] = []
var _label: Label3D
var _beep: AudioStreamPlayer3D
var _light: OmniLight3D
var _left := 0.0
var _player: Node3D
var _was_z := 0.0


func _ready() -> void:
	var batch := MeshBatch.new()
	for side: float in [-1.0, 1.0]:
		batch.bevel_box(RuneKit.shell(), Vector3(0.16, HEIGHT, DEEP), Transform3D(Basis.IDENTITY, Vector3(side * (WIDTH / 2.0 + 0.08), HEIGHT / 2.0, 0.0)), 0.02)
	batch.bevel_box(RuneKit.shell(), Vector3(WIDTH + 0.32, 0.34, DEEP), Transform3D(Basis.IDENTITY, Vector3(0.0, HEIGHT + 0.17, 0.0)), 0.02, false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(WIDTH, 0.012, 0.1), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.012, -DEEP / 2.0)), false)
	batch.box(MegablockKit.floor_grate(), Vector3(WIDTH, 0.012, DEEP - 0.1), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.01, 0.05)), false)
	batch.build(self, "Arch")
	for side: float in [-1.0, 1.0]:
		for z: float in [-DEEP / 2.0 - 0.006, DEEP / 2.0 + 0.006]:
			_strips.append(_strip(Vector3(0.045, HEIGHT - 0.3, 0.012), Vector3(side * (WIDTH / 2.0 + 0.08), HEIGHT / 2.0, z)))
	_label = BoozerKit.lettering(self, "", Vector3(0.0, HEIGHT + 0.17, -DEEP / 2.0 - 0.012), 180.0, 0.13, RuneKit.LIME)
	_light = OmniLight3D.new()
	_light.omni_range = 2.6
	_light.light_energy = 0.7
	_light.light_specular = 0.1
	_light.position = Vector3(0.0, HEIGHT - 0.3, 0.0)
	add_child(_light)
	_beep = WorldSounds.emitter(self, -8.0, 2.0, 16.0)
	_beep.stream = GunSounds.clatter("dry")
	_show("WELCOME, CUSTOMER", RuneKit.LIME)


func _strip(size: Vector3, at: Vector3) -> MeshInstance3D:
	var strip := MeshInstance3D.new()
	var bar := BoxMesh.new()
	bar.size = size
	strip.mesh = bar
	strip.position = at
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(strip)
	return strip


func _process(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			_show("WELCOME, CUSTOMER", RuneKit.LIME)
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
		return
	var at := to_local(_player.global_position)
	var through := absf(at.x) < WIDTH / 2.0 + 0.1 and absf(at.y) < 1.5 and _was_z < 0.0 and at.z >= 0.0 and at.z < 1.0
	_was_z = at.z
	if through:
		scan(_player)


func scan(who: Node3D) -> void:
	var equipment := who.get("equipment") as Equipment
	var armed := equipment != null and equipment.get_item("weapon") != ""
	_left = HOLD
	if barred:
		_show("ACCOUNT SUSPENDED", RuneKit.RED)
	elif armed:
		_show("1 WEAPON. NICE.", RuneKit.AMBER)
	else:
		_show("UNARMED? WE CAN HELP", RuneKit.LIME)
	_beep.pitch_scale = 0.6 if barred else 1.0
	_beep.play()
	scanned.emit(armed)


func _show(words: String, color: Color) -> void:
	_label.text = words
	_label.modulate = color
	_light.light_color = color
	for strip in _strips:
		strip.material_override = MegablockKit.glow(color, 2.0)
