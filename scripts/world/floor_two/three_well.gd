class_name ThreeWell
extends Node3D
## The two flights between Floor 2 and Floor 3, up the left, round a half
## landing and back up the right, and what the Kings have put in the way on
## them. The one stair for everything that shows it: FloorThreeStair stands it
## behind the gate on Floor 2, KingsFront under the hole in Floor 3, and
## StairClimb films the walk up it.
##
## In the south side's frame, local y 0 Floor 2.

const LOW_X := Vector2(-2.6, -0.6)
const HIGH_X := Vector2(-0.4, 1.6)
const SIDES := Vector2(-2.7, 1.7)
const FOOT_Z := 25.8
const STEPS := 12
const RISE := 1.0 / 6.0
const TREAD := 0.3
const LANDING_Z := FOOT_Z + STEPS * TREAD
const BACK_Z := 31.4
const LANDING_Y := STEPS * RISE
const TOP_Y := LANDING_Y * 2.0
## The hole it needs in Floor 3 (x, z).
const HOLE := Rect2(SIDES.x, FOOT_Z, SIDES.y - SIDES.x, BACK_Z - FOOT_Z)
const PARAPET := 0.92

## With the Kings who sit on it. Nobody can see them from Floor 2.
var manned := false
## Closes off the bottom, where Floor 2 isn't there to be seen.
var foot: MeshInstance3D


func _ready() -> void:
	_flights()
	_defences()
	if manned:
		_garrison()


func _flights() -> void:
	var batch := MeshBatch.new()
	var concrete := MegablockKit.concrete()
	var slab := MegablockKit.concrete_floor()
	var black := FurnitureKit.black_iron()
	var wide := LOW_X.y - LOW_X.x
	for k in STEPS:
		var top := RISE * (k + 1)
		var z := FOOT_Z + TREAD * (k + 0.5)
		batch.box_at(slab, Vector3(wide, top, TREAD), Vector3(-1.6, top / 2.0, z), false)
		batch.box_at(black, Vector3(wide, 0.03, 0.04), Vector3(-1.6, top - 0.012, z - TREAD * 0.44), false)
		top += LANDING_Y
		z = LANDING_Z - TREAD * (k + 0.5)
		batch.box_at(slab, Vector3(wide, top, TREAD), Vector3(0.6, top / 2.0, z), false)
		batch.box_at(black, Vector3(wide, 0.03, 0.04), Vector3(0.6, top - 0.012, z + TREAD * 0.44), false)
	var middle := (SIDES.x + SIDES.y) / 2.0
	batch.box_at(slab, Vector3(SIDES.y - SIDES.x, 0.3, BACK_Z - LANDING_Z), Vector3(middle, LANDING_Y - 0.15, (LANDING_Z + BACK_Z) / 2.0), false)
	# Up the outsides to Floor 3 and a parapet over that; between the flights,
	# as high as the hand rail of the upper one.
	var deep := BACK_Z - FOOT_Z
	var tall := TOP_Y + PARAPET
	for x: float in [SIDES.x - 0.08, SIDES.y + 0.08]:
		batch.box_at(concrete, Vector3(0.16, tall, deep), Vector3(x, tall / 2.0, FOOT_Z + deep / 2.0), false)
		batch.box_at(MegablockKit.rusted_metal(), Vector3(0.22, 0.05, deep), Vector3(x, tall + 0.02, FOOT_Z + deep / 2.0), false)
	batch.box_at(concrete, Vector3(SIDES.y - SIDES.x, TOP_Y, 0.06), Vector3(middle, TOP_Y / 2.0, BACK_Z - 0.03), false)
	var between := PackedVector2Array([Vector2(FOOT_Z, 0.0), Vector2(LANDING_Z, 0.0), Vector2(LANDING_Z, LANDING_Y + PARAPET), Vector2(FOOT_Z, tall)])
	batch.prism(concrete, between, 0.2, Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(-0.5, 0.0, 0.0)), false)
	batch.box_at(concrete, Vector3(LOW_X.y - SIDES.x + 0.2, PARAPET + 0.3, 0.16), Vector3((SIDES.x + LOW_X.y) / 2.0, TOP_Y + (PARAPET - 0.3) / 2.0, FOOT_Z + 0.08), false)
	for s: float in [LOW_X.x + 0.09, HIGH_X.y - 0.09]:
		var up := s < 0.0
		batch.rod(MegablockKit.rusted_metal(), 0.03, Vector3(s, (0.0 if up else TOP_Y) + 0.92, FOOT_Z + 0.1), Vector3(s, LANDING_Y + 0.92, LANDING_Z))
	batch.build(self, "Flights", false)
	var dark := MeshBatch.new()
	dark.box_at(MegablockKit.flat(Color(0.012, 0.011, 0.012)), Vector3(LOW_X.y - LOW_X.x, TOP_Y - 0.2, 0.04), Vector3(-1.6, TOP_Y / 2.0 - 0.1, FOOT_Z - 0.03), false)
	foot = dark.build(self, "Foot", false)
	foot.visible = false
	for spot: Array in [[Vector3(-1.7, LANDING_Y + 1.9, 30.3), Color(1.0, 0.52, 0.28), 1.5, 5.0, PracticalLight.Kind.FLUORESCENT], [Vector3(-1.6, 2.4, 26.9), Color(1.0, 0.24, 0.14), 1.3, 4.0, PracticalLight.Kind.STEADY]]:
		var light := OmniLight3D.new()
		light.light_color = spot[1]
		light.light_energy = spot[2]
		light.omni_range = spot[3]
		light.position = spot[0]
		add_child(PracticalLight.make(light, spot[4]))
	GrimeKit.cage_lamp(self, Vector3(-1.7, LANDING_Y + 2.2, BACK_Z - 0.35), Color(1.0, 0.52, 0.28))


func _defences() -> void:
	var batch := MeshBatch.new()
	# Bags by turns on either side, so nobody runs up it.
	for bags: Array in [[4, LOW_X.y - 0.75, LOW_X.y - 0.05], [9, LOW_X.x + 0.05, LOW_X.x + 0.8]]:
		var step: int = bags[0]
		BrutalistKit.sandbags(batch, Vector3(bags[1], RISE * step, FOOT_Z + TREAD * step - 0.1), Vector3(bags[2], RISE * step, FOOT_Z + TREAD * step - 0.1), 4, false)
	BrutalistKit.sandbags(batch, Vector3(HIGH_X.x + 0.05, LANDING_Y + RISE * 6, LANDING_Z - TREAD * 6 + 0.1), Vector3(HIGH_X.x + 0.75, LANDING_Y + RISE * 6, LANDING_Z - TREAD * 6 + 0.1), 4, false)
	# The gun post on the landing, looking down the first flight.
	BrutalistKit.sandbags(batch, Vector3(0.0, LANDING_Y, 30.5), Vector3(1.6, LANDING_Y, 30.5), 4, false)
	for k in 5:
		batch.box(MegablockKit.metal_panel([Color(0.4, 0.3, 0.24), Color(0.3, 0.32, 0.32), Color(0.45, 0.4, 0.3)][k % 3]), Vector3(0.74, 1.4 + 0.25 * ((k * 5) % 3), 0.05), Transform3D(Basis.from_euler(Vector3(0.1, 0.0, 0.07 * ((k * 2) % 3 - 1))), Vector3(-2.2 + k * 0.72, LANDING_Y + 0.8, BACK_Z - 0.2)), false)
	# String and tins, at the height of a shin.
	for line: Array in [[LOW_X, RISE * 7, FOOT_Z + TREAD * 7], [HIGH_X, LANDING_Y + RISE * 9, LANDING_Z - TREAD * 9]]:
		var across: Vector2 = line[0]
		var y: float = line[1] + 0.22
		batch.rod(FurnitureKit.black_iron(), 0.005, Vector3(across.x, y, line[2]), Vector3(across.y, y + 0.04, line[2]))
		for n in 3:
			batch.cylinder(MegablockKit.flat(Color(0.6, 0.58, 0.52), 0.4, 0.8), 0.035, 0.1, Transform3D(Basis(Vector3.BACK, 0.2 * (n - 1)), Vector3(across.x + 0.4 + n * 0.55, y - 0.06, line[2])), true, false, 9)
	# What's come down the steps.
	var rng := RandomNumberGenerator.new()
	rng.seed = 303
	for k in 40:
		var low := k % 2 == 0
		var step := rng.randi_range(0, STEPS - 1)
		var s := Vector3(rng.randf_range(0.05, 0.24), rng.randf_range(0.04, 0.13), rng.randf_range(0.05, 0.2))
		var at := Vector3(rng.randf_range(LOW_X.x, LOW_X.y), RISE * (step + 1), FOOT_Z + TREAD * (step + 0.5)) if low else Vector3(rng.randf_range(HIGH_X.x, HIGH_X.y), LANDING_Y + RISE * (step + 1), LANDING_Z - TREAD * (step + 0.5))
		batch.box(MegablockKit.concrete(), s, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))), at + Vector3.UP * s.y * 0.4), false)
	for x: float in [LOW_X.y - 0.02, HIGH_X.x + 0.02]:
		for k in 3:
			var z := FOOT_Z + 0.9 + k * 0.95
			var floor_at := (z - FOOT_Z) / TREAD * RISE if x < -0.5 else TOP_Y - (z - FOOT_Z) / TREAD * RISE
			var high := floor_at + 1.0 if x < -0.5 else floor_at + 0.45
			WarDamage.on_wall(batch, WarDamage.HOLES[k], Vector3(x, high, z), Vector3(signf(x + 0.5), 0.0, 0.0), Vector2(0.75, 0.75))
	batch.build(self, "Defences", false)
	for mark: Array in [
		["war_nine", Vector3(LOW_X.x - 0.085, LANDING_Y + 1.35, 30.4), 1.7, 90.0], ["kings_crown", Vector3(HIGH_X.y + 0.085, LANDING_Y + 1.5, 28.7), 1.3, -90.0],
		["war_blood_hand", Vector3(LOW_X.y - 0.015, 2.3, 28.2), 0.34, -90.0], ["scorch", Vector3(0.9, LANDING_Y + 1.3, BACK_Z - 0.07), 1.8, 180.0],
	]:
		var size := RoomGrid.painted_size(mark[0], mark[2]) if mark[0] != "scorch" else Vector2(mark[2], mark[2])
		MegablockKit.wall_decal(self, mark[0], mark[1], size, mark[3])


func _garrison() -> void:
	king(self, Vector3(0.95, LANDING_Y, 30.98), 30.0, 3, "slam_gun", true)
	king(self, Vector3(-2.2, LANDING_Y, 30.75), -20.0, 6, "", false)


## Everything solid about it, for whoever's stood on the floor `up` metres
## above Floor 2: walls for people, but nothing for the camera to catch on.
func block(up: float, from_z: float) -> void:
	var body := StaticBody3D.new()
	body.name = "Block"
	body.collision_layer = ThirdFloor.RAIL_LAYER
	body.collision_mask = 0
	var shape := BoxShape3D.new()
	shape.size = Vector3(SIDES.y - SIDES.x + 0.32, 3.0, BACK_Z - from_z)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3((SIDES.x + SIDES.y) / 2.0, up + 1.5, (from_z + BACK_Z) / 2.0)
	body.add_child(collision)
	add_child(body)


## One of the Kings minding the stair, stood for looks. `turn` 0 faces -Z, down the bottom flight.
static func king(parent: Node3D, pos: Vector3, turn: float, k: int, gun: String, down: bool) -> CharacterModel:
	var model := CharacterModel.new()
	model.model_path = Npc.MODEL_PATH
	model.extra_clips_path = Npc.CLIPS_PATH
	model.position = pos
	parent.add_child(model)
	var body := {"height": 1.05, "build": 1.2, "face": NpcCast.face_for({"seed": 7200 + k * 9, "race": BoyzLook.RACES[k % 3], "age": 0.3 + 0.06 * (k % 4)})}
	NpcLook.apply(model, KingsLook.guard(k, body) if gun == "" else KingsLook.gym(k, body))
	model.use_clip("idle", "Idle_Tough" if k % 2 == 0 else "Idle_Arms_Crossed")
	model.scatter_phase()
	model.rotation_degrees.y = turn
	if down:
		model.play_action("crouch")
	var skeleton := model.get_skeleton()
	if gun == "" or skeleton == null:
		return model
	var hand := BoneAttachment3D.new()
	hand.bone_name = "hand_r"
	skeleton.add_child(hand)
	var held := Weapons.make_model(gun)
	held.transform = Weapons.grip_in_hand(skeleton, "r", 0.0)
	hand.add_child(held)
	var arms := GunArms.new()
	if arms.setup(skeleton):
		skeleton.add_child(arms)
		skeleton.move_child(arms, 0)
		arms.take(Guns.DEFS[gun])
		arms.hold = 1.0
		arms.aim = Vector3.FORWARD
	else:
		arms.free()
	for side: String in ["r", "l"] if float(Guns.DEFS[gun]["stock"]) > 0.0 else ["r"]:
		var fingers := GripModifier.new()
		skeleton.add_child(fingers)
		fingers.setup(skeleton, side)
	return model
