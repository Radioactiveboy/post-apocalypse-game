class_name GachaAlley
extends Node3D
## The gacha alley (ガチャ横丁): a room of capsule machines between the alley
## and Fuku-Man, with nobody minding it. Built like the other single units
## (the node on the front line, centred, concourse toward -Z, the unit
## running back to +Z), but with no front to it at all, so it never shuts:
## the curfew's got nothing to pull down.
##
## Six machines work (GachaMachine), three down each side, one to a set
## (GachaSets). Each plays its own tune, all six in the same key and time, so
## they add up to one if you stand in the middle. The rest are packed in
## round them and sold out, seized up or only there to be looked at. At the
## back are the cabinet your things go in (GachaCabinet) and the machine that
## swaps spares.

const GROUP := "gacha_alley"
## Which side and shop slot of the megablock it takes (Megablock skips the shop there).
const SIDE := 1
const SLOT := 5
const WIDTH := Shop.WIDTH
const DEPTH := Shop.DEPTH
const FRONT_WALL := Shop.FRONT_WALL
const BACK_WALL := Shop.BACK_WALL
const SIDE_WALL := Shop.SIDE_WALL
const INSIDE_HEIGHT := Shop.INSIDE_HEIGHT
## The way in: all of it.
const OPENING := 3.5
const OPENING_HEIGHT := 3.05
const LEFT := -WIDTH / 2.0 + SIDE_WALL
const RIGHT := WIDTH / 2.0
## Each wall from the front: "" for a bank, two machines high, or the set of
## one that works.
const WALLS := [
	["", "", "folk_1", "", "folk_2", "", "vermin", "", ""],
	["", "", "badges", "", "cards", "", "charms", "", ""],
]
const BANK_START := 0.95
const BANK_WIDTH := 0.51
const MACHINE_WIDTH := 0.93
const BANK_FOOT := 0.14
## Where the giant capsule's halves meet, in degrees above its waist.
const SEAM := -34.0
const ISLAND := Vector3(0.15, 0.0, 3.55)
## The jingles only run with somebody this close, and never in a power cut.
const EARSHOT := 16.0

const PINK := GachaKit.PINK
const TEAL := GachaKit.TEAL
const WARM := Color(1.0, 0.76, 0.5)

@export var frontage_height := Megablock.CEILING

var machines: Array[GachaMachine] = []
var cabinet: GachaCabinet

var _jingles: Array[AudioStreamPlayer3D] = []
var _lamp_on: Light3D
var _listen_in := 0.0
var _concrete: Material
var _dark: Material
var _rng := RandomNumberGenerator.new()


static func takes_slot(side: int, slot: int) -> bool:
	return side == SIDE and slot == SLOT


## The unit's centre along its side's X.
static func center_x() -> float:
	return -Megablock.SHOP_FRONT + Megablock.SLOT_WIDTH * (SLOT + 0.5)


## True if `x` along `side` is in front of the unit, or within `margin` of it.
static func covers(side: int, x: float, margin := 0.6) -> bool:
	return side == SIDE and absf(x - center_x()) < WIDTH / 2.0 + margin


static func find(tree: SceneTree) -> GachaAlley:
	return tree.get_first_node_in_group(GROUP) as GachaAlley if tree else null


func _ready() -> void:
	add_to_group(GROUP)
	_rng.seed = 1977
	_concrete = MegablockKit.concrete()
	_dark = MegablockKit.metal_panel(Color(0.17, 0.17, 0.18))
	# In parts, since the web renderer only lights each mesh with the nearest
	# few lamps.
	for part: Array in [["Front", _build_front], ["SignWork", _build_signs], ["Shell", _build_shell], ["Overhead", _build_overhead], ["LeftBank", _build_bank.bind(0)], ["RightBank", _build_bank.bind(1)], ["Island", _build_island], ["Back", _build_back]]:
		var batch := MeshBatch.new()
		(part[1] as Callable).call(batch)
		batch.build(self, part[0])
	_build_giant_capsule()
	_build_lights()
	_build_clutter()
	NpcInterior.add(self, AABB(Vector3(-WIDTH / 2.0, -0.5, FRONT_WALL), Vector3(WIDTH, 3.0, DEPTH - FRONT_WALL)), Vector3(-1.6, 0.0, -1.4), Vector3(-1.6, 0.0, FRONT_WALL + 1.0))
	Townsfolk.add_spot(self, "gacha", Vector3(LEFT + 1.05, 0.0, BANK_START + BANK_WIDTH), Vector3(LEFT, 1.1, BANK_START + BANK_WIDTH))
	Townsfolk.add_spot(self, "gacha", Vector3(RIGHT - 1.05, 0.0, BANK_START + BANK_WIDTH), Vector3(RIGHT, 1.1, BANK_START + BANK_WIDTH))


# --- Six tunes at once ------------------------------------------------------------------

func _process(delta: float) -> void:
	_listen_in -= delta
	if _listen_in > 0.0:
		return
	_listen_in = 0.4
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var on := _lamp_on.visible and player != null and player.global_position.distance_to(global_position) < EARSHOT
	if on != is_playing():
		# All on the same beat, or it's just a noise.
		for jingle in _jingles:
			if on:
				jingle.play()
			else:
				jingle.stop()


func is_playing() -> bool:
	return _jingles[0].playing


# --- Front ------------------------------------------------------------------------------

func _build_front(batch: MeshBatch) -> void:
	var half := WIDTH / 2.0
	var mid := FRONT_WALL / 2.0
	batch.box(_concrete, Vector3(WIDTH, frontage_height - OPENING_HEIGHT, FRONT_WALL), _at(0.0, (frontage_height + OPENING_HEIGHT) / 2.0, mid))
	var post := FurnitureKit.paint(Color(0.62, 0.1, 0.2))
	for s: float in [-1.0, 1.0]:
		var w := half - OPENING
		batch.box(_concrete, Vector3(w, OPENING_HEIGHT, FRONT_WALL), _at(s * (OPENING + w / 2.0), OPENING_HEIGHT / 2.0, mid))
		batch.bevel_box(post, Vector3(w + 0.06, OPENING_HEIGHT, 0.12), _at(s * (OPENING + w / 2.0 - 0.03), OPENING_HEIGHT / 2.0, -0.06), 0.02, false)
		batch.box(_dark, Vector3(w + 0.1, 0.3, 0.16), _at(s * (OPENING + w / 2.0 - 0.03), 0.15, -0.07), false)
	batch.box(post, Vector3(OPENING * 2.0, 0.16, FRONT_WALL + 0.12), _at(0.0, OPENING_HEIGHT - 0.06, mid - 0.06), false)
	# The runners for a shutter that somebody took down for the steel.
	for s: float in [-1.0, 1.0]:
		batch.box(MegablockKit.rusted_metal(), Vector3(0.05, OPENING_HEIGHT - 0.2, 0.07), _at(s * (OPENING - 0.02), OPENING_HEIGHT / 2.0, mid + 0.08), false)
	# A little tiled roof over the way in, with a few of its tiles gone.
	var glaze := MegablockKit.flat(Color(0.05, 0.25, 0.27), 0.3)
	var under := BoozerKit.wood(Color(0.45, 0.26, 0.2))
	var high := Vector3(0.0, 3.72, -0.02)
	var low := Vector3(0.0, 3.3, -0.98)
	var slope := Basis(Vector3.RIGHT, -atan2(high.y - low.y, high.z - low.z))
	batch.box(under, Vector3(WIDTH - 0.1, 0.05, high.distance_to(low)), Transform3D(slope, (high + low) / 2.0), false)
	var count := 34
	for i in count:
		if i in [9, 10, 25]:
			continue
		var x := (i - (count - 1) / 2.0) * (WIDTH - 0.2) / count
		var end := 0.05 if _rng.randf() < 0.15 else 0.0
		batch.rod(glaze, 0.072, Vector3(x, high.y + 0.05, high.z), Vector3(x, low.y + 0.05 + end * 0.4, low.z + end), true)
		batch.cylinder(BoozerKit.brass(), 0.04, 0.02, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(x, low.y + 0.05, low.z - 0.01)))
	batch.rod(glaze, 0.1, Vector3(-WIDTH / 2.0 + 0.05, high.y + 0.1, -0.1), Vector3(WIDTH / 2.0 - 0.05, high.y + 0.1, -0.1), true)
	batch.box(under, Vector3(WIDTH - 0.1, 0.1, 0.06), _at(0.0, low.y - 0.03, low.z + 0.05), false)
	# Split curtains, short enough to see under.
	for s: float in [-1.0, 1.0]:
		_curtain(batch, Transform3D(Basis(Vector3.UP, PI), Vector3(s * 2.2, OPENING_HEIGHT - 0.2, -0.16)), Vector2(2.3, 0.62), "ガチャ" if s < 0.0 else "まわす", Color(0.62, 0.07, 0.22) if s < 0.0 else Color(0.06, 0.32, 0.36))
	for x: float in [-3.4, -0.55, 0.55, 3.4]:
		var lantern := BoozerKit.lantern(self, Vector3(x, 3.2, -0.72), 0.62, PINK if absf(x) > 1.0 else WARM)
		GachaKit.words(lantern, "玉", Vector3(0.0, -0.31, -0.22), 180.0, 0.2, GachaKit.INK)


## A noren with our own lettering on it.
func _curtain(batch: MeshBatch, xform: Transform3D, size: Vector2, text: String, cloth: Color) -> void:
	BoozerKit.noren(self, batch, xform, size, " ".repeat(text.length()), cloth, GachaKit.CREAM)
	var width := size.x / text.length()
	for i in text.length():
		GachaKit.words(self, text[i], xform * Vector3((i + 0.5) * width - size.x / 2.0, -size.y * 0.52, 0.045), rad_to_deg(xform.basis.get_euler().y), width * 0.6, GachaKit.CREAM, false, false)


func _build_signs(batch: MeshBatch) -> void:
	# The board: hot pink, bulbs all round, a few of them dead.
	var board := Rect2(-3.75, 3.98, 5.5, 1.5)
	var c := board.get_center()
	batch.bevel_box(FurnitureKit.paint(Color(0.55, 0.05, 0.2)), Vector3(board.size.x, board.size.y, 0.26), _at(c.x, c.y, -0.3), 0.03, false)
	batch.box(MegablockKit.glow(Color(0.85, 0.08, 0.34), 0.5), Vector3(board.size.x - 0.34, board.size.y - 0.34, 0.01), _at(c.x, c.y, -0.435), false)
	var lit := MegablockKit.glow(Color(1.0, 0.82, 0.45), 2.6)
	var dead := MegablockKit.flat(Color(0.25, 0.2, 0.16), 0.3)
	var edge := board.grow(-0.085)
	var round := 2.0 * (edge.size.x + edge.size.y)
	var bulbs := 52
	for i in bulbs:
		var along := round * i / bulbs
		var p := edge.position
		if along < edge.size.x:
			p += Vector2(along, 0.0)
		elif along < edge.size.x + edge.size.y:
			p += Vector2(edge.size.x, along - edge.size.x)
		elif along < 2.0 * edge.size.x + edge.size.y:
			p += Vector2(2.0 * edge.size.x + edge.size.y - along, edge.size.y)
		else:
			p += Vector2(0.0, round - along)
		batch.box(dead if _rng.randf() < 0.14 else lit, Vector3(0.07, 0.07, 0.05), Transform3D(Basis(Vector3.BACK, PI / 4.0), Vector3(p.x, p.y, -0.45)), false)
	GachaKit.words(self, "ガチャ横丁", Vector3(c.x, c.y + 0.17, -0.45), 180.0, 0.82, Color(1.0, 0.96, 0.86))
	GachaKit.words(self, "GACHA ALLEY", Vector3(c.x, c.y - 0.45, -0.45), 180.0, 0.25, GachaKit.YELLOW)
	# What it costs, down a tall light box on the other side.
	batch.bevel_box(_dark, Vector3(1.1, 4.5, 0.32), _at(2.95, 6.3, -0.32), 0.03, false)
	batch.box(MegablockKit.glow(Color(1.0, 0.78, 0.3), 0.8), Vector3(0.96, 4.36, 0.01), _at(2.95, 6.3, -0.485), false)
	GachaKit.words(self, "一回一キン", Vector3(2.95, 6.55, -0.5), 180.0, 0.68, Color(0.6, 0.03, 0.12), true)
	GachaKit.words(self, "1 KIN\nA GO", Vector3(2.95, 4.5, -0.5), 180.0, 0.17, GachaKit.INK)
	# Neon for the noise it makes.
	GachaKit.words(self, "くるくる", Vector3(1.05, 7.75, -0.08), 180.0, 0.52, TEAL.lerp(Color.WHITE, 0.2))
	GachaKit.words(self, "ポン！", Vector3(1.05, 7.05, -0.08), 180.0, 0.72, PINK.lerp(Color.WHITE, 0.2))
	batch.box(_dark, Vector3(2.3, 1.75, 0.05), _at(1.05, 7.38, -0.03), false)
	for x: float in [2.6, 3.3]:
		batch.rod(FurnitureKit.black_iron(), 0.03, Vector3(x, 8.9, 0.0), Vector3(x, 8.5, -0.3))
	# Its wiring, which nobody's going to certify.
	for k in 6:
		batch.rod(MegablockKit.flat([Color(0.05, 0.05, 0.05), Color(0.4, 0.09, 0.07), Color(0.1, 0.25, 0.3)][k % 3], 0.7), 0.016, Vector3(-3.7 + k * 0.1, 5.4, -0.04), Vector3(-3.72 + k * 0.11, frontage_height, -0.04))
	batch.box(FurnitureKit.steel(), Vector3(0.7, 0.5, 0.2), _at(-3.4, 8.9, -0.1), false)


## The size of a lift car, on a bracket over the way in, with a cat in it.
func _build_giant_capsule() -> void:
	var at := Vector3(-1.75, 6.95, -1.05)
	var arm := MeshBatch.new()
	arm.rod(FurnitureKit.gunmetal(), 0.07, Vector3(at.x, 5.72, 0.1), Vector3(at.x, 5.72, at.z), true)
	arm.rod(FurnitureKit.gunmetal(), 0.05, Vector3(at.x, 5.5, 0.0), Vector3(at.x, 5.72, at.z * 0.7), true)
	arm.cylinder(FurnitureKit.gunmetal(), 0.42, 0.12, _at(at.x, 5.8, at.z), true, false, 24)
	arm.build(self, "CapsuleArm")
	var turning := KitSpinner.new()
	turning.name = "GiantCapsule"
	turning.axis = Vector3.UP
	turning.turns_per_second = 0.06
	turning.position = at
	add_child(turning)
	var shell := MeshBatch.new()
	var red := MegablockKit.flat(Color(0.86, 0.08, 0.2), 0.22)
	var rim := Vector2(cos(deg_to_rad(SEAM)), sin(deg_to_rad(SEAM))) * 1.1
	var bowl := PackedVector2Array()
	var dome := PackedVector2Array()
	for i in 11:
		# The seam's low, or from down there it's all bowl and no cat.
		var a := deg_to_rad(lerpf(-90.0, SEAM, i / 10.0))
		var b := deg_to_rad(lerpf(SEAM, 90.0, i / 10.0))
		bowl.append(Vector2(maxf(cos(a), 0.0001), sin(a)) * 1.1)
		dome.append(Vector2(maxf(cos(b), 0.0001), sin(b)) * 1.1)
	shell.lathe(red, bowl, Transform3D.IDENTITY, 36)
	shell.lathe(red, PackedVector2Array([Vector2(rim.x, rim.y - 0.06), Vector2(rim.x + 0.06, rim.y), Vector2(rim.x, rim.y + 0.06)]), Transform3D.IDENTITY, 36)
	shell.lathe(FurnitureKit.paint(Color(0.9, 0.86, 0.78)), PackedVector2Array([Vector2(rim.x - 0.02, rim.y - 0.02), Vector2(0.0001, rim.y - 0.02)]), Transform3D.IDENTITY, 36)
	shell.lathe(GachaKit.clear(), dome, Transform3D.IDENTITY, 36)
	var glint := MegablockKit.glow(Color(1.0, 0.86, 0.84), 0.5)
	for k in 3:
		# Moulding lines up the clear half, which are what you see of it.
		for i in 10:
			var turn := Basis(Vector3.UP, TAU * k / 3.0)
			shell.rod(glint, 0.012, turn * Vector3(dome[i].x, dome[i].y, 0.0), turn * Vector3(dome[i + 1].x, dome[i + 1].y, 0.0))
	shell.build(turning, "Shell", false)
	var cat := GachaToys.make("cat")
	cat.scale = Vector3.ONE * 1.35
	cat.position.y = rim.y - 0.02
	turning.add_child(cat)


# --- Inside -------------------------------------------------------------------------------

func _build_shell(batch: MeshBatch) -> void:
	var mid_z := (DEPTH + FRONT_WALL) / 2.0
	batch.box(_concrete, Vector3(SIDE_WALL, frontage_height, DEPTH - FRONT_WALL), _at(-WIDTH / 2.0 + SIDE_WALL / 2.0, frontage_height / 2.0, mid_z))
	batch.box(_concrete, Vector3(WIDTH, frontage_height, BACK_WALL), _at(0.0, frontage_height / 2.0, DEPTH + BACK_WALL / 2.0))
	batch.box(_dark, Vector3(WIDTH, 0.3, DEPTH), _at(0.0, INSIDE_HEIGHT + 0.15, DEPTH / 2.0), false)
	# Painted plaster over the concrete, teal to the height of the machines
	# and what was once pink above.
	var pink := MegablockKit.flat(Color(0.34, 0.15, 0.2), 0.9)
	var teal := MegablockKit.flat(Color(0.06, 0.21, 0.23), 0.75)
	var length := DEPTH - FRONT_WALL
	for wall: Array in [[LEFT + 0.01, 1.0], [RIGHT - 0.01, -1.0]]:
		batch.box(pink, Vector3(0.02, INSIDE_HEIGHT - 1.7, length), _at(wall[0], (INSIDE_HEIGHT + 1.7) / 2.0, mid_z), false)
		batch.box(teal, Vector3(0.02, 1.7, length), _at(wall[0], 0.85, mid_z), false)
		batch.box(BoozerKit.brass(), Vector3(0.05, 0.05, length), _at(wall[0] + wall[1] * 0.02, 1.7, mid_z), false)
	batch.box(pink, Vector3(RIGHT - LEFT, INSIDE_HEIGHT, 0.02), _at((LEFT + RIGHT) / 2.0, INSIDE_HEIGHT / 2.0, DEPTH - 0.01), false)
	# Checked lino, worn through where everybody stands.
	var tiles: Array[Material] = [MegablockKit.flat(Color(0.33, 0.1, 0.16), 0.42), MegablockKit.flat(Color(0.4, 0.36, 0.3), 0.45), MegablockKit.flat(Color(0.2, 0.17, 0.17), 0.85)]
	var step := Vector2((RIGHT - LEFT) / 16.0, length / 17.0)
	for i in 16:
		for j in 17:
			var tile: Material = tiles[(i + j) % 2] if _rng.randf() > 0.07 else tiles[2]
			batch.box(tile, Vector3(step.x - 0.008, 0.02, step.y - 0.008), _at(LEFT + step.x * (i + 0.5), 0.004, FRONT_WALL + step.y * (j + 0.5)), false)


## Strings of capsules, pipes, and paper flags hung every way there is.
func _build_overhead(batch: MeshBatch) -> void:
	for x: float in [-3.3, -3.05, 3.4]:
		batch.rod(FurnitureKit.gunmetal(), 0.06, Vector3(x, INSIDE_HEIGHT - 0.12, FRONT_WALL), Vector3(x, INSIDE_HEIGHT - 0.12, DEPTH))
	batch.box(FurnitureKit.steel(), Vector3(0.5, 0.32, DEPTH - 0.8), _at(1.9, INSIDE_HEIGHT - 0.2, DEPTH / 2.0 + 0.3), false)
	var places: Array = []
	var flex := MegablockKit.flat(Color(0.06, 0.05, 0.06), 0.8)
	for k in 6:
		var from := Vector3(LEFT, 3.75 + 0.25 * (k % 2), 0.9 + k * 1.2)
		var to := Vector3(RIGHT, 3.75 + 0.25 * ((k + 1) % 2), 1.3 + ((k * 2 + 1) % 5) * 0.5 + k * 0.9)
		var last := from
		for i in range(1, 19):
			var t := i / 18.0
			var at := from.lerp(to, t) + Vector3.DOWN * sin(PI * t) * 0.55
			batch.rod(flex, 0.007, last, at)
			last = at
			if i < 18:
				places.append([Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.3, 0.3), 0.0, PI + _rng.randf_range(-0.3, 0.3))).scaled(Vector3.ONE * 0.13), at + Vector3.DOWN * 0.07), GachaKit.CAPSULES[(i + k) % GachaKit.CAPSULES.size()]])
	GachaKit.capsules(self, places, "Strings")
	# Long flags, down between the lamps.
	var flags: Array = [["大当たり", Color(0.6, 0.06, 0.1), -1.9, 2.3], ["もう一回", Color(0.07, 0.3, 0.34), 2.0, 4.0], ["まわして", Color(0.68, 0.42, 0.06), -1.8, 5.9]]
	for flag: Array in flags:
		var at := Vector3(flag[2], INSIDE_HEIGHT - 0.35, flag[3])
		batch.rod(FurnitureKit.black_iron(), 0.014, at + Vector3(-0.28, 0.0, 0.0), at + Vector3(0.28, 0.0, 0.0))
		for s: float in [-0.24, 0.24]:
			batch.rod(flex, 0.005, at + Vector3(s, 0.0, 0.0), at + Vector3(s * 0.4, 0.35, 0.0))
		batch.box(FurnitureKit.cloth(flag[1]), Vector3(0.46, 1.42, 0.008), _at(at.x, at.y - 0.71, at.z), false)
		for turn: float in [0.0, 180.0]:
			GachaKit.words(self, flag[0], Vector3(at.x, at.y - 0.71, at.z + (0.008 if turn == 0.0 else -0.008)), turn, 0.29, GachaKit.CREAM, true, false)


## One long wall of machines: banks two high, with the working ones between.
func _build_bank(batch: MeshBatch, wall: int) -> void:
	var out := 1.0 if wall == 0 else -1.0
	var turn := Basis(Vector3.UP, out * PI / 2.0)
	var x := LEFT if wall == 0 else RIGHT
	var z := BANK_START
	var places: Array = []
	var tones: Array[Color] = [Color(0.62, 0.08, 0.1), Color(0.08, 0.34, 0.38), Color(0.68, 0.45, 0.08), Color(0.6, 0.56, 0.48), Color(0.52, 0.12, 0.3), Color(0.14, 0.2, 0.42)]
	for i in (WALLS[wall] as Array).size():
		var set_id: String = WALLS[wall][i]
		if set_id != "":
			z += MACHINE_WIDTH / 2.0
			var machine := GachaMachine.new(set_id)
			machine.name = set_id.to_pascal_case()
			machine.position = Vector3(x + out * 0.34, 0.0, z)
			machine.basis = turn
			add_child(machine)
			machines.append(machine)
			_jingles.append(GachaKit.jingle(self, GachaSets.SETS[set_id]["tune"], machine.position + Vector3(0.0, 1.3, 0.0)))
			batch.add_solid(Vector3(0.62, 1.75, MACHINE_WIDTH), _at(x + out * 0.31, 0.875, z))
			z += MACHINE_WIDTH / 2.0
			continue
		z += BANK_WIDTH / 2.0
		batch.box(_dark, Vector3(0.42, BANK_FOOT, BANK_WIDTH), _at(x + out * 0.22, BANK_FOOT / 2.0, z), false)
		for row in 2:
			var spent := (i + row * 2 + wall) % 5 == 3
			var card := GachaKit.SOLD_OUT if spent else _rng.randi() % 7
			GachaKit.bank_machine(batch, places, Transform3D(turn, Vector3(x + out * 0.245, BANK_FOOT + row * 0.74, z)), tones[_rng.randi() % tones.size()], card, _rng)
		batch.add_solid(Vector3(0.5, 1.62, BANK_WIDTH), _at(x + out * 0.25, 0.81, z))
		z += BANK_WIDTH / 2.0
	GachaKit.capsules(self, places, "Bank%d" % wall)
	_posters(batch, wall)
	# Boxes of refills on top of the banks, and one shelf of them over that.
	for k in 5:
		var bz: float = [1.2, 1.65, 3.2, 4.65, 6.45][k]
		var size := Vector3(_rng.randf_range(0.3, 0.42), _rng.randf_range(0.2, 0.34), _rng.randf_range(0.34, 0.46))
		batch.box(MegablockKit.flat(Color(0.4, 0.28, 0.17).darkened(_rng.randf() * 0.3), 0.95), size, Transform3D(Basis(Vector3.UP, _rng.randf_range(-0.15, 0.15)), Vector3(x + out * 0.24, 1.63 + size.y / 2.0, bz)), false)
		batch.quad_from_sheet(GachaKit.inserts(), Vector2(0.17, 0.17), Transform3D(turn, Vector3(x + out * (0.26 + size.x / 2.0 + 0.03), 1.63 + size.y * 0.5, bz)), GachaKit.insert_uv(_rng.randi() % 7))


## Prints of what's in the machines, one over another, up to the ceiling.
func _posters(batch: MeshBatch, wall: int) -> void:
	var out := 1.0 if wall == 0 else -1.0
	var turn := Basis(Vector3.UP, out * PI / 2.0)
	var x := LEFT + 0.03 if wall == 0 else RIGHT - 0.03
	var cards := GachaToys.printed(GachaToys.CARDS)
	var layer := 0
	for k in 9:
		var z := 1.0 + k * 0.74 + _rng.randf_range(-0.08, 0.08)
		for row in 2:
			if absf(z - 3.9) < 1.25 and row == 1:
				continue  # The neon's here.
			layer += 1
			var y := (2.5 if row == 0 else 3.45) + _rng.randf_range(-0.09, 0.09)
			var place := Transform3D(turn * Basis(Vector3.BACK, _rng.randf_range(-0.07, 0.07)), Vector3(x + out * 0.0012 * layer, y, z))
			if _rng.randf() < 0.5:
				var cell := _rng.randi() % 6
				batch.quad_from_sheet(cards, Vector2(0.62, 0.93), place, Rect2((cell % 3) / 3.0, (cell / 3) / 2.0, 1.0 / 3.0, 0.5))
			else:
				batch.quad_from_sheet(GachaKit.inserts(), Vector2(0.72, 0.72), place, GachaKit.insert_uv(_rng.randi() % 7))
	# Lit words over the lot.
	var sign := Vector3(x + out * 0.09, 3.42, 3.9)
	batch.box(_dark, Vector3(0.06, 0.95, 2.3), _at(x + out * 0.05, sign.y, sign.z), false)
	GachaKit.words(self, "ガチャガチャ" if wall == 0 else "全部そろえ！", sign, out * 90.0, 0.36, (PINK if wall == 0 else TEAL).lerp(Color.WHITE, 0.2))
	GachaKit.words(self, "TURN  POP  REPEAT" if wall == 0 else "GET THEM ALL", sign + Vector3(0.0, -0.33, 0.0), out * 90.0, 0.13, GachaKit.CREAM)


## Low machines back to back down the middle, with a crowd on the top.
func _build_island(batch: MeshBatch) -> void:
	var places: Array = []
	var tones: Array[Color] = [Color(0.68, 0.45, 0.08), Color(0.52, 0.12, 0.3), Color(0.08, 0.34, 0.38)]
	var count := 4
	var length := count * BANK_WIDTH
	batch.box(_dark, Vector3(0.94, 0.2, length), _at(ISLAND.x, 0.1, ISLAND.z), false)
	for side: float in [-1.0, 1.0]:
		for i in count:
			var at := ISLAND + Vector3(side * 0.24, 0.2, (i - (count - 1) / 2.0) * BANK_WIDTH)
			GachaKit.bank_machine(batch, places, Transform3D(Basis(Vector3.UP, side * PI / 2.0), at), tones[(i + int(side > 0.0)) % 3], _rng.randi() % 7, _rng)
	batch.bevel_box(BoozerKit.wood(Color(0.62, 0.32, 0.24)), Vector3(1.0, 0.05, length + 0.06), _at(ISLAND.x, 0.965, ISLAND.z), 0.012, false)
	batch.add_solid(Vector3(0.98, 1.0, length), _at(ISLAND.x, 0.5, ISLAND.z))
	# A tray of loose ones along the top, up to the statues' knees.
	for s: float in [-1.0, 1.0]:
		batch.box(FurnitureKit.paint(Color(0.55, 0.06, 0.1)), Vector3(0.03, 0.12, length), _at(ISLAND.x + s * 0.45, 1.05, ISLAND.z), false)
		batch.box(FurnitureKit.paint(Color(0.55, 0.06, 0.1)), Vector3(0.93, 0.12, 0.03), _at(ISLAND.x, 1.05, ISLAND.z + s * length / 2.0), false)
	for k in 110:
		var at := Vector3(ISLAND.x + _rng.randf_range(-0.38, 0.38), 1.045, ISLAND.z + _rng.randf_range(-0.94, 0.94))
		at.y += 0.09 * (k / 60)
		places.append([Transform3D(Basis.from_euler(Vector3(_rng.randf() * TAU, _rng.randf() * TAU, 0.0)).scaled(Vector3.ONE * 0.11), at), GachaKit.CAPSULES[_rng.randi() % GachaKit.CAPSULES.size()]])
	GachaKit.capsules(self, places, "IslandCapsules")
	for statue: Array in [["daruma", -0.62, 0.62, PI], ["rat", 0.02, 0.72, PI + 0.3], ["cat", 0.62, 0.68, PI - 0.25]]:
		var toy := GachaToys.make(statue[0])
		toy.scale = Vector3.ONE * (statue[2] as float)
		toy.position = ISLAND + Vector3(0.0, 1.0, statue[1])
		toy.rotation.y = statue[3]
		add_child(toy)


func _build_back(batch: MeshBatch) -> void:
	cabinet = GachaCabinet.new()
	cabinet.name = "Cabinet"
	cabinet.position = Vector3(-0.45, 0.0, DEPTH - GachaCabinet.DEPTH - 0.06)
	cabinet.rotation.y = PI
	add_child(cabinet)
	var swapper := GachaMachine.new("")
	swapper.name = "SwapMachine"
	swapper.position = Vector3(1.75, 0.0, DEPTH - 0.38)
	swapper.rotation.y = PI
	add_child(swapper)
	machines.append(swapper)
	batch.add_solid(Vector3(0.9, 1.75, 0.62), _at(1.75, 0.875, DEPTH - 0.38))
	batch.box(_dark, Vector3(3.3, 0.62, 0.06), _at(-0.45, 3.72, DEPTH - 0.06), false)
	GachaKit.words(self, "みんなのたからもの", Vector3(-0.45, 3.79, DEPTH - 0.1), 180.0, 0.3, GachaKit.YELLOW)
	GachaKit.words(self, "EVERYBODY'S TREASURES", Vector3(-0.45, 3.52, DEPTH - 0.1), 180.0, 0.11, GachaKit.CREAM)
	batch.box(_dark, Vector3(1.2, 0.62, 0.05), _at(1.75, 2.75, DEPTH - 0.05), false)
	GachaKit.words(self, "おまけ交換", Vector3(1.75, 2.84, DEPTH - 0.085), 180.0, 0.2, PINK.lerp(Color.WHITE, 0.25))
	GachaKit.words(self, "5 SPARES = 1 NEW", Vector3(1.75, 2.6, DEPTH - 0.085), 180.0, 0.085, GachaKit.CREAM)
	# More prints, over the bench and round the swap machine.
	var cards := GachaToys.printed(GachaToys.CARDS)
	for k in 9:
		var spot: Vector2 = [Vector2(-3.2, 1.75), Vector2(-2.5, 1.9), Vector2(-3.15, 2.75), Vector2(-2.45, 2.95), Vector2(-3.2, 3.75), Vector2(2.75, 2.35), Vector2(3.5, 2.1), Vector2(3.45, 3.1), Vector2(2.7, 3.35)][k]
		var place := Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.BACK, _rng.randf_range(-0.08, 0.08)), Vector3(spot.x, spot.y, DEPTH - 0.024 - k * 0.0012))
		if k % 3 == 1:
			batch.quad_from_sheet(GachaKit.inserts(), Vector2(0.72, 0.72), place, GachaKit.insert_uv((k * 5) % 7))
		else:
			batch.quad_from_sheet(cards, Vector2(0.62, 0.93), place, Rect2(((k * 5) % 3) / 3.0, (k % 2) / 2.0, 1.0 / 3.0, 0.5))
	# The bin for empties, which is where most of them don't go.
	var bin := Vector3(3.2, 0.0, DEPTH - 0.6)
	batch.lathe(FurnitureKit.steel(), PackedVector2Array([Vector2(0.0, 0.02), Vector2(0.3, 0.02), Vector2(0.36, 0.72), Vector2(0.38, 0.74), Vector2(0.34, 0.72), Vector2(0.3, 0.4)]), Transform3D(Basis.IDENTITY, bin), 24)
	batch.add_solid(Vector3(0.66, 0.74, 0.66), _at(bin.x, 0.37, bin.z))
	batch.box(MegablockKit.flat(Color(0.75, 0.68, 0.52), 0.95), Vector3(0.62, 0.34, 0.01), _at(bin.x, 1.4, DEPTH - 0.03), false)
	GachaKit.words(self, "カラ入れ", Vector3(bin.x, 1.45, DEPTH - 0.04), 180.0, 0.11, Color(0.55, 0.05, 0.1), false, false)
	GachaKit.words(self, "EMPTIES HERE", Vector3(bin.x, 1.32, DEPTH - 0.04), 180.0, 0.06, GachaKit.INK, false, false)
	var places: Array = []
	for k in 46:
		var a := _rng.randf() * TAU
		var r := sqrt(_rng.randf()) * 0.28
		places.append([_tumbled(bin + Vector3(cos(a) * r, 0.66 + (0.28 - r) * 0.5 + _rng.randf() * 0.05, sin(a) * r)), GachaKit.CAPSULES[k % 7]])
	for k in 34:
		# On the floor, along the skirting and under the machines' feet.
		var side := -1.0 if k % 2 == 0 else 1.0
		var spot := Vector3((LEFT + 0.72 if side < 0.0 else RIGHT - 0.72) - side * _rng.randf() * 0.25, 0.055, _rng.randf_range(1.0, 7.4))
		if k > 22:
			spot = bin + Vector3(_rng.randf_range(-0.8, 0.2), 0.055, _rng.randf_range(-0.9, -0.45))
		places.append([_tumbled(spot), GachaKit.CAPSULES[(k * 3) % 7]])
	GachaKit.capsules(self, places, "Empties")


func _tumbled(at: Vector3) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(_rng.randf() * TAU, _rng.randf() * TAU, _rng.randf() * TAU)).scaled(Vector3.ONE * 0.11), at)


# --- Lamps and clutter ----------------------------------------------------------------------

func _build_lights() -> void:
	_lamp("FrontLamp", Vector3(-0.8, 4.7, -2.3), PINK.lerp(WARM, 0.35), 2.4, 6.5)
	_lamp_on = _lamp("DoorLamp", Vector3(0.0, 2.75, 0.1), WARM, 1.8, 5.0)
	_lamp("PinkNeon", Vector3(LEFT + 1.0, 3.2, 3.9), PINK, 1.9, 4.6)
	_lamp("TealNeon", Vector3(RIGHT - 1.0, 3.2, 3.9), TEAL, 1.5, 4.6)
	_lamp("CabinetLamp", Vector3(-0.3, 2.5, 6.7), WARM, 2.1, 4.6)
	GrimeKit.strip_light(self, Vector3(0.15, 3.35, 2.6), 90.0, false, Color(1.0, 0.92, 0.84))
	GrimeKit.strip_light(self, Vector3(0.15, 3.35, 5.4), 90.0, true, Color(1.0, 0.92, 0.84))


func _lamp(node_name: String, pos: Vector3, color: Color, energy: float, reach: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.name = node_name
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.light_specular = 0.15
	light.position = pos
	add_child(light)
	return light


func _build_clutter() -> void:
	# Somewhere to sit and be disappointed.
	FurnitureKit.bench(self, Vector3(-2.75, 0.0, DEPTH - 0.42), 0.0, 1.5)
	for stool: Array in [[Vector3(-1.75, 0.0, 2.0), 20.0], [Vector3(2.2, 0.0, 5.6), -40.0]]:
		GrimeKit.model(self, "plastic_crate_03", stool[0], stool[1])
	GrimeKit.model(self, "cardboard_box_01", Vector3(3.3, 0.0, 0.85), 14.0)
	GrimeKit.model(self, "trashbag", Vector3(-3.3, 0.0, DEPTH - 1.1), 30.0)
	GrimeKit.model(self, "security_camera_01", Vector3(LEFT + 0.2, 4.1, 0.75), 120.0, 1.0, false)
	GrimeKit.vent(self, Vector3(3.45, 4.05, DEPTH - 0.03), 180.0, true, 0.7)
	GrimeKit.litter(self, Vector3(0.0, 0.02, 4.5), 3.2, 26, 41)
	for mark: Array in [["dirt", Vector3(-1.9, 0.016, 3.0), Vector2(2.2, 3.4)], ["dirt", Vector3(2.0, 0.016, 5.0), Vector2(2.0, 3.0)], ["puddle", Vector3(1.6, 0.017, 1.4), Vector2(1.3, 0.9)]]:
		GrimeKit.decal(self, mark[0], mark[1], mark[2], 15.0)
	BoozerKit.chalkboard(self, Vector3(-3.0, 0.0, -0.95), 172.0, "\n1 KIN A GO\nNO REFUNDS\nNO STAFF\nNO SHAKING")


static func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))
