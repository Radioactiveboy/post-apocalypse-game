class_name DrawDistance
extends Node
## Leaves out of each frame what wouldn't show in it anyway. The block is
## thousands of small meshes, most of them inside shops, and every one drawn
## costs processor time however little of it reaches the screen.
##
## Works on whatever's been built, so nothing else has to know about it:
##
##   by size      each mesh stops being drawn at the distance where it'd be a
##                few pixels across (visibility_range_end). Anything that sets
##                its own range keeps it.
##   by walls     what's behind the shop fronts, under the galleries or behind
##                the hab fronts isn't drawn when there's no line to it from
##                the camera through the way in. Tested in cells of a few
##                metres, and only as the camera moves.
##   by the sun   only big things throw sun shadows (SUN_LAYER, see
##                Atmosphere._budget_lights): the tower shades everything else.
##
## Godot's own occlusion culling isn't in the web build, hence the second.
## A mesh left out by it stays `visible`, and lit and shading as it was: only
## the rendering server's told. People are never left out by walls. Opt a node
## (and all it holds) out of all this with the group KEEP.

const GROUP := "draw_distance"
const KEEP := "always_drawn"
## Meta on a shader material that's a surface like any other, not a light.
const UNLIT_SURFACE := "unlit_surface"
## Render layer of what throws a shadow from the sun, besides its own layer.
const SUN_LAYER := 1 << 10
const SUN_CASTER_SIZE := 6.0

## Metres away a thing is still drawn, per metre of its size, by quality.
const REACH := {"high": 75.0, "medium": 50.0, "low": 32.0}
## The same for lettering, per metre of its height.
const TEXT_REACH := {"high": 130.0, "medium": 105.0, "low": 80.0}
## Lit things show from further, and what's in a shop from less far.
const GLOW_GAIN := 2.5
const INDOORS_GAIN := 0.45
const NEAREST := 9.0
## No range is set past this: it'd never be reached at eye level.
const FURTHEST := 110.0

## The planes that hide things, in a side's frame (Megablock.side_frame).
const FRONT := Megablock.SHOP_FRONT
const FRONT_TOP := 6.6
const ROW_BACK := 40.6
const EDGE := Megablock.ATRIUM_HALF
## Underside of the beam along the first gallery.
const BEAM := 8.8
const FACADE := FirstFloor.FACADE_Z
## Slack on every test, for the camera moving on before the next one.
const SLACK := 0.9
## The camera moves this far before things are tested again, and this far
## at once (a cut, a teleport) has everything tested there and then.
const STEP := 0.4
const JUMP := 2.5
const CELLS_A_FRAME := 90
const HIDDEN := 100000.0

enum Kind { OPEN, UNDER, BEHIND, UPSTAIRS }


## A handful of meshes near each other, drawn or not together.
class Cell:
	var side := 0
	var kind := Kind.OPEN
	## Its shop unit's x range in its side's frame, or (0, 0).
	var unit := Vector2.ZERO
	## Bounds in each side's frame.
	var low: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var high: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
	var bounds := AABB()
	var nodes: Array[GeometryInstance3D] = []
	var hidden := false


var _level: Node3D
var _loader: AreaLoader
var _cells: Array[Cell] = []
var _next := 0
var _left := 0
var _tested_from := Vector3.INF
## [node, size, gain] of everything whose range is ours to set.
var _sized: Array[Array] = []
var _quality := "high"
## By side, x ranges of the shop units and halls.
var _units: Array[Array] = [[], [], [], []]
## By side, the ways through the hab fronts on the first four floors.
var _first_gaps: Array[Array] = []
var _second_gaps: Array[Array] = []
var _third_gaps: Array[Array] = []
var _fourth_gaps: Array[Array] = []
## The camera in each side's frame, for the sweep under way.
var _eye: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
## Where the camera's indoors: the side, the plane and the ways out of it.
var _in_side := -1
var _in_plane := 0.0
var _in_unit := Vector2.ZERO
var _exits: Array[Vector2] = []


func _ready() -> void:
	add_to_group(GROUP)
	for side in 4:
		_first_gaps.append(FirstFloor.openings(side))
		_second_gaps.append(SecondFloor.openings(side))
		_third_gaps.append(ThirdFloor.openings(side))
		_fourth_gaps.append(FourthFloor.openings(side))
	var settings := get_node_or_null("/root/GameSettings")
	if settings:
		_quality = settings.graphics_quality
		settings.changed.connect(_on_settings_changed)


## Takes on the block, once it's all built, and each interior as it's entered.
func bind(level: Node3D, loader: AreaLoader) -> void:
	_level = level
	_loader = loader
	loader.area_changed.connect(_on_area_changed)
	_take_on.call_deferred()


func _on_settings_changed() -> void:
	set_quality(get_node("/root/GameSettings").graphics_quality)


func _on_area_changed(_area: String) -> void:
	_tested_from = Vector3.INF
	if _loader.interior():
		_size_up(_loader.interior())
		_set_ranges()


func set_quality(level: String) -> void:
	if level != _quality:
		_quality = level
		_set_ranges()
		for cell in _cells:
			_draw(cell, not cell.hidden)


## Tests everything from where the camera is now.
func sweep() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or _level == null or not _level.is_visible_in_tree():
		return
	_look_from(camera.global_position)
	for cell in _cells:
		_test(cell)
	_left = 0


## Puts back everything left out by walls, till the next sweep (for
## tools/perf/check_draw_distance.gd).
func show_all() -> void:
	for cell in _cells:
		if cell.hidden:
			_draw(cell, true)


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or _cells.is_empty() or not _level.is_visible_in_tree():
		return
	var moved := camera.global_position.distance_to(_tested_from)
	if moved > JUMP:
		sweep()
		return
	if _left == 0:
		if moved < STEP:
			return
		_look_from(camera.global_position)
		_left = _cells.size()
	for i in mini(CELLS_A_FRAME, _left):
		_test(_cells[_next])
		_next = (_next + 1) % _cells.size()
		_left -= 1


# --- Taking things on ----------------------------------------------------------


func _take_on() -> void:
	_size_up(_level)
	_set_ranges()
	_sort_into_cells()


## Measures everything under `root` that has no range of its own.
func _size_up(root: Node3D) -> void:
	for node in root.find_children("*", "GeometryInstance3D", true, false):
		var part := node as GeometryInstance3D
		if not _is_ours(part) or part.has_meta("draw_size"):
			continue
		var box := part.get_aabb()
		var scale := part.global_basis.get_scale()
		var size := (box.size * scale).length()
		var place := part.global_transform * box
		var kind := _kind_of(_in_frame(place, _side_of(place.get_center()))) if _level.is_ancestor_of(part) else Kind.OPEN
		# What's under the concourse ceiling has that between it and the sun.
		if kind == Kind.OPEN and size >= SUN_CASTER_SIZE and part.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			part.layers |= SUN_LAYER
		if part.visibility_range_end > 0.0 or size <= 0.0:
			continue
		var gain := 1.0
		if part is Label3D:
			size = box.size.y * scale.y
		elif _glows(part):
			gain = GLOW_GAIN
		if kind == Kind.BEHIND:
			gain *= INDOORS_GAIN
		part.set_meta("draw_size", size)
		_sized.append([part, size, gain, (box.size * scale).length() / 2.0])


func _set_ranges() -> void:
	var kept: Array[Array] = []
	for entry in _sized:
		if not is_instance_valid(entry[0]):
			continue
		kept.append(entry)
		var part: GeometryInstance3D = entry[0]
		var reach: float = (TEXT_REACH if part is Label3D else REACH)[_quality]
		# Measured from its middle, so allow for its own length.
		var end := maxf(float(entry[1]) * reach * float(entry[2]), NEAREST) + float(entry[3])
		part.visibility_range_end = end if end < FURTHEST else 0.0
	_sized = kept


## Whether a mesh is one to look after: not a person, nor particles, nor kept.
func _is_ours(part: GeometryInstance3D) -> bool:
	if part is GPUParticles3D or part is CPUParticles3D:
		return false
	if part.layers & (CharacterModel.RENDER_LAYER | CharacterModel.PLAYER_LAYER):
		return false
	if part is MeshInstance3D and ((part as MeshInstance3D).skin != null or (part as MeshInstance3D).mesh == null):
		return false
	var above: Node = part
	while above:
		if above is CharacterBody3D or above is CharacterModel or above is BoneAttachment3D or above.is_in_group(KEEP):
			return false
		above = above.get_parent()
	return true


static func _glows(part: GeometryInstance3D) -> bool:
	if part is MeshInstance3D:
		var mesh := (part as MeshInstance3D).mesh
		for i in mesh.get_surface_count():
			var material := (part as MeshInstance3D).get_active_material(i)
			if (material is ShaderMaterial and not material.has_meta(UNLIT_SURFACE)) or (material is BaseMaterial3D and (material as BaseMaterial3D).emission_enabled):
				return true
		return false
	return part.material_override is ShaderMaterial


func _sort_into_cells() -> void:
	for side: int in [0, 2]:
		_units[side].append(Vector2(-8.3, 8.3))  # The gate hall and lift lobby.
	var found := {}
	var spans := {}
	for node in _level.find_children("*", "GeometryInstance3D", true, false):
		var part := node as GeometryInstance3D
		if not _is_ours(part):
			continue
		var box := part.global_transform * part.get_aabb()
		if box.size.length() <= 0.0:
			continue
		var side := _side_of(box.get_center())
		var local := _in_frame(box, side)
		var kind := _kind_of(local)
		var middle := local.get_center()
		var unit := _unit_node(part) if kind == Kind.BEHIND and local.end.z < ROW_BACK + 1.6 else null
		var key: Array = [side, kind, unit, floori(middle.x / 4.0), floori(middle.y / 4.0), floori(middle.z / 2.5)]
		# Anything big goes by itself, so it doesn't keep its neighbours drawn.
		if maxf(local.size.x, local.size.z) > 4.0:
			key = [part]
		if not found.has(key):
			var cell := Cell.new()
			cell.side = side
			cell.kind = kind
			cell.bounds = box
			found[key] = cell
			_cells.append(cell)
		var into: Cell = found[key]
		into.bounds = into.bounds.merge(box)
		into.nodes.append(part)
		if unit:
			var span: Vector2 = spans.get(unit, Vector2(INF, -INF))
			spans[unit] = Vector2(minf(span.x, local.position.x), maxf(span.y, local.end.x))
			into.set_meta("unit", unit)
	# A unit's as wide as the slots its insides take up.
	for unit: Node in spans:
		var span: Vector2 = spans[unit]
		var wide := Megablock.SLOT_WIDTH
		span.x = floorf((span.x + 0.5 + FRONT) / wide) * wide - FRONT
		span.y = ceilf((span.y - 0.5 + FRONT) / wide) * wide - FRONT
		spans[unit] = span
		_units[Megablock.SIDE_NAMES.find(String(unit.get_parent().name).trim_prefix("Side").to_upper())].append(span)
	for cell in _cells:
		if cell.has_meta("unit"):
			cell.unit = spans[cell.get_meta("unit")]
			cell.remove_meta("unit")
		for side in 4:
			var local := _in_frame(cell.bounds, side).grow(SLACK)
			cell.low[side] = local.position
			cell.high[side] = local.end


## The shop a mesh belongs to: the child of a Side node that holds it.
func _unit_node(part: Node) -> Node3D:
	var node := part
	while node and node != _level:
		var above := node.get_parent()
		if above and above.get_parent() == _level and String(above.name).begins_with("Side"):
			return node as Node3D if node != part else null
		node = above
	return null


static func _side_of(at: Vector3) -> int:
	if absf(at.x) > absf(at.z):
		return 1 if at.x > 0.0 else 3
	return 0 if at.z > 0.0 else 2


static func _in_frame(box: AABB, side: int) -> AABB:
	return Megablock.side_frame(side).affine_inverse() * box


static func _kind_of(local: AABB) -> Kind:
	if local.end.y < Megablock.CEILING + 0.3:
		if local.position.z > FRONT + 0.3:
			return Kind.BEHIND
		return Kind.UNDER if local.position.z > EDGE else Kind.OPEN
	return Kind.UPSTAIRS if local.position.y > Megablock.CEILING + 0.2 and local.position.z > FACADE + 0.3 else Kind.OPEN


# --- Testing -------------------------------------------------------------------


## Gets ready to test from `at`: which walls the camera itself is behind.
func _look_from(at: Vector3) -> void:
	_tested_from = at
	for side in 4:
		_eye[side] = Megablock.side_frame(side).affine_inverse() * at
	_in_side = -1
	_in_unit = Vector2.ZERO
	_exits.clear()
	var side := _side_of(at)
	var eye := _eye[side]
	if eye.y < 5.0 and eye.z > FRONT + 0.6 and eye.z < ROW_BACK:
		for unit: Vector2 in _units[side]:
			if eye.x > unit.x and eye.x < unit.y:
				_in_side = side
				_in_plane = FRONT
				_in_unit = unit
				_exits.append(unit)
				return
	elif eye.y > FirstFloor.FLOOR_Y and eye.y < SecondFloor.UPPER_Y and eye.z > FACADE + 0.8 and side != KingsStair.SIDE:
		var upper := eye.y > SecondFloor.FLOOR_Y
		if side == EastStair.SIDE and not upper and eye.x < 0.0:
			return  # On the stair, which looks down through its own hole.
		_in_side = side
		_in_plane = FACADE
		_exits.assign(_second_gaps[side] if upper else _first_gaps[side])


func _test(cell: Cell) -> void:
	var show := _shows(cell)
	if show == cell.hidden:
		_draw(cell, show)


## Hides a cell by having its meshes start being drawn only from HIDDEN metres
## off. Hiding them outright would take them off the lamps that light them, and
## put them back on in another order, which shows where there are more lamps
## than a mesh can have. It'd stop lamps casting their shadows too.
func _draw(cell: Cell, show: bool) -> void:
	cell.hidden = not show
	for node in cell.nodes:
		if is_instance_valid(node):
			RenderingServer.instance_geometry_set_visibility_range(node.get_instance(),
				node.visibility_range_begin if show else HIDDEN, node.visibility_range_end if show else 0.0,
				node.visibility_range_begin_margin, node.visibility_range_end_margin,
				node.visibility_range_fade_mode as RenderingServer.VisibilityRangeFadeMode)


func _shows(cell: Cell) -> bool:
	var side := cell.side
	var eye := _eye[side]
	var low := cell.low[side]
	var high := cell.high[side]
	# Out through the ways out of wherever the camera is.
	if _in_side != -1 and cell.high[_in_side].z < _in_plane + SLACK + 0.1:
		if not _through(_in_side, _in_plane, _exits, cell.low[_in_side], cell.high[_in_side]):
			return false
	match cell.kind:
		Kind.UNDER, Kind.BEHIND:
			if eye.y > FirstFloor.FLOOR_Y and not (side == EastStair.SIDE and eye.z > EDGE - 1.0):
				# Down past the edge of the gallery.
				if eye.z > EDGE - 0.1 or low.y > _height_at(eye, EDGE, BEAM, low.z):
					return false
			if cell.kind == Kind.UNDER:
				return true
			if eye.z > FRONT - 0.3:
				return _along_the_row(cell, eye, low, high)
			if eye.y > FRONT_TOP and low.y > _height_at(eye, FRONT, FRONT_TOP, low.z):
				return false
			if cell.unit != Vector2.ZERO:
				return _crosses(eye, FRONT, cell.unit, low, high)
			if low.z + SLACK > ROW_BACK:
				if _gap(eye, low, high) < 22.0:
					return true
				for slot in Megablock.ALLEY_SLOTS:
					var x := -FRONT + Megablock.SLOT_WIDTH * slot.y
					if slot.x == side and _crosses(eye, FRONT, Vector2(x, x + Megablock.SLOT_WIDTH), low, high):
						return true
				return side % 2 == 0 and _crosses(eye, FRONT, Vector2(-8.3, 8.3), low, high)
		Kind.UPSTAIRS:
			var fourth := low.y + SLACK > FourthFloor.FLOOR_Y - 0.6
			var third := low.y + SLACK > ThirdFloor.FLOOR_Y - 0.6
			var second := low.y + SLACK > SecondFloor.FLOOR_Y - 0.6
			var floor_y := FourthFloor.FLOOR_Y if fourth else ThirdFloor.FLOOR_Y if third else SecondFloor.FLOOR_Y if second else FirstFloor.FLOOR_Y
			if eye.y < floor_y - 1.5 and not (side == EastStair.SIDE and eye.z > EDGE):
				# Up past the edge of the gallery outside it.
				if eye.z > EDGE - 0.1 or high.y < _height_at(eye, EDGE, floor_y - 0.4, low.z):
					return false
			if eye.z < FACADE - 0.6 and side != KingsStair.SIDE:
				return _through(side, FACADE, _fourth_gaps[side] if fourth else _third_gaps[side] if third else _second_gaps[side] if second else _first_gaps[side], low, high)
	return true


## Both behind the shop fronts of one side: next door, or down the corridor.
func _along_the_row(cell: Cell, eye: Vector3, low: Vector3, high: Vector3) -> bool:
	var gap := _gap(eye, low, high)
	if cell.unit != Vector2.ZERO and _in_unit != Vector2.ZERO and _in_side == cell.side:
		return cell.unit.x < _in_unit.y + 1.0 and cell.unit.y > _in_unit.x - 1.0
	if cell.unit != Vector2.ZERO:
		return gap < 16.0
	return gap < 45.0


static func _gap(eye: Vector3, low: Vector3, high: Vector3) -> float:
	return eye.distance_to(eye.clamp(low, high))


## How high a line from the camera past (`edge`, `top`) is at `z`.
static func _height_at(eye: Vector3, edge: float, top: float, z: float) -> float:
	return eye.y + (top - eye.y) * (z - eye.z) / (edge - eye.z)


## Whether any line from the camera through one of `ways`, x ranges in the
## plane z = `plane` of a side's frame, reaches the box beyond it.
func _through(side: int, plane: float, ways: Array, low: Vector3, high: Vector3) -> bool:
	for way: Vector2 in ways:
		if _crosses(_eye[side], plane, way, low, high):
			return true
	return false


static func _crosses(eye: Vector3, plane: float, way: Vector2, low: Vector3, high: Vector3) -> bool:
	var ahead := plane - eye.z
	if absf(ahead) < 0.3:
		return true
	# How far the view through the way has spread at each end of the box.
	var a := maxf((low.z - eye.z) / ahead, 1.0)
	var b := maxf((high.z - eye.z) / ahead, 1.0)
	var left := eye.x + minf((way.x - 0.3 - eye.x) * a, (way.x - 0.3 - eye.x) * b)
	var right := eye.x + maxf((way.y + 0.3 - eye.x) * a, (way.y + 0.3 - eye.x) * b)
	return high.x > left and low.x < right
