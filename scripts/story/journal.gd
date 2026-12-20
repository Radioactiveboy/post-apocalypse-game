class_name Journal
extends RefCounted
## The survivor's notebook: leads to follow up and notes on what they've seen.
## Entries are written in the survivor's own voice. add() ignores an id that's
## already there, so the world can call it freely when something happens.

signal changed

## Section order on the journal page.
const CATEGORIES: Array[String] = ["Leads", "Notes"]

## What the survivor has already written down when the game starts.
const STARTING := [
	{
		"id": "way_out",
		"category": "Leads",
		"title": "Find a way out",
		"place": "Transit Gate 14-S",
		"text": "Blast doors on the south gate are down and welded at the seams. Nobody's going out that way, and nothing's coming in. No food deliveries, no water trucks.\n\nSomebody in this block knows a way out. Someone always does.",
	},
	{
		"id": "lifts",
		"category": "Leads",
		"title": "The lifts are dead",
		"place": "Hab lift lobby, north side",
		"text": "Hab Lifts 1 to 3, no power. One call light still glows red like it's waiting for someone. Forty-eight floors of people up there and not one of them coming down.\n\nIf the stair cores in the corners aren't sealed, that's the way up.",
	},
	{
		"id": "kessar",
		"category": "Notes",
		"title": "Kessar-9, ground floor",
		"place": "Zone Cinderfall, Sector 14",
		"text": "Concourse runs all the way round the atrium. Shop units behind security shutters, most of them locked, the rest picked clean. Sodium lamps, half of them flickering.\n\nThe atrium goes straight up to the sky. Rain comes down it. So does everything else.",
	},
	{
		"id": "kings",
		"category": "Notes",
		"title": "Kings turf",
		"place": "Gate hall",
		"text": "KINGS TURF in red neon over the gate barricade, like they paid for it. The ground floor belongs to whoever holds it this month. This month it's them.\n\nKeep your head down near the burn barrels.",
	},
	{
		"id": "noodles",
		"category": "Notes",
		"title": "Somebody's still cooking",
		"place": "Atrium, by the memorial",
		"text": "A noodle stall is still trading in the atrium, steam and all. A few tables, a few regulars who don't look up.\n\nWherever the cook is getting broth from, it isn't the ration depot.",
	},
	{
		"id": "memorial",
		"category": "Notes",
		"title": "The memorial",
		"place": "Atrium",
		"text": "The founders' fountain is dry and full of rubbish. Their statue's long gone. Someone put a projector on the plinth and now there's a tree there, green and glowing, that you can walk right through.\n\nFirst tree I've ever seen. Not even real.",
	},
]

var entries: Array[Dictionary] = []


func add_starting_entries() -> void:
	for entry: Dictionary in STARTING:
		add(entry["id"], entry["category"], entry["title"], entry["text"], entry.get("place", ""))


## Writes a new entry. Returns false if that id is already in the journal.
func add(id: String, category: String, title: String, text: String, place: String = "") -> bool:
	if has(id):
		return false
	entries.append({"id": id, "category": category, "title": title, "text": text, "place": place})
	changed.emit()
	return true


func has(id: String) -> bool:
	for entry in entries:
		if entry["id"] == id:
			return true
	return false


func in_category(category: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for entry in entries:
		if entry["category"] == category:
			found.append(entry)
	return found
