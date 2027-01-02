class_name OreDrives
extends MineWorkings
## Wherever Dagbore send you down Deep Shaft 7 once the first shift's story is
## over: a string of ROOMS joined by drives, laid out from a number that's
## rolled for each shift, so it's a different place every time. The ore's in
## the walls (OreSeam) and DagboreShift.QUOTA pieces of it is a shift; what
## else is waiting down there is up to `events`.
##
## Leaving and coming back in the same shift finds it as it was: the number,
## the seams that are gone and what's happened are DagboreShift's to keep.

## What kinds of room there are: how long, half as wide, and how high.
const ROOMS := {
	"gallery": {"long": 19.0, "half": 6.8, "tall": 5.4, "seams": 4},
	"chasm": {"long": 27.0, "half": 12.0, "tall": 15.0, "seams": 3},
	"flooded": {"long": 17.0, "half": 7.6, "tall": 5.2, "seams": 3},
	"grotto": {"long": 14.0, "half": 6.8, "tall": 8.4, "seams": 4},
	"old_works": {"long": 16.0, "half": 6.4, "tall": 5.4, "seams": 3},
	"fault": {"long": 18.0, "half": 3.5, "tall": 15.0, "seams": 3},
}
## Things that can happen, as bits: in `shaft_events` once they have.
enum Event { STEAM = 1, POWER = 2, RATS = 4, HAND = 8, STASH = 16, BLAST = 32, CHARGE = 64 }
const EVENTS: Array[int] = [Event.STEAM, Event.POWER, Event.RATS, Event.HAND, Event.STASH, Event.BLAST]
const EVENTS_A_SHIFT := 3
const START := 9.0
const FLOODS := 1
const NAMES: Array[String] = ["The Long Gut", "Widow's Cut", "Old Marrow", "The Sump", "Tithe Drive", "Number Nine Rib", "The Low Choir", "Saint's Throat", "Cold Comfort", "The Overtime", "Bailiff's Reach", "Little Mercy", "The Undersleep", "Quota Lane"]
const LOOT: Array = [["ration_bar", 3], ["batteries", 2], ["bandage_roll", 2], ["kaff_can", 2], ["shochu", 1], ["lockpick", 2], ["moramend", 1], ["kronos", 1]]

## The rooms this shift, in order: {kind, from, to, half, tall}.
var rooms: Array[Dictionary] = []
var seams: Array[OreSeam] = []
var events: Array[int] = []
var length := 100.0
var steam: SteamLeak
var generator: MineGenerator
var big_fall: BlastFall
var charges: DagboreSpot
var hand: TrappedHand
var stash: DagboreSpot

var _rng := RandomNumberGenerator.new()
var _bends := Vector4.ZERO
var _steam_at := -100.0
var _fall_at := -100.0
var _outage := false
var _rats_after := 0
var _outage_after := 0


func _init() -> void:
	name = "OreDrives"


## This shift's number, rolled the first time it's asked for. Never the
## same first room as last time.
static func todays_seed() -> int:
	if not DagboreShift.flag("shaft_seed"):
		var last := int(DialogueState.flags.get("shaft_last", -1))
		var roll := randi() % 1000000
		while _first_room(roll) == last:
			roll = randi() % 1000000
		DialogueState.flags["shaft_seed"] = roll
		DialogueState.flags["shaft_last"] = _first_room(roll)
	return int(DialogueState.flags["shaft_seed"])


## What the hands call it.
static func drive_name() -> String:
	return NAMES[todays_seed() % NAMES.size()]


static func _first_room(number: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = number
	return ROOMS.keys().find(_deal(ROOMS.keys(), rng)[0])


## `things` in an order `rng` picks.
static func _deal(things: Array, rng: RandomNumberGenerator) -> Array:
	var left := things.duplicate()
	var dealt := []
	while not left.is_empty():
		dealt.append(left.pop_at(rng.randi() % left.size()))
	return dealt


static func _happened(event: int) -> bool:
	return int(DialogueState.flags.get("shaft_events", 0)) & event != 0


# --- Laying it out ---------------------------------------------------------------

func _lay_out() -> void:
	_rng.seed = todays_seed()
	var kinds := _deal(ROOMS.keys(), _rng).slice(0, 4)
	events.assign(_deal(EVENTS, _rng).slice(0, EVENTS_A_SHIFT))
	_bends = Vector4(_rng.randf_range(1.2, 2.4), _rng.randf() * TAU, _rng.randf_range(2.0, 4.5), _rng.randf() * TAU)
	var d := START
	var drives: Array[Vector2] = []
	for kind: String in kinds:
		var spec: Dictionary = ROOMS[kind]
		var drive := _rng.randf_range(11.0, 15.0)
		drives.append(Vector2(d, d + drive))
		d += drive
		rooms.append({"kind": kind, "from": d, "to": d + float(spec["long"]), "half": float(spec["half"]) * _rng.randf_range(0.92, 1.1), "tall": float(spec["tall"]) * _rng.randf_range(0.92, 1.1)})
		if kind == "chasm":
			chasm = Vector2(d + 9.0, d + 19.0)
		d += float(spec["long"])
	if Event.STEAM in events:
		var drive: Vector2 = drives[_rng.randi_range(1, 2)]
		_steam_at = drive.y - 3.0
	if Event.BLAST in events:
		# A pocket walled off at the far end, worth the bother.
		_fall_at = d + 6.0
		d += 10.0
		rooms.append({"kind": "pocket", "from": d, "to": d + 10.0, "half": 5.0, "tall": 5.4})
		d += 10.0
	length = d + 1.5
	_rats_after = _rng.randi_range(3, 5)
	_outage_after = _rng.randi_range(2, 4)
	_outage = Event.POWER in events


## See MineWorkings.shape().
func shape(d: float) -> Vector3:
	var half := lerpf(5.4, 2.7, smoothstep(6.5, 10.0, d))
	var tall := lerpf(5.6, 3.5, smoothstep(6.0, 10.0, d))
	for room in rooms:
		var inside := smoothstep(float(room["from"]) - 1.5, float(room["from"]) + 2.5, d) * (1.0 - smoothstep(float(room["to"]) - 2.5, float(room["to"]) + 1.5, d))
		half = lerpf(half, room["half"], inside)
		tall = lerpf(tall, room["tall"], inside)
	var bend := (_bends.x * sin(d * 0.075 + _bends.y) + _bends.z * sin(d * 0.034 + _bends.w)) * smoothstep(8.0, 24.0, d)
	return Vector3(bend, half, tall)


func _build() -> void:
	_lay_out()
	var gaps: Array[Vector2] = []
	if chasm != Vector2.ZERO:
		gaps.append(chasm)
	rock = RockKit.tunnel(self, length, shape, todays_seed(), gaps)
	_build_landing()
	_build_sign()
	_place_events()
	_place_seams()
	for thing: Node3D in [generator, hand, stash, charges]:
		if thing:
			_taken.append(thing.position)
	for seam in seams:
		_taken.append(seam.position)
	_furnish_drives()
	for i in rooms.size():
		_furnish(rooms[i], i)
	var counter := HaulCounter.new()
	counter.drive = drive_name()
	add_child(counter)
	refresh()


func _room(kind: String) -> Dictionary:
	for room in rooms:
		if room["kind"] == kind:
			return room
	return {}


static func _middle(room: Dictionary) -> float:
	return (float(room["from"]) + float(room["to"])) / 2.0


# --- State --------------------------------------------------------------------------

## Puts the place as DagboreShift says it's been left. Quiet.
func refresh() -> void:
	var gone := int(DialogueState.flags.get("shaft_seams", 0))
	for seam in seams:
		if gone & (1 << seam.index):
			seam.set_mined()
	if steam and _happened(Event.STEAM):
		steam.set_shut()
	if big_fall:
		big_fall.has_charge = _happened(Event.CHARGE)
		if _happened(Event.BLAST):
			big_fall.set_clear()
	if generator:
		if _happened(Event.POWER):
			generator.set_running()
		elif chasm != Vector2.ZERO or DagboreShift.mined() >= _outage_after:
			_go_dark()
	if chasm != Vector2.ZERO and (generator == null or _happened(Event.POWER)):
		_set_bridge_down()
	_update_digging()


func _update_digging() -> void:
	var kitted := DagboreShift.flag("shaft_kit")
	for seam in seams:
		seam.can_dig = kitted
	if big_fall:
		big_fall.can_dig = kitted
	if hand:
		hand.can_dig = kitted


## See MineWorkings.work_position().
func work_position() -> Vector3:
	if DagboreShift.mined() < DagboreShift.QUOTA:
		for seam in seams:
			if not seam.is_mined:
				return seam.marker_position()
	return cage.marker_position()


func _on_mined(seam: OreSeam) -> void:
	_shift.ore_mined(seam)
	var count := DagboreShift.mined()
	if Event.RATS in events and not _happened(Event.RATS) and count >= _rats_after:
		_shift.shaft_event(Event.RATS)
		_send_rats(-seam.position.z)
	elif generator and chasm == Vector2.ZERO and not _happened(Event.POWER) and count >= _outage_after and not _is_dark():
		await get_tree().create_timer(1.2).timeout
		await _lamps_die([0, FLOODS])
		_say_to_player("There go the lamps. There'll be a generator down here somewhere")


func _is_dark() -> bool:
	return not (_lamps[0][0] as Light3D).visible


func _go_dark() -> void:
	# Over the chasm, only what's past the near edge is off.
	if chasm != Vector2.ZERO:
		for lamp: Array in _lamps:
			if -(lamp[0] as Node3D).position.z > chasm.x - 5.0 or lamp[3] == FLOODS:
				_set_lamp(lamp, false)
	else:
		_set_power(false)


func _on_generator() -> void:
	_shift.shaft_event(Event.POWER)
	await get_tree().create_timer(1.4).timeout
	if chasm != Vector2.ZERO:
		var room := _room("chasm")
		_reveal(at(float(room["half"]) * 0.62, chasm.x - 7.0, 5.0), at(-2.0, chasm.y + 2.0, 4.0), [FLOODS, 0], func() -> void: pass)
		return
	for lamp: Array in _lamps:
		_set_lamp(lamp, true)
		await get_tree().create_timer(0.12).timeout


## Out of the dark a way off, on the player's side of any chasm.
func _send_rats(from: float) -> void:
	await get_tree().create_timer(1.6).timeout
	var spots: Array[Vector2] = []
	var far := from + 13.0 if from + 13.0 < length - 4.0 and (_fall_at < 0.0 or from + 13.0 < _fall_at - 2.0 or big_fall.is_clear) else from - 13.0
	if chasm != Vector2.ZERO:
		var over := from > chasm.y
		if over != (far > chasm.y) or (far > chasm.x - 2.0 and far < chasm.y + 2.0):
			far = from - 13.0 if far > from else from + 13.0
		far = maxf(far, chasm.y + 2.0) if over else minf(far, chasm.x - 2.0)
	if steam and not steam.is_shut and from < _steam_at:
		far = minf(far, _steam_at - 2.0)
	for i in 1 + randi() % 3:
		spots.append(Vector2(-1.0 + i, clampf(far + i * 0.9, 6.0, length - 3.0)))
	_say(SOUNDS + "rockfall_1.ogg", at(0.0, spots[0].y, 1.5), 3.0)
	_say_to_player("Something's come out of the rock")
	_add_rats(spots)
	await get_tree().create_timer(0.8).timeout
	_provoke()


func _say_to_player(text: String) -> void:
	var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP)
	if player:
		player.emit_signal("message", text)


# --- What happens -------------------------------------------------------------------

func _place_events() -> void:
	if Event.STEAM in events:
		steam = _steam_leak(_steam_at)
		steam.shut.connect(func() -> void: _shift.shaft_event(Event.STEAM))
	if _outage:
		generator = MineGenerator.new()
		generator.name = "Generator"
		if chasm != Vector2.ZERO:
			generator.position = at(float(_room("chasm")["half"]) * 0.5, chasm.x - 3.4)
			generator.rotation.y = -0.5
		else:
			# In the second room, against the wall.
			var room := rooms[1]
			var spot := rock.wall(_middle(room), 1.0, 0.6)
			generator.position = Vector3(spot.origin.x, 0.0, spot.origin.z) + spot.basis.z * 2.6
			generator.rotation.y = -PI / 2.0
		generator.started.connect(_on_generator)
		add_child(generator)
	if Event.BLAST in events:
		big_fall = _fall(_fall_at, _rng.randi() % 1000, BlastFall.new()) as BlastFall
		big_fall.label = "great rockfall"
		big_fall.refusal = "Too big for a pick. There's a crate of cutting charges back there, if you want what's behind it"
		big_fall.cleared.connect(func() -> void:
			_shift.shaft_event(Event.BLAST)
			_tremor_in = 3.0)
		charges = _charge_crate(at(-1.6, _fall_at - 4.6), 14.0, _take_charge)
	var spare: Array = _deal(rooms.filter(func(room: Dictionary) -> bool: return room["kind"] in ["gallery", "old_works", "grotto", "flooded"]), _rng)
	if Event.HAND in events and not spare.is_empty():
		var room: Dictionary = spare.pop_back()
		hand = TrappedHand.new()
		hand.name = "Trapped"
		hand.rng_seed = todays_seed() + 5
		hand.is_free = _happened(Event.HAND)
		hand.position = at(-float(room["half"]) * 0.5, _middle(room) + 2.0)
		hand.freed.connect(_on_freed)
		add_child(hand)
	if Event.STASH in events and not spare.is_empty():
		var room: Dictionary = spare.pop_back()
		var spot := at(float(room["half"]) * 0.62, _middle(room) + 1.0)
		GrimeKit.model(self, "old_military_crate", spot, 30.0)
		stash = DagboreSpot.new()
		stash.name = "Stash"
		stash.verb = "Search"
		stash.label = "Hidden crate"
		stash.size = Vector3(1.8, 2.0, 1.8)
		stash.marker = Vector3(0.0, 0.8, 0.0)
		stash.position = spot
		stash.use = _search
		add_child(stash)


func _take_charge(player: Node) -> void:
	if big_fall.is_clear or big_fall.is_lit:
		player.message.emit("Leave the rest. You've made your hole")
	elif big_fall.has_charge:
		player.message.emit("One's plenty. One's possibly too many")
	else:
		big_fall.has_charge = true
		_shift.shaft_event(Event.CHARGE)
		player.message.emit("Taken: one cutting charge. Set it on the big fall, then be somewhere else")


func _search(player: Node) -> void:
	if _happened(Event.STASH):
		player.message.emit("Empty. You made sure of that")
		return
	var inventory := player.get("inventory") as Inventory
	var found: PackedStringArray = []
	var rng := RandomNumberGenerator.new()
	rng.seed = todays_seed() + 77
	for entry: Array in _deal(LOOT, rng).slice(0, 2):
		var count := inventory.add(entry[0], entry[1])
		if count > 0:
			found.append("%s x%d" % [Items.display_name(entry[0]), count])
	if found.is_empty():
		player.message.emit("There's somebody's stash in here, and no room in your pack for it")
		return
	_shift.shaft_event(Event.STASH)
	player.message.emit("Somebody's rainy day: %s" % ", ".join(found))


func _on_freed(_by: TrappedHand) -> void:
	_shift.hand_freed(Ores.ALIEN[todays_seed() % Ores.ALIEN.size()])


# --- Ore ------------------------------------------------------------------------------

## Seams down both walls, wherever you can get at them.
func _place_seams() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = todays_seed() + 1
	var spots: Array = []
	for room in rooms:
		if room["kind"] == "pocket":
			continue
		var count := int(ROOMS[room["kind"]]["seams"])
		for i in count:
			var d := lerpf(float(room["from"]) + 2.0, float(room["to"]) - 2.0, (i + rng.randf_range(0.2, 0.8)) / count)
			spots.append([d, -1.0 if (i + int(room["from"])) % 2 == 0 else 1.0, 1.8 if room["kind"] == "grotto" else 1.0, 1 if rng.randf() < 0.8 else 2])
	# One in the first drive, to start you off, and one in another.
	spots.append([START + 5.0, -1.0 if rng.randf() < 0.5 else 1.0, 1.0, 1])
	spots.append([float(rooms[2]["from"]) - 7.0, -1.0 if rng.randf() < 0.5 else 1.0, 1.0, 1])
	if Event.BLAST in events:
		var pocket: Dictionary = rooms.back()
		for i in 3:
			spots.append([float(pocket["from"]) + 3.0 + i * 2.2, -1.0 if i % 2 == 0 else 1.0, 30.0, 2])
	spots.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for spot: Array in spots:
		var d := _clear_of_fittings(spot[0], spot[1])
		var seam := OreSeam.new()
		seam.name = "Seam%d" % seams.size()
		seam.index = seams.size()
		seam.ore = Ores.pick(rng, spot[2])
		seam.pieces = spot[3]
		seam.rng_seed = todays_seed() + 100 + seams.size()
		seam.transform = rock.wall(d, spot[1], rng.randf_range(1.1, 1.45))
		seam.mined.connect(_on_mined)
		add_child(seam)
		seams.append(seam)


## The nearest place to `d` on that wall that you can get at and that nothing
## else has taken.
func _clear_of_fittings(d: float, side: float) -> float:
	for off: float in [0.0, 1.5, -1.5, 3.0, -3.0, 4.5, -4.5, 6.0, -6.0, 7.5, -7.5, 9.0, -9.0]:
		if _is_free(d + off, side):
			return d + off
	return d


func _is_free(d: float, side: float) -> bool:
	if d < START + 1.0 or d > length - 2.5:
		return false
	if chasm != Vector2.ZERO and d > chasm.x - 1.8 and d < chasm.y + 2.0:
		return false
	if absf(d - _steam_at) < 2.2 or absf(d - _fall_at) < 2.6:
		return false
	if side > 0.0 and absf(d - (_steam_at - 3.8)) < 2.0:
		return false
	if side < 0.0 and absf(d - (_fall_at - 4.6)) < 1.8:
		return false
	if generator and side > 0.0 and absf(d + generator.position.z) < 3.0:
		return false
	return seams.all(func(seam: OreSeam) -> bool: return absf(d + seam.position.z) > 2.6 or signf(seam.basis.z.x) == side)


# --- Rooms --------------------------------------------------------------------------------

func _build_sign() -> void:
	var spot := rock.wall(7.6, 1.0, 2.5)
	var root := Node3D.new()
	root.name = "DriveSign"
	root.transform = Transform3D(Basis(Vector3.UP, -PI / 2.0 + 0.3), spot.origin + spot.basis.z * 0.5)
	add_child(root)
	var batch := MeshBatch.new()
	batch.box(MegablockKit.metal_panel(Color(0.2, 0.17, 0.13)), Vector3(2.5, 0.9, 0.06), _put(0.0, 0.0, 0.0), false)
	batch.box(MegablockKit.hazard_stripes(), Vector3(2.5, 0.1, 0.07), _put(0.0, -0.4, 0.0), false)
	batch.rod(MegablockKit.rusted_metal(), 0.03, Vector3(-1.1, 0.45, 0.0), Vector3(-1.1, 1.8, 0.0))
	batch.rod(MegablockKit.rusted_metal(), 0.03, Vector3(1.1, 0.45, 0.0), Vector3(1.1, 1.8, 0.0))
	batch.build(root, "Board", false)
	var words := Label3D.new()
	words.text = "%s\n%d PIECES A SHIFT" % [drive_name().to_upper(), DagboreShift.QUOTA]
	words.font = MenuStyle.font(800)
	words.font_size = 52
	words.pixel_size = 0.0045
	words.modulate = Color(1.0, 0.72, 0.36)
	words.outline_size = 0
	words.position = Vector3(0.0, 0.05, 0.045)
	root.add_child(words)
	# What became of Brannick's crew is on the other wall.
	var other := rock.wall(6.4, -1.0, 1.75)
	var chalk := "BRANNICK'S CREW\nREASSIGNED" if DagboreShift.flag("shaft_reported") else "ALL OF US DOWN\nALL OF US GONE HOME"
	_label(chalk, other.origin + other.basis.z * 0.35, 80.0, 36, Color(0.86, 0.82, 0.72))


func _furnish_drives() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = todays_seed() + 2
	_lamp(5.5, 0, 4.2, 13.0)
	var from := START
	for room in rooms:
		var to := float(room["from"])
		var clear: Array[float] = [_steam_at, _steam_at - 3.8, _fall_at, _fall_at - 4.6]
		for seam in seams:
			clear.append(-seam.position.z)
		_build_supports(from + 2.0, to - 0.6, clear)
		_build_track(from - 4.0 if from == START else from - 1.0, to + 1.0)
		_lamp(lerpf(from, to, 0.55), 0, 2.8, 10.0, rng.randf() < 0.4)
		_rubble(from + 1.0, to, 12, 0.34, rng)
		if rng.randf() < 0.5:
			MegablockKit.decal(self, "puddle", at(rng.randf_range(-0.8, 0.8), lerpf(from, to, 0.4)), Vector3(2.2, 0.0, 2.8), rng.randf() * 90.0)
		from = float(room["to"])


func _furnish(room: Dictionary, index: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = todays_seed() + 300 + index
	var from := float(room["from"])
	var to := float(room["to"])
	var middle := _middle(room)
	var half := float(room["half"])
	match String(room["kind"]):
		"gallery":
			# Pillars left standing to hold the roof up.
			for spot: Array in [[-0.42, 0.3], [0.42, 0.42], [-0.38, 0.72]]:
				_pillar(at(half * float(spot[0]), lerpf(from, to, spot[1])), rock.roof(shape(middle).x + half * float(spot[0]), lerpf(from, to, spot[1])), rng)
			_rubble(from, to, 16, 0.6, rng)
			_lamp(from + 5.0, 0, 5.0, 13.0, true)
			_lamp(to - 5.0, 0, 5.0, 13.0)
			_ore_tub(at(0.0, middle), 0.0, true)
		"chasm":
			_build_chasm(chasm, index + 50)
			_rubble(from + 2.0, chasm.x - 1.0, 10, 1.1, rng)
			_rubble(chasm.y + 1.0, to - 1.0, 10, 1.1, rng)
			_flood(at(-half * 0.45, chasm.x - 2.6), at(3.0, to, 7.0), FLOODS)
			_flood(at(half * 0.5, chasm.y + 2.8), at(-6.0, from, 8.0), FLOODS)
			_lamp(from + 3.0, 0, 2.4, 10.0)
			_drips(from + 3.0, to - 3.0, 24, 3.0, rng)
			if rng.randf() < 0.6:
				_waterfall(rock.wall(middle, 1.0, 4.0), 3.0, float(room["tall"]) * 0.8, -16.0)
			_crystals(Ores.ALIEN[rng.randi() % 3], rock.wall(chasm.x + 3.0, -1.0, 6.0), 1.0, 9, rng, 3.0)
			_crystals(Ores.ALIEN[rng.randi() % 3], rock.wall(chasm.y - 2.0, 1.0, 7.5), 0.9, 8, rng, 3.0)
		"flooded":
			_flood_floor(from + 0.5, to - 0.5, half)
			_drips(from + 2.0, to - 2.0, 16, 1.6, rng)
			_waterfall(rock.wall(middle - 2.0, -1.0, 2.0), 1.6, float(room["tall"]) * 0.92)
			_lamp(from + 4.0, 0, 4.6, 13.0, true)
			_lamp(to - 4.0, 0, 4.6, 13.0)
		"grotto":
			_drips(from + 1.0, to - 1.0, 26, 2.0, rng)
			for i in 7:
				var side := -1.0 if i % 2 == 0 else 1.0
				_crystals(Ores.ALIEN[rng.randi() % 3], rock.wall(lerpf(from + 2.0, to - 2.0, (i + 0.5) / 7.0), side, rng.randf_range(2.9, 6.0)), rng.randf_range(0.4, 0.8), 8, rng, 2.4 if i < 5 else 0.0)
			_lamp(from + 1.0, 0, 2.4, 10.0)
		"old_works":
			_build_cutter(at(half * 0.45, middle - 1.0), rng.randf_range(0.5, 1.2))
			_ore_tub(at(-half * 0.4, middle + 3.0), 70.0, false)
			MegablockKit.barrel(self, at(-half * 0.6, middle - 3.0), 20.0)
			MegablockKit.barrel(self, at(-half * 0.6 + 0.8, middle - 3.4), 70.0)
			GrimeKit.model(self, "metal_tool_chest", at(-half * 0.66, middle), 80.0)
			MegablockKit.litter(self, at(-1.5, middle), 4.0, 26, rng.randi() % 1000)
			_rubble(from, to, 14, 0.5, rng)
			_lamp(middle - 4.0, 0, 4.8, 13.0, true)
			_lamp(middle + 4.0, 0, 4.8, 13.0)
		"fault":
			# A crack going up out of sight, with the light falling down it.
			_waterfall(rock.wall(middle, 1.0, 3.0), 1.5, float(room["tall"]) * 0.9)
			_rubble(from, to, 20, 0.55, rng)
			for i in 3:
				_crystals(Ores.ALIEN[(i + index) % 3], rock.wall(lerpf(from + 3.0, to - 3.0, i / 2.0), -1.0 if i % 2 == 0 else 1.0, 5.0 + i * 1.8), 0.7, 8, rng, 2.6)
			_lamp(middle - 3.0, 0, 4.0, 12.0)
		"pocket":
			_drips(from + 1.0, to - 1.0, 12, 1.5, rng)
			for i in 4:
				_crystals(Ores.ALIEN[i % 3], rock.wall(from + 2.0 + i * 1.9, 1.0 if i % 2 == 0 else -1.0, rng.randf_range(2.7, 3.9)), 0.45, 9, rng, 2.4)


## A column of rock `tall` metres high.
func _pillar(pos: Vector3, tall: float, rng: RandomNumberGenerator) -> void:
	var rocks: Array = []
	var y := 0.0
	while y < tall + 0.3:
		var narrow := absf(y / tall - 0.5) * 0.7
		for i in 5:
			var a := TAU * i / 5.0 + y
			rocks.append([pos + Vector3(cos(a) * (0.5 + narrow * 0.5), y, sin(a) * (0.5 + narrow * 0.5)), rng.randf_range(0.55, 0.75) + narrow * 0.4])
		y += 0.62
	RockKit.boulders(self, "Pillar", rocks, rng)
	Scenery.blocker(self, Vector3(1.7, tall, 1.7), pos + Vector3.UP * tall / 2.0)


## Black water over the floor, ankle deep, with boards across it.
func _flood_floor(from: float, to: float, half: float) -> void:
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.01, 0.018, 0.02, 0.8)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.roughness = 0.04
	water.metallic_specular = 0.55
	var ripples := NoiseTexture2D.new()
	ripples.seamless = true
	ripples.as_normal_map = true
	ripples.bump_strength = 3.0
	ripples.noise = FastNoiseLite.new()
	water.normal_enabled = true
	water.normal_texture = ripples
	water.normal_scale = 0.25
	water.uv1_scale = Vector3(5.0, 5.0, 1.0)
	var sheet := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(half * 2.0 + 3.0, to - from)
	plane.material = water
	sheet.mesh = plane
	sheet.position = at(0.0, (from + to) / 2.0, 0.11)
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sheet)
	var boards := MeshBatch.new()
	var timber := MegablockKit.flat(Color(0.26, 0.19, 0.13), 0.85)
	var d := from + 0.3
	var i := 0
	while d < to - 0.3:
		boards.box(timber, Vector3(1.5, 0.05, 0.26), Transform3D(Basis(Vector3.UP, 0.05 * (i % 5 - 2)), at(0.06 * (i % 3 - 1), d, 0.17)), false)
		d += 0.34
		i += 1
	boards.build(self, "Boards", false)
