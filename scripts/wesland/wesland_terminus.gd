class_name WeslandTerminus
extends Node3D
## The Wesland Working Terminus: an Administratum data centre off the east
## stair's landing, loaded as its own area (AreaLoader). A low lobby with a
## reception desk where the clerk checks labourers in for the shift, a
## security turnstile that only opens once you're checked in, and behind it
## the long pod hall: rows of cramped cubicles, each with a cogitator
## terminal. Free pods run a TerminalShift (menial minigames) that pays
## Imperial Kin. Cogitator banks along the back wall and a supervisor's
## dais watch over it all.
##
## Local layout, in metres, +Z toward the way out:
##   lobby      x -7 .. 7,   z 4 .. 14, ceiling LOBBY_HEIGHT
##   turnstile  x -1.2 .. 1.2 in the wall at z = 4
##   pod hall   x -14 .. 14, z -24 .. 4, ceiling HALL_HEIGHT
## Rebuilt on every visit, so it keeps no state of its own; checking in is
## a DialogueState flag, cleared on each arrival.
##
## Dressed with FurnitureKit (docs/furniture-kit.md) to match the megablock:
## cast concrete over painted steel wainscot, ribbed walls, grime and pipes.

const TITLE := "Wesland Working Terminus"
## Set by the clerk's conversation ("wesland_clerk") when the player checks in.
const CHECKED_IN_FLAG := "wesland_checked_in"
const LOBBY_HEIGHT := 4.2
const HALL_HEIGHT := 4.8
const HALL_HALF := 14.0
const HALL_BACK := -24.0
const DIVIDE_Z := 4.0
const LOBBY_HALF := 7.0
const LOBBY_FRONT := 14.0
const GATE_HALF := 1.2
## Pod grid: column centres either side of the aisle, row centres.
const POD_SIZE := 2.6
const POD_COLUMNS: Array[float] = [3.0, 5.8, 8.6, 11.4]
const POD_ROWS: Array[float] = [0.0, -5.0, -10.0, -15.0]
const PARTITION_HEIGHT := 1.7
## Pods with someone already in them: [column index (negative = west), row].
const WORKERS: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(2, 0), Vector2i(-3, 1), Vector2i(1, 1), Vector2i(4, 1), Vector2i(-2, 2), Vector2i(3, 2), Vector2i(-4, 3), Vector2i(2, 3)]
const SCREEN_GREEN := Color(0.35, 1.0, 0.45)
const SCREEN_AMBER := Color(1.0, 0.65, 0.2)

var _concrete: Material
var _wall: Material
var _steel: Material
var _dark: Material
var _gate: AnimatableBody3D
var _gate_open := false
var _workers: Array[Npc] = []
var _work_timer := 0.0
var _blink: StandardMaterial3D
var _blink_time := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 1701
	DialogueState.clear_flag(CHECKED_IN_FLAG)
	_concrete = MegablockKit.concrete()
	_wall = MegablockKit.concrete()
	_steel = MegablockKit.metal_panel(Color(0.42, 0.42, 0.4))
	_dark = MegablockKit.metal_panel(Color(0.18, 0.18, 0.18))
	_blink = MegablockKit.glow(Color(0.4, 1.0, 0.5), 3.0).duplicate() as StandardMaterial3D
	_build_shell()
	_build_lobby()
	_build_reception()
	_build_gate()
	for row in POD_ROWS.size():
		_build_pod_row(row)
	_build_back_wall()
	_build_lights()
	_add_people()


## Where the player appears: just inside the lobby door, facing in.
func arrival() -> Transform3D:
	return global_transform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1, LOBBY_FRONT - 1.6))


func _process(delta: float) -> void:
	if not _gate_open and DialogueState.has_flag(CHECKED_IN_FLAG):
		_open_gate()
	# Cogitator lights blinking; workers tapping at their keys now and then.
	_blink_time -= delta
	if _blink_time <= 0.0:
		_blink_time = _rng.randf_range(0.08, 0.5)
		_blink.emission_energy_multiplier = _rng.randf_range(0.4, 3.5)
	_work_timer -= delta
	if _work_timer <= 0.0 and not _workers.is_empty():
		_work_timer = _rng.randf_range(1.5, 4.0)
		var worker := _workers[_rng.randi() % _workers.size()]
		if is_instance_valid(worker) and not worker.in_conversation:
			worker.play_action("interact")


# --- Shell ------------------------------------------------------------------

func _build_shell() -> void:
	# Floors, ceilings and outer walls, split into pieces small enough for
	# the web renderer's per-mesh light limit.
	var floor_mat := MegablockKit.concrete_floor()
	var lobby := MeshBatch.new()
	var lobby_depth := LOBBY_FRONT - DIVIDE_Z
	var lobby_mid := DIVIDE_Z + lobby_depth / 2.0
	lobby.box(floor_mat, Vector3(LOBBY_HALF * 2.0, 0.4, lobby_depth), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.2, lobby_mid)))
	lobby.box(_concrete, Vector3(LOBBY_HALF * 2.0, 0.4, lobby_depth), Transform3D(Basis.IDENTITY, Vector3(0.0, LOBBY_HEIGHT + 0.2, lobby_mid)))
	for side: float in [-1.0, 1.0]:
		lobby.box(_wall, Vector3(0.3, LOBBY_HEIGHT, lobby_depth), Transform3D(Basis.IDENTITY, Vector3(side * (LOBBY_HALF + 0.15), LOBBY_HEIGHT / 2.0, lobby_mid)))
	# Front wall with the door out.
	for side: float in [-1.0, 1.0]:
		var span := LOBBY_HALF - 1.2
		lobby.box(_wall, Vector3(span, LOBBY_HEIGHT, 0.3), Transform3D(Basis.IDENTITY, Vector3(side * (1.2 + span / 2.0), LOBBY_HEIGHT / 2.0, LOBBY_FRONT + 0.15)))
	lobby.box(_wall, Vector3(2.4, LOBBY_HEIGHT - 2.6, 0.3), Transform3D(Basis.IDENTITY, Vector3(0.0, 2.6 + (LOBBY_HEIGHT - 2.6) / 2.0, LOBBY_FRONT + 0.15)))
	# The inside of the double doors, shut behind you.
	for side: float in [-1.0, 1.0]:
		lobby.box(MegablockKit.metal_panel(Color(0.32, 0.36, 0.38)), Vector3(1.18, 2.6, 0.1), Transform3D(Basis.IDENTITY, Vector3(side * 0.6, 1.3, LOBBY_FRONT + 0.02)))
	lobby.box(MegablockKit.glow(Color(1.0, 0.3, 0.2), 2.0), Vector3(0.7, 0.18, 0.03), Transform3D(Basis.IDENTITY, Vector3(0.0, 2.85, LOBBY_FRONT - 0.02)), false)
	# Dividing wall between lobby and hall, with the turnstile gap.
	for side: float in [-1.0, 1.0]:
		var span := HALL_HALF - GATE_HALF
		lobby.box(_wall, Vector3(span, HALL_HEIGHT, 0.3), Transform3D(Basis.IDENTITY, Vector3(side * (GATE_HALF + span / 2.0), HALL_HEIGHT / 2.0, DIVIDE_Z)))
	lobby.box(_wall, Vector3(GATE_HALF * 2.0, HALL_HEIGHT - 2.6, 0.3), Transform3D(Basis.IDENTITY, Vector3(0.0, 2.6 + (HALL_HEIGHT - 2.6) / 2.0, DIVIDE_Z)))
	# Painted steel wainscot with a capping rail, and a hazard band.
	var wainscot := FurnitureKit.paint(Color(0.3, 0.36, 0.34))
	for side: float in [-1.0, 1.0]:
		lobby.bevel_box(wainscot, Vector3(0.05, 1.1, lobby_depth), Transform3D(Basis.IDENTITY, Vector3(side * (LOBBY_HALF - 0.02), 0.55, lobby_mid)), 0.01, false)
		lobby.bevel_box(FurnitureKit.gunmetal(), Vector3(0.08, 0.06, lobby_depth), Transform3D(Basis.IDENTITY, Vector3(side * (LOBBY_HALF - 0.04), 1.12, lobby_mid)), 0.015, false)
	for side: float in [-1.0, 1.0]:
		var span := LOBBY_HALF - 1.2
		lobby.bevel_box(wainscot, Vector3(span, 1.1, 0.05), Transform3D(Basis.IDENTITY, Vector3(side * (1.2 + span / 2.0), 0.55, LOBBY_FRONT - 0.02)), 0.01, false)
	lobby.box(MegablockKit.hazard_stripes(), Vector3(GATE_HALF * 2.0 + 0.6, 0.2, 0.34), Transform3D(Basis.IDENTITY, Vector3(0.0, 2.7, DIVIDE_Z)), false)
	lobby.build(self, "LobbyShell")

	# The hall, in strips along Z.
	var strips := 4
	var depth := (DIVIDE_Z - HALL_BACK) / strips
	for i in strips:
		var batch := MeshBatch.new()
		var z := HALL_BACK + depth * (i + 0.5)
		batch.box(floor_mat, Vector3(HALL_HALF * 2.0, 0.4, depth), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.2, z)))
		batch.box(_concrete, Vector3(HALL_HALF * 2.0, 0.4, depth), Transform3D(Basis.IDENTITY, Vector3(0.0, HALL_HEIGHT + 0.2, z)))
		for side: float in [-1.0, 1.0]:
			batch.box(_wall, Vector3(0.3, HALL_HEIGHT, depth), Transform3D(Basis.IDENTITY, Vector3(side * (HALL_HALF + 0.15), HALL_HEIGHT / 2.0, z)))
			batch.box(FurnitureKit.paint(Color(0.3, 0.36, 0.34)), Vector3(0.04, 1.2, depth), Transform3D(Basis.IDENTITY, Vector3(side * (HALL_HALF - 0.02), 0.6, z)), false)
			# Ducts and cable trays along the ceiling.
			batch.box(_steel, Vector3(0.7, 0.5, depth), Transform3D(Basis.IDENTITY, Vector3(side * 7.0, HALL_HEIGHT - 0.35, z)), false)
			batch.box(_dark, Vector3(0.5, 0.08, depth), Transform3D(Basis.IDENTITY, Vector3(side * 1.9, HALL_HEIGHT - 0.6, z)), false)
		# The aisle: a worn strip of floor grating.
		batch.box(MegablockKit.floor_grate(), Vector3(2.4, 0.02, depth), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.011, z)), false)
		batch.build(self, "Hall%d" % i)
	var back := MeshBatch.new()
	back.box(_wall, Vector3(HALL_HALF * 2.0 + 0.6, HALL_HEIGHT, 0.3), Transform3D(Basis.IDENTITY, Vector3(0.0, HALL_HEIGHT / 2.0, HALL_BACK - 0.15)))
	back.build(self, "BackWall")
	_dress_walls()


# --- Lobby ------------------------------------------------------------------

func _build_lobby() -> void:
	var exit := AreaDoor.new()
	exit.name = "Exit"
	exit.label = "Leave the Terminus"
	exit.target = "megablock"
	exit.position = Vector3(0.0, 0.0, LOBBY_FRONT - 0.6)
	exit.size = Vector3(2.4, 2.4, 1.2)
	add_child(exit)
	# Waiting benches along the east wall: cast slabs, a rail to lean on.
	for z: float in [6.5, 9.5]:
		FurnitureKit.bench(self, Vector3(LOBBY_HALF - 0.45, 0.0, z), 90.0, 2.4)
	var batch := MeshBatch.new()
	for z: float in [6.5, 9.5]:
		batch.bevel_box(FurnitureKit.gunmetal(), Vector3(0.06, 0.06, 2.4), Transform3D(Basis.IDENTITY, Vector3(LOBBY_HALF - 0.08, 0.95, z)), 0.012, false)
	# Queue rails toward the desk: bright steel on weighted posts.
	for z: float in [7.4, 10.6]:
		batch.rod(FurnitureKit.bright_metal(), 0.025, Vector3(-3.5, 0.92, z), Vector3(-1.5, 0.92, z))
		for x: float in [-3.5, -1.5]:
			batch.cylinder(FurnitureKit.gunmetal(), 0.035, 0.95, Transform3D(Basis.IDENTITY, Vector3(x, 0.475, z)), false, false, 16)
			batch.cylinder(FurnitureKit.black_iron(), 0.17, 0.05, Transform3D(Basis.IDENTITY, Vector3(x, 0.025, z)), true, false, 20)
			batch.cylinder(FurnitureKit.bright_metal(), 0.045, 0.04, Transform3D(Basis.IDENTITY, Vector3(x, 0.96, z)), true, false, 16)
	batch.build(self, "LobbyFurniture")
	# A potted ration-grass planter each side of the door, a rack of forms.
	FurnitureKit.planter(self, Vector3(-4.2, 0.0, LOBBY_FRONT - 0.5), 180.0, 1.6, false, 11)
	FurnitureKit.planter(self, Vector3(4.2, 0.0, LOBBY_FRONT - 0.5), 180.0, 1.6, false, 12)
	GrimeKit.model(self, "worn_metal_rack", Vector3(LOBBY_HALF - 0.6, 0.0, 4.8), -90.0)
	GrimeKit.model(self, "WetFloorSign_01", Vector3(1.6, 0.0, 11.0), 30.0)
	# Big lettering over the turnstile, and the queue display.
	_sign("WESLAND WORKING TERMINUS", Vector3(0.0, 2.88, DIVIDE_Z + 1.46), 0.0, 44, Color(0.95, 0.78, 0.45))
	_sign("LABOUR IS PRAYER", Vector3(0.0, 3.85, DIVIDE_Z + 1.32), 0.0, 30, Color(0.75, 0.68, 0.55))
	FurnitureKit.wall_screen(self, Vector3(-4.2, 3.0, DIVIDE_Z + 0.15), 0.0, Vector2(1.2, 0.6), SCREEN_AMBER, "NOW SERVING\n0451", 0.0026)
	# The gate's heavy frame, banners of the Terminus either side.
	FurnitureKit.gate_arch(self, Vector3(0.0, 0.0, DIVIDE_Z + 0.75), GATE_HALF * 2.0, 2.6, 0.0, false)
	for side: float in [-1.0, 1.0]:
		FurnitureKit.banner(self, Vector3(side * 3.4, 3.9, DIVIDE_Z + 0.2), 0.0, Color(0.55, 0.2, 0.06), Color(0.9, 0.75, 0.4), 1.0, 2.3, "W")
	_sign("ALL LABOURERS MUST CHECK IN\nBEFORE ENTERING THE POD HALL", Vector3(LOBBY_HALF - 0.03, 2.1, 8.0), -90.0, 32, Color(0.85, 0.8, 0.7))
	_sign("IDLENESS IS THEFT\nFROM THE EMPEROR", Vector3(-LOBBY_HALF + 0.03, 2.9, 12.0), 90.0, 40, Color(0.85, 0.3, 0.2))
	MegablockKit.litter(self, Vector3(2.0, 0.0, 11.0), 3.0, 20, 4401)
	MegablockKit.decal(self, "dirt", Vector3(0.0, 0.0, 12.0), Vector3(3.0, 0.0, 2.2), 0.0)


## The reception desk: a high steel counter on the west side of the lobby,
## a cogitator and a stamp rack on it, the clerk behind.
func _build_reception() -> void:
	var desk := Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-4.2, 0.0, 9.0))
	# A fluted counter, customers on the lobby side (+X).
	FurnitureKit.service_counter(self, desk.origin, 90.0, 4.2, SCREEN_GREEN, Color(0.3, 0.34, 0.32))
	var batch := MeshBatch.new()
	# Returns closing the desk off against the wall.
	for x: float in [-2.1, 2.1]:
		batch.bevel_box(FurnitureKit.cast_concrete(), Vector3(0.3, 1.25, 1.9), desk * Transform3D(Basis.IDENTITY, Vector3(x, 0.625, -0.95)), 0.04)
	# A grille over the counter in a steel frame, with a slot to talk through.
	batch.quad(MegablockKit.railing_mesh(), Vector2(4.2, 1.1), desk * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.2, 0.05)), Color.WHITE, true)
	batch.bevel_box(FurnitureKit.gunmetal(), Vector3(4.4, 0.12, 0.12), desk * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.8, 0.05)), 0.02, false)
	for x: float in [-2.15, -0.7, 0.7, 2.15]:
		batch.bevel_box(FurnitureKit.gunmetal(), Vector3(0.08, 1.2, 0.08), desk * Transform3D(Basis.IDENTITY, Vector3(x, 2.2, 0.05)), 0.015, false)
	batch.add_solid(Vector3(4.2, 1.5, 0.1), desk * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.0, 0.05)))
	# Terminal, stacks of forms, a stamp rack.
	_terminal(batch, desk * Transform3D(Basis(Vector3.UP, PI), Vector3(-1.0, 1.09, -0.2)), SCREEN_GREEN)
	for k in 4:
		batch.bevel_box(MegablockKit.flat(Color(0.85, 0.8, 0.68)), Vector3(0.3, 0.05 + k * 0.03, 0.22), desk * Transform3D(Basis(Vector3.UP, k * 0.3), Vector3(0.6 + k * 0.32, 1.115 + k * 0.015, -0.15)), 0.006, false)
	batch.bevel_box(MegablockKit.metal_panel(Color(0.6, 0.45, 0.2)), Vector3(0.5, 0.2, 0.12), desk * Transform3D(Basis.IDENTITY, Vector3(1.6, 1.19, -0.25)), 0.015, false)
	batch.build(self, "Reception")
	GrimeKit.model(self, "CashRegister_01", desk * Vector3(0.1, 1.09, -0.1), -90.0, 0.7, false)
	# Filing lockers on the wall behind the clerk.
	FurnitureKit.locker_bank(self, Vector3(-LOBBY_HALF + 0.3, 0.0, 9.0), 90.0, 4, Color(0.34, 0.37, 0.33), 1)
	_sign("RECEPTION // CHECK IN HERE", desk.origin + Vector3(0.39, 0.75, 0.0), 90.0, 30, Color(0.95, 0.8, 0.5))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(0.85, 1.0, 0.85)
	lamp.light_energy = 2.2
	lamp.omni_range = 6.0
	lamp.position = Vector3(-4.8, 3.2, 9.0)
	add_child(PracticalLight.make(lamp, PracticalLight.Kind.FLUORESCENT))


## The security turnstile: a steel shutter in the gap through to the hall.
## It rolls up by itself once the clerk has checked the player in.
func _build_gate() -> void:
	_gate = AnimatableBody3D.new()
	_gate.name = "Turnstile"
	_gate.sync_to_physics = false
	_gate.position = Vector3(0.0, 0.0, DIVIDE_Z)
	add_child(_gate)
	var shape := BoxShape3D.new()
	shape.size = Vector3(GATE_HALF * 2.0, 2.6, 0.2)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 1.3
	_gate.add_child(collision)
	var visual := MeshBatch.new()
	visual.box(MegablockKit.metal_panel(Color(0.5, 0.48, 0.42)), Vector3(GATE_HALF * 2.0, 2.6, 0.1), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.3, 0.0)), false)
	for k in 13:
		visual.box(_dark, Vector3(GATE_HALF * 2.0, 0.03, 0.12), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1 + k * 0.2, 0.0)), false)
	visual.box(MegablockKit.hazard_stripes(), Vector3(GATE_HALF * 2.0, 0.2, 0.14), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1, 0.0)), false)
	visual.build(_gate, "Shutter")
	var guard := AreaDoor.new()
	guard.name = "TurnstilePrompt"
	guard.label = "Go through to the pod hall"
	guard.locked_message = "ACCESS DENIED. Labourers must check in at reception."
	guard.position = Vector3(0.0, 0.0, DIVIDE_Z + 0.8)
	guard.size = Vector3(2.4, 2.4, 1.2)
	add_child(guard)
	# A red/green lamp over it.
	var lamp_material := MegablockKit.glow(Color(1.0, 0.15, 0.1), 3.0).duplicate() as StandardMaterial3D
	var lamp := MeshInstance3D.new()
	var lamp_mesh := BoxMesh.new()
	lamp_mesh.size = Vector3(0.3, 0.12, 0.05)
	lamp_mesh.material = lamp_material
	lamp.mesh = lamp_mesh
	lamp.name = "GateLamp"
	lamp.position = Vector3(GATE_HALF + 0.4, 2.3, DIVIDE_Z + 0.18)
	add_child(lamp)


func _open_gate() -> void:
	_gate_open = true
	var prompt := get_node_or_null("TurnstilePrompt")
	if prompt:
		prompt.queue_free()
	var lamp := get_node_or_null("GateLamp") as MeshInstance3D
	if lamp:
		var material := (lamp.mesh as BoxMesh).material as StandardMaterial3D
		material.albedo_color = SCREEN_GREEN
		material.emission = SCREEN_GREEN
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(_gate, "position:y", 2.45, 2.2)


# --- Pod hall -----------------------------------------------------------------

## One row of pods, both sides of the aisle: grey partitions, a desk, a
## chair and a cogitator terminal in each, open toward +Z.
func _build_pod_row(row: int) -> void:
	var batch := MeshBatch.new()
	var cz: float = POD_ROWS[row]
	var half := POD_SIZE / 2.0
	var partition := FurnitureKit.paint(Color(0.62, 0.64, 0.58))
	var desk_top := FurnitureKit.paint(Color(0.45, 0.4, 0.33))
	var frame := FurnitureKit.gunmetal()
	for side: float in [-1.0, 1.0]:
		for c in POD_COLUMNS.size():
			var cx: float = POD_COLUMNS[c] * side
			var index := (c + 1) * int(side)
			# Back partition and the side ones (each pod owns its outer side).
			# Steel-framed partition panels on feet, capped with a rail.
			batch.bevel_box(partition, Vector3(POD_SIZE + 0.2, PARTITION_HEIGHT - 0.08, 0.07), Transform3D(Basis.IDENTITY, Vector3(cx, PARTITION_HEIGHT / 2.0 + 0.04, cz - half)), 0.015)
			batch.bevel_box(frame, Vector3(POD_SIZE + 0.24, 0.06, 0.11), Transform3D(Basis.IDENTITY, Vector3(cx, PARTITION_HEIGHT + 0.02, cz - half)), 0.015, false)
			for x: float in [cx - half, cx + half]:
				batch.bevel_box(partition, Vector3(0.07, PARTITION_HEIGHT - 0.08, POD_SIZE), Transform3D(Basis.IDENTITY, Vector3(x, PARTITION_HEIGHT / 2.0 + 0.04, cz)), 0.015)
				batch.bevel_box(frame, Vector3(0.11, 0.06, POD_SIZE + 0.04), Transform3D(Basis.IDENTITY, Vector3(x, PARTITION_HEIGHT + 0.02, cz)), 0.015, false)
				batch.bevel_box(frame, Vector3(0.11, PARTITION_HEIGHT, 0.09), Transform3D(Basis.IDENTITY, Vector3(x, PARTITION_HEIGHT / 2.0, cz + half)), 0.015, false)
				batch.bevel_box(FurnitureKit.black_iron(), Vector3(0.2, 0.04, 0.3), Transform3D(Basis.IDENTITY, Vector3(x, 0.02, cz + half - 0.2)), 0.008, false)
			# Pod number stencilled on the partition's end.
			var number := (row * POD_COLUMNS.size() * 2) + (c * 2) + (1 if side < 0.0 else 2)
			_sign("POD %02d" % number, Vector3(cx - 0.6, 1.5, cz - half + 0.05), 0.0, 22, Color(0.8, 0.75, 0.6))
			# Desk against the back partition.
			var desk := Transform3D(Basis.IDENTITY, Vector3(cx, 0.0, cz - half + 0.4))
			batch.bevel_box(desk_top, Vector3(1.8, 0.05, 0.7), desk * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.76, 0.0)), 0.015, false)
			batch.bevel_box(frame, Vector3(1.7, 0.08, 0.6), desk * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.69, 0.0)), 0.01, false)
			for x: float in [-0.82, 0.82]:
				batch.bevel_box(frame, Vector3(0.06, 0.66, 0.06), desk * Transform3D(Basis.IDENTITY, Vector3(x, 0.33, 0.22)), 0.01, false)
				batch.bevel_box(frame, Vector3(0.06, 0.66, 0.06), desk * Transform3D(Basis.IDENTITY, Vector3(x, 0.33, -0.22)), 0.01, false)
				batch.bevel_box(frame, Vector3(0.04, 0.04, 0.5), desk * Transform3D(Basis.IDENTITY, Vector3(x, 0.15, 0.0)), 0.006, false)
			# A drawer pedestal under one end.
			batch.bevel_box(frame, Vector3(0.42, 0.6, 0.55), desk * Transform3D(Basis.IDENTITY, Vector3(0.5, 0.36, 0.0)), 0.015, false)
			for d in 3:
				batch.bevel_box(FurnitureKit.bright_metal(), Vector3(0.14, 0.025, 0.02), desk * Transform3D(Basis.IDENTITY, Vector3(0.5, 0.56 - d * 0.18, 0.285)), 0.006, false)
			batch.add_solid(Vector3(1.8, 0.8, 0.7), desk * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.4, 0.0)))
			var occupied := WORKERS.has(Vector2i(index, row))
			var tint := SCREEN_AMBER if (number % 3 == 0) else SCREEN_GREEN
			_terminal(batch, desk * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.79, -0.05)), tint if occupied or number % 2 == 0 else tint.darkened(0.55))
			# Paper, a mug, a pinned notice.
			batch.box(MegablockKit.flat(Color(0.85, 0.8, 0.68)), Vector3(0.28, 0.02, 0.22), desk * Transform3D(Basis(Vector3.UP, 0.3 * side), Vector3(0.6, 0.795, 0.12)), false)
			batch.cylinder(MegablockKit.flat(Color(0.5, 0.45, 0.4)), 0.04, 0.1, desk * Transform3D(Basis.IDENTITY, Vector3(-0.65, 0.84, 0.1)))
			batch.quad(MegablockKit.flat(Color(0.8, 0.75, 0.6)), Vector2(0.3, 0.4), Transform3D(Basis.IDENTITY, Vector3(cx + 0.7, 1.35, cz - half + 0.05)))
			if not occupied:
				# A stool, pushed back (the labourers stand: quota).
				GrimeKit.model(self, "metal_stool_02", Vector3(cx + 0.5, 0.0, cz + 0.45), _rng.randf_range(0.0, 360.0), 1.0, false)
				var terminal := PodTerminal.new()
				terminal.name = "PodTerminal%02d" % number
				terminal.pod_number = number
				terminal.position = Vector3(cx, 0.0, cz - 0.1)
				add_child(terminal)
	batch.build(self, "PodRow%d" % row)


## A chunky cogitator terminal on a desk at `xform` (screen facing +Z):
## beige-grey CRT case, a glowing screen with a few lines of text, keyboard.
func _terminal(batch: MeshBatch, xform: Transform3D, tint: Color) -> void:
	var case_mat := MegablockKit.metal_panel(Color(0.5, 0.48, 0.42))
	batch.bevel_box(case_mat, Vector3(0.55, 0.45, 0.5), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.3, -0.05)), 0.04, false)
	batch.bevel_box(case_mat, Vector3(0.4, 0.08, 0.35), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.04, -0.05)), 0.015, false)
	batch.bevel_box(_dark, Vector3(0.47, 0.37, 0.03), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.31, 0.2)), 0.015, false)
	batch.quad(FurnitureKit.screen(tint), Vector2(0.4, 0.3), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.31, 0.217)))
	for k in 4:
		var w := 0.3 - (k % 3) * 0.07
		batch.box(MegablockKit.glow(tint.lightened(0.4), 3.0), Vector3(w, 0.018, 0.01), xform * Transform3D(Basis.IDENTITY, Vector3(-0.17 + w / 2.0, 0.42 - k * 0.055, 0.222)), false)
	for side: float in [-1.0, 1.0]:
		for k in 4:
			batch.box(_dark, Vector3(0.006, 0.015, 0.25), xform * Transform3D(Basis.IDENTITY, Vector3(side * 0.278, 0.2 + k * 0.05, -0.08)), false)
	batch.bevel_box(_dark, Vector3(0.5, 0.03, 0.18), xform * Transform3D(Basis(Vector3.RIGHT, 0.1), Vector3(0.0, 0.02, 0.38)), 0.008, false)
	for k in 10:
		batch.box(MegablockKit.flat(Color(0.62, 0.58, 0.5), 0.7), Vector3(0.035, 0.012, 0.035), xform * Transform3D(Basis(Vector3.RIGHT, 0.1), Vector3(-0.2 + k * 0.045, 0.04, 0.36)), false)
	# Cables down the back.
	batch.rod(_dark, 0.015, xform * Vector3(0.1, 0.2, -0.3), xform * Vector3(0.15, -0.75, -0.32))


## Cogitator banks along the back wall, blinking, and the supervisor's dais.
func _build_back_wall() -> void:
	var batch := MeshBatch.new()
	var rack := MegablockKit.metal_panel(Color(0.25, 0.27, 0.26))
	for i in 12:
		var x := -HALL_HALF + 1.2 + i * 2.35
		if absf(x) < 2.8:
			continue  # Leave the middle for the dais.
		var base := Vector3(x, 0.0, HALL_BACK + 0.6)
		batch.bevel_box(rack, Vector3(2.1, 3.6, 1.0), Transform3D(Basis.IDENTITY, base + Vector3(0.0, 1.8, 0.0)), 0.04)
		batch.bevel_box(FurnitureKit.black_iron(), Vector3(2.2, 0.12, 1.05), Transform3D(Basis.IDENTITY, base + Vector3(0.0, 0.06, 0.0)), 0.02, false)
		batch.bevel_box(FurnitureKit.gunmetal(), Vector3(2.2, 0.1, 1.05), Transform3D(Basis.IDENTITY, base + Vector3(0.0, 3.6, 0.0)), 0.02, false)
		for r in 8:
			batch.box(_dark, Vector3(1.9, 0.02, 0.02), Transform3D(Basis.IDENTITY, base + Vector3(0.0, 0.4 + r * 0.42, 0.51)), false)
			for b in 5:
				if (i * 7 + r * 3 + b) % 4 == 0:
					batch.box(_blink, Vector3(0.05, 0.05, 0.02), Transform3D(Basis.IDENTITY, base + Vector3(-0.8 + b * 0.12, 0.55 + r * 0.42, 0.51)), false)
				elif (i + r + b) % 5 == 0:
					batch.box(MegablockKit.glow(SCREEN_AMBER, 2.0), Vector3(0.05, 0.05, 0.02), Transform3D(Basis.IDENTITY, base + Vector3(-0.8 + b * 0.12, 0.55 + r * 0.42, 0.51)), false)
		batch.rod(_dark, 0.05, base + Vector3(-0.4, 3.6, 0.0), base + Vector3(-0.4, HALL_HEIGHT, 0.0))
		batch.rod(_dark, 0.04, base + Vector3(0.5, 3.6, 0.2), base + Vector3(0.5, HALL_HEIGHT, 0.2))
	# The supervisor's dais: a raised steel pulpit looking down the aisle.
	var dais := Vector3(0.0, 0.0, HALL_BACK + 2.0)
	batch.bevel_box(FurnitureKit.cast_concrete(), Vector3(4.0, 1.0, 3.0), Transform3D(Basis.IDENTITY, dais + Vector3(0.0, 0.5, 0.0)), 0.06)
	batch.bevel_box(MegablockKit.hazard_stripes(), Vector3(4.02, 0.15, 3.02), Transform3D(Basis.IDENTITY, dais + Vector3(0.0, 0.92, 0.0)), 0.02, false)
	batch.bevel_box(FurnitureKit.cast_concrete(), Vector3(2.6, 1.1, 0.25), Transform3D(Basis.IDENTITY, dais + Vector3(0.0, 1.55, 1.2)), 0.05)
	batch.bevel_box(FurnitureKit.gunmetal(), Vector3(2.7, 0.08, 0.35), Transform3D(Basis.IDENTITY, dais + Vector3(0.0, 2.14, 1.2)), 0.02, false)
	_terminal(batch, Transform3D(Basis(Vector3.UP, PI), dais + Vector3(0.6, 2.1, 1.05)), SCREEN_AMBER)
	batch.build(self, "Cogitators")
	# A huge banner over the dais.
	FurnitureKit.banner(self, Vector3(0.0, 4.6, HALL_BACK + 0.12), 0.0, Color(0.42, 0.06, 0.05), Color(0.85, 0.65, 0.25), 3.6, 3.4)
	_sign("QUOTA IS PIETY", Vector3(0.0, 3.4, HALL_BACK + 0.16), 0.0, 64, Color(0.95, 0.78, 0.45))
	_sign("THE EMPEROR'S LEDGER MUST BALANCE", Vector3(0.0, 2.85, HALL_BACK + 0.16), 0.0, 28, Color(0.85, 0.75, 0.55))
	_sign("ERRORS ARE NOTED ON YOUR RECORD", Vector3(HALL_HALF - 0.03, 3.4, -8.0), -90.0, 44, Color(0.85, 0.3, 0.2))
	_sign("A FULL QUOTA IS A FULL HEART", Vector3(-HALL_HALF + 0.03, 3.4, -8.0), 90.0, 44, Color(0.85, 0.8, 0.65))


func _build_lights() -> void:
	# Long fluorescent tubes over each row, one in four on the blink.
	var tube := MeshBatch.new()
	var lamp_glow := MegablockKit.glow(Color(0.85, 1.0, 0.9), 2.5)
	for row in POD_ROWS.size():
		var cz: float = POD_ROWS[row]
		for side: float in [-1.0, 1.0]:
			var pos := Vector3(side * 7.2, HALL_HEIGHT - 0.7, cz)
			tube.box(_dark, Vector3(5.0, 0.08, 0.3), Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.05, 0.0)), false)
			tube.box(lamp_glow, Vector3(4.8, 0.05, 0.12), Transform3D(Basis.IDENTITY, pos), false)
			tube.rod(_dark, 0.01, pos + Vector3(-2.2, 0.05, 0.0), pos + Vector3(-2.2, 0.7, 0.0))
			tube.rod(_dark, 0.01, pos + Vector3(2.2, 0.05, 0.0), pos + Vector3(2.2, 0.7, 0.0))
			var light := OmniLight3D.new()
			light.light_color = Color(0.82, 0.95, 0.85)
			light.light_energy = 1.5
			light.omni_range = 7.5
			light.position = pos + Vector3(0.0, -0.3, 0.0)
			add_child(PracticalLight.make(light, PracticalLight.Kind.FLUORESCENT if (row + int(side)) % 4 == 0 else PracticalLight.Kind.STEADY))
	tube.build(self, "Tubes", false)
	# The cogitators' green wash on the back wall, and the lobby's light.
	var wash := OmniLight3D.new()
	wash.light_color = Color(0.4, 1.0, 0.55)
	wash.light_energy = 1.2
	wash.omni_range = 9.0
	wash.position = Vector3(0.0, 2.5, HALL_BACK + 3.5)
	add_child(PracticalLight.make(wash, PracticalLight.Kind.STEADY))
	# The lobby: two ceiling panels, and a cold light over the turnstile.
	var panels := MeshBatch.new()
	for x: float in [-3.0, 3.0]:
		var pos := Vector3(x, LOBBY_HEIGHT - 0.05, 10.0)
		panels.box(_dark, Vector3(1.4, 0.08, 1.4), Transform3D(Basis.IDENTITY, pos), false)
		panels.box(MegablockKit.glow(Color(1.0, 0.88, 0.7), 2.2), Vector3(1.2, 0.04, 1.2), Transform3D(Basis.IDENTITY, pos + Vector3(0.0, -0.05, 0.0)), false)
		var lobby := OmniLight3D.new()
		lobby.light_color = Color(1.0, 0.82, 0.6)
		lobby.light_energy = 2.4
		lobby.omni_range = 9.0
		lobby.position = pos + Vector3(0.0, -0.5, 0.0)
		add_child(PracticalLight.make(lobby, PracticalLight.Kind.STEADY))
	panels.build(self, "LobbyPanels", false)
	var gate_light := OmniLight3D.new()
	gate_light.light_color = Color(0.75, 0.9, 1.0)
	gate_light.light_energy = 1.6
	gate_light.omni_range = 6.0
	gate_light.position = Vector3(0.0, 3.4, DIVIDE_Z + 1.2)
	add_child(PracticalLight.make(gate_light, PracticalLight.Kind.FLUORESCENT))


## Concrete ribs down the long walls, pipes and conduit, vents, cameras,
## a junction box and grime, so the Terminus reads as part of the same
## block as the concourse outside.
func _dress_walls() -> void:
	for side: float in [-1.0, 1.0]:
		var rot := -90.0 * side
		for z: float in [1.5, -7.5, -12.5, -17.5, -22.5]:
			FurnitureKit.wall_rib(self, Vector3(side * HALL_HALF, 0.0, z), HALL_HEIGHT, 0.45, rot)
		FurnitureKit.wall_rib(self, Vector3(side * LOBBY_HALF, 0.0, 5.0), LOBBY_HEIGHT, 0.35, rot)
		FurnitureKit.wall_rib(self, Vector3(side * LOBBY_HALF, 0.0, 12.6), LOBBY_HEIGHT, 0.35, rot)
		GrimeKit.pipe_run(self, Vector3(side * (HALL_HALF - 0.18), HALL_HEIGHT - 0.9, DIVIDE_Z - 0.2), Vector3(side * (HALL_HALF - 0.18), HALL_HEIGHT - 0.9, HALL_BACK + 0.2), 0.1)
		GrimeKit.pipe_run(self, Vector3(side * (HALL_HALF - 0.14), HALL_HEIGHT - 1.15, DIVIDE_Z - 0.2), Vector3(side * (HALL_HALF - 0.14), HALL_HEIGHT - 1.15, HALL_BACK + 0.2), 0.05)
		GrimeKit.vent(self, Vector3(side * HALL_HALF, 2.9, -2.5), rot, true, 0.8)
		GrimeKit.vent(self, Vector3(side * HALL_HALF, 2.9, -15.0), rot, false, 0.8)
		GrimeKit.security_camera(self, Vector3(side * (HALL_HALF - 0.05), 3.9, DIVIDE_Z - 0.5), rot + side * 35.0)
		GrimeKit.decal(self, "rust_streak", Vector3(side * (HALL_HALF - 0.01), 3.0, -10.0), Vector2(1.2, 2.4), rot, true)
		GrimeKit.decal(self, "leak", Vector3(side * (LOBBY_HALF - 0.01), 2.8, 6.0), Vector2(1.4, 2.4), rot, true)
	GrimeKit.junction_box(self, Vector3(HALL_HALF - 0.1, 0.0, -20.0), -90.0, 1)
	GrimeKit.cable_run(self, Vector3(-HALL_HALF + 0.3, HALL_HEIGHT - 0.3, -19.5), Vector3(HALL_HALF - 0.3, HALL_HEIGHT - 0.3, -19.5), 0.6, 3)
	GrimeKit.decal(self, "stencil_sector", Vector3(0.0, 1.5, LOBBY_FRONT - 0.03), Vector2(1.6, 1.6), 180.0, true)
	for z: float in [-3.0, -12.0, -20.0]:
		MegablockKit.decal(self, "dirt", Vector3(0.0, 0.0, z), Vector3(2.6, 0.0, 3.5), z * 10.0)
	MegablockKit.decal(self, "oil", Vector3(-0.4, 0.0, 6.5), Vector3(1.6, 0.0, 1.2), 25.0)
	MegablockKit.litter(self, Vector3(0.0, 0.0, -10.0), 9.0, 40, 4402)
	MegablockKit.rubbish_pile(self, Vector3(HALL_HALF - 1.0, 0.0, 2.8), 0.7, 4403)
	GrimeKit.model(self, "tool_cart", Vector3(-HALL_HALF + 0.9, 0.0, 2.6), 90.0)


## A flat sign of text on a wall (local +Z of the rotation faces out).
func _sign(text: String, pos: Vector3, rot_y_deg: float, font_size: int, color: Color, glowing := false) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = font_size
	label.pixel_size = 0.005
	label.modulate = color
	label.outline_size = 0
	label.shaded = not glowing
	label.double_sided = false
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = pos
	label.rotation_degrees.y = rot_y_deg
	add_child(label)


# --- People -------------------------------------------------------------------

func _add_people() -> void:
	var clerk := _person({
		"id": "wesland_clerk", "name": "Clerk Vashti", "role": "Reception clerk", "dialogue": "wesland_clerk",
		"idle": "Idle_Hands_Behind",
		"face": {"seed": 63, "age": 0.7},
		"look": {
			"outfit": ["toigo_male_suit_3", "shoes03"],
			"top": Color(0.55, 0.58, 0.55), "legs": Color(0.45, 0.47, 0.45), "hair": Color(0.6, 0.58, 0.55),
			"height": 0.95, "build": 0.9, "gear": [["goggles", Color(0.3, 0.3, 0.28)]],
		},
		"voice": {"pitch": 150.0, "vowels": "eiu", "rasp": 0.15, "rate": 1.25},
	}, Vector3(-5.4, 0.0, 9.0), Vector3(0.0, 1.6, 9.0))
	clerk.anchored = true
	var supervisor := _person({
		"id": "wesland_overseer", "name": "Overseer Grell-Moth", "role": "Pod overseer", "dialogue": "",
		"idle": "Idle_Hands_Behind",
		"face": {"seed": 88, "age": 0.8},
		"look": {
			"outfit": ["donitz_monk_robe", "shoes03"],
			"top": Color(0.35, 0.33, 0.32), "height": 1.05, "build": 1.1,
			"gear": [["respirator", Color(0.25, 0.25, 0.25)]],
		},
		"voice": {"pitch": 85.0, "vowels": "ou", "rasp": 0.4, "rate": 0.8},
	}, Vector3(-0.6, 1.0, HALL_BACK + 2.2), Vector3(0.0, 1.6, 0.0))
	supervisor.anchored = true
	var suits: Array[String] = ["male_casualsuit01", "male_casualsuit03", "male_casualsuit05", "male_worksuit01"]
	var greys: Array[Color] = [Color(0.6, 0.62, 0.6), Color(0.5, 0.5, 0.55), Color(0.65, 0.6, 0.52), Color(0.45, 0.48, 0.45)]
	for i in WORKERS.size():
		var pod := WORKERS[i]
		var cx: float = POD_COLUMNS[absi(pod.x) - 1] * signf(pod.x)
		var cz: float = POD_ROWS[pod.y]
		var worker := _person({
			"id": "wesland_worker_%d" % i, "name": "Labourer", "role": "Pod labourer", "faction": "heights_dwellers", "dialogue": "",
			"face": {"seed": 300 + i * 7}, "idle": "Idle",
			"look": {
				"outfit": [suits[i % suits.size()], "shoes02" if i % 2 == 0 else "toigo_ankle_boots_male"],
				"top": greys[i % greys.size()], "legs": greys[(i + 1) % greys.size()],
				"height": _rng.randf_range(0.92, 1.03), "build": _rng.randf_range(0.88, 1.05),
				"bald": i % 3 == 0,
			},
			"voice": {"pitch": _rng.randf_range(90.0, 170.0), "vowels": "aeiou", "rate": 1.0},
		}, Vector3(cx, 0.0, cz - POD_SIZE / 2.0 + 1.15), Vector3(cx, 1.1, cz - POD_SIZE))
		_workers.append(worker)


## Adds an Npc standing at `pos` looking toward `face` (both local).
func _person(spec: Dictionary, pos: Vector3, face: Vector3) -> Npc:
	var npc := Npc.new()
	npc.name = String(spec["id"]).to_pascal_case()
	npc.npc_id = spec["id"]
	npc.display_name = spec["name"]
	npc.role = spec["role"]
	npc.faction = spec.get("faction", "wesland")
	npc.dialogue_id = spec.get("dialogue", "")
	npc.idle = spec.get("idle", "")
	npc.voice = spec.get("voice", {})
	var look: Dictionary = spec["look"]
	look["face"] = NpcCast.face_for(spec.get("face", {}))
	npc.look = look
	npc.anchored = true
	npc.position = pos
	add_child(npc)
	var to_face := face - pos
	npc.model.rotation.y = atan2(-to_face.x, -to_face.z)
	npc.face(to_global(face))
	return npc
