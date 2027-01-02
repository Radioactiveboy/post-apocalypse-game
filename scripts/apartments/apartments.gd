class_name Apartments
extends RefCounted
## The hab units off the first-floor gallery, right round it. The ones on the
## east side, where the east stair comes out, and the first two on the south are
## here; the rest are in FlatTenants, and units() is all of them. Each has a door you can knock on, examine and,
## for most, pick the lock of (ApartmentDoor, DoorMenu); inside is a bare
## one-room flat, loaded as its own area like the Wesland Working Terminus
## (ApartmentInterior, through AreaLoader.enter()).
##
## Who lives where, what's in their lockers and how they take you breaking
## in is all in UNITS. What has happened since (locks picked, lockers
## emptied, people hurt or dead) is kept in `state` for the rest of the
## session, so a flat is as you left it when you come back.

## The gallery side a flat is on unless its entry says otherwise (EastStair's
## side), and the floor they're all on.
const SIDE := EastStair.SIDE
const FLOOR_Y := EastStair.GALLERY_Y
const FACADE_Z := EastStair.FACADE_Z

## One entry per door, west to east along the gallery (see units()). Keys:
##   id         number on the door, also the area name's suffix
##   side       which side of the gallery (Megablock.side_frame), SIDE if left out
##   x          door centre along the gallery (in that side's frame; these
##              line up with the doors Tower draws on the apartment fronts,
##              at -16.9, -12.9 ... 15.1)
##   name       name scrawled on the plate, "" for none
##   lock       1 to 3 (Stash.lock_level), or 0 for a door that won't pick
##   digital    true for a Digi-Lock (optional; furniture can have it too)
##   examine    what you see looking the door over
##   knock      lines heard through the door, in turn as you keep knocking
##              (the last repeats); "" for silence
##   after      lines heard knocking once you've broken in
##   occupant   "" for nobody home, else a key of Occupant.KINDS
##   room       layout tweaks for ApartmentInterior
##   stashes    containers inside: name -> {label, description, contents, locked, lock}
const UNITS: Array[Dictionary] = [
	{
		"id": "1-01", "x": -16.9, "name": "TARKO", "lock": 1,
		"examine": "A plain steel door, paint worn through round the handle. TARKO is scratched into the plate, and under it a shift rota from the Terminus, eleven hours a day, six days in seven.\n\nThe lock's a cheap tumbler latch. Nobody's home this time of day.",
		"knock": [""],
		"after": [""],
		"occupant": "",
		"room": {"blanket": Color(0.32, 0.34, 0.3), "mirror": true, "terminal": true, "rug": Color(0.3, 0.2, 0.15)},
		"stashes": {
			"locker": {"label": "wall locker", "description": "A tall steel locker with TARKO stencilled on the door. A spare work smock hangs inside over a pair of boots with no soles.", "contents": {"canned_food": 2, "water": 1, "imperial_kin": 14}, "locked": false, "lock": 1},
			"footlocker": {"label": "footlocker", "description": "A dented tin footlocker pushed under the bunk. A cheap padlock through the hasp.", "contents": {"medkit": 1, "lockpick": 1, "imperial_kin": 22}, "locked": true, "lock": 1},
		},
	},
	{
		"id": "1-02", "x": -12.9, "name": "WIDOW SANN", "lock": 1,
		"examine": "Someone's tried to brighten this one up: a strip of faded red cloth tied round the handle, and a little tin aquila wired over the peephole. The plate says WIDOW SANN in careful capitals.\n\nThe latch is cheap. You can hear a radio murmuring prayers inside.",
		"knock": ["\"Who is it? ...I don't open the door after the shift bell. Go away.\"", "\"I said go away! I'll call the wardens!\"", "\"...Emperor protect me. Emperor protect me.\""],
		"after": ["\"Get away from my door! I know it was you!\"", "A chair scrapes against the door on the other side. She's barricading it."],
		"occupant": "widow",
		"room": {"blanket": Color(0.45, 0.12, 0.1), "shrine": true, "candles": 5, "rug": Color(0.35, 0.12, 0.1)},
		"stashes": {
			"locker": {"label": "wall locker", "description": "A narrow locker with a hymn sheet taped inside the door. Folded dresses, a pair of good shoes she never wears.", "contents": {"canned_food": 1, "water": 2}, "locked": false, "lock": 1},
			"tin": {"label": "tithe tin", "description": "A biscuit tin on the shrine shelf, the aquila painted on the lid. Her savings, a chit at a time.", "contents": {"imperial_kin": 38}, "locked": false, "lock": 1},
		},
	},
	{
		"id": "1-03", "x": -8.9, "name": "D. KORVEN", "lock": 2,
		"examine": "Scuffed steel with a boot print kicked into the bottom panel. D. KORVEN on the plate, and DOCK 7 LOADERS UNION sprayed beside it. A sturdy padlock hangs off a welded hasp, on top of the door's own lock.\n\nSomeone big lives here. The door frame's been repaired more than once.",
		"knock": ["\"What.\"", "\"Knock again and I'll break your hand.\"", "Heavy footsteps come right up to the door and stop. He's waiting on the other side."],
		"after": ["\"Come back. Please. Come back.\"", "Something heavy hits the inside of the door. Hard."],
		"occupant": "docker",
		"room": {"blanket": Color(0.25, 0.27, 0.32), "weights": true, "tv": true, "bottles": 6, "rug": Color(0.2, 0.2, 0.22)},
		"stashes": {
			"locker": {"label": "wall locker", "description": "A big union-issue locker, KORVEN stencilled over someone else's name. Work gloves, a hook, a bottle of something clear.", "contents": {"scrap": 3, "canned_food": 2, "imperial_kin": 30, "meat_cleaver": 1}, "locked": true, "lock": 2},
			"crate": {"label": "cargo crate", "description": "A cargo crate with DOCK 7 on the side. It certainly didn't leave the docks on the manifest.", "contents": {"water": 3, "scrap": 2, "medkit": 1}, "locked": false, "lock": 1},
		},
	},
	{
		"id": "1-06", "x": 3.1, "name": "", "lock": 0,
		"examine": "This one's been sealed. A steel plate is welded over the whole frame, CONDEMNED // BY ORDER OF THE BLOCK WARDENS stencilled across it, and a quarantine sticker gone brown at the edges.\n\nThere's no lock to pick. There isn't even a handle.",
		"knock": ["Silence. Then, very faintly, something scratches back.", "Nothing. The plate is cold to the touch.", "Silence."],
		"after": ["Silence."],
		"occupant": "",
		"room": {},
		"stashes": {},
	},
	{
		"id": "1-08", "x": 11.1, "name": "", "lock": 1,
		"examine": "The paint's been picked off this door in long strips, down to bare metal. No name on the plate, just a smear of something sticky round the lock and a sweet chemical smell leaking under the door.\n\nThe latch is cheap and somebody's already had a go at it with a screwdriver.",
		"knock": ["Something shuffles. \"...Who sent you? Did Vosk send you? I paid. I PAID.\"", "\"Go away go away go away.\"", "Giggling. Then nothing."],
		"after": ["\"I know your face now. I know it.\"", "Something scrapes along the inside of the door, back and forth, back and forth."],
		"occupant": "addict",
		"room": {"mattress": true, "rack": true, "bottles": 9, "squalor": true, "blanket": Color(0.35, 0.3, 0.22)},
		"stashes": {
			"crate": {"label": "stash crate", "description": "A cargo crate kicked into the corner, a filthy blanket over it. Under the blanket, someone's whole economy.", "contents": {"lockpick": 3, "imperial_kin": 16, "scrap": 2, "shiv": 1}, "locked": false, "lock": 1},
			"footlocker": {"label": "footlocker", "description": "A dented footlocker with the hasp torn off. Whatever was in it, most of it's been sold.", "contents": {"canned_food": 1, "water": 1}, "locked": false, "lock": 1},
		},
	},
	{
		"id": "1-09", "x": 15.1, "name": "SCRIBE O. PRAKK", "lock": 3,
		"examine": "A clean door, the only one on the gallery. The plate reads SCRIBE O. PRAKK, ADMINISTRATUM GRADE IX, and a laminated notice warns that the premises are under seal of the Departmento Munitorum during the occupant's absence.\n\nThe lock is security grade. Whatever a scribe keeps at home, they want it kept.",
		"knock": ["Silence. A neat little sign on the door says AT THE TERMINUS 0600 TO 2000.", "Nothing. Not a sound in there."],
		"after": ["Silence. The flat's as you left it."],
		"occupant": "",
		"room": {"tidy": true, "terminal": true, "sofa": true, "chalkboard": true, "screen": "ADMINISTRATUM IX\nARREARS / GALLERY 1\n> 1-08 OVERDUE 14\n> 1-12 OVERDUE 23\n> REFER: WARDENS\n> EMPEROR PROTECTS", "blanket": Color(0.22, 0.26, 0.36), "rug": Color(0.18, 0.2, 0.3)},
		"stashes": {
			"locker": {"label": "document locker", "description": "A grey Administratum document locker, every drawer labelled in a tiny neat hand. The bottom one is locked twice.", "contents": {"imperial_kin": 65, "medkit": 1, "water": 2}, "locked": true, "lock": 3},
			"footlocker": {"label": "footlocker", "description": "A footlocker of spare robes folded with frightening precision. A ration book is tucked in the lid.", "contents": {"canned_food": 3, "imperial_kin": 12}, "locked": false, "lock": 1},
		},
	},
	{
		"id": "1-12", "side": 0, "x": -4.9, "name": "M. ORREN", "lock": 1,
		"examine": "M. ORREN, the plate says. Weeks of ration slips and wardens' notices are jammed in the gap under the door, the oldest gone yellow. RENT ARREARS. FINAL NOTICE. FINAL NOTICE.\n\nThere's a smell. Faint, sweet, wrong.",
		"knock": ["Nothing. The slips under the door rustle in the draught.", "Nothing. The smell's stronger up close."],
		"after": ["Nothing. Nobody's going to answer this one."],
		"occupant": "",
		"room": {"remains": true, "blanket": Color(0.4, 0.36, 0.3), "squalor": true},
		"stashes": {
			"footlocker": {"label": "footlocker", "description": "Orren's footlocker, pushed under the bunk. Whatever happened to them, it wasn't robbery. Not yet.", "contents": {"medkit": 1, "canned_food": 2, "water": 2, "imperial_kin": 24}, "locked": true, "lock": 1},
			"tin": {"label": "pill tin", "description": "A tin of pills on the shelf, the label scratched off. Mostly empty. Next to it, a pict of a young woman, face down.", "contents": {"imperial_kin": 5}, "locked": false, "lock": 1},
		},
	},
	{
		"id": "1-13", "side": 0, "x": 7.1, "name": "SGT. HOLLAN (RET.)", "lock": 2,
		"examine": "A heavy door painted regimental green, the paint touched up with care. SGT. HOLLAN (RET.) on a brass plate, polished, and under it the stencilled crest of some long-dead Guard regiment. A second bolt has been fitted on the inside, you can see the screw heads.\n\nThe lock is good. The man inside is probably better.",
		"knock": ["\"Name and business.\"", "\"I said name and business, citizen. I won't ask a third time.\"", "A bolt slides home. Then a second."],
		"after": ["\"Come back through that door and I'll finish what we started.\"", "\"I've held worse doors than this against worse than you.\""],
		"occupant": "veteran",
		"room": {"banner": true, "weights": true, "blanket": Color(0.25, 0.3, 0.22), "rug": Color(0.22, 0.26, 0.18), "tidy": true},
		"stashes": {
			"locker": {"label": "kit locker", "description": "A regimental kit locker, stencilled HOLLAN 214th. Inside, everything's folded the regulation way. Thirty years out, and he still kits out for inspection.", "contents": {"medkit": 2, "canned_food": 2, "imperial_kin": 40}, "locked": true, "lock": 2},
			"tin": {"label": "medal tin", "description": "A tin on the shelf under the banner. A campaign medal, a lock of hair, a few chits for a rainy day.", "contents": {"imperial_kin": 18}, "locked": false, "lock": 1},
		},
	},
]

## What has happened to each unit, by id: unlocked, broken_in, knocks, invited
## (they opened the door to you), occupant ("home", "angry", "dead") and its stashes' contents and locks.
static var state := {}
static var _sounds := {}


## The gallery side a unit's door is on.
static func side_of(entry: Dictionary) -> int:
	return int(entry.get("side", SIDE))


## Every flat with a door of its own, these and FlatTenants'.
static func units() -> Array[Dictionary]:
	return UNITS + FlatTenants.UNITS


static func unit(id: String) -> Dictionary:
	for entry: Dictionary in units():
		if entry["id"] == id:
			return entry
	return {}


## The unit's state, made from its entry the first time it's asked for.
static func state_of(id: String) -> Dictionary:
	if not state.has(id):
		var entry := unit(id)
		var stashes := {}
		var specs: Dictionary = entry.get("stashes", {})
		for key: String in specs:
			var spec: Dictionary = specs[key]
			stashes[key] = {"contents": (spec["contents"] as Dictionary).duplicate(), "locked": spec["locked"], "searched": false, "picked": false}
		state[id] = {
			"unlocked": false,
			"broken_in": false,
			"knocks": 0,
			"occupant": "home" if entry.get("occupant", "") != "" else "",
			"stashes": stashes,
		}
	return state[id]


## Puts back `state` from a save ({} for a new run). Flats and stashes that
## have been added to the game since start fresh.
static func load_state(saved: Dictionary) -> void:
	state = {}
	for id: String in saved:
		var fresh := state_of(id)
		var old: Dictionary = (saved[id] as Dictionary).duplicate(true)
		var stashes: Dictionary = fresh["stashes"]
		stashes.merge(old.get("stashes", {}), true)
		fresh.merge(old, true)
		fresh["stashes"] = stashes


## They've let you in, and haven't had cause to regret it. Every door asks as it's
## built, so this leaves a flat nobody's touched out of `state`.
static func is_welcome(id: String) -> bool:
	var now: Dictionary = state.get(id, {})
	return now.get("invited", false) and now["occupant"] == "home"


## The name AreaLoader knows the unit's interior by.
static func area_name(id: String) -> String:
	return "apartment_" + id


## `area` (AreaLoader) is one of the flats.
static func is_flat(area: String) -> bool:
	return area.begins_with("apartment_")


## Where you stand on the gallery outside a unit's door, facing away from it
## (world space).
static func outside(id: String) -> Transform3D:
	var entry := unit(id)
	var frame := Megablock.side_frame(side_of(entry))
	var local := Vector3(entry["x"], FLOOR_Y + 0.1, FACADE_Z - 1.3)
	return Transform3D(Basis.looking_at(frame.basis * Vector3(0.0, 0.0, -1.0)), frame * local)


## Knuckles on a steel door: three dull, ringing raps.
static func knock_sound() -> AudioStreamWAV:
	if _sounds.has("knock"):
		return _sounds["knock"]
	var rate := 22050
	var length := int(rate * 1.1)
	var data := PackedByteArray()
	data.resize(length * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 707
	var low := 0.0
	for i in length:
		var t := float(i) / rate
		var value := 0.0
		for k in 3:
			var start := k * 0.27 + (0.02 if k == 2 else 0.0)
			var u := t - start
			if u >= 0.0 and u < 0.4:
				var strength := 1.0 - k * 0.12
				low += (rng.randf_range(-1.0, 1.0) - low) * 0.12
				var thud := sin(TAU * 95.0 * u) * exp(-u * 38.0) + low * exp(-u * 70.0) * 1.2
				var ring := (sin(TAU * 410.0 * u) * 0.5 + sin(TAU * 1130.0 * u) * 0.25) * exp(-u * 26.0)
				value += (thud + ring * 0.6) * strength
		value *= clampf(float(length - i) / (rate * 0.01), 0.0, 1.0)
		data.encode_s16(i * 2, int(clampf(value * 0.7, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.stereo = false
	wav.data = data
	_sounds["knock"] = wav
	return wav


## The doors along the gallery, under one node added to `parent` (the
## level), each placed in its own side's frame.
static func build_doors(parent: Node3D) -> Node3D:
	var row := Node3D.new()
	row.name = "FirstFloorFlats"
	parent.add_child(row)
	for entry: Dictionary in units():
		var door := ApartmentDoor.new()
		door.name = "Door" + String(entry["id"]).replace("-", "_")
		door.unit_id = entry["id"]
		door.transform = Megablock.side_frame(side_of(entry)) * Transform3D(Basis.IDENTITY, Vector3(entry["x"], FLOOR_Y, FACADE_Z))
		row.add_child(door)
	return row
