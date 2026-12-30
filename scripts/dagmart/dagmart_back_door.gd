class_name DagMartBackDoor
extends BoothDoor
## The Dag-Mart's staff door, on the service corridor: up a ladder from here
## is where the people who look after the shop live (DagMartFlat). It has a
## cheap lock you can pick (DoorMenu) at any hour, since there's always
## somebody off shift up there who'd rather not get up. Be good to Minato and
## he leaves it off the latch for you (DagMart.dialogue_action()).
##
## Its lock is kept in Apartments.state under UNIT, so it's saved with the
## flats' doors.

const UNIT := "dagmart_back"
const KNOCKS: Array[String] = [
	"Feet on a ladder, coming down. They stop. They go back up.",
	"\"I'm not on till he's off! Ask him! Ask Minato!\"",
	"\"If it's bento, leave it. If it's a shift, I'm asleep.\"",
]
const LOCKED := "A steel door with DELIVERIES painted out and STAFF painted in. The lock came off a locker. Somebody's frying something the other side of it, a long way up."
const UNLOCKED := "The staff door. It's off the latch, and there's a bento lid jammed in it to keep it that way."


func _ready() -> void:
	unit_id = UNIT
	super._ready()
	if Apartments.state.get(UNIT, {}).get("open", false):
		open(false)


func unit() -> Dictionary:
	return {
		"id": UNIT, "x": 0.0, "name": "", "lock": 1,
		"examine": UNLOCKED if Apartments.state.get(UNIT, {}).get("unlocked", false) else LOCKED,
		"knock": KNOCKS, "after": KNOCKS, "occupant": "", "room": {}, "stashes": {},
	}


func title() -> String:
	return "Dag-Mart, staff door"


func open(animate: bool) -> void:
	Apartments.state_of(UNIT)["open"] = true
	super.open(animate)
