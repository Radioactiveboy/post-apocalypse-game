class_name PrizeHatch
extends Area3D
## A steel hatch at chest height on the service corridor, behind Tengoku, with
## no sign and a worn patch on the floor in front. Somebody in there buys
## Heaven plaques for Kin (Traders, "tengoku_hatch"), and all anybody's ever
## seen of them is the glove. A fifth goes in the Kings' red tin; less, if
## you're one of theirs.
##
## The node is on the floor against the wall, facing the corridor along +Z.

const TRADER := "tengoku_hatch"
const TRADER_REP := "tengoku_hatch_rep"
const REP_FLAG := "kings_rep"

var parlour: TengokuParlour


func _ready() -> void:
	monitoring = false
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.0, 1.2, 0.5)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, 1.2, 0.05)
	add_child(collision)
	_build()


## Who's paying: they go easier on a Kings' Rep.
static func trader() -> String:
	return TRADER_REP if DialogueState.has_flag(REP_FLAG) else TRADER


func prompt() -> String:
	return "[E] Knock on the hatch"


func prompt_info() -> Dictionary:
	return {"verb": "Knock on", "name": "the hatch", "tag": "", "tag_color": Color.WHITE}


func marker_position() -> Vector3:
	return global_position + global_basis * Vector3(0.0, 1.3, 0.1)


func marker_radius() -> float:
	return 0.5


func interact(player: Node) -> void:
	if parlour and not parlour.has_power():
		player.emit_signal("message", "Shut. In the dark behind it somebody shifts their weight, and waits.")
		return
	# What was sold here last time has gone back round to the counter.
	Traders.stock(trader()).clear()
	ShopWindow.open_for(trader(), player)


func _build() -> void:
	var batch := MeshBatch.new()
	var at := func(x: float, y: float, z: float, turn := Basis.IDENTITY) -> Transform3D: return Transform3D(turn, Vector3(x, y, z))
	var hole := ParlourBack.HATCH.size
	var y := ParlourBack.HATCH.position.y
	var deep := Shop.BACK_WALL
	var iron := FurnitureKit.gunmetal()
	# A frame round the hole, a sill worn bright, and its shutter pushed up.
	for side: float in [-1.0, 1.0]:
		batch.box(iron, Vector3(0.07, hole.y + 0.14, deep + 0.05), at.call(side * hole.x / 2.0, y + hole.y / 2.0, -deep / 2.0 + 0.025), false)
	batch.box(iron, Vector3(hole.x + 0.14, 0.07, deep + 0.05), at.call(0.0, y + hole.y, -deep / 2.0 + 0.025), false)
	batch.bevel_box(FurnitureKit.bright_metal(), Vector3(hole.x + 0.2, 0.04, deep + 0.22), at.call(0.0, y, -deep / 2.0 + 0.08), 0.01, false)
	batch.box(TengokuKit.rust(), Vector3(hole.x + 0.02, 0.44, 0.02), at.call(0.0, y + hole.y + 0.2, 0.06), false)
	batch.box(iron, Vector3(0.2, 0.03, 0.05), at.call(0.0, y + hole.y + 0.04, 0.08), false)
	# Inside: a dark little room, a bead curtain, the red tin and a stack of Kin.
	batch.box(MegablockKit.flat(Color(0.1, 0.035, 0.03), 0.95), Vector3(1.6, 1.4, 0.02), at.call(0.0, 1.3, -1.15), false)
	for i in 11:
		var x := -0.4 + i * 0.08
		batch.rod(TengokuKit.enamel([Color(0.55, 0.12, 0.06), Color(0.6, 0.42, 0.12)][i % 2]), 0.009, Vector3(x, 1.12, -0.72), Vector3(x, 2.0, -0.74))
	batch.bevel_box(TengokuKit.enamel(Color(0.62, 0.05, 0.04)), Vector3(0.17, 0.13, 0.12), at.call(-0.23, y + 0.085, -0.17, Basis(Vector3.UP, 0.2)), 0.01, false)
	batch.box(MegablockKit.flat(Color(0.02, 0.02, 0.02), 0.8), Vector3(0.07, 0.006, 0.012), at.call(-0.23, y + 0.152, -0.17, Basis(Vector3.UP, 0.2)), false)
	for stack: Array in [[0.24, -0.2, 7], [0.18, -0.13, 4], [0.27, -0.12, 9]]:
		batch.cylinder(BoozerKit.brass(), 0.021, 0.008 * float(stack[2]), at.call(stack[0], y + 0.02 + 0.004 * float(stack[2]), stack[1]), true, false, 8)
	_build_hand(batch, Vector3(0.0, y + 0.045, -0.1))
	batch.build(self, "Hatch", false)
	BoozerKit.lantern(self, Vector3(0.0, 2.45, 0.28), 0.32, Color(0.95, 0.35, 0.12))
	var hook := MeshBatch.new()
	hook.rod(FurnitureKit.black_iron(), 0.012, Vector3(0.0, 2.47, 0.0), Vector3(0.0, 2.47, 0.3), true)
	hook.build(self, "Hook", false)
	# Where everybody's stood.
	MegablockKit.decal(self, "dirt", Vector3(0.0, 0.0, 0.55), Vector3(1.1, 0.0, 0.8))
	MegablockKit.wall_decal(self, "leak", Vector3(0.7, 1.9, 0.005), Vector2(0.7, 2.4))
	BoozerKit.text(self, "NO.", Vector3(-0.62, 1.32, 0.012), 0.0, 60, Color(0.75, 0.7, 0.62), false, 0.0016)


## A hand in a black glove, palm up on the sill, and a sleeve going back into
## the dark.
func _build_hand(batch: MeshBatch, at: Vector3) -> void:
	var glove := FurnitureKit.vinyl(Color(0.035, 0.03, 0.035))
	batch.bevel_box(glove, Vector3(0.088, 0.03, 0.098), Transform3D(Basis(Vector3.RIGHT, -0.12), at), 0.012, false)
	for i in 4:
		var x := -0.033 + i * 0.022
		var length := 0.078 - absf(i - 1.4) * 0.009
		var knuckle := at + Vector3(x, 0.006, 0.045)
		var bend := knuckle + Vector3(x * 0.14, 0.006, length * 0.58)
		batch.rod(glove, 0.0105, knuckle, bend, true)
		batch.rod(glove, 0.0098, bend, bend + Vector3(0.0, 0.021, length * 0.38), true)
	batch.rod(glove, 0.012, at + Vector3(0.04, 0.004, -0.012), at + Vector3(0.075, 0.018, 0.03), true)
	batch.rod(glove, 0.011, at + Vector3(0.075, 0.018, 0.03), at + Vector3(0.082, 0.034, 0.058), true)
	batch.rod(glove, 0.034, at + Vector3(0.0, 0.0, -0.045), at + Vector3(-0.01, 0.012, -0.1), true)
	batch.rod(FurnitureKit.cloth(Color(0.16, 0.05, 0.07)), 0.05, at + Vector3(-0.008, 0.012, -0.09), at + Vector3(-0.05, 0.05, -0.5), true)
