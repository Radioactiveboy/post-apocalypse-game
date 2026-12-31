class_name KingsGate
extends Node3D
## A barred gate on Floor 2 with a lock in it: the one at the lift toll
## (LiftBay) and the one between the maintenance corridors and the alley
## behind the Court (SouthRows). Opens for `key_flag`, for a lockpick, or
## when somebody calls open(), and stays open: that's in FloorTwo.state under
## `state_key`.
##
## The node's at the foot of the hinge, the leaf along its +X.

var state_key := ""
var title := "Gate"
var lock_level := 2
## A Digi-Lock (DigilockGame) rather than one a pick goes in.
var digital := false
## A DialogueState flag that's as good as a key, or "".
var key_flag := ""
var wide := 1.5
var high := 2.3
## How far it turns, in radians.
var swing := 1.5
## Asked before anybody works on the lock; false stops them.
var allowed := Callable()
## Scrap plate over the bottom half of the bars.
var plated := true
## The Kings' navigation map (KingsCrew.nav_map), baked with the gate as it
## was: opened since, they need a way through adding.
var ground := Callable()

var _leaf: AnimatableBody3D
var _spot: DagboreSpot
var _way := RID()


func _ready() -> void:
	_leaf = AnimatableBody3D.new()
	_leaf.name = "Leaf"
	add_child(_leaf)
	var batch := MeshBatch.new()
	var iron := FurnitureKit.black_iron()
	var rust := GrimeMaterials.rusted_metal()
	for x: float in [0.04, wide - 0.04]:
		batch.box_at(iron, Vector3(0.07, high, 0.07), Vector3(x, high / 2.0 + 0.03, 0.0), false)
	for y: float in [0.1, 1.15, high]:
		batch.box_at(iron, Vector3(wide, 0.07, 0.06), Vector3(wide / 2.0, y, 0.0), false)
	var bars := roundi(wide / 0.14)
	for k in range(1, bars):
		batch.rod(iron, 0.013, Vector3(wide * k / bars, 0.1, 0.0), Vector3(wide * k / bars, high + 0.12, 0.0), true)
	if plated:
		batch.box(rust, Vector3(wide * 0.62, 0.85, 0.02), Transform3D(Basis(Vector3.BACK, 0.03), Vector3(wide * 0.34, 0.6, 0.05)), false)
		batch.box(MegablockKit.metal_panel(Color(0.3, 0.29, 0.26)), Vector3(wide * 0.5, 0.7, 0.02), Transform3D(Basis(Vector3.BACK, -0.05), Vector3(wide * 0.72, 0.52, 0.07)), false)
	batch.box_at(FurnitureKit.bright_metal(), Vector3(0.14, 0.2, 0.12), Vector3(wide - 0.12, 1.15, 0.0), false)
	batch.build(_leaf, "Bars")
	var shape := BoxShape3D.new()
	shape.size = Vector3(wide, high + 0.1, 0.1)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(wide / 2.0, (high + 0.1) / 2.0, 0.0)
	_leaf.add_child(collision)
	if is_open():
		_leaf.rotation.y = swing
		return
	_spot = DagboreSpot.new()
	_spot.name = "Lock"
	_spot.verb = "Open"
	_spot.label = title
	_spot.tag = "LOCKED"
	_spot.size = Vector3(1.3, 2.2, 2.4)
	_spot.position = Vector3(wide - 0.4, 0.0, 0.0)
	_spot.marker = Vector3(0.28, 1.25, 0.0)
	_spot.use = _try
	add_child(_spot)


func is_open() -> bool:
	return FloorTwo.state.get(state_key, false)


func _try(player: Node) -> void:
	if key_flag != "" and DialogueState.has_flag(key_flag):
		open()
		return
	if allowed.is_valid() and not allowed.call():
		return
	if digital:
		LockPick.open_digital(player, title, lock_level, open)
		return
	if player.inventory.count("lockpick") == 0:
		player.message.emit("Locked, and you've no lockpicks")
		return
	LockPick.open_for(player, title, lock_level, open)


func open() -> void:
	if is_open():
		return
	FloorTwo.state[state_key] = true
	if _spot:
		_spot.queue_free()
		_spot = null
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_leaf, "rotation:y", swing, 1.1)
	if ground.is_valid() and (ground.call() as RID).is_valid():
		var middle := Vector3(wide / 2.0, 0.0, 0.0)
		_way = NavigationServer3D.link_create()
		NavigationServer3D.link_set_map(_way, ground.call())
		NavigationServer3D.link_set_start_position(_way, to_global(middle + Vector3.BACK * 0.8))
		NavigationServer3D.link_set_end_position(_way, to_global(middle + Vector3.FORWARD * 0.8))


func _exit_tree() -> void:
	if _way.is_valid():
		NavigationServer3D.free_rid(_way)
		_way = RID()
