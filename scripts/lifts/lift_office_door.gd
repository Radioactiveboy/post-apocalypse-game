class_name LiftOfficeDoor
extends BoothDoor
## The lift office's steel door (LiftOffice), with a Digi-Lock on the post by
## it. Out in the hall you can hack it (DoorMenu, if you've the equipment), or
## key in the code once Percy Lund's told you it. From inside there's only a
## handle. It swings shut behind you, for the sake of his nerves.
##
## That the lock's been opened is kept in Apartments.state under UNIT, like a
## flat's, so it's saved. When the lifts are running again it isn't locked.
##
## Local -Z faces the hall, +Z is the office.

const UNIT := "lift_office"
const LOCK := 2
## Set when Percy gives you the code, and when you've first been let in.
const CODE_FLAG := "lift_office_code"
const ENTERED_FLAG := "lift_office_entered"
const WIDE := 1.14
const TALL := 2.3
const REACH := 1.9
## Seconds it stands open, once you're clear of it.
const HOLD := 2.5
const LOCK_AT := Vector3(-0.92, 1.38, -0.125)
const OFFICE := {
	"id": UNIT, "x": 0.0, "name": "", "lock": LOCK, "digital": true,
	"examine": "A steel door with STAFF on it, and on the post beside it a Digi-Lock that cost more than the office did. Four rings of cipher going round in the dark. The keys are greasy from everybody in the hall having a guess.\n\nThere's a boy on the other side with his back against it.",
	"knock": ["\"It's locked! It's SUPPOSED to be locked!\"", "\"If I open it for you I have to open it for her.\"", "\"Please use the window. Please. That's what it's for.\""],
	"after": ["\"It's locked! It's SUPPOSED to be locked!\""],
	"occupant": "", "room": {}, "stashes": {},
}

var _tween: Tween
var _hold := 0.0
var _lamp: StandardMaterial3D
var _bleep: AudioStreamPlayer3D


func _ready() -> void:
	unit_id = UNIT
	super._ready()
	# Worked from both sides.
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.5, TALL, 2.8)
	_collision.shape = shape
	_collision.position = Vector3(0.0, TALL / 2.0, 0.0)
	_bleep = WorldSounds.emitter(self, -8.0, 0.0, 14.0)
	_bleep.position = LOCK_AT
	_show_lock()
	set_physics_process(false)


func unit() -> Dictionary:
	return OFFICE


func title() -> String:
	return "Lift office"


func is_sealed() -> bool:
	return false


func is_unlocked() -> bool:
	# (Asking for its state would make it one, and a new run has none.)
	var kept: Dictionary = Apartments.state.get(UNIT, {})
	return kept.get("unlocked", false) or DialogueState.has_flag(LiftCommotion.LIFT_RUNNING)


func prompt() -> String:
	return "[E] %s the door" % ("Close" if _open else "Open")


func prompt_info() -> Dictionary:
	if _open:
		return {"verb": "Close", "name": "Office door", "tag": "", "tag_color": Color.WHITE}
	if is_unlocked() or _inside(get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D):
		return {"verb": "Open", "name": "Office door", "tag": "", "tag_color": Color.WHITE}
	if DialogueState.has_flag(CODE_FLAG):
		return {"verb": "Key in the code", "name": "Digi-Lock", "tag": "LOCKED", "tag_color": Color(0.95, 0.32, 0.22)}
	return super.prompt_info()


func _inside(who: Node3D) -> bool:
	return who != null and to_local(who.global_position).z > 0.0


func interact(player: Node) -> void:
	if _open:
		close()
	elif is_unlocked() or _inside(player as Node3D):
		open(true)
	elif DialogueState.has_flag(CODE_FLAG):
		_key_in(player)
	else:
		DoorMenu.open_for(self, player)


## Nought, four, one, nought.
func _key_in(player: Node) -> void:
	Apartments.state_of(UNIT)["unlocked"] = true
	if player.has_signal("message"):
		player.emit_signal("message", "Nought, four, one, nought. The lock thinks about it, and goes green.")
	var keys := create_tween()
	for k in 4:
		keys.tween_callback(_sound.bind(DigilockSounds.blip()))
		keys.tween_interval(0.16)
	keys.tween_callback(func() -> void:
		_sound(DigilockSounds.granted())
		_show_lock()
		open(true))


func _sound(stream: AudioStream) -> void:
	_bleep.stream = stream
	_bleep.play()


## Opening it from inside doesn't unlock it from outside.
func open(animate: bool) -> void:
	if _open:
		return
	_open = true
	_hold = HOLD
	_swing(SWING, animate)
	set_physics_process(true)
	_show_lock()
	opened.emit()


func close() -> void:
	if not _open:
		return
	_open = false
	_swing(0.0, true)
	set_physics_process(false)
	_show_lock()


func _swing(to: float, animate: bool) -> void:
	if _tween:
		_tween.kill()
	if not animate:
		_hinge.rotation.y = to
		return
	LiftKit.sound(self, "contactor", Vector3(0.5, 1.1, 0.0), -9.0, 12.0)
	# In step with the physics, so that it pushes you out of its way.
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(_hinge, "rotation:y", to, 0.8)


func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	if player and player.global_position.distance_to(global_position) < REACH:
		_hold = HOLD
		return
	_hold -= delta
	if _hold <= 0.0:
		close()


func _show_lock() -> void:
	var color := LiftKit.JADE if _open or is_unlocked() else LiftKit.RED
	_lamp.albedo_color = color
	_lamp.emission = color


func _build_visuals() -> void:
	var iron := LiftKit.dark()
	var brass := LiftKit.brass()
	var frame := MeshBatch.new()
	for x: float in [-0.62, 0.62]:
		frame.bevel_box(iron, Vector3(0.1, TALL + 0.04, 0.3), Transform3D(Basis.IDENTITY, Vector3(x, TALL / 2.0 + 0.02, 0.0)), 0.015)
	frame.bevel_box(iron, Vector3(1.34, 0.1, 0.3), Transform3D(Basis.IDENTITY, Vector3(0.0, TALL + 0.05, 0.0)), 0.015)
	frame.box(MegablockKit.hazard_stripes(), Vector3(1.14, 0.02, 0.36), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.035, 0.0)), false)
	frame.build(self, "Frame", false)
	# The leaf turns about its hinge on the -X side.
	var leaf := AnimatableBody3D.new()
	leaf.name = "Hinge"
	leaf.position = Vector3(-WIDE / 2.0, 0.0, 0.0)
	add_child(leaf)
	_hinge = leaf
	var shape := BoxShape3D.new()
	shape.size = Vector3(WIDE - 0.03, TALL - 0.04, 0.08)
	var solid := CollisionShape3D.new()
	solid.shape = shape
	solid.position = Vector3(WIDE / 2.0, TALL / 2.0 + 0.03, 0.0)
	leaf.add_child(solid)
	var door := MeshBatch.new()
	var mid := WIDE / 2.0
	var at := func(x: float, y: float, z: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(mid + x, y, z))
	# Round a slot of wired glass at eye height.
	door.bevel_box(LiftKit.vermilion(), Vector3(WIDE - 0.03, 1.4, 0.07), at.call(0.0, 0.75, 0.0), 0.012, false)
	door.bevel_box(LiftKit.vermilion(), Vector3(WIDE - 0.03, 0.3, 0.07), at.call(0.0, TALL - 0.14, 0.0), 0.012, false)
	for s: float in [-1.0, 1.0]:
		door.bevel_box(LiftKit.vermilion(), Vector3(0.38, 0.58, 0.07), at.call(s * 0.365, 1.735, 0.0), 0.012, false)
	door.box(BoozerKit.clear_glass(), Vector3(0.36, 0.58, 0.015), at.call(0.0, 1.735, 0.0), false)
	for k in 3:
		door.rod(iron, 0.008, Vector3(mid - 0.09 + k * 0.09, 1.45, -0.02), Vector3(mid - 0.09 + k * 0.09, 2.02, -0.02))
	for face: float in [-1.0, 1.0]:
		for y: float in [0.16, 0.78, 1.38]:
			door.bevel_box(iron, Vector3(WIDE - 0.1, 0.09, 0.03), at.call(0.0, y, face * 0.045), 0.01, false)
		for x: float in [-0.2, 0.2]:
			door.bevel_box(iron, Vector3(0.05, 0.64, 0.03), at.call(x, 1.735, face * 0.045), 0.01, false)
		door.box(brass, Vector3(0.1, 0.3, 0.02), at.call(0.44, 1.08, face * 0.045), false)
		door.rod(brass, 0.016, Vector3(mid + 0.44, 0.96, face * 0.1), Vector3(mid + 0.44, 1.2, face * 0.1), true)
		for y: float in [0.97, 1.19]:
			door.rod(brass, 0.01, Vector3(mid + 0.44, y, face * 0.05), Vector3(mid + 0.44, y, face * 0.1))
	door.build(leaf, "Leaf")
	_build_lock()


## A black glass dial in an iron case, keys under it, and a lamp to say no.
func _build_lock() -> void:
	var iron := LiftKit.dark()
	var batch := MeshBatch.new()
	var out := Basis(Vector3.RIGHT, PI / 2.0)
	batch.bevel_box(iron, Vector3(0.36, 0.66, 0.09), Transform3D(Basis.IDENTITY, LOCK_AT + Vector3(0.0, 0.0, -0.045)), 0.025, false)
	batch.bevel_box(FurnitureKit.bright_metal(), Vector3(0.38, 0.03, 0.14), Transform3D(Basis.IDENTITY, LOCK_AT + Vector3(0.0, 0.345, -0.06)), 0.01, false)
	var dial := LOCK_AT + Vector3(0.0, 0.14, -0.092)
	batch.cylinder(MegablockKit.flat(Color(0.008, 0.01, 0.014), 0.08, 0.3), 0.15, 0.014, Transform3D(out, dial), true, false, 32)
	var cyan := MegablockKit.glow(DigilockGame.CYAN.darkened(0.25), 0.7)
	var hot := MegablockKit.glow(DigilockGame.HOT, 0.9)
	for ring in 3:
		var radius := 0.05 + ring * 0.038
		var marks := 10 + ring * 6
		for k in marks:
			# A gap in each, where its key would sit.
			if k == (ring * 5 + 2) % marks:
				continue
			var a := k * TAU / marks
			batch.box(hot if ring == 1 and k == 6 else cyan, Vector3(TAU * radius / marks * 0.62, 0.008, 0.004), Transform3D(Basis(Vector3.BACK, a + PI / 2.0), dial + Vector3(cos(a), sin(a), 0.0) * radius + Vector3(0.0, 0.0, -0.009)), false)
	batch.cylinder(hot, 0.014, 0.004, Transform3D(out, dial + Vector3(0.0, 0.0, -0.009)), true, false, 12)
	for row in 3:
		for col in 3:
			batch.bevel_box(MegablockKit.flat(Color(0.32, 0.3, 0.26), 0.5), Vector3(0.06, 0.045, 0.02), Transform3D(Basis.IDENTITY, LOCK_AT + Vector3(0.05 - (col - 1) * 0.075, -0.09 - row * 0.062, -0.096)), 0.006, false)
	# A cable up the post that nobody's hidden.
	batch.rod(iron, 0.014, LOCK_AT + Vector3(0.1, 0.34, -0.03), LOCK_AT + Vector3(0.1, 1.45, -0.03))
	batch.build(self, "DigiLock", false)
	_lamp = MegablockKit.glow(LiftKit.RED, 3.0).duplicate() as StandardMaterial3D
	var lamp := MeshBatch.new()
	lamp.box(_lamp, Vector3(0.05, 0.16, 0.012), Transform3D(Basis.IDENTITY, LOCK_AT + Vector3(-0.115, -0.15, -0.096)), false)
	lamp.build(self, "LockLamp", false)
