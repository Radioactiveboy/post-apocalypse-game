class_name MapPage
extends HBoxContainer
## The character menu's Map page: a maintenance plan of the megablock's ground
## floor, drawn from the level's own layout (see Megablock), with the player's
## position and heading on it and a legend alongside.

const OPEN_COLOR := Color(1.0, 0.72, 0.35)
const SEALED_COLOR := Color(0.95, 0.3, 0.25)
const PLAYER_COLOR := Color(1.0, 0.85, 0.4)

var _view: MapView


func _init() -> void:
	name = "Map"
	add_theme_constant_override("separation", 18)
	alignment = BoxContainer.ALIGNMENT_CENTER

	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", MenuArt.frame_box(16.0))
	var paper := MenuArt.cover(MenuArt.SCHEMATIC)
	sheet.add_child(paper)
	_view = MapView.new()
	_view.custom_minimum_size = Vector2(470, 470)
	sheet.add_child(_view)
	add_child(sheet)

	var legend := VBoxContainer.new()
	legend.add_theme_constant_override("separation", 10)
	legend.add_child(MenuStyle.label("HAPPY HEIGHTS", 26, UiStyle.TEXT, 800, 4))
	legend.add_child(UiStyle.label("Megablock 1  ·  Zone I-22", 15, UiStyle.TEXT))
	legend.add_child(UiStyle.label("Ground floor  ·  48 hab floors above", 13, UiStyle.TEXT_DIM))
	legend.add_child(_rule())
	legend.add_child(_key(PLAYER_COLOR, "You", true))
	legend.add_child(_key(OPEN_COLOR, "Unit with its shutter open"))
	legend.add_child(_key(Color(MenuArt.BLUEPRINT, 0.5), "Shuttered unit"))
	legend.add_child(_key(SEALED_COLOR, "Sealed or without power"))
	legend.add_child(_key(Color(0.4, 0.75, 0.5), "Atrium, open to the sky"))
	legend.add_child(_rule())
	var note := UiStyle.label("Plan copied off a maintenance board by the lift lobby. Somebody has crossed out the stair cores in red.", 13, UiStyle.TEXT_DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	legend.add_child(note)
	var panel := MenuArt.framed(legend)
	panel.custom_minimum_size.x = 320
	add_child(panel)


## The node whose position and facing the map shows.
func set_tracked(node: Node3D) -> void:
	_view.tracked = node


func _key(color: Color, text: String, arrow: bool = false) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var swatch := Swatch.new()
	swatch.color = color
	swatch.arrow = arrow
	row.add_child(swatch)
	row.add_child(UiStyle.label(text, 13))
	return row


func _rule() -> Control:
	var rule := ColorRect.new()
	rule.color = UiStyle.EDGE_DIM
	rule.custom_minimum_size = Vector2(0, 1)
	return rule


class Swatch:
	extends Control

	var color := Color.WHITE
	var arrow := false

	func _init() -> void:
		custom_minimum_size = Vector2(18, 18)

	func _draw() -> void:
		if arrow:
			MapView.draw_arrow(self, size / 2.0, Vector2(0, -1), 8.0, color)
		else:
			draw_rect(Rect2(Vector2(2, 3), Vector2(14, 12)), Color(color, 0.3))
			draw_rect(Rect2(Vector2(2, 3), Vector2(14, 12)), color, false, 1.5)


## The plan itself. North (the lift lobby) is up.
class MapView:
	extends Control

	const MARGIN := 18.0

	var tracked: Node3D
	var _scale := 1.0
	var _origin := Vector2.ZERO
	var _font: Font
	var _time := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_font = ThemeDB.fallback_font

	func _process(delta: float) -> void:
		if is_visible_in_tree():
			_time += delta
			queue_redraw()

	## Where a point on the ground floor (x, z in metres) lands on the plan.
	func to_map(world: Vector3) -> Vector2:
		return _origin + Vector2(world.x, world.z) * _scale

	static func draw_arrow(canvas: CanvasItem, at: Vector2, forward: Vector2, length: float, color: Color) -> void:
		var side := Vector2(-forward.y, forward.x)
		var points := PackedVector2Array([at + forward * length, at - forward * length * 0.6 + side * length * 0.7, at - forward * length * 0.25, at - forward * length * 0.6 - side * length * 0.7])
		canvas.draw_colored_polygon(points, color)
		points.append(points[0])
		canvas.draw_polyline(points, Color(0, 0, 0, 0.8), 1.5, true)

	func _draw() -> void:
		var extent := Megablock.BACK_OUTER + 2.0
		_scale = (minf(size.x, size.y) - MARGIN * 2.0) / (extent * 2.0)
		_origin = size / 2.0
		var line := MenuArt.BLUEPRINT

		# Atrium, open to the sky, and the memorial in the middle of it.
		var atrium := Rect2(to_map(Vector3(-Megablock.ATRIUM_HALF, 0, -Megablock.ATRIUM_HALF)), Vector2.ONE * Megablock.ATRIUM_SIZE * _scale)
		draw_rect(atrium, Color(0.4, 0.75, 0.5, 0.1))
		_dashed_rect(atrium, Color(0.4, 0.75, 0.5, 0.7))
		draw_arc(to_map(Vector3.ZERO), Megablock.FOUNTAIN_RADIUS * _scale, 0.0, TAU, 40, Color(line, 0.7), 1.5, true)
		draw_circle(to_map(Vector3.ZERO), 1.2 * _scale, Color(0.4, 0.95, 0.6, 0.5 + 0.2 * sin(_time * 2.0)))
		_label(to_map(Vector3(0, 0, Megablock.FOUNTAIN_RADIUS + 2.2)), "MEMORIAL", 9, Color(line, 0.8))
		_label(to_map(Vector3(0, 0, Megablock.ATRIUM_HALF - 2.5)), "ATRIUM  ·  OPEN TO THE SKY", 9, Color(0.5, 0.85, 0.6, 0.8))
		var stall := to_map(Vector3(-3.0, 0.0, -12.5))
		draw_rect(Rect2(stall - Vector2(2.0, 1.2) * _scale, Vector2(4.0, 2.4) * _scale), Color(OPEN_COLOR, 0.35))
		_label(stall + Vector2(0, 2.2 * _scale + 6), "NOODLES", 8, OPEN_COLOR)

		# Pillars along the atrium edge.
		for i in 9:
			var t := -Megablock.ATRIUM_HALF + i * Megablock.ATRIUM_SIZE / 8.0
			for corner: Vector3 in [Vector3(t, 0, Megablock.PILLAR_Z), Vector3(t, 0, -Megablock.PILLAR_Z), Vector3(Megablock.PILLAR_Z, 0, t), Vector3(-Megablock.PILLAR_Z, 0, t)]:
				draw_rect(Rect2(to_map(corner) - Vector2(2, 2), Vector2(4, 4)), Color(line, 0.6))

		# Shop units, hall and lobby round the four sides.
		for side in 4:
			var basis := Basis(Vector3.UP, side * PI / 2.0)
			for slot in Megablock.SLOTS:
				var x0 := -Megablock.SHOP_FRONT + Megablock.SLOT_WIDTH * slot
				var rect := _side_rect(basis, x0, x0 + Megablock.SLOT_WIDTH, Megablock.SHOP_FRONT, Megablock.OUTER)
				if (side == 0 or side == 2) and slot in Megablock.HALL_SLOTS:
					continue
				if Vector2i(side, slot) in Megablock.ALLEY_SLOTS:
					_dashed_rect(rect.grow(-1.5), Color(line, 0.5))
					_label(rect.get_center(), "ALLEY", 8, Color(line, 0.8))
					continue
				if LiftWorksFront.takes_slot(side, slot):
					if slot == LiftWorksFront.SLOTS[0]:
						var works := _side_rect(basis, x0, x0 + LiftWorksFront.WIDTH, Megablock.SHOP_FRONT, Megablock.OUTER).grow(-1.5)
						draw_rect(works, Color(OPEN_COLOR, 0.22))
						draw_rect(works, Color(OPEN_COLOR, 0.9), false, 1.2)
						_label_box(works.grow(-1.5), "LIFT WORKS", 8, OPEN_COLOR)
					continue
				if MoramiPharmacy.takes_slot(side, slot):
					# Drawn once, across both its slots.
					if slot == MoramiPharmacy.SLOTS[0]:
						var wide := _side_rect(basis, x0, x0 + MoramiPharmacy.WIDTH, Megablock.SHOP_FRONT, Megablock.OUTER).grow(-1.5)
						draw_rect(wide, Color(OPEN_COLOR, 0.22))
						draw_rect(wide, Color(OPEN_COLOR, 0.9), false, 1.2)
						_label_box(wide.grow(-1.5), "MORAMI PHARMACY", 8, OPEN_COLOR)
					continue
				var open := Megablock.OPEN_SHOPS.has(Vector2i(side, slot)) or PawnBrokers.takes_slot(side, slot) or SleepPods.takes_slot(side, slot) or EmploymentCentre.takes_slot(side, slot) or BoozerFront.takes_slot(side, slot) or ArataDenki.takes_slot(side, slot) or FukuBuns.takes_slot(side, slot) or NigoriMizu.takes_slot(side, slot) or RuneTech.takes_slot(side, slot) or NewsShop.takes_slot(side, slot) or HallOfNames.takes_slot(side, slot) or TengokuParlour.takes_slot(side, slot) or Residents.takes_slot(side, slot) or MenYa.takes_slot(side, slot)
				open = open or DagMart.takes_slot(side, slot)
				open = open or RationDepot.takes_slot(side, slot)
				var index := Megablock.shop_index(side, slot)
				var title: String = "PAWN BROKERS" if PawnBrokers.takes_slot(side, slot) else Megablock.SHOP_SIGNS[index % Megablock.SHOP_SIGNS.size()][0]
				if EmploymentCentre.takes_slot(side, slot):
					title = "DAGBORE JOBS"
				if BoozerFront.takes_slot(side, slot):
					title = "BASELINE BOOZER"
				if ArataDenki.takes_slot(side, slot):
					title = "ARATA DENKI"
				if RuneTech.takes_slot(side, slot):
					title = "RUNETECH"
				if SumiBa.takes_slot(side, slot):
					open = true
					title = "SUMI-BA TATTOOS"
				if FukuBuns.takes_slot(side, slot):
					title = "FUKU-MAN BUNS"
				if UnclaimedOffice.takes_slot(side, slot):
					open = true
					title = "UNCLAIMED EFFECTS"
				if Residents.takes_slot(side, slot):
					title = "RESIDENTS' ASSN"
				if MenYa.takes_slot(side, slot):
					title = "MEN-YA MASKS"
				if HallOfNames.takes_slot(side, slot):
					title = "HALL OF NAMES"
				if KasugaTailor.takes_slot(side, slot):
					title = "KASUGA TAILOR"
					open = true
				if TengokuParlour.takes_slot(side, slot):
					title = "TENGOKU PACHINKO"
				if NewsShop.takes_slot(side, slot):
					title = "KAWARABAN NEWS"
				draw_rect(rect.grow(-1.5), Color(OPEN_COLOR, 0.22) if open else Color(line, 0.06))
				draw_rect(rect.grow(-1.5), Color(OPEN_COLOR, 0.9) if open else Color(line, 0.45), false, 1.2)
				_label_box(rect.grow(-3.0), title, 8, OPEN_COLOR if open else Color(line, 0.65))
			# Back rooms behind the corridor: sealed blocks, two walk-in rooms
			# and the cross alleys through to the back lane.
			var block_edges: Array[Vector2] = [
				Vector2(-BackOfHouse.ROW_START, BackOfHouse.CROSS_X[0] - BackOfHouse.CROSS_HALF),
				Vector2(BackOfHouse.CROSS_X[0] + BackOfHouse.CROSS_HALF, BackOfHouse.CROSS_X[1] - BackOfHouse.CROSS_HALF),
				Vector2(BackOfHouse.CROSS_X[1] + BackOfHouse.CROSS_HALF, BackOfHouse.ROW_START),
			]
			for edge in block_edges:
				var block := _side_rect(basis, edge.x, edge.y, BackOfHouse.ROW_START, BackOfHouse.ROW_END)
				draw_rect(block.grow(-1.0), Color(line, 0.06))
				draw_rect(block.grow(-1.0), Color(line, 0.35), false, 1.0)
			for east: bool in [false, true]:
				var cx := BackOfHouse.room_center(east)
				var room := _side_rect(basis, cx - 5.5, cx + 5.5, BackOfHouse.ROW_START, BackOfHouse.ROW_END)
				var kind: String = BackOfHouse.BACK_ROOMS[side][1 if east else 0]
				draw_rect(room.grow(-1.5), Color(OPEN_COLOR, 0.18))
				draw_rect(room.grow(-1.5), Color(OPEN_COLOR, 0.8), false, 1.0)
				_label_box(room.grow(-2.5), kind.replace("_", " ").to_upper(), 7, OPEN_COLOR)
			if side == EmploymentCentre.SIDE:
				var outlet := _side_rect(basis, BackOfHouse.DIVIDERS[1], BackOfHouse.DIVIDERS[2], BackOfHouse.ROW_START, BackOfHouse.ROW_END)
				draw_rect(outlet.grow(-1.5), Color(OPEN_COLOR, 0.18))
				draw_rect(outlet.grow(-1.5), Color(OPEN_COLOR, 0.8), false, 1.0)
				_label_box(outlet.grow(-2.5), "COMPANY OUTLET", 7, OPEN_COLOR)
			# Stair core in the corner, crossed out.
			var core := _side_rect(basis, Megablock.SHOP_FRONT, Megablock.OUTER, Megablock.SHOP_FRONT, Megablock.OUTER)
			draw_rect(core.grow(-1.5), Color(line, 0.45), false, 1.2)
			draw_line(core.position + Vector2(4, 4), core.end - Vector2(4, 4), Color(SEALED_COLOR, 0.7), 2.0, true)
			draw_line(Vector2(core.position.x + 4, core.end.y - 4), Vector2(core.end.x - 4, core.position.y + 4), Color(SEALED_COLOR, 0.7), 2.0, true)

		var hall_x0 := -Megablock.SHOP_FRONT + Megablock.SLOT_WIDTH * Megablock.HALL_SLOTS[0]
		var hall_x1 := -Megablock.SHOP_FRONT + Megablock.SLOT_WIDTH * (Megablock.HALL_SLOTS[-1] + 1)
		var gate := _side_rect(Basis.IDENTITY, hall_x0, hall_x1, Megablock.SHOP_FRONT, Megablock.OUTER)
		draw_rect(gate.grow(-1.5), Color(line, 0.08))
		draw_rect(gate.grow(-1.5), Color(line, 0.6), false, 1.2)
		draw_line(Vector2(gate.position.x + 6, gate.end.y - 2), Vector2(gate.end.x - 6, gate.end.y - 2), SEALED_COLOR, 4.0)
		_label(gate.get_center() + Vector2(0, -6), "TRANSIT GATE 14-S", 9, Color(line, 0.9))
		_label(gate.get_center() + Vector2(0, 8), "SEALED", 9, SEALED_COLOR)
		# The gate's lock housing behind it, closing the back lane off.
		var housing := _side_rect(Basis.IDENTITY, -BackOfHouse.GATE_HALF, BackOfHouse.GATE_HALF, Megablock.OUTER, Megablock.BACK_OUTER)
		draw_rect(housing, Color(line, 0.12))
		draw_rect(housing, Color(line, 0.5), false, 1.2)
		for x: float in [housing.position.x, housing.end.x]:
			draw_line(Vector2(x, housing.position.y), Vector2(x, housing.end.y), SEALED_COLOR, 3.0)
		_label(housing.get_center(), "GATE LOCK", 7, Color(line, 0.7))
		var lobby := _side_rect(Basis(Vector3.UP, PI), hall_x0, hall_x1, Megablock.SHOP_FRONT, Megablock.OUTER)
		draw_rect(lobby.grow(-1.5), Color(line, 0.08))
		draw_rect(lobby.grow(-1.5), Color(line, 0.6), false, 1.2)
		for i in 3:
			var lift := Vector2(lerpf(lobby.position.x + 12, lobby.end.x - 12, i / 2.0), lobby.position.y + 6)
			draw_rect(Rect2(lift - Vector2(6, 0), Vector2(12, 8)), Color(OPEN_COLOR if i == 1 and LiftService.is_running() else SEALED_COLOR, 0.8 if i == 1 else 0.35))
		_label(lobby.get_center() + Vector2(0, 0), "HAB LIFTS 1-3", 9, Color(line, 0.9))
		if LiftService.is_running():
			_label(lobby.get_center() + Vector2(0, 14), "LIFT 2 RUNNING", 9, OPEN_COLOR)
		else:
			_label(lobby.get_center() + Vector2(0, 14), "NO POWER", 9, SEALED_COLOR)

		# Outer walls.
		var outer := Rect2(to_map(Vector3(-Megablock.BACK_OUTER, 0, -Megablock.BACK_OUTER)), Vector2.ONE * Megablock.BACK_OUTER * 2.0 * _scale)
		var corridor := Rect2(to_map(Vector3(-Megablock.OUTER, 0, -Megablock.OUTER)), Vector2.ONE * Megablock.OUTER * 2.0 * _scale)
		draw_rect(corridor, Color(line, 0.5), false, 1.2)
		_label(to_map(Vector3(0, 0, (BackOfHouse.ROW_END + Megablock.BACK_OUTER) / 2.0)), "BACK LANE", 7, Color(line, 0.6))
		draw_rect(outer, line, false, 2.5)
		draw_rect(outer.grow(4), Color(line, 0.3), false, 1.0)

		# Compass.
		var compass := Vector2(size.x - 26, 26)
		draw_arc(compass, 14, 0, TAU, 32, Color(line, 0.6), 1.2, true)
		draw_colored_polygon(PackedVector2Array([compass + Vector2(0, -12), compass + Vector2(4, 0), compass + Vector2(-4, 0)]), Color(SEALED_COLOR, 0.9))
		draw_colored_polygon(PackedVector2Array([compass + Vector2(0, 12), compass + Vector2(4, 0), compass + Vector2(-4, 0)]), Color(line, 0.6))
		_label(compass + Vector2(0, -20), "N", 10, line)

		# The player.
		if tracked and tracked.is_inside_tree():
			var at := to_map(tracked.global_position)
			at = at.clamp(Vector2(MARGIN, MARGIN), size - Vector2(MARGIN, MARGIN))
			var forward := Vector2(0, -1)
			var camera := tracked.get_viewport().get_camera_3d()
			if camera:
				var look := -camera.global_basis.z
				if Vector2(look.x, look.z).length() > 0.01:
					forward = Vector2(look.x, look.z).normalized()
			var pulse := fmod(_time, 1.6) / 1.6
			draw_arc(at, 6.0 + pulse * 18.0, 0, TAU, 32, Color(PLAYER_COLOR, 0.8 * (1.0 - pulse)), 2.0, true)
			draw_arrow(self, at, forward, 9.0, PLAYER_COLOR)

	## A rect on one side of the block, given in that side's own frame.
	func _side_rect(basis: Basis, x0: float, x1: float, z0: float, z1: float) -> Rect2:
		var a := to_map(basis * Vector3(x0, 0, z0))
		var b := to_map(basis * Vector3(x1, 0, z1))
		return Rect2(a.min(b), (a - b).abs())

	func _label(at: Vector2, text: String, font_size: int, color: Color) -> void:
		var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var pos := at + Vector2(-width / 2.0, font_size * 0.35)
		draw_string_outline(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 3, Color(0, 0, 0, 0.6))
		draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

	## Text wrapped to fit inside a box, centred in it.
	func _label_box(box: Rect2, text: String, font_size: int, color: Color) -> void:
		var lines: PackedStringArray = []
		for word in text.split(" "):
			var joined := word if lines.is_empty() else lines[-1] + " " + word
			if not lines.is_empty() and _font.get_string_size(joined, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= box.size.x:
				lines[-1] = joined
			else:
				lines.append(word)
		var line_height := font_size + 2.0
		var top := box.get_center().y - (lines.size() - 1) * line_height / 2.0
		for i in lines.size():
			_label(Vector2(box.get_center().x, top + i * line_height), lines[i], font_size, color)

	func _dashed_rect(rect: Rect2, color: Color) -> void:
		var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
		for i in 4:
			draw_dashed_line(corners[i], corners[(i + 1) % 4], color, 1.5, 6.0)
