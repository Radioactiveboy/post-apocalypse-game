class_name KasugaTailor
extends Node3D
## Kasuga the tailor (仕立屋) on the west concourse, at the south end. Dagbore
## repossessed the shop over a debt, put a grille across the front and
## padlocked it with Orie Kasuga (TailorLines) still inside. She works on,
## passing clothes out through a gap in the bars.
##
## Built like the other single units: the node on the front line, centred,
## concourse toward -Z, the unit running back to +Z.
##
##  - She sews (TailorWindow, Tailoring): plates, linings, pockets and dye for
##    clothes you bring, and trades in clothes (Traders, "tailor").
##  - The padlock (TailorGate) can be picked, or her debt paid off at it, all
##    at once or in bits. Either way the gate opens for good, the lamps go on
##    in the back, her prices drop and the good stock comes out.
##  - She shuts at curfew: a roller shutter comes down over the grille.
##
## DialogueState flags: "tailor_free" (the gate's open), "tailor_paid_off"
## or "tailor_picked" (how), "tailor_paid" (Kin paid so far, a number),
## "tailor_thanked" (she's given you the coat).

const GROUP := "kasuga_tailor"
## Which side and shop slot of the megablock it takes (Megablock skips the shop there).
const SIDE := 3
const SLOT := 0
const TRADER := "tailor"
const KEEPER := "orie"
const WIDTH := Shop.WIDTH
const HALF := WIDTH / 2.0
const DEPTH := Shop.DEPTH
const FRONT_WALL := Shop.FRONT_WALL
const BACK_WALL := Shop.BACK_WALL
const SIDE_WALL := Shop.SIDE_WALL
const INSIDE_HEIGHT := Shop.INSIDE_HEIGHT
const LEFT := -HALF + SIDE_WALL
## The hole in the front, side to side and up, the gate in the grille across
## it, and the gap she serves through.
const OPENING := Vector2(-3.3, 3.3)
const OPENING_TOP := 2.9
const GATE := Vector2(-2.9, -1.7)
const GATE_TOP := 2.3
const HATCH := Vector2(0.25, 1.55)
const HATCH_Y := Vector2(1.04, 1.98)
const GRILLE_Z := 0.1
const COUNTER := Vector2(-0.9, 3.3)
const COUNTER_Z := 0.66
const COUNTER_HEIGHT := 1.0
const ORIE := Vector3(0.9, 0.05, 1.42)
const MACHINE := Vector3(0.1, 0.0, 3.3)
const PLATFORM := Rect2(LEFT, 6.1, 3.72, 2.4)
const PLATFORM_HEIGHT := 0.34

const NOTE := "tailor_debt"
const PLACE := "West concourse, ground floor"
const DEBT := 160
## What she charges, next to the usual, once she's out.
const FREE_SCALE := 0.75
const PAID_KARMA := 8
const PAID_STANDING := 14
const PICKED_KARMA := 2
const PICKED_STANDING := 7
const DAGBORE_STANDING := -8
## What's behind the grille that she can't get at for the crates in front.
const FREE_STOCK := {"sashiko_coat": 2, "porters_pack": 2, "quilted_jacket": 1}

@export var frontage_height := Megablock.CEILING

var hours: ShopHours
var gate: TailorGate
var keeper: Npc

var _player: Node3D
var _day_lights: Array[Light3D] = []
var _free_lights: Array[Light3D] = []
## Glowing things that go with the lights above.
var _day_glow: Array[Node3D] = []
var _free_glow: Array[Node3D] = []
## Only there while the shop's Dagbore's.
var _seized: Array[Node3D] = []
var _tape_hung := false
var _concrete: Material
var _timber: Material
var _dark_timber: Material
var _pale_timber: Material


static func takes_slot(side: int, slot: int) -> bool:
	return side == SIDE and slot == SLOT


## The unit's centre along its side's X.
static func center_x() -> float:
	return -Megablock.SHOP_FRONT + Megablock.SLOT_WIDTH * (SLOT + 0.5)


## True for anything `margin` metres or nearer to the front at `x` along
## `side`, so the megablock keeps its posters, tags and rubbish off it.
static func covers(side: int, x: float, margin := 0.6) -> bool:
	return side == SIDE and absf(x - center_x()) < HALF + margin


static func find(tree: SceneTree) -> KasugaTailor:
	return tree.get_first_node_in_group(GROUP) as KasugaTailor if tree else null


static func is_free() -> bool:
	return DialogueState.has_flag("tailor_free")


static func debt_left() -> int:
	return maxi(DEBT - int(DialogueState.flags.get("tailor_paid", 0)), 0)


## What she charges for sewing, as a scale on Tailoring's prices.
static func price_scale() -> float:
	return FREE_SCALE if is_free() else 1.0


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(DialogueBox.ACTION_GROUP)
	_concrete = MegablockKit.concrete()
	_timber = BoozerKit.wood(Color(0.42, 0.3, 0.22), 0.7)
	_dark_timber = BoozerKit.wood(Color(0.2, 0.14, 0.11), 0.6)
	_pale_timber = BoozerKit.wood(Color(0.72, 0.56, 0.4), 0.7)
	# In parts, since the web renderer only lights each mesh with the nearest
	# few lamps.
	for part: Array in [["Front", _build_frontage], ["Eave", _build_eave], ["Shell", _build_shell], ["Back", _build_back], ["Grille", _build_grille], ["Counter", _build_counter], ["Bolts", _build_bolts], ["Workroom", _build_workroom], ["Cutting", _build_cutting], ["Dyeing", _build_dyeing], ["Platform", _build_platform]]:
		var batch := MeshBatch.new()
		(part[1] as Callable).call(batch)
		batch.build(self, part[0])
	_build_signs()
	_build_models()
	_build_lights()
	_build_gate()
	_place_keeper()
	_build_hours()
	_tell_debt()
	_show_freed()


# --- Setting her free ------------------------------------------------------------------

## Called by DialogueBox for a choice with "do".
func dialogue_action(action: String, player: Node) -> String:
	match action:
		"tailor_work":
			# Once the conversation's out of the way.
			_open_window.call_deferred(player)
		"tailor_debt_heard":
			(player.get("journal") as Journal).add(NOTE, "Leads", "The tailor in the cage", "Dagbore took Orie Kasuga's shop over %d Kin and padlocked the front with her still in it. I can pay it off at the padlock, in bits or all at once. Or I can pick the thing. She didn't suggest that. She only mentioned which way it turns." % DEBT, PLACE)
		"tailor_thanks":
			DialogueState.set_flag("tailor_thanked")
			var inventory: Inventory = player.get("inventory")
			if inventory.add("sashiko_coat") == 0:
				var dropped := Pickup.new()
				dropped.item_id = "sashiko_coat"
				get_tree().current_scene.add_child(dropped)
				dropped.global_position = (player as Node3D).global_position
			player.emit_signal("message", "Orie Kasuga gave you a sashiko coat")
	return ""


func _open_window(player: Node) -> void:
	TailorWindow.open_for(player, keeper)


## Puts Kin toward the debt. Returns how much went in.
func pay(player: Node, amount: int) -> int:
	var inventory: Inventory = player.get("inventory")
	var paid := mini(amount, mini(debt_left(), inventory.count(Traders.KIN)))
	if paid <= 0:
		return 0
	inventory.remove(Traders.KIN, paid)
	DialogueState.flags["tailor_paid"] = int(DialogueState.flags.get("tailor_paid", 0)) + paid
	_tell_debt()
	if debt_left() == 0:
		_paid_off(player)
	return paid


## For her lines: {tailor_left}.
func _tell_debt() -> void:
	DialogueState.words["tailor_left"] = str(debt_left())


func _paid_off(player: Node) -> void:
	DialogueState.set_flag("tailor_paid_off")
	(player.get("karma") as Karma).record("Paid off Orie Kasuga's debt", PAID_KARMA)
	(player.get("relations") as Relations).change("heights_dwellers", PAID_STANDING)
	_free(player, "The last chit drops. Something in the padlock counts to itself, and lets go.")


## The padlock's been picked (TailorGate).
func pick(player: Node) -> void:
	if is_free():
		return
	DialogueState.set_flag("tailor_picked")
	(player.get("karma") as Karma).record("Let Orie Kasuga out of her own shop", PICKED_KARMA)
	(player.get("relations") as Relations).change("heights_dwellers", PICKED_STANDING)
	(player.get("relations") as Relations).change("dagbore_industries", DAGBORE_STANDING)
	_free(player, "The padlock drops. It takes a bit of the gate with it.")


func _free(player: Node, message: String) -> void:
	DialogueState.set_flag("tailor_free")
	var stock := Traders.stock(TRADER)
	for id: String in FREE_STOCK:
		stock[id] = int(stock.get(id, 0)) + int(FREE_STOCK[id])
	player.emit_signal("message", message)
	(player.get("journal") as Journal).write(NOTE, "Completed", "The tailor in the cage", "I %s. The gate's open and the lamps are lit in the back. Orie Kasuga has her good stock out, and she sews for less now." % ("paid Dagbore what Orie Kasuga owed" if debt_left() == 0 else "picked Dagbore's padlock off Orie Kasuga's shop"), PLACE)
	gate.open(true)
	_show_freed()
	if keeper and keeper.visible:
		CombatText.say(keeper, ["Well. There's a draught.", "Mind the gate. It's never had to open before."].pick_random())


## The shop as it should be for whose it is, and the hour.
func _show_freed() -> void:
	var free := is_free()
	var open := hours.is_open
	for node in _seized:
		node.visible = not free
	for light in _day_lights:
		light.visible = open
	for node in _day_glow:
		node.visible = open
	for light in _free_lights:
		light.visible = open and free
	for node in _free_glow:
		node.visible = open and free


# --- Hours -----------------------------------------------------------------------------

func _on_hours_changed(open: bool) -> void:
	_keeper_in(open)
	_show_freed()
	if not open and is_instance_valid(_player) and hours.keep_clear.has_point(to_local(_player.global_position)):
		# Loaded a game saved in here, after closing time.
		_player.global_position = to_global(Vector3((GATE.x + GATE.y) / 2.0, 0.1, -1.8))
		_player.set("velocity", Vector3.ZERO)


func _process(_delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	if keeper == null:
		_keeper_in(hours.is_open)
	if keeper and not _tape_hung:
		_hang_tape()
	if keeper and _tape_hung and is_instance_valid(_player):
		set_process(false)


## She sleeps on the mats at the back, behind the shutter.
func _keeper_in(here: bool) -> void:
	if keeper == null:
		for node in get_tree().get_nodes_in_group("npcs"):
			if node is Npc and (node as Npc).npc_id == KEEPER:
				keeper = node
	if keeper == null:
		return
	_hang_tape()
	keeper.visible = here
	keeper.process_mode = Node.PROCESS_MODE_INHERIT if here else Node.PROCESS_MODE_DISABLED


## Her tape measure, round her neck since she was nine.
func _hang_tape() -> void:
	if _tape_hung:
		return
	var skeletons := keeper.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return
	_tape_hung = true
	TailorTrim.tape_measure(skeletons[0] as Skeleton3D)


func _build_hours() -> void:
	var shutter := RollerShutter.new()
	shutter.name = "Shutter"
	shutter.width = 6.9
	shutter.height = 2.96
	shutter.start_open = true
	shutter.scripted = true
	shutter.locked_message = "Shut for curfew. Behind it, very faintly, somebody's snipping."
	shutter.position = Vector3(0.0, 0.0, -0.2)
	shutter.rotation_degrees.y = 180.0
	add_child(shutter)
	hours = ShopHours.new()
	hours.name = "ShopHours"
	hours.trader = TRADER
	hours.hurry_message = "Orie Kasuga: \"Curfew. Out you go. One of us has to be allowed to.\""
	hours.shutters = [shutter]
	hours.keep_clear = AABB(Vector3(-HALF, -1.0, -0.9), Vector3(WIDTH, 4.0, DEPTH + 0.9))
	hours.changed.connect(_on_hours_changed)
	add_child(hours)


func _build_gate() -> void:
	gate = TailorGate.new()
	gate.name = "Gate"
	gate.shop = self
	gate.position = Vector3(GATE.x, 0.0, GRILLE_Z)
	add_child(gate)
	if is_free():
		gate.open(false)


func _place_keeper() -> void:
	var spot := Marker3D.new()
	spot.name = "TailorCounter"
	spot.position = ORIE
	spot.set_meta("task", TRADER)
	add_child(spot)
	spot.set_meta("face", to_global(Vector3(ORIE.x, 1.6, -2.0)))
	spot.set_meta("customers", to_global(Vector3(ORIE.x, 1.6, -0.8)))
	spot.add_to_group(Townsfolk.SPOT_GROUP)
	Townsfolk.add_spot(self, "tailor_counter", Vector3(ORIE.x, 0.0, -0.8), Vector3(ORIE.x, 1.5, ORIE.z))


# --- Front -------------------------------------------------------------------------------

func _build_frontage(batch: MeshBatch) -> void:
	var h := frontage_height
	_wall(batch, -HALF, OPENING.x, 0.0, h)
	_wall(batch, OPENING.y, HALF, 0.0, h)
	_wall(batch, OPENING.x, OPENING.y, OPENING_TOP, h)
	# Indigo-stained posts and boards either side of the opening.
	var indigo := BoozerKit.wood(Color(0.2, 0.36, 0.9), 0.75)
	for side: float in [-1.0, 1.0]:
		for k in 3:
			batch.box(indigo, Vector3(0.2, 3.3, 0.035), Transform3D(Basis.IDENTITY, Vector3(side * (3.42 + k * 0.215), 1.65, -0.017)), false)
		batch.bevel_box(_dark_timber, Vector3(0.16, 3.4, 0.2), Transform3D(Basis.IDENTITY, Vector3(side * 3.93, 1.7, -0.06)), 0.015, false)
		batch.box(MegablockKit.flat(Color(0.12, 0.115, 0.105), 0.9), Vector3(0.7, 0.22, 0.09), Transform3D(Basis.IDENTITY, Vector3(side * 3.62, 0.11, -0.045)), false)
	# Paper windows over the eave, lamps out, some sheets gone.
	var lattice_z := -0.03
	for x: float in [-2.55, 2.55]:
		batch.box(_dark_timber, Vector3(2.1, 1.75, 0.04), Transform3D(Basis.IDENTITY, Vector3(x, 6.65, -0.015)), false)
		BoozerKit.lattice(batch, Transform3D(Basis(Vector3.UP, PI), Vector3(x, 6.65, lattice_z - 0.012)), Vector2(1.9, 1.55), Color(0.34, 0.24, 0.12), _dark_timber, 31 + int(x))
	batch.box(indigo, Vector3(WIDTH - 0.1, 0.2, 0.08), Transform3D(Basis.IDENTITY, Vector3(0.0, 7.7, -0.04)), false)


## A little tiled roof over the front, hiding where the shutter goes, the
## sign standing on it, and cloth drying over that.
func _build_eave(batch: MeshBatch) -> void:
	var reach := 1.15
	var high := 3.95
	var low := 3.3
	var tile := FukuGrime.dirty(Color(0.15, 0.165, 0.19), 0.7)
	var ridge := MegablockKit.flat(Color(0.06, 0.066, 0.08), 0.4)
	var slope := atan2(high - low, reach)
	var run := Vector2(reach, high - low).length()
	var tip := Transform3D(Basis(Vector3.RIGHT, -slope), Vector3(0.0, (high + low) / 2.0, -reach / 2.0))
	batch.box(_dark_timber, Vector3(WIDTH, 0.05, run), tip * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.05, 0.0)), false)
	batch.box(tile, Vector3(WIDTH, 0.03, run), tip, false)
	for i in 23:
		var x := -HALF + 0.18 + i * 0.3474
		if i in [3, 6, 7, 15, 17]:
			continue  # Slipped off, years ago.
		batch.rod(tile, 0.05, tip * Vector3(x, 0.02, -run / 2.0), tip * Vector3(x, 0.02, run / 2.0), true)
		batch.cylinder(ridge, 0.062, 0.03, tip * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x, 0.015, -run / 2.0 - 0.01)))
	batch.rod(ridge, 0.085, Vector3(-HALF, high + 0.03, -0.07), Vector3(HALF, high + 0.03, -0.07), true)
	for i in 9:
		batch.box(_dark_timber, Vector3(0.07, 0.09, 1.0), Transform3D(Basis(Vector3.RIGHT, -slope), Vector3(-3.8 + i * 0.95, (high + low) / 2.0 - 0.12, -0.5)), false)
	batch.box(_dark_timber, Vector3(WIDTH - 0.1, 0.32, 0.34), Transform3D(Basis.IDENTITY, Vector3(0.0, 3.2, -0.2)), false)
	# The sign.
	batch.bevel_box(FukuGrime.dirty(Color(0.1, 0.145, 0.25), 0.85), Vector3(5.6, 1.62, 0.12), Transform3D(Basis(Vector3.RIGHT, 0.05), Vector3(-0.35, 4.98, -0.24)), 0.03, false)
	for edge: Array in [[Vector3(5.75, 0.09, 0.18), Vector3(-0.35, 5.8, -0.21)], [Vector3(5.75, 0.09, 0.18), Vector3(-0.35, 4.16, -0.29)], [Vector3(0.09, 1.7, 0.18), Vector3(-3.2, 4.98, -0.25)], [Vector3(0.09, 1.7, 0.18), Vector3(2.5, 4.98, -0.25)]]:
		batch.bevel_box(_dark_timber, edge[0], Transform3D(Basis(Vector3.RIGHT, 0.05), edge[1]), 0.02, false)
	# The board that sticks out, for people coming along the row.
	batch.bevel_box(_pale_timber, Vector3(0.1, 1.75, 0.72), Transform3D(Basis.IDENTITY, Vector3(3.5, 5.05, -0.62)), 0.02, false)
	for y: float in [4.16, 5.94]:
		batch.bevel_box(_dark_timber, Vector3(0.15, 0.08, 0.95), Transform3D(Basis.IDENTITY, Vector3(3.5, y, -0.52)), 0.015, false)
	# The drying pole and its brackets.
	var cane := MegablockKit.flat(Color(0.32, 0.25, 0.13), 0.7)
	batch.rod(cane, 0.03, Vector3(-3.75, 7.95, -0.85), Vector3(3.75, 7.87, -0.85), true)
	for x: float in [-3.4, 0.0, 3.4]:
		batch.rod(FurnitureKit.black_iron(), 0.02, Vector3(x, 7.88, 0.0), Vector3(x, 7.88, -0.93))
		batch.rod(FurnitureKit.black_iron(), 0.016, Vector3(x, 7.45, 0.0), Vector3(x, 7.86, -0.7))


## Bars from floor to lintel, with the gap she passes things through.
func _build_grille(batch: MeshBatch) -> void:
	var steel := MegablockKit.metal_panel(Color(0.3, 0.29, 0.27))
	var rust := MegablockKit.rusted_metal()
	var z := GRILLE_Z
	batch.box(steel, Vector3(OPENING.y - OPENING.x, 0.08, 0.08), Transform3D(Basis.IDENTITY, Vector3(0.0, OPENING_TOP - 0.04, z)), false)
	batch.box(steel, Vector3(OPENING.y - OPENING.x, 0.05, 0.07), Transform3D(Basis.IDENTITY, Vector3(0.0, GATE_TOP + 0.04, z)), false)
	for span: Vector2 in [Vector2(OPENING.x, GATE.x), Vector2(GATE.y, OPENING.y)]:
		batch.box(steel, Vector3(span.y - span.x, 0.06, 0.07), Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2.0, 0.05, z)), false)
	for x: float in [OPENING.x + 0.03, GATE.x - 0.03, GATE.y + 0.03, -0.35, 2.15, OPENING.y - 0.03]:
		batch.box(steel, Vector3(0.06, OPENING_TOP, 0.07), Transform3D(Basis.IDENTITY, Vector3(x, OPENING_TOP / 2.0, z)), false)
	var x := OPENING.x + 0.14
	var k := 0
	while x < OPENING.y - 0.06:
		k += 1
		var from := 0.0
		if x > GATE.x - 0.02 and x < GATE.y + 0.02:
			from = GATE_TOP + 0.05
		if x > HATCH.x and x < HATCH.y:
			batch.rod(rust, 0.011, Vector3(x, 0.0, z), Vector3(x, HATCH_Y.x, z))
			from = HATCH_Y.y
		batch.rod(steel if k % 3 == 0 else rust, 0.011, Vector3(x, from, z), Vector3(x, OPENING_TOP, z))
		x += 0.125
	# The gap, sawn out and hemmed: she's bound the edges in cloth.
	var hem := FurnitureKit.cloth(Color(0.12, 0.18, 0.36))
	for y: float in [HATCH_Y.x, HATCH_Y.y]:
		batch.rod(hem, 0.024, Vector3(HATCH.x, y, z), Vector3(HATCH.y, y, z), true)
	for hx: float in [HATCH.x, HATCH.y]:
		batch.rod(hem, 0.024, Vector3(hx, HATCH_Y.x, z), Vector3(hx, HATCH_Y.y, z), true)
	# Not something to squeeze through.
	for span: Vector2 in [Vector2(OPENING.x, GATE.x), Vector2(GATE.y, OPENING.y)]:
		batch.add_solid(Vector3(span.y - span.x, OPENING_TOP, 0.12), Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2.0, OPENING_TOP / 2.0, z)))
	batch.add_solid(Vector3(GATE.y - GATE.x, OPENING_TOP - GATE_TOP, 0.12), Transform3D(Basis.IDENTITY, Vector3((GATE.x + GATE.y) / 2.0, (OPENING_TOP + GATE_TOP) / 2.0, z)))


func _build_signs() -> void:
	var white := Color(0.66, 0.6, 0.48)
	TailorKit.words(self, "仕立屋", Vector3(-0.35, 5.12, -0.315), 180.0, 1.12, white)
	_latin("KASUGA  TAILOR", Vector3(-0.35, 4.36, -0.35), 0.2, white)
	for side: float in [-1.0, 1.0]:
		TailorKit.words(self, "春日", Vector3(3.5 + side * 0.056, 5.05, -0.62), side * 90.0, 0.62, Color(0.07, 0.045, 0.035), true, true)
	for cloth: Array in [[-2.95, 0.72, 1.55, 0], [-2.1, 0.7, 1.9, 2], [-1.2, 0.78, 1.45, 5], [-0.35, 0.66, 2.0, 1], [0.5, 0.74, 1.6, 9], [1.4, 0.76, 1.75, 3]]:
		var y: float = 7.93 - (cloth[0] + 3.75) * 0.0107
		TailorKit.slung(self, TailorKit.cloths(), Transform3D(Basis(Vector3.UP, PI), Vector3(cloth[0], y, -0.85)), Vector2(cloth[1], cloth[2]), 0.7, TailorKit.uv(cloth[3]), int(cloth[0] * 10.0))
	# Dagbore's, wired to the bars.
	var board := Node3D.new()
	board.name = "SeizureNotice"
	board.position = Vector3(-1.0, 1.72, -0.005)
	board.rotation_degrees = Vector3(0.0, 180.0, -2.5)
	add_child(board)
	var batch := MeshBatch.new()
	batch.box(FukuGrime.dirty(Color(0.72, 0.48, 0.1), 0.75), Vector3(1.02, 1.12, 0.018), Transform3D.IDENTITY, false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(1.02, 0.09, 0.004), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.5, 0.011)), false)
	batch.box(MegablockKit.flat(Color(0.03, 0.028, 0.025), 0.7), Vector3(0.94, 0.27, 0.004), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1, 0.011)), false)
	batch.build(board, "Board")
	var ink := Color(0.05, 0.04, 0.03)
	_print(board, "DAGBORE INDUSTRIES\nASSET RECOVERY", Vector3(0.0, 0.34, 0.015), 0.068, ink)
	_print(board, "REPOSSESSED", Vector3(0.0, 0.1, 0.016), 0.1, Color(0.9, 0.62, 0.1))
	_print(board, "SHOP, FITTINGS, STOCK\nAND CONTENTS.\nBALANCE DUE: %d KIN.\nPAY AT PADLOCK." % DEBT, Vector3(0.0, -0.21, 0.015), 0.058, ink)
	var scrawl := TailorKit.words(board, "\"contents\" is me.  - Orie", Vector3(0.0, -0.485, 0.016), 0.0, 0.068, Color(0.03, 0.05, 0.22))
	scrawl.rotation_degrees.z = 3.0
	_seized.append(board)
	# What she does, on tags over the gap: how it's brushed, and what it costs.
	var tags: Array = [["裏打", "lining", "lined"], ["鉄板", "plates", "plated"], ["物入", "pockets", "pockets"], ["染め", "dye", ""]]
	for i in tags.size():
		var x := 1.5 - i * 0.4
		var kin: int = Tailoring.WORKS[tags[i][2]]["kin"] if tags[i][2] != "" else Tailoring.DYE_KIN
		TailorKit.words(self, tags[i][0], Vector3(x, 2.5, 0.015), 180.0, 0.15, Color(0.08, 0.05, 0.035), true, true)
		_print(self, "%s\n%d Kin" % [tags[i][1], kin], Vector3(x, 2.29, 0.015), 0.045, Color(0.3, 0.05, 0.04), 180.0)
	# And an apology on a strip of lining.
	TailorKit.hang(self, TailorKit.cloths(), Transform3D(Basis(Vector3.UP, PI), Vector3(2.72, 2.25, 0.03)), Vector2(0.62, 0.95), TailorKit.uv(12), 0.008, 2)
	TailorKit.words(self, "営業中", Vector3(2.72, 1.92, 0.0), 180.0, 0.17, Color(0.5, 0.06, 0.05))
	_print(self, "OPEN, AFTER A FASHION.\nPLEASE USE THE GAP.", Vector3(2.72, 1.58, 0.0), 0.034, Color(0.1, 0.07, 0.05), 180.0)


## Plain print, `size` metres to a line, facing `turn` of `parent`.
func _print(parent: Node3D, text: String, at: Vector3, size: float, color: Color, turn := 0.0) -> Label3D:
	var label := BoozerKit.text(parent, text, at, turn, 64, color, true, size / 64.0)
	label.font = MenuStyle.font(700, 0)
	label.line_spacing = -10.0
	return label


func _latin(text: String, at: Vector3, size: float, color: Color) -> void:
	var label := BoozerKit.text(self, text, at, 180.0, 96, color, true, size / 96.0)
	label.font = MenuStyle.font(800, 6)


# --- Inside ------------------------------------------------------------------------------

func _build_shell(batch: MeshBatch) -> void:
	var mid_z := (DEPTH + FRONT_WALL) / 2.0
	var run := DEPTH - FRONT_WALL
	batch.box(_concrete, Vector3(SIDE_WALL, frontage_height, run), Transform3D(Basis.IDENTITY, Vector3(-HALF + SIDE_WALL / 2.0, frontage_height / 2.0, mid_z)))
	batch.box(_concrete, Vector3(WIDTH, 0.3, DEPTH), Transform3D(Basis.IDENTITY, Vector3(0.0, INSIDE_HEIGHT + 0.15, DEPTH / 2.0)), false)
	# Boards on the floor, worn pale down the middle.
	var boards: Array[Material] = [FukuGrime.dirty(Color(0.24, 0.17, 0.12), 0.85), FukuGrime.dirty(Color(0.29, 0.21, 0.15), 0.8), FukuGrime.dirty(Color(0.19, 0.14, 0.105), 0.9)]
	var wide := 0.32
	for i in int((HALF - LEFT) / wide) + 1:
		var x := minf(LEFT + wide * (i + 0.5), HALF - wide / 2.0)
		batch.box(boards[(i * 5) % 3], Vector3(wide - 0.008, 0.02, DEPTH - 0.05), Transform3D(Basis.IDENTITY, Vector3(x, 0.004, DEPTH / 2.0 + 0.02)), false)
	batch.box(MegablockKit.flat(Color(0.03, 0.025, 0.02), 1.0), Vector3(HALF - LEFT, 0.012, DEPTH), Transform3D(Basis.IDENTITY, Vector3((HALF + LEFT) / 2.0, 0.001, DEPTH / 2.0)), false)
	var plaster := TailorKit.plaster()
	for side: float in [-1.0, 1.0]:
		var wall := LEFT if side < 0.0 else HALF
		batch.box(plaster, Vector3(0.02, INSIDE_HEIGHT - 0.9, run), Transform3D(Basis.IDENTITY, Vector3(wall - side * 0.01, 0.9 + (INSIDE_HEIGHT - 0.9) / 2.0, mid_z)), false)
		batch.box(_timber, Vector3(0.035, 0.9, run), Transform3D(Basis.IDENTITY, Vector3(wall - side * 0.017, 0.45, mid_z)), false)
		batch.box(_dark_timber, Vector3(0.06, 0.07, run), Transform3D(Basis.IDENTITY, Vector3(wall - side * 0.03, 0.92, mid_z)), false)
		for z: float in [0.5, 3.05, 5.7, 8.42]:
			batch.box(_dark_timber, Vector3(0.12, INSIDE_HEIGHT, 0.14), Transform3D(Basis.IDENTITY, Vector3(wall - side * 0.06, INSIDE_HEIGHT / 2.0, z)), false)
	# Beams across, and one down the middle.
	for z: float in [1.75, 3.05, 5.7]:
		batch.bevel_box(_dark_timber, Vector3(HALF - LEFT, 0.2, 0.17), Transform3D(Basis.IDENTITY, Vector3((LEFT + HALF) / 2.0, 3.35, z)), 0.02, false)
	batch.bevel_box(_dark_timber, Vector3(0.16, 0.16, DEPTH - 1.8), Transform3D(Basis.IDENTITY, Vector3(0.15, 3.52, 1.75 + (DEPTH - 1.8) / 2.0)), 0.02, false)


## The back wall: paper screens either side of the kimono, and a shelf.
func _build_back(batch: MeshBatch) -> void:
	batch.box(_concrete, Vector3(WIDTH, frontage_height, BACK_WALL), Transform3D(Basis.IDENTITY, Vector3(0.0, frontage_height / 2.0, DEPTH + BACK_WALL / 2.0)))
	var z := DEPTH - 0.02
	batch.box(TailorKit.plaster(), Vector3(HALF - LEFT, INSIDE_HEIGHT, 0.02), Transform3D(Basis.IDENTITY, Vector3((LEFT + HALF) / 2.0, INSIDE_HEIGHT / 2.0, z)), false)
	batch.box(_dark_timber, Vector3(HALF - LEFT, 0.14, 0.1), Transform3D(Basis.IDENTITY, Vector3((LEFT + HALF) / 2.0, 2.6, z - 0.03)), false)
	BoozerKit.lattice(batch, Transform3D(Basis(Vector3.UP, PI), Vector3(-2.75, 1.5, z - 0.03)), Vector2(1.7, 2.0), Color(0.62, 0.42, 0.2), _dark_timber, 77)
	for x: float in [-3.62, -1.88, 0.05, 1.98]:
		batch.box(_dark_timber, Vector3(0.12, INSIDE_HEIGHT, 0.1), Transform3D(Basis.IDENTITY, Vector3(x, INSIDE_HEIGHT / 2.0, z - 0.03)), false)


func _build_counter(batch: MeshBatch) -> void:
	var width := COUNTER.y - COUNTER.x
	var mid := (COUNTER.x + COUNTER.y) / 2.0
	var h := COUNTER_HEIGHT
	batch.box(_timber, Vector3(width, h - 0.05, 0.5), Transform3D(Basis.IDENTITY, Vector3(mid, (h - 0.05) / 2.0, COUNTER_Z)), false)
	batch.bevel_box(BoozerKit.wood(Color(0.46, 0.32, 0.23), 0.72), Vector3(width + 0.06, 0.055, 0.7), Transform3D(Basis.IDENTITY, Vector3(mid, h - 0.027, COUNTER_Z)), 0.014, false)
	batch.add_solid(Vector3(width, h, 0.6), Transform3D(Basis.IDENTITY, Vector3(mid, h / 2.0, COUNTER_Z)))
	batch.add_solid(Vector3(HALF - COUNTER.y, 2.6, 0.6), Transform3D(Basis.IDENTITY, Vector3((HALF + COUNTER.y) / 2.0, 1.3, COUNTER_Z)))
	# Panels on the street side, two of them cloth.
	for i in 6:
		var x := COUNTER.x + width * (i + 0.5) / 6.0
		batch.box(_dark_timber, Vector3(0.05, h - 0.08, 0.03), Transform3D(Basis.IDENTITY, Vector3(COUNTER.x + width * i / 6.0 + 0.02, (h - 0.08) / 2.0, COUNTER_Z - 0.26)), false)
		batch.quad_from_sheet(TailorKit.cloths(), Vector2(width / 6.0 - 0.09, h - 0.28), Transform3D(Basis(Vector3.UP, PI), Vector3(x, h / 2.0 - 0.02, COUNTER_Z - 0.256)), TailorKit.uv([1, 0, 15, 1, 0, 15][i]))
	# The plank in the gap: things get slid across it.
	batch.bevel_box(BoozerKit.wood(Color(0.5, 0.36, 0.26), 0.65), Vector3(HATCH.y - HATCH.x + 0.1, 0.035, 0.52), Transform3D(Basis.IDENTITY, Vector3((HATCH.x + HATCH.y) / 2.0, h + 0.014, 0.12)), 0.01, false)
	# On it: folded work with a ticket, shears, a pincushion, reels of thread.
	TailorKit.stack(batch, Vector3(1.98, h, COUNTER_Z - 0.02), Vector2(0.42, 0.34), [3, 0, 8, 2, 4] as Array[int], 0.08)
	TailorKit.stack(batch, Vector3(0.02, h, COUNTER_Z), Vector2(0.4, 0.32), [10, 6] as Array[int], -0.1)
	TailorKit.shears(batch, Transform3D(Basis(Vector3.UP, 0.8), Vector3(0.62, h + 0.012, COUNTER_Z + 0.12)))
	batch.lathe(FurnitureKit.cloth(Color(0.5, 0.07, 0.06)), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.035, 0.0), Vector2(0.05, 0.02), Vector2(0.045, 0.042), Vector2(0.0, 0.055)]), Transform3D(Basis.IDENTITY, Vector3(1.32, h, COUNTER_Z + 0.1)), 14)
	for i in 9:
		var out := Vector3(cos(i * 2.4) * 0.03, 0.045, sin(i * 2.4) * 0.03)
		batch.rod(FurnitureKit.bright_metal(), 0.0012, Vector3(1.32, h, COUNTER_Z + 0.1) + out * 0.8, Vector3(1.32, h + 0.03, COUNTER_Z + 0.1) + out * 1.5)
	var threads: Array[Color] = [Color(0.5, 0.06, 0.05), Color(0.1, 0.17, 0.4), Color(0.7, 0.62, 0.45), Color(0.55, 0.35, 0.08), Color(0.12, 0.22, 0.1), Color(0.05, 0.05, 0.06)]
	batch.box(_pale_timber, Vector3(0.62, 0.02, 0.18), Transform3D(Basis.IDENTITY, Vector3(-0.5, h + 0.01, COUNTER_Z + 0.02)), false)
	for i in 12:
		var at := Vector3(-0.75 + (i % 6) * 0.1, h + 0.02, COUNTER_Z - 0.03 + (i / 6) * 0.1)
		batch.cylinder(FurnitureKit.cloth(threads[(i * 5) % 6]), 0.026, 0.055, Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.034), true, false, 12)
		batch.cylinder(_pale_timber, 0.03, 0.008, Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.066), true, false, 12)
	# A dress form on the end of it, in her best stitching.
	TailorKit.form(batch, Vector3(2.75, h, COUNTER_Z + 0.02), 0.1, TailorKit.sashiko(), 0.2)
	# The tags over the gap hang from a rail.
	batch.rod(_dark_timber, 0.014, Vector3(1.72, 2.63, 0.04), Vector3(0.08, 2.63, 0.04), true)
	for i in 4:
		batch.box(BoozerKit.lit_paper(Color(0.5, 0.4, 0.26), 0.35), Vector3(0.3, 0.5, 0.014), Transform3D(Basis.IDENTITY, Vector3(1.5 - i * 0.4, 2.39, 0.026)), false)


## Shelves of bolts from floor to beam down the wall by the way in.
func _build_bolts(batch: MeshBatch) -> void:
	var x := LEFT + 0.26
	var from := 0.78
	var to := 5.5
	var run := to - from
	var mid := (from + to) / 2.0
	var bays := 4
	for i in bays + 1:
		batch.box(_dark_timber, Vector3(0.44, 2.95, 0.045), Transform3D(Basis.IDENTITY, Vector3(x, 1.475, from + run * i / bays)), false)
	for y: float in [0.1, 0.72, 1.3, 1.86, 2.42, 2.95]:
		batch.box(_timber, Vector3(0.44, 0.035, run), Transform3D(Basis.IDENTITY, Vector3(x, y, mid)), false)
	batch.add_solid(Vector3(0.5, 2.95, run), Transform3D(Basis.IDENTITY, Vector3(x, 1.475, mid)))
	var facing := Basis(Vector3.UP, PI / 2.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 28
	var order: Array[int] = [0, 2, 1, 15, 14, 3, 0, 1, 12, 13, 10, 8, 9, 11, 7, 4, 5, 6]
	for shelf in 5:
		var y: float = [0.1, 0.72, 1.3, 1.86, 2.42][shelf] + 0.018
		for bay in bays:
			var z := from + run * (bay + 0.5) / bays
			var length := run / bays - 0.16
			if (shelf + bay * 2) % 7 == 3:
				# Folded lengths, for a change.
				for pile in 2:
					TailorKit.stack(batch, Vector3(x + 0.02, y, z - 0.27 + pile * 0.52), Vector2(0.36, 0.44), [order[rng.randi() % 18], order[rng.randi() % 18], order[rng.randi() % 18], order[rng.randi() % 18], order[rng.randi() % 18]] as Array[int])
				continue
			var radius := 0.088 if shelf > 0 else 0.1
			for row in 2:
				for k in 2 - row:
					var at := Vector3(x + 0.1 - k * radius * 2.05 - row * radius, y + radius * (1.0 + row * 1.72), z + rng.randf_range(-0.03, 0.03))
					TailorKit.bolt(batch, Transform3D(facing * Basis(Vector3.RIGHT, rng.randf_range(0.0, 0.6)), at), length * rng.randf_range(0.93, 1.0), radius, order[(shelf * 7 + bay * 3 + row * 5 + k * 2) % 18])
	# A few stood in a crock at the end of it.
	batch.lathe(FurnitureKit.paint(Color(0.13, 0.08, 0.06)), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.17, 0.0), Vector2(0.23, 0.15), Vector2(0.24, 0.35), Vector2(0.2, 0.45), Vector2(0.18, 0.44), Vector2(0.18, 0.2)]), Transform3D(Basis.IDENTITY, Vector3(LEFT + 0.32, 0.01, 5.86)), 18)
	for i in 3:
		TailorKit.bolt(batch, Transform3D(Basis(Vector3.UP, i * 2.0) * Basis(Vector3.BACK, PI / 2.0 + 0.1), Vector3(LEFT + 0.32 + cos(i * 2.1) * 0.08, 0.68 + i * 0.03, 5.86 + sin(i * 2.1) * 0.08)), 0.95, 0.055, [2, 5, 9][i])


## The machine under its lamp, her stool, a basket of mending, and the
## finished work on a rail.
func _build_workroom(batch: MeshBatch) -> void:
	TailorKit.machine(batch, Transform3D(Basis.IDENTITY, MACHINE))
	batch.add_solid(Vector3(1.05, 1.1, 0.5), Transform3D(Basis.IDENTITY, MACHINE + Vector3(0.0, 0.55, 0.0)))
	# The lamp's cord and shade.
	batch.rod(FurnitureKit.black_iron(), 0.007, MACHINE + Vector3(-0.12, 1.82, -0.1), MACHINE + Vector3(-0.12, 3.42, -0.1))
	batch.lathe(FurnitureKit.paint(Color(0.05, 0.12, 0.1)), PackedVector2Array([Vector2(0.24, 0.0), Vector2(0.2, 0.05), Vector2(0.07, 0.13), Vector2(0.045, 0.2), Vector2(0.0, 0.21)]), Transform3D(Basis.IDENTITY, MACHINE + Vector3(-0.12, 1.66, -0.1)), 24)
	batch.lathe(MegablockKit.flat(Color(0.75, 0.68, 0.5), 0.6), PackedVector2Array([Vector2(0.0, 0.19), Vector2(0.065, 0.125), Vector2(0.193, 0.047), Vector2(0.234, 0.0)]), Transform3D(Basis.IDENTITY, MACHINE + Vector3(-0.12, 1.66, -0.1)), 24)
	# Dress forms, waiting: one plain, one half dressed.
	TailorKit.form(batch, Vector3(2.35, 0.0, 2.7), 0.78, FurnitureKit.cloth(Color(0.5, 0.43, 0.32)), -0.4)
	TailorKit.form(batch, Vector3(3.2, 0.0, 2.35), 0.84, TailorKit.sashiko(), 0.3)
	for at: Vector3 in [Vector3(2.35, 0.7, 2.7), Vector3(3.2, 0.7, 2.35)]:
		batch.add_solid(Vector3(0.36, 1.4, 0.36), Transform3D(Basis.IDENTITY, at))
	var tape := FurnitureKit.paint(Color(0.75, 0.6, 0.15))
	for side: float in [-1.0, 1.0]:
		batch.box(tape, Vector3(0.016, 0.42, 0.004), Transform3D(Basis(Vector3.UP, -0.4) * Basis(Vector3.BACK, side * 0.12), Vector3(2.35, 1.26, 2.7) + Basis(Vector3.UP, -0.4) * Vector3(side * 0.075, 0.0, -0.137)), false)
	# A rail of finished work across the room, under the beam.
	batch.rod(BoozerKit.brass(), 0.016, Vector3(-2.35, 2.5, 5.7), Vector3(2.0, 2.5, 5.7), true)
	for x: float in [-2.3, -0.1, 1.95]:
		batch.rod(FurnitureKit.black_iron(), 0.008, Vector3(x, 2.5, 5.7), Vector3(x, 3.3, 5.7))


## The big table, a length of cloth half cut on it, and the patterns.
func _build_cutting(batch: MeshBatch) -> void:
	var at := Vector3(2.55, 0.0, 4.45)
	var top := 0.86
	batch.bevel_box(BoozerKit.wood(Color(0.66, 0.48, 0.34), 0.5), Vector3(2.1, 0.06, 1.05), Transform3D(Basis.IDENTITY, at + Vector3(0.0, top, 0.0)), 0.014, false)
	for x: float in [-0.95, 0.95]:
		for z: float in [-0.43, 0.43]:
			batch.box(_timber, Vector3(0.08, top, 0.08), Transform3D(Basis.IDENTITY, at + Vector3(x, top / 2.0, z)), false)
	batch.box(_timber, Vector3(1.95, 0.04, 0.9), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.3, 0.0)), false)
	batch.add_solid(Vector3(2.1, 0.9, 1.05), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.45, 0.0)))
	var flat := Basis(Vector3.RIGHT, -PI / 2.0)
	batch.quad_from_sheet(TailorKit.cloths(), Vector2(1.25, 0.8), Transform3D(Basis(Vector3.UP, 0.04) * flat, at + Vector3(-0.2, top + 0.034, 0.0)), TailorKit.uv(0))
	for piece: Array in [[Vector3(-0.42, 0.0, 0.02), 0, 0.2, 0.6], [Vector3(0.12, 0.0, 0.05), 2, -0.35, 0.55]]:
		batch.quad_from_sheet(TailorKit.patterns(), Vector2.ONE * float(piece[3]), Transform3D(Basis(Vector3.UP, piece[2]) * flat, at + (piece[0] as Vector3) + Vector3(0.0, top + 0.038, 0.0)), _pattern(piece[1]))
	TailorKit.shears(batch, Transform3D(Basis(Vector3.UP, 2.4), at + Vector3(0.5, top + 0.04, -0.2)))
	TailorKit.bolt(batch, Transform3D(Basis(Vector3.UP, 1.45), at + Vector3(0.82, top + 0.12, 0.0)), 0.85, 0.085, 0)
	batch.box(_pale_timber, Vector3(0.9, 0.008, 0.045), Transform3D(Basis(Vector3.UP, 0.1), at + Vector3(-0.3, top + 0.038, -0.42)), false)
	for i in 3:
		TailorKit.bolt(batch, Transform3D(Basis.IDENTITY, at + Vector3(-0.3, 0.42, -0.25 + i * 0.22)), 1.1, 0.095, [8, 4, 13][i])
	TailorKit.stack(batch, at + Vector3(0.6, 0.32, 0.05), Vector2(0.45, 0.4), [10, 12, 7] as Array[int])
	# Paper patterns, pinned and strung all over the wall behind.
	var wall := HALF - 0.03
	batch.rod(FurnitureKit.black_iron(), 0.006, Vector3(wall - 0.05, 2.75, 3.2), Vector3(wall - 0.05, 2.75, 5.6))
	var face := Basis(Vector3.UP, -PI / 2.0)
	for sheet: Array in [[3.55, 2.32, 0, 0.8, 0.03], [4.25, 2.28, 1, 0.74, -0.04], [4.95, 2.33, 2, 0.8, 0.02], [5.45, 2.3, 1, 0.62, 0.06], [3.62, 1.5, 3, 0.7, -0.03], [4.3, 1.47, 2, 0.68, 0.05], [5.05, 1.5, 0, 0.72, -0.05]]:
		batch.quad_from_sheet(TailorKit.patterns(), Vector2.ONE * float(sheet[3]), Transform3D(face * Basis(Vector3.BACK, sheet[4]), Vector3(wall - 0.045 - 0.004 * int(sheet[2]), sheet[1], sheet[0])), _pattern(sheet[2]))


static func _pattern(index: int) -> Rect2:
	return Rect2((index % 2) * 0.5, (index / 2) * 0.5, 0.5, 0.5)


## The wet corner: two vats sunk in a stand, a lamp's worth of drips, and
## lengths hung to dry.
func _build_dyeing(batch: MeshBatch) -> void:
	var stone := FukuGrime.dirty(Color(0.2, 0.2, 0.22), 0.5)
	batch.box(stone, Vector3(1.9, 0.05, 2.3), Transform3D(Basis.IDENTITY, Vector3(3.02, 0.03, 7.3)), false)
	for vat: Array in [[Vector3(3.35, 0.05, 7.85), Color(0.02, 0.035, 0.13)], [Vector3(2.45, 0.05, 7.95), Color(0.2, 0.02, 0.02)]]:
		var foot: Vector3 = vat[0]
		batch.lathe(FurnitureKit.paint(Color(0.15, 0.085, 0.055)), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.26, 0.0), Vector2(0.37, 0.25), Vector2(0.4, 0.5), Vector2(0.36, 0.7), Vector2(0.39, 0.75), Vector2(0.35, 0.76), Vector2(0.33, 0.68)]), Transform3D(Basis.IDENTITY, foot), 28)
		batch.cylinder(MegablockKit.flat(vat[1], 0.06), 0.35, 0.01, Transform3D(Basis.IDENTITY, foot + Vector3.UP * 0.66), true, false, 28)
		batch.add_solid(Vector3(0.7, 0.76, 0.7), Transform3D(Basis.IDENTITY, foot + Vector3.UP * 0.38))
		batch.rod(_pale_timber, 0.016, foot + Vector3(0.1, 0.4, 0.05), foot + Vector3(-0.28, 1.25, -0.12), true)
	var cane := MegablockKit.flat(Color(0.32, 0.25, 0.13), 0.7)
	for z: float in [6.75, 7.6]:
		batch.rod(cane, 0.022, Vector3(2.02, 2.52, z), Vector3(HALF, 2.52, z), true)
	# Shelf of dye jars.
	batch.box(_timber, Vector3(0.24, 0.03, 1.5), Transform3D(Basis.IDENTITY, Vector3(HALF - 0.16, 1.45, 6.75)), false)
	var i := 0
	for id: String in Tailoring.DYES:
		var jar := Vector3(HALF - 0.16, 1.465, 6.12 + i * 0.25)
		batch.lathe(FurnitureKit.paint((Tailoring.DYES[id]["color"] as Color) * 0.8), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.075, 0.06), Vector2(0.07, 0.15), Vector2(0.045, 0.18), Vector2(0.05, 0.2), Vector2(0.0, 0.2)]), Transform3D(Basis.IDENTITY, jar), 14)
		batch.cylinder(FurnitureKit.cloth(TailorKit.CREAM), 0.055, 0.03, Transform3D(Basis.IDENTITY, jar + Vector3.UP * 0.205), true, false, 14)
		i += 1


## Where she lives: mats on a step, a table, her bed rolled up behind a screen.
func _build_platform(batch: MeshBatch) -> void:
	var area := PLATFORM
	var h := PLATFORM_HEIGHT
	var middle := area.get_center()
	batch.box(_timber, Vector3(area.size.x, h - 0.05, area.size.y), Transform3D(Basis.IDENTITY, Vector3(middle.x, (h - 0.05) / 2.0, middle.y)))
	batch.bevel_box(BoozerKit.wood(Color(0.4, 0.28, 0.2), 0.75), Vector3(area.size.x + 0.06, 0.07, 0.14), Transform3D(Basis.IDENTITY, Vector3(middle.x + 0.03, h - 0.03, area.position.y + 0.04)), 0.015, false)
	batch.bevel_box(BoozerKit.wood(Color(0.4, 0.28, 0.2), 0.75), Vector3(0.12, 0.07, area.size.y), Transform3D(Basis.IDENTITY, Vector3(area.end.x + 0.0, h - 0.03, middle.y)), 0.015, false)
	var each := Vector2((area.size.x - 0.08) / 4.0, area.size.y - 0.14)
	for i in 4:
		var x := area.position.x + each.x * (i + 0.5) + 0.01
		batch.quad_from_sheet(TailorKit.tatami(), Vector2(each.x - 0.006, each.y), Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(x, h + 0.004, area.position.y + 0.12 + each.y / 2.0)), Rect2(0.0, 0.0, 1.0, 1.0))
	# A step up, and her sandals on it.
	batch.bevel_box(_timber, Vector3(0.9, 0.17, 0.32), Transform3D(Basis.IDENTITY, Vector3(-1.5, 0.085, area.position.y - 0.2)), 0.015)
	for side: float in [-0.07, 0.07]:
		batch.bevel_box(MegablockKit.flat(Color(0.35, 0.26, 0.14), 0.9), Vector3(0.095, 0.022, 0.24), Transform3D(Basis(Vector3.UP, side), Vector3(-1.5 + side, 0.185, area.position.y - 0.2)), 0.009, false)
		batch.rod(FurnitureKit.cloth(Color(0.45, 0.06, 0.05)), 0.006, Vector3(-1.5 + side, 0.215, area.position.y - 0.13), Vector3(-1.53 + side, 0.2, area.position.y - 0.22))
	# Cushions either side of the table, and tea on it.
	var table := Vector3(-1.75, h, 7.15)
	for side: float in [-1.0, 1.0]:
		batch.bevel_box(TailorKit.sashiko() if side < 0.0 else FurnitureKit.cloth(Color(0.4, 0.07, 0.06)), Vector3(0.5, 0.075, 0.48), Transform3D(Basis(Vector3.UP, side * 0.12), table + Vector3(side * 0.82, 0.04, 0.02)), 0.035, false)
	var glaze := FurnitureKit.paint(Color(0.1, 0.16, 0.14))
	# (_build_models puts the table there: this is what's on it.)
	var up := table + Vector3(0.0, 0.445, 0.0)
	batch.lathe(glaze, PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.055, 0.0), Vector2(0.085, 0.04), Vector2(0.075, 0.085), Vector2(0.035, 0.105), Vector2(0.012, 0.11), Vector2(0.014, 0.125), Vector2(0.0, 0.13)]), Transform3D(Basis.IDENTITY, up + Vector3(-0.12, 0.0, 0.05)), 18)
	batch.rod(glaze, 0.011, up + Vector3(-0.05, 0.045, 0.05), up + Vector3(0.0, 0.095, 0.05), true)
	TailorKit._ring(batch, _dark_timber, Transform3D(Basis.IDENTITY, up + Vector3(-0.12, 0.13, 0.05)), 0.055, 0.005)
	for spot: Vector3 in [Vector3(0.16, 0.0, -0.06), Vector3(0.2, 0.0, 0.12)]:
		batch.lathe(FurnitureKit.paint(Color(0.45, 0.4, 0.3)), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.025, 0.0), Vector2(0.034, 0.05), Vector2(0.03, 0.05), Vector2(0.022, 0.01), Vector2(0.0, 0.01)]), Transform3D(Basis.IDENTITY, up + spot), 14)
	# The bed, rolled.
	for i in 2:
		TailorKit.bolt(batch, Transform3D(Basis(Vector3.UP, 0.05), Vector3(-3.05, h + 0.17 + i * 0.27, 8.12 - i * 0.03)), 0.95, 0.17 - i * 0.04, [3, 2][i])


func _build_models() -> void:
	var h := PLATFORM_HEIGHT
	var table := GrimeKit.model(self, "small_wooden_table_01", Vector3(-1.75, h, 7.15), 0.0, 0.85, true)
	if table:
		# Whatever height it is, the tea's at 44.5 cm.
		var bounds := GrimeKit.bounds_of(table)
		table.scale.y *= 0.44 / maxf(bounds.size.y * table.scale.y, 0.01)
	GrimeKit.model(self, "chinese_screen_panels", Vector3(-3.0, h, 7.62), 188.0, 0.92, false)
	TailorKit.age(GrimeKit.model(self, "vintage_wooden_drawer_01", Vector3(-0.42, h, 8.18), 180.0, 1.0, true), Color(0.5, 0.42, 0.36))
	GrimeKit.model(self, "ornate_mirror_01", Vector3(HALF - 0.09, 0.95, 1.6), -90.0, 1.0, false)
	GrimeKit.model(self, "folding_wooden_stool", MACHINE + Vector3(0.0, 0.0, 0.62), 0.0, 1.0, true)
	GrimeKit.model(self, "wicker_basket_01", Vector3(-0.78, 0.0, 3.55), 20.0, 1.3, false)
	GrimeKit.model(self, "wooden_bucket_02", Vector3(3.45, 0.055, 6.75), 20.0, 1.0, true)
	GrimeKit.model(self, "wooden_bucket_02", Vector3(2.75, 0.055, 7.1), 140.0, 0.85, false)
	GrimeKit.model(self, "wall_clock", Vector3(-0.9, 2.95, DEPTH - 0.05), 180.0, 1.0, false)
	# Work on the machine, off the back of it, and over the stool.
	TailorKit.hang(self, TailorKit.cloths(), Transform3D(Basis(Vector3.UP, 0.1), MACHINE + Vector3(-0.2, 0.775, 0.235)), Vector2(0.5, 0.6), TailorKit.uv(2), 0.025, 4)
	_cloth_on_machine()
	# The kimono she won't sell.
	TailorKit.kimono_stand(self, Vector3(1.02, 1.88, DEPTH - 0.45), 180.0)
	# Finished work, hung along the rail.
	var jobs: Array[int] = [0, 10, 1, 8, 5]
	for i in jobs.size():
		TailorKit.hang(self, TailorKit.cloths(), Transform3D(Basis(Vector3.UP, 1.2 + 0.12 * (i % 3)), Vector3(-1.9 + i * 0.27, 2.47, 5.7)), Vector2(0.5, 0.62), TailorKit.uv(jobs[i]), 0.03, i)
	# Drying over the vats.
	var wet: Array = [[2.35, 6.75, 1.35, 0], [2.95, 6.75, 1.5, 14], [3.6, 6.75, 1.3, 0], [2.6, 7.6, 1.1, 4], [3.35, 7.6, 1.2, 5]]
	for i in wet.size():
		var piece: Array = wet[i]
		TailorKit.slung(self, TailorKit.cloths(), Transform3D(Basis(Vector3.UP, PI), Vector3(piece[0], 2.52, piece[1])), Vector2(0.52, piece[2] * 0.8), 0.6, TailorKit.uv(piece[3]), i * 3)
	# Long swags over the beams.
	for swag: Array in [[-1.95, 3.05, 14], [-0.6, 1.75, 2], [2.5, 3.05, 5]]:
		TailorKit.slung(self, TailorKit.cloths(), Transform3D(Basis(Vector3.UP, PI), Vector3(swag[0], 3.47, swag[1])), Vector2(0.75, 0.75), 0.45, TailorKit.uv(swag[2]), int(swag[0] * 7.0))
	# Her curtain goes back up over the gate once it's open.
	var batch := MeshBatch.new()
	var curtain := Node3D.new()
	curtain.name = "Noren"
	add_child(curtain)
	TailorKit.noren(curtain, batch, Transform3D(Basis(Vector3.UP, PI), Vector3((GATE.x + GATE.y) / 2.0, 2.27, -0.02)), Vector2(1.16, 0.62), "仕立", 0, Color(0.9, 0.86, 0.74))
	batch.build(curtain, "Rod")
	_free_glow.append(curtain)
	_wear_in()
	# Grime, out and in.
	for stain: Array in [["leak", Vector3(-3.0, 6.9, -0.05), Vector2(1.3, 2.4)], ["rust_streak", Vector3(3.2, 6.6, -0.05), Vector2(1.0, 2.6)], ["dirt", Vector3(-3.66, 0.6, -0.1), Vector2(0.5, 1.1)], ["dirt", Vector3(3.66, 0.6, -0.1), Vector2(0.5, 1.1)]]:
		MegablockKit.wall_decal(self, stain[0], stain[1], stain[2], 180.0)
	for stain: Array in [["dirt", Vector3(-1.6, 0.018, 1.8), Vector3(2.4, 0.0, 2.6)], ["puddle", Vector3(2.9, 0.06, 6.9), Vector3(1.3, 0.0, 1.0)], ["dirt", Vector3(0.6, 0.018, 5.2), Vector3(2.6, 0.0, 1.6)], ["dirt", Vector3(0.6, 0.0, -1.1), Vector3(3.2, 0.0, 1.8)]]:
		MegablockKit.decal(self, stain[0], stain[1], stain[2], (stain[1] as Vector3).x * 40.0)
	MegablockKit.litter(self, Vector3(-2.4, 0.0, -1.0), 1.1, 10, 5281)


## What years of damp, smoke and no money have done to it.
func _wear_in() -> void:
	# Out front: rust off the brackets and down the sign, soot under the eave.
	for stain: Array in [
		["rust_streak", Vector3(-2.3, 5.05, -0.325), Vector2(0.7, 1.35)], ["leak", Vector3(0.9, 5.05, -0.325), Vector2(1.5, 1.35)], ["rust_streak", Vector3(2.0, 5.05, -0.325), Vector2(0.5, 1.3)],
		["leak", Vector3(0.6, 6.7, -0.02), Vector2(1.3, 2.2)], ["water_mould", Vector3(-0.7, 6.3, -0.02), Vector2(1.1, 1.0)],
	]:
		MegablockKit.wall_decal(self, stain[0], stain[1], stain[2], 180.0)
	# Damp down both walls and the back. Nothing dries in the hive.
	var left := LEFT + 0.024
	var right := HALF - 0.024
	var back := DEPTH - 0.034
	for stain: Array in [
		["leak", Vector3(right, 2.5, 4.3), Vector2(1.7, 2.3), -90.0], ["water_mould", Vector3(right, 1.6, 5.1), Vector2(1.0, 1.1), -90.0], ["leak", Vector3(right, 2.6, 7.0), Vector2(1.9, 1.9), -90.0], ["water_mould", Vector3(right, 1.7, 7.8), Vector2(1.1, 1.3), -90.0],
		["water_mould", Vector3(right, 2.8, 2.2), Vector2(1.3, 1.1), -90.0],
		["leak", Vector3(left, 2.6, 7.1), Vector2(1.8, 1.9), 90.0], ["water_mould", Vector3(left, 1.9, 6.4), Vector2(1.0, 1.2), 90.0],
		["leak", Vector3(2.8, 2.0, back), Vector2(1.5, 2.2), 180.0], ["leak", Vector3(-0.8, 2.0, back), Vector2(1.6, 2.2), 180.0], ["water_mould", Vector3(1.4, 3.05, back), Vector2(1.0, 0.8), 180.0], ["leak", Vector3(-2.7, 3.1, back), Vector2(1.6, 0.9), 180.0],
	]:
		MegablockKit.wall_decal(self, stain[0], stain[1], stain[2], stain[3])
	# Underfoot, and a roof that drips into a bucket.
	for stain: Array in [
		["dirt", Vector3(0.4, 0.018, 2.9), Vector3(3.4, 0.0, 2.4)], ["oil", Vector3(-0.9, 0.019, 3.3), Vector3(1.0, 0.0, 0.9)], ["dirt", Vector3(-1.6, 0.02, 4.6), Vector3(2.2, 0.0, 2.2)], ["dirt", Vector3(2.7, 0.02, 4.4), Vector3(2.0, 0.0, 2.2)],
		["puddle", Vector3(1.15, 0.021, 5.95), Vector3(1.1, 0.0, 0.9)], ["dirt", Vector3(-1.75, PLATFORM_HEIGHT + 0.01, 6.8), Vector3(2.4, 0.0, 1.4)],
	]:
		MegablockKit.decal(self, stain[0], stain[1], stain[2], (stain[1] as Vector3).z * 70.0)
	GrimeKit.model(self, "wooden_bucket_02", Vector3(1.15, 0.015, 6.05), 75.0, 0.8, true)
	# Offcuts and paper nobody's swept, swept into heaps.
	MegablockKit.litter(self, Vector3(-0.6, 0.02, 3.9), 0.8, 8, 733)
	MegablockKit.litter(self, Vector3(1.9, 0.02, 5.1), 1.0, 14, 734)
	# What Dagbore's men had started packing, and never came back for.
	GrimeKit.model(self, "cardboard_box_01", Vector3(3.35, 0.0, 1.55), 24.0, 1.0, false)
	TailorKit.age(GrimeKit.model(self, "plastic_crate_03", Vector3(-1.95, 0.0, 5.25), -12.0, 1.0, true), Color(0.45, 0.4, 0.36))
	# Patches: tin over the plaster, planks over the hole in the floor.
	var batch := MeshBatch.new()
	var tin := MegablockKit.rusted_metal()
	batch.box(tin, Vector3(0.006, 0.8, 1.05), Transform3D(Basis(Vector3.RIGHT, 0.05), Vector3(LEFT + 0.03, 1.75, 7.35)), false)
	batch.box(tin, Vector3(0.95, 0.7, 0.006), Transform3D(Basis(Vector3.BACK, -0.06), Vector3(2.75, 3.05, DEPTH - 0.045)), false)
	batch.box(tin, Vector3(1.1, 0.02, 0.55), Transform3D(Basis(Vector3.RIGHT, 0.5) * Basis(Vector3.UP, 0.04), Vector3(1.45, 3.69, -0.55)), false)
	for i in 3:
		batch.box(FukuGrime.dirty(Color(0.36, 0.3, 0.23), 0.9), Vector3(0.95, 0.016, 0.15), Transform3D(Basis(Vector3.UP, 0.06 - i * 0.05), Vector3(0.75, 0.024, 4.35 + i * 0.18)), false)
	batch.build(self, "Patches")


## The cloth lying across the machine's bed, under the needle.
func _cloth_on_machine() -> void:
	var batch := MeshBatch.new()
	batch.quad_from_sheet(TailorKit.cloths(), Vector2(0.5, 0.3), Transform3D(Basis(Vector3.UP, 0.1) * Basis(Vector3.RIGHT, -PI / 2.0), MACHINE + Vector3(-0.2, 0.812, 0.09)), TailorKit.uv(2, Rect2(0.0, 0.0, 1.0, 0.5)))
	batch.build(self, "Work", false)


func _build_lights() -> void:
	# While the front's padlocked: the lamp she sews by, one at the gap, and
	# what's over the door.
	_day_lights.append(_lamp("SewingLamp", MACHINE + Vector3(-0.12, 1.62, -0.1), TailorKit.LAMP, 2.6, 5.2))
	_day_glow.append(_bulb(MACHINE + Vector3(-0.12, 1.72, -0.1), 0.042, 5.0))
	_day_lights.append(_lamp("GapLamp", Vector3(0.95, 2.3, 0.72), TailorKit.LAMP, 2.2, 3.8))
	_day_glow.append(_bulb(Vector3(0.95, 2.42, 0.75), 0.03, 4.0))
	_day_lights.append(_lamp("SignLamp", Vector3(-0.4, 5.3, -2.1), Color(1.0, 0.86, 0.66), 2.4, 6.0))
	for x: float in [-3.62, 3.62]:
		var lantern := BoozerKit.lantern(self, Vector3(x, 3.02, -0.72), 0.78, Color(1.0, 0.6, 0.26))
		for side: float in [1.0, -1.0]:
			TailorKit.words(lantern, "春日", Vector3(0.0, -0.39, side * 0.276), 0.0 if side > 0.0 else 180.0, 0.22, Color(0.05, 0.015, 0.01), true, true)
		_day_glow.append(lantern)
		_day_lights.append(_lamp("LanternLight", Vector3(x * 0.95, 2.6, -1.15), Color(1.0, 0.62, 0.32), 1.5, 4.0))
	# Once it's open: paper lanterns down the shop, and a lamp for the kimono.
	for spot: Array in [[Vector3(-1.75, 3.2, 1.9), 0.5], [Vector3(2.45, 3.2, 4.35), 0.55], [Vector3(-1.9, 3.1, 6.6), 0.6]]:
		var paper := BoozerKit.lantern(self, spot[0], spot[1], Color(1.0, 0.74, 0.42))
		_free_glow.append(paper)
		var cord := MeshBatch.new()
		cord.rod(FurnitureKit.black_iron(), 0.006, spot[0], Vector3(spot[0].x, INSIDE_HEIGHT, spot[0].z))
		cord.build(self, "Cord", false)
		_free_lights.append(_lamp("Lantern", (spot[0] as Vector3) + Vector3(0.0, -0.75, -0.3), Color(1.0, 0.76, 0.48), 2.3, 5.0))
	_free_lights.append(_lamp("KimonoLamp", Vector3(1.05, 2.5, 7.0), Color(1.0, 0.88, 0.7), 1.9, 3.4))
	_free_lights.append(_lamp("DyeLamp", Vector3(2.9, 2.75, 7.2), Color(0.8, 0.88, 1.0), 1.3, 3.2))


func _bulb(at: Vector3, radius: float, strength: float) -> MeshInstance3D:
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.4
	ball.radial_segments = 14
	ball.rings = 7
	ball.material = MegablockKit.glow(Color(1.0, 0.8, 0.5), strength)
	var bulb := MeshInstance3D.new()
	bulb.name = "Bulb"
	bulb.mesh = ball
	bulb.position = at
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bulb, true)
	return bulb


func _lamp(node_name: String, at: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.name = node_name
	lamp.position = at
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = reach
	lamp.shadow_enabled = false
	PracticalLight.make(lamp, PracticalLight.Kind.STEADY)
	add_child(lamp, true)
	return lamp


func _wall(batch: MeshBatch, x0: float, x1: float, y0: float, y1: float) -> void:
	batch.box(_concrete, Vector3(x1 - x0, y1 - y0, FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) / 2.0, (y0 + y1) / 2.0, FRONT_WALL / 2.0)))
