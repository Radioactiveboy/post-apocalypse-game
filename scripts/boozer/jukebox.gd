class_name Jukebox
extends Area3D
## The Baseline Boozer's jukebox: a Kin in the slot plays its one record that
## still works, a slow number older than the megablock. While it plays the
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


## Faces +Z, its back to the wall at the origin.
func _build() -> void:
	var batch := MeshBatch.new()
	var wood := BoozerKit.wood(Color(0.9, 0.55, 0.4), 0.35)
	var chrome := FurnitureKit.bright_metal()
	batch.bevel_box(wood, Vector3(0.86, 1.0, 0.52), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.5, 0.27)), 0.04)
	# The arched top.
	var arch := PackedVector2Array()
	for i in 17:
		var a := PI * i / 16.0
		arch.append(Vector2(cos(a) * 0.43, sin(a) * 0.43))
	batch.prism(wood, arch, 0.52, Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, 0.27)))
	# Speaker cloth and its chrome slats.
	batch.box(MegablockKit.flat(Color(0.16, 0.08, 0.05), 1.0), Vector3(0.6, 0.5, 0.02), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.36, 0.535)), false)
	for k in 5:
		batch.box(chrome, Vector3(0.02, 0.5, 0.03), Transform3D(Basis.IDENTITY, Vector3(-0.24 + k * 0.12, 0.36, 0.55)), false)
	batch.box(chrome, Vector3(0.7, 0.05, 0.05), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.72, 0.55)), false)
	batch.box(FurnitureKit.black_iron(), Vector3(0.1, 0.14, 0.03), Transform3D(Basis.IDENTITY, Vector3(0.3, 0.86, 0.54)), false)
	batch.build(self, "Cabinet")
	var lit := MeshBatch.new()
	var inner := PackedVector2Array()
	for i in 17:
		var a := PI * i / 16.0
		inner.append(Vector2(cos(a) * 0.29, sin(a) * 0.29))
	lit.prism(MegablockKit.glow(Color(1.0, 0.72, 0.35), 0.55), inner, 0.01, Transform3D(Basis.IDENTITY, Vector3(0.0, 1.02, 0.535)), false)
	for i in 12:
		var a := PI * (i + 0.5) / 12.0
		var tint := Color(1.0, 0.25, 0.12) if i % 2 == 0 else Color(0.25, 0.85, 0.5)
		lit.box(MegablockKit.glow(tint, 1.0), Vector3(0.09, 0.05, 0.03), Transform3D(Basis(Vector3.BACK, a + PI / 2.0), Vector3(cos(a) * 0.36, 1.0 + sin(a) * 0.36, 0.535)), false)
	for side: float in [-1.0, 1.0]:
		lit.box(MegablockKit.glow(Color(1.0, 0.45, 0.14), 1.0), Vector3(0.05, 0.85, 0.03), Transform3D(Basis.IDENTITY, Vector3(side * 0.37, 0.52, 0.535)), false)
	glow = Node3D.new()
	glow.name = "Glow"
	add_child(glow)
	lit.build(glow, "Lamps", false)
	BoozerKit.text(glow, "BASELINE\nSELECT-O-TONE", Vector3(0.0, 1.1, 0.546), 0.0, 34, Color(0.25, 0.08, 0.04), true, 0.0018)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.45, 0.2)
	light.light_energy = 1.0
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
	player.emit_signal("message", "The needle finds the one record that still plays")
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
