class_name Jukebox
extends Area3D
## The Baseline Boozer's jukebox: a Kin in the slot plays the one song left in
## it, a slow number older than the megablock. While it plays the
## game's own music stays down.

const TUNE_DB := -5.0

var playing := false
## Glowing parts, dark in a power cut.
var glow: Node3D

var _tune: AudioStreamPlayer3D


func _ready() -> void:
	monitoring = false
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.1, 1.7, 1.0)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, 0.85, 0.4)
	add_child(collision)
	_build()


## Faces +Z, its back to the wall at the origin: a scuffed black cabinet with
## a screen, a speaker behind steel bars and light tubes up its corners.
func _build() -> void:
	var batch := MeshBatch.new()
	var iron := FurnitureKit.black_iron()
	var steel := FurnitureKit.steel()
	batch.bevel_box(FurnitureKit.gunmetal(), Vector3(0.86, 1.62, 0.48), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.81, 0.25)), 0.03)
	batch.bevel_box(iron, Vector3(0.74, 0.62, 0.04), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.16, 0.49)), 0.01, false)
	batch.box(MegablockKit.flat(Color(0.03, 0.03, 0.035), 1.0), Vector3(0.7, 0.52, 0.02), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.38, 0.49)), false)
	for k in 9:
		batch.box(steel, Vector3(0.7, 0.018, 0.03), Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0.0, 0.15 + k * 0.057, 0.505)), false)
	# The shelf of buttons, and the coin slot.
	batch.bevel_box(steel, Vector3(0.78, 0.05, 0.16), Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0.0, 0.75, 0.53)), 0.01, false)
	batch.box(steel, Vector3(0.08, 0.13, 0.03), Transform3D(Basis.IDENTITY, Vector3(0.31, 0.66, 0.5)), false)
	batch.build(self, "Cabinet")
	var lit := MeshBatch.new()
	lit.quad(MegablockKit.window_glow(), Vector2(0.64, 0.5), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.17, 0.513)), Color(0.02, 0.1, 0.13))
	# The song's levels, frozen since the display stuck.
	for k in 12:
		var h := 0.03 + 0.1 * absf(sin(k * 1.9) * cos(k * 0.7))
		lit.box(MegablockKit.glow(BoozerKit.TEAL, 0.8), Vector3(0.03, h, 0.004), Transform3D(Basis.IDENTITY, Vector3(-0.253 + k * 0.046, 0.95 + h / 2.0, 0.516)), false)
	for k in 8:
		lit.box(MegablockKit.glow(BoozerKit.RED if k % 3 == 0 else BoozerKit.PAPER, 1.0), Vector3(0.05, 0.014, 0.05), Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(-0.3 + k * 0.075, 0.779, 0.54)), false)
	for side: float in [-1.0, 1.0]:
		lit.box(MegablockKit.glow(BoozerKit.MAGENTA, 0.85), Vector3(0.022, 1.5, 0.022), Transform3D(Basis.IDENTITY, Vector3(side * 0.412, 0.81, 0.497)), false)
	lit.box(MegablockKit.glow(BoozerKit.MAGENTA, 0.85), Vector3(0.82, 0.022, 0.022), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.57, 0.497)), false)
	glow = Node3D.new()
	glow.name = "Glow"
	add_child(glow)
	lit.build(glow, "Lamps", false)
	BoozerKit.lettering(glow, "歌", Vector3(-0.17, 1.26, 0.52), 0.0, 0.22, BoozerKit.MAGENTA.lightened(0.35))
	BoozerKit.text(glow, "ONE KIN\nONE SONG", Vector3(0.12, 1.26, 0.52), 0.0, 40, BoozerKit.TEAL.lightened(0.4), true, 0.0013)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.3, 0.6)
	light.light_energy = 1.1
	light.omni_range = 3.2
	light.position = Vector3(0.0, 1.1, 1.0)
	glow.add_child(light)


func prompt() -> String:
	return "[E] Stop the jukebox" if playing else "[E] Play the jukebox (1 Kin)"


func prompt_info() -> Dictionary:
	return {"verb": "Stop" if playing else "Play", "name": "Jukebox", "tag": "" if playing else "1 KIN", "tag_color": BoozerKit.GOLD}


func interact(player: Node) -> void:
	if playing:
		stop()
		return
	if not glow.visible:
		player.emit_signal("message", "Dead as the lights.")
		return
	var inventory: Inventory = player.get("inventory")
	if inventory == null or not inventory.remove("imperial_kin", 1):
		player.emit_signal("message", "It wants a Kin. You haven't got one.")
		return
	player.emit_signal("message", "It clicks through ninety-nine empty slots and finds a song")
	play()


func play() -> void:
	if playing:
		return
	playing = true
	_tune = BoozerKit.sound(self, "jukebox", Vector3(0.0, 0.8, 0.6), TUNE_DB, true, 30.0)
	_tune.unit_size = 7.0
	GameMusic.duck(get_tree(), true)


func stop() -> void:
	if not playing:
		return
	playing = false
	if is_instance_valid(_tune):
		_tune.queue_free()
	GameMusic.duck(get_tree(), false)


func _process(_delta: float) -> void:
	# Kept down: a conversation ending would bring the score back up.
	if playing:
		GameMusic.duck(get_tree(), true)


func _exit_tree() -> void:
	if playing:
		GameMusic.duck(get_tree(), false)
