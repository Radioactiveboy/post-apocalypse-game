class_name ResidentsDoor
extends Door
## The Association's back door, from the alley into the back office. Open to
## anybody by day (nobody's ever asked), bolted through curfew, when it still
## opens from the inside. +Z is the alley.

const WIDE := 0.96
const HIGH := 2.1
const LOCKED_MESSAGE := "Bolted for curfew. A card says OPEN AT SIX, OR KNOCK AND WAIT TILL SIX."

var locked := false


func _ready() -> void:
	width = WIDE
	height = HIGH
	open_angle = 100.0
	super._ready()
	add_to_group(SaveGame.GROUP)
	var paint := ResidentsKit.aged(Color(0.17, 0.27, 0.22), 0.6)
	for part in leaf.find_children("*", "MeshInstance3D", true, false):
		(part as MeshInstance3D).material_override = paint
	var batch := MeshBatch.new()
	for side: float in [-1.0, 1.0]:
		batch.box_at(MegablockKit.rusted_metal(), Vector3(width - 0.08, 0.3, 0.01), Vector3(0.0, -HIGH / 2.0 + 0.2, side * 0.036), false)
		batch.cylinder(BoozerKit.brass(), 0.03, 0.06, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(width / 2.0 - 0.12, -0.05, side * 0.065)))
		batch.box_at(BoozerKit.brass(), Vector3(0.07, 0.2, 0.01), Vector3(width / 2.0 - 0.12, -0.02, side * 0.036), false)
	batch.build(leaf, "Fittings", false)
	ResidentsKit.lettering(leaf, "関係者以外立入禁止", Vector3(0.0, 0.42, 0.036), 0.0, 0.085, Color(0.62, 0.56, 0.4))
	ResidentsKit.lettering(leaf, "MEMBERS ONLY. JOIN INSIDE", Vector3(0.0, 0.3, 0.036), 0.0, 0.05, Color(0.62, 0.56, 0.4), true)
	ResidentsKit.lettering(leaf, "DID YOU TURN THE KETTLE OFF", Vector3(0.0, 0.35, -0.036), 180.0, 0.05, Color(0.62, 0.56, 0.4), true)


## At curfew it's shut and bolted; in the morning it's only shut.
func set_locked(on: bool) -> void:
	locked = on
	if on and is_open:
		_set_open(false)


func prompt() -> String:
	return "[E] Try the back door" if locked and not is_open else super.prompt()


func interact(player: Node) -> void:
	if locked and not is_open and player is Node3D and to_local((player as Node3D).global_position).z > 0.0:
		player.emit_signal("message", LOCKED_MESSAGE)
		BoozerKit.sound(self, "tap", Vector3.UP, -6.0)
		return
	super.interact(player)


func _set_open(open: bool) -> void:
	is_open = open
	if _tween:
		_tween.kill()
	panel.rotation_degrees.y = open_angle if open else 0.0


func save_key() -> String:
	return SaveGame.place_key("door", self)


func save_state() -> Dictionary:
	return {"open": true} if is_open else {}


func load_state(state: Dictionary) -> void:
	_set_open(state.get("open", false))
