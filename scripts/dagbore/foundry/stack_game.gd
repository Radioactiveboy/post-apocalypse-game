class_name StackGame
extends StationGame
## Stacking the castings that came out sound: they swing past over a pallet
## on the crane, and you let each one go. One that lands too far off the one
## under it goes over the side and cracks. The crane gets quicker as the
## stack gets higher.
##
## The node is on the floor in front of the pallet, with local +Z out to
## where the player stands.

const SWING := 1.55
const HANG := 3.55
const RAIL := 5.0
const PALLET := 0.16
const FULL := 5
## A casting stays on if it's within this part of its length of the one under.
const HOLDS := 0.46
const TRUE_WITHIN := 0.07
const DROP := 14.0
const FINISHED_AT := Vector3(2.9, 0.0, -1.5)

var pace := 0.0
var size := Vector3(0.9, 0.34, 0.5)
## Castings to stack.
var count := FULL
## How many are up, and landed dead square.
var kept := 0
var trues := 0
## Where the crane is along its rail.
var crane_x := 0.0

var _next := 0
var _phase := 0.0
var _hung: MeshInstance3D
var _falling := false
var _speed := 0.0
var _wait := 0.0
var _under := 0.0
var _placed: Array[MeshInstance3D] = []
var _grab: Node3D
var _cable: Node3D
var _finished: Node3D
var _shout := ""
var _shout_time := 0.0


func _init() -> void:
	name = "Stack"
	title = "CASTING CRANE  //  STACK"
	how = "LEFT MOUSE or SPACE lets the casting go. Land it square on the one below."
	stand = Vector3(-2.3, 0.0, 1.9)
	view_from = Vector3(0.0, 2.6, 6.7)
	view_at = Vector3(0.0, 1.45, 0.0)


func _ready() -> void:
	var iron := MegablockKit.metal_panel(Color(0.4, 0.27, 0.15))
	var dark := MegablockKit.metal_panel(Color(0.18, 0.17, 0.165))
	var batch := MeshBatch.new()
	for s: float in [-1.0, 1.0]:
		batch.box(iron, Vector3(0.24, RAIL, 0.24), _put(s * 3.4, RAIL / 2.0, -0.6))
		batch.rod(iron, 0.06, Vector3(s * 3.4, RAIL - 1.2, -0.6), Vector3(s * 2.3, RAIL, -0.3))
	batch.box(iron, Vector3(7.2, 0.34, 0.3), _put(0.0, RAIL + 0.1, -0.3), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(7.0, 0.1, 0.32), _put(0.0, RAIL + 0.1, -0.3), false)
	_pallet(batch, Vector3.ZERO)
	_pallet(batch, FINISHED_AT)
	batch.build(self, "Gantry")
	Scenery.blocker(self, Vector3(1.7, 2.4, 1.3), Vector3(0.0, 1.2, 0.0))
	var box := MeshBatch.new()
	box.bevel_box(iron, Vector3(0.5, 1.0, 0.34), _put(-2.3, 0.5, 1.15), 0.03)
	box.cylinder(MegablockKit.glow(Color(1.0, 0.2, 0.08), 2.0), 0.07, 0.05, _put(-2.3, 1.03, 1.15), true, false, 14)
	box.build(self, "Button")
	_grab = Node3D.new()
	_grab.name = "Grab"
	add_child(_grab)
	var claw := MeshBatch.new()
	claw.bevel_box(dark, Vector3(0.6, 0.16, 0.4), _put(0.0, 0.0, 0.0), 0.03, false)
	claw.cylinder(MegablockKit.metal_panel(Color(0.62, 0.36, 0.12)), 0.2, 0.2, _put(0.0, 0.16, 0.0), true, false, 16)
	claw.build(_grab, "Magnet")
	_cable = Node3D.new()
	add_child(_cable)
	var rope := MeshBatch.new()
	rope.rod(dark, 0.025, Vector3.ZERO, Vector3(0.0, 0.0, -1.0))
	rope.build(_cable, "Rope", false)
	_finished = Node3D.new()
	_finished.name = "Finished"
	_finished.position = FINISHED_AT
	add_child(_finished)
	_show_crane()


static func _pallet(batch: MeshBatch, at: Vector3) -> void:
	var timber := MegablockKit.flat(Color(0.27, 0.2, 0.14), 0.9)
	for k in 5:
		batch.box(timber, Vector3(1.5, 0.04, 0.17), _put(at.x, PALLET - 0.02, at.z - 0.44 + k * 0.22), false)
	for x: float in [-0.65, 0.0, 0.65]:
		batch.box(timber, Vector3(0.1, PALLET - 0.04, 1.05), _put(at.x + x, (PALLET - 0.04) / 2.0, at.z), false)


## The heats already done with, cooling on the other pallet.
func set_finished(castings: int) -> void:
	for old in _finished.get_children():
		old.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in castings:
		var made := FoundryKit.casting(size, 0.12)
		made.position = Vector3(rng.randf_range(-0.05, 0.05), PALLET + size.y * (i + 0.5), rng.randf_range(-0.03, 0.03))
		_finished.add_child(made)


func _begin() -> void:
	_clear()
	kept = 0
	trues = 0
	_next = 0
	_phase = randf() * TAU
	_wait = 0.5
	_shout = ""


func _abandon() -> void:
	_clear()


func _clear() -> void:
	for made in _placed:
		made.queue_free()
	_placed.clear()
	if is_instance_valid(_hung):
		_hung.queue_free()
	_hung = null
	_falling = false
	_under = 0.0


## The top of the stack.
func top() -> float:
	return PALLET + kept * size.y


## Where the middle of the next one wants to be.
func target_x() -> float:
	return _under


func _play(delta: float) -> void:
	_shout_time -= delta
	_phase += delta * (1.45 + 0.17 * _next + 0.5 * pace)
	crane_x = sin(_phase) * SWING
	_show_crane()
	if _falling:
		_speed += DROP * delta
		_hung.position.y -= _speed * delta
		if _hung.position.y <= top() + size.y / 2.0:
			_land()
		return
	_wait -= delta
	if _wait > 0.0:
		return
	if _next >= count:
		_finish(float(kept) / maxf(count, 1.0), "%d OF %d ON THE STACK" % [kept, count])
		return
	if _hung == null:
		_hung = FoundryKit.casting(size, 0.75)
		add_child(_hung)
	_hung.position = Vector3(crane_x, HANG - size.y / 2.0, 0.0)
	_hung.rotation.z = -cos(_phase) * 0.07
	if holding:
		holding = false
		_by_hand = false
		_falling = true
		_speed = 0.0
		_hung.rotation.z = 0.0
		FoundryKit.play(self, "release", Vector3(crane_x, HANG, 0.0))


func _land() -> void:
	var off := _hung.position.x - _under
	var made := _hung
	_hung = null
	_falling = false
	_next += 1
	_wait = 0.55
	# The first has the whole pallet to land on.
	var holds := 0.62 if kept == 0 else size.x * HOLDS
	if absf(off) > holds:
		_go_over(made, signf(off))
		return
	made.position.y = top() + size.y / 2.0
	kept += 1
	_under = made.position.x
	_placed.append(made)
	made.create_tween().tween_method(func(heat: float) -> void: FoundryKit.warm(made, heat), 0.75, 0.35, 5.0)
	_player.call("shake", 0.7)
	FoundryKit.play(self, "stack_%d" % randi_range(1, 2), made.position, 1.0, 0.94 + 0.05 * kept)
	if absf(off) <= TRUE_WITHIN and kept > 1:
		trues += 1
		_say("DEAD SQUARE")


func _go_over(made: MeshInstance3D, side: float) -> void:
	_say("CRACKED")
	FoundryKit.play(self, "topple", made.position, 1.0)
	var tween := made.create_tween()
	var lands := Vector3(_under + side * (size.x + 0.55), size.x / 2.0, 0.25)
	tween.tween_property(made, "position:x", lands.x, 0.45)
	tween.parallel().tween_property(made, "rotation:z", -side * PI / 2.0, 0.45)
	tween.parallel().tween_property(made, "position:y", lands.y, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(made, "position:z", lands.z, 0.45)
	tween.tween_interval(1.0)
	tween.tween_property(made, "scale", Vector3.ONE * 0.01, 0.3)
	tween.tween_callback(made.queue_free)


func _say(what: String) -> void:
	_shout = what
	_shout_time = 1.1


func _show_crane() -> void:
	var lean := -cos(_phase) * 0.12
	_grab.position = Vector3(crane_x, HANG + 0.08, 0.0)
	_grab.rotation.z = lean * 0.6
	var up := Vector3(crane_x + lean * 1.6, RAIL, -0.3) - (_grab.position + Vector3.UP * 0.25)
	_cable.transform = Transform3D(Basis.looking_at(up.normalized(), Vector3.BACK).scaled_local(Vector3(1.0, 1.0, up.length())), _grab.position + Vector3.UP * 0.25)


func _draw_gauge(_canvas: Control, area: Rect2, unit: float) -> void:
	_caption(area.position + Vector2(0.0, 32.0) * unit, "STACKED", unit)
	for i in count:
		var spot := Rect2(area.position + Vector2(96.0 + i * 44.0, 12.0) * unit, Vector2(34.0, 30.0) * unit)
		if i < _next:
			_panel.draw_rect(spot, GOOD if i < kept else BAD)
		_panel.draw_rect(spot, Color.WHITE if i == _next else DagboreEmblem.BRONZE, false, 2.0 * unit)
	if _shout_time > 0.0:
		_caption(area.position + Vector2(96.0 + count * 44.0 + 18.0, 35.0) * unit, _shout, unit, BAD if _shout == "CRACKED" else GOOD, 20)


static func _put(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))
