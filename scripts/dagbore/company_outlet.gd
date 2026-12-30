class_name CompanyOutlet
extends Node3D
## The Dagbore company outlet: a counter in the left-hand window of the
## Employment Centre, where Orrin Pell (NpcCast, post "outlet") sells tools,
## kit and work clothes (Traders, "dagbore"). What he'll sell you goes by the
## shifts you've been paid for and your standing with Dagbore, which finishing
## shifts raises (DagboreLabour.credit_shift). The lamps over the counter show
## how far up you are.
##
## It's built in the Centre's own space (EmploymentCentre adds it at its
## origin): the window's at -Z, the customers stand at +Z. Two dummies wear
## the clothes, a hand's and a foreman's, dressed by GearVisuals.

const TRADER := DagboreLabour.OUTLET
const GROUP := "company_outlet"
## The stall, along the front wall and out from it.
const LEFT := 2.3
const RIGHT := 5.75
const MIDDLE := (LEFT + RIGHT) / 2.0
const COUNTER_Z := 2.2
const COUNTER_DEPTH := 0.5
const COUNTER_TOP := 0.98
const POST_HEIGHT := 2.95
## To one side of the tools, so they can be seen.
const KEEPER_AT := Vector3(MIDDLE - 0.5, 0.0, 1.55)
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
	_build_stall()
	_build_rack()
	_build_counter_goods()
	_dummy(Vector3(LEFT + 0.68, 0.0, 0.85), HAND, "miners_helmet")
	_dummy(Vector3(RIGHT - 0.68, 0.0, 0.85), FOREMAN, "", "site_plate")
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


# --- The stall -----------------------------------------------------------------

func _build_stall() -> void:
	var batch := MeshBatch.new()
	var width := RIGHT - LEFT
	batch.box(_clad, Vector3(width, COUNTER_TOP, COUNTER_DEPTH), _at(MIDDLE, COUNTER_TOP / 2.0, COUNTER_Z))
	batch.bevel_box(DagboreEmblem.dark_bronze(), Vector3(width + 0.06, 0.07, COUNTER_DEPTH + 0.14), _at(MIDDLE, COUNTER_TOP + 0.03, COUNTER_Z), 0.02, false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(width, 0.12, 0.012), _at(MIDDLE, 0.1, COUNTER_Z + COUNTER_DEPTH / 2.0 + 0.008), false)
	for i in 8:
		batch.box(DagboreEmblem.bronze() if i % 2 == 0 else DagboreEmblem.dark_bronze(), Vector3(0.04, 0.68, 0.04), _at(LEFT + width * (i + 0.5) / 8.0, 0.54, COUNTER_Z + COUNTER_DEPTH / 2.0 + 0.01), false)
	# Corner posts, a beam between them for the sign, and mesh down the sides.
	var front := COUNTER_Z + COUNTER_DEPTH / 2.0 - 0.06
	for x: float in [LEFT, RIGHT]:
		for z: float in [0.46, front]:
			batch.box(DagboreEmblem.dark_bronze(), Vector3(0.1, POST_HEIGHT, 0.1), _at(x, POST_HEIGHT / 2.0, z), false)
		batch.box(_clad, Vector3(0.05, 0.95, front - 0.46), _at(x, 0.475, (front + 0.46) / 2.0), false)
		batch.box(DagboreEmblem.bronze(), Vector3(0.07, 0.05, front - 0.46), _at(x, 0.97, (front + 0.46) / 2.0), false)
		batch.box(_clad, Vector3(0.08, 0.1, front - 0.46), _at(x, POST_HEIGHT - 0.05, (front + 0.46) / 2.0), false)
		for k in 7:
			batch.rod(DagboreEmblem.dark_bronze(), 0.009, Vector3(x, 0.98, 0.65 + k * 0.23), Vector3(x, POST_HEIGHT - 0.1, 0.65 + k * 0.23))
		batch.add_solid(Vector3(0.1, POST_HEIGHT, front - 0.4), _at(x, POST_HEIGHT / 2.0, (front + 0.46) / 2.0))
	batch.bevel_box(_dark, Vector3(width + 0.1, 0.5, 0.12), _at(MIDDLE, POST_HEIGHT - 0.2, front), 0.02, false)
	for y: float in [POST_HEIGHT - 0.46, POST_HEIGHT + 0.06]:
		batch.box(DagboreEmblem.bronze(), Vector3(width + 0.14, 0.035, 0.16), _at(MIDDLE, y, front), false)
	# The board in the window, for the concourse.
	batch.bevel_box(_dark, Vector3(2.9, 0.36, 0.05), _at(MIDDLE + 0.55, 2.86, 0.48), 0.015, false)
	batch.box(DagboreEmblem.bronze(), Vector3(2.96, 0.03, 0.07), _at(MIDDLE + 0.55, 2.67, 0.48), false)
	batch.build(self, "Stall")
	for i in LAMPS.size():
		var lamp := MeshInstance3D.new()
		lamp.name = "Lamp" + String(LAMPS[i][0]).capitalize()
		var bulb := BoxMesh.new()
		bulb.size = Vector3(0.62, 0.05, 0.03)
		lamp.mesh = bulb
		lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp.position = Vector3(_lamp_x(i), POST_HEIGHT - 0.38, front + 0.07)
		add_child(lamp)
		_lamps.append(lamp)


## Left to right, as you face the counter.
func _lamp_x(i: int) -> float:
	return MIDDLE - 1.2 + i * 0.8


## Between the dummies: tools hung on a board, helmets and boots under it.
func _build_rack() -> void:
	var batch := MeshBatch.new()
	var z := 0.72
	batch.box(_dark, Vector3(1.0, 1.25, 0.03), _at(MIDDLE, 1.86, z), false)
	for y: float in [1.24, 2.48]:
		batch.box(DagboreEmblem.dark_bronze(), Vector3(1.06, 0.04, 0.06), _at(MIDDLE, y, z), false)
	for x: float in [-0.5, 0.5]:
		batch.box(DagboreEmblem.dark_bronze(), Vector3(0.05, 2.5, 0.06), _at(MIDDLE + x, 1.25, z), false)
	for y: float in [0.32, 0.78]:
		batch.box(_clad, Vector3(1.0, 0.03, 0.42), _at(MIDDLE, y, z + 0.1), false)
	batch.build(self, "Rack", false)
	# Flat to the board, heads up.
	var flat := Basis(Vector3.UP, PI / 2.0)
	_goods("dagbore_pick", Transform3D(flat, Vector3(MIDDLE - 0.2, 1.66, z + 0.05)))
	_goods("tempered_pick", Transform3D(flat, Vector3(MIDDLE + 0.22, 1.5, z + 0.09)))
	_goods("pry_bar", Transform3D(flat, Vector3(MIDDLE - 0.42, 1.52, z + 0.05)))
	_goods("pry_bar", Transform3D(flat, Vector3(MIDDLE + 0.43, 1.52, z + 0.05)))
	for x: float in [-0.27, 0.27]:
		_put(GearVisuals.make_miners_helmet(), Transform3D(Basis(Vector3.UP, 0.2 * signf(x)), Vector3(MIDDLE + x, 0.84, z + 0.12)))
	for x: float in [-0.3, 0.0, 0.3]:
		GrimeKit.mesh_box(self, Vector3(0.24, 0.15, 0.32), Vector3(MIDDLE + x, 0.41, z + 0.1), MegablockKit.flat(Color(0.42, 0.31, 0.19), 0.95))


func _build_counter_goods() -> void:
	var top := COUNTER_TOP + 0.066
	# A box of cells, bandages, a ledger, and the reader your card goes in.
	var batch := MeshBatch.new()
	batch.box(MegablockKit.flat(Color(0.34, 0.24, 0.14), 0.95), Vector3(0.34, 0.1, 0.24), _at(LEFT + 0.4, top + 0.05, COUNTER_Z), false)
	for i in 4:
		for j in 2:
			batch.cylinder(MegablockKit.flat(Color(0.85, 0.5, 0.12), 0.4), 0.028, 0.1, _at(LEFT + 0.29 + i * 0.072, top + 0.09, COUNTER_Z - 0.05 + j * 0.09), true, false, 12)
	for i in 3:
		batch.cylinder(MegablockKit.flat(Color(0.8, 0.77, 0.68), 0.95), 0.042, 0.07, _at(LEFT + 0.72 + i * 0.1, top + 0.035, COUNTER_Z + 0.04 * (i % 2)), true, false, 14)
	batch.box(MegablockKit.flat(Color(0.7, 0.62, 0.45), 0.95), Vector3(0.36, 0.03, 0.26), Transform3D(Basis(Vector3.UP, 0.12), Vector3(MIDDLE + 0.1, top + 0.015, COUNTER_Z - 0.06)), false)
	batch.bevel_box(_dark, Vector3(0.2, 0.13, 0.17), _at(RIGHT - 0.9, top + 0.065, COUNTER_Z + 0.02), 0.015, false)
	batch.box(MegablockKit.glow(DagboreEmblem.EMBER, 2.4), Vector3(0.13, 0.012, 0.012), _at(RIGHT - 0.9, top + 0.09, COUNTER_Z + 0.108), false)
	batch.build(self, "CounterGoods", false)
	_put(GearVisuals.make_miners_helmet(), Transform3D(Basis(Vector3.UP, 0.5), Vector3(RIGHT - 0.42, top + 0.012, COUNTER_Z)))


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
## feet; it faces the counter, with its back (and DAGBORE) to the window.
func _dummy(at: Vector3, outfit: Dictionary, hat := "", vest := "") -> void:
	var dummy := Node3D.new()
	dummy.name = "Dummy"
	dummy.position = at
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
	var face := COUNTER_Z + COUNTER_DEPTH / 2.0 + 0.012
	_words("COMPANY OUTLET", Vector3(MIDDLE, POST_HEIGHT - 0.12, face), 0.0, 0.24, EmploymentCentre.LETTERS, 900)
	_words("TOOLS  ·  KIT  ·  CLOTHING", Vector3(MIDDLE + 0.55, 2.76, 0.45), 180.0, 0.1, EmploymentCentre.LETTERS, 700)
	_words("COMPANY OUTLET", Vector3(MIDDLE + 0.55, 2.91, 0.45), 180.0, 0.19, DagboreEmblem.EMBER, 900)
	for i in LAMPS.size():
		_words(LAMPS[i][0], Vector3(_lamp_x(i), POST_HEIGHT - 0.31, face), 0.0, 0.07, EmploymentCentre.LETTERS, 700)
	_words("BETTER HANDS\nGET BETTER KIT", Vector3(MIDDLE, 0.56, face + 0.03), 0.0, 0.14, EmploymentCentre.LETTERS, 800)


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
	for spot: Array in [[Vector3(MIDDLE + 0.3, 2.7, 1.75), 1.1, 3.4], [Vector3(MIDDLE, 2.3, 3.0), 0.7, 2.8]]:
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.86, 0.68)
		light.light_energy = spot[1]
		light.omni_range = spot[2]
		light.position = spot[0]
		add_child(PracticalLight.make(light, PracticalLight.Kind.STEADY))


func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))
