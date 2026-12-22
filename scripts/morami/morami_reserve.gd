class_name MoramiReserve
extends Area3D
## The Takahashi Reserve: one vial of what keeps the Emperor alive, in a
## gold-footed glass case behind a cage of red light. Not for sale. Look all
## you like; touch it and the ceiling objects (MoramiPharmacy.punish).

const DESCRIPTION := "One slim vial, gold at both ends, lit from beneath. What's inside isn't quite a liquid: it turns over slowly by itself, like something asleep.\n\nThe card reads TAKAHASHI RESERVE. BY APPOINTMENT TO HIS IMPERIAL MAJESTY. PRICE ON APPLICATION. Somebody has added, in very small type, that you may not apply."

var pharmacy: MoramiPharmacy

var _vial: Node3D


func _ready() -> void:
	monitoring = false
	var shape := CylinderShape3D.new()
	shape.radius = 0.9
	shape.height = 2.0
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 1.0
	add_child(collision)
	var batch := MeshBatch.new()
	batch.bevel_box(MoramiKit.lacquer(), Vector3(0.62, 0.9, 0.62), _at(0.0, 0.45, 0.0), 0.02)
	batch.box(MoramiKit.gold(), Vector3(0.64, 0.03, 0.64), _at(0.0, 0.915, 0.0), false)
	batch.cylinder(MoramiKit.light_panel(2.5), 0.12, 0.012, _at(0.0, 0.937, 0.0), true, false, 24)
	batch.box(MoramiKit.glass(Color(0.8, 0.95, 0.9, 0.08)), Vector3(0.46, 0.7, 0.46), _at(0.0, 1.28, 0.0))
	for x: float in [-0.23, 0.23]:
		for z: float in [-0.23, 0.23]:
			batch.box(MoramiKit.gold(), Vector3(0.014, 0.7, 0.014), _at(x, 1.28, z), false)
	batch.box(MoramiKit.gold(), Vector3(0.49, 0.03, 0.49), _at(0.0, 1.645, 0.0), false)
	# The cage of light.
	var ray := MegablockKit.glow(MoramiKit.WARN, 3.5)
	for k in 4:
		var y := 0.98 + k * 0.2
		for side: float in [-1.0, 1.0]:
			batch.box(ray, Vector3(0.9, 0.005, 0.005), _at(0.0, y, side * 0.45), false)
			batch.box(ray, Vector3(0.005, 0.005, 0.9), _at(side * 0.45, y, 0.0), false)
	for x: float in [-0.45, 0.45]:
		for z: float in [-0.45, 0.45]:
			batch.box(MoramiKit.chrome(), Vector3(0.035, 1.68, 0.035), _at(x, 0.84, z), false)
	batch.build(self, "Case", false)
	MoramiKit.label(self, "TAKAHASHI RESERVE", Vector3(0.0, 0.62, -0.315), 180.0, 0.032, MoramiKit.GOLD, 600)
	MoramiKit.label(self, "BY APPOINTMENT TO\nHIS IMPERIAL MAJESTY", Vector3(0.0, 0.5, -0.315), 180.0, 0.02, MoramiKit.GOLD)
	_vial = Node3D.new()
	_vial.position = Vector3(0.0, 1.27, 0.0)
	_vial.rotation.z = 0.16
	add_child(_vial)
	var vial := MeshBatch.new()
	vial.cylinder(MegablockKit.glow(Color(1.0, 0.82, 0.42), 3.2), 0.026, 0.22, _at(0.0, 0.0, 0.0), true, false, 20)
	vial.cylinder(MoramiKit.glass(Color(1.0, 0.95, 0.8, 0.2)), 0.036, 0.26, _at(0.0, 0.0, 0.0), false, false, 20)
	for side: float in [-1.0, 1.0]:
		vial.cylinder(MoramiKit.gold(), 0.038, 0.06, _at(0.0, side * 0.15, 0.0), true, false, 20)
	vial.build(_vial, "Vial", false)


func _process(delta: float) -> void:
	_vial.rotate_y(delta * 0.5)


func prompt() -> String:
	return "[E] Examine the gold case"


func prompt_info() -> Dictionary:
	return {"verb": "Examine", "name": "Takahashi Reserve", "tag": "NOT FOR SALE", "tag_color": MoramiKit.GOLD}


func marker_position() -> Vector3:
	return to_global(Vector3(0.0, 1.25, -0.3))


func interact(player: Node) -> void:
	ChoiceMenu.open_for(player, {
		"kicker": "Display case",
		"title": "Takahashi Reserve",
		"status": "Morami Corporation  ·  Not for sale",
		"status_color": MoramiKit.GOLD,
		"options": [["examine", "Examine", true], ["touch", "Reach through the light", true], ["leave", "Leave it alone", true]],
		"on_choose": func(id: String) -> Variant:
			if id == "examine":
				return DESCRIPTION
			if id == "touch":
				# Once the menu has let go of the player.
				pharmacy.punish.call_deferred(player)
			return null,
	})


static func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))
