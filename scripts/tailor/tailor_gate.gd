class_name TailorGate
extends Area3D
## The gate in Dagbore's grille across Kasuga the tailor's (KasugaTailor),
## and the padlock on it, which takes payments. Pay the debt off or pick the
## lock, and it swings open for good. The node is at the foot of the hinge,
## with the gate running to +X of it.

const LOCK := 2
const INSTALMENT := 20
const OPEN_ANGLE := 104.0
const NOTICE := "A Dagbore Pay-Lock: a padlock the size of a loaf, with a coin slot in its face and a counter that only goes down. It's been bolted on by somebody who was paid by the bolt. The tailor's side of it is worn shiny."

var shop: KasugaTailor

var _hinge: Node3D
var _lock: Node3D
var _counter: Label3D
var _sound: AudioStreamPlayer3D
var _shape: CollisionShape3D
var _open := false


func _ready() -> void:
	monitoring = false
	var wide := KasugaTailor.GATE.y - KasugaTailor.GATE.x
	var zone := BoxShape3D.new()
	zone.size = Vector3(wide, 1.8, 1.0)
	var zone_shape := CollisionShape3D.new()
	zone_shape.shape = zone
	zone_shape.position = Vector3(wide / 2.0, 0.95, -0.4)
	add_child(zone_shape)
	_hinge = Node3D.new()
	_hinge.name = "Hinge"
	add_child(_hinge)
	var body := StaticBody3D.new()
	body.name = "Body"
	_shape = CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(wide, KasugaTailor.GATE_TOP, 0.1)
	_shape.shape = box
	_shape.position = Vector3(wide / 2.0, KasugaTailor.GATE_TOP / 2.0, 0.0)
	body.add_child(_shape)
	add_child(body)
	_sound = WorldSounds.emitter(self, -4.0, 1.1, 16.0)
	_build_gate(wide)
	_build_lock(wide)


func prompt() -> String:
	return "" if _open else "[E] Dagbore's padlock"


func interact(player: Node) -> void:
	if _open:
		return
	if not shop.hours.is_open:
		player.emit_signal("message", "Shut for curfew.")
		return
	_open_menu(player)


## Swings it back out of the way, for good.
func open(animate: bool) -> void:
	_open = true
	_shape.set_deferred("disabled", true)
	set_deferred("monitorable", false)
	_lock.visible = false
	if animate and is_inside_tree():
		_sound.stream = WorldSounds.one("shutter_rattle")
		_sound.play()
		create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT).tween_property(_hinge, "rotation_degrees:y", -OPEN_ANGLE, 1.1)
	else:
		_hinge.rotation_degrees.y = -OPEN_ANGLE


func is_open() -> bool:
	return _open


func _open_menu(player: Node) -> void:
	var inventory: Inventory = player.get("inventory")
	var left := KasugaTailor.debt_left()
	var kin := inventory.count(Traders.KIN)
	var picks := inventory.count("lockpick")
	var options: Array = [["examine", "Look at it", true]]
	if left > INSTALMENT:
		options.append(["some", "Put in %d Kin" % INSTALMENT, kin >= INSTALMENT])
	options.append(["all", "Pay the lot (%d Kin)" % left, kin >= left])
	options.append(["pick", "Pick it" if picks > 0 else "Pick it (no lockpicks)", picks > 0])
	options.append(["leave", "Leave it", true])
	ChoiceMenu.open_for(player, {
		"kicker": "Dagbore Asset Recovery", "title": "Pay-Lock", "status": "%d Kin to go  ·  you have %d" % [left, kin], "status_color": UiStyle.ACCENT,
		"options": options,
		"on_choose": _choose.bind(player),
	})


func _choose(id: String, player: Node) -> Variant:
	match id:
		"examine":
			return NOTICE
		"some", "all":
			shop.pay(player, INSTALMENT if id == "some" else KasugaTailor.debt_left())
			_show_left()
			if not _open:
				_sound.stream = load("res://assets/audio/ui/kin_clink.ogg")
				_sound.play()
				player.emit_signal("message", "The counter ticks down to %d. Somebody inside stops snipping." % KasugaTailor.debt_left())
		"pick":
			LockPick.open_for.call_deferred(player, "Dagbore Pay-Lock", LOCK, shop.pick.bind(player))
	return null


func _show_left() -> void:
	_counter.text = "%03d" % KasugaTailor.debt_left()


func _build_gate(wide: float) -> void:
	var batch := MeshBatch.new()
	var steel := MegablockKit.metal_panel(Color(0.3, 0.29, 0.27))
	var rust := MegablockKit.rusted_metal()
	var top := KasugaTailor.GATE_TOP
	for x: float in [0.03, wide - 0.03]:
		batch.box(steel, Vector3(0.05, top - 0.06, 0.06), Transform3D(Basis.IDENTITY, Vector3(x, top / 2.0, 0.0)), false)
	for y: float in [0.05, 1.05, top - 0.04]:
		batch.box(steel, Vector3(wide - 0.06, 0.05, 0.05), Transform3D(Basis.IDENTITY, Vector3(wide / 2.0, y, 0.0)), false)
	for i in 8:
		var x := 0.03 + (wide - 0.06) * (i + 1) / 9.0
		batch.rod(rust if i % 3 == 1 else steel, 0.011, Vector3(x, 0.05, 0.0), Vector3(x, top - 0.05, 0.0))
	# Welded corner to corner, to be sure.
	batch.rod(rust, 0.014, Vector3(0.05, 0.08, -0.02), Vector3(wide - 0.05, 1.03, -0.02))
	for y: float in [0.3, 1.9]:
		batch.cylinder(steel, 0.03, 0.16, Transform3D(Basis.IDENTITY, Vector3(0.0, y, -0.03)))
	batch.build(_hinge, "Bars")


func _build_lock(wide: float) -> void:
	_lock = Node3D.new()
	_lock.name = "PayLock"
	_lock.position = Vector3(wide - 0.02, 1.08, -0.11)
	add_child(_lock)
	var batch := MeshBatch.new()
	var yellow := FukuGrime.dirty(Color(0.62, 0.42, 0.06), 0.5)
	var steel := FurnitureKit.bright_metal()
	batch.bevel_box(yellow, Vector3(0.27, 0.32, 0.11), Transform3D.IDENTITY, 0.02, false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(0.25, 0.04, 0.004), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.12, -0.057)), false)
	batch.box(MegablockKit.flat(Color(0.015, 0.02, 0.015), 0.3), Vector3(0.17, 0.085, 0.01), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.075, -0.055)), false)
	batch.box(steel, Vector3(0.1, 0.03, 0.012), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.02, -0.056)), false)
	batch.box(MegablockKit.flat(Color(0.01, 0.01, 0.01), 0.9), Vector3(0.065, 0.007, 0.014), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.02, -0.057)), false)
	batch.cylinder(steel, 0.018, 0.01, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.09, -0.065, -0.056)))
	# The shackle, and a chain round the post for good measure.
	for x: float in [-0.075, 0.075]:
		batch.rod(steel, 0.016, Vector3(x, 0.15, 0.0), Vector3(x, 0.25, 0.0))
	batch.rod(steel, 0.016, Vector3(-0.075, 0.25, 0.0), Vector3(0.0, 0.295, 0.0))
	batch.rod(steel, 0.016, Vector3(0.0, 0.295, 0.0), Vector3(0.075, 0.25, 0.0))
	for i in 12:
		var a := TAU * i / 12.0
		var link := Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, PI / 2.0 * (i % 2)), Vector3(cos(a) * 0.12, 0.27 + sin(a) * 0.02, 0.1 + sin(a) * 0.1))
		batch.box(steel, Vector3(0.022, 0.04, 0.062), link, false)
	batch.build(_lock, "Case")
	_counter = BoozerKit.text(_lock, "", Vector3(0.0, 0.073, -0.062), 180.0, 64, Color(1.0, 0.42, 0.1), true, 0.0012)
	_counter.font = MenuStyle.font(800, 4)
	_show_left()
