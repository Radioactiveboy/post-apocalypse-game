class_name MoramiAirlock
extends Node3D
## The glass box you pass through to get into the Morami pharmacy: two pairs
## of sliding doors that are never both open, and a scanner between them.
## Walk up and the outer pair opens; step in and it shuts behind you, a bar of
## jade light runs down you and, if you're not holding a weapon, the inner
## pair lets you through. Holding one, the light goes red and the inner doors
## stay shut until you put it away or walk out again.
##
## Coming out there's no scan. `shop_open` false (curfew) keeps the outer
## doors shut from the concourse, never from inside.
##
## The node sits on the floor at the front line, centred on the door, with
## the concourse toward -Z.

signal passed

enum State { IDLE, SCANNING, CLEAR, DENIED, LEAVING }

const HALF_WIDTH := 1.5
const HEIGHT := 2.75
const OUTER_Z := 0.2
const INNER_Z := 3.0
const LEAF := 1.2
const DOOR_TIME := 0.45
const SCAN_TIME := 1.9
## How near a pair of doors you must be for it to notice you.
const REACH := 1.7
## Collision the camera ignores but the player doesn't (Player.ENEMY_LAYER):
## the glass inside, so the camera isn't squeezed in here with you.
const GLASS_LAYER := 2

var shop_open := true
## Held open for the guard, going in or out at curfew.
var hold_open := false
var state := State.IDLE

var _player: Node3D
## True when they last stood inside the shop, so they're on their way out.
var _from_inside := false
var _scan := 0.0
var _outer: Array[AnimatableBody3D] = []
var _inner: Array[AnimatableBody3D] = []
## How far open each pair is, 0 to 1.
var _outer_open := 0.0
var _inner_open := 0.0
var _outer_wanted := false
var _inner_wanted := false
var _beam: Node3D
var _beam_material: ShaderMaterial
var _light: OmniLight3D
var _readout: Label3D
var _notice: Label3D
var _sound: AudioStreamPlayer3D
var _door_sound: AudioStreamPlayer3D


func _ready() -> void:
	_build()
	_outer = _doors(OUTER_Z, 1)
	_inner = _doors(INNER_Z, GLASS_LAYER)
	_show("PLEASE STEP IN", MoramiKit.JADE)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
		if _player == null:
			return
	var at := to_local(_player.global_position)
	var in_line := absf(at.x) < HALF_WIDTH + 0.1 and absf(at.y) < 2.0
	var boxed := in_line and at.z > OUTER_Z + 0.2 and at.z < INNER_Z - 0.2
	_outer_wanted = false
	_inner_wanted = false
	if in_line and at.z <= OUTER_Z + 0.2 and at.z > OUTER_Z - REACH:
		_from_inside = false
		_outer_wanted = shop_open
		_set_state(State.IDLE)
	elif in_line and at.z >= INNER_Z - 0.2 and at.z < INNER_Z + REACH:
		_from_inside = true
		_inner_wanted = true
		_set_state(State.CLEAR)
	elif boxed:
		_in_the_box(at, delta)
	else:
		_set_state(State.IDLE)
	if hold_open:
		_outer_wanted = true
		_inner_wanted = true
	_outer_open = _slide(_outer, _outer_open, _outer_wanted, at, OUTER_Z, delta)
	_inner_open = _slide(_inner, _inner_open, _inner_wanted, at, INNER_Z, delta)
	_animate_beam()


func _in_the_box(at: Vector3, delta: float) -> void:
	if _from_inside:
		# On the way out: nothing to check, but never both pairs at once.
		_set_state(State.LEAVING)
		_outer_wanted = _inner_open < 0.05
		return
	match state:
		State.IDLE, State.LEAVING:
			# Shut the street out first.
			if _outer_open <= 0.0 and at.z > OUTER_Z + 0.6:
				_scan = 0.0
				_set_state(State.SCANNING)
		State.SCANNING:
			_scan += delta
			if _scan >= SCAN_TIME:
				_set_state(State.DENIED if armed(_player) else State.CLEAR)
		State.CLEAR:
			_inner_wanted = _outer_open <= 0.0
		State.DENIED:
			_outer_wanted = true
			if not armed(_player):
				_outer_wanted = false
				if _outer_open <= 0.0:
					_scan = 0.0
					_set_state(State.SCANNING)


## Whether they've a weapon in their hand. One in the backpack is their own
## business, and the scanner's log's.
static func armed(player: Node) -> bool:
	var equipment: Equipment = player.get("equipment")
	return equipment != null and equipment.get_item("weapon") != ""


func _set_state(next: State) -> void:
	if next == state:
		return
	state = next
	match state:
		State.IDLE:
			_show("PLEASE STEP IN" if shop_open else "CLOSED FOR CURFEW", MoramiKit.JADE)
		State.SCANNING:
			_show("PLEASE STAND STILL", MoramiKit.JADE)
			_play("morami_scan")
		State.CLEAR:
			_show("WELCOME TO MORAMI", MoramiKit.JADE)
			if not _from_inside:
				_play("morami_clear")
				passed.emit()
		State.DENIED:
			_show("WEAPON DETECTED", MoramiKit.WARN)
			_play("morami_denied")
			if _player.has_signal("message"):
				_player.emit_signal("message", "Morami scanner: \"Weapon in hand. Kindly put it away.\"")
		State.LEAVING:
			_show("LIVE LONG. SPEND WELL.", MoramiKit.JADE)


## Shut for curfew, or open again (MoramiPharmacy).
func set_shop_open(open: bool) -> void:
	shop_open = open
	if state == State.IDLE:
		_show("PLEASE STEP IN" if open else "CLOSED FOR CURFEW", MoramiKit.JADE)


func _show(text: String, color: Color) -> void:
	_readout.text = text
	_readout.modulate = color
	_notice.text = "OPEN" if shop_open else "CLOSED"
	_light.light_color = color.lerp(Color.WHITE, 0.5) if color == MoramiKit.JADE else color
	_beam_material.set_shader_parameter("tint", color)


func _animate_beam() -> void:
	_beam.visible = state == State.SCANNING
	if _beam.visible:
		# Down and back up again.
		var t := clampf(_scan / SCAN_TIME, 0.0, 1.0)
		_beam.position.y = lerpf(0.08, 2.3, 0.5 + 0.5 * cos(t * TAU))
		if is_instance_valid(_player):
			_beam.position.z = to_local(_player.global_position).z


# --- Doors ----------------------------------------------------------------------

## Eases a pair towards open or shut; never shuts on someone in the way.
func _slide(leaves: Array[AnimatableBody3D], open: float, wanted: bool, at: Vector3, door_z: float, delta: float) -> float:
	if not wanted and open > 0.0 and absf(at.x) < HALF_WIDTH and absf(at.z - door_z) < 0.6:
		wanted = true
	var target := 1.0 if wanted else 0.0
	if open == target:
		return open
	if open == 0.0 or open == 1.0:
		_door_sound.position.z = door_z
		_door_sound.play()
	open = move_toward(open, target, delta / DOOR_TIME)
	var eased := smoothstep(0.0, 1.0, open)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		leaves[i].position.x = side * (LEAF / 2.0 + eased * (LEAF - 0.06))
	return open


func _doors(z: float, layer: int) -> Array[AnimatableBody3D]:
	var leaves: Array[AnimatableBody3D] = []
	for side: float in [-1.0, 1.0]:
		var body := AnimatableBody3D.new()
		body.name = "Door"
		body.sync_to_physics = false
		body.collision_layer = layer
		body.collision_mask = 0
		body.position = Vector3(side * LEAF / 2.0, 0.0, z)
		var shape := BoxShape3D.new()
		shape.size = Vector3(LEAF, HEIGHT, 0.08)
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position.y = HEIGHT / 2.0
		body.add_child(collision)
		add_child(body, true)
		var batch := MeshBatch.new()
		batch.box(MoramiKit.glass(Color(0.55, 0.85, 0.8, 0.16)), Vector3(LEAF - 0.02, HEIGHT - 0.08, 0.03), _at(0.0, HEIGHT / 2.0, 0.0), false)
		batch.box(MoramiKit.lacquer(), Vector3(LEAF, 0.1, 0.06), _at(0.0, 0.05, 0.0), false)
		batch.box(MoramiKit.lacquer(), Vector3(LEAF, 0.06, 0.06), _at(0.0, HEIGHT - 0.03, 0.0), false)
		# A gold pull and a jade edge where the leaves meet.
		batch.box(MoramiKit.gold(), Vector3(0.03, 0.9, 0.09), _at(-side * (LEAF / 2.0 - 0.12), 1.15, 0.0), false)
		batch.box(MoramiKit.jade(1.6), Vector3(0.012, HEIGHT - 0.2, 0.034), _at(-side * (LEAF / 2.0 - 0.006), HEIGHT / 2.0, 0.0), false)
		batch.build(body, "Leaf", false)
		leaves.append(body)
	return leaves


# --- The box -----------------------------------------------------------------------

func _build() -> void:
	var batch := MeshBatch.new()
	var glass := MoramiKit.glass()
	var depth := INNER_Z - 0.4
	var mid := 0.4 + depth / 2.0
	var side_body := StaticBody3D.new()
	side_body.name = "Glass"
	side_body.collision_layer = GLASS_LAYER
	side_body.collision_mask = 0
	add_child(side_body)
	for side: float in [-1.0, 1.0]:
		var x := side * HALF_WIDTH
		batch.box(glass, Vector3(0.04, HEIGHT - 0.1, depth), _at(x, HEIGHT / 2.0 + 0.05, mid), false)
		batch.box(MoramiKit.lacquer(), Vector3(0.1, 0.1, depth), _at(x, 0.05, mid), false)
		batch.box(MoramiKit.gold(), Vector3(0.05, 0.02, depth), _at(x, 1.1, mid), false)
		# Emitters up the sides, that the beam runs between.
		for z: float in [0.95, 2.35]:
			batch.box(MoramiKit.porcelain(), Vector3(0.12, HEIGHT, 0.14), _at(x, HEIGHT / 2.0, z), false)
			batch.box(MoramiKit.jade(1.8), Vector3(0.014, HEIGHT - 0.3, 0.03), _at(x - side * 0.062, HEIGHT / 2.0, z), false)
		# Glass either side of the inner doors, out to the box's corners, then
		# posts.
		batch.box(MoramiKit.lacquer(), Vector3(0.14, HEIGHT + 0.1, 0.16), _at(x, HEIGHT / 2.0, INNER_Z), false)
		batch.box(glass, Vector3(HALF_WIDTH - LEAF, HEIGHT, 0.04), _at(side * (HALF_WIDTH + LEAF) / 2.0, HEIGHT / 2.0, INNER_Z + 0.05), false)
		_wall(side_body, Vector3(0.08, HEIGHT, depth), Vector3(x, HEIGHT / 2.0, mid))
		_wall(side_body, Vector3(HALF_WIDTH - LEAF, HEIGHT, 0.08), Vector3(side * (HALF_WIDTH + LEAF) / 2.0, HEIGHT / 2.0, INNER_Z))
	# A lid with a lit ceiling, and a black lintel over the inner doors.
	batch.box(MoramiKit.porcelain(), Vector3(HALF_WIDTH * 2.0 + 0.2, 0.12, depth + 0.1), _at(0.0, HEIGHT + 0.1, mid), false)
	batch.box(MoramiKit.light_panel(1.2), Vector3(HALF_WIDTH * 1.5, 0.02, depth - 0.7), _at(0.0, HEIGHT + 0.035, mid), false)
	batch.box(MoramiKit.lacquer(), Vector3(HALF_WIDTH * 2.0 + 0.2, 0.34, 0.12), _at(0.0, HEIGHT + 0.2, INNER_Z), false)
	# A dais of black glass to stand on, with a jade edge.
	batch.box(MoramiKit.jade(1.4), Vector3(1.56, 0.02, 1.26), _at(0.0, 0.012, 1.65), false)
	batch.box(MoramiKit.lacquer(), Vector3(1.5, 0.024, 1.2), _at(0.0, 0.014, 1.65), false)
	batch.build(self, "Box", false)
	_readout = MoramiKit.label(self, "", Vector3(0.0, HEIGHT + 0.2, INNER_Z - 0.07), 180.0, 0.11, MoramiKit.JADE, 600)
	_notice = MoramiKit.label(self, "OPEN", Vector3(0.0, HEIGHT + 0.17, -0.06), 180.0, 0.12, MoramiKit.JADE, 600)

	_beam = Node3D.new()
	_beam.name = "Beam"
	_beam.visible = false
	add_child(_beam)
	_beam_material = (MegablockKit.holo_material(MoramiKit.JADE, 0.9).duplicate()) as ShaderMaterial
	_beam_material.set_shader_parameter("flat_fill", 1.0)
	var sheet := MeshBatch.new()
	sheet.quad(_beam_material, Vector2(HALF_WIDTH * 2.0 - 0.1, 1.3), Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO), Color.WHITE, true)
	for z: float in [-0.65, 0.65]:
		sheet.quad(_beam_material, Vector2(HALF_WIDTH * 2.0 - 0.1, 0.03), _at(0.0, 0.0, z), Color.WHITE, true)
	sheet.build(_beam, "Sheet", false)

	_light = OmniLight3D.new()
	_light.light_energy = 1.1
	_light.omni_range = 4.0
	_light.position = Vector3(0.0, 2.3, 1.6)
	add_child(_light)
	_sound = WorldSounds.emitter(self, -8.0, 2.2, 14.0)
	_sound.position.z = 1.7
	_door_sound = WorldSounds.emitter(self, -9.0, 1.2, 18.0)
	_door_sound.stream = WorldSounds.one("morami_door")


func _wall(body: StaticBody3D, size: Vector3, pos: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = pos
	body.add_child(collision)


func _play(sound: String) -> void:
	_sound.stream = WorldSounds.one(sound)
	_sound.play()


static func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))
