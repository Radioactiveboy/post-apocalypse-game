class_name NpcCast
extends RefCounted
## Who lives on the megablock's ground floor. Each entry becomes an Npc with
## an NpcRoutine; Townsfolk spawns them. To add someone, add an entry: a
## look (NpcLook), a voice (DialogueVoice), a conversation id
## (DialogueLibrary) and the spot tasks they like (NpcRoutine.TASKS).
## "post" pins them to the first spot with that task for good.
## "face" picks their face (NpcFace.random): "seed", and optionally "race",
## "age" and "skin" (a texture in assets/characters/skins/) to pin it down.

## Rag colours, multiplied into the clothes' textures.
const RAGS: Array[Color] = [
	Color(0.85, 0.75, 0.6), Color(0.62, 0.68, 0.5), Color(0.75, 0.5, 0.38), Color(0.5, 0.56, 0.7),
	Color(0.9, 0.82, 0.55), Color(0.55, 0.5, 0.48), Color(0.7, 0.42, 0.42), Color(1.05, 0.95, 0.85),
]
## Hair colours, multiplied into the brown hair texture.
const HAIRS: Array[Color] = [Color(1.0, 1.0, 1.0), Color(0.5, 0.45, 0.42), Color(1.25, 1.1, 0.9), Color(0.75, 0.5, 0.35), Color(0.3, 0.27, 0.25)]
const DRIFTER_NAMES: Array[String] = ["Hollis", "Brant", "Kesh", "Marlo", "Doyle", "Tobin", "Grell", "Ansel"]
const DRIFTER_GEAR: Array[String] = ["beanie", "scarf", "satchel", "headband", "cap", "hood_wrap", "backpack", "goggles", "respirator"]

const ATRIUM := [
	{
		"id": "ozzo", "name": "Ozzo", "role": "Noodle cook", "dialogue": "cook", "post": "cook",
		"face": {"seed": 11, "race": "asian", "age": 0.62},
		"look": {
			"hair": Color(0.45, 0.4, 0.38), "top": Color(1.1, 1.05, 0.95),
			"legs": Color(0.55, 0.55, 0.6), "bare_hands": true, "build": 1.08, "height": 0.96,
			"gear": [["headband", Color(0.85, 0.2, 0.15)], ["apron", Color(0.5, 0.47, 0.4)]],
		},
		"voice": {"pitch": 122.0, "vowels": "aeo", "rasp": 0.2, "rate": 1.15},
	},
	{
		"id": "pip", "name": "Pip", "role": "Young scavenger", "dialogue": "scavenger",
		"likes": ["scavenge", "scavenge", "scavenge", "browse", "warm"], "wander": 0.35,
		"face": {"seed": 4, "race": "caucasian", "age": 0.08},
		"look": {
			"top": Color(0.62, 0.68, 0.5), "legs": Color(0.75, 0.6, 0.5),
			"height": 0.9, "build": 0.88,
			"gear": [["beanie", Color(0.6, 0.18, 0.12)], ["goggles", Color(0.3, 0.7, 0.6)], ["backpack", Color(0.4, 0.38, 0.3)]],
		},
		"voice": {"pitch": 180.0, "vowels": "eia", "rasp": 0.05, "rate": 1.3, "wobble": 0.5},
	},
	{
		"id": "dunmore", "name": "Dunmore", "role": "Hab mechanic", "dialogue": "mechanic",
		"likes": ["fix", "fix", "fix", "warm", "eat"], "wander": 0.1,
		"face": {"seed": 21, "race": "african", "age": 0.55},
		"look": {
			"bald": true, "top": Color(0.5, 0.56, 0.7), "legs": Color(0.45, 0.45, 0.48),
			"wraps": Color(0.5, 0.45, 0.4), "height": 1.03, "build": 1.12,
			"gear": [["cap", Color(0.75, 0.55, 0.15)], ["satchel", Color(0.35, 0.25, 0.18)]],
		},
		"voice": {"pitch": 92.0, "vowels": "aou", "rasp": 0.3, "rate": 0.85},
	},
	{
		"id": "aske", "name": "Brother Aske", "role": "Devotee", "dialogue": "devotee",
		"likes": ["pray", "pray", "pray", "squat", "watch"], "wander": 0.15,
		"face": {"seed": 9, "race": "caucasian", "age": 0.85, "skin": "old_bearded"},
		"look": {
			"top": Color(1.05, 0.95, 0.8), "legs": Color(0.85, 0.75, 0.6),
			"boots": Color(0.7, 0.6, 0.5), "bare_hands": true, "height": 0.97, "build": 0.92,
			"gear": [["hood_wrap", Color(0.75, 0.62, 0.42)], ["scarf", Color(0.35, 0.55, 0.45)]],
		},
		"voice": {"pitch": 108.0, "vowels": "oua", "rasp": 0.1, "rate": 0.75, "wobble": 0.7},
	},
	{
		"id": "rook", "name": "Rook", "role": "Kessar King", "dialogue": "ganger",
		"likes": ["watch", "watch", "warm", "chat"], "wander": 0.3,
		"face": {"seed": 5, "race": "caucasian", "age": 0.4, "skin": "face_tattoos"},
		"look": {
			"hair": Color(0.3, 0.28, 0.26), "top": Color(0.45, 0.4, 0.4),
			"legs": Color(0.35, 0.33, 0.33), "boots": Color(0.5, 0.45, 0.45), "wraps": Color(0.8, 0.25, 0.2),
			"height": 1.04, "build": 1.05,
			"gear": [["headband", Color(0.8, 0.1, 0.08)], ["pauldron", Color(0.8, 0.12, 0.1)], ["respirator", Color(0.8, 0.15, 0.1)]],
		},
		"voice": {"pitch": 100.0, "vowels": "aoe", "rasp": 0.45, "rate": 1.05},
	},
]
## Drifters fill out the crowd: random looks and names, shared lines.
const DRIFTERS := 4
const DRIFTER_LIKES: Array[String] = ["warm", "warm", "eat", "browse", "chat", "chat", "squat", "watch", "pray"]


## Every NPC for the atrium: the named cast plus drifters, made from `seed`
## so the crowd looks the same every run.
static func atrium(rng_seed := 77) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var people := ATRIUM.duplicate(true)
	for person: Dictionary in people:
		person["look"]["face"] = face_for(person.get("face", {}))
	var names := DRIFTER_NAMES.duplicate()
	for i in DRIFTERS:
		var drifter_name: String = names.pop_at(rng.randi() % names.size())
		people.append({
			"id": "drifter_%s" % drifter_name.to_lower(), "name": drifter_name, "role": ["Drifter", "Hab dweller"][i % 2],
			"dialogue": "drifter", "likes": DRIFTER_LIKES, "wander": 0.3,
			"look": random_look(rng),
			"voice": {"pitch": rng.randf_range(95.0, 150.0), "vowels": ["aeo", "eiu", "aou", "aeiou"][rng.randi() % 4], "rasp": rng.randf_range(0.05, 0.4), "rate": rng.randf_range(0.85, 1.15)},
		})
	return people


## A scruffy look from the rag, skin and hair palettes, with one or two bits
## of gear.
static func random_look(rng: RandomNumberGenerator) -> Dictionary:
	var face := NpcFace.random(rng)
	var hair: Color = HAIRS[rng.randi() % HAIRS.size()]
	if face["race"] != "caucasian":
		hair = HAIRS[4]
	if face["age"] > 0.75:
		hair = Color(1.35, 1.3, 1.25)
	var gear: Array = []
	var kinds := DRIFTER_GEAR.duplicate()
	for k in rng.randi_range(1, 2):
		var kind: String = kinds.pop_at(rng.randi() % kinds.size())
		gear.append([kind, RAGS[rng.randi() % RAGS.size()] * rng.randf_range(0.5, 0.9)])
	return {
		"face": face,
		"skin": Color(1.0, 1.0, 1.0) * rng.randf_range(0.92, 1.05),
		"hair": hair,
		"bald": rng.randf() < 0.2,
		"top": RAGS[rng.randi() % RAGS.size()],
		"legs": RAGS[rng.randi() % RAGS.size()] * 0.85,
		"boots": Color(1.0, 1.0, 1.0) * rng.randf_range(0.6, 1.0),
		"wraps": RAGS[rng.randi() % RAGS.size()],
		"bare_hands": rng.randf() < 0.3,
		"height": rng.randf_range(0.94, 1.04),
		"build": rng.randf_range(0.92, 1.1),
		"gear": gear,
	}


## A named character's face from their "face" entry.
static func face_for(spec: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = spec.get("seed", 1)
	var options := {}
	for key: String in ["race", "age"]:
		if spec.has(key):
			options[key] = spec[key]
	var face := NpcFace.random(rng, options)
	if spec.has("skin"):
		face["skin_texture"] = spec["skin"]
	return face
