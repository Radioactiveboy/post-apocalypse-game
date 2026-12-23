class_name VendingMachine
extends Area3D
## A Ration-Mat 40: a coin-op vendor machine taking Imperial Kin. The node
## sits on the floor at the machine's front, which faces local +Z; the
## cabinet stands behind it. The interact key opens VendingScreen.
##
## It keeps its own stock (rows A to C, coils 1 to 3) and remembers an item
## stuck in the coil or left in the tray between visits.

const WIDTH := 1.05
const HEIGHT := 1.95
const DEPTH := 0.8
## Price (Kin) and how many each coil holds; codes are row letter + number.
const STOCK: Array = [
	["A1", "ration_bar", 2, 6], ["A2", "ration_bar", 2, 6], ["A3", "canned_food", 5, 3],
	["B1", "kaff_can", 2, 5], ["B2", "kaff_can", 2, 5], ["B3", "water", 3, 4],
	["C1", "bandage_roll", 6, 3], ["C2", "lockpick", 4, 4], ["C3", "medkit", 22, 1],
]

## [{code, id, price, count}] for each coil.
var coils: Array[Dictionary] = []
## Code of a coil whose item is hung up half way out, or "".
var jammed := ""
## An item id sitting in the tray, not taken yet, or "".
var tray := ""


func _ready() -> void:
	add_to_group(SaveGame.GROUP)
	monitoring = false
	for entry: Array in STOCK:
		coils.append({"code": entry[0], "id": entry[1], "price": entry[2], "count": entry[3]})
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.2, 2.0, 1.0)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, 1.0, 0.4)
	add_child(collision)
	_build_cabinet()


func prompt() -> String:
	return "[E] Use the Ration-Mat"


func prompt_info() -> Dictionary:
	var tag := ""
	if tray != "":
		tag = "ITEM IN TRAY"
	elif jammed != "":
		tag = "JAMMED"
	return {"verb": "Use", "name": "Ration-Mat 40", "tag": tag, "tag_color": Color(0.4, 1.0, 0.55)}


func marker_position() -> Vector3:
	return global_position + global_basis * Vector3(0.0, 1.5, -0.2)


func marker_radius() -> float:
	return 0.7


func interact(player: Node) -> void:
	VendingScreen.open_for(self, player)


func save_key() -> String:
	return SaveGame.place_key("vending", self)


func save_state() -> Dictionary:
	var counts := {}
	for entry in coils:
		counts[entry["code"]] = [entry["id"], entry["count"]]
	return {"coils": counts, "jammed": jammed, "tray": tray}


func load_state(state: Dictionary) -> void:
	for entry in coils:
		var saved: Array = state["coils"].get(entry["code"], ["", 0])
		if saved[0] == entry["id"]:
			entry["count"] = saved[1]
	jammed = state["jammed"] if not coil(state["jammed"]).is_empty() else ""
	tray = state["tray"] if Items.DEFS.has(state["tray"]) else ""


func coil(code: String) -> Dictionary:
	for entry in coils:
		if entry["code"] == code:
			return entry
	return {}


# --- Cabinet ---------------------------------------------------------------------

func _build_cabinet() -> void:
	var batch := MeshBatch.new()
	var body := MegablockKit.metal_panel(Color(0.5, 0.12, 0.08))
	var trim := MegablockKit.metal_panel(Color(0.2, 0.2, 0.2))
	var back := -DEPTH / 2.0
	var front := 0.0
	# Cabinet, standing behind the node.
	batch.box(body, Vector3(WIDTH, HEIGHT, DEPTH), Transform3D(Basis.IDENTITY, Vector3(0.0, HEIGHT / 2.0 + 0.05, back)))
	batch.box(trim, Vector3(WIDTH + 0.04, 0.08, DEPTH + 0.04), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.04, back)), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(WIDTH, 0.1, 0.02), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.12, front + 0.005)), false)
	# Glass window on the left with three lit shelves of stock behind it.
	var win := Rect2(-0.47, 0.62, 0.68, 1.12)
	var win_c := Vector3(win.get_center().x, win.get_center().y, front - 0.06)
	batch.box(MegablockKit.window_glow(), Vector3(win.size.x, win.size.y, 0.01), Transform3D(Basis.IDENTITY, win_c + Vector3(0.0, 0.0, -0.08)), false, Color(0.35, 0.55, 0.5) * 0.35)
	var palette: Array[Color] = [Color(0.85, 0.55, 0.2), Color(0.85, 0.75, 0.6), Color(0.3, 0.2, 0.15), Color(0.4, 0.6, 0.85), Color(0.85, 0.82, 0.72), Color(0.75, 0.2, 0.2)]
	for row in 3:
		var y := win.end.y - 0.12 - row * 0.36
		batch.box(trim, Vector3(win.size.x, 0.02, 0.2), Transform3D(Basis.IDENTITY, Vector3(win_c.x, y - 0.13, front - 0.15)), false)
		for col in 3:
			var x := win.position.x + 0.12 + col * 0.22
			var tint: Color = palette[(row * 3 + col) % palette.size()]
			for k in 2:
				batch.box(MegablockKit.window_glow(), Vector3(0.12, 0.16, 0.05), Transform3D(Basis.IDENTITY, Vector3(x, y - 0.03, front - 0.1 - k * 0.07)), false, tint * 0.5)
			# Coil.
			batch.rod(MegablockKit.metal_panel(Color(0.7, 0.7, 0.7)), 0.004, Vector3(x - 0.06, y - 0.11, front - 0.03), Vector3(x + 0.06, y - 0.11, front - 0.2))
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.6, 0.8, 0.8, 0.14)
	glass.roughness = 0.05
	glass.metallic = 0.3
	batch.box(glass, Vector3(win.size.x, win.size.y, 0.01), Transform3D(Basis.IDENTITY, Vector3(win_c.x, win_c.y, front + 0.005)), false)
	for x: float in [win.position.x - 0.02, win.end.x + 0.02]:
		batch.box(trim, Vector3(0.04, win.size.y + 0.04, 0.04), Transform3D(Basis.IDENTITY, Vector3(x, win_c.y, front)), false)
	for y: float in [win.position.y - 0.02, win.end.y + 0.02]:
		batch.box(trim, Vector3(win.size.x + 0.08, 0.04, 0.04), Transform3D(Basis.IDENTITY, Vector3(win_c.x, y, front)), false)
	# Control column: an LED display, a keypad, the coin slot.
	var cx := 0.36
	batch.box(trim, Vector3(0.24, 1.12, 0.03), Transform3D(Basis.IDENTITY, Vector3(cx, win_c.y, front + 0.01)), false)
	batch.box(MegablockKit.glow(Color(0.3, 1.0, 0.45), 1.6), Vector3(0.18, 0.08, 0.01), Transform3D(Basis.IDENTITY, Vector3(cx, 1.58, front + 0.03)), false)
	for i in 4:
		for j in 3:
			batch.box(MegablockKit.metal_panel(Color(0.7, 0.68, 0.6)), Vector3(0.045, 0.035, 0.02), Transform3D(Basis.IDENTITY, Vector3(cx - 0.06 + j * 0.06, 1.42 - i * 0.055, front + 0.035)), false)
	batch.box(MegablockKit.metal_panel(Color(0.8, 0.62, 0.3)), Vector3(0.1, 0.14, 0.03), Transform3D(Basis.IDENTITY, Vector3(cx, 1.0, front + 0.03)), false)
	batch.box(MegablockKit.flat(Color(0.02, 0.02, 0.02)), Vector3(0.012, 0.07, 0.02), Transform3D(Basis.IDENTITY, Vector3(cx, 1.0, front + 0.045)), false)
	# Dispense flap along the bottom.
	batch.box(MegablockKit.flat(Color(0.03, 0.03, 0.03)), Vector3(0.7, 0.28, 0.03), Transform3D(Basis.IDENTITY, Vector3(-0.1, 0.34, front + 0.005)), false)
	batch.box(MegablockKit.metal_panel(Color(0.35, 0.35, 0.35)), Vector3(0.7, 0.14, 0.02), Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(-0.1, 0.41, front + 0.02)), false)
	# Lit header with the maker's name.
	batch.box(MegablockKit.glow(Color(1.0, 0.72, 0.3), 1.8), Vector3(WIDTH - 0.1, 0.16, 0.02), Transform3D(Basis.IDENTITY, Vector3(0.0, HEIGHT - 0.08, front + 0.005)), false)
	batch.build(self, "Cabinet")
	var words := Label3D.new()
	words.text = "RATION-MAT 40"
	words.font_size = 48
	words.pixel_size = 0.0035
	words.modulate = Color(0.25, 0.08, 0.04)
	words.outline_size = 0
	words.position = Vector3(0.0, HEIGHT - 0.08, front + 0.02)
	FurnitureKit.fit_label(words, Vector2(WIDTH - 0.18, 0.2))
	add_child(words)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.6, 0.9, 0.85)
	glow.light_energy = 0.6
	glow.omni_range = 2.2
	glow.position = Vector3(0.0, 1.2, front + 0.5)
	add_child(glow)
