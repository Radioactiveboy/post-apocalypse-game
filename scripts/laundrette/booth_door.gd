class_name BoothDoor
extends ApartmentDoor
## The steel door into Fenn's booth in the laundrette (Laundrette), with a
## deadlock you can pick. It uses the flats' DoorMenu (knock, examine, pick
## the lock, go in), so it answers to the same calls as ApartmentDoor, but
## going in swings it open on its hinges instead of loading anywhere, and
## Fenn comes out at you.
##
## Sits at the bottom centre of the doorway: local -Z faces the shop floor,
## +Z is the booth.

signal opened

## Its entry in the shape of an Apartments.UNITS one, for DoorMenu.
const SPEC := {
	"id": Laundrette.UNIT, "x": 0.0, "name": "FENN", "lock": 2,
	"examine": "A steel door painted the same green as the walls, a STAFF ONLY plate riveted on and a fat Hessler deadlock under the handle. Scratched round the keyhole: plenty of people have tried.\n\nThrough the glass you can see Fenn watching you. He doesn't look worried.",
	"knock": ["\"Booth's closed. Machines are that way.\"", "\"Knock all you like. That's a Hessler. Kings couldn't shift it.\"", "\"...I'm not opening this door. Go and wash something.\""],
	"after": ["\"Leave me alone! You've had it! You've had all of it!\"", "Something heavy scrapes across the floor in there. He's pushing the desk against the door."],
	"occupant": "launderer",
	"room": {},
	"stashes": {},
}
const SWING := deg_to_rad(-100.0)

var _hinge: Node3D
var _collision: CollisionShape3D
var _open := false


func _ready() -> void:
	super._ready()
	for child in get_children():
		if child is CollisionShape3D:
			_collision = child as CollisionShape3D


func unit() -> Dictionary:
	return SPEC


func title() -> String:
	return "Fenn's booth"


func is_open() -> bool:
	return _open


func prompt() -> String:
	return "" if _open else super.prompt()


## Going in: the bolt's drawn, so the door swings into the booth.
func enter() -> void:
	open(true)


## Swings the door open (`animate`: over a moment, with a creak of the
## hinges; otherwise it's just standing open) and leaves it so.
func open(animate: bool) -> void:
	if _open:
		return
	_open = true
	Apartments.state_of(unit_id)["unlocked"] = true
	if _collision:
		_collision.set_deferred("disabled", true)
	if animate:
		var tween := _hinge.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tween.tween_property(_hinge, "rotation:y", SWING, 0.7)
		opened.emit()
	else:
		_hinge.rotation.y = SWING


## The frame, a hinged slab with its handle and deadlock, a plate and a
## caged bulb over the frame on the shop side.
func _build_visuals() -> void:
	var dark := MegablockKit.metal_panel(Color(0.2, 0.2, 0.2))
	var slab := MegablockKit.metal_panel(Color(0.3, 0.38, 0.34))
	var brass := MegablockKit.metal_panel(Color(0.7, 0.55, 0.28))
	var frame := MeshBatch.new()
	for x: float in [-0.62, 0.62]:
		frame.box(dark, Vector3(0.1, 2.3, 0.3), Transform3D(Basis.IDENTITY, Vector3(x, 1.15, 0.0)), false)
	frame.box(dark, Vector3(1.34, 0.1, 0.3), Transform3D(Basis.IDENTITY, Vector3(0.0, 2.3, 0.0)), false)
	frame.box(MegablockKit.hazard_stripes(), Vector3(1.2, 0.04, 0.3), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.02, 0.0)), false)
	frame.build(self, "Frame", false)
	# The slab turns about its hinge on the -X post.
	_hinge = Node3D.new()
	_hinge.name = "Hinge"
	_hinge.position = Vector3(-0.56, 0.0, 0.0)
	add_child(_hinge)
	var door := MeshBatch.new()
	var at := func(p: Vector3) -> Transform3D: return Transform3D(Basis.IDENTITY, p + Vector3(0.56, 0.0, 0.0))
	door.bevel_box(slab, Vector3(1.1, 2.22, 0.06), at.call(Vector3(0.0, 1.12, 0.0)), 0.01)
	for y: float in [0.65, 1.6]:
		door.box(MegablockKit.metal_panel(Color(0.26, 0.33, 0.3)), Vector3(0.8, 0.7, 0.02), at.call(Vector3(0.0, y, -0.035)), false)
	door.box(dark, Vector3(1.06, 0.22, 0.02), at.call(Vector3(0.0, 0.12, -0.035)), false)
	# Handle and the deadlock: a fat brass cylinder and its escutcheon.
	door.box(brass, Vector3(0.16, 0.03, 0.05), at.call(Vector3(0.36, 1.0, -0.06)), false)
	door.box(brass, Vector3(0.1, 0.24, 0.02), at.call(Vector3(0.42, 1.12, -0.04)), false)
	door.cylinder(brass, 0.035, 0.05, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.98, 1.22, -0.06)))
	door.cylinder(dark, 0.012, 0.052, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.98, 1.22, -0.065)))
	# STAFF ONLY plate.
	door.box(MegablockKit.flat(Color(0.75, 0.7, 0.55)), Vector3(0.4, 0.12, 0.01), at.call(Vector3(0.0, 1.75, -0.043)), false)
	door.build(_hinge, "Door")
	var label := Label3D.new()
	label.text = "STAFF ONLY"
	label.font_size = 24
	label.pixel_size = 0.0022
	label.modulate = Color(0.15, 0.12, 0.1)
	label.outline_size = 0
	label.double_sided = false
	label.position = Vector3(0.56, 1.75, -0.053)
	label.rotation.y = PI
	_hinge.add_child(label)
