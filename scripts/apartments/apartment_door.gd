class_name ApartmentDoor
extends Area3D
## The door of one of the first-floor flats (see Apartments.UNITS): a steel
## door in the apartment front with a number plate, a name, a lock and a
## caged bulb over it. The interact key opens DoorMenu (knock, examine,
## pick the lock, go in).
##
## Sits at the bottom centre of the doorway, in the gallery's side frame:
## local -Z faces out onto the gallery.

const SIZE := Vector3(1.6, 2.4, 1.4)

## Which unit (an id in Apartments.UNITS).
@export var unit_id := ""


func _ready() -> void:
	monitoring = false
	var shape := BoxShape3D.new()
	shape.size = SIZE
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position = Vector3(0.0, SIZE.y / 2.0, -SIZE.z / 2.0)
	add_child(collision)
	_build_visuals()


func unit() -> Dictionary:
	return Apartments.unit(unit_id)


func title() -> String:
	return "Apartment %s" % unit_id


func is_sealed() -> bool:
	return int(unit()["lock"]) == 0


func is_unlocked() -> bool:
	return Apartments.state_of(unit_id)["unlocked"]


## Why the lock can't be picked just now, for DoorMenu, or "" if it can.
func pick_blocked() -> String:
	return ""


func prompt() -> String:
	return "[E] %s" % title()


func prompt_info() -> Dictionary:
	if is_sealed():
		return {"verb": "Door", "name": title(), "tag": "SEALED", "tag_color": Color(0.6, 0.58, 0.52)}
	if Apartments.is_welcome(unit_id):
		return {"verb": "Door", "name": title(), "tag": "OPEN", "tag_color": Color(0.5, 0.85, 0.5)}
	if is_unlocked():
		return {"verb": "Door", "name": title(), "tag": "UNLOCKED", "tag_color": Color(0.85, 0.75, 0.4)}
	return {"verb": "Door", "name": title(), "tag": "LOCKED", "tag_color": Color(0.95, 0.32, 0.22)}


func marker_position() -> Vector3:
	return to_global(Vector3(0.0, 1.5, -0.1))


func interact(player: Node) -> void:
	DoorMenu.open_for(self, player)


## Through the door: the flat behind it, behind a loading card.
func enter() -> void:
	var loader := get_tree().get_first_node_in_group(AreaLoader.GROUP) as AreaLoader
	if loader == null:
		return
	var interior := ApartmentInterior.new()
	interior.name = "Apartment" + unit_id.replace("-", "_")
	interior.unit_id = unit_id
	var entry := unit()
	var resident: String = entry["name"]
	var subtitle := "Hab %s  //  %s" % [unit_id, resident.capitalize() if resident != "" else "Happy Heights First Floor"]
	loader.enter(Apartments.area_name(unit_id), interior, title(), subtitle, Apartments.outside(unit_id), "Back out onto the gallery")


# --- Looks --------------------------------------------------------------------

## A proper door over the flat one Tower draws: slab, frame, handle and lock,
## number and name plates, a caged bulb; a welded plate for a sealed one.
func _build_visuals() -> void:
	var entry := unit()
	var batch := MeshBatch.new()
	var out := Basis(Vector3.UP, PI)  # Quads and labels facing the gallery.
	var dark := MegablockKit.metal_panel(Color(0.2, 0.2, 0.2))
	var brass := MegablockKit.metal_panel(Color(0.7, 0.55, 0.28))
	# Frame round the opening.
	for x: float in [-0.62, 0.62]:
		batch.box(dark, Vector3(0.14, 2.35, 0.14), Transform3D(Basis.IDENTITY, Vector3(x, 1.175, -0.05)), false)
	batch.box(dark, Vector3(1.38, 0.14, 0.14), Transform3D(Basis.IDENTITY, Vector3(0.0, 2.3, -0.05)), false)
	# Solid behind it, so nothing walks through the flat's door.
	batch.add_solid(Vector3(1.2, 2.3, 0.2), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.15, 0.05)))
	if is_sealed():
		var plate := MegablockKit.rusted_metal()
		batch.box(plate, Vector3(1.5, 2.45, 0.05), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.2, -0.14)), false)
		for y: float in [0.05, 2.42]:
			batch.box(MegablockKit.flat(Color(0.12, 0.1, 0.08), 0.6, 0.6), Vector3(1.52, 0.05, 0.07), Transform3D(Basis.IDENTITY, Vector3(0.0, y, -0.15)), false)
		batch.box(MegablockKit.hazard_stripes(), Vector3(1.5, 0.16, 0.06), Transform3D(Basis(Vector3.BACK, 0.12), Vector3(0.0, 0.62, -0.17)), false)
		batch.quad(MegablockKit.flat(Color(0.75, 0.68, 0.35)), Vector2(0.3, 0.3), Transform3D(out, Vector3(0.38, 1.7, -0.17)))
		_label("CONDEMNED", Vector3(0.0, 1.45, -0.18), 40, Color(0.9, 0.85, 0.75), 0.004)
		_label("BY ORDER OF THE\nBLOCK WARDENS", Vector3(0.0, 1.2, -0.18), 20, Color(0.85, 0.8, 0.7), 0.004)
	else:
		var tint: Color = entry.get("paint", Color(0.42, 0.4, 0.38))
		match unit_id:
			"1-02":
				tint = Color(0.38, 0.33, 0.3)
			"1-03":
				tint = Color(0.33, 0.35, 0.36)
		batch.box(MegablockKit.metal_panel(tint), Vector3(1.1, 2.2, 0.06), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.1, -0.08)), false)
		# Pressed panels on the door, a kick plate, the handle and lock.
		for y: float in [0.65, 1.6]:
			batch.box(MegablockKit.metal_panel(tint.darkened(0.15)), Vector3(0.8, 0.7, 0.02), Transform3D(Basis.IDENTITY, Vector3(0.0, y, -0.12)), false)
		batch.box(MegablockKit.metal_panel(Color(0.3, 0.3, 0.3)), Vector3(1.06, 0.22, 0.02), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.12, -0.12)), false)
		batch.box(brass, Vector3(0.08, 0.22, 0.03), Transform3D(Basis.IDENTITY, Vector3(0.42, 1.05, -0.13)), false)
		batch.box(brass, Vector3(0.16, 0.03, 0.05), Transform3D(Basis.IDENTITY, Vector3(0.36, 1.0, -0.16)), false)
		batch.cylinder(dark, 0.022, 0.03, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.42, 1.12, -0.15)))
		# Peephole.
		batch.cylinder(brass, 0.025, 0.02, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, 1.62, -0.13)))
		if unit_id == "1-02":
			# A strip of red cloth on the handle, a tin aquila over the peephole.
			batch.quad(MegablockKit.flat(Color(0.55, 0.1, 0.08), 0.95), Vector2(0.06, 0.35), Transform3D(out, Vector3(0.39, 0.84, -0.17)), Color.WHITE, true)
			for side: float in [-1.0, 1.0]:
				batch.box(brass, Vector3(0.14, 0.03, 0.01), Transform3D(Basis(Vector3.BACK, side * 0.3), Vector3(side * 0.08, 1.78, -0.13)), false)
		if unit_id == "1-03":
			# A welded hasp and a fat padlock; a boot print on the bottom panel.
			batch.box(dark, Vector3(0.04, 0.16, 0.06), Transform3D(Basis.IDENTITY, Vector3(0.42, 1.3, -0.14)), false)
			batch.box(MegablockKit.metal_panel(Color(0.55, 0.5, 0.42)), Vector3(0.1, 0.12, 0.05), Transform3D(Basis.IDENTITY, Vector3(0.42, 1.2, -0.18)), false)
			MegablockKit.wall_decal(self, "dirt", Vector3(0.1, 0.45, -0.125), Vector2(0.35, 0.45), 180.0)
		# Number plate on the door, the name on the wall beside it.
		batch.box(MegablockKit.metal_panel(Color(0.12, 0.12, 0.12)), Vector3(0.36, 0.16, 0.02), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.95, -0.12)), false)
		_label(unit_id, Vector3(0.0, 1.95, -0.135), 40, Color(0.92, 0.82, 0.55), 0.0035)
		var resident: String = entry["name"]
		if resident != "":
			# Over where the Residents' Association hangs its post boxes, which
			# would hide it, and on the other side where a riser's in the way.
			var plate := Vector3(0.95 if absf(float(entry["x"]) - 11.1) < 0.1 else -0.95, 1.66, -0.01)
			batch.box(MegablockKit.flat(Color(0.7, 0.66, 0.55)), Vector3(0.42, 0.1, 0.02), Transform3D(Basis.IDENTITY, plate), false)
			for end: float in [-0.198, 0.198]:
				batch.cylinder(dark, 0.008, 0.008, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), plate + Vector3(end, 0.0, -0.012)))
			_label(resident, plate + Vector3(0.0, 0.0, -0.013), 20, Color(0.12, 0.1, 0.08), 0.003, 0.38)
	# A caged bulb over the door, on a short bracket.
	var bulb_material := MegablockKit.glow(Color(1.0, 0.78, 0.45), 2.6) if not is_sealed() else MegablockKit.flat(Color(0.15, 0.14, 0.12))
	batch.rod(dark, 0.015, Vector3(0.0, 2.75, 0.0), Vector3(0.0, 2.75, -0.25))
	batch.cylinder(bulb_material, 0.05, 0.1, Transform3D(Basis.IDENTITY, Vector3(0.0, 2.66, -0.25)))
	for k in 4:
		var a := TAU * k / 4.0 + PI / 4.0
		var off := Vector3(cos(a), 0.0, sin(a)) * 0.075
		batch.rod(dark, 0.006, Vector3(0.0, 2.74, -0.25) + off, Vector3(0.0, 2.58, -0.25) + off * 0.6)
	batch.build(self, "Door", false)
	if is_sealed() or (entry.has("paint") and entry["occupant"] == ""):
		return  # Its bulb's long gone, or only glows: lights are dear on the web.
	var light := OmniLight3D.new()
	light.position = Vector3(0.0, 2.5, -0.5)
	light.light_color = Color(1.0, 0.75, 0.45)
	light.light_energy = 0.9
	light.omni_range = 3.2
	add_child(PracticalLight.make(light, PracticalLight.Kind.FLUORESCENT if unit_id == "1-01" else PracticalLight.Kind.STEADY))


func _label(text: String, pos: Vector3, font_size: int, color: Color, pixel: float, fit_width := INF) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = font_size
	label.pixel_size = pixel
	label.modulate = color
	label.outline_size = 0
	label.double_sided = false
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.position = pos
	label.rotation.y = PI
	FurnitureKit.fit_label(label, Vector2(fit_width, INF))
	add_child(label)
