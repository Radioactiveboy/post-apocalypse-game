class_name CompanyOutlet
extends Node3D
## The Dagbore company outlet: a stores room of its own behind the Employment
## Centre, across the service corridor from the Centre's back door, where Orrin
## Pell (NpcCast, post "outlet") sells tools, kit and work clothes (Traders,
## "dagbore"). What he'll sell you goes by the shifts you've been paid for and
## your standing with Dagbore, which finishing shifts raises
## (DagboreLabour.credit_shift). The lamps over the counter show how far up you
## are.
##
## It fits out the back room between BackOfHouse's middle DIVIDERS. The
## Centre adds it, turned round: here the back wall is z 0, the customers
## stand at +Z and the door's at the far end. Two dummies wear the clothes, a
## hand's and a foreman's, dressed by GearVisuals.

const TRADER := DagboreLabour.OUTLET
const GROUP := "company_outlet"
## In the Centre's space: the room's far wall, the corridor wall's face, and
## the middle of the door.
const BACK_Z := BackOfHouse.ROW_END - 0.3 - Megablock.SHOP_FRONT
const FRONT_Z := Megablock.OUTER - Megablock.SHOP_FRONT
const DOOR_X := -4.6
## Half the room's width, and how far back it goes.
const ROOM := Vector2(5.85, BackOfHouse.ROOM_HALF_DEPTH * 2.0)
const HEIGHT := 4.2
const COUNTER_Z := 2.5
const COUNTER_DEPTH := 0.5
const COUNTER_TOP := 0.98
## Half the gap in the mesh over the counter.
const HATCH := 2.0
const SIGN_Y := 3.2
const PAPER := Color(0.8, 0.74, 0.6)
## To one side of the tools, so they can be seen.
const KEEPER_AT := Vector3(-0.35, 0.0, 1.75)
const HAND := {"torso": "dagbore_jacket", "legs": "dagbore_trousers", "feet": "pit_boots", "hands": "work_gloves"}
const FOREMAN := {"torso": "foreman_coat", "legs": "dagbore_trousers", "feet": "pit_boots", "hands": "foundry_gauntlets"}
## The lamps: what each is called and the standing that lights it.
const LAMPS: Array = [["HAND", -14], ["LIKED", 15], ["TRUSTED", 40], ["HONOURED", 75]]
## Flags for the conversation (OutletLines), kept in step with your standing.
const FLAGS := {"dagbore_liked": 15, "dagbore_trusted": 40, "dagbore_honoured": 75}
const FLAG_BARRED := "dagbore_barred"
const FLAG_WORKED := "dagbore_worked"

var _lamps: Array[MeshInstance3D] = []
var _relations: Relations
var _clad: Material
var _dark: Material


static func find(tree: SceneTree) -> CompanyOutlet:
	return tree.get_first_node_in_group(GROUP) as CompanyOutlet if tree else null


func _ready() -> void:
	add_to_group(GROUP)
	_clad = MegablockKit.metal_panel(EmploymentCentre.STEEL)
	_dark = MegablockKit.flat(Color(0.075, 0.07, 0.066), 0.45, 0.3)
	_build_room()
	_build_counter()
	_build_stores()
	_build_counter_goods()
	_build_floor()
	_build_signs()
	_build_lights()
	_bind.call_deferred()


## Once the player and the clock are surely in the tree.
func _bind() -> void:
	var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP)
	if player:
		_relations = player.get("relations") as Relations
		_relations.changed.connect(func(id: String) -> void:
			if id == DagboreLabour.FACTION:
				show_standing())
	show_standing()
	var clock := HiveClock.find(get_tree())
	if clock:
		clock.curfew_changed.connect(func(curfew: bool) -> void:
			if not curfew:
				restock())


## Lights the lamps, and sets what Pell goes by when you talk.
func show_standing() -> void:
	var standing := _relations.standing(DagboreLabour.FACTION) if _relations else 0
	for i in _lamps.size():
		_lamps[i].material_override = MegablockKit.glow(DagboreEmblem.EMBER, 3.2) if standing >= int(LAMPS[i][1]) else MegablockKit.flat(Color(0.12, 0.09, 0.07), 0.3)
	for id: String in FLAGS:
		_set_flag(id, standing >= int(FLAGS[id]))
	_set_flag(FLAG_BARRED, Traders.is_barred(TRADER, _relations))
	_set_flag(FLAG_WORKED, DagboreLabour.shifts_worked() > 0)


func _set_flag(id: String, on: bool) -> void:
	if on:
		DialogueState.set_flag(id)
	else:
		DialogueState.clear_flag(id)


## A crate comes up from stores while the lights are out.
func restock() -> void:
	var stock := Traders.stock(TRADER)
	var usual: Dictionary = Traders.DEFS[TRADER]["stock"]
	for id: String in usual:
		if int(stock.get(id, 0)) >= 0:
			stock[id] = maxi(int(stock.get(id, 0)), int(usual[id]))


# --- The room ------------------------------------------------------------------

## Four bare walls and a floor are BackOfHouse's and Megablock's: this is the
## ceiling, and Dagbore's steel and bronze round them.
func _build_room() -> void:
	var batch := MeshBatch.new()
	var mid := ROOM.y / 2.0
	batch.box(MegablockKit.concrete(), Vector3(ROOM.x * 2.0, 0.3, ROOM.y), _at(0.0, HEIGHT + 0.15, mid), false)
	batch.box(MegablockKit.flat(Color(0.20, 0.185, 0.17), 0.32, 0.15), Vector3(ROOM.x * 2.0, 0.02, ROOM.y), _at(0.0, 0.005, mid), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(BackOfHouse.DOOR_WIDTH, 0.03, 0.6), _at(-DOOR_X, 0.015, ROOM.y + 0.3), false)
	for x: float in [-3.9, 0.0, 3.9]:
		batch.box(DagboreEmblem.dark_bronze(), Vector3(0.04, 0.02, ROOM.y - COUNTER_Z), _at(x, 0.008, (ROOM.y + COUNTER_Z) / 2.0), false)
	# Wainscot along both sides and the front, but for the door.
	for side: float in [-1.0, 1.0]:
		batch.box(_clad, Vector3(0.04, 0.95, ROOM.y), _at(side * (ROOM.x - 0.02), 0.475, mid), false)
		batch.box(DagboreEmblem.bronze(), Vector3(0.07, 0.05, ROOM.y), _at(side * (ROOM.x - 0.03), 0.97, mid), false)
		for z: float in [0.25, 3.0, 5.5, ROOM.y - 0.2]:
			batch.box(MegablockKit.concrete(), Vector3(0.24, HEIGHT, 0.36), _at(side * (ROOM.x - 0.12), HEIGHT / 2.0, z), false)
	var jamb := -DOOR_X - BackOfHouse.DOOR_WIDTH / 2.0 - 0.1
	batch.box(_clad, Vector3(jamb + ROOM.x, 0.95, 0.04), _at((jamb - ROOM.x) / 2.0, 0.475, ROOM.y - 0.02), false)
	batch.box(DagboreEmblem.bronze(), Vector3(jamb + ROOM.x, 0.05, 0.07), _at((jamb - ROOM.x) / 2.0, 0.97, ROOM.y - 0.03), false)
	for z: float in [3.0, 5.5]:
		batch.box(MegablockKit.concrete(), Vector3(ROOM.x * 2.0, 0.3, 0.36), _at(0.0, HEIGHT - 0.15, z), false)
	# Light troughs, over the counter and over the floor.
	for z: float in [1.5, 4.3, 6.7]:
		for x: float in [-2.9, 2.9]:
			batch.box(_dark, Vector3(2.4, 0.1, 0.34), _at(x, HEIGHT - 0.1, z), false)
			batch.box(MegablockKit.glow(Color(1.0, 0.80, 0.55), 3.0), Vector3(2.3, 0.03, 0.22), _at(x, HEIGHT - 0.16, z), false)
	# The sign out in the corridor, clear of the pipes along its wall.
	var out := ROOM.y + 0.6
	batch.bevel_box(_dark, Vector3(3.0, 0.62, 0.12), _at(-DOOR_X, 3.05, out + 0.72), 0.02, false)
	for y: float in [2.72, 3.38]:
		batch.box(DagboreEmblem.bronze(), Vector3(3.06, 0.04, 0.16), _at(-DOOR_X, y, out + 0.72), false)
	for x: float in [-1.3, 1.3]:
		batch.rod(_dark, 0.025, Vector3(-DOOR_X + x, 3.3, out), Vector3(-DOOR_X + x, 3.3, out + 0.7))
	batch.build(self, "Room")
	FurnitureKit.bench(self, Vector3(-1.8, 0.0, ROOM.y - 0.45), 180.0, 2.0)
	MegablockKit.crate(self, Vector3(-5.0, 0.0, ROOM.y - 0.75), 8.0)
	GrimeKit.security_camera(self, Vector3(-ROOM.x + 0.3, 3.7, ROOM.y - 0.3), 135.0)


## Right across the room: a hatch in the middle, steel mesh either side of it,
## and the lamps over it.
func _build_counter() -> void:
	var batch := MeshBatch.new()
	var width := ROOM.x * 2.0
	var front := COUNTER_Z + COUNTER_DEPTH / 2.0
	batch.box(_clad, Vector3(width, COUNTER_TOP, COUNTER_DEPTH), _at(0.0, COUNTER_TOP / 2.0, COUNTER_Z))
	batch.bevel_box(DagboreEmblem.dark_bronze(), Vector3(width, 0.07, COUNTER_DEPTH + 0.14), _at(0.0, COUNTER_TOP + 0.03, COUNTER_Z), 0.02, false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(width, 0.12, 0.012), _at(0.0, 0.1, front + 0.008), false)
	var ribs := 22
	for i in ribs:
		batch.box(DagboreEmblem.bronze() if i % 4 == 0 else DagboreEmblem.dark_bronze(), Vector3(0.04, 0.68, 0.04), _at(-ROOM.x + width * (i + 0.5) / ribs, 0.54, front + 0.01), false)
	for side: float in [-1.0, 1.0]:
		var length := ROOM.x - HATCH
		var mid := side * (HATCH + length / 2.0)
		batch.box(DagboreEmblem.dark_bronze(), Vector3(0.12, HEIGHT, 0.12), _at(side * HATCH, HEIGHT / 2.0, COUNTER_Z), false)
		batch.box(DagboreEmblem.dark_bronze(), Vector3(length, 0.06, 0.06), _at(mid, 2.5, COUNTER_Z), false)
		for i in 16:
			var x := side * (HATCH + length * (i + 0.5) / 16.0)
			batch.rod(DagboreEmblem.dark_bronze(), 0.011, Vector3(x, COUNTER_TOP, COUNTER_Z), Vector3(x, HEIGHT, COUNTER_Z))
		batch.add_solid(Vector3(length, HEIGHT, 0.1), _at(mid, HEIGHT / 2.0, COUNTER_Z))
	# The board over the hatch.
	batch.bevel_box(_dark, Vector3(HATCH * 2.0, 0.72, 0.14), _at(0.0, SIGN_Y, COUNTER_Z), 0.02, false)
	for y: float in [SIGN_Y - 0.38, SIGN_Y + 0.38]:
		batch.box(DagboreEmblem.bronze(), Vector3(HATCH * 2.0, 0.04, 0.18), _at(0.0, y, COUNTER_Z), false)
	batch.build(self, "Counter")
	for i in LAMPS.size():
		var lamp := MeshInstance3D.new()
		lamp.name = "Lamp" + String(LAMPS[i][0]).capitalize()
		var bulb := BoxMesh.new()
		bulb.size = Vector3(0.72, 0.05, 0.03)
		lamp.mesh = bulb
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp.position = Vector3(_lamp_x(i), SIGN_Y - 0.27, COUNTER_Z + 0.09)
		add_child(lamp)
		_lamps.append(lamp)


## Left to right, as you face the counter.
func _lamp_x(i: int) -> float:
	return -1.41 + i * 0.94


## Behind the counter: the tool board, and the racks either side of it.
func _build_stores() -> void:
	var batch := MeshBatch.new()
	batch.box(_dark, Vector3(3.0, 1.5, 0.04), _at(0.0, 1.95, 0.05), false)
	for y: float in [1.2, 2.7]:
		batch.box(DagboreEmblem.dark_bronze(), Vector3(3.08, 0.05, 0.08), _at(0.0, y, 0.05), false)
	batch.box(_clad, Vector3(3.0, 0.9, 0.4), _at(0.0, 0.45, 0.22))
	batch.box(DagboreEmblem.dark_bronze(), Vector3(3.06, 0.04, 0.46), _at(0.0, 0.92, 0.23), false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 414
	var card := [MegablockKit.flat(Color(0.42, 0.31, 0.19), 0.95), MegablockKit.flat(Color(0.34, 0.24, 0.14), 0.95), MegablockKit.metal_panel(Color(0.34, 0.31, 0.26))]
	for side: float in [-1.0, 1.0]:
		var mid := side * 3.75
		for x: float in [-1.75, 0.0, 1.75]:
			for z: float in [0.08, 0.66]:
				batch.box(DagboreEmblem.dark_bronze(), Vector3(0.06, 3.1, 0.06), _at(mid + x, 1.55, z), false)
		for y: float in [0.2, 0.95, 1.7, 2.45, 3.1]:
			batch.box(_clad, Vector3(3.56, 0.04, 0.64), _at(mid, y, 0.37), false)
			var x := -1.62
			while x < 1.4 and y < 3.0:
				var size := Vector3(rng.randf_range(0.3, 0.56), rng.randf_range(0.2, 0.55), rng.randf_range(0.36, 0.5))
				if absf(x + size.x / 2.0) > size.x / 2.0 + 0.04 and rng.randf() < 0.85:
					batch.box(card[rng.randi() % 3], size, _at(mid + x + size.x / 2.0, y + 0.02 + size.y / 2.0, 0.38), false)
				x += size.x + 0.06
		batch.add_solid(Vector3(3.6, 3.1, 0.7), _at(mid, 1.55, 0.37))
	batch.build(self, "Stores")
	# Flat to the board, heads up.
	var flat := Basis(Vector3.UP, PI / 2.0)
	for tool: Array in [["pry_bar", -1.3], ["dagbore_pick", -0.75], ["tempered_pick", 0.1], ["dagbore_pick", 0.85], ["pry_bar", 1.32]]:
		_goods(tool[0], Transform3D(flat, Vector3(tool[1], 1.72 if tool[0] != "pry_bar" else 1.8, 0.12)))
	for x: float in [-0.9, -0.45, 0.45, 0.9]:
		_put(GearVisuals.make_miners_helmet(), Transform3D(Basis(Vector3.UP, x * 0.3), Vector3(x, 0.95, 0.26)))


## A box of cells, bandages, a ledger, and the reader your card goes in.
func _build_counter_goods() -> void:
	var top := COUNTER_TOP + 0.066
	var batch := MeshBatch.new()
	batch.box(MegablockKit.flat(Color(0.34, 0.24, 0.14), 0.95), Vector3(0.34, 0.1, 0.24), _at(-1.6, top + 0.05, COUNTER_Z), false)
	for i in 4:
		for j in 2:
			batch.cylinder(MegablockKit.flat(Color(0.85, 0.5, 0.12), 0.4), 0.028, 0.1, _at(-1.71 + i * 0.072, top + 0.09, COUNTER_Z - 0.05 + j * 0.09), true, false, 12)
	for i in 3:
		batch.cylinder(MegablockKit.flat(Color(0.8, 0.77, 0.68), 0.95), 0.042, 0.07, _at(-1.2 + i * 0.1, top + 0.035, COUNTER_Z + 0.04 * (i % 2)), true, false, 14)
	batch.box(MegablockKit.flat(Color(0.7, 0.62, 0.45), 0.95), Vector3(0.36, 0.03, 0.26), Transform3D(Basis(Vector3.UP, 0.12), Vector3(0.1, top + 0.015, COUNTER_Z - 0.06)), false)
	batch.bevel_box(_dark, Vector3(0.2, 0.13, 0.17), _at(0.75, top + 0.065, COUNTER_Z + 0.02), 0.015, false)
	batch.box(MegablockKit.glow(DagboreEmblem.EMBER, 2.4), Vector3(0.13, 0.012, 0.012), _at(0.75, top + 0.09, COUNTER_Z + 0.108), false)
	batch.build(self, "CounterGoods", false)
	_put(GearVisuals.make_miners_helmet(), Transform3D(Basis(Vector3.UP, 0.5), Vector3(1.45, top + 0.012, COUNTER_Z)))


## Out on the floor: two dummies on a plinth down one side, and a rail of
## jackets over boots down the other.
func _build_floor() -> void:
	var batch := MeshBatch.new()
	var x := -ROOM.x + 0.85
	batch.box(_clad, Vector3(1.4, 0.16, 3.3), _at(x, 0.08, 4.8))
	batch.box(DagboreEmblem.bronze(), Vector3(1.46, 0.03, 3.36), _at(x, 0.165, 4.8), false)
	batch.box(MegablockKit.glow(DagboreEmblem.EMBER, 1.8), Vector3(0.02, 0.03, 3.1), _at(x + 0.71, 0.09, 4.8), false)
	batch.add_solid(Vector3(1.0, 2.0, 2.8), _at(x, 1.0, 4.8))
	# Shelves of boots against the other wall, helmets along the top.
	x = ROOM.x - 0.35
	for z: float in [3.35, 4.6, 5.85]:
		batch.box(DagboreEmblem.dark_bronze(), Vector3(0.5, 1.5, 0.05), _at(x, 0.75, z), false)
	for y: float in [0.25, 0.7, 1.1, 1.5]:
		batch.box(_clad, Vector3(0.52, 0.03, 2.5), _at(x, y, 4.6), false)
	batch.add_solid(Vector3(0.52, 1.5, 2.55), _at(x, 0.75, 4.6))
	var box := MegablockKit.flat(Color(0.42, 0.31, 0.19), 0.95)
	var label := MegablockKit.flat(PAPER, 0.95)
	for y: float in [0.265, 0.715, 1.115]:
		for i in 7:
			if (i * 3 + int(y * 10.0)) % 8 == 0:
				continue
			var z := 3.58 + i * 0.34
			batch.box(box, Vector3(0.4, 0.17, 0.29), _at(x, y + 0.085, z), false)
			batch.box(label, Vector3(0.01, 0.07, 0.13), _at(x - 0.205, y + 0.09, z), false)
	# A table in the middle: folded trousers and jackets.
	var table := Vector3(-0.8, 0.0, 5.4)
	batch.box(_clad, Vector3(1.9, 0.72, 0.8), Transform3D(Basis.IDENTITY, table + Vector3(0.0, 0.36, 0.0)))
	batch.bevel_box(DagboreEmblem.dark_bronze(), Vector3(2.0, 0.05, 0.92), Transform3D(Basis.IDENTITY, table + Vector3(0.0, 0.745, 0.0)), 0.015, false)
	var wool := MegablockKit.flat(Color(0.075, 0.07, 0.072), 0.95)
	var twill := MegablockKit.flat(Color(0.2, 0.175, 0.145), 0.95)
	var orange := MegablockKit.flat(Color(0.62, 0.2, 0.05), 0.9)
	for pile: Array in [[-0.62, 5, wool, orange], [-0.12, 4, twill, twill], [0.42, 6, twill, orange]]:
		for i in int(pile[1]):
			var fold := Transform3D(Basis(Vector3.UP, sin(i * 2.4 + float(pile[0])) * 0.06), table + Vector3(pile[0], 0.795 + i * 0.045, 0.0))
			batch.bevel_box(pile[2], Vector3(0.4, 0.043, 0.5), fold, 0.015, false)
			batch.bevel_box(pile[3], Vector3(0.405, 0.03, 0.16), fold * _at(0.0, 0.004, 0.15), 0.01, false)
	batch.build(self, "Displays")
	for i in 4:
		_put(GearVisuals.make_miners_helmet(), Transform3D(Basis(Vector3.UP, -PI / 2.0 + (i - 1.5) * 0.15), Vector3(x, 1.53, 3.7 + i * 0.6)))
	_dummy(Vector3(-ROOM.x + 0.9, 0.17, 4.05), HAND, "miners_helmet")
	_dummy(Vector3(-ROOM.x + 0.9, 0.17, 5.55), FOREMAN, "", "site_plate")


func _goods(id: String, at: Transform3D) -> void:
	_put(Weapons.make_model(id), at)


func _put(model: Node3D, at: Transform3D) -> void:
	model.transform = at
	add_child(model, true)
	for node: Node in [model] + model.find_children("*", "MeshInstance3D", true, false):
		if node is MeshInstance3D:
			(node as MeshInstance3D).visibility_range_end = 26.0


## A shop dummy in the clothes themselves: the survivor's own meshes as they
## were cut, with nobody in them, over a steel frame. `at` is between its
## feet; it faces across the shop.
func _dummy(at: Vector3, outfit: Dictionary, hat := "", vest := "") -> void:
	var dummy := Node3D.new()
	dummy.name = "Dummy"
	dummy.position = at
	dummy.rotation_degrees.y = 90.0
	add_child(dummy, true)
	var frame := MeshBatch.new()
	frame.cylinder(_dark, 0.3, 0.04, _at(0.0, 0.02, 0.03), true)
	frame.cylinder(_dark, 0.055, 0.2, _at(0.0, 1.6, 0.03), true)
	frame.rod(_dark, 0.02, Vector3(0.0, 0.0, 0.03), Vector3(0.0, 1.6, 0.03))
	frame.lathe(_dark, PackedVector2Array([Vector2(0.0, 1.66), Vector2(0.055, 1.68), Vector2(0.078, 1.76), Vector2(0.082, 1.82), Vector2(0.06, 1.89), Vector2(0.0, 1.915)]), _at(0.0, 0.0, 0.05))
	frame.build(dummy, "Frame", false)
	var body := (load("res://assets/characters/player.glb") as PackedScene).instantiate()
	for node in body.find_children("*", "MeshInstance3D", true, false):
		var mesh := (node as MeshInstance3D).mesh
		var source := mesh.surface_get_material(0) as BaseMaterial3D if mesh else null
		if source == null:
			continue
		for slot: String in outfit:
			if source.resource_name.to_lower().contains(GearVisuals.CLOTHES[outfit[slot]]):
				var cloth := MeshInstance3D.new()
				cloth.name = String(outfit[slot]).to_pascal_case()
				cloth.mesh = mesh
				cloth.material_override = GearVisuals.cloth_of(outfit[slot], source)
				cloth.visibility_range_end = 30.0
				dummy.add_child(cloth)
	body.free()
	if hat != "":
		var helmet := GearVisuals.make_miners_helmet()
		helmet.position = Vector3(0.0, 1.795, 0.05)
		dummy.add_child(helmet)
	if vest != "":
		# Cut to the survivor as he stands, like the clothes.
		dummy.add_child(Weapons.make_model(vest))


# --- Words and light -----------------------------------------------------------

func _build_signs() -> void:
	var face := COUNTER_Z + 0.08
	_words("COMPANY OUTLET", Vector3(0.0, SIGN_Y + 0.14, face), 0.0, 0.3, EmploymentCentre.LETTERS, 900)
	for i in LAMPS.size():
		_words(LAMPS[i][0], Vector3(_lamp_x(i), SIGN_Y - 0.17, face), 0.0, 0.085, EmploymentCentre.LETTERS, 700)
	_words("BETTER HANDS GET BETTER KIT", Vector3(0.0, 0.58, COUNTER_Z + COUNTER_DEPTH / 2.0 + 0.045), 0.0, 0.17, EmploymentCentre.LETTERS, 800)
	var out := ROOM.y + 0.6 + 0.79
	_words("COMPANY OUTLET", Vector3(-DOOR_X, 3.13, out), 0.0, 0.26, DagboreEmblem.EMBER, 900)
	_words("TOOLS  ·  KIT  ·  CLOTHING", Vector3(-DOOR_X, 2.87, out), 0.0, 0.12, EmploymentCentre.LETTERS, 700)


func _words(text: String, pos: Vector3, turn: float, height: float, color: Color, weight: int) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = MenuStyle.font(weight)
	label.font_size = 64
	label.pixel_size = height / 64.0
	label.outline_size = 0
	label.modulate = color
	label.double_sided = false
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.position = pos
	label.rotation_degrees.y = turn
	add_child(label)


func _build_lights() -> void:
	for spot: Array in [[Vector3(0.5, 3.0, 1.6), 1.7, 4.8], [Vector3(-3.4, 3.3, 5.0), 3.0, 6.0], [Vector3(3.2, 3.3, 5.0), 3.0, 6.0], [Vector3(-DOOR_X, 2.3, ROOM.y + 2.0), 1.2, 3.2]]:
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.86, 0.68)
		light.light_energy = spot[1]
		light.omni_range = spot[2]
		light.position = spot[0]
		add_child(PracticalLight.make(light, PracticalLight.Kind.STEADY))


func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))
