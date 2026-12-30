class_name LiftRide
extends RideStage
## A ride in Lift 2, as RideScreen films it: from the back of the car, over
## Yone Kuramoto's shoulder, with the shaft wall and the landings going by the
## gate and the dial over it coming round. The car stands still and the shaft
## runs past, and the landing you've asked for stops level with the floor.

const STOREY := 4.4
const CAR := Vector3(2.9, 2.6, 2.6)
const SHAFT_Z := -1.75
## The part of the ride spent getting going, and stopping.
const EASE := 0.24

## From and to, in floors.
var floors := Vector2(0.0, 1.0)

var _shaft: Node3D
var _needle: Node3D
var _glow: OmniLight3D
var _gate: Node3D


func _build() -> void:
	environment.background_color = Color(0.01, 0.009, 0.008)
	environment.ambient_light_color = Color(0.8, 0.62, 0.45)
	environment.ambient_light_energy = 0.35
	environment.fog_enabled = false
	_build_car()
	_shaft = Node3D.new()
	add_child(_shaft)
	var low := int(minf(floors.x, floors.y)) - 1
	var high := int(maxf(floors.x, floors.y)) + 2
	for floor_number in range(low, high + 1):
		_build_storey(floor_number)
	_glow = lamp(self, Vector3(0.0, 1.8, SHAFT_Z - 0.9), Color(1.0, 0.7, 0.4), 3.0, 5.0)
	pin(self)


func _film(along: float, _delta: float) -> void:
	# Away gently, and in gently.
	var part := clampf((along - 0.06) / 0.84, 0.0, 1.0)
	var run := smoothstep(0.0, 1.0, part)
	var at := lerpf(floors.x, floors.y, run)
	rough = 0.25 + 1.1 * sin(PI * part)
	_shaft.position.y = -at * STOREY
	_needle.rotation.z = lerpf(1.4, -1.4, at / 47.0 * 5.0) + _rattle(1.0).x
	# Whichever landing's nearest throws its light in.
	var off := (at - roundf(at)) * STOREY
	_glow.light_energy = 4.0 * exp(-off * off * 0.7)
	_glow.position.y = 1.8 - off
	_gate.position.x = 1.5 * smoothstep(0.93, 1.0, along)
	camera.fov = 66.0
	camera.position = Vector3(lerpf(0.75, 0.35, along), 1.72, 1.05) + _rattle(0.5)
	camera.look_at(Vector3(lerpf(-0.25, 0.0, along), lerpf(1.75, 1.55, along), -1.6) + _rattle(0.8))


func _build_car() -> void:
	var batch := MeshBatch.new()
	var wood := BoozerKit.wood(Color(0.34, 0.2, 0.15), 0.6)
	var brass := LiftKit.brass()
	var half := CAR / 2.0
	batch.box_at(BoozerKit.tiles(Color(0.34, 0.09, 0.07), 0.3), Vector3(CAR.x, 0.1, CAR.z), Vector3(0.0, -0.05, 0.0), false)
	batch.box_at(LiftKit.cream(), Vector3(CAR.x, 0.1, CAR.z), Vector3(0.0, CAR.y + 0.05, 0.0), false)
	batch.box_at(wood, Vector3(CAR.x, CAR.y, 0.08), Vector3(0.0, half.y, half.z), false)
	for s: float in [-1.0, 1.0]:
		batch.box_at(wood, Vector3(0.08, CAR.y, CAR.z), Vector3(s * half.x, half.y, 0.0), false)
		batch.box_at(brass, Vector3(0.04, 0.05, CAR.z), Vector3(s * (half.x - 0.05), 1.3, 0.0), false)
		batch.rod(brass, 0.022, Vector3(s * (half.x - 0.12), 0.95, -1.1), Vector3(s * (half.x - 0.12), 0.95, 1.1), true)
		for z: float in [-0.65, 0.65]:
			batch.bevel_box(BoozerKit.wood(Color(0.26, 0.16, 0.12), 0.6), Vector3(0.05, 0.9, 1.0), Transform3D(Basis.IDENTITY, Vector3(s * (half.x - 0.05), 1.85, z)), 0.02, false)
		batch.bevel_box(LiftKit.green(), Vector3(0.24, CAR.y, 0.12), Transform3D(Basis.IDENTITY, Vector3(s * (half.x - 0.1), half.y, -half.z)), 0.02, false)
	batch.bevel_box(LiftKit.green(), Vector3(CAR.x, 0.5, 0.12), Transform3D(Basis.IDENTITY, Vector3(0.0, CAR.y - 0.25, -half.z)), 0.02, false)
	# The dial over the gate, and a paper charm hung off it.
	var middle := Transform3D(Basis.IDENTITY, Vector3(0.0, CAR.y - 0.44, -half.z + 0.07))
	var fan := PackedVector2Array([Vector2(-0.4, 0.0)])
	for i in 17:
		fan.append(Vector2(-cos(PI * i / 16.0), sin(PI * i / 16.0)) * 0.4)
	batch.prism(brass, fan, 0.02, middle, false)
	var inner := PackedVector2Array()
	for point in fan:
		inner.append(point * 0.9 + Vector2(0.0, 0.01))
	batch.prism(MegablockKit.glow(Color(1.0, 0.8, 0.5), 0.5), inner, 0.03, middle, false)
	for i in 11:
		var a := lerpf(1.4, -1.4, i / 10.0)
		batch.box(MegablockKit.flat(LiftKit.INK), Vector3(0.01, 0.06, 0.004), middle * Transform3D(Basis(Vector3.BACK, a), Vector3(-sin(a), cos(a), 0.0) * 0.31 + Vector3(0.0, 0.0, 0.017)), false)
	batch.box_at(FurnitureKit.cloth(Color(0.55, 0.08, 0.06)), Vector3(0.09, 0.16, 0.01), Vector3(0.72, CAR.y - 0.62, -half.z + 0.09), false)
	# The attendant's lever, and the buttons nobody else is allowed to touch.
	batch.bevel_box(brass, Vector3(0.05, 0.9, 0.42), Transform3D(Basis.IDENTITY, Vector3(-half.x + 0.08, 1.35, -0.7)), 0.015, false)
	for i in 24:
		batch.cylinder(MegablockKit.glow(LiftKit.LAMP, 2.5) if i in [0, 1, 2] else MegablockKit.flat(Color(0.7, 0.66, 0.54), 0.4), 0.018, 0.02, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(-half.x + 0.115, 1.0 + (i / 4) * 0.085, -0.82 + (i % 4) * 0.08)), true, false, 10)
	batch.cylinder(MegablockKit.glow(Color(1.0, 0.82, 0.55), 3.0), 0.3, 0.04, Transform3D(Basis.IDENTITY, Vector3(0.0, CAR.y - 0.02, 0.0)), true, false, 24)
	batch.build(self, "Car", false)
	# Every one of the block's gangs has ridden in it with a marker pen.
	MegablockKit.wall_decal(self, "graffiti_3", Vector3(-half.x + 0.082, 1.95, 0.55), Vector2(1.1, 0.7), 90.0)
	MegablockKit.wall_decal(self, "kings_scrawl_1", Vector3(half.x - 0.082, 1.8, -0.3), Vector2(1.0, 0.7), -90.0)
	MegablockKit.wall_decal(self, "leak", Vector3(half.x - 0.045, 1.9, -0.0), Vector2(0.9, 1.4), -90.0)
	MegablockKit.decal(self, "dirt", Vector3(0.1, 0.003, 0.0), Vector3(2.4, 0.0, 2.0), 30.0)
	LiftKit.lettering(self, "上へ参ります" if floors.y > floors.x else "下へ参ります", Vector3(0.92, CAR.y - 0.27, -half.z + 0.075), 0.0, 0.11, LiftKit.CREAM, false, true)
	_needle = Node3D.new()
	_needle.transform = middle * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.02))
	add_child(_needle)
	var hand_on := MeshBatch.new()
	hand_on.box_at(LiftKit.vermilion(), Vector3(0.016, 0.3, 0.005), Vector3(0.0, 0.14, 0.0), false)
	hand_on.build(_needle, "Hand", false)
	_gate = Node3D.new()
	add_child(_gate)
	var gate := MeshBatch.new()
	for k in 8:
		var x := -1.3 + k * 0.325
		for y: float in [0.05, 0.75, 1.45]:
			gate.rod(brass, 0.009, Vector3(x, y, -half.z), Vector3(x + 0.325, y + 0.7, -half.z))
			gate.rod(brass, 0.009, Vector3(x + 0.325, y, -half.z), Vector3(x, y + 0.7, -half.z))
	gate.build(_gate, "Gate", false)
	lamp(self, Vector3(0.0, 2.2, 0.1), Color(1.0, 0.78, 0.5), 1.9, 4.5)
	var yone := CharacterModel.new()
	yone.model_path = Npc.MODEL_PATH
	yone.extra_clips_path = Npc.CLIPS_PATH
	yone.position = Vector3(-0.72, 0.0, -0.62)
	yone.rotation_degrees.y = 100.0
	add_child(yone)
	NpcLook.apply(yone, LiftWorks.keeper_look())
	yone.use_clip("idle", "Idle_Hands_Behind")


## The inside of a landing's doors, with its number, and the wall up to the next.
func _build_storey(number: int) -> void:
	var root := Node3D.new()
	root.position.y = number * STOREY
	_shaft.add_child(root)
	var batch := MeshBatch.new()
	var wall := MegablockKit.concrete()
	var steel := LiftKit.green()
	batch.box_at(wall, Vector3(4.4, STOREY - 2.5, 0.3), Vector3(0.0, (STOREY + 2.5) / 2.0, SHAFT_Z), false)
	for s: float in [-1.0, 1.0]:
		batch.box_at(wall, Vector3(1.0, 2.5, 0.3), Vector3(s * 1.7, 1.25, SHAFT_Z), false)
		batch.rod(FurnitureKit.bright_metal(), 0.04, Vector3(s * 1.45, 0.0, SHAFT_Z + 0.25), Vector3(s * 1.45, STOREY, SHAFT_Z + 0.25))
	batch.box_at(MegablockKit.hazard_stripes(), Vector3(2.5, 0.14, 0.34), Vector3(0.0, -0.05, SHAFT_Z), false)
	for y: float in [2.62, STOREY - 0.2]:
		batch.box_at(MegablockKit.rusted_metal(), Vector3(4.4, 0.12, 0.42), Vector3(0.0, y, SHAFT_Z), false)
	for i in 3:
		batch.rod(GrimeMaterials.rubber(), 0.025, Vector3(1.15 + i * 0.07, 2.6, SHAFT_Z + 0.19), Vector3(1.15 + i * 0.07, STOREY, SHAFT_Z + 0.19))
	var open := number in [0, 1, 2]
	if open:
		# Somewhere to get out: a lit wall across a gallery.
		batch.box_at(wall, Vector3(6.0, 3.4, 0.2), Vector3(0.0, 1.4, SHAFT_Z - 3.0), false)
		batch.box_at(MegablockKit.concrete_floor(), Vector3(6.0, 0.1, 3.0), Vector3(0.0, -0.06, SHAFT_Z - 1.5), false)
		batch.box_at(MegablockKit.glow(LiftKit.LAMP, 3.0), Vector3(1.4, 0.08, 0.1), Vector3(0.0, 2.4, SHAFT_Z - 2.8), false)
		batch.box_at(LiftKit.vermilion(), Vector3(6.0, 0.9, 0.03), Vector3(0.0, 0.45, SHAFT_Z - 2.88), false)
	else:
		for s: float in [-1.0, 1.0]:
			batch.box_at(steel, Vector3(1.17, 2.5, 0.08), Vector3(s * 0.6, 1.25, SHAFT_Z - 0.05), false)
	batch.build(root, "Storey", false)
	var words := "G" if number == 0 else str(number)
	if number >= 0:
		LiftKit.lettering(root, "%d階" % number if number > 0 else "地階", Vector3(-0.55, 3.45, SHAFT_Z + 0.16), 0.0, 0.62, LiftKit.CREAM)
		LiftKit.caption(root, words, Vector3(0.75, 3.45, SHAFT_Z + 0.16), 0.0, 0.5, LiftKit.VERMILION)
