class_name SumiBa
extends Node3D
## The Sumi-ba (墨場, "ink place"): Sumire Onda's tattoo room on the west side
## between RuneTech and the corner. Concrete inside the door, then tatami,
## and flash from the floor to the ceiling. Built like the other single
## units (the node on the front line, centred, concourse toward -Z, the unit
## running back to +Z).
##
## She'll put one tattoo on you, by hand, for good (Tattoos). It costs Kin
## and some of the strange metal out of Deep Shaft 7, which she grinds for
## the colour, and takes SITTING hours on the mat (TattooSession), so she
## won't start one she can't finish by curfew. It shows on your skin from
## then on (TattooInk), and in the mirror by the mats.
##
## She used to ink the Kronos Kings, till she refused one of them. Their
## crown's still on the wall, for anyone who's a Rep.
##
## It keeps the hive's hours (ShopHours).
##
## DialogueState flags: "inked" (you've had yours), "sumi_kings" (she's told
## you about the one she refused).

const GROUP := "sumi_ba"
## Which side and shop slot of the megablock it takes (Megablock skips the shop there).
const SIDE := 3
const SLOT := 7
## What its hours go by (ShopHours, NpcErrands). She doesn't trade.
const PLACE := "sumi_ba"
const WIDTH := Shop.WIDTH
const DEPTH := Shop.DEPTH
const FRONT_WALL := Shop.FRONT_WALL
const BACK_WALL := Shop.BACK_WALL
const SIDE_WALL := Shop.SIDE_WALL
const CEILING := 3.75
const LEFT := -WIDTH / 2.0 + SIDE_WALL
const RIGHT := WIDTH / 2.0
const DOOR := Vector2(-3.1, -1.5)
const DOOR_HEIGHT := 2.55
const WINDOW := Vector2(-1.0, 3.3)
const WINDOW_Y := Vector2(0.45, 2.55)
## The bay of the window with no paper in it.
const OPEN_BAY := Vector2(0.45, 1.85)
const SHUTTER_WIDTH := 7.2
const SHUTTER_HEIGHT := 2.75
## Where the tatami starts, how high it is, and the step up to it.
const MATS_Z := 3.2
const MATS_UP := 0.3
const STEP := 0.72
## The futon she works at: its middle, long side along X, head toward +X.
const FUTON := Vector3(1.35, MATS_UP, 5.75)
const FUTON_SIZE := Vector2(2.1, 0.9)
const MIRROR := Vector3(RIGHT - 0.12, MATS_UP, 3.95)
const KEEPER := Vector3(-0.35, MATS_UP, 3.95)
## Hours on the mat.
const SITTING := 5.0
## And time to get your shirt on before the shutter's down.
const SPARE := 0.25
const KINGS_STANDING := 10
const DWELLERS_STANDING := -6

@export var frontage_height := Megablock.CEILING

var hours: ShopHours
var keeper: Npc
var mirror: DagboreSpot

var _player: Node3D
var _day_lights: Array[Light3D] = []
var _concrete: Material
var _timber: Material
var _plaster: Material
var _rng := RandomNumberGenerator.new()
var _look_in := 0.0


static func takes_slot(side: int, slot: int) -> bool:
	return side == SIDE and slot == SLOT


## The unit's centre along its side's X.
static func center_x() -> float:
	return -Megablock.SHOP_FRONT + Megablock.SLOT_WIDTH * (SLOT + 0.5)


## True for anything `margin` metres or nearer to the front at `x` along
## `side`, so the megablock keeps its posters, tags, vents and rubbish off it.
static func covers(side: int, x: float, margin := 0.6) -> bool:
	return side == SIDE and absf(x - center_x()) < WIDTH / 2.0 + margin


static func find(tree: SceneTree) -> SumiBa:
	return tree.get_first_node_in_group(GROUP) as SumiBa if tree else null


func _ready() -> void:
	add_to_group(GROUP)
	add_to_group(DialogueBox.ACTION_GROUP)
	_rng.seed = 893
	_concrete = MegablockKit.concrete()
	_timber = TattooKit.timber()
	_plaster = MegablockKit.flat(Color(0.3, 0.25, 0.185), 0.95)
	# In parts, since the web renderer only lights each mesh with the nearest
	# few lamps.
	for part: Array in [["Front", _build_frontage], ["Eave", _build_eave], ["Shell", _build_shell], ["Mats", _build_mats], ["FlashLeft", _build_flash_left], ["FlashRight", _build_flash_right], ["Strings", _build_strings], ["Alcove", _build_back], ["Mat", _build_futon], ["InkShelves", _build_ink_shelves], ["Bench", _build_bench]]:
		var batch := MeshBatch.new()
		(part[1] as Callable).call(batch)
		batch.build(self, part[0])
	_build_signs()
	_build_furniture()
	_build_lights()
	_build_mirror()
	_place_keeper()
	_build_hours()
	TattooKit.own_fonts(self)


func _process(delta: float) -> void:
	_look_in -= delta
	if keeper == null and _look_in <= 0.0:
		_look_in = 0.5
		keeper_in(hours.is_open)


# --- What she does ---------------------------------------------------------------

## Called by DialogueBox for a choice with "do".
func dialogue_action(action: String, player: Node) -> String:
	match action:
		"sumi_ask":
			return _can_start(player)
		"sumi_dragon", "sumi_carp", "sumi_tortoise", "sumi_crown":
			# Once the conversation's closed.
			TattooSession.begin.call_deferred(self, player, action.trim_prefix("sumi_"))
	return ""


## The line she turns you down with (SumiLines), or "" if she'll do it now.
func _can_start(player: Node) -> String:
	if (player.get("progression") as Progression).ink != "":
		return "one_only"
	if TattooSession.in_trouble(player):
		return "trouble"
	var clock := HiveClock.find(get_tree())
	if clock and clock.hour + SITTING > HiveClock.CURFEW_START - SPARE:
		return "too_late"
	return ""


## It's done: `design` is on `player` for good.
func finish(player: Node, design: String) -> void:
	(player.get("progression") as Progression).ink = design
	DialogueState.set_flag("inked")
	if design == "crown":
		var relations: Relations = player.get("relations")
		relations.change("kronos_kings", KINGS_STANDING)
		relations.change("heights_dwellers", DWELLERS_STANDING)


## Sumire's at her mats by day and gone home by night.
func keeper_in(here: bool) -> void:
	if keeper == null:
		keeper = _find_keeper()
	if keeper == null:
		return
	keeper.visible = here
	keeper.process_mode = Node.PROCESS_MODE_INHERIT if here else Node.PROCESS_MODE_DISABLED


func _on_hours_changed(open: bool) -> void:
	for light in _day_lights:
		light.visible = open
	keeper_in(open)


func _find_keeper() -> Npc:
	for node in get_tree().get_nodes_in_group("npcs"):
		if node is Npc and (node as Npc).npc_id == "sumire":
			dress((node as Npc).model)
			return node as Npc
	return null


## Her own arms are her best advertisement. And her hair's up, with a needle
## through it.
static func dress(model: CharacterModel) -> void:
	TattooInk.apply(model, "carp")
	var skeleton := model.get_skeleton()
	if skeleton == null:
		return
	var bone := skeleton.find_bone("head")
	if bone == -1:
		return
	var pin := BoneAttachment3D.new()
	pin.name = "HairPin"
	pin.bone_name = "head"
	skeleton.add_child(pin)
	# In the rest pose, facing +Z, the crown of the head's at about y 1.88.
	var batch := MeshBatch.new()
	var rest := skeleton.get_bone_global_rest(bone).affine_inverse()
	var hair := MegablockKit.flat(Color(0.022, 0.018, 0.02), 0.55)
	var bun := PackedVector2Array()
	for i in 9:
		var angle := PI * i / 8.0 - PI / 2.0
		bun.append(Vector2(maxf(cos(angle), 0.0) * 0.052, sin(angle) * 0.042))
	batch.lathe(hair, bun, rest * Transform3D(Basis(Vector3.RIGHT, -0.7), Vector3(0.0, 1.875, -0.02)), 14)
	TattooKit.needle(batch, rest * Transform3D(Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.RIGHT, 0.35), Vector3(0.0, 1.885, -0.025)))
	batch.build(pin, "Bun")


# --- Front -------------------------------------------------------------------------

func _build_frontage(batch: MeshBatch) -> void:
	var half := WIDTH / 2.0
	var h := frontage_height
	for span: Vector2 in [Vector2(-half, DOOR.x), Vector2(DOOR.y, WINDOW.x), Vector2(WINDOW.y, half)]:
		_wall(batch, span.x, span.y, 0.0, h)
	_wall(batch, DOOR.x, DOOR.y, DOOR_HEIGHT, h)
	_wall(batch, WINDOW.x, WINDOW.y, 0.0, WINDOW_Y.x)
	_wall(batch, WINDOW.x, WINDOW.y, WINDOW_Y.y, h)
	# Charred boards over the concrete, up to the eave, with battens.
	var char_wood := BoozerKit.wood(Color(0.16, 0.13, 0.13), 0.6)
	for span: Vector2 in [Vector2(-half + 0.02, DOOR.x), Vector2(DOOR.y, WINDOW.x), Vector2(WINDOW.y, half - 0.02)]:
		batch.box(char_wood, Vector3(span.y - span.x, DOOR_HEIGHT, 0.04), Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2.0, DOOR_HEIGHT / 2.0, -0.02)), false)
	batch.box(char_wood, Vector3(WINDOW.y - WINDOW.x, WINDOW_Y.x, 0.04), Transform3D(Basis.IDENTITY, Vector3((WINDOW.x + WINDOW.y) / 2.0, WINDOW_Y.x / 2.0, -0.02)), false)
	batch.box(char_wood, Vector3(WIDTH - 0.04, 3.7 - DOOR_HEIGHT, 0.04), Transform3D(Basis.IDENTITY, Vector3(0.0, (3.7 + DOOR_HEIGHT) / 2.0, -0.02)), false)
	batch.box(_timber, Vector3(WINDOW.y - WINDOW.x + 0.2, 0.09, FRONT_WALL + 0.16), Transform3D(Basis.IDENTITY, Vector3((WINDOW.x + WINDOW.y) / 2.0, WINDOW_Y.x, FRONT_WALL / 2.0)), false)
	for x: float in [DOOR.x, DOOR.y, WINDOW.x, WINDOW.y]:
		batch.box(_timber, Vector3(0.12, DOOR_HEIGHT, FRONT_WALL + 0.1), Transform3D(Basis.IDENTITY, Vector3(x, DOOR_HEIGHT / 2.0, FRONT_WALL / 2.0)), false)
	batch.box(_timber, Vector3(WINDOW.y - DOOR.x + 0.2, 0.14, FRONT_WALL + 0.12), Transform3D(Basis.IDENTITY, Vector3((DOOR.x + WINDOW.y) / 2.0, DOOR_HEIGHT + 0.03, FRONT_WALL / 2.0)), false)
	# Paper lattice either side of an open bay you can see the flash through.
	var out := Basis(Vector3.UP, PI)
	var y := (WINDOW_Y.x + WINDOW_Y.y) / 2.0
	var tall := WINDOW_Y.y - WINDOW_Y.x - 0.08
	for bay: Vector2 in [Vector2(WINDOW.x, OPEN_BAY.x), Vector2(OPEN_BAY.y, WINDOW.y)]:
		var size := Vector2(bay.y - bay.x - 0.1, tall)
		var at := Transform3D(out, Vector3((bay.x + bay.y) / 2.0, y, 0.14))
		BoozerKit.lattice(batch, at, size, Color(0.62, 0.5, 0.34), _timber, 5 + int(bay.y))
		BoozerKit.lattice(batch, Transform3D(Basis.IDENTITY, Vector3(at.origin.x, y, 0.16)), size, Color(0.3, 0.21, 0.12), _timber, 9 + int(bay.y))
	var bars := 9
	for k in bars:
		var x := lerpf(OPEN_BAY.x, OPEN_BAY.y, float(k) / (bars - 1))
		batch.box(_timber, Vector3(0.075 if k in [0, bars - 1] else 0.032, tall, 0.06), Transform3D(Basis.IDENTITY, Vector3(x, y, 0.15)), false)
	batch.add_solid(Vector3(WINDOW.y - WINDOW.x, WINDOW_Y.y - WINDOW_Y.x, 0.1), Transform3D(Basis.IDENTITY, Vector3((WINDOW.x + WINDOW.y) / 2.0, y, FRONT_WALL / 2.0)))
	# A stone step, and salt in two little heaps, against whatever it is.
	batch.box(MegablockKit.flat(Color(0.17, 0.17, 0.165), 0.9), Vector3(1.75, 0.03, 0.6), Transform3D(Basis.IDENTITY, Vector3((DOOR.x + DOOR.y) / 2.0, 0.012, -0.36)), false)
	for x: float in [DOOR.x - 0.14, DOOR.y + 0.14]:
		batch.cylinder(MegablockKit.flat(Color(0.12, 0.16, 0.3), 0.25), 0.07, 0.015, Transform3D(Basis.IDENTITY, Vector3(x, 0.01, -0.42)))
		batch.lathe(MegablockKit.flat(Color(0.8, 0.8, 0.78), 0.9), PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.03, 0.045), Vector2(0.0, 0.08)]), Transform3D(Basis.IDENTITY, Vector3(x, 0.016, -0.42)), 10)


func _build_eave(batch: MeshBatch) -> void:
	TattooKit.eave(batch, Transform3D(Basis(Vector3.UP, PI), Vector3(0.0, 3.72, 0.0)), WIDTH - 0.3, 1.15, 0.5)
	# Boards across the shutter's box and down its rails, and a strip of cloth
	# where it comes out.
	batch.box(BoozerKit.wood(Color(0.2, 0.16, 0.15), 0.6), Vector3(7.86, 0.5, 0.05), Transform3D(Basis.IDENTITY, Vector3(0.0, 2.98, -0.52)), false)
	batch.box(FurnitureKit.cloth(TattooKit.INDIGO), Vector3(7.5, 0.26, 0.02), Transform3D(Basis.IDENTITY, Vector3(0.0, 2.62, -0.5)), false)
	var chalk := FurnitureKit.cloth(Color(0.6, 0.58, 0.52))
	for k in 26:
		for ring in 2:
			var arc := 0.12 - ring * 0.045
			for bit in 6:
				var a := PI * bit / 6.0
				var b := PI * (bit + 1) / 6.0
				var foot := Vector3(-3.61 + k * 0.289, 2.515, -0.512)
				batch.rod(chalk, 0.005, foot + Vector3(cos(a), sin(a), 0.0) * arc, foot + Vector3(cos(b), sin(b), 0.0) * arc)
	for x: float in [-3.72, 3.72]:
		batch.box(_timber, Vector3(0.24, 2.78, 0.06), Transform3D(Basis.IDENTITY, Vector3(x, 1.39, -0.29)), false)
	# The board over it, hung on chains and tipped toward you.
	var tip := Basis(Vector3.RIGHT, -0.13)
	var at := Vector3(0.72, 4.72, -0.42)
	batch.box(MegablockKit.flat(Color(0.035, 0.025, 0.022), 0.4), Vector3(5.5, 1.36, 0.1), Transform3D(tip, at), false)
	batch.box(BoozerKit.wood(Color(0.2, 0.12, 0.1), 0.35), Vector3(5.3, 1.16, 0.12), Transform3D(tip, at), false)
	for x: float in [-2.7, 2.7]:
		batch.box(BoozerKit.brass(), Vector3(0.09, 1.4, 0.13), Transform3D(tip, at + tip * Vector3(x, 0.0, 0.0)), false)
		batch.rod(FurnitureKit.black_iron(), 0.02, at + Vector3(x * 0.85, 0.62, 0.0), Vector3(at.x + x * 0.85, 6.0, 0.0))
	# Two hooded lamps over it.
	for x: float in [-1.6, 1.6]:
		batch.rod(FurnitureKit.black_iron(), 0.018, Vector3(at.x + x, 5.75, 0.0), Vector3(at.x + x, 5.8, -0.85))
		batch.lathe(FurnitureKit.black_iron(), PackedVector2Array([Vector2(0.17, -0.12), Vector2(0.06, 0.02), Vector2(0.0, 0.03)]), Transform3D(Basis.IDENTITY, Vector3(at.x + x, 5.75, -0.85)), 14)
		batch.cylinder(MegablockKit.glow(TattooKit.MOON, 2.6), 0.07, 0.05, Transform3D(Basis.IDENTITY, Vector3(at.x + x, 5.64, -0.85)))
	# The blade sign: a lit box end on to the wall.
	batch.box(FurnitureKit.black_iron(), Vector3(0.26, 2.5, 1.02), Transform3D(Basis.IDENTITY, Vector3(3.62, 7.45, -0.62)), false)
	batch.box(MegablockKit.glow(Color(0.9, 0.78, 0.6), 0.75), Vector3(0.28, 2.36, 0.88), Transform3D(Basis.IDENTITY, Vector3(3.62, 7.45, -0.62)), false)
	# The dragon, let down the wall on a pole.
	var silk := Vector2(0.94, 4.0)
	var hang := Vector3(-3.0, 9.1, -0.2)
	batch.rod(_timber, 0.035, hang + Vector3(-0.75, 0.0, 0.0), hang + Vector3(0.75, 0.0, 0.0), true)
	batch.quad(MegablockKit.flat(Color(0.05, 0.065, 0.14), 0.9), Vector2(1.22, 4.35), Transform3D(Basis(Vector3.UP, PI), hang + Vector3(0.0, -2.18, 0.0)), Color.WHITE, true)
	batch.quad_from_sheet(TattooKit.picture("scroll"), silk, Transform3D(Basis(Vector3.UP, PI), hang + Vector3(0.0, -2.18, -0.012)), Rect2(0.0, 0.0, 1.0, 1.0))
	batch.rod(_timber, 0.04, hang + Vector3(-0.66, -4.36, 0.0), hang + Vector3(0.66, -4.36, 0.0), true)
	for x: float in [-0.6, 0.6]:
		batch.rod(FurnitureKit.black_iron(), 0.015, hang + Vector3(x, 0.0, 0.0), hang + Vector3(x, 0.1, 0.2))


func _build_signs() -> void:
	var board := Vector3(0.72, 4.72, -0.42)
	for entry: Array in [["刺青", Vector3(1.35, 0.0, 0.0), 0.98, TattooKit.GOLD, false], ["SUMI-BA", Vector3(-1.1, 0.2, 0.0), 0.42, TattooKit.GOLD, false], ["TATTOO ROOM", Vector3(-1.1, -0.27, 0.0), 0.24, Color(0.9, 0.8, 0.66), false]]:
		var label := TattooKit.lettering(self, entry[0], Vector3.ZERO, 180.0, entry[2], entry[3], false)
		label.name = "ShopSign" if entry[0] == "刺青" else (entry[0] as String).to_pascal_case()
		# Left of the board as you face it is +X.
		var spot: Vector3 = entry[1]
		label.basis = Basis(Vector3.RIGHT, -0.13) * Basis(Vector3.UP, PI)
		label.position = board + Basis(Vector3.RIGHT, -0.13) * (spot + Vector3(0.0, 0.0, -0.066))
	for side: float in [-1.0, 1.0]:
		TattooKit.lettering(self, "墨場", Vector3(3.62 + side * 0.147, 7.45, -0.62), side * 90.0, 0.86, Color(0.05, 0.03, 0.05), true, true)
	var cloth := MeshBatch.new()
	BoozerKit.noren(self, cloth, Transform3D(Basis(Vector3.UP, PI), Vector3((DOOR.x + DOOR.y) / 2.0, DOOR_HEIGHT - 0.1, 0.02)), Vector2(DOOR.y - DOOR.x - 0.16, 0.86), "手彫り", TattooKit.INDIGO, Color(0.86, 0.82, 0.74))
	cloth.build(self, "Noren", false)
	BoozerKit.lantern(self, Vector3(3.72, 3.02, -0.98), 0.62, TattooKit.PAPER, "彫", 180.0)
	BoozerKit.lantern(self, Vector3(-1.24, 3.02, -0.98), 0.62, TattooKit.PAPER, "墨", 180.0)
	BoozerKit.lantern(self, Vector3(-3.66, 3.02, -0.98), 0.62, TattooKit.PAPER, "彫", 180.0)
	# What it says by the door, and inside over the mats.
	var paper := MeshBatch.new()
	for k in 2:
		BoozerKit.slip(self, paper, Vector3(-1.13 - k * 0.17, 1.75, -0.046), 180.0, ["一人一彫", "土足厳禁"][k], Color(0.74, 0.68, 0.54))
	paper.build(self, "Slips", false)
	BoozerKit.text(self, "ONE EACH.\nNO NAMES.\nNO MACHINES.\nSHOES OFF.", Vector3(-1.22, 1.2, -0.046), 180.0, 40, Color(0.78, 0.7, 0.56), false, 0.0013)


# --- Inside ---------------------------------------------------------------------------

func _build_shell(batch: MeshBatch) -> void:
	var mid_z := (DEPTH + FRONT_WALL) / 2.0
	var width := RIGHT - LEFT
	var cx := (LEFT + RIGHT) / 2.0
	batch.box(_concrete, Vector3(SIDE_WALL, frontage_height, DEPTH - FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3(-WIDTH / 2.0 + SIDE_WALL / 2.0, frontage_height / 2.0, mid_z)))
	batch.box(_concrete, Vector3(WIDTH, frontage_height, BACK_WALL), Transform3D(Basis.IDENTITY, Vector3(0.0, frontage_height / 2.0, DEPTH + BACK_WALL / 2.0)))
	batch.box(_concrete, Vector3(WIDTH, 0.3, DEPTH), Transform3D(Basis.IDENTITY, Vector3(0.0, CEILING + 0.15, DEPTH / 2.0)), false)
	# Boards for a ceiling, on beams black with lamp smoke.
	batch.box(BoozerKit.wood(Color(0.3, 0.23, 0.18), 0.7), Vector3(width, 0.04, DEPTH - FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3(cx, CEILING - 0.02, mid_z)), false)
	for z: float in [0.55, 1.85, 3.15, 4.75, 6.35, 7.95]:
		batch.box(_timber, Vector3(width, 0.2, 0.15), Transform3D(Basis.IDENTITY, Vector3(cx, CEILING - 0.13, z)), false)
	# Wet concrete by the door.
	batch.box(MegablockKit.flat(Color(0.085, 0.085, 0.09), 0.4), Vector3(width, 0.02, MATS_Z - FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3(cx, 0.003, (MATS_Z + FRONT_WALL) / 2.0)), false)
	# Plaster gone the colour of tea, posts, and boards along the foot.
	for x: float in [LEFT + 0.012, RIGHT - 0.012]:
		batch.box(_plaster, Vector3(0.024, CEILING, DEPTH - FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3(x, CEILING / 2.0, mid_z)), false)
		for z: float in [FRONT_WALL + 0.07, MATS_Z, 5.85, DEPTH - 0.07]:
			batch.box(_timber, Vector3(0.18, CEILING, 0.14), Transform3D(Basis.IDENTITY, Vector3(x, CEILING / 2.0, z)), false)
		batch.box(_timber, Vector3(0.1, 0.16, DEPTH - FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3(x, MATS_UP + 0.05, mid_z)), false)
	batch.box(_plaster, Vector3(width, CEILING, 0.024), Transform3D(Basis.IDENTITY, Vector3(cx, CEILING / 2.0, DEPTH - 0.012)), false)
	batch.box(_plaster, Vector3(WINDOW.x - DOOR.y, CEILING, 0.02), Transform3D(Basis.IDENTITY, Vector3((DOOR.y + WINDOW.x) / 2.0, CEILING / 2.0, FRONT_WALL + 0.01)), false)


## The raised floor: a beam along its edge, mats laid head to side, and a
## plank to step up by.
func _build_mats(batch: MeshBatch) -> void:
	var width := RIGHT - LEFT
	var cx := (LEFT + RIGHT) / 2.0
	var deep := DEPTH - MATS_Z
	batch.add_solid(Vector3(width, MATS_UP, deep), Transform3D(Basis.IDENTITY, Vector3(cx, MATS_UP / 2.0, MATS_Z + deep / 2.0)))
	batch.box(_timber, Vector3(width, MATS_UP, 0.16), Transform3D(Basis.IDENTITY, Vector3(cx, MATS_UP / 2.0, MATS_Z + 0.08)), false)
	batch.box(_timber, Vector3(width - 1.2, 0.05, STEP - 0.24), Transform3D(Basis.IDENTITY, Vector3(cx, 0.135, MATS_Z - (STEP - 0.24) / 2.0)), false)
	for x: float in [LEFT + 0.9, cx, RIGHT - 0.9]:
		batch.box(_timber, Vector3(0.1, 0.11, STEP - 0.32), Transform3D(Basis.IDENTITY, Vector3(x, 0.055, MATS_Z - (STEP - 0.24) / 2.0)), false)
	# Nothing in the hive can take a step this high, so there's a slope in it.
	var slope := atan2(MATS_UP, STEP)
	var run := Vector2(STEP, MATS_UP).length()
	var tilt := Basis(Vector3.RIGHT, -slope)
	batch.add_solid(Vector3(width, 0.1, run), Transform3D(tilt, Vector3(cx, MATS_UP / 2.0, MATS_Z - STEP / 2.0) - tilt * Vector3(0.0, 0.05, 0.0)))
	var z0 := MATS_Z + 0.16
	var column := width / 4.0
	var row := (DEPTH - z0) / 3.0
	for i in 4:
		for j in 3:
			var size := Vector2(column, row)
			TattooKit.tatami(batch, Vector3(LEFT + (i + 0.5) * column, MATS_UP + 0.004, z0 + (j + 0.5) * row), size)
	# Shoes, left where shoes are left.
	var leather: Array[Color] = [Color(0.05, 0.04, 0.035), Color(0.13, 0.07, 0.035), Color(0.06, 0.07, 0.1)]
	for pair in 3:
		for foot in 2:
			var at := Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.12, 0.12)), Vector3(1.75 + pair * 0.42 + foot * 0.13, 0.012, 2.2 + _rng.randf_range(-0.02, 0.02)))
			var hide := MegablockKit.flat(leather[pair], 0.55)
			batch.bevel_box(hide, Vector3(0.095, 0.06, 0.27), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.03, 0.0)), 0.02, false)
			batch.bevel_box(hide, Vector3(0.088, 0.11, 0.11), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.085, -0.07)), 0.02, false)


func _build_flash_left(batch: MeshBatch) -> void:
	var out := Basis(Vector3.UP, PI / 2.0)
	var x := LEFT + 0.026
	TattooKit.flash_wall(batch, Transform3D(out, Vector3(x, 2.05, (FRONT_WALL + 0.16 + MATS_Z - 0.09) / 2.0)), Vector2(MATS_Z - FRONT_WALL - 0.3, 2.7), 0.68, _rng)
	TattooKit.flash_wall(batch, Transform3D(out, Vector3(x, 2.85, 5.2)), Vector2(1.05, 1.2), 0.6, _rng)
	TattooKit.flash_wall(batch, Transform3D(out, Vector3(x, 2.1, (5.85 + DEPTH) / 2.0 - 0.03)), Vector2(2.4, 2.75), 0.68, _rng)


func _build_flash_right(batch: MeshBatch) -> void:
	var out := Basis(Vector3.UP, -PI / 2.0)
	var x := RIGHT - 0.026
	TattooKit.flash_wall(batch, Transform3D(out, Vector3(x, 2.05, (FRONT_WALL + 0.16 + MATS_Z - 0.09) / 2.0)), Vector2(MATS_Z - FRONT_WALL - 0.3, 2.7), 0.68, _rng)
	TattooKit.flash_wall(batch, Transform3D(out, Vector3(x, 2.1, (MATS_Z + 5.85) / 2.0)), Vector2(2.45, 2.75), 0.68, _rng)
	TattooKit.flash_wall(batch, Transform3D(out, Vector3(x, 2.1, (5.85 + DEPTH) / 2.0 - 0.03)), Vector2(2.4, 2.75), 0.68, _rng)


## New sheets drying on lines over the door side.
func _build_strings(batch: MeshBatch) -> void:
	var cord := MegablockKit.flat(Color(0.32, 0.27, 0.18), 0.9)
	var peg := MegablockKit.flat(Color(0.42, 0.3, 0.16), 0.8)
	for line: Array in [[1.25, 3.2, 7], [2.45, 3.28, 6]]:
		var z: float = line[0]
		var y: float = line[1]
		var last := Vector3(LEFT, y + 0.12, z)
		for k in 9:
			var t := (k + 1) / 9.0
			var next := Vector3(lerpf(LEFT, RIGHT, t), y + 0.12 * pow(t * 2.0 - 1.0, 2.0), z)
			batch.rod(cord, 0.004, last, next)
			last = next
		for k in int(line[2]):
			var x := lerpf(LEFT + 0.7, RIGHT - 0.7, (k + 0.5) / float(line[2])) + _rng.randf_range(-0.14, 0.14)
			var tall := _rng.randf_range(0.5, 0.6)
			var hang := y + 0.12 * pow((x - LEFT) / (RIGHT - LEFT) * 2.0 - 1.0, 2.0)
			var sway := Basis(Vector3.UP, PI + _rng.randf_range(-0.22, 0.22)) * Basis(Vector3.RIGHT, _rng.randf_range(-0.05, 0.05))
			TattooKit.flash(batch, _rng.randi() % 12, tall, Transform3D(sway, Vector3(x, hang - tall / 2.0, z)), true)
			for side: float in [-0.35, 0.35]:
				batch.box(peg, Vector3(0.012, 0.05, 0.016), Transform3D(sway, Vector3(x, hang, z) + sway * Vector3(side * tall * TattooKit.SHEET_SHAPE, -0.005, 0.0)), false)


## The back wall: an alcove with the scroll in it, then the folding screen.
func _build_back(batch: MeshBatch) -> void:
	var out := Basis(Vector3.UP, PI)
	var back := DEPTH - 0.03
	var alcove := Vector2(LEFT + 0.1, -1.55)
	var mid := (alcove.x + alcove.y) / 2.0
	batch.box(MegablockKit.flat(Color(0.16, 0.05, 0.035), 0.95), Vector3(alcove.y - alcove.x, 2.75, 0.02), Transform3D(Basis.IDENTITY, Vector3(mid, MATS_UP + 1.45, back)), false)
	batch.box(_timber, Vector3(alcove.y - alcove.x, 0.14, 0.62), Transform3D(Basis.IDENTITY, Vector3(mid, MATS_UP + 0.07, DEPTH - 0.31)))
	batch.box(_timber, Vector3(alcove.y - alcove.x + 0.1, 0.16, 0.62), Transform3D(Basis.IDENTITY, Vector3(mid, 3.12, DEPTH - 0.31)), false)
	# A post that's still most of a tree. It cost more than the room.
	batch.rod(BoozerKit.wood(Color(0.62, 0.42, 0.3), 0.35), 0.085, Vector3(alcove.y, MATS_UP, DEPTH - 0.6), Vector3(alcove.y + 0.03, CEILING, DEPTH - 0.6))
	batch.add_solid(Vector3(0.18, CEILING, 0.2), Transform3D(Basis.IDENTITY, Vector3(alcove.y, CEILING / 2.0, DEPTH - 0.6)))
	batch.quad(MegablockKit.flat(Color(0.05, 0.065, 0.12), 0.9), Vector2(0.62, 2.35), Transform3D(out, Vector3(mid + 0.18, 1.86, back - 0.02)))
	batch.quad_from_sheet(TattooKit.picture("scroll"), Vector2(0.44, 2.14), Transform3D(out, Vector3(mid + 0.18, 1.86, back - 0.026)), Rect2(0.0, 0.0, 1.0, 1.0))
	for y: float in [0.68, 3.04]:
		batch.rod(BoozerKit.wood(Color(0.4, 0.2, 0.14), 0.3), 0.022, Vector3(mid - 0.18, y, back - 0.03), Vector3(mid + 0.54, y, back - 0.03), true)
	# Incense, for the smell of the soot.
	var pot := Vector3(mid + 0.18, MATS_UP + 0.14, DEPTH - 0.4)
	batch.lathe(BoozerKit.brass(), PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.045, 0.0), Vector2(0.07, 0.05), Vector2(0.06, 0.09), Vector2(0.0, 0.085)]), Transform3D(Basis.IDENTITY, pot), 14)
	for k in 3:
		var tipped := pot + Vector3((k - 1) * 0.035, 0.24, (k % 2) * 0.02)
		batch.rod(MegablockKit.flat(Color(0.2, 0.12, 0.07), 0.9), 0.002, pot + Vector3((k - 1) * 0.012, 0.08, 0.0), tipped)
		batch.box(MegablockKit.glow(Color(1.0, 0.35, 0.1), 3.0), Vector3(0.006, 0.008, 0.006), Transform3D(Basis.IDENTITY, tipped), false)
	TattooKit.folding_screen(batch, Transform3D(out, Vector3(1.35, MATS_UP, DEPTH - 0.42)), 4.3, 1.95)
	batch.add_solid(Vector3(4.3, 2.0, 0.35), Transform3D(Basis.IDENTITY, Vector3(1.35, MATS_UP + 1.0, DEPTH - 0.4)))


## Where it's done: the futon, a pillow, a blanket, and within reach of her
## knee the tray, the stones and the rags.
func _build_futon(batch: MeshBatch) -> void:
	var at := FUTON
	batch.bevel_box(FurnitureKit.cloth(Color(0.07, 0.09, 0.17)), Vector3(FUTON_SIZE.x, 0.09, FUTON_SIZE.y), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.05, 0.0)), 0.035, false)
	batch.bevel_box(FurnitureKit.cloth(Color(0.52, 0.49, 0.42)), Vector3(FUTON_SIZE.x - 0.12, 0.02, FUTON_SIZE.y - 0.1), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.1, 0.0)), 0.008, false)
	var tray := at + Vector3(0.62, 0.01, 0.78)
	TattooKit.needle_tray(batch, Transform3D(Basis(Vector3.UP, 0.12), tray))
	var k := 0
	for ore: String in ["veyrite", "ossium", "lachrym"]:
		TattooKit.ink_stone(batch, Transform3D(Basis(Vector3.UP, 0.1 - k * 0.12), at + Vector3(-0.05 - k * 0.3, 0.01, 0.8)), Items.DEFS[ore]["color"])
		k += 1
	# A bowl of water that's been black for years, and rags.
	batch.lathe(MegablockKit.flat(Color(0.3, 0.32, 0.36), 0.25), PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.11, 0.05), Vector2(0.12, 0.085), Vector2(0.105, 0.08), Vector2(0.0, 0.065)]), Transform3D(Basis.IDENTITY, at + Vector3(1.08, 0.01, 0.76)), 18)
	batch.cylinder(MegablockKit.flat(Color(0.012, 0.012, 0.018), 0.08), 0.1, 0.004, Transform3D(Basis.IDENTITY, at + Vector3(1.08, 0.082, 0.76)))
	for i in 3:
		batch.bevel_box(FurnitureKit.cloth([Color(0.5, 0.46, 0.4), Color(0.36, 0.34, 0.34), Color(0.44, 0.24, 0.2)][i]), Vector3(0.24, 0.028, 0.16), Transform3D(Basis(Vector3.UP, 0.1 * i), at + Vector3(1.36, 0.025 + i * 0.028, 0.72)), 0.01, false)


## Bottles, brushes and boxes of colour, up over the chest.
func _build_ink_shelves(batch: MeshBatch) -> void:
	var turn := Basis(Vector3.UP, PI / 2.0)
	for shelf in 3:
		var y := 1.05 + shelf * 0.42
		batch.box(_timber, Vector3(0.24, 0.035, 1.05), Transform3D(Basis.IDENTITY, Vector3(LEFT + 0.13, y, 5.22)), false)
		var row := MeshBatch.new()
		BoozerKit.bottles(row, Vector3(-0.48, 0.02, 0.0), 0.96 if shelf < 2 else 0.4, 9 if shelf < 2 else 4, _rng)
		var bottles := row.build(self, "InkBottles%d" % shelf, false)
		bottles.transform = Transform3D(turn, Vector3(LEFT + 0.13, y, 5.22))
	# Jars of the three, ground dry, on the top shelf.
	var k := 0
	for ore: String in ["veyrite", "ossium", "lachrym"]:
		var at := Vector3(LEFT + 0.13, 1.91, 5.0 + k * 0.2 + 0.16)
		batch.cylinder(BoozerKit.clear_glass(), 0.07, 0.19, Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.095))
		batch.cylinder(MegablockKit.glow(Items.DEFS[ore]["color"], 0.9), 0.06, 0.11, Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.06))
		batch.cylinder(_timber, 0.072, 0.03, Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.2))
		k += 1


## Somewhere to wait, inside the door, and what people leave there.
func _build_bench(batch: MeshBatch) -> void:
	batch.box(_timber, Vector3(0.4, 0.05, 1.5), Transform3D(Basis.IDENTITY, Vector3(RIGHT - 0.32, 0.44, 1.35)))
	for z: float in [0.75, 1.95]:
		batch.box(_timber, Vector3(0.34, 0.42, 0.06), Transform3D(Basis.IDENTITY, Vector3(RIGHT - 0.32, 0.21, z)), false)
	batch.add_solid(Vector3(0.4, 0.45, 1.5), Transform3D(Basis.IDENTITY, Vector3(RIGHT - 0.32, 0.22, 1.35)))
	batch.bevel_box(FurnitureKit.cloth(TattooKit.INDIGO), Vector3(0.36, 0.05, 0.42), Transform3D(Basis.IDENTITY, Vector3(RIGHT - 0.32, 0.49, 1.05)), 0.02, false)
	batch.bevel_box(FurnitureKit.cloth(Color(0.28, 0.05, 0.05)), Vector3(0.36, 0.05, 0.42), Transform3D(Basis(Vector3.UP, 0.1), Vector3(RIGHT - 0.32, 0.49, 1.6)), 0.02, false)


func _build_furniture() -> void:
	GrimeKit.model(self, "chinese_cabinet", Vector3(LEFT + 0.3, MATS_UP, 3.98), 90.0)
	GrimeKit.model(self, "chinese_tea_table", Vector3(-2.0, MATS_UP, 6.35), 12.0)
	GrimeKit.model(self, "chinese_stool", Vector3(RIGHT - 0.4, 0.0, 2.75), 20.0)
	GrimeKit.model(self, "ceramic_vase_01", Vector3(LEFT + 0.42, MATS_UP + 0.14, DEPTH - 0.36), 0.0, 1.0, false)
	# Bare twigs in it. Nothing's flowered down here in living memory.
	var bits := MeshBatch.new()
	var bark := MegablockKit.flat(Color(0.12, 0.085, 0.06), 0.9)
	var neck := Vector3(LEFT + 0.42, MATS_UP + 0.52, DEPTH - 0.36)
	for k in 4:
		var lean := Vector3(-0.16 + k * 0.13, 0.42 + 0.1 * (k % 2), -0.04 * k)
		var elbow := neck + lean * 0.55 + Vector3(0.03 * (k % 2), 0.0, 0.0)
		_twig(bits, bark, neck, elbow, neck + lean)
	# On the low table: brushes, a stone, tomorrow's sheet half drawn.
	var top := Transform3D(Basis(Vector3.UP, deg_to_rad(12.0)), Vector3(-2.0, MATS_UP + 0.5, 6.35))
	TattooKit.flash(bits, 2, 0.5, top * Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0.05, 0.004, 0.0)))
	TattooKit.ink_stone(bits, top * Transform3D(Basis(Vector3.UP, 0.4), Vector3(-0.28, 0.0, -0.24)), Color(0.02, 0.02, 0.03), 0.1)
	for k in 3:
		var brush := top * Transform3D(Basis(Vector3.UP, 1.2 + k * 0.12), Vector3(0.28, 0.012, -0.27 + k * 0.045))
		bits.rod(MegablockKit.flat(Color(0.4, 0.28, 0.13), 0.5), 0.007, brush * Vector3(0.0, 0.0, -0.1), brush * Vector3(0.0, 0.0, 0.08), true)
		bits.rod(MegablockKit.flat(Color(0.02, 0.02, 0.02), 0.9), 0.008, brush * Vector3(0.0, 0.0, 0.08), brush * Vector3(0.0, 0.0, 0.12), true)
	for seat: Array in [[Vector3(-2.15, MATS_UP, 5.55), 0.1, TattooKit.INDIGO], [Vector3(-1.05, MATS_UP, 6.55), 1.45, Color(0.3, 0.06, 0.05)], [Vector3(0.75, MATS_UP, 4.45), 0.2, Color(0.12, 0.13, 0.14)]]:
		bits.bevel_box(FurnitureKit.cloth(seat[2]), Vector3(0.56, 0.07, 0.56), Transform3D(Basis(Vector3.UP, seat[1]), (seat[0] as Vector3) + Vector3.UP * 0.04), 0.03, false)
	TattooKit.andon(self, bits, FUTON + Vector3(1.35, 0.0, 0.65), 25.0)
	TattooKit.andon(self, bits, FUTON + Vector3(-1.45, 0.0, 0.75), -15.0)
	TattooKit.andon(self, bits, Vector3(-1.72, MATS_UP, 3.62), 40.0)
	bits.build(self, "Bits")
	# The hive's plumbing goes through here whether she likes it or not.
	GrimeKit.pipe_run(self, Vector3(RIGHT - 0.35, CEILING - 0.3, FRONT_WALL), Vector3(RIGHT - 0.35, CEILING - 0.3, DEPTH), 0.07)
	GrimeKit.pipe_run(self, Vector3(RIGHT - 0.55, CEILING - 0.27, FRONT_WALL), Vector3(RIGHT - 0.55, CEILING - 0.27, DEPTH), 0.035)
	GrimeKit.cable_run(self, Vector3(LEFT + 0.2, CEILING - 0.25, 0.7), Vector3(-1.9, CEILING - 0.25, 4.7), 0.25, 2)
	GrimeKit.cable_run(self, Vector3(-1.9, CEILING - 0.25, 4.75), Vector3(3.0, CEILING - 0.25, 4.75), 0.3, 2)
	# Lanterns from the beams.
	for at: Array in [[Vector3(-1.9, 3.5, 4.75), "墨"], [Vector3(3.0, 3.5, 4.75), "龍"], [Vector3(-2.3, 3.5, 1.85), "彫"], [Vector3(1.2, 3.5, 1.85), "鯉"]]:
		BoozerKit.lantern(self, at[0], 0.5, TattooKit.PAPER, at[1], 180.0)
	for spot: Array in [["dirt", Vector3(0.4, 0.016, 1.7), Vector2(3.4, 2.2)], ["puddle", Vector3(-2.3, 0.016, 0.95), Vector2(1.3, 0.8)], ["dirt", Vector3(-2.2, MATS_UP + 0.012, 4.2), Vector2(1.5, 1.2)]]:
		GrimeKit.decal(self, spot[0], spot[1], spot[2], 30.0)
	GrimeKit.decal(self, "leak", Vector3(-1.25, 3.0, DEPTH - 0.045), Vector2(0.8, 1.4), 180.0, true)


static func _twig(batch: MeshBatch, bark: Material, from: Vector3, elbow: Vector3, to: Vector3) -> void:
	batch.rod(bark, 0.006, from - Vector3.UP * 0.1, elbow)
	batch.rod(bark, 0.004, elbow, to)
	batch.rod(bark, 0.003, elbow, elbow + Vector3(0.09, 0.12, 0.02))
	batch.rod(bark, 0.0025, elbow.lerp(to, 0.5), elbow.lerp(to, 0.5) + Vector3(-0.07, 0.1, -0.02))


func _build_lights() -> void:
	_day_lights.append(_lamp("DoorLight", Vector3(-0.4, 2.7, 1.8), TattooKit.MOON, 3.3, 6.0))
	_day_lights.append(_lamp("MatsLight", Vector3(-1.6, 2.6, 4.9), Color(1.0, 0.74, 0.46), 2.6, 5.5))
	_day_lights.append(_lamp("FutonLight", FUTON + Vector3(0.7, 1.75, -0.35), Color(1.0, 0.8, 0.56), 1.4, 4.4))
	_day_lights.append(_lamp("EaveLight", Vector3(0.6, 2.7, -1.5), TattooKit.MOON, 2.8, 6.0))
	# The stones go on glowing in the dark, and so does the sign.
	_lamp("StoneLight", FUTON + Vector3(-0.35, 0.3, 0.85), Color(0.5, 0.75, 0.85), 0.5, 1.8)
	_lamp("SignLight", Vector3(0.7, 5.4, -1.7), TattooKit.MOON, 2.0, 5.5)


func _lamp(node_name: String, pos: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = node_name
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.light_specular = 0.2
	add_child(light)
	return light


## A tall glass on the right of the mats. Only of use once there's something
## to look at.
func _build_mirror() -> void:
	var batch := MeshBatch.new()
	var lean := Transform3D(Basis(Vector3.UP, -PI / 2.0) * Basis(Vector3.RIGHT, -0.07), MIRROR + Vector3(0.0, 0.98, 0.0))
	batch.box(_timber, Vector3(0.74, 1.9, 0.05), lean, false)
	batch.quad_from_sheet(TattooKit.looking_glass(), Vector2(0.62, 1.78), lean * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.027)), Rect2(0.0, 0.0, 1.0, 1.0))
	# A cloth thrown back off it. You don't leave a glass bare at night.
	var cloth := FurnitureKit.cloth(Color(0.24, 0.045, 0.05))
	batch.bevel_box(cloth, Vector3(0.8, 0.06, 0.1), lean * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.96, 0.0)), 0.02, false)
	batch.box(cloth, Vector3(0.2, 0.75, 0.012), lean * Transform3D(Basis(Vector3.BACK, 0.05), Vector3(-0.31, 0.6, 0.042)), false)
	batch.build(self, "Mirror")
	mirror = DagboreSpot.new()
	mirror.name = "MirrorSpot"
	mirror.verb = "Look in"
	mirror.label = "Mirror"
	mirror.position = MIRROR + Vector3(-0.5, 0.0, 0.0)
	mirror.marker = Vector3(0.4, 1.3, 0.0)
	mirror.use = _look_in_mirror
	add_child(mirror)


func _look_in_mirror(player: Node) -> void:
	var ink := (player.get("progression") as Progression).ink
	if ink == "":
		player.emit_signal("message", "Scars, mostly. There's room for something better.")
		return
	TattooSession.look(self, player, ink)


# --- Sumire and her hours --------------------------------------------------------------

func _place_keeper() -> void:
	var spot := Marker3D.new()
	spot.name = "Tattooist"
	spot.position = KEEPER + Vector3.UP * 0.05
	spot.set_meta("task", "tattoo")
	add_child(spot)
	spot.set_meta("face", to_global(Vector3(-1.2, 1.6, 1.0)))
	spot.set_meta("customers", to_global(Vector3(-0.35, 1.6, 2.1)))
	spot.add_to_group(Townsfolk.SPOT_GROUP)
	var mid := (DOOR.x + DOOR.y) / 2.0
	NpcInterior.add(self, AABB(Vector3(-WIDTH / 2.0, -0.5, FRONT_WALL), Vector3(WIDTH, 3.0, MATS_Z - STEP - FRONT_WALL)), Vector3(mid, 0.0, -1.4), Vector3(mid, 0.0, FRONT_WALL + 0.9))
	Townsfolk.add_spot(self, "tattoo_counter", Vector3(-0.6, 0.0, 2.0), KEEPER + Vector3.UP * 1.4)


func _build_hours() -> void:
	var shutter := RollerShutter.new()
	shutter.name = "Shutter"
	shutter.width = SHUTTER_WIDTH
	shutter.height = SHUTTER_HEIGHT
	shutter.start_open = true
	shutter.scripted = true
	shutter.locked_message = "Shut for curfew. A slip of paper on the slats: \"Ink's drying. Tomorrow.\""
	shutter.position = Vector3(0.0, 0.0, -0.16)
	shutter.rotation_degrees.y = 180.0
	add_child(shutter)
	hours = ShopHours.new()
	hours.name = "ShopHours"
	hours.trader = PLACE
	hours.hurry_message = "\"Curfew. Shoes on, out. It'll still be a dragon tomorrow.\""
	hours.shutters = [shutter]
	hours.keep_clear = AABB(Vector3(-WIDTH / 2.0, -1.0, -1.0), Vector3(WIDTH, 4.5, DEPTH + 1.0))
	hours.changed.connect(_on_hours_changed)
	add_child(hours)


func _wall(batch: MeshBatch, x0: float, x1: float, y0: float, y1: float) -> void:
	if x1 - x0 < 0.001 or y1 - y0 < 0.001:
		return
	batch.box(_concrete, Vector3(x1 - x0, y1 - y0, FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) / 2.0, (y0 + y1) / 2.0, FRONT_WALL / 2.0)))
