class_name RideStreet
extends Node3D
## Street level outside the carrier, for CarrierRide: the ground the
## megablocks stand on. Outside Happy Heights' gate it's a street from wall
## to wall, with shops, a crowd, Imperial banners and trouble. Past EDGE the
## road goes on as a causeway over a cut, with the street carrying on along
## both sides of it, and what's down in the cut is plainly somewhere lower.

## Where the street outside the gate starts and stops (z).
const FROM := 88.0
const EDGE := -46.0
## The road, the kerb, the shopfronts and the megablocks, from the middle (x).
const ROAD := 6.0
const KERB := 9.5
const SHOPS := 21.0
const WALLS := 78.0
## The near side of the street past the edge.
const CUT := 27.0
const FAR_END := -424.0
const CRIMSON := Color(0.42, 0.025, 0.03)
const GOLD := Color(1.0, 0.68, 0.24)
const TRADES: Array[String] = ["NOODLES", "PAWN", "BUNKS 2 KIN", "KAFF", "TEETH", "LOANS", "REPAIRS", "HOT WATER", "BOOTS", "WAKES", "SCRAP", "BATHS"]
const NEONS: Array[Color] = [Color(1.0, 0.3, 0.12), Color(0.25, 0.9, 0.85), Color(1.0, 0.72, 0.25), Color(1.0, 0.22, 0.45), Color(0.45, 1.0, 0.5)]

## House Takahashi's cloth: a gold sun of twelve petals on crimson, moving in
## the draught that comes up the canyon.
const CLOTH := """
shader_type spatial;
render_mode cull_disabled, shadows_disabled;
uniform vec4 field : source_color;
uniform vec4 gold : source_color;
uniform vec2 size = vec2(2.0, 6.0);
uniform float seed = 0.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	float loose = UV.y * UV.y;
	float wave = sin(TIME * 1.7 + UV.y * 5.0 + seed * 6.0) + 0.5 * sin(TIME * 2.9 + UV.x * 4.0 + seed * 11.0);
	VERTEX.z += wave * loose * size.x * 0.11;
	VERTEX.x += sin(TIME * 0.9 + seed * 5.0) * loose * size.x * 0.05;
}

void fragment() {
	vec2 at = (UV - vec2(0.5, 0.0)) * size;
	// A swallowtail hem.
	if (at.y > size.y - size.x * 0.32 * (1.0 - abs(at.x) / (size.x * 0.5))) {
		discard;
	}
	float edge = min(size.x * 0.5 - abs(at.x), at.y);
	float line = step(size.x * 0.045, edge) * step(edge, size.x * 0.085);
	vec2 sun = (at - vec2(0.0, size.x * 0.72)) / (size.x * 0.34);
	float r = length(sun);
	float petal = 0.8 + 0.2 * abs(cos(atan(sun.y, sun.x) * 6.0));
	float gap = step(0.09, abs(sin(atan(sun.y, sun.x) * 6.0)) * r);
	float mark = step(r, petal) * step(0.36, r) * gap + step(r, 0.26);
	mark = max(mark, step(1.12, r) * step(r, 1.2));
	// Three bars under it: Emperor, House, Prince.
	for (int i = 0; i < 3; i++) {
		float bar = size.x * (1.42 + float(i) * 0.17);
		mark = max(mark, step(abs(at.y - bar), size.x * 0.032) * step(abs(at.x), size.x * (0.3 - float(i) * 0.07)));
	}
	mark = clamp(max(mark, line), 0.0, 1.0);
	float grime = 0.72 + 0.28 * hash(floor(at * 9.0 / size.x) + seed) - 0.3 * smoothstep(0.55, 1.0, UV.y);
	vec3 dye = mix(field.rgb, gold.rgb, mark) * grime;
	ALBEDO = dye;
	ROUGHNESS = 0.95;
	METALLIC = 0.0;
	// Lit from under the bar, so nobody can say they didn't see it.
	EMISSION = dye * (0.35 + 0.65 * exp(-UV.y * 2.2));
}
"""

## People too far off to have faces, going about their business.
const CROWD := """
shader_type spatial;
render_mode shadows_disabled;
varying flat vec3 dye;

void vertex() {
	vec4 who = INSTANCE_CUSTOM;
	float speed = 0.8 + who.x;
	float walk = who.y;
	float step_at = TIME * speed * 5.0 + who.x * 40.0;
	// Legs swing, everything else bobs, and they get where they're going.
	float low = clamp(1.0 - VERTEX.y / 0.9, 0.0, 1.0);
	VERTEX.z += sin(step_at) * sign(VERTEX.x) * low * 0.34 * walk;
	VERTEX.y += abs(cos(step_at)) * 0.05 * walk;
	VERTEX.z -= (mod(TIME * speed + who.x * 90.0, 34.0) - 17.0) * walk;
	dye = mix(vec3(0.02, 0.022, 0.026), vec3(0.09, 0.05, 0.03), who.z);
	dye = mix(dye, vec3(0.05, 0.07, 0.075), step(0.7, fract(who.z * 7.0)));
	dye = mix(dye, COLOR.rgb, COLOR.a);
}

void fragment() {
	ALBEDO = dye;
	ROUGHNESS = 0.95;
	EMISSION = dye * vec3(0.5, 0.3, 0.18) * 0.5;
}
"""

var _city: RideSkyline
var _rng := RandomNumberGenerator.new()
## Each: the two of them, time to the next punch, who it lands on and when.
var _brawlers: Array = []
var _time := 0.0
var _cloth: Shader


## `city` takes the big plain parts, and has to be finish()ed afterwards.
func _init(city: RideSkyline) -> void:
	name = "Street"
	_city = city
	_rng.seed = 2207


func _ready() -> void:
	_build_ground()
	_build_edge()
	_build_terraces()
	_build_furniture()
	_build_sides()
	_build_banners()
	_build_crowd()
	_build_steam()
	_build_barricade()
	_build_brawl()


func _process(delta: float) -> void:
	_time += delta
	for pair: Array in _brawlers:
		pair[2] -= delta
		# The punch lands a moment after it's thrown.
		if pair[3] != null and pair[2] < pair[4]:
			(pair[3] as CharacterModel).play_action("hit")
			pair[3] = null
		if pair[2] > 0.0:
			continue
		pair[2] = _rng.randf_range(0.55, 1.1)
		var hitter := pair[0] as CharacterModel
		var other := pair[1] as CharacterModel
		if _rng.randf() < 0.4:
			hitter = pair[1]
			other = pair[0]
		hitter.play_action("punch_cross" if _rng.randf() < 0.55 else "punch_jab")
		pair[3] = other
		pair[4] = pair[2] - 0.24


# --- The street at the gate -----------------------------------------------------------

func _build_ground() -> void:
	var slab := MegablockKit.concrete_floor()
	var kerb := MegablockKit.concrete()
	var paint := MegablockKit.flat(Color(0.6, 0.42, 0.12), 0.8)
	var length := (FROM - EDGE) / 4.0
	for k in 4:
		var batch := MeshBatch.new()
		var z := FROM - (k + 0.5) * length
		for s: float in [-1.0, 1.0]:
			# Tarmac out to the kerb, then pavement to the walls.
			batch.box(slab, Vector3(KERB - ROAD + 0.4, 1.0, length), _put(s * (KERB + ROAD - 0.4) / 2.0, -0.5, z), false)
			batch.box(slab, Vector3(SHOPS - KERB + 4.0, 1.0, length), _put(s * (SHOPS + KERB + 4.0) / 2.0, -0.32, z), false)
			batch.box(kerb, Vector3(0.3, 0.3, length), _put(s * KERB, 0.06, z), false)
			batch.box(paint, Vector3(0.14, 0.02, length), _put(s * (KERB - 0.5), 0.012, z), false)
			# Drain gratings and patches, or it's a car park.
			for n in 3:
				batch.box(MegablockKit.floor_grate(), Vector3(0.7, 0.02, 1.6), _put(s * (KERB - 1.1), 0.012, z - length / 2.0 + 5.0 + n * 11.0), false)
		batch.build(self, "Ground%d" % k, false)
	for k in 7:
		MegablockKit.decal(self, ["puddle", "oil", "litter"][k % 3], Vector3((-1.0 if k % 2 == 0 else 1.0) * _rng.randf_range(4.0, 14.0), 0.2, 30.0 - k * 11.0), Vector3(3.6, 0.0, 3.6), k * 50.0)


## Where the ground stops: a wall straight down, with the levels painted on it.
func _build_edge() -> void:
	var batch := MeshBatch.new()
	var concrete := MegablockKit.concrete()
	var rail := MegablockKit.rusted_metal()
	for s: float in [-1.0, 1.0]:
		var mid := s * (WALLS + ROAD) / 2.0
		batch.box(concrete, Vector3(WALLS - ROAD, 0.7, 1.0), _put(mid, 0.5, EDGE + 0.5), false)
		batch.box(MegablockKit.hazard_stripes(), Vector3(WALLS - ROAD, 0.5, 0.06), _put(mid, 0.45, EDGE + 1.04), false)
		for y: float in [1.25, 1.75]:
			batch.rod(rail, 0.05, Vector3(s * ROAD, y, EDGE + 0.5), Vector3(s * WALLS, y, EDGE + 0.5))
		for k in 24:
			batch.rod(rail, 0.045, Vector3(s * (ROAD + k * 3.0), 0.8, EDGE + 0.5), Vector3(s * (ROAD + k * 3.0), 1.75, EDGE + 0.5))
		_city.add(RideSkyline.Part.BARE, Vector3(WALLS - ROAD, 6.0, 4.0), Vector3(mid, -3.0, EDGE - 0.8))
		_city.add(RideSkyline.Part.HAB, Vector3(WALLS - ROAD, 110.0, 6.0), Vector3(mid, -61.0, EDGE + 3.0))
		_city.add(RideSkyline.Part.LIT, Vector3(WALLS - ROAD, 0.5, 0.4), Vector3(mid, -1.2, EDGE - 2.9), Transform3D.IDENTITY, 0.0, 1.5)
		_city.words("STREET LEVEL", Vector3(s * 17.0, -3.6, EDGE - 2.95), 180.0, 2.8, Color(1.0, 0.72, 0.36) * 1.5)
	batch.build(self, "Edge", false)


## The low, old buildings along both sides, a shop in the bottom of each.
func _build_terraces() -> void:
	var words := 0
	for s: float in [-1.0, 1.0]:
		var z := FROM - 6.0
		while z > EDGE + 12.0:
			var wide := _rng.randf_range(10.0, 15.0)
			var tall := _rng.randf_range(11.0, 24.0)
			var mid := z - wide / 2.0
			var deep := 17.0
			# No two fronts quite in line.
			var proud := _rng.randf_range(-0.5, 0.9)
			_city.tenement(Vector3(s * (SHOPS + deep / 2.0 - proud), 4.2, mid), Vector3(wide - 0.4, tall, deep), -s * 90.0)
			_build_shop(s, mid, wide - 0.4, TRADES[words % TRADES.size()], NEONS[(words * 3 + 1) % NEONS.size()], words % 4 == 3)
			words += 1
			# Taller, plainer ones behind, up to the megablocks' feet.
			var back := _rng.randf_range(30.0, 58.0)
			_city.tenement(Vector3(s * (SHOPS + deep + 17.0), 0.0, mid), Vector3(wide, back, 34.0), -s * 90.0, 0.35)
			z -= wide


func _build_shop(s: float, z: float, wide: float, trade: String, neon: Color, shut: bool) -> void:
	var batch := MeshBatch.new()
	var steel := MegablockKit.metal_panel(Color(0.26, 0.24, 0.22))
	var x := s * SHOPS
	batch.box(MegablockKit.concrete(), Vector3(17.0, 4.3, wide), _put(x + s * 8.6, 2.15, z), false)
	var front := wide - 2.4
	if shut:
		for k in 9:
			batch.box(MegablockKit.rusted_metal(), Vector3(0.1, 0.3, front), Transform3D(Basis(Vector3.BACK, 0.25), Vector3(x - s * 0.02, 0.5 + k * 0.31, z)), false)
	else:
		_city.add(RideSkyline.Part.SHOP, Vector3(0.2, 2.3, front), Vector3(x, 2.05, z), Transform3D.IDENTITY, float(neon.b > neon.r), 1.0)
	batch.box(steel, Vector3(0.3, 0.9, front + 0.4), _put(x, 0.5, z), false)
	# An awning, and the name over it.
	batch.box(FurnitureKit.cloth(neon.darkened(0.62)), Vector3(2.3, 0.06, front + 0.8), Transform3D(Basis(Vector3.BACK, s * 0.3), Vector3(x - s * 1.1, 3.05, z)), false)
	batch.box(MegablockKit.flat(Color(0.05, 0.05, 0.055)), Vector3(0.24, 1.0, front), _put(x - s * 0.1, 3.9, z), false)
	batch.box(MegablockKit.glow(neon, 3.4), Vector3(0.06, 0.07, front), _put(x - s * 0.24, 3.38, z), false)
	batch.build(self, "Shop", false)
	var label := _city.words(trade, Vector3(x - s * 0.24, 3.92, z), -s * 90.0, 0.8, neon.lightened(0.2) * (0.5 if shut else 2.0))
	FurnitureKit.fit_label(label, Vector2(front * 0.85, 0.8))


## Lamp posts with the Prince's colours on, wires, bins, and what's parked.
func _build_furniture() -> void:
	var iron := MegablockKit.metal_panel(Color(0.18, 0.17, 0.17))
	var bulb := MegablockKit.glow(Color(1.0, 0.76, 0.46), 7.0)
	var batch := MeshBatch.new()
	var z := 72.0
	var k := 0
	while z > EDGE + 6.0:
		for s: float in [-1.0, 1.0]:
			# Not in front of the camera.
			if s < 0.0 and absf(z + 18.0) < 1.0:
				continue
			var x := s * (KERB + 1.2)
			batch.cylinder(iron, 0.22, 1.0, _put(x, 0.6, z), true, false, 10)
			batch.rod(iron, 0.09, Vector3(x, 0.2, z), Vector3(x, 7.4, z))
			batch.rod(iron, 0.06, Vector3(x, 7.3, z), Vector3(x - s * 1.9, 7.5, z))
			batch.box(bulb, Vector3(0.9, 0.12, 0.32), _put(x - s * 1.7, 7.38, z), false)
			batch.rod(iron, 0.035, Vector3(x, 6.3, z), Vector3(x + s * 1.5, 6.3, z))
			_hang(Vector3(x + s * 0.8, 6.28, z), Vector2(1.25, 3.5), 0.0)
		if k % 2 == 0:
			RideStage.lamp(self, Vector3(-KERB - 2.0, 6.4, z), Color(1.0, 0.72, 0.42), 4.5, 15.0)
			RideStage.lamp(self, Vector3(KERB + 2.0, 6.4, z), Color(1.0, 0.72, 0.42), 4.5, 15.0)
		# Wires over the road, with lanterns some year's festival left up.
		var from := Vector3(-SHOPS, 9.5, z - 6.0)
		var to := Vector3(SHOPS, 9.0 + (k % 3), z - 9.0)
		GrimeKit.cable_run(self, from, to, 1.6, 2)
		for n in 9:
			var t := (n + 1) / 10.0
			var at := from.lerp(to, t) + Vector3.DOWN * (1.6 * 4.0 * t * (1.0 - t) + 0.25)
			batch.cylinder(MegablockKit.glow(NEONS[0] if n % 3 else Color(1.0, 0.7, 0.3), 1.8 if (n + k) % 4 else 0.1), 0.17, 0.36, Transform3D(Basis.IDENTITY, at), true, false, 10)
		z -= 15.0
		k += 1
	batch.build(self, "Posts", false)
	for spot: Array in [[-14.0, 26.0, "crate"], [-15.2, 24.6, "crate"], [13.6, 38.0, "crate"], [15.0, 12.0, "barrel"], [14.2, 11.0, "barrel"], [-17.5, 6.0, "barrel"]]:
		if spot[2] == "crate":
			MegablockKit.crate(self, Vector3(spot[0], 0.18, spot[1]), _rng.randf() * 90.0)
		else:
			MegablockKit.barrel(self, Vector3(spot[0], 0.18, spot[1]), _rng.randf() * 90.0)
	for spot: Vector2 in [Vector2(-17.0, 16.0), Vector2(17.4, 28.0), Vector2(-18.0, -8.0), Vector2(18.0, -22.0)]:
		MegablockKit.rubbish_pile(self, Vector3(spot.x, 0.18, spot.y), 1.3, int(spot.y) + 60)
	# Parked skimmers, one of them for good.
	var parked := RideTraffic.skimmer(Color(0.3, 0.26, 0.2), false)
	for spot: Array in [[-7.7, 46.0, 0.0], [7.8, 20.0, PI], [7.9, 52.0, PI]]:
		var car := MeshInstance3D.new()
		car.mesh = parked
		car.position = Vector3(spot[0], 0.25, spot[1])
		car.rotation.y = spot[2]
		add_child(car)


# --- Past the edge --------------------------------------------------------------------

## The same street, going on down both sides of the cut, with roads over to
## the causeway. The walls under it are full of lower levels.
func _build_sides() -> void:
	var length := EDGE - FAR_END
	var mid_z := (EDGE + FAR_END) / 2.0
	for s: float in [-1.0, 1.0]:
		var x := s * (CUT + WALLS) / 2.0
		_city.add(RideSkyline.Part.BARE, Vector3(WALLS - CUT, 3.0, length), Vector3(x, -1.5, mid_z))
		_city.add(RideSkyline.Part.HAB, Vector3(WALLS - CUT - 3.0, 110.0, length), Vector3(x, -58.0, mid_z))
		_city.add(RideSkyline.Part.LIT, Vector3(0.4, 0.5, length), Vector3(s * (CUT - 0.1), -0.9, mid_z), Transform3D.IDENTITY, 0.0, 1.5)
		_city.add(RideSkyline.Part.BARE, Vector3(0.6, 1.1, length), Vector3(s * (CUT + 0.4), 0.5, mid_z))
		# Decks sticking out lower down, dimmer the lower they go.
		for n in 3:
			_city.add(RideSkyline.Part.BARE, Vector3(5.0 - n, 1.4, length), Vector3(s * (CUT - 1.0 + n * 0.5), -15.0 - n * 14.0, mid_z))
			_city.add(RideSkyline.Part.LIT, Vector3(0.3, 0.3, length), Vector3(s * (CUT - 3.6 + n), -15.6 - n * 14.0, mid_z), Transform3D.IDENTITY, 1.0, 0.6 - n * 0.15)
		var z := EDGE - 10.0
		var k := 0
		while z > FAR_END + 20.0:
			var wide := _rng.randf_range(13.0, 24.0)
			var tall := _rng.randf_range(9.0, 26.0)
			var at := Vector3(s * (CUT + 24.0), 0.0, z - wide / 2.0)
			_city.tenement(at + Vector3.UP * 4.0, Vector3(wide - 1.0, tall, 18.0), -s * 90.0, 0.8)
			_city.add(RideSkyline.Part.BARE, Vector3(19.0, 4.0, wide), at + Vector3.UP * 2.0)
			_city.add(RideSkyline.Part.SHOP, Vector3(0.4, 2.4, wide - 3.0), at + Vector3(-s * 9.6, 1.7, 0.0), Transform3D.IDENTITY, float(k % 3 == 1), 1.2)
			_city.add(RideSkyline.Part.BARE, Vector3(2.6, 0.2, wide - 2.0), at + Vector3(-s * 10.6, 3.3, 0.0))
			if k % 2 == 0:
				var neon := NEONS[k % NEONS.size()]
				var label := _city.words(TRADES[(k + int(s) + 5) % TRADES.size()], at + Vector3(-s * 10.9, 5.0, 0.0), -s * 90.0, 2.0, neon * 1.9)
				FurnitureKit.fit_label(label, Vector2(wide * 0.75, 2.0))
				_city.add(RideSkyline.Part.BARE, Vector3(0.3, 2.6, wide * 0.8), at + Vector3(-s * 10.6, 5.0, 0.0))
			z -= wide
			k += 1
		for n in 20:
			var post := Vector3(s * (CUT + 3.0), 0.0, EDGE - 9.0 - n * 18.0)
			_city.add(RideSkyline.Part.BARE, Vector3(0.25, 7.0, 0.25), post + Vector3.UP * 3.5)
			_city.add(RideSkyline.Part.LIT, Vector3(1.4, 0.35, 0.5), post + Vector3(s * 0.6, 7.0, 0.0), Transform3D.IDENTITY, 0.0, 2.6)
			if n % 2 == 1:
				_hang(post + Vector3(-s * 0.9, 6.6, 0.0), Vector2(1.6, 4.6), 0.0)
		# Which level's which, painted big enough to read from the road.
		for z_at: float in [-104.0, -196.0, -300.0]:
			for n in 4:
				var down := Vector3(s * (CUT - 0.1 if n == 0 else CUT + 1.4), [-2.0, -9.0, -23.0, -37.0][n], z_at - n * 17.0)
				_city.words("STREET LEVEL" if n == 0 else "LEVEL -%d" % n, down, -s * 90.0, 1.5 if n == 0 else 4.4, Color(1.0, 0.66, 0.3) * (1.5 if n == 0 else 1.5 - n * 0.25))
		# Roads across to the causeway, held up from below like it is.
		for n in 4:
			var cross := Vector3(s * (CUT + ROAD) / 2.0, 0.0, -88.0 - n * 92.0)
			_city.add(RideSkyline.Part.BARE, Vector3(CUT - ROAD, 1.6, 9.0), cross - Vector3.UP * 0.85)
			for e: float in [-1.0, 1.0]:
				_city.add(RideSkyline.Part.BARE, Vector3(CUT - ROAD, 1.0, 0.4), cross + Vector3(0.0, 0.4, e * 4.4))
				_city.add(RideSkyline.Part.LIT, Vector3(CUT - ROAD, 0.3, 0.2), cross + Vector3(0.0, -0.9, e * 4.6), Transform3D.IDENTITY, 0.0, 1.2)
			_city.add(RideSkyline.Part.BARE, Vector3(3.0, 110.0, 3.0), cross - Vector3.UP * 56.0)


# --- The colours ----------------------------------------------------------------------

func _build_banners() -> void:
	# Down the front of the Heights, either side of the gate.
	for s: float in [-1.0, 1.0]:
		for x: float in [27.5, 46.5]:
			_hang(Vector3(s * x, 44.0, 81.6), Vector2(7.0, 33.0), 0.0)
			_city.add(RideSkyline.Part.BARE, Vector3(8.6, 0.7, 0.7), Vector3(s * x, 44.2, 81.8))
			_city.add(RideSkyline.Part.LIT, Vector3(6.6, 0.3, 0.3), Vector3(s * x, 45.0, 80.9), Transform3D.IDENTITY, 0.0, 2.0)
	# Off the buildings, out over the pavement.
	for spot: Vector2 in [Vector2(-1.0, 52.0), Vector2(1.0, 44.0), Vector2(-1.0, 20.0), Vector2(1.0, 8.0), Vector2(-1.0, -16.0), Vector2(1.0, -30.0)]:
		_hang(Vector3(spot.x * (SHOPS - 2.2), 15.5, spot.y), Vector2(3.0, 10.0), 0.0)
		_city.add(RideSkyline.Part.BARE, Vector3(5.0, 0.24, 0.24), Vector3(spot.x * (SHOPS - 2.0), 15.6, spot.y))
	# Over the road where the ground stops: a gate of its own, more or less.
	for s: float in [-1.0, 1.0]:
		_city.add(RideSkyline.Part.BARE, Vector3(2.2, 19.0, 2.2), Vector3(s * (KERB + 1.0), 9.5, EDGE + 2.0))
		_hang(Vector3(s * 5.6, 16.2, EDGE + 2.0), Vector2(3.0, 7.6), 0.0)
	_city.add(RideSkyline.Part.BARE, Vector3(25.0, 2.6, 2.0), Vector3(0.0, 17.8, EDGE + 2.0))
	for turn: float in [0.0, 180.0]:
		var label := _city.words("OBEDIENCE IS SAFETY", Vector3(0.0, 17.8, EDGE + (3.1 if turn == 0.0 else 0.9)), turn, 1.5, GOLD * 1.7)
		FurnitureKit.fit_label(label, Vector2(20.0, 1.6))
	# From the streets in the air.
	for spot: Array in [[-128.0, 50.0], [-262.0, 76.0]]:
		for x: float in [-34.0, 0.0, 34.0]:
			_hang(Vector3(x, spot[1], float(spot[0]) + 8.5), Vector2(8.0, 27.0), 0.0)


## A length of cloth, `size` across and down, hung by its top edge at `pos`.
func _hang(pos: Vector3, size: Vector2, turn_deg: float) -> void:
	var sheet := PlaneMesh.new()
	sheet.orientation = PlaneMesh.FACE_Z
	sheet.size = size
	sheet.center_offset = Vector3(0.0, -size.y / 2.0, 0.0)
	sheet.subdivide_depth = 14
	sheet.subdivide_width = 3
	var material := ShaderMaterial.new()
	material.shader = _cloth_shader()
	material.set_shader_parameter("field", CRIMSON)
	material.set_shader_parameter("gold", GOLD)
	material.set_shader_parameter("size", size)
	material.set_shader_parameter("seed", _rng.randf())
	sheet.material = material
	var cloth := MeshInstance3D.new()
	cloth.name = "Banner"
	cloth.mesh = sheet
	cloth.position = pos
	cloth.rotation_degrees.y = turn_deg
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cloth)



func _cloth_shader() -> Shader:
	if _cloth == null:
		_cloth = Shader.new()
		_cloth.code = CLOTH
	return _cloth


# --- People -----------------------------------------------------------------------------

func _build_crowd() -> void:
	var spots: Array = []
	for i in 70:
		var s := -1.0 if i % 2 == 0 else 1.0
		# Clear of the camera: they walk 17 m either way.
		var z := _rng.randf_range(24.0, 76.0)
		spots.append([Vector3(s * _rng.randf_range(12.0, 19.5), 0.18, z), 1.0 if i % 4 else 0.0])
	for i in 130:
		var s := -1.0 if i % 2 == 0 else 1.0
		spots.append([Vector3(s * _rng.randf_range(CUT + 2.0, CUT + 12.0), 0.0, _rng.randf_range(FAR_END + 40.0, EDGE - 24.0)), 1.0 if i % 5 else 0.0])
	# And some leaning on the rail to look at what's below.
	for i in 12:
		var s := -1.0 if i % 2 == 0 else 1.0
		spots.append([Vector3(s * _rng.randf_range(12.0, 40.0), 0.18, EDGE + 1.6), 0.0])
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = _somebody()
	many.instance_count = spots.size()
	for i in spots.size():
		var turn := 0.0 if _rng.randf() < 0.5 else PI
		if spots[i][1] == 0.0:
			turn = _rng.randf() * TAU
		many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * _rng.randf_range(0.92, 1.08)), spots[i][0]))
		many.set_instance_custom_data(i, Color(_rng.randf(), spots[i][1], _rng.randf()))
	var crowd := MultiMeshInstance3D.new()
	crowd.name = "Crowd"
	crowd.multimesh = many
	crowd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# They walk in the shader, further than their own box.
	crowd.extra_cull_margin = 40.0
	add_child(crowd)


## Out of the drains and the kitchens, drifting up through the lamplight.
func _build_steam() -> void:
	for spot: Vector3 in [Vector3(-8.4, 0.0, 12.0), Vector3(8.4, 0.0, 34.0), Vector3(-19.4, 3.4, -4.0), Vector3(19.4, 3.4, 22.0), Vector3(-CUT - 3.0, 0.0, -112.0), Vector3(CUT + 3.0, 0.0, -170.0), Vector3(-CUT - 3.0, 0.0, -262.0), Vector3(CUT + 3.0, 0.0, -340.0)]:
		var steam := CPUParticles3D.new()
		steam.amount = 16
		steam.lifetime = 5.0
		steam.preprocess = 5.0
		steam.direction = Vector3(0.2, 1.0, 0.1)
		steam.spread = 12.0
		steam.gravity = Vector3(0.25, 0.1, 0.0)
		steam.initial_velocity_min = 0.9
		steam.initial_velocity_max = 1.8
		steam.angle_max = 360.0
		steam.scale_amount_min = 1.6
		steam.scale_amount_max = 3.4
		var swell := Curve.new()
		swell.add_point(Vector2(0.0, 0.25))
		swell.add_point(Vector2(1.0, 1.0))
		steam.scale_amount_curve = swell
		var fade := Gradient.new()
		fade.set_color(0, Color(0.85, 0.66, 0.5, 0.0))
		fade.set_color(1, Color(0.6, 0.45, 0.36, 0.0))
		fade.add_point(0.2, Color(0.8, 0.6, 0.45, 0.2))
		steam.color_ramp = fade
		steam.mesh = ShiftFx.puff_mesh()
		steam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		steam.position = spot
		add_child(steam)


## One of the crowd, in thirteen boxes' worth of coat.
static func _somebody() -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var none := Color(0.0, 0.0, 0.0, 0.0)
	var skin := Color(0.3, 0.19, 0.13, 1.0)
	# Middle, half size at the bottom, half size at the top, colour.
	for part: Array in [
		[Vector3(-0.1, 0.42, 0.0), Vector3(0.07, 0.42, 0.09), Vector2(0.09, 0.1), none],
		[Vector3(0.1, 0.42, 0.0), Vector3(0.07, 0.42, 0.09), Vector2(0.09, 0.1), none],
		[Vector3(0.0, 1.08, 0.0), Vector3(0.2, 0.36, 0.14), Vector2(0.22, 0.12), none],
		[Vector3(-0.27, 1.12, 0.0), Vector3(0.05, 0.3, 0.06), Vector2(0.06, 0.07), none],
		[Vector3(0.27, 1.12, 0.0), Vector3(0.05, 0.3, 0.06), Vector2(0.06, 0.07), none],
		[Vector3(0.0, 1.57, 0.01), Vector3(0.075, 0.12, 0.09), Vector2(0.09, 0.1), skin],
		[Vector3(0.0, 1.69, 0.03), Vector3(0.1, 0.05, 0.12), Vector2(0.06, 0.07), none],
	]:
		var mid: Vector3 = part[0]
		var low: Vector3 = part[1]
		var top: Vector2 = part[2]
		st.set_color(part[3])
		var ring: Array[Vector3] = []
		for y: float in [-1.0, 1.0]:
			var half := Vector2(low.x, low.z) if y < 0.0 else top
			for corner: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)]:
				ring.append(mid + Vector3(corner.x * half.x, y * low.y, corner.y * half.y))
		for k in 4:
			var n := (k + 1) % 4
			for i: int in [k, n, k + 4, n, n + 4, k + 4]:
				st.add_vertex(ring[i])
		for i: int in [4, 5, 6, 4, 6, 7]:
			st.add_vertex(ring[i])
	st.generate_normals()
	var shader := Shader.new()
	shader.code = CROWD
	var material := ShaderMaterial.new()
	material.shader = shader
	st.set_material(material)
	return st.commit()


## Across one side of the street: whatever would burn, and is.
func _build_barricade() -> void:
	var batch := MeshBatch.new()
	var rust := MegablockKit.rusted_metal()
	var wood := MegablockKit.flat(Color(0.12, 0.085, 0.06), 0.95)
	for i in 30:
		var at := Vector3(lerpf(8.2, 19.0, _rng.randf()), 0.3 + _rng.randf() * 0.9, -7.0 + _rng.randf_range(-1.1, 1.1))
		var turn := Basis.from_euler(Vector3(_rng.randf_range(-0.7, 0.7), _rng.randf() * TAU, _rng.randf_range(-0.7, 0.7)))
		batch.box(rust if i % 3 == 0 else wood, Vector3(_rng.randf_range(0.2, 1.4), _rng.randf_range(0.1, 0.5), _rng.randf_range(0.8, 2.4)), Transform3D(turn, at), false)
	batch.build(self, "Barricade", false)
	for i in 5:
		GrimeKit.model(self, "old_tyre", Vector3(9.0 + i * 2.1, 0.25 + (i % 2) * 0.3, -6.0 + (i % 3) * 0.6), i * 40.0, 1.0, false)
	for spot: Array in [[10.5, 1.0], [14.0, 1.5], [17.4, 1.1]]:
		RideStage.flare(self, Vector3(spot[0], 0.9, -7.0), spot[1])
	RideStage.lamp(self, Vector3(13.0, 2.4, -8.6), Color(1.0, 0.45, 0.14), 11.0, 19.0)
	_words_on_wall("WHAT EMPEROR?", Vector3(-SHOPS + 0.35, 2.4, -24.0))


func _words_on_wall(text: String, pos: Vector3) -> void:
	var label := _city.words(text, pos, 90.0, 1.3, Color(0.85, 0.82, 0.75))
	label.font = load("res://assets/fonts/YujiBoku-Boozer.ttf")
	label.rotation_degrees.z = 4.0


## Two fights, somebody who's lost one, and people who'd rather watch.
func _build_brawl() -> void:
	for pair: Array in [[Vector3(-10.9, 0.18, -12.0), 0.5, 700], [Vector3(-8.6, 0.02, 1.0), 2.7, 710]]:
		var mid: Vector3 = pair[0]
		var way := Vector3(cos(pair[1]), 0.0, sin(pair[1]))
		var a := _fighter(mid - way * 0.56, way, int(pair[2]))
		var b := _fighter(mid + way * 0.56, -way, int(pair[2]) + 1)
		_brawlers.append([a, b, _rng.randf_range(0.1, 0.6), null, 0.0])
	RideStage.lamp(self, Vector3(-12.6, 3.6, -15.2), Color(1.0, 0.7, 0.4), 5.0, 9.0)
	var down := _fighter(Vector3(-11.6, 0.2, -15.6), Vector3(0.9, 0.0, 0.5), 720)
	down.hold_end("death")
	for spot: Array in [[-14.6, -9.0, 731], [-13.4, -7.8, 742]]:
		var at := Vector3(spot[0], 0.18, spot[1])
		var to := Vector3(-10.9, 0.0, -12.0) - at
		RideStage.hand(self, at, rad_to_deg(atan2(-to.x, -to.z)), spot[2], "Idle_Arms_Crossed" if int(spot[2]) % 2 == 1 else "Idle")


func _fighter(pos: Vector3, facing: Vector3, rng_seed: int) -> CharacterModel:
	var model := RideStage.hand(self, pos, rad_to_deg(atan2(-facing.x, -facing.z)), rng_seed, "Idle")
	model.add_clip_library(Occupant.COMBAT_CLIPS, "combat")
	model.add_action("punch_jab", ["punch_jab", "jab"])
	model.add_action("punch_cross", ["punch_cross", "cross", "punch"])
	return model


static func _put(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))
