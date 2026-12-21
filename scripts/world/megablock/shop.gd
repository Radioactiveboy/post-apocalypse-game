class_name Shop
extends Node3D
## One shop unit on the ground-floor concourse. The node sits on the shop's
## front line, centred, with the concourse toward -Z and the unit running
## back to +Z. The front has a roller-shutter entrance and a display window
## bolted over with a steel plate. Open units get a stripped interior with a
## flickering tube light; locked ones are just a frontage.
##
## The back wall faces the service corridor behind the row; open units have
## a small shutter there too.
##
## Each unit builds its own left (-X) dividing wall only, so neighbours never
## double up; whatever sits to the right closes the last one.

const WIDTH := 8.0
const DEPTH := 8.5
const BACK_WALL := 0.3
## The back door out to the service corridor (open units only).
const BACK_DOOR_X := -2.6
const BACK_DOOR_WIDTH := 1.6
const BACK_DOOR_HEIGHT := 2.5
const FRONT_WALL := 0.4
const SIDE_WALL := 0.3
const INSIDE_HEIGHT := 4.6
const DOOR_X := -1.2
const DOOR_WIDTH := 4.0
const DOOR_HEIGHT := 3.6
const WINDOW := Rect2(1.4, 1.0, 2.0, 1.8)

@export var title := "SHOP"
@export var sign_color := Color(0.2, 0.9, 1.0)
@export var sign_lit := true
@export var open := false
## What's left inside: "shelves", "counter", "workshop" or "shrine".
@export var interior := "shelves"
## Item id to amount, in a container left behind inside.
@export var stash_contents: Dictionary = {}
## Height of the concourse ceiling the frontage reaches up to.
@export var frontage_height := 10.0
@export var layout_seed := 0
## How a locked unit's front looks: "plain" (shutter down), "boarded"
## (planks nailed over, sign hanging dead), "burnt" (scorched and
## gutted), "caged" (a padlocked grille over the shutter) or "awning" (a
## tattered canopy with someone's table set out under it).
@export var front_style := "plain"

var shutter: RollerShutter
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = layout_seed
	var batch := MeshBatch.new()
	_build_frontage(batch)
	_build_left_wall(batch)
	_build_back_wall(batch)
	if open:
		_build_interior(batch)
	var style := "plain" if open else front_style
	if style == "boarded":
		_board_up(batch)
	batch.build(self, "Structure")
	if style != "boarded":
		_build_shutter()
	_build_sign()
	match style:
		"burnt":
			_burn()
		"caged":
			_cage()
		"awning":
			_awning()
	if open:
		_build_back_shutter()
		_build_light()
		_furnish()


func _build_frontage(batch: MeshBatch) -> void:
	var wall := MegablockKit.concrete()
	var z := FRONT_WALL / 2.0
	var half := WIDTH / 2.0
	var door_l := DOOR_X - DOOR_WIDTH / 2.0
	var door_r := DOOR_X + DOOR_WIDTH / 2.0
	var win_l := WINDOW.position.x
	var win_r := WINDOW.end.x
	var h := frontage_height
	# Columns of full-height wall between the openings.
	for span: Vector2 in [Vector2(-half, door_l), Vector2(door_r, win_l), Vector2(win_r, half)]:
		_wall(batch, wall, span.x, span.y, 0.0, h, z)
	_wall(batch, wall, door_l, door_r, DOOR_HEIGHT, h, z)
	_wall(batch, wall, win_l, win_r, 0.0, WINDOW.position.y, z)
	_wall(batch, wall, win_l, win_r, WINDOW.end.y, h, z)
	# A steel kick plate along the bottom and a ledge over the openings.
	var steel := MegablockKit.metal_panel(Color(0.5, 0.48, 0.45))
	for span: Vector2 in [Vector2(-half, door_l), Vector2(door_r, half)]:
		batch.box(steel, Vector3(span.y - span.x, 0.7, 0.06), Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2.0, 0.35, -0.03)), false)
	batch.box(steel, Vector3(WIDTH, 0.15, 0.5), Transform3D(Basis.IDENTITY, Vector3(0.0, 5.6, -0.2)), false)

	# Display window, plated over with bolts round the edge.
	var plate := MegablockKit.metal_panel(Color(0.42, 0.4, 0.38))
	var center := Vector3((win_l + win_r) / 2.0, (WINDOW.position.y + WINDOW.end.y) / 2.0, -0.05)
	batch.box(plate, Vector3(WINDOW.size.x + 0.2, WINDOW.size.y + 0.2, 0.1), Transform3D(Basis.IDENTITY, center))
	batch.box(MegablockKit.rusted_metal(), Vector3(WINDOW.size.x - 0.2, 0.12, 0.04), Transform3D(Basis.IDENTITY, center + Vector3(0.0, 0.0, -0.07)), false)
	var bolt := MegablockKit.flat(Color(0.25, 0.24, 0.22), 0.5, 0.8)
	var face := Basis(Vector3.RIGHT, PI / 2.0)
	for i in 5:
		var x := lerpf(win_l, win_r, i / 4.0)
		for y: float in [WINDOW.position.y - 0.05, WINDOW.end.y + 0.05]:
			batch.cylinder(bolt, 0.03, 0.05, Transform3D(face, Vector3(x, y, -0.11)), true)


func _build_left_wall(batch: MeshBatch) -> void:
	# Full height either way: an open neighbour sees this wall from its side.
	var x := -WIDTH / 2.0 + SIDE_WALL / 2.0
	batch.box(MegablockKit.concrete(), Vector3(SIDE_WALL, frontage_height, DEPTH - FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3(x, frontage_height / 2.0, FRONT_WALL + (DEPTH - FRONT_WALL) / 2.0)))


func _build_back_wall(batch: MeshBatch) -> void:
	var wall := MegablockKit.concrete()
	var z := DEPTH + BACK_WALL / 2.0
	var half := WIDTH / 2.0
	if not open:
		batch.box(wall, Vector3(WIDTH, frontage_height, BACK_WALL), Transform3D(Basis.IDENTITY, Vector3(0.0, frontage_height / 2.0, z)))
		return
	var l := BACK_DOOR_X - BACK_DOOR_WIDTH / 2.0
	var r := BACK_DOOR_X + BACK_DOOR_WIDTH / 2.0
	for span: Vector2 in [Vector2(-half, l), Vector2(r, half)]:
		batch.box(wall, Vector3(span.y - span.x, frontage_height, BACK_WALL), Transform3D(Basis.IDENTITY, Vector3((span.x + span.y) / 2.0, frontage_height / 2.0, z)))
	var above := frontage_height - BACK_DOOR_HEIGHT
	batch.box(wall, Vector3(BACK_DOOR_WIDTH, above, BACK_WALL), Transform3D(Basis.IDENTITY, Vector3(BACK_DOOR_X, BACK_DOOR_HEIGHT + above / 2.0, z)))
	# Hazard-striped frame on the corridor side.
	var hazard := MegablockKit.hazard_stripes()
	for x: float in [l - 0.06, r + 0.06]:
		batch.box(hazard, Vector3(0.12, BACK_DOOR_HEIGHT, 0.06), Transform3D(Basis.IDENTITY, Vector3(x, BACK_DOOR_HEIGHT / 2.0, DEPTH + BACK_WALL + 0.03)), false)


func _build_interior(batch: MeshBatch) -> void:
	# Ceiling, with the void above it hidden by the frontage.
	batch.box(MegablockKit.concrete(), Vector3(WIDTH, 0.3, DEPTH), Transform3D(Basis.IDENTITY, Vector3(0.0, INSIDE_HEIGHT + 0.15, DEPTH / 2.0)), false)
	# Tiled lower walls, mostly stripped.
	var tile := MegablockKit.metal_panel(Color(0.55, 0.6, 0.58))
	batch.box(tile, Vector3(3.6, 1.2, 0.04), Transform3D(Basis.IDENTITY, Vector3(1.9, 0.6, DEPTH - 0.02)), false)
	batch.box(tile, Vector3(0.04, 1.2, DEPTH - 1.0), Transform3D(Basis.IDENTITY, Vector3(-WIDTH / 2.0 + SIDE_WALL + 0.02, 0.6, DEPTH / 2.0 + 0.3)), false)
	# Exposed conduit and a dead fan in the ceiling.
	var pipe := MegablockKit.metal_panel(Color(0.5, 0.48, 0.44))
	batch.rod(pipe, 0.06, Vector3(-3.4, INSIDE_HEIGHT - 0.15, 0.6), Vector3(-3.4, INSIDE_HEIGHT - 0.15, DEPTH - 0.2))
	batch.rod(pipe, 0.04, Vector3(-3.4, INSIDE_HEIGHT - 0.15, DEPTH - 0.4), Vector3(3.6, INSIDE_HEIGHT - 0.15, DEPTH - 0.4))
	batch.cylinder(MegablockKit.flat(Color(0.12, 0.12, 0.12), 0.6, 0.5), 0.5, 0.06, Transform3D(Basis.IDENTITY, Vector3(1.5, INSIDE_HEIGHT - 0.1, 4.5)), false)


func _build_shutter() -> void:
	shutter = RollerShutter.new()
	shutter.name = "Shutter"
	shutter.width = DOOR_WIDTH
	shutter.height = DOOR_HEIGHT
	shutter.locked = not open
	# Some open units have been left half-forced, most are down.
	shutter.start_open = open and _rng.randf() < 0.5
	shutter.position = Vector3(DOOR_X, 0.0, -0.05)
	shutter.rotation_degrees.y = 180.0
	add_child(shutter)


func _build_back_shutter() -> void:
	var back := RollerShutter.new()
	back.name = "BackShutter"
	back.width = BACK_DOOR_WIDTH
	back.height = BACK_DOOR_HEIGHT
	back.start_open = _rng.randf() < 0.5
	back.position = Vector3(BACK_DOOR_X, 0.0, DEPTH + BACK_WALL + 0.05)
	add_child(back)


func _build_sign() -> void:
	var dead := not open and front_style in ["boarded", "burnt"]
	var sign_node := MegablockKit.neon_sign(self, Vector3(0.0, 4.6, 0.0), title, sign_color, 180.0, 2.2, sign_lit and not dead)
	sign_node.name = "ShopSign"
	if dead:
		# Hanging off one bracket.
		sign_node.rotation_degrees.z = (1.0 if layout_seed % 2 == 0 else -1.0) * _rng.randf_range(8.0, 16.0)
		sign_node.position.y -= 0.3


# --- Locked fronts -----------------------------------------------------------

## Planks nailed over the doorway and window, with the dark unit behind.
func _board_up(batch: MeshBatch) -> void:
	var wood := [MegablockKit.flat(Color(0.32, 0.24, 0.16), 0.95), MegablockKit.flat(Color(0.26, 0.2, 0.14), 0.95), MegablockKit.flat(Color(0.4, 0.33, 0.24), 0.95)]
	var nail := MegablockKit.flat(Color(0.2, 0.2, 0.2), 0.5, 0.8)
	batch.box(MegablockKit.flat(Color(0.015, 0.015, 0.015)), Vector3(DOOR_WIDTH, DOOR_HEIGHT, 0.05), Transform3D(Basis.IDENTITY, Vector3(DOOR_X, DOOR_HEIGHT / 2.0, FRONT_WALL)), false)
	var y := 0.35
	while y < DOOR_HEIGHT - 0.1:
		var tilt := _rng.randf_range(-0.06, 0.06)
		var plank := Transform3D(Basis(Vector3.BACK, tilt), Vector3(DOOR_X + _rng.randf_range(-0.15, 0.15), y, -0.04))
		batch.box(wood[_rng.randi() % wood.size()], Vector3(DOOR_WIDTH + 0.5, _rng.randf_range(0.2, 0.3), 0.05), plank, false)
		for end: float in [-1.0, 1.0]:
			batch.box(nail, Vector3(0.03, 0.03, 0.03), plank * Transform3D(Basis.IDENTITY, Vector3(end * (DOOR_WIDTH / 2.0 + 0.05), 0.0, -0.03)), false)
		y += _rng.randf_range(0.38, 0.55)
	# Two braces across, and a plank or two over the window plate.
	for s: float in [-1.0, 1.0]:
		var angle := s * atan2(DOOR_HEIGHT - 0.6, DOOR_WIDTH)
		batch.box(wood[0], Vector3(sqrt(DOOR_WIDTH * DOOR_WIDTH + 9.0), 0.22, 0.05), Transform3D(Basis(Vector3.BACK, angle), Vector3(DOOR_X, DOOR_HEIGHT / 2.0, -0.09 - (s + 1.0) * 0.03)), false)
	var window_center := Vector3((WINDOW.position.x + WINDOW.end.x) / 2.0, (WINDOW.position.y + WINDOW.end.y) / 2.0, -0.14)
	for k in 2:
		batch.box(wood[1 + k], Vector3(WINDOW.size.x + 0.6, 0.24, 0.05), Transform3D(Basis(Vector3.BACK, 0.5 - k * 1.0), window_center), false)
	# Something has to stop people walking through the gaps.
	batch.add_solid(Vector3(DOOR_WIDTH, DOOR_HEIGHT, 0.2), Transform3D(Basis.IDENTITY, Vector3(DOOR_X, DOOR_HEIGHT / 2.0, 0.1)))
	var scrawl := Label3D.new()
	scrawl.text = ["CLOSED", "NOTHING LEFT", "KEEP OUT", "GONE"][layout_seed % 4]
	scrawl.font_size = 96
	scrawl.pixel_size = 0.008
	scrawl.outline_size = 0
	scrawl.modulate = Color(0.85, 0.82, 0.75, 0.85)
	scrawl.position = Vector3(DOOR_X, 2.2, -0.13)
	scrawl.rotation_degrees = Vector3(0.0, 180.0, _rng.randf_range(-8.0, 8.0))
	add_child(scrawl)


## Soot up the frontage, ash and charred junk out front.
func _burn() -> void:
	MegablockKit.wall_decal(self, "scorch", Vector3(DOOR_X, 3.2, -0.22), Vector2(DOOR_WIDTH + 1.5, 4.4), 180.0)
	MegablockKit.wall_decal(self, "scorch", Vector3(2.4, 3.6, -0.02), Vector2(3.0, 4.0), 180.0)
	MegablockKit.wall_decal(self, "scorch", Vector3(0.0, 5.6, -0.02), Vector2(6.0, 2.5), 180.0)
	MegablockKit.decal(self, "scorch", Vector3(DOOR_X + 0.3, 0.0, -1.4), Vector3(5.0, 0.0, 2.6), 10.0)
	MegablockKit.rubbish_pile(self, Vector3(2.5, 0.0, -0.9), 0.9, layout_seed)
	var batch := MeshBatch.new()
	var charred := MegablockKit.flat(Color(0.05, 0.045, 0.04), 0.95)
	for i in 6:
		var pos := Vector3(_rng.randf_range(-3.5, 3.0), 0.05, _rng.randf_range(-2.2, -0.5))
		batch.box(charred, Vector3(_rng.randf_range(0.8, 1.8), 0.08, 0.14), Transform3D(Basis.from_euler(Vector3(0.0, _rng.randf() * TAU, _rng.randf_range(-0.15, 0.15))), pos), false)
	# The window plate's buckled off one corner.
	batch.box(MegablockKit.metal_panel(Color(0.15, 0.13, 0.12)), Vector3(WINDOW.size.x, WINDOW.size.y * 0.6, 0.05), Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3((WINDOW.position.x + WINDOW.end.x) / 2.0, 0.45, -0.45)), false)
	batch.build(self, "Charred", false)


## A padlocked grille bolted over the shutter and window.
func _cage() -> void:
	var batch := MeshBatch.new()
	var mesh := MegablockKit.railing_mesh()
	var steel := MegablockKit.metal_panel(Color(0.35, 0.35, 0.33))
	var spans: Array[Rect2] = [Rect2(DOOR_X - DOOR_WIDTH / 2.0 - 0.2, 0.0, DOOR_WIDTH + 0.4, DOOR_HEIGHT + 0.2), Rect2(WINDOW.position.x - 0.2, WINDOW.position.y - 0.2, WINDOW.size.x + 0.4, WINDOW.size.y + 0.4)]
	for r in spans:
		var center := Vector3(r.position.x + r.size.x / 2.0, r.position.y + r.size.y / 2.0, -0.35)
		batch.quad(mesh, r.size, Transform3D(Basis(Vector3.UP, PI), center), Color.WHITE, true)
		for x: float in [r.position.x, r.end.x]:
			batch.rod(steel, 0.03, Vector3(x, r.position.y, -0.35), Vector3(x, r.end.y, -0.35))
		for y: float in [r.position.y, r.end.y]:
			batch.rod(steel, 0.03, Vector3(r.position.x, y, -0.35), Vector3(r.end.x, y, -0.35))
		for k in 2:
			# Bolted to the wall top and bottom.
			batch.box(steel, Vector3(0.1, 0.1, 0.35), Transform3D(Basis.IDENTITY, Vector3(r.position.x + 0.1 + k * (r.size.x - 0.2), r.end.y, -0.18)), false)
	# Hasp and padlock where the door half meets.
	var lock := Vector3(DOOR_X + 0.3, 1.1, -0.42)
	batch.box(steel, Vector3(0.5, 0.06, 0.04), Transform3D(Basis.IDENTITY, lock + Vector3(0.0, 0.12, 0.02)), false)
	batch.box(MegablockKit.flat(Color(0.45, 0.4, 0.25), 0.4, 0.8), Vector3(0.14, 0.16, 0.06), Transform3D(Basis.IDENTITY, lock), false)
	batch.rod(steel, 0.015, lock + Vector3(-0.04, 0.08, 0.0), lock + Vector3(-0.04, 0.18, 0.0))
	batch.rod(steel, 0.015, lock + Vector3(0.04, 0.08, 0.0), lock + Vector3(0.04, 0.18, 0.0))
	batch.add_solid(Vector3(DOOR_WIDTH + 0.4, DOOR_HEIGHT + 0.2, 0.1), Transform3D(Basis.IDENTITY, Vector3(DOOR_X, (DOOR_HEIGHT + 0.2) / 2.0, -0.35)))
	batch.build(self, "Grille", false)
	var notice := Label3D.new()
	notice.text = "REPOSSESSED\nDAGBORE IND. SECURITY"
	notice.font_size = 64
	notice.pixel_size = 0.0045
	notice.outline_size = 0
	notice.modulate = Color(0.9, 0.3, 0.2)
	notice.position = Vector3(DOOR_X, 2.6, -0.4)
	notice.rotation_degrees.y = 180.0
	add_child(notice)


## A tattered canopy out over the front, and a table under it where
## someone sells what they can.
func _awning() -> void:
	var batch := MeshBatch.new()
	var steel := MegablockKit.metal_panel(Color(0.35, 0.35, 0.33))
	var reach := 2.4
	var high := 4.0
	var low := 3.1
	var slope := atan2(high - low, reach)
	var length := sqrt(reach * reach + (high - low) * (high - low))
	var colors := [sign_color.darkened(0.55), Color(0.55, 0.52, 0.45)]
	# Strips of cloth, some torn short, one gone.
	var strips := 7
	var strip_width := (WIDTH - 0.6) / strips
	for i in strips:
		if i == 2 + layout_seed % 3:
			continue
		var torn := 1.0 if _rng.randf() < 0.6 else _rng.randf_range(0.45, 0.8)
		var cloth := MegablockKit.flat(colors[i % 2], 0.95)
		var x := -WIDTH / 2.0 + 0.3 + strip_width * (i + 0.5)
		var along := length * torn
		var xform := Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - slope), Vector3(x, high - sin(slope) * along / 2.0, -cos(slope) * along / 2.0))
		batch.quad(cloth, Vector2(strip_width - 0.02, along), xform, Color.WHITE, true)
		if torn > 0.99:
			# A ragged valance off the front edge.
			batch.quad(cloth, Vector2(strip_width - 0.02, _rng.randf_range(0.2, 0.4)), Transform3D(Basis(Vector3.UP, PI), Vector3(x, low - 0.15, -reach - 0.01)), Color.WHITE, true)
	for x: float in [-WIDTH / 2.0 + 0.3, WIDTH / 2.0 - 0.3]:
		batch.rod(steel, 0.035, Vector3(x, high, 0.0), Vector3(x, low, -reach))
		batch.rod(steel, 0.035, Vector3(x, 0.0, -reach), Vector3(x, low, -reach))
	batch.rod(steel, 0.03, Vector3(-WIDTH / 2.0 + 0.3, low, -reach), Vector3(WIDTH / 2.0 - 0.3, low, -reach))
	# The table: a door on two crates, with whatever's for sale.
	var top := Vector3(2.3, 0.8, -1.2)
	batch.box(MegablockKit.flat(Color(0.3, 0.26, 0.2), 0.9), Vector3(2.0, 0.06, 0.8), Transform3D(Basis(Vector3.UP, 0.05), top))
	batch.add_solid(Vector3(2.0, 0.8, 0.8), Transform3D(Basis.IDENTITY, top - Vector3(0.0, 0.4, 0.0)))
	var wares := [MegablockKit.flat(Color(0.5, 0.45, 0.3), 0.6, 0.4), MegablockKit.flat(Color(0.25, 0.4, 0.5), 0.5), MegablockKit.metal_panel(Color(0.5, 0.5, 0.48))]
	for i in 7:
		var spot := top + Vector3(_rng.randf_range(-0.85, 0.85), 0.03, _rng.randf_range(-0.3, 0.3))
		var size := Vector3(_rng.randf_range(0.08, 0.3), _rng.randf_range(0.06, 0.22), _rng.randf_range(0.08, 0.25))
		batch.box(wares[i % wares.size()], size, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), spot + Vector3(0.0, size.y / 2.0, 0.0)), false)
	batch.build(self, "Awning", false)
	for x: float in [-0.7, 0.7]:
		MegablockKit.crate(self, top + Vector3(x, -0.8, 0.0), _rng.randf_range(-10.0, 10.0), "plastic")
	var card := Label3D.new()
	card.text = ["PARTS - CHEAP", "FILTERS / CELLS", "SWAP ONLY", "FIX ANYTHING"][layout_seed % 4]
	card.font_size = 64
	card.pixel_size = 0.004
	card.outline_size = 0
	card.modulate = Color(0.9, 0.85, 0.7)
	card.position = top + Vector3(0.0, -0.2, -0.42)
	card.rotation_degrees.y = 180.0
	add_child(card)


func _build_light() -> void:
	var tube_glow := StandardMaterial3D.new()
	tube_glow.albedo_color = Color(0.85, 0.95, 0.9)
	tube_glow.emission_enabled = true
	tube_glow.emission = Color(0.8, 0.95, 0.9)
	tube_glow.emission_energy_multiplier = 2.5
	var tube := MeshBatch.new()
	tube.box(tube_glow, Vector3(1.6, 0.06, 0.12), Transform3D(Basis.IDENTITY, Vector3(-0.5, INSIDE_HEIGHT - 0.05, 4.2)), false)
	tube.box(MegablockKit.flat(Color(0.2, 0.2, 0.2), 0.5, 0.5), Vector3(1.8, 0.06, 0.3), Transform3D(Basis.IDENTITY, Vector3(-0.5, INSIDE_HEIGHT - 0.01, 4.2)), false)
	var fixture := tube.build(self, "TubeLight", false)
	var light := OmniLight3D.new()
	light.name = "InteriorLight"
	light.light_color = Color(0.75, 0.9, 0.85)
	light.light_energy = 1.1
	light.omni_range = 9.0
	light.position = Vector3(-0.5, INSIDE_HEIGHT - 0.5, 4.2)
	add_child(PracticalLight.make(light, PracticalLight.Kind.FLUORESCENT, tube_glow))
	light.set_meta("emissive_mesh", light.get_path_to(fixture))


func _furnish() -> void:
	var batch := MeshBatch.new()
	var steel := MegablockKit.metal_panel(Color(0.45, 0.47, 0.46))
	var dark := MegablockKit.metal_panel(Color(0.25, 0.25, 0.25))
	match interior:
		"counter":
			# Serving counter across the back third, a few bolted stools.
			batch.box(steel, Vector3(5.0, 1.05, 0.8), Transform3D(Basis.IDENTITY, Vector3(0.5, 0.525, 5.5)))
			batch.box(dark, Vector3(5.2, 0.06, 1.0), Transform3D(Basis.IDENTITY, Vector3(0.5, 1.08, 5.5)), false)
			for i in 4:
				var x := -1.3 + i * 1.2
				batch.cylinder(dark, 0.05, 0.7, Transform3D(Basis.IDENTITY, Vector3(x, 0.35, 4.4)), false)
				if _rng.randf() < 0.7:
					batch.cylinder(MegablockKit.flat(Color(0.4, 0.1, 0.08), 0.6), 0.2, 0.08, Transform3D(Basis.IDENTITY, Vector3(x, 0.72, 4.4)), true)
		"workshop":
			batch.box(steel, Vector3(3.0, 0.9, 1.0), Transform3D(Basis.IDENTITY, Vector3(1.8, 0.45, 7.5)))
			batch.box(MegablockKit.rusted_metal(), Vector3(3.2, 0.08, 1.1), Transform3D(Basis.IDENTITY, Vector3(1.8, 0.94, 7.5)), false)
			batch.box(dark, Vector3(2.4, 1.6, 0.05), Transform3D(Basis.IDENTITY, Vector3(1.8, 2.2, 8.4)), false)
			# Pegboard hooks with nothing left on them.
			for i in 8:
				batch.rod(steel, 0.012, Vector3(0.8 + i * 0.28, 2.4, 8.37), Vector3(0.8 + i * 0.28, 2.42, 8.2))
		"shrine":
			# A makeshift shrine to the crystal at the back: candles and a shard.
			batch.box(MegablockKit.rusted_metal(), Vector3(2.0, 1.0, 0.8), Transform3D(Basis.IDENTITY, Vector3(0.8, 0.5, 7.9)))
			batch.box(MegablockKit.glow(Color(0.4, 0.9, 1.0), 3.0), Vector3(0.18, 0.6, 0.18), Transform3D(Basis(Vector3.FORWARD, 0.2), Vector3(0.8, 1.3, 7.9)), false)
			for i in 9:
				var spot := Vector3(0.8 + _rng.randf_range(-0.9, 0.9), 1.06, 7.9 + _rng.randf_range(-0.3, 0.3))
				var tall := _rng.randf_range(0.05, 0.2)
				batch.cylinder(MegablockKit.flat(Color(0.8, 0.75, 0.6)), 0.025, tall, Transform3D(Basis.IDENTITY, spot + Vector3(0.0, tall / 2.0 - 0.06, 0.0)), true)
			var candle := OmniLight3D.new()
			candle.light_color = Color(1.0, 0.65, 0.35)
			candle.light_energy = 0.8
			candle.omni_range = 4.0
			candle.position = Vector3(0.8, 1.5, 7.3)
			add_child(PracticalLight.make(candle, PracticalLight.Kind.FIRE))
		_:
			# Stripped shelving along the side and back walls.
			for i in 2:
				var z := 2.5 + i * 2.6
				_shelf(batch, steel, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(-3.3, 0.0, z)))
			_shelf(batch, steel, Transform3D(Basis.IDENTITY, Vector3(1.4, 0.0, 8.0)))
			if _rng.randf() < 0.6:
				# One rack toppled over.
				_shelf(batch, steel, Transform3D(Basis(Vector3.FORWARD, PI / 2.2), Vector3(2.8, 0.25, 4.6)))
	batch.build(self, "Fittings")

	MegablockKit.litter(self, Vector3(0.0, 0.0, 4.5), 3.0, 40, layout_seed)
	MegablockKit.rubbish_pile(self, Vector3(2.8, 0.0, 7.3), 0.7, layout_seed + 1)
	MegablockKit.decal(self, "dirt", Vector3(-0.5, 0.0, 3.5), Vector3(4.0, 0.0, 3.0), _rng.randf() * 360.0)
	if not stash_contents.is_empty():
		var stash := Stash.new()
		stash.name = "Stash"
		stash.label = "locker"
		stash.contents = stash_contents
		stash.position = Vector3(3.2, 0.0, 6.7)
		add_child(stash)
		MegablockKit.crate(self, stash.position, 90.0, "military")


## A bare steel shelving unit, 2 m long, its back on the local +Z side.
func _shelf(batch: MeshBatch, material: Material, xform: Transform3D) -> void:
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.2, 0.2]:
			batch.box(material, Vector3(0.05, 2.2, 0.05), xform * Transform3D(Basis.IDENTITY, Vector3(x, 1.1, z)), false)
	for y: float in [0.15, 0.75, 1.35, 1.95]:
		batch.box(material, Vector3(2.05, 0.04, 0.45), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, y, 0.0)), false)
	batch.add_solid(Vector3(2.1, 2.2, 0.5), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.1, 0.0)))


func _wall(batch: MeshBatch, material: Material, x0: float, x1: float, y0: float, y1: float, z: float) -> void:
	if x1 - x0 < 0.001 or y1 - y0 < 0.001:
		return
	batch.box(material, Vector3(x1 - x0, y1 - y0, FRONT_WALL), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) / 2.0, (y0 + y1) / 2.0, z)))
