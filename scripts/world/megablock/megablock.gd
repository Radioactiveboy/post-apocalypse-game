class_name Megablock
extends Node3D
## The starting area: the ground floor of Happy Heights, a megablock in
## Zone I-22 on Ichiro Prime (see docs/lore.md). A square block with a central atrium open all
## the way up to the sky, a roofed concourse round it, and shop units behind
## thick roller shutters along the four sides. The south side has the sealed
## transit gate (where the player starts), the north side the hab lift lobby.
##
## Layout, in metres, with the atrium centred on the origin and the floor at
## y = 0. Each side is built in its own frame looking out from the atrium
## along +Z, then turned into place; a side owns the corner on its +X end, so
## nothing is built twice.
##
##   0 .. 18    atrium floor, open to the sky
##   18 .. 20   under the first gallery, pillars at 19.4
##   20 .. 32   concourse, ceiling at 10 m
##   32 .. 40.8 shop units (the gate hall and lift lobby run to 44)
##   40.8 .. 44 service corridor behind the shops, reached by alleys off
##              the concourse; maintenance rooms in the corners
##   44.6 .. 53 back rooms, split by cross alleys from the corridor
##   53 .. 58   the back lane, running right round the block
##              (all of it in BackOfHouse)
##
## Hooks for the atmosphere system are Marker3D nodes in `atmo_*` groups
## under the Hooks node; the practical lights are in `atmo_faulty_light`.

## Clear width of the atrium shaft, railing to railing.
const ATRIUM_SIZE := 36.0
const ATRIUM_HALF := ATRIUM_SIZE / 2.0
const PILLAR_Z := 19.4
const CONCOURSE_INNER := 20.0
const SHOP_FRONT := 32.0
## Back wall of the shop row's service corridor (and of the two halls).
const OUTER := 44.0
## Inner face of the block's outer wall, behind the back rooms and lane.
const BACK_OUTER := 58.0
const CEILING := 10.0
const CEILING_THICKNESS := 0.8
const FLOORS := 48
const FLOOR_HEIGHT := 4.0
## Top of the hab floors, where the shaft opens to the sky.
const ATRIUM_HEIGHT := CEILING + CEILING_THICKNESS + FLOORS * FLOOR_HEIGHT
## Where the player starts (set on the Player in main.tscn): in the gate
## hall, looking out over the atrium.
const SPAWN := Vector3(0.0, 0.1, 39.0)

const SLOT_WIDTH := 8.0
const SLOTS := 8
## Slots taken by the gate hall (south) and lift lobby (north).
const HALL_SLOTS: Array[int] = [3, 4]
## Slots, by side, that are alleys through to the service corridor.
const ALLEY_SLOTS: Array[Vector2i] = [Vector2i(0, 2), Vector2i(1, 4), Vector2i(2, 5), Vector2i(3, 1)]
## The alley the back-alley thug hangs about in (see World).
const THUG_ALLEY := Vector2i(0, 2)
const SIDE_NAMES: Array[String] = ["SOUTH", "EAST", "NORTH", "WEST"]
## [title, colour, lit]. Read in side order, skipping the hall slots.
const SHOP_SIGNS: Array = [
	["DAG-MART", Color(1.0, 0.65, 0.2), true], ["SYNTH NOODLE", Color(1.0, 0.3, 0.5), true], ["PAWN & CREDIT", Color(1.0, 0.75, 0.2), false],
	["TATTOO", Color(0.8, 0.3, 1.0), false], ["NIGORI MIZU", Color(0.3, 0.6, 1.0), true], ["SCRAP BUY", Color(1.0, 0.5, 0.15), false],
	["AUGMETIC REPAIRS", Color(0.3, 1.0, 0.6), true], ["FILTER MASKS", Color(0.9, 0.9, 0.3), false], ["RATION DEPOT 7", Color(1.0, 0.6, 0.2), true],
	["BONE SETTER", Color(1.0, 0.25, 0.2), false], ["LUCKY 9 BAR", Color(1.0, 0.2, 0.6), true], ["VOX & CABLE", Color(0.3, 0.8, 1.0), false],
	["STIMS", Color(0.4, 1.0, 0.3), true], ["HAB SUPPLY", Color(1.0, 0.8, 0.5), false], ["SLEEP PODS", Color(0.5, 0.5, 1.0), true],
	["SLATE FIX", Color(0.2, 1.0, 0.9), false], ["CREDIT EXCH", Color(1.0, 0.85, 0.2), true], ["SOUP KITCHEN", Color(1.0, 0.55, 0.3), false],
	["MEDICAE", Color(0.3, 1.0, 0.4), true], ["PARTS", Color(0.9, 0.5, 0.2), false], ["TAILOR", Color(1.0, 0.4, 0.7), false],
	["CHAPEL OF THE SHARD", Color(0.5, 0.9, 1.0), true], ["GRILL", Color(1.0, 0.35, 0.1), true], ["BLACK GLASS", Color(0.7, 0.3, 1.0), false],
	["FIXER", Color(0.9, 0.9, 0.9), false], ["PRINT SHOP", Color(0.3, 0.7, 1.0), false], ["AMMO", Color(1.0, 0.2, 0.15), true],
	["GENE-CLINIC", Color(0.4, 1.0, 0.8), false],
]
## Units that can be opened, by side and slot, with what's left inside.
const OPEN_SHOPS := {
	Vector2i(1, 2): {"interior": "shelves", "stash": {"canned_food": 2}},
}
## How the locked units look from the concourse (see Shop.front_style);
## any not listed are plain shuttered fronts.
const FRONT_STYLES := {
	Vector2i(0, 0): "boarded",
	Vector2i(1, 0): "burnt", Vector2i(1, 3): "boarded",
	Vector2i(2, 1): "awning", Vector2i(2, 2): "boarded",
	Vector2i(3, 0): "caged", Vector2i(3, 3): "boarded", Vector2i(3, 4): "awning", Vector2i(3, 5): "burnt",
}
const FOUNTAIN_RADIUS := 6.0
## Widest a tag on the shop row can be and still fit where it's sprayed.
const TAG_WIDTH := 2.0
## Who stands at each guard post (see _post_guards).

var _rng := RandomNumberGenerator.new()
var _hooks: Node3D
var _props: Node3D
## Floor areas loot shouldn't land on, as XZ rectangles in world space.
var _keep_clear: Array[Rect2] = []
var _back: BackOfHouse


func _ready() -> void:
	_rng.seed = 914
	_hooks = _group_node("Hooks")
	_props = _group_node("Props")
	_back = BackOfHouse.new(self)
	_build_floor()
	for side in 4:
		_build_side(side)
	_build_gate_hall()
	_build_lift_lobby()
	var tower := Tower.new()
	tower.name = "Tower"
	tower.base_y = CEILING + CEILING_THICKNESS
	tower.floors = FLOORS
	tower.floor_height = FLOOR_HEIGHT
	tower.shaft_half = ATRIUM_HALF
	tower.facade_z = 21.2
	add_child(tower)
	var first_floor := FirstFloor.new()
	first_floor.name = "FirstFloor"
	add_child(first_floor)
	_build_memorial()
	_build_noodle_stall(Vector3(-3.0, 0.0, -12.5))
	_build_benches()
	_build_east_stair()
	_build_kings_stair()
	Apartments.build_doors(self)
	Laundrette.build_front(self)
	_build_atrium_clutter()
	_add_atmosphere_hooks()
	_add_townsfolk()
	_post_guards.call_deferred()


func _group_node(node_name: String) -> Node3D:
	var node := Node3D.new()
	node.name = node_name
	add_child(node)
	return node


static func side_frame(side: int) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3.ZERO)


# --- Floor, walls and ceiling ---------------------------------------------

func _build_floor() -> void:
	var floor_node := _group_node("Floor")
	# Visual tiles, small enough that each gets the lights near it on the web.
	const COUNT := 10
	const TILE := BACK_OUTER * 2.0 / COUNT
	for ix in COUNT:
		for iz in COUNT:
			var batch := MeshBatch.new()
			var center := Vector3(-BACK_OUTER + TILE * (ix + 0.5), -0.25, -BACK_OUTER + TILE * (iz + 0.5))
			batch.box(MegablockKit.concrete_floor(), Vector3(TILE, 0.5, TILE), Transform3D(Basis.IDENTITY, center), false)
			batch.build(floor_node, "Tile%d_%d" % [ix, iz])
	var collision := MeshBatch.new()
	collision.add_solid(Vector3(BACK_OUTER * 2.0 + 2.0, 1.0, BACK_OUTER * 2.0 + 2.0), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.5, 0.0)))
	collision.build(floor_node, "Ground")


func _build_side(side: int) -> void:
	var frame := side_frame(side)
	var root := Node3D.new()
	root.name = "Side" + SIDE_NAMES[side].capitalize()
	root.transform = frame
	add_child(root)

	# Ceiling over the concourse, shops and back of house, in 8 m strips
	# split at the corridor wall (light limits again). The walls are in
	# BackOfHouse. It's solid so the camera can't swing up through it,
	# which matters on the east stair as it climbs through the hole.
	var x := -CONCOURSE_INNER
	var strip := 0
	while x < BACK_OUTER - 0.01:
		var width := minf(SLOT_WIDTH, BACK_OUTER - x)
		for span: Vector2 in [Vector2(CONCOURSE_INNER, OUTER + 0.6), Vector2(OUTER + 0.6, BACK_OUTER)]:
			var batch := MeshBatch.new()
			var area := Rect2(x, span.x, width, span.y - span.x)
			# The east stair goes up through a hole in it.
			var pieces: Array[Rect2] = [area]
			if side == EastStair.SIDE:
				pieces = _cut(area, EastStair.CEILING_HOLE)
			for piece in pieces:
				batch.box(MegablockKit.concrete(), Vector3(piece.size.x, CEILING_THICKNESS, piece.size.y), Transform3D(Basis.IDENTITY, Vector3(piece.get_center().x, CEILING + CEILING_THICKNESS / 2.0, piece.get_center().y)))
			batch.build(root, "Ceiling%d%s" % [strip, "" if span.x < OUTER else "Back"])
		x += width
		strip += 1
	var corner := MeshBatch.new()
	# Wall closing off the corner core behind the last shop.
	# (only as deep as the shops: behind them it opens into the corner room).
	var core_depth := BackOfHouse.CORRIDOR_START - SHOP_FRONT
	corner.box(MegablockKit.concrete(), Vector3(0.3, CEILING, core_depth), Transform3D(Basis.IDENTITY, Vector3(SHOP_FRONT + 0.15, CEILING / 2.0, SHOP_FRONT + core_depth / 2.0)))
	corner.build(root, "Corner")

	_build_gallery_edge(root, side)
	_build_shops(root, side)
	_build_back_of_house(root, side)
	_build_concourse_lights(root, side)
	_build_concourse_dressing(root, side)


## `area` with `hole` taken out, as up to four rectangles.
static func _cut(area: Rect2, hole: Rect2) -> Array[Rect2]:
	var pieces: Array[Rect2] = []
	var h := area.intersection(hole)
	if not area.intersects(hole) or h.has_area() == false:
		pieces.append(area)
		return pieces
	for r: Rect2 in [
		Rect2(area.position.x, area.position.y, area.size.x, h.position.y - area.position.y),
		Rect2(area.position.x, h.end.y, area.size.x, area.end.y - h.end.y),
		Rect2(area.position.x, h.position.y, h.position.x - area.position.x, h.size.y),
		Rect2(h.end.x, h.position.y, area.end.x - h.end.x, h.size.y),
	]:
		if r.size.x > 0.001 and r.size.y > 0.001:
			pieces.append(r)
	return pieces


## Pillars along the atrium edge and the deep beam carrying the first gallery.
func _build_gallery_edge(root: Node3D, side: int) -> void:
	var batch := MeshBatch.new()
	var concrete := MegablockKit.concrete()
	var hazard := MegablockKit.hazard_stripes()
	var pillar_xs: Array[float] = [-16.0, -8.0, 0.0, 8.0, 16.0, PILLAR_Z]
	for px in pillar_xs:
		batch.box(concrete, Vector3(1.2, CEILING, 1.2), Transform3D(Basis.IDENTITY, Vector3(px, CEILING / 2.0, PILLAR_Z)))
		batch.box(hazard, Vector3(1.26, 1.2, 1.26), Transform3D(Basis.IDENTITY, Vector3(px, 0.6, PILLAR_Z)), false)
		# Chipped corner guards.
		batch.box(MegablockKit.metal_panel(Color(0.4, 0.4, 0.38)), Vector3(1.3, 0.2, 1.3), Transform3D(Basis.IDENTITY, Vector3(px, 2.4, PILLAR_Z)), false)
	var beam_len := ATRIUM_HALF + 21.0
	batch.box(concrete, Vector3(beam_len, 1.5, 3.0), Transform3D(Basis.IDENTITY, Vector3((21.0 - ATRIUM_HALF) / 2.0, CEILING - 0.45, 19.5)), false)
	batch.box(hazard, Vector3(ATRIUM_HALF * 2.0, 0.25, 0.04), Transform3D(Basis.IDENTITY, Vector3(0.0, CEILING - 1.1, 17.98)), false)
	# A gutter channel under the gallery edge, where the drips land.
	batch.box(MegablockKit.floor_grate(), Vector3(ATRIUM_HALF * 2.0, 0.02, 0.6), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.011, 18.2)), false)
	batch.box(MegablockKit.flat(Color(0.03, 0.03, 0.03)), Vector3(ATRIUM_HALF * 2.0, 0.01, 0.6), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.004, 18.2)), false)
	batch.build(root, "GalleryEdge")


func _build_shops(root: Node3D, side: int) -> void:
	for slot in SLOTS:
		if (side == 0 or side == 2) and slot in HALL_SLOTS:
			continue
		if EastStair.takes_slot(side, slot):
			continue  # The stair hall up to the Wesland Working Terminus.
		if DagMart.takes_slot(side, slot):
			var mart := DagMart.new()
			mart.name = "DagMart"
			mart.position = Vector3(DagMart.center_x(), 0.0, SHOP_FRONT)
			root.add_child(mart)
			continue
		if PawnBrokers.takes_slot(side, slot):
			var pawn := PawnBrokers.new()
			pawn.name = "PawnBrokers"
			pawn.position = Vector3(-SHOP_FRONT + SLOT_WIDTH * (slot + 0.5), 0.0, SHOP_FRONT)
			root.add_child(pawn)
			continue
		if SleepPods.takes_slot(side, slot):
			var sleep_pods := SleepPods.new()
			sleep_pods.name = "SleepPods"
			sleep_pods.position = Vector3(SleepPods.center_x(), 0.0, SHOP_FRONT)
			root.add_child(sleep_pods)
			continue
		if FukuBuns.takes_slot(side, slot):
			var buns := FukuBuns.new()
			buns.name = "FukuBuns"
			buns.position = Vector3(FukuBuns.center_x(), 0.0, SHOP_FRONT)
			root.add_child(buns)
			continue
		if UnclaimedOffice.takes_slot(side, slot):
			var effects := UnclaimedOffice.new()
			effects.name = "UnclaimedOffice"
			effects.position = Vector3(UnclaimedOffice.center_x(), 0.0, SHOP_FRONT)
			root.add_child(effects)
			continue
		if HallOfNames.takes_slot(side, slot):
			var names := HallOfNames.new()
			names.name = "HallOfNames"
			names.position = Vector3(HallOfNames.center_x(), 0.0, SHOP_FRONT)
			root.add_child(names)
			continue
		if ArataDenki.takes_slot(side, slot):
			var electrics := ArataDenki.new()
			electrics.name = "ArataDenki"
			electrics.position = Vector3(ArataDenki.center_x(), 0.0, SHOP_FRONT)
			root.add_child(electrics)
			continue
		if MenYa.takes_slot(side, slot):
			var masks := MenYa.new()
			masks.name = "MenYa"
			masks.position = Vector3(MenYa.center_x(), 0.0, SHOP_FRONT)
			root.add_child(masks)
			continue
		if TengokuParlour.takes_slot(side, slot):
			var pachinko := TengokuParlour.new()
			pachinko.name = "TengokuParlour"
			pachinko.position = Vector3(TengokuParlour.center_x(), 0.0, SHOP_FRONT)
			root.add_child(pachinko)
			continue
		if MoramiPharmacy.takes_slot(side, slot):
			# One unit across both its slots.
			if slot == MoramiPharmacy.SLOTS[0]:
				var pharmacy := MoramiPharmacy.new()
				pharmacy.name = "MoramiPharmacy"
				pharmacy.position = Vector3(MoramiPharmacy.center_x(), 0.0, SHOP_FRONT)
				root.add_child(pharmacy)
			continue
		if KasugaTailor.takes_slot(side, slot):
			var tailor := KasugaTailor.new()
			tailor.name = "KasugaTailor"
			tailor.position = Vector3(KasugaTailor.center_x(), 0.0, SHOP_FRONT)
			root.add_child(tailor)
			continue
		if RuneTech.takes_slot(side, slot):
			var guns := RuneTech.new()
			guns.name = "RuneTech"
			guns.position = Vector3(RuneTech.center_x(), 0.0, SHOP_FRONT)
			root.add_child(guns)
			continue
		if Residents.takes_slot(side, slot):
			var residents := Residents.new()
			residents.name = "Residents"
			residents.position = Vector3(Residents.center_x(), 0.0, SHOP_FRONT)
			root.add_child(residents)
			continue
		if SumiBa.takes_slot(side, slot):
			var tattoos := SumiBa.new()
			tattoos.name = "SumiBa"
			tattoos.position = Vector3(SumiBa.center_x(), 0.0, SHOP_FRONT)
			root.add_child(tattoos)
			continue
		if NigoriMizu.takes_slot(side, slot):
			var water := NigoriMizu.new()
			water.name = "NigoriMizu"
			water.position = Vector3(NigoriMizu.center_x(), 0.0, SHOP_FRONT)
			root.add_child(water)
			continue
		if LiftWorksFront.takes_slot(side, slot):
			# A double unit too: a front, with the works behind a loading door.
			if slot == LiftWorksFront.SLOTS[0]:
				var lift_works := LiftWorksFront.new()
				lift_works.name = "LiftWorksFront"
				lift_works.position = Vector3(LiftWorksFront.center_x(), 0.0, SHOP_FRONT)
				root.add_child(lift_works)
			continue
		if RationDepot.takes_slot(side, slot):
			var depot := RationDepot.new()
			depot.name = "RationDepot"
			depot.position = Vector3(RationDepot.center_x(), 0.0, SHOP_FRONT)
			root.add_child(depot)
			continue
		if NewsShop.takes_slot(side, slot):
			var news := NewsShop.new()
			news.name = "NewsShop"
			news.position = Vector3(NewsShop.center_x(), 0.0, SHOP_FRONT)
			root.add_child(news)
			continue
		if BoozerFront.takes_slot(side, slot):
			var boozer := BoozerFront.new()
			boozer.name = "BaselineBoozer"
			boozer.position = Vector3(BoozerFront.center_x(), 0.0, SHOP_FRONT)
			root.add_child(boozer)
			continue
		if EmploymentCentre.takes_slot(side, slot):
			# A double unit: built once, from the first of its slots.
			if slot == EmploymentCentre.SLOTS[0]:
				var centre := EmploymentCentre.new()
				centre.name = "EmploymentCentre"
				centre.position = Vector3(EmploymentCentre.center_x(), 0.0, SHOP_FRONT)
				root.add_child(centre)
			continue
		if Vector2i(side, slot) in ALLEY_SLOTS:
			_back.build_alley(root, side, -SHOP_FRONT + SLOT_WIDTH * (slot + 0.5))
			if Vector2i(side, slot) == THUG_ALLEY:
				_back.mark_turf(root, side, -SHOP_FRONT + SLOT_WIDTH * (slot + 0.5))
			continue
		var index := shop_index(side, slot)
		var sign_def: Array = SHOP_SIGNS[index % SHOP_SIGNS.size()]
		var key := Vector2i(side, slot)
		var shop := Shop.new()
		shop.name = "Shop_%s" % (sign_def[0] as String).replace(" ", "_").replace("&", "and")
		shop.title = sign_def[0]
		shop.sign_color = sign_def[1]
		shop.sign_lit = sign_def[2]
		shop.layout_seed = 100 + index
		shop.frontage_height = CEILING
		if OPEN_SHOPS.has(key):
			shop.open = true
			shop.interior = OPEN_SHOPS[key]["interior"]
			shop.stash_contents = (OPEN_SHOPS[key]["stash"] as Dictionary).duplicate()
		else:
			shop.front_style = FRONT_STYLES.get(key, "plain")
		shop.position = Vector3(-SHOP_FRONT + SLOT_WIDTH * (slot + 0.5), 0.0, SHOP_FRONT)
		root.add_child(shop)
		if shop.open:
			var center := side_frame(side) * Vector3(shop.position.x, 2.0, SHOP_FRONT + Shop.DEPTH / 2.0)
			_hook("atmo_dust", center, {"extents": Vector3(3.5, 2.0, 4.0), "strength": 0.6})
			_hook("atmo_drip", side_frame(side) * Vector3(shop.position.x + 2.0, Shop.INSIDE_HEIGHT, SHOP_FRONT + 6.0))


## Which entry of SHOP_SIGNS the unit in this side and slot shows.
static func shop_index(side: int, slot: int) -> int:
	var index := 0
	for s in side:
		index += SLOTS - (HALL_SLOTS.size() if s == 0 or s == 2 else 0)
	for i in slot:
		if not ((side == 0 or side == 2) and i in HALL_SLOTS):
			index += 1
	return index


## The corridor behind this side's shops, its lights, the corner room, and
## beyond the corridor's back wall the back rooms and back lane.
func _build_back_of_house(root: Node3D, side: int) -> void:
	var hall := side == 0 or side == 2
	var gaps: Array[Vector2] = []
	if hall:
		gaps.append(Vector2(-8.0, 8.3))
	if side == EastStair.SIDE:
		# Bare under the stair's landing bridge (cable trays would cross it).
		gaps.append(Vector2(EastStair.SLOT_X0, EastStair.SLOT_X1))
	_back.build_corridor(root, side, gaps, BackOfHouse.corridor_doors(side))
	var lights: Array[float] = []
	for key in ALLEY_SLOTS:
		if key.x == side:
			lights.append(-SHOP_FRONT + SLOT_WIDTH * (key.y + 0.5))
	if hall:
		# The half of the corridor without an alley gets its own light.
		lights.append(20.0 if lights[0] < 0.0 else -20.0)
	_back.light_corridor(root, lights)
	_back.build_corner_room(root, side)
	_back.build_corridor_wall(root, side)
	_back.build_back_rooms(root, side)
	_back.build_back_lane(root, side)
	_clear(side, Vector3(38.0, 0.0, 38.0), 6.0)


## Sodium lamps hung from the concourse ceiling, a few of them failing.
func _build_concourse_lights(root: Node3D, side: int) -> void:
	var spots: Array[Vector3] = [Vector3(-24.0, 0.0, 26.0), Vector3(-12.0, 0.0, 26.0), Vector3(0.0, 0.0, 26.0), Vector3(12.0, 0.0, 26.0), Vector3(24.0, 0.0, 26.0), Vector3(26.0, 0.0, 25.0)]
	for i in spots.size():
		var failing := (side * 7 + i) % 5 == 2
		var dead := (side * 3 + i) % 7 == 4
		_hanging_lamp(root, spots[i], failing, dead)


func _hanging_lamp(root: Node3D, pos: Vector3, failing: bool, dead: bool) -> void:
	var drop := 2.6
	var lamp_y := CEILING - drop
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.7, 0.4)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.6, 0.25)
	glow.emission_energy_multiplier = 0.0 if dead else 4.0
	var batch := MeshBatch.new()
	var steel := MegablockKit.metal_panel(Color(0.3, 0.3, 0.28))
	batch.rod(steel, 0.02, Vector3(pos.x, CEILING, pos.z), Vector3(pos.x, lamp_y + 0.3, pos.z))
	batch.cylinder(steel, 0.45, 0.3, Transform3D(Basis.IDENTITY, Vector3(pos.x, lamp_y + 0.15, pos.z)), true)
	batch.cylinder(glow, 0.3, 0.12, Transform3D(Basis.IDENTITY, Vector3(pos.x, lamp_y - 0.04, pos.z)), true)
	# Cage wires round the bulb.
	for k in 4:
		var a := k * PI / 2.0
		batch.rod(steel, 0.01, Vector3(pos.x + cos(a) * 0.4, lamp_y, pos.z + sin(a) * 0.4), Vector3(pos.x + cos(a) * 0.15, lamp_y - 0.3, pos.z + sin(a) * 0.15))
	var fixture := batch.build(root, "Lamp", false)
	if dead:
		return
	var light := OmniLight3D.new()
	light.name = "SodiumLamp"
	light.light_color = Color(1.0, 0.62, 0.32)
	light.light_energy = 2.4
	light.omni_range = 14.0
	light.omni_attenuation = 1.2
	light.position = Vector3(pos.x, lamp_y - 0.4, pos.z)
	root.add_child(PracticalLight.make(light, PracticalLight.Kind.FLUORESCENT if failing else PracticalLight.Kind.STEADY, glow))
	light.set_meta("emissive_mesh", light.get_path_to(fixture))


## Pipes and ducts along the concourse ceiling, vents, posters, rubbish.
func _build_concourse_dressing(root: Node3D, side: int) -> void:
	var batch := MeshBatch.new()
	var pipe := MegablockKit.metal_panel(Color(0.5, 0.47, 0.42))
	var rust := MegablockKit.rusted_metal()
	batch.rod(pipe, 0.22, Vector3(-CONCOURSE_INNER, CEILING - 0.5, 30.8), Vector3(OUTER - 12.0, CEILING - 0.5, 30.8))
	batch.rod(rust, 0.12, Vector3(-CONCOURSE_INNER, CEILING - 0.35, 30.2), Vector3(OUTER - 12.0, CEILING - 0.35, 30.2))
	batch.rod(pipe, 0.08, Vector3(-CONCOURSE_INNER, CEILING - 0.3, 29.8), Vector3(OUTER - 12.0, CEILING - 0.3, 29.8))
	# Square duct with hangers.
	batch.box(MegablockKit.metal_panel(Color(0.42, 0.43, 0.42)), Vector3(52.0, 0.8, 1.2), Transform3D(Basis.IDENTITY, Vector3(6.0, CEILING - 0.6, 22.5)), false)
	var x := -CONCOURSE_INNER + 1.0
	while x < 32.0:
		batch.rod(pipe, 0.02, Vector3(x, CEILING, 22.0), Vector3(x, CEILING - 1.0, 22.0))
		batch.rod(pipe, 0.02, Vector3(x, CEILING, 23.0), Vector3(x, CEILING - 1.0, 23.0))
		x += 4.0
	batch.build(root, "CeilingServices", false)
	MegablockKit.cable_run(root, Vector3(-CONCOURSE_INNER, CEILING - 0.2, 27.5), Vector3(4.0, CEILING - 0.3, 28.0), 0.8, 3)
	MegablockKit.cable_run(root, Vector3(4.0, CEILING - 0.3, 28.0), Vector3(30.0, CEILING - 0.2, 27.0), 1.1, 2)
	# Vents over the shop row, one blowing steam.
	# (Not through the Morami crest.)
	if not MoramiPharmacy.keeps_clear(side, -16.0) and not Residents.covers(side, -16.0):
		MegablockKit.vent(root, Vector3(-16.0, 7.5, SHOP_FRONT), 180.0, true, 1.4)
	if not RuneTech.covers(side, 20.0) and not LiftWorksFront.covers(side, 20.0):
		MegablockKit.vent(root, Vector3(20.0, 7.5, SHOP_FRONT), 180.0, false, 1.2)
	_hook("atmo_hum", side_frame(side) * Vector3(-16.0, 7.5, SHOP_FRONT - 0.5))
	if not RuneTech.covers(side, 20.0) and not LiftWorksFront.covers(side, 20.0):
		_hook("atmo_steam_vent", side_frame(side) * Vector3(20.0, 7.5, SHOP_FRONT - 0.4), {"direction": side_frame(side).basis * Vector3.BACK * -1.0, "strength": 0.5})
	_posters(root, side)
	_wall_grime(root, side)

	# Rubbish banked against the shop fronts and pillars.
	for i in 3:
		var spot := Vector3(_rng.randf_range(-28.0, 28.0), 0.0, _rng.randf_range(30.0, 31.2))
		if (side == 0 or side == 2) and absf(spot.x) < 9.0:
			continue
		var size := _rng.randf_range(0.6, 1.3)
		# Not in the Pawn Brokers' doorway.
		if side == PawnBrokers.SIDE and absf(spot.x - (-SHOP_FRONT + SLOT_WIDTH * (PawnBrokers.SLOT + 0.5))) < 2.6:
			continue
		# Nor in front of the sleep pods, where their guard stands.
		if side == SleepPods.SIDE and absf(spot.x - SleepPods.center_x()) < 4.6:
			continue
		# Nor under Arata's shutter.
		if side == ArataDenki.SIDE and absf(spot.x - ArataDenki.center_x()) < 4.6:
			continue
		# Nor where Shimizu keeps his drums and basin.
		if side == NigoriMizu.SIDE and absf(spot.x - NigoriMizu.center_x()) < 4.6:
			continue
		# Nor in among Fude's tiles.
		if NewsShop.covers(side, spot.x, 0.6):
			continue
		# Nor under Fukuda's awning.
		if FukuBuns.covers(side, spot.x):
			continue
		# Nor across the way into Unclaimed Effects.
		if UnclaimedOffice.covers(side, spot.x):
			continue
		# Nor on the mask maker's step.
		if MenYa.covers(side, spot.x):
			continue
		# Nor on the Dag-Mart's mat.
		if DagMart.covers(side, spot.x):
			continue
		# Nor on the flowers outside the Hall of Names.
		if HallOfNames.covers(side, spot.x):
			continue
		# Nor where people wait for Orie Kasuga.
		if KasugaTailor.covers(side, spot.x):
			continue
		# Nor under Tengoku's lights.
		if TengokuParlour.covers(side, spot.x):
			continue
		# Nor where RuneTech's guard stands.
		if RuneTech.covers(side, spot.x):
			continue
		# Nor on the Residents' Association's step.
		if Residents.covers(side, spot.x):
			continue
		# Nor on Sumire's step.
		if SumiBa.covers(side, spot.x):
			continue
		# Nor on the ration depot's queue line.
		if RationDepot.covers(side, spot.x, 0.6):
			continue
		# Morami has its front swept.
		if MoramiPharmacy.keeps_clear(side, spot.x, 1.2):
			continue
		# Nor on the Boozer's step.
		if side == BoozerFront.SIDE and absf(spot.x - BoozerFront.center_x()) < 4.6:
			continue
		if EmploymentCentre.covers(side, spot.x):
			continue
		# Nor on the lift works' step.
		if LiftWorksFront.covers(side, spot.x):
			continue
		MegablockKit.rubbish_pile(root, spot, size, side * 100 + i)
		_clear(side, spot, 1.5)
	for px: float in [-16.0, 0.0, 16.0]:
		if _rng.randf() < 0.35:
			var spot := Vector3(px + _rng.randf_range(-1.0, 1.0), 0.0, PILLAR_Z + 1.3)
			MegablockKit.rubbish_pile(root, spot, 0.7, side * 100 + 50 + int(px))
			_clear(side, spot, 1.0)
	MegablockKit.litter(root, Vector3(0.0, 0.0, 26.0), 12.0, 90, side)
	MegablockKit.litter(root, Vector3(-20.0, 0.0, 27.0), 8.0, 50, side + 10)
	MegablockKit.litter(root, Vector3(22.0, 0.0, 26.0), 8.0, 50, side + 20)
	for i in 6:
		var kind: String = ["dirt", "oil", "dirt", "puddle"][i % 4]
		var size := _rng.randf_range(1.5, 4.0)
		MegablockKit.decal(root, kind, Vector3(_rng.randf_range(-26.0, 26.0), 0.0, _rng.randf_range(21.0, 31.0)), Vector3(size, 0.0, size * _rng.randf_range(0.5, 1.0)), _rng.randf() * 360.0)
	_hook("atmo_dust", side_frame(side) * Vector3(6.0, 4.0, 26.0), {"extents": side_frame(side).basis * Vector3(24.0, 4.0, 6.0)})
	_hook("atmo_drip", side_frame(side) * Vector3(_rng.randf_range(-12.0, 12.0), CEILING - 0.6, 18.3))


## Tags, stencils, leaks and rust streaks on the shop row and pillars.
func _wall_grime(root: Node3D, side: int) -> void:
	var kinds: Array[String] = ["graffiti_1", "graffiti_2", "graffiti_3", "leak", "rust_streak", "stencil_sector", "leak", "graffiti_2"]
	var spots := _tag_spots(side)
	for i in kinds.size():
		var px := -30.0 + i * 8.0 + _rng.randf_range(-2.0, 2.0)
		if (side == 0 or side == 2) and absf(px) < 9.0:
			continue
		var kind := kinds[(i + side * 3) % kinds.size()]
		var tall := kind == "leak" or kind == "rust_streak"
		var size := Vector2(1.2, 3.0) if tall else Vector2(_rng.randf_range(1.6, 2.6), _rng.randf_range(0.9, 1.4))
		var y := 6.0 if tall else _rng.randf_range(0.9, 1.6)
		if MoramiPharmacy.keeps_clear(side, px, 1.4) or RuneTech.covers(side, px, 1.0) or Residents.covers(side, px, 1.0) or (tall and MenYa.covers(side, px)):
			continue
		if LiftWorksFront.covers(side, px, 1.0):
			continue
		# Nor does anything go across Unclaimed Effects' sign.
		if tall and UnclaimedOffice.covers(side, px, 1.0):
			continue
		if DagMart.covers(side, px, 1.0) or (tall and HallOfNames.covers(side, px, 1.0)):
			continue
		if SumiBa.covers(side, px, 1.0):
			continue
		if KasugaTailor.covers(side, px, 1.0):
			continue
		if TengokuParlour.covers(side, px, 1.0):
			continue
		if tall:
			# The Boozer's sign is up there, or Arata's, or Fukuda's.
			if not _behind_sign(side, px, 1.0) and not FukuBuns.covers(side, px, 1.0) and not RationDepot.covers(side, px, 0.6):
				MegablockKit.wall_decal(root, kind, Vector3(px, y, SHOP_FRONT - 0.01), size, 180.0)
			continue
		# Tags go on the nearest bare surface, not across a doorway.
		var best := -1
		for k in spots.size():
			if absf(spots[k].x - px) < (SLOT_WIDTH if best < 0 else absf(spots[best].x - px)):
				best = k
		if best < 0:
			continue
		var spot: Vector3 = spots.pop_at(best)
		MegablockKit.wall_decal(root, kind, spot, Vector2(minf(size.x, TAG_WIDTH), size.y), 180.0)
	for px: float in [-8.0, 8.0]:
		MegablockKit.wall_decal(root, "leak", Vector3(px, 7.0, PILLAR_Z - 0.61), Vector2(1.0, 4.0), 180.0)


## Where a tag can go along a side's shop row, low enough to spray: the steel
## plate over each shop's window, and the wall either side of an alley.
## Doorways, shutters that roll up and the units with real windows are out.
func _tag_spots(side: int) -> Array[Vector3]:
	var spots: Array[Vector3] = []
	for slot in SLOTS:
		var key := Vector2i(side, slot)
		var cx := -SHOP_FRONT + SLOT_WIDTH * (slot + 0.5)
		if (side == 0 or side == 2) and slot in HALL_SLOTS:
			continue
		if UnclaimedOffice.takes_slot(side, slot):
			continue
		if EastStair.takes_slot(side, slot) or PawnBrokers.takes_slot(side, slot) or SleepPods.takes_slot(side, slot) or ArataDenki.takes_slot(side, slot) or FukuBuns.takes_slot(side, slot) or NigoriMizu.takes_slot(side, slot) or RuneTech.takes_slot(side, slot) or Residents.takes_slot(side, slot) or MenYa.takes_slot(side, slot) or BoozerFront.takes_slot(side, slot) or MoramiPharmacy.takes_slot(side, slot) or TengokuParlour.takes_slot(side, slot) or EmploymentCentre.covers(side, cx):
			continue
		if LiftWorksFront.takes_slot(side, slot):
			continue
		if SumiBa.takes_slot(side, slot):
			continue
		if KasugaTailor.takes_slot(side, slot):
			continue
		if RationDepot.takes_slot(side, slot):
			continue
		if DagMart.takes_slot(side, slot):
			continue
		if NewsShop.takes_slot(side, slot) or HallOfNames.takes_slot(side, slot):
			continue
		if key in ALLEY_SLOTS:
			var out := (BackOfHouse.ALLEY_HALF + SLOT_WIDTH / 2.0) / 2.0
			# The thug's alley has its own tag on the left (BackOfHouse.mark_turf).
			if key != THUG_ALLEY:
				spots.append(Vector3(cx - out, 1.4, SHOP_FRONT - 0.005))
			spots.append(Vector3(cx + out, 1.4, SHOP_FRONT - 0.005))
		elif not FRONT_STYLES.get(key, "plain") in ["boarded", "caged", "burnt"]:
			# Under the rusted strip across the middle of the plate.
			spots.append(Vector3(cx + Shop.WINDOW.get_center().x, 1.4, SHOP_FRONT - Shop.PLATE_DEPTH - 0.002))
	return spots


## True if a tall shop sign (the Boozer's, Nigori Mizu's, Arata Denki's) covers the wall at
## `px` along a side, or comes within `margin` metres of it.
func _behind_sign(side: int, px: float, margin: float) -> bool:
	if side == BoozerFront.SIDE and absf(px - BoozerFront.center_x()) < SLOT_WIDTH / 2.0 + margin:
		return true
	if NewsShop.covers(side, px, margin):
		return true
	if side == NigoriMizu.SIDE and absf(px - NigoriMizu.center_x()) < SLOT_WIDTH / 2.0 + margin:
		return true
	return side == ArataDenki.SIDE and absf(px - ArataDenki.center_x()) < SLOT_WIDTH / 2.0 + margin


func _posters(root: Node3D, side: int) -> void:
	var batch := MeshBatch.new()
	var paper: Array[Color] = [Color(0.6, 0.55, 0.45), Color(0.55, 0.2, 0.15), Color(0.25, 0.3, 0.4), Color(0.7, 0.65, 0.3)]
	var face := Basis(Vector3.UP, PI)
	for i in 10:
		var px := _rng.randf_range(-30.0, 30.0)
		if (side == 0 or side == 2) and absf(px) < 9.0:
			continue
		var size := Vector2(_rng.randf_range(0.6, 1.0), _rng.randf_range(0.8, 1.3))
		# The Boozer's sign is up there, or Arata's.
		if _behind_sign(side, px, 0.5):
			continue
		var tilt := Basis(Vector3.BACK, _rng.randf_range(-0.08, 0.08))
		var sheet := MegablockKit.flat(paper[_rng.randi() % paper.size()], 0.95)
		var place := Transform3D(face * tilt, Vector3(px, _rng.randf_range(4.2, 6.5), SHOP_FRONT - 0.02))
		if DagMart.covers(side, px, 0.5):
			continue
		if MoramiPharmacy.keeps_clear(side, px) or FukuBuns.covers(side, px, 0.5) or RuneTech.covers(side, px, 0.5) or TengokuParlour.covers(side, px, 0.5) or Residents.covers(side, px, 0.5) or MenYa.covers(side, px, 0.5):
			continue
		if LiftWorksFront.covers(side, px, 0.5):
			continue
		if UnclaimedOffice.covers(side, px, 0.5):
			continue
		if HallOfNames.covers(side, px, 0.6):
			continue
		if SumiBa.covers(side, px, 0.5):
			continue
		if KasugaTailor.covers(side, px, 0.5):
			continue
		if RationDepot.covers(side, px, 0.5):
			continue
		batch.quad(sheet, size, place)
		batch.mark_art("poster", sheet, size, place)
	batch.build(root, "Posters", false)


# --- Gate hall and lift lobby ---------------------------------------------

## The south hall: a tall passage to the sealed transit gate, with a gang
## barricade across it. The player starts here.
func _build_gate_hall() -> void:
	var root := _hall_shell(0, "GateHall")
	var batch := MeshBatch.new()
	var steel := MegablockKit.metal_panel(Color(0.38, 0.38, 0.36))
	var hazard := MegablockKit.hazard_stripes()
	# The frame round the blast doors, which are TransitGate's.
	batch.box(steel, Vector3(14.0, 1.2, 1.0), Transform3D(Basis.IDENTITY, Vector3(0.0, 8.6, OUTER - 0.5)))
	for side: float in [-1.0, 1.0]:
		batch.box(steel, Vector3(1.0, 9.2, 1.0), Transform3D(Basis.IDENTITY, Vector3(side * 6.5, 4.6, OUTER - 0.5)))
		batch.box(hazard, Vector3(0.5, 0.6, 0.05), Transform3D(Basis.IDENTITY, Vector3(side * 6.5, 1.4, OUTER - 1.02)), false)
	batch.build(root, "BlastDoorFrame")
	var gate := TransitGate.new()
	gate.name = "TransitGate"
	add_child(gate)
	for side: float in [-1.0, 1.0]:
		var beacon_pos := Vector3(side * 6.5, 9.4, OUTER - 1.1)
		var batch_b := MeshBatch.new()
		batch_b.cylinder(MegablockKit.glow(Color(1.0, 0.15, 0.05), 3.0), 0.18, 0.3, Transform3D(Basis.IDENTITY, beacon_pos), true)
		batch_b.build(root, "Beacon", false)
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.2, 0.1)
		light.light_energy = 1.4
		light.omni_range = 8.0
		light.position = beacon_pos + Vector3(0.0, -0.4, -0.5)
		root.add_child(PracticalLight.make(light, PracticalLight.Kind.STEADY))
		_hook("atmo_beacon", beacon_pos, {"color": Color(1.0, 0.15, 0.05)})

	# The barricade: sheets, drums and crates across the inner end, with a gap.
	for side: float in [-1.0, 1.0]:
		var bx := side * 4.6
		var sheets := MeshBatch.new()
		sheets.box(MegablockKit.rusted_metal(), Vector3(5.0, 1.8, 0.08), Transform3D(Basis.from_euler(Vector3(-0.12, side * 0.1, side * 0.04)), Vector3(bx, 0.9, 34.6)))
		sheets.box(MegablockKit.metal_panel(Color(0.35, 0.4, 0.35)), Vector3(2.4, 1.4, 0.08), Transform3D(Basis.from_euler(Vector3(-0.2, side * -0.2, 0.0)), Vector3(bx + side * 0.8, 0.7, 34.2)), false)
		sheets.build(root, "Barricade")
		MegablockKit.barrel(root, Vector3(bx - side * 1.6, 0.0, 35.4), side * 30.0)
		MegablockKit.barrel(root, Vector3(bx + side * 1.4, 0.0, 35.6), side * -70.0)
		MegablockKit.crate(root, Vector3(bx, 0.0, 36.0), side * 12.0)
	_build_gate_colonnade(root)
	# Sized to fit the wall between two of the colonnade's pillars.
	MegablockKit.neon_sign(root, Vector3(-7.7, 3.2, 39.5), "KINGS TURF", Color(0.9, 0.15, 0.1), 90.0, 1.25)
	burn_barrel(root, Vector3(3.6, 0.0, 37.8))
	MegablockKit.rubbish_pile(root, Vector3(6.4, 0.0, 41.5), 1.3, 7)
	MegablockKit.rubbish_pile(root, Vector3(-6.2, 0.0, 42.0), 1.0, 8)
	MegablockKit.litter(root, Vector3(0.0, 0.0, 39.0), 6.0, 60, 77)
	MegablockKit.decal(root, "scorch", Vector3(3.6, 0.0, 37.8), Vector3(2.5, 0.0, 2.5))
	_hook("atmo_dust", Vector3(0.0, 4.0, 38.0), {"extents": Vector3(7.0, 4.0, 5.5)})
	_hook("atmo_drip", Vector3(-5.0, CEILING - 0.1, 40.0))
	_clear(0, Vector3(0.0, 0.0, 38.0), 8.5)


## Heavy pillars down both sides of the gate hall, with holographic
## adverts projected on the walls between them and a Krylaton crystal
## turning over the blast doors.
func _build_gate_colonnade(root: Node3D) -> void:
	var batch := MeshBatch.new()
	var concrete := MegablockKit.concrete()
	var steel := MegablockKit.metal_panel(Color(0.4, 0.4, 0.38))
	var hazard := MegablockKit.hazard_stripes()
	var pillar_zs: Array[float] = [33.2, 37.4, 41.6]
	for x: float in [-7.1, 7.45]:
		for z in pillar_zs:
			var at := Vector3(x, 0.0, z)
			batch.box(concrete, Vector3(1.0, CEILING, 1.0), Transform3D(Basis.IDENTITY, at + Vector3(0.0, CEILING / 2.0, 0.0)))
			batch.box(steel, Vector3(1.4, 0.6, 1.4), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 0.3, 0.0)), false)
			batch.box(hazard, Vector3(1.06, 0.8, 1.06), Transform3D(Basis.IDENTITY, at + Vector3(0.0, 1.0, 0.0)), false)
			batch.box(steel, Vector3(1.5, 0.5, 1.5), Transform3D(Basis.IDENTITY, at + Vector3(0.0, CEILING - 2.0, 0.0)), false)
			batch.box(concrete, Vector3(1.3, 0.25, 1.3), Transform3D(Basis.IDENTITY, at + Vector3(0.0, CEILING - 2.4, 0.0)), false)
			# A strip of light up the inner face of each pillar.
			var inner := -signf(x) * 0.51
			batch.box(MegablockKit.glow(Color(0.35, 0.85, 1.0), 2.0), Vector3(0.02, 5.0, 0.08), Transform3D(Basis.IDENTITY, at + Vector3(inner, 4.6, 0.0)), false)
		# A beam along the tops of the pillars.
		batch.box(steel, Vector3(0.8, 0.6, 9.4), Transform3D(Basis.IDENTITY, Vector3(x, CEILING - 1.5, 37.4)), false)
	# Projector rigs above each advert.
	var ads: Array = [
		[-7.7, 35.3, 90.0, "KRYLATON CONSOLIDATED", "POWERING THE STARS", Color(0.3, 0.85, 1.0)],
		[-7.7, 39.5, 90.0, "VOSS AUGMETICS", "BE MORE THAN FLESH", Color(1.0, 0.3, 0.8)],
		[8.0, 35.3, -90.0, "SYNTH-RATION", "NOW 12% PROTEIN", Color(0.5, 1.0, 0.4)],
		[8.0, 39.5, -90.0, "SECTOR 14 MILITIA", "SERVE. EAT. LIVE.", Color(1.0, 0.65, 0.2)],
	]
	for ad: Array in ads:
		var facing := Basis(Vector3.UP, deg_to_rad(ad[2]))
		var wall := Vector3(ad[0], 6.2, ad[1])
		batch.box(steel, Vector3(0.6, 0.15, 0.3), Transform3D(facing, wall + facing * Vector3(0.0, 1.6, 0.4)), false)
		batch.box(MegablockKit.glow(ad[5], 3.0), Vector3(0.3, 0.05, 0.1), Transform3D(facing, wall + facing * Vector3(0.0, 1.52, 0.5)), false)
		_holo_advert(root, Transform3D(facing, wall + facing * Vector3(0.0, 0.0, 0.25)), ad[3], ad[4], ad[5])
	batch.build(root, "Colonnade")
	# The crystal: an octahedron of light, turning slowly over the doors.
	var spinner := KitSpinner.new()
	spinner.name = "HoloCrystal"
	spinner.position = Vector3(0.0, 8.0, OUTER - 2.0)
	# KitSpinner turns about its local Z, so tip it up to turn about the
	# vertical, and tip the crystal back upright inside it.
	spinner.rotation_degrees.x = 90.0
	spinner.turns_per_second = 0.12
	root.add_child(spinner)
	var crystal := MeshInstance3D.new()
	var shape := SphereMesh.new()
	shape.radius = 0.7
	shape.height = 2.4
	shape.radial_segments = 4
	shape.rings = 2
	shape.material = MegablockKit.holo_material(Color(0.3, 0.85, 1.0), 0.7)
	crystal.mesh = shape
	crystal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crystal.rotation_degrees.x = -90.0
	spinner.add_child(crystal)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.3, 0.8, 1.0)
	glow.light_energy = 1.2
	glow.omni_range = 9.0
	glow.position = Vector3(0.0, 7.0, OUTER - 3.0)
	root.add_child(PracticalLight.make(glow, PracticalLight.Kind.NEON))


## A projected advert: a flat sheet of hologram light with two lines of text
## and a frame of brighter edges. `xform` faces the viewer along +Z.
func _holo_advert(root: Node3D, xform: Transform3D, headline: String, strapline: String, color: Color) -> void:
	var node := Node3D.new()
	node.name = "HoloAdvert"
	node.transform = xform
	root.add_child(node, true)
	var size := Vector2(3.2, 1.8)
	var batch := MeshBatch.new()
	var sheet := MegablockKit.holo_material(color, 0.35).duplicate() as ShaderMaterial
	sheet.set_shader_parameter("flat_fill", 1.0)
	batch.quad(sheet, size, Transform3D.IDENTITY, Color.WHITE, true)
	var edge := MegablockKit.holo_material(color, 1.2)
	for y: float in [-1.0, 1.0]:
		batch.box(edge, Vector3(size.x, 0.03, 0.01), Transform3D(Basis.IDENTITY, Vector3(0.0, y * size.y / 2.0, 0.0)), false)
	for x: float in [-1.0, 1.0]:
		batch.box(edge, Vector3(0.03, size.y, 0.01), Transform3D(Basis.IDENTITY, Vector3(x * size.x / 2.0, 0.0, 0.0)), false)
	batch.build(node, "Projection", false)
	for line: Array in [[headline, 0.25, 0.0042], [strapline, -0.4, 0.0026]]:
		var label := Label3D.new()
		label.text = line[0]
		label.font_size = 96
		# Never wider than the sheet it's projected on.
		var wide := ThemeDB.fallback_font.get_string_size(line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x
		label.pixel_size = minf(line[2], (size.x - 0.3) / wide)
		label.outline_size = 0
		label.modulate = Color(color.r * 1.8, color.g * 1.8, color.b * 1.8, 0.9)
		label.position = Vector3(0.0, line[1], 0.02)
		node.add_child(label)


## The north hall: lifts up into the hab floors, all dead, and a chained
## stair door.
func _build_lift_lobby() -> void:
	var root := _hall_shell(2, "LiftLobby")
	var batch := MeshBatch.new()
	# Stair door with a chain across it.
	batch.box(MegablockKit.rusted_metal(), Vector3(0.1, 2.3, 1.3), Transform3D(Basis.IDENTITY, Vector3(-7.65, 1.15, 38.0)))
	batch.rod(MegablockKit.flat(Color(0.3, 0.28, 0.25), 0.5, 0.8), 0.03, Vector3(-7.55, 1.4, 37.4), Vector3(-7.55, 1.0, 38.6))
	batch.build(root, "Lifts")
	# The three lifts' doors, and what works them (LiftCallPanel).
	for i in 3:
		add_child(LiftFront.make(i + 1, 0))
	# A caged lamp that's still on, over Lift 2, so they can be found.
	GrimeKit.cage_lamp(root, Vector3(0.0, 4.5, OUTER - 1.6))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.76, 0.46)
	lamp.light_energy = 2.4
	lamp.omni_range = 9.0
	lamp.position = Vector3(0.0, 3.9, OUTER - 2.6)
	root.add_child(lamp)
	var tube := OmniLight3D.new()
	tube.light_color = Color(0.7, 0.85, 0.9)
	tube.light_energy = 1.2
	tube.omni_range = 10.0
	tube.position = Vector3(0.0, 6.0, 40.0)
	root.add_child(PracticalLight.make(tube, PracticalLight.Kind.FLUORESCENT))
	var frame := side_frame(2)
	_hook("atmo_hum", frame * Vector3(4.5, 3.0, OUTER - 1.0))
	_hook("atmo_dust", frame * Vector3(0.0, 4.0, 38.0), {"extents": Vector3(7.0, 4.0, 5.5)})
	MegablockKit.rubbish_pile(root, Vector3(5.5, 0.0, 41.8), 1.4, 31)
	MegablockKit.litter(root, Vector3(0.0, 0.0, 38.0), 6.0, 50, 32)
	MegablockKit.decal(root, "puddle", Vector3(-2.0, 0.0, 37.0), Vector3(3.0, 0.0, 2.0), 20.0)
	_hook("atmo_drip", frame * Vector3(-2.0, CEILING - 0.1, 37.0))


## Side walls and a header over the opening, shared by both halls.
func _hall_shell(side: int, node_name: String) -> Node3D:
	var root := Node3D.new()
	root.name = node_name
	root.transform = side_frame(side)
	add_child(root)
	var batch := MeshBatch.new()
	var concrete := MegablockKit.concrete()
	var depth := OUTER - SHOP_FRONT
	batch.box(concrete, Vector3(0.3, CEILING, depth), Transform3D(Basis.IDENTITY, Vector3(-7.85, CEILING / 2.0, SHOP_FRONT + depth / 2.0)))
	# The shop next door only reaches the corridor; close the hall off behind it.
	var behind := OUTER - (BackOfHouse.CORRIDOR_START - Shop.BACK_WALL)
	batch.box(concrete, Vector3(0.3, CEILING, behind), Transform3D(Basis.IDENTITY, Vector3(8.15, CEILING / 2.0, OUTER - behind / 2.0)))
	batch.box(concrete, Vector3(16.0, 2.8, 0.6), Transform3D(Basis.IDENTITY, Vector3(0.0, CEILING - 1.4, SHOP_FRONT + 0.3)), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(16.0, 0.3, 0.64), Transform3D(Basis.IDENTITY, Vector3(0.0, CEILING - 2.8, SHOP_FRONT + 0.3)), false)
	for wx: float in [-7.7, 7.7]:
		batch.box(MegablockKit.metal_panel(Color(0.45, 0.45, 0.42)), Vector3(0.05, 1.2, depth - 1.0), Transform3D(Basis.IDENTITY, Vector3(wx, 0.6, SHOP_FRONT + depth / 2.0)), false)
	batch.build(root, "Shell")
	return root


# --- Atrium floor ----------------------------------------------------------

## The founders' memorial: a dry fountain basin round the plinth where
## their statue stood. A projector there now throws up a holographic tree.
func _build_memorial() -> void:
	var root := Node3D.new()
	root.name = "Memorial"
	_props.add_child(root)
	var batch := MeshBatch.new()
	var stone := MegablockKit.concrete()
	var dark := MegablockKit.metal_panel(Color(0.32, 0.3, 0.26))
	const SEGMENTS := 16
	for i in SEGMENTS:
		var a := TAU * (i + 0.5) / SEGMENTS
		var length := TAU * FOUNTAIN_RADIUS / SEGMENTS + 0.12
		var xform := Transform3D(Basis(Vector3.UP, -a + PI / 2.0), Vector3(cos(a), 0.0, sin(a)) * FOUNTAIN_RADIUS + Vector3(0.0, 0.4, 0.0))
		batch.box(stone, Vector3(length, 0.8, 0.6), xform)
		batch.box(dark, Vector3(length, 0.08, 0.7), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.44, 0.0)), false)
	batch.cylinder(MegablockKit.flat(Color(0.08, 0.075, 0.07), 0.7), FOUNTAIN_RADIUS - 0.3, 0.04, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.02, 0.0)), true)
	# Where the founders' statue stood, a projector now throws up a tree.
	batch.cylinder(stone, 1.6, 0.9, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.45, 0.0)), true, true)
	batch.cylinder(dark, 1.75, 0.12, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.96, 0.0)), true)
	batch.cylinder(MegablockKit.glow(Color(0.35, 1.0, 0.65), 3.0), 0.9, 0.04, Transform3D(Basis.IDENTITY, Vector3(0.0, 1.03, 0.0)), true)
	for k in 6:
		var a := TAU * k / 6.0
		batch.box(MegablockKit.metal_panel(Color(0.3, 0.3, 0.3)), Vector3(0.25, 0.18, 0.25), Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a) * 1.3, 1.1, sin(a) * 1.3)), false)
		batch.box(MegablockKit.glow(Color(0.35, 1.0, 0.65), 2.0), Vector3(0.08, 0.05, 0.08), Transform3D(Basis.IDENTITY, Vector3(cos(a) * 1.3, 1.21, sin(a) * 1.3)), false)
	batch.build(root, "Fountain")
	var tree := HoloTree.new()
	tree.name = "HoloTree"
	tree.position.y = 1.05
	tree.height = 9.0
	root.add_child(tree)
	MegablockKit.rubbish_pile(root, Vector3(-2.5, 0.0, 3.0), 1.4, 401)
	MegablockKit.rubbish_pile(root, Vector3(3.0, 0.0, -3.2), 1.1, 402)
	MegablockKit.litter(root, Vector3.ZERO, FOUNTAIN_RADIUS - 0.5, 80, 403)
	_keep_clear.append(Rect2(-FOUNTAIN_RADIUS - 1.0, -FOUNTAIN_RADIUS - 1.0, FOUNTAIN_RADIUS * 2.0 + 2.0, FOUNTAIN_RADIUS * 2.0 + 2.0))


## Ozzo's noodle stall (NoodleStall), and café tables out in front of it.
func _build_noodle_stall(pos: Vector3) -> void:
	var stall := NoodleStall.new()
	stall.name = "NoodleStall"
	stall.position = pos
	_props.add_child(stall)
	_hook("atmo_steam_vent", pos + Vector3(0.0, 1.3, -0.95), {"direction": Vector3.UP, "strength": 0.35})
	# The clutter from here on was laid out by eye with the dice as they stood
	# here; keep them there, whatever the stall is built of.
	_rng.state = -4098389055684032070
	# Tables out front, worn and patched.
	var tables: Array[Vector3] = [Vector3(-2.4, 0.0, 3.4), Vector3(0.6, 0.0, 3.9), Vector3(3.2, 0.0, 2.8)]
	for i in tables.size():
		_cafe_table(stall, tables[i], i)
	_clear_world(pos + Vector3(0.0, 0.0, 1.5), 4.5)


## A pedestal café table with mismatched chairs: plastic garden chairs and a
## workshop stool, one chair knocked over.
func _cafe_table(parent: Node3D, pos: Vector3, index: int) -> void:
	var tops: Array[Color] = [Color(0.55, 0.52, 0.45), Color(0.2, 0.33, 0.38), Color(0.5, 0.2, 0.15)]
	FurnitureKit.round_table(parent, pos, tops[index % tops.size()], 0.5)
	for c in 3:
		var a := TAU * c / 3.0 + _rng.randf_range(-0.3, 0.3) + index
		var at := pos + Vector3(cos(a), 0.0, sin(a)) * 0.85
		# Facing the table: the scans face +Z.
		var facing := rad_to_deg(atan2(-cos(a), -sin(a))) + _rng.randf_range(-20.0, 20.0)
		if c == (index + 1) % 3:
			var fallen := GrimeKit.model(parent, "plastic_monobloc_chair_01", at + Vector3(0.0, 0.43, 0.0), facing)
			if fallen:
				fallen.rotation_degrees.x = -90.0 + _rng.randf_range(-6.0, 6.0)
		elif c == 2:
			GrimeKit.model(parent, "metal_stool_02", at, facing)
			NpcNavigation.block(parent, at, 0.3)
		else:
			GrimeKit.model(parent, "plastic_monobloc_chair_01", at, facing)
	MegablockKit.litter(parent, pos, 1.3, 10, 820 + index)


## Worn benches round the memorial, backs to the tree: split seats, a missing
## slat or two, and a torn bedroll on one where someone sleeps.
func _build_benches() -> void:
	var batch := MeshBatch.new()
	var frame := MegablockKit.metal_panel(Color(0.32, 0.32, 0.3))
	var slat := MegablockKit.rusted_metal()
	var cloth := MegablockKit.flat(Color(0.3, 0.28, 0.22), 0.95)
	var angles: Array[float] = [20.0, 100.0, 160.0, 205.0, 330.0]
	for i in angles.size():
		var a := deg_to_rad(angles[i])
		var r := FOUNTAIN_RADIUS + 2.6
		var pos := Vector3(cos(a) * r, 0.0, sin(a) * r)
		# Local -Z faces out, away from the tree.
		var xform := Transform3D(Basis(Vector3.UP, -a - PI / 2.0), pos)
		for x: float in [-1.0, 1.0]:
			batch.box(frame, Vector3(0.08, 0.45, 0.5), xform * Transform3D(Basis.IDENTITY, Vector3(x * 0.95, 0.225, 0.0)), false)
			batch.box(frame, Vector3(0.08, 0.9, 0.06), xform * Transform3D(Basis(Vector3.RIGHT, 0.15), Vector3(x * 0.95, 0.7, 0.25)), false)
		for k in 4:
			if (i + k) % 5 == 3:
				continue  # Slat missing.
			var sag := Basis(Vector3.FORWARD, 0.05) if (i + k) % 4 == 1 else Basis.IDENTITY
			batch.box(slat, Vector3(2.1, 0.04, 0.1), xform * Transform3D(sag, Vector3(0.0, 0.47, -0.18 + k * 0.12)), false)
		for k in 3:
			if (i * 2 + k) % 4 == 0:
				continue
			batch.box(slat, Vector3(2.1, 0.1, 0.03), xform * Transform3D(Basis(Vector3.RIGHT, 0.15), Vector3(0.0, 0.7 + k * 0.17, 0.29)), false)
		batch.add_solid(Vector3(2.1, 0.5, 0.6), xform * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.25, 0.0)))
		if i == 2:
			# A torn bedroll and a bundle of rags.
			batch.box(cloth, Vector3(1.8, 0.1, 0.45), xform * Transform3D(Basis(Vector3.FORWARD, 0.04), Vector3(-0.05, 0.54, 0.0)), false)
			batch.box(MegablockKit.flat(Color(0.25, 0.2, 0.18), 0.95), Vector3(0.4, 0.22, 0.35), xform * Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.75, 0.68, 0.0)), false)
		_clear_world(pos, 1.6)
	batch.build(_props, "Benches")


func _build_atrium_clutter() -> void:
	# Burn barrels where people gather.
	for spot: Vector3 in [Vector3(-11.0, 0.0, 9.5), Vector3(12.5, 0.0, -10.0), Vector3(-12.0, 0.0, -13.0)]:
		burn_barrel(_props, spot)
	# A row of market stalls on the west side, mostly abandoned.
	for i in 3:
		_stall(Vector3(-14.5, 0.0, -6.0 + i * 5.0), i)
	# A cargo hauler that dropped dead and got stripped.
	_hauler(Vector3(10.0, 0.0, 9.0), -35.0)
	# Crates stacked by the east concourse.
	for c: Array in [[Vector3(14.0, 0.0, -2.0), 10.0], [Vector3(15.3, 0.0, -1.5), -5.0], [Vector3(14.6, 1.0, -1.8), 30.0], [Vector3(13.6, 0.0, -3.4), 45.0]]:
		MegablockKit.crate(_props, c[0], c[1])
	# Where they get carried to (the "haul" spots), by the west planter.
	for c: Array in [[Vector3(-13.75, 0.0, 6.1), 6.0], [Vector3(-13.8, 0.0, 7.3), -11.0]]:
		MegablockKit.crate(_props, c[0], c[1])
	_clear(1, Vector3(-1.8, 0.0, 14.5), 2.5)
	# Things that have fallen down the shaft.
	var debris := MeshBatch.new()
	for i in 14:
		var size := Vector3(_rng.randf_range(0.3, 1.2), _rng.randf_range(0.15, 0.5), _rng.randf_range(0.3, 1.0))
		var spot := Vector3(_rng.randf_range(-16.0, 16.0), size.y / 2.0, _rng.randf_range(-16.0, 16.0))
		if Vector2(spot.x, spot.z).length() < FOUNTAIN_RADIUS + 1.0 or not _is_clear(spot):
			continue
		debris.box(MegablockKit.concrete(), size, Transform3D(Basis.from_euler(Vector3(_rng.randf_range(-0.2, 0.2), _rng.randf() * TAU, _rng.randf_range(-0.2, 0.2))), spot), size.x > 0.8)
	# A length of gallery railing, bent where it hit the floor.
	var steel := MegablockKit.metal_panel(Color(0.4, 0.38, 0.35))
	debris.rod(steel, 0.05, Vector3(4.0, 0.08, -12.0), Vector3(6.5, 0.1, -13.2))
	debris.rod(steel, 0.05, Vector3(6.5, 0.1, -13.2), Vector3(7.4, 0.7, -14.5))
	for k in 4:
		var p := Vector3(4.0, 0.08, -12.0).lerp(Vector3(6.5, 0.1, -13.2), k / 3.0)
		debris.rod(steel, 0.03, p, p + Vector3(0.2, 0.9, 0.5))
	debris.build(_props, "FallenDebris")
	for i in 7:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(FOUNTAIN_RADIUS + 2.0, 15.0)
		var spot := Vector3(cos(a) * r, 0.0, sin(a) * r)
		if not _is_clear(spot):
			continue
		MegablockKit.rubbish_pile(_props, spot, _rng.randf_range(0.5, 1.2), 500 + i)
	for i in 4:
		MegablockKit.litter(_props, Vector3(_rng.randf_range(-10.0, 10.0), 0.0, _rng.randf_range(-10.0, 10.0)), 7.0, 70, 600 + i)
	for i in 14:
		var kind: String = ["dirt", "oil", "puddle", "dirt", "scorch"][i % 5]
		var size := _rng.randf_range(1.5, 5.0)
		MegablockKit.decal(_props, kind, Vector3(_rng.randf_range(-16.0, 16.0), 0.0, _rng.randf_range(-16.0, 16.0)), Vector3(size, 0.0, size * _rng.randf_range(0.5, 1.0)), _rng.randf() * 360.0)
	# Drain grates.
	var grates := MeshBatch.new()
	for spot: Vector3 in [Vector3(-9.0, 0.0, 0.0), Vector3(9.0, 0.0, 0.0), Vector3(0.0, 0.0, -9.0), Vector3(0.0, 0.0, 9.0)]:
		grates.box(MegablockKit.flat(Color(0.02, 0.02, 0.02)), Vector3(1.2, 0.01, 1.2), Transform3D(Basis.IDENTITY, spot + Vector3(0.0, 0.005, 0.0)), false)
		grates.box(MegablockKit.floor_grate(), Vector3(1.3, 0.02, 1.3), Transform3D(Basis.IDENTITY, spot + Vector3(0.0, 0.012, 0.0)), false)
		_hook("atmo_steam_vent", spot, {"direction": Vector3.UP, "strength": 0.7})
	grates.build(_props, "Drains")


## A burn barrel from the kit with real flames in it (see BarrelFire).
func burn_barrel(parent: Node3D, pos: Vector3) -> void:
	var barrel := GrimeKit.burn_barrel(parent, pos)
	barrel.name = "BurnBarrel"
	var top := GrimeKit.bounds_of(barrel.get_child(0) as Node3D).end.y
	var fire := BarrelFire.new()
	fire.position.y = top - 0.05
	barrel.add_child(fire)
	var world_pos := to_local(parent.to_global(pos))
	_clear_world(world_pos, 1.5)


func _stall(pos: Vector3, index: int) -> void:
	var root := Node3D.new()
	root.name = "Stall"
	root.position = pos
	root.rotation_degrees.y = 90.0 + _rng.randf_range(-6.0, 6.0)
	_props.add_child(root)
	var batch := MeshBatch.new()
	var pole := MegablockKit.metal_panel(Color(0.35, 0.35, 0.33))
	for x: float in [-1.6, 1.6]:
		for z: float in [-0.9, 0.9]:
			batch.box(pole, Vector3(0.08, 2.4 if z < 0.0 else 2.1, 0.08), Transform3D(Basis.IDENTITY, Vector3(x, 1.2 if z < 0.0 else 1.05, z)), false)
	var tarps: Array[Color] = [Color(0.35, 0.4, 0.3), Color(0.45, 0.2, 0.15), Color(0.25, 0.3, 0.4)]
	var tarp := MegablockKit.flat(tarps[index % tarps.size()], 0.95)
	batch.quad(tarp, Vector2(3.6, 2.1), Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 + 0.15), Vector3(0.0, 2.3, 0.0)), Color.WHITE, true)
	batch.box(MegablockKit.metal_panel(Color(0.4, 0.36, 0.3)), Vector3(3.2, 0.9, 0.8), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.45, 0.6)))
	batch.build(root, "Frame")
	if index != 1:
		MegablockKit.crate(root, Vector3(-1.0, 0.0, -0.4), 8.0, "plastic")
		MegablockKit.crate(root, Vector3(1.1, 0.0, -0.5), -15.0, "cardboard")
	else:
		# This one's lamp still works.
		var light := OmniLight3D.new()
		light.light_color = Color(0.9, 0.95, 0.7)
		light.light_energy = 0.9
		light.omni_range = 5.0
		light.position = Vector3(0.0, 2.0, 0.0)
		root.add_child(PracticalLight.make(light, PracticalLight.Kind.FLUORESCENT))
	MegablockKit.litter(root, Vector3(0.0, 0.0, 1.2), 1.5, 15, 700 + index)
	_clear_world(pos, 2.5)


func _hauler(pos: Vector3, heading: float) -> void:
	var root := Node3D.new()
	root.name = "CargoHauler"
	root.position = pos
	root.rotation_degrees = Vector3(0.0, heading, 3.0)
	_props.add_child(root)
	var batch := MeshBatch.new()
	var paint := MegablockKit.metal_panel(Color(0.55, 0.45, 0.2))
	var dark := MegablockKit.metal_panel(Color(0.2, 0.2, 0.2))
	batch.box(paint, Vector3(2.2, 1.2, 4.8), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.9, 0.0)))
	batch.box(paint, Vector3(2.0, 1.0, 1.6), Transform3D(Basis.IDENTITY, Vector3(0.0, 2.0, 1.4)), false)
	batch.box(MegablockKit.flat(Color(0.05, 0.06, 0.07), 0.2, 0.3), Vector3(1.8, 0.6, 0.05), Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0.0, 2.1, 2.2)), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(2.24, 0.3, 4.84), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.45, 0.0)), false)
	# Repulsor pods, one torn off and lying beside it.
	for p: Vector3 in [Vector3(-1.2, 0.35, 1.6), Vector3(1.2, 0.35, 1.6), Vector3(-1.2, 0.35, -1.6)]:
		batch.cylinder(dark, 0.4, 0.5, Transform3D(Basis(Vector3.BACK, PI / 2.0), p), true)
	batch.cylinder(dark, 0.4, 0.5, Transform3D(Basis.from_euler(Vector3(0.4, 0.0, PI / 2.0)), Vector3(2.4, 0.35, -2.8)), true)
	# Cargo bed, stripped, a tarp hanging off the back.
	batch.box(dark, Vector3(2.2, 0.5, 0.1), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.75, -2.35)), false)
	batch.quad(MegablockKit.flat(Color(0.3, 0.33, 0.28)), Vector2(1.8, 1.4), Transform3D(Basis(Vector3.RIGHT, 0.15) * Basis(Vector3.UP, PI), Vector3(0.0, 1.0, -2.45)), Color.WHITE, true)
	batch.build(root, "Hauler")
	_clear_world(pos, 3.5)


# --- East stair -------------------------------------------------------------

## The stair hall in the east shop row, up to the mezzanine landing (the
## Wesland Working Terminus door) and on to the first-floor gallery.
func _build_east_stair() -> void:
	var stair := EastStair.new()
	stair.name = "EastStair"
	add_child(stair)


## The Kronos Kings' barricaded stair up to Floor 2, across the atrium from
## the east stair's way out onto the first-floor gallery (KingsStair).
func _build_kings_stair() -> void:
	var stair := KingsStair.new()
	stair.name = "KingsStair"
	add_child(stair)
	var fronts := FloorTwoFronts.new()
	fronts.name = "FloorTwoFronts"
	add_child(fronts)
	var signs := FloorTwoSigns.new()
	signs.name = "FloorTwoSigns"
	add_child(signs)


# --- Hooks ------------------------------------------------------------------

func _add_atmosphere_hooks() -> void:
	_hook("atmo_dust", Vector3(0.0, 8.0, 0.0), {"extents": Vector3(ATRIUM_HALF, 8.0, ATRIUM_HALF)})
	_hook("atmo_falling_debris", Vector3(0.0, ATRIUM_HEIGHT - 20.0, 0.0), {"extents": Vector3(ATRIUM_HALF - 2.0, 10.0, ATRIUM_HALF - 2.0)})
	for y: float in [40.0, 95.0, 150.0]:
		_hook("atmo_crowd", Vector3(_rng.randf_range(-8.0, 8.0), y, _rng.randf_range(-8.0, 8.0)), {"strength": 1.0 - y / 300.0})
	_hook("atmo_hum", Vector3(0.0, 30.0, 0.0), {"strength": 0.6})


## Adds a Marker3D in an atmosphere group at a level-space position.
func add_hook(group: String, pos: Vector3, metas := {}) -> Marker3D:
	return _hook(group, pos, metas)


## Adds a Marker3D in an atmosphere group at a world position, with metas.
func _hook(group: String, pos: Vector3, metas := {}) -> Marker3D:
	var marker := Marker3D.new()
	marker.name = group.trim_prefix("atmo_").to_pascal_case()
	marker.position = pos
	for key: String in metas:
		marker.set_meta(key, metas[key])
	marker.add_to_group(group)
	_hooks.add_child(marker, true)
	return marker


func _clear(side: int, local_pos: Vector3, radius: float) -> void:
	_clear_world(side_frame(side) * local_pos, radius)


func _clear_world(pos: Vector3, radius: float) -> void:
	_keep_clear.append(Rect2(pos.x - radius, pos.z - radius, radius * 2.0, radius * 2.0))


func _is_clear(pos: Vector3) -> bool:
	for rect in _keep_clear:
		if rect.has_point(Vector2(pos.x, pos.z)):
			return false
	return true


# --- People ----------------------------------------------------------------

## Spots where the townsfolk go to do things (see NpcRoutine), then the
## Townsfolk node that bakes their navigation and spawns them.
func _add_townsfolk() -> void:
	var spots := _group_node("NpcSpots")
	# Warming hands round the burn barrels.
	for barrel: Vector3 in [Vector3(-11.0, 0.0, 9.5), Vector3(12.5, 0.0, -10.0), Vector3(-12.0, 0.0, -13.0)]:
		for k in 3:
			var a := TAU * k / 3.0 + 0.4
			_npc_spot(spots, "warm", barrel + Vector3(cos(a), 0.0, sin(a)) * 1.15, barrel + Vector3(0.0, 0.9, 0.0))
	# The noodle counter: three places to eat and the cook's post behind it.
	var stall := Vector3(-3.0, 0.0, -12.5)
	for x: float in [-1.5, 0.0, 1.5]:
		_npc_spot(spots, "eat", stall + Vector3(x, 0.0, 1.75), stall + Vector3(x, 1.0, 0.4))
	var cook := _npc_spot(spots, "cook", stall + Vector3(0.0, 0.0, -0.2), stall + Vector3(0.0, 1.0, -1.2))
	cook.set_meta("customers", stall + Vector3(0.0, 1.0, 3.0))
	# Market stalls down the west side.
	for i in 3:
		var z := -6.0 + i * 5.0
		_npc_spot(spots, "browse", Vector3(-12.75, 0.0, z), Vector3(-14.5, 1.0, z))
	# Picking through what fell down the shaft, and the crates by the east side.
	_npc_spot(spots, "scavenge", Vector3(5.0, 0.0, -11.2), Vector3(5.5, 0.0, -12.8))
	_npc_spot(spots, "scavenge", Vector3(12.6, 0.0, -3.0), Vector3(13.6, 0.0, -3.4))
	_npc_spot(spots, "scavenge", Vector3(-7.5, 0.0, 12.5), Vector3(-7.5, 0.0, 14.0))
	# Tinkering with the dead cargo hauler.
	var hauler := Vector3(10.0, 0.0, 9.0)
	var heading := Basis(Vector3.UP, deg_to_rad(-35.0))
	_npc_spot(spots, "fix", hauler + heading * Vector3(-1.75, 0.0, 0.9), hauler + heading * Vector3(-1.1, 0.6, 0.9))
	_npc_spot(spots, "fix", hauler + heading * Vector3(1.75, 0.0, -1.2), hauler + heading * Vector3(1.1, 0.6, -1.2))
	# Kneeling at the fountain rim to the Tree, and squatting by the benches.
	for degrees: float in [60.0, 250.0, 290.0]:
		var a := deg_to_rad(degrees)
		_npc_spot(spots, "pray", Vector3(cos(a), 0.0, sin(a)) * (FOUNTAIN_RADIUS + 0.9), Vector3(0.0, 2.0, 0.0))
	for degrees: float in [160.0, 330.0]:
		var a := deg_to_rad(degrees + 14.0)
		_npc_spot(spots, "squat", Vector3(cos(a), 0.0, sin(a)) * (FOUNTAIN_RADIUS + 2.2), Vector3(0.0, 0.5, 0.0))
	# Pairs who stand and talk.
	for pair: Array in [[Vector3(-4.0, 0.0, 23.5), Vector3(-2.8, 0.0, 24.2)], [Vector3(6.0, 0.0, -7.6), Vector3(7.1, 0.0, -6.9)], [Vector3(23.5, 0.0, 4.0), Vector3(24.4, 0.0, 5.0)]]:
		_npc_spot(spots, "chat", pair[0], pair[1] + Vector3(0.0, 1.6, 0.0))
		_npc_spot(spots, "chat", pair[1], pair[0] + Vector3(0.0, 1.6, 0.0))
	# On the benches (_build_benches), two to a seat, but for the one with the bedroll.
	for degrees: float in [20.0, 100.0, 205.0, 330.0]:
		var a := deg_to_rad(degrees)
		var out := Vector3(cos(a), 0.0, sin(a))
		for side: float in [-0.5, 0.5]:
			var seat := out * (FOUNTAIN_RADIUS + 2.6 + 0.47) + out.cross(Vector3.UP) * side
			Townsfolk.add_perch(spots, "sit", seat, seat + out)
	# Against the pillars, looking in at the atrium.
	for side in 4:
		var frame := side_frame(side)
		for px: float in [-8.0, 8.0]:
			var feet := Vector3(px, 0.0, PILLAR_Z - 0.63 - 0.33)
			Townsfolk.add_perch(spots, "lean", frame * feet, frame * (feet + Vector3.FORWARD))
	# Shifting crates between the stack by the east concourse and the west planter.
	_npc_spot(spots, "haul", Vector3(12.9, 0.0, -1.4), Vector3(14.0, 0.5, -2.0))
	_npc_spot(spots, "haul", Vector3(-12.6, 0.0, 6.4), Vector3(-14.2, 0.5, 6.2))
	# Watching the gate, and the shaft.
	_npc_spot(spots, "watch", Vector3(2.5, 0.0, 17.0), Vector3(0.0, 1.6, 40.0))
	_npc_spot(spots, "watch", Vector3(-17.0, 0.0, -2.0), Vector3(0.0, 1.6, -2.0))
	_npc_spot(spots, "watch", Vector3(16.5, 0.0, 14.0), Vector3(0.0, 8.0, 0.0))

	var town := Townsfolk.new()
	town.name = "Townsfolk"
	add_child(town)


## A security guard (Wesland's, or Dagbore's or RuneTech's where the "company" meta says so)
## at every Marker3D in the guard post group
## (SecurityOfficer.GUARD_POST_GROUP): stood on the marker, turned towards its
## "face" meta (a world point) or along the marker's own forward. Each has a
## second who takes turns with him (GuardRota, GuardCast): off shift they go by
## the nearest way off the concourse, or the marker's "way_home" (world points). Deferred, so
## posts added anywhere in the level while it builds are all found.
func _post_guards() -> void:
	for node in get_tree().get_nodes_in_group(SecurityOfficer.GUARD_POST_GROUP):
		var post := node as Node3D
		if post == null or not is_ancestor_of(post):
			continue
		var guard: SecurityOfficer
		var relief: SecurityOfficer
		var company: String = post.get_meta("company", "wesland")
		match company:
			"dagbore":
				guard = DagboreGuard.new()
				relief = DagboreGuard.new()
			"runetech":
				guard = RuneGuard.new()
				relief = RuneGuard.new()
			_:
				guard = SecurityOfficer.new()
				relief = SecurityOfficer.new()
		guard.name = "Guard" + str(post.name).to_pascal_case()
		add_child(guard, true)
		relief.name = "Relief" + str(post.name).to_pascal_case()
		GuardCast.recast(relief, GuardCast.COMPANIES[company]["set"])
		add_child(relief, true)
		guard.global_position = post.global_position
		var facing: Vector3 = post.get_meta("face", post.global_position - post.global_basis.z)
		var flat := facing - post.global_position
		flat.y = 0.0
		if flat.length_squared() < 0.001:
			flat = Vector3.FORWARD
		var rota := GuardCast.rota(company, guard, relief, post.global_position, flat.normalized())
		if post.has_meta("way_home"):
			# Nowhere the townsfolk walk.
			rota.way_home.assign(post.get_meta("way_home"))
			guard.walk_direct()
			relief.walk_direct()
		else:
			rota.way_home = [GuardCast.nearest_way_out(post.global_position)] as Array[Vector3]
		add_child(rota, true)


func _npc_spot(parent: Node3D, task: String, pos: Vector3, face: Vector3) -> Marker3D:
	var marker := Marker3D.new()
	marker.name = task.capitalize()
	marker.position = pos
	marker.set_meta("task", task)
	marker.set_meta("face", face)
	marker.add_to_group(Townsfolk.SPOT_GROUP)
	parent.add_child(marker, true)
	return marker
