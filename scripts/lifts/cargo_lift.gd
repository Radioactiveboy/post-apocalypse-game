class_name CargoLift
extends Node3D
## The cargo lift: a caged steel tower at the side of the lift hall, from the
## floor up into Dagbore's bonded store, a windowless steel box hung under the
## ceiling (over that's the first floor's boiler room, FirstFloorBackways). It's on
## the company's own circuit, so it never stopped. It goes up loaded, comes
## down with something else on, and waits for nobody. Its gates stay shut with
## a person anywhere near: it weighs them and refuses them.
##
## Once Lift 1 has its power back, so does the plant run over the store, up to
## Floor 4, and there's a car still booked out on it. After curfew, with that on
## somebody's mind (LiftQuest "who_signed"), it brings down what's been in it
## since the night Floor 4 stopped: a technician, and what they had with them.
##
## Otherwise it's only for looking at, and nothing it does needs saving. The node sits on the floor
## in the middle of the cage, in the north side's frame (LiftHall).

const CENTRE := Vector3(-5.35, 0.0, 36.0)
## The cage, and the platform inside it.
const HALF := Vector2(2.2, 2.3)
const DECK := Vector2(3.5, 3.8)
## The underside of the store.
const STORE_Y := 5.9
const LOW := 0.22
const HIGH := 6.12
## Seconds: loading on the floor, the klaxon first, the ride, and out of sight.
const WAIT := 20.0
const WARN := 3.2
const RIDE := 10.0
const AWAY := 15.0
const ORANGE := Color(1.0, 0.5, 0.08)
const REFUSED := [
	"You lean on the gate. The plate under your feet reads you: LIVE LOAD, 71 KG. Then it says REFUSED, in two languages, and the gate stays where it is.",
	"The tag wired to the gate says: DAGBORE COMBINE. BONDED STORE ONLY. THIS LIFT DOES NOT SERVE RESIDENTS. Under it, scratched in with a key: WE NOTICED.",
]

enum Phase { LOADING, WARNING_UP, RISING, AWAY, WARNING_DOWN, LOWERING }

var phase := Phase.LOADING
var _clock := 0.0
var _deck: Node3D
var _weight: Node3D
var _ropes: Node3D
var _light: OmniLight3D
var _wheels: Array[Node3D] = []
var _loads: Array[Node3D] = []
var _load := 0
var _status: Label3D
var _beacon: WarningBeacon
var _lamps: StandardMaterial3D
var _ride: AudioStreamPlayer3D
var _tries := 0
## Somebody from Drax, and not in `_loads`: they only come down the once.
var _technician: Node3D


func _ready() -> void:
	_build_tower()
	_build_gates()
	_build_signs()
	_build_store()
	_build_deck()
	_build_head()
	_lamps = LiftKit.bulb(ORANGE, false, 4.0)
	var lamps := MeshBatch.new()
	for x: float in [-HALF.x, HALF.x]:
		for y: float in [3.3, 5.5]:
			lamps.bevel_box(_lamps, Vector3(0.1, 0.16, 0.08), Transform3D(Basis.IDENTITY, Vector3(x, y, -HALF.y - 0.17)), 0.02, false)
	lamps.build(self, "Lamps", false)
	_beacon = WarningBeacon.new()
	_beacon.name = "Beacon"
	_beacon.color = ORANGE
	_beacon.beam_range = 9.0
	_beacon.energy = 4.0
	_beacon.position = Vector3(HALF.x, 4.35, -HALF.y)
	add_child(_beacon)
	_ride = WorldSounds.emitter(self, -4.0, 3.0, 26.0)
	_ride.stream = _looped("res://assets/audio/lift/winder_loop.ogg")
	var spot := DagboreSpot.new()
	spot.name = "Gate"
	spot.verb = "Call"
	spot.label = "Cargo lift"
	spot.tag = "FREIGHT ONLY"
	spot.size = Vector3(1.2, 2.2, 3.2)
	spot.marker = Vector3(-0.3, 1.5, 0.0)
	spot.position = Vector3(HALF.x + 0.6, 0.0, 0.4)
	spot.use = _refuse
	add_child(spot)
	_enter(Phase.LOADING)


static func _looped(path: String) -> AudioStream:
	var stream := (load(path) as AudioStream).duplicate() as AudioStream
	(stream as AudioStreamOggVorbis).loop = true
	return stream


static func _paint() -> StandardMaterial3D:
	return MegablockKit.metal_panel(Color(0.62, 0.4, 0.1))


# --- The cage ------------------------------------------------------------------

func _build_tower() -> void:
	var steel := _paint()
	var iron := LiftKit.dark()
	var batch := MeshBatch.new()
	for x: float in [-HALF.x, HALF.x]:
		for z: float in [-HALF.y, HALF.y]:
			_column(batch, steel, Vector3(x, 0.0, z), STORE_Y)
			batch.box_at(MegablockKit.hazard_stripes(), Vector3(0.36, 1.1, 0.36), Vector3(x, 0.55, z))
	for z: float in [-HALF.y, HALF.y]:
		batch.bevel_box(steel, Vector3(HALF.x * 2.0, 0.26, 0.18), Transform3D(Basis.IDENTITY, Vector3(0.0, 3.0, z)), 0.03, false)
	for x: float in [-HALF.x, HALF.x]:
		batch.bevel_box(steel, Vector3(0.18, 0.26, HALF.y * 2.0), Transform3D(Basis.IDENTITY, Vector3(x, 3.0, 0.0)), 0.03, false)
	# Braces over the gates, on the faces that show.
	for s: float in [-1.0, 1.0]:
		for z: float in [-HALF.y, HALF.y]:
			batch.rod(steel, 0.045, Vector3(-s * HALF.x, 3.1, z), Vector3(s * HALF.x, STORE_Y, z))
		batch.rod(steel, 0.045, Vector3(HALF.x, 3.1, -s * HALF.y), Vector3(HALF.x, STORE_Y, s * HALF.y))
	# The platform's rails.
	for z: float in [-1.0, 1.0]:
		batch.box_at(iron, Vector3(0.12, STORE_Y, 0.16), Vector3(-HALF.x + 0.2, STORE_Y / 2.0, z), false)
		batch.box_at(FurnitureKit.bright_metal(), Vector3(0.06, STORE_Y, 0.05), Vector3(-HALF.x + 0.28, STORE_Y / 2.0, z), false)
	batch.build(self, "Tower")
	# The pit: springs and a black drop.
	var pit := MeshBatch.new()
	pit.box_at(LiftKit.void_black(), Vector3(DECK.x, 0.012, DECK.y), Vector3(0.0, 0.008, 0.0), false)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.1, 1.1]:
			pit.cylinder(MegablockKit.rusted_metal(), 0.1, 0.16, Transform3D(Basis.IDENTITY, Vector3(x, 0.08, z)), true, false, 10)
	for s: float in [-1.0, 1.0]:
		pit.box_at(MegablockKit.hazard_stripes(), Vector3(DECK.x + 0.5, 0.02, 0.24), Vector3(0.0, 0.012, s * (DECK.y / 2.0 + 0.14)), false)
		pit.box_at(MegablockKit.hazard_stripes(), Vector3(0.24, 0.02, DECK.y + 0.5), Vector3(s * (DECK.x / 2.0 + 0.14), 0.012, 0.0), false)
	pit.build(self, "Pit", false)


## An H-section column.
func _column(batch: MeshBatch, steel: Material, foot: Vector3, tall: float) -> void:
	var mid := foot + Vector3(0.0, tall / 2.0, 0.0)
	for s: float in [-1.0, 1.0]:
		batch.box_at(steel, Vector3(0.3, tall, 0.04), mid + Vector3(0.0, 0.0, s * 0.13), false)
	batch.box_at(steel, Vector3(0.05, tall, 0.24), mid, false)
	var y := 0.7
	while y < tall:
		for s: float in [-1.0, 1.0]:
			for side: float in [-1.0, 1.0]:
				batch.cylinder(LiftKit.dark(), 0.018, 0.02, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), mid + Vector3(side * 0.1, y - tall / 2.0, s * 0.155)), true, false, 6)
		y += 1.1


## Chain link all round to three metres, and folding gates front and side.
func _build_gates() -> void:
	var batch := MeshBatch.new()
	var mesh := MegablockKit.railing_mesh()
	var iron := LiftKit.dark()
	var steel := _paint()
	var wide := HALF * 2.0 - Vector2(0.3, 0.3)
	batch.quad(mesh, Vector2(wide.x, 2.8), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.45, -HALF.y)), Color.WHITE, true)
	batch.quad(mesh, Vector2(wide.x, 2.8), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.45, HALF.y)), Color.WHITE, true)
	batch.quad(mesh, Vector2(wide.y, 2.8), Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(HALF.x, 1.45, 0.0)), Color.WHITE, true)
	# The gates: bars and lazy tongs.
	for face in 2:
		var turn := Basis.IDENTITY if face == 0 else Basis(Vector3.UP, -PI / 2.0)
		var at := Transform3D(turn, Vector3(0.0, 0.0, -HALF.y - 0.05) if face == 0 else Vector3(HALF.x + 0.05, 0.0, 0.0))
		var half := (wide.x if face == 0 else wide.y) / 2.0 - 0.05
		var bars := 12
		for k in bars + 1:
			var x := lerpf(-half, half, float(k) / bars)
			batch.box(iron, Vector3(0.03, 2.6, 0.03), at * Transform3D(Basis.IDENTITY, Vector3(x, 1.38, 0.0)), false)
			if k < bars:
				var next := lerpf(-half, half, float(k + 1) / bars)
				for y: float in [0.5, 1.5]:
					batch.rod(iron, 0.01, at * Vector3(x, y, -0.02), at * Vector3(next, y + 0.75, -0.02))
					batch.rod(iron, 0.01, at * Vector3(x, y + 0.75, -0.03), at * Vector3(next, y, -0.03))
		for y: float in [0.1, 2.7]:
			batch.box(steel, Vector3(half * 2.0 + 0.1, 0.1, 0.08), at * Transform3D(Basis.IDENTITY, Vector3(0.0, y, 0.0)), false)
		batch.box(MegablockKit.hazard_stripes(), Vector3(half * 2.0, 0.3, 0.03), at * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.05, -0.03)), false)
	batch.add_solid(Vector3(HALF.x * 2.0, 3.2, 0.14), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.6, -HALF.y)))
	batch.add_solid(Vector3(HALF.x * 2.0, 3.2, 0.14), Transform3D(Basis.IDENTITY, Vector3(0.0, 1.6, HALF.y)))
	batch.add_solid(Vector3(0.14, 3.2, HALF.y * 2.0), Transform3D(Basis.IDENTITY, Vector3(HALF.x, 1.6, 0.0)))
	batch.build(self, "Gates")
	# You can see in through them, so the camera needn't mind them.
	get_node("GatesCollision").add_to_group(MeshBatch.CAMERA_IGNORES)


func _build_signs() -> void:
	var batch := MeshBatch.new()
	var iron := LiftKit.dark()
	# Across the front, for the atrium, and down the side, for the hall.
	batch.bevel_box(iron, Vector3(4.0, 0.94, 0.16), Transform3D(Basis.IDENTITY, Vector3(0.0, 3.62, -HALF.y - 0.2)), 0.04, false)
	batch.bevel_box(iron, Vector3(0.16, 0.94, 4.1), Transform3D(Basis.IDENTITY, Vector3(HALF.x + 0.2, 3.62, 0.0)), 0.04, false)
	for s: float in [-1.0, 1.0]:
		batch.box_at(MegablockKit.glow(ORANGE, 1.2), Vector3(3.86, 0.025, 0.02), Vector3(0.0, 3.62 + s * 0.41, -HALF.y - 0.285), false)
		batch.box_at(MegablockKit.glow(ORANGE, 1.2), Vector3(0.02, 0.025, 3.96), Vector3(HALF.x + 0.285, 3.62 + s * 0.41, 0.0), false)
	# The gate's own box: scales, and what they say.
	batch.bevel_box(MegablockKit.metal_panel(Color(0.3, 0.3, 0.3)), Vector3(0.2, 0.7, 0.5), Transform3D(Basis.IDENTITY, Vector3(HALF.x + 0.16, 1.5, HALF.y - 0.35)), 0.03, false)
	batch.box_at(LiftKit.void_black(), Vector3(0.01, 0.34, 0.42), Vector3(HALF.x + 0.264, 1.62, HALF.y - 0.35), false)
	batch.cylinder(MegablockKit.glow(LiftKit.RED, 2.5), 0.035, 0.03, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(HALF.x + 0.265, 1.28, HALF.y - 0.35)), true, false, 12)
	batch.build(self, "Signs", false)
	LiftKit.lettering(self, "貨物昇降機", Vector3(0.62, 3.68, -HALF.y - 0.29), 180.0, 0.5, ORANGE.lightened(0.25), false, false, true)
	LiftKit.led(self, "CARGO", Vector3(-1.32, 3.74, -HALF.y - 0.29), 180.0, 0.42, ORANGE)
	LiftKit.led(self, "NO PASSENGERS", Vector3(-1.32, 3.4, -HALF.y - 0.29), 180.0, 0.17, LiftKit.RED)
	LiftKit.lettering(self, "貨物専用", Vector3(HALF.x + 0.29, 3.74, 0.9), 90.0, 0.48, ORANGE.lightened(0.25), false, false, true)
	LiftKit.led(self, "FREIGHT ONLY", Vector3(HALF.x + 0.29, 3.36, 0.9), 90.0, 0.18, ORANGE)
	_status = LiftKit.led(self, "", Vector3(HALF.x + 0.29, 3.62, -1.0), 90.0, 0.34, ORANGE)
	LiftKit.led(self, "LIVE LOAD\nREFUSED", Vector3(HALF.x + 0.272, 1.62, HALF.y - 0.35), 90.0, 0.085, LiftKit.RED)
	LiftKit.plate(self, Vector3(HALF.x + 0.09, 2.2, -1.1), 90.0, "乗車厳禁", "DAGBORE COMBINE  BONDED STORE", 1.1, LiftKit.VERMILION, LiftKit.CREAM)
	LiftKit.plate(self, Vector3(0.9, 2.2, -HALF.y - 0.09), 180.0, "頭上注意", "MIND YOUR HEAD  MIND THE REST", 1.1, Color(0.66, 0.46, 0.08))


## The store: plate, ribs and rivets, with a hole in the floor the size of
## the platform.
func _build_store() -> void:
	var batch := MeshBatch.new()
	var plate := MegablockKit.metal_panel(Color(0.34, 0.33, 0.31))
	var iron := LiftKit.dark()
	var top := Megablock.CEILING - 0.01
	var tall := top - STORE_Y
	var mid := STORE_Y + tall / 2.0
	var out := HALF + Vector2(0.22, 0.22)
	for s: float in [-1.0, 1.0]:
		batch.box_at(plate, Vector3(out.x * 2.0, tall, 0.1), Vector3(0.0, mid, s * (out.y - 0.05)))
		for k in 5:
			var x := lerpf(-out.x + 0.14, out.x - 0.14, k / 4.0)
			batch.bevel_box(iron, Vector3(0.16, tall, 0.12), Transform3D(Basis.IDENTITY, Vector3(x, mid, s * (out.y + 0.03))), 0.03, false)
		# The floor of it, round the hole.
		batch.box_at(iron, Vector3(out.x * 2.0 - 0.2, 0.1, out.y - DECK.y / 2.0 - 0.14), Vector3(0.0, STORE_Y + 0.06, s * (out.y + DECK.y / 2.0 - 0.04) / 2.0), false)
		batch.box_at(iron, Vector3(out.x - DECK.x / 2.0 - 0.14, 0.1, DECK.y + 0.06), Vector3(s * (out.x + DECK.x / 2.0 - 0.04) / 2.0, STORE_Y + 0.061, 0.0), false)
		batch.box_at(MegablockKit.hazard_stripes(), Vector3(out.x * 2.0 + 0.04, 0.34, 0.03), Vector3(0.0, STORE_Y + 0.19, s * (out.y + 0.1)), false)
	batch.box_at(plate, Vector3(0.1, tall, out.y * 2.0 - 0.2), Vector3(out.x - 0.05, mid, 0.0))
	batch.box_at(MegablockKit.hazard_stripes(), Vector3(0.03, 0.34, out.y * 2.0 + 0.04), Vector3(out.x + 0.1, STORE_Y + 0.19, 0.0), false)
	for k in 5:
		var z := lerpf(-out.y + 0.14, out.y - 0.14, k / 4.0)
		batch.bevel_box(iron, Vector3(0.12, tall, 0.16), Transform3D(Basis.IDENTITY, Vector3(out.x + 0.03, mid, z)), 0.03, false)
	batch.box_at(LiftKit.void_black(), Vector3(out.x * 2.0 - 0.3, 0.02, out.y * 2.0 - 0.3), Vector3(0.0, top - 0.05, 0.0), false)
	# A plate to carry the sign on each face that shows, and lamps over it.
	batch.bevel_box(iron, Vector3(3.3, 1.1, 0.06), Transform3D(Basis.IDENTITY, Vector3(0.0, 7.45, -out.y - 0.12)), 0.02, false)
	batch.bevel_box(iron, Vector3(0.06, 1.1, 3.3), Transform3D(Basis.IDENTITY, Vector3(out.x + 0.12, 7.45, 0.0)), 0.02, false)
	for k in 3:
		batch.box_at(MegablockKit.glow(LiftKit.RED, 1.4), Vector3(0.24, 0.07, 0.06), Vector3(-1.0 + k, 8.2, -out.y - 0.12), false)
		batch.box_at(MegablockKit.glow(LiftKit.RED, 1.4), Vector3(0.06, 0.07, 0.24), Vector3(out.x + 0.12, 8.2, -1.0 + k), false)
	batch.build(self, "Store")
	for face in 2:
		var at := Vector3(0.0, 7.45, -out.y - 0.155) if face == 0 else Vector3(out.x + 0.155, 7.45, 0.0)
		var rot := 180.0 if face == 0 else 90.0
		LiftKit.lettering(self, "保税倉庫", at + Vector3(0.0, 0.16, 0.0), rot, 0.66, LiftKit.CREAM)
		UnclaimedKit.words(self, "DAGBORE BONDED STORE", at + Vector3(0.0, -0.36, 0.0), rot, 0.2, LiftCore.YELLOW * 1.4, UnclaimedKit.STENCIL)


# --- What moves -----------------------------------------------------------------

func _build_deck() -> void:
	_deck = Node3D.new()
	_deck.name = "Deck"
	_deck.position.y = LOW
	add_child(_deck)
	var batch := MeshBatch.new()
	var steel := _paint()
	var iron := LiftKit.dark()
	batch.bevel_box(iron, Vector3(DECK.x, 0.2, DECK.y), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.0)), 0.03, false)
	batch.box_at(MegablockKit.floor_grate(), Vector3(DECK.x - 0.1, 0.012, DECK.y - 0.1), Vector3(0.0, 0.106, 0.0), false)
	for s: float in [-1.0, 1.0]:
		batch.box_at(MegablockKit.hazard_stripes(), Vector3(DECK.x, 0.16, 0.02), Vector3(0.0, 0.0, s * (DECK.y / 2.0 + 0.01)), false)
		batch.box_at(MegablockKit.hazard_stripes(), Vector3(0.02, 0.16, DECK.y), Vector3(s * (DECK.x / 2.0 + 0.01), 0.0, 0.0), false)
		# The sling it hangs from.
		batch.bevel_box(steel, Vector3(0.16, 3.1, 0.2), Transform3D(Basis.IDENTITY, Vector3(-DECK.x / 2.0 + 0.1, 1.6, s * 1.0)), 0.03, false)
		batch.rod(steel, 0.035, Vector3(-DECK.x / 2.0 + 0.1, 3.05, s * 1.0), Vector3(DECK.x / 2.0 - 0.1, 0.1, s * 1.7))
	batch.bevel_box(steel, Vector3(0.2, 0.24, 2.4), Transform3D(Basis.IDENTITY, Vector3(-DECK.x / 2.0 + 0.1, 3.1, 0.0)), 0.03, false)
	batch.box_at(MegablockKit.glow(Color(1.0, 0.72, 0.35), 3.0), Vector3(0.04, 0.08, 1.4), Vector3(-DECK.x / 2.0 + 0.2, 2.9, 0.0), false)
	batch.build(_deck, "Platform")
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.66, 0.3)
	light.light_energy = 5.0
	light.omni_range = 7.0
	light.position = Vector3(-0.9, 2.7, 0.0)
	_deck.add_child(light)
	_light = light
	_loads = [_bonded(), _drums(), _machine()]
	for i in _loads.size():
		_loads[i].visible = i == _load
	LiftKit.keep(_deck)
	# The counterweight passes it going the other way, two falls of rope to one.
	_weight = Node3D.new()
	_weight.name = "Counterweight"
	_weight.position = Vector3(0.9, 4.9, HALF.y - 0.16)
	add_child(_weight)
	var slab := MeshBatch.new()
	slab.bevel_box(MegablockKit.rusted_metal(), Vector3(1.3, 1.5, 0.16), Transform3D.IDENTITY, 0.03, false)
	slab.box_at(MegablockKit.hazard_stripes(), Vector3(1.3, 0.16, 0.18), Vector3(0.0, -0.66, 0.0), false)
	slab.build(_weight, "Slab", false)
	LiftKit.keep(_weight)
	# Its ropes, a metre long and stretched to fit.
	_ropes = Node3D.new()
	_ropes.name = "Ropes"
	add_child(_ropes)
	var ropes := MeshBatch.new()
	for s: float in [-1.0, 1.0]:
		ropes.rod(FurnitureKit.bright_metal(), 0.02, Vector3(s * 0.3, 0.0, 0.0), Vector3(s * 0.3, 1.0, 0.0))
	ropes.build(_ropes, "Pair", false)
	LiftKit.keep(_ropes)


func _new_load(node_name: String) -> Node3D:
	var root := Node3D.new()
	root.name = node_name
	root.position.y = 0.11
	_deck.add_child(root)
	return root


## Steel-banded crates with the company's stencil on.
func _bonded() -> Node3D:
	var root := _new_load("Bonded")
	var batch := MeshBatch.new()
	var wood := MegablockKit.metal_panel(Color(0.34, 0.4, 0.32))
	for spec: Array in [
		[Vector3(0.35, 0.55, -0.7), Vector3(1.5, 1.1, 1.3), 0.06],
		[Vector3(0.3, 0.5, 0.85), Vector3(1.6, 1.0, 1.2), -0.05],
		[Vector3(0.4, 1.5, -0.55), Vector3(1.1, 0.8, 1.0), 0.2],
	]:
		var size: Vector3 = spec[1]
		var at := Transform3D(Basis(Vector3.UP, spec[2]), spec[0])
		batch.bevel_box(wood, size, at, 0.03, false)
		for k: float in [-0.32, 0.32]:
			batch.box(LiftKit.dark(), Vector3(0.07, size.y + 0.02, size.z + 0.02), at * Transform3D(Basis.IDENTITY, Vector3(size.x * k, 0.0, 0.0)), false)
			batch.box(LiftKit.dark(), Vector3(size.x + 0.02, 0.06, size.z + 0.02), at * Transform3D(Basis.IDENTITY, Vector3(0.0, size.y * k, 0.0)), false)
	batch.build(root, "Crates")
	UnclaimedKit.words(root, "BONDED", Vector3(1.13, 0.6, -0.66), 93.5, 0.24, Color(0.7, 0.62, 0.45), UnclaimedKit.STENCIL)
	UnclaimedKit.words(root, "DAGBORE", Vector3(0.28, 0.55, -1.375), 183.5, 0.24, Color(0.7, 0.62, 0.45), UnclaimedKit.STENCIL)
	UnclaimedKit.words(root, "DAGBORE", Vector3(1.125, 0.5, 0.9), 87.0, 0.22, Color(0.7, 0.62, 0.45), UnclaimedKit.STENCIL)
	return root


## Oil drums on a pallet.
func _drums() -> Node3D:
	var root := _new_load("Drums")
	var batch := MeshBatch.new()
	batch.bevel_box(MegablockKit.rusted_metal(), Vector3(2.0, 0.12, 2.6), Transform3D(Basis.IDENTITY, Vector3(0.35, 0.07, 0.0)), 0.02, false)
	for row in 2:
		for k in 4:
			var at := Vector3(-0.1 + row * 0.86, 0.58, -1.0 + k * 0.67)
			var tone := LiftKit.vermilion() if (row + k) % 3 == 0 else LiftKit.green()
			batch.cylinder(tone, 0.3, 0.9, Transform3D(Basis.IDENTITY, at), true, false, 16)
			for y: float in [-0.44, -0.14, 0.14, 0.44]:
				batch.cylinder(LiftKit.dark(), 0.315, 0.03, Transform3D(Basis.IDENTITY, at + Vector3(0.0, y, 0.0)), true, false, 16)
	batch.build(root, "Drums")
	return root


## Something for a seam, under a sheet.
func _machine() -> Node3D:
	var root := _new_load("Machine")
	var batch := MeshBatch.new()
	var sheet := FurnitureKit.cloth(Color(0.2, 0.23, 0.2))
	var shape := PackedVector2Array([Vector2(-1.4, 0.0), Vector2(1.4, 0.0), Vector2(1.3, 0.9), Vector2(0.6, 1.25), Vector2(0.2, 2.0), Vector2(-0.5, 2.05), Vector2(-0.9, 1.3), Vector2(-1.3, 1.0)])
	batch.prism(sheet, shape, 1.5, Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0.35, 0.02, 0.0)), false)
	for z: float in [-0.9, -0.1, 0.8]:
		batch.rod(LiftKit.dark(), 0.02, Vector3(1.12, 0.0, z), Vector3(1.12, 1.0 + 0.3 * (1.0 - absf(z)), z))
	batch.build(root, "Sheet")
	UnclaimedKit.words(root, "SEAM 9", Vector3(1.125, 0.55, 0.3), 90.0, 0.3, Color(0.6, 0.55, 0.42), UnclaimedKit.STENCIL)
	return root


## The sheaves the cables run over, high on the side of the store.
func _build_head() -> void:
	for k in 2:
		var wheel := Node3D.new()
		wheel.name = "Sheave%d" % k
		wheel.position = Vector3(HALF.x + 0.42, 9.2, -0.9 + 1.8 * k)
		add_child(wheel)
		var batch := MeshBatch.new()
		var flat_on := Basis(Vector3.BACK, PI / 2.0)
		batch.cylinder(LiftKit.vermilion(), 0.56, 0.1, Transform3D(flat_on, Vector3.ZERO), false, false, 24)
		for s: float in [-1.0, 1.0]:
			batch.cylinder(LiftKit.vermilion(), 0.62, 0.03, Transform3D(flat_on, Vector3(s * 0.06, 0.0, 0.0)), true, false, 24)
			# Spokes, painted on so you can see it turning.
			for a in 3:
				batch.box(LiftKit.cream(), Vector3(0.012, 1.1, 0.09), Transform3D(Basis(Vector3.RIGHT, a * PI / 3.0), Vector3(s * 0.082, 0.0, 0.0)), false)
			batch.cylinder(LiftKit.dark(), 0.12, 0.05, Transform3D(flat_on, Vector3(s * 0.09, 0.0, 0.0)), true, false, 12)
		batch.build(wheel, "Wheel", false)
		_wheels.append(wheel)
		LiftKit.keep(wheel, 45.0)


# --- Running --------------------------------------------------------------------

func _process(delta: float) -> void:
	_clock += delta
	if _technician == null and phase == Phase.AWAY and _is_awaited():
		_load_technician()
	elif _technician and phase == Phase.LOADING:
		# It doesn't go up again till they've been seen to.
		_clock = 0.0 if not DialogueState.has_flag(LiftQuest.TECH_FOUND) else _clock
	match phase:
		Phase.LOADING:
			if _clock > WAIT:
				_enter(Phase.WARNING_UP)
		Phase.WARNING_UP, Phase.WARNING_DOWN:
			LiftKit.light_bulb(_lamps, fmod(_clock, 0.7) < 0.4)
			if _clock > WARN:
				_enter(Phase.RISING if phase == Phase.WARNING_UP else Phase.LOWERING)
		Phase.RISING, Phase.LOWERING:
			LiftKit.light_bulb(_lamps, fmod(_clock, 0.7) < 0.4)
			var t := clampf(_clock / RIDE, 0.0, 1.0)
			_lift_to(t if phase == Phase.RISING else 1.0 - t)
			if t >= 1.0:
				_enter(Phase.AWAY if phase == Phase.RISING else Phase.LOADING)
		Phase.AWAY:
			if _clock > AWAY:
				_enter(Phase.WARNING_DOWN)


## `t` is how far up, 0 to 1: it eases off and sets down.
func _lift_to(t: float) -> void:
	var eased := t * t * (3.0 - 2.0 * t)
	var y := lerpf(LOW, HIGH, lerpf(t, eased, 0.6))
	var moved := y - _deck.position.y
	_deck.position.y = y
	_weight.position.y = 0.95 + (HIGH - y) * 0.65
	_ropes.position = _weight.position + Vector3(0.0, 0.7, 0.0)
	_ropes.scale.y = STORE_Y + 0.1 - _ropes.position.y
	# Nothing of it shows once it's in the store.
	_light.visible = y < STORE_Y - 1.0
	for wheel in _wheels:
		wheel.rotate_x(moved / 0.56)


func _enter(next: Phase) -> void:
	phase = next
	_clock = 0.0
	_beacon.visible = next != Phase.LOADING and next != Phase.AWAY
	_status.text = {
		Phase.LOADING: "荷積中\nLOADING", Phase.WARNING_UP: "警告\nSTAND CLEAR", Phase.RISING: "上昇中\nRISING",
		Phase.AWAY: "倉庫\nAT STORE", Phase.WARNING_DOWN: "警告\nSTAND CLEAR", Phase.LOWERING: "下降中\nLOWERING",
	}[next]
	FurnitureKit.fit_label(_status, Vector2(1.7, 0.66))
	match next:
		Phase.LOADING:
			_lift_to(0.0)
			_ride.stop()
			LiftKit.light_bulb(_lamps, false)
			if is_inside_tree() and Engine.get_process_frames() > 2:
				LiftKit.sound(self, "gear_home", Vector3(0.0, 0.5, 0.0), 0.0, 26.0)
		Phase.WARNING_UP, Phase.WARNING_DOWN:
			var horn := WorldSounds.emitter(self, -9.0, 4.3, 34.0)
			horn.stream = load("res://assets/audio/dagbore/klaxon.ogg")
			horn.finished.connect(horn.queue_free)
			horn.play()
		Phase.RISING, Phase.LOWERING:
			LiftKit.sound(self, "contactor", Vector3(0.0, 3.0, 0.0), 0.0, 24.0)
			_ride.play()
		Phase.AWAY:
			_ride.stop()
			LiftKit.light_bulb(_lamps, false)
			LiftKit.sound(self, "gear_home", Vector3(0.0, 7.0, 0.0), -4.0, 26.0)
			# Whatever comes down isn't what went up.
			if _technician:
				_technician.queue_free()
				_technician = null
			_load = (_load + 1) % _loads.size()
			for i in _loads.size():
				_loads[i].visible = i == _load


## It's after curfew, and somebody's been told to be here.
func _is_awaited() -> bool:
	var clock := HiveClock.find(get_tree())
	return DialogueState.has_flag("who_signed_told") and not DialogueState.has_flag(LiftQuest.TECH_FOUND) and clock != null and clock.curfew


## In a white suit, on their side, with three empty bottles, a camera that's
## still on its stand, and a case.
func _load_technician() -> void:
	for each in _loads:
		each.visible = false
	_technician = _new_load("Technician")
	_technician.visible = true
	var model := CharacterModel.new()
	model.name = "Model"
	model.model_path = Npc.MODEL_PATH
	model.extra_clips_path = Npc.CLIPS_PATH
	model.position = Vector3(0.9, 0.0, -0.5)
	model.rotation.y = 1.9
	_technician.add_child(model)
	var clips: Array[String] = []
	clips.assign(Npc.ACTIONS["death"][0])
	model.add_action("death", clips, false)
	NpcLook.apply(model, {
		"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short"], "top": Color(1.9, 1.95, 1.85), "boots": Color(0.9, 0.9, 0.85),
		"wraps": Color(0.9, 0.92, 0.87), "skin": Color(0.72, 0.8, 0.74), "bald": true, "height": 0.98, "build": 0.95,
		"face": NpcCast.face_for({"seed": 4242, "race": "asian", "age": 0.3}), "gear": [["respirator", DraxKit.BONE], ["hood_wrap", DraxKit.BONE]],
	})
	model.hold_end("death")
	for spot: Array in [[Vector3(-0.5, 0.0, 0.9), 0.0], [Vector3(-0.15, 0.0, 1.1), 0.5], [Vector3(0.3, 0.14, 1.3), PI / 2.0]]:
		var stand := Basis(Vector3.BACK, spot[1]) if spot[1] > 1.0 else Basis(Vector3.UP, PI / 2.0 + spot[1])
		DraxKit.cylinder(_technician, Transform3D(stand, spot[0]))
	var batch := MeshBatch.new()
	# The camera, looking at where there isn't anything now.
	var eye := Vector3(0.3, 1.35, -1.35)
	for k in 3:
		batch.rod(LiftKit.dark(), 0.014, eye, Vector3(eye.x + cos(k * TAU / 3.0) * 0.36, 0.0, eye.z + sin(k * TAU / 3.0) * 0.36))
	batch.bevel_box(DraxKit.bone(), Vector3(0.24, 0.16, 0.12), Transform3D(Basis.IDENTITY, eye + Vector3(0.0, 0.08, 0.0)), 0.02, false)
	batch.cylinder(LiftKit.dark(), 0.045, 0.1, Transform3D(Basis(Vector3.BACK, PI / 2.0), eye + Vector3(0.16, 0.08, 0.0)), true, false, 16)
	batch.bevel_box(DraxKit.bone(), Vector3(0.5, 0.16, 0.36), Transform3D(Basis(Vector3.UP, 0.4), Vector3(1.15, 0.08, 0.55)), 0.03, false)
	batch.build(_technician, "Things", false)
	DraxKit.patch(_technician, Vector3(1.36, 0.1, 0.47), 113.0, 0.1)
	_load = -1


func _refuse(player: Node) -> void:
	if _technician and phase == Phase.LOADING and not DialogueState.has_flag(LiftQuest.TECH_FOUND):
		_find_technician(player)
		return
	LiftKit.sound(self, "relay_2", Vector3(HALF.x, 1.5, 1.5), -2.0, 14.0)
	if player.has_signal("message"):
		player.emit_signal("message", REFUSED[_tries % REFUSED.size()])
	_tries += 1


## The gate lets go: it isn't a live load, and it never was weighed as one.
func _find_technician(player: Node) -> void:
	DialogueState.set_flag(LiftQuest.TECH_FOUND)
	LiftKit.sound(self, "gear_home", Vector3(HALF.x, 1.5, 0.0), 0.0, 20.0)
	(player.inventory as Inventory).add("drax_case", 1)
	player.message.emit("DEAD LOAD, 71 KG, says the plate, and for once the gate lets go. A technician in a sealed white suit, three days gone. The neck seal's split. Three empty bottles, a camera on a stand, and a white case. Every one of them has the same patch ground off it: six sides, with a drop hanging out of the bottom. You take the case.")
