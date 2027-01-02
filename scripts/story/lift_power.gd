class_name LiftPower
extends RefCounted
## Where the lift gets its power (PowerBoard, in Floor 4's motor room), and
## what that's done to whoever had it before. Nobody knows who threw the
## breaker. Everybody can see what came of it.
##
## It's those three and nothing else because one feed has to carry the whole
## lift (NEEDS, in kW), and everything else on the board is too small, not the
## board's to give, gone, or what keeps the gas out (REFUSED).
##
## The choice is a flag, so it's saved with the rest: PREFIX and one of the
## three. Heating can be put right one day (MENDED); the other two aren't
## finished with yet: the Kings with no Kronos, and whatever's left of Floor 6
## when you get there.

const PREFIX := "lift_power_"
const HEATING := "heating"
const LAB := "kings_lab"
const FLOOR_SIX := "floor_six"
## What the drive draws, and it has to come down one cable.
const NEEDS := 240
const ALL: Array[String] = [HEATING, LAB, FLOOR_SIX]
## The block's heating is back on, so nobody else freezes (ColdNight).
const MENDED := "heating_mended"

## "title" and "warning" are what the board tells you; "sum" the same in
## figures, "feed" what the lift's panel calls it, "deed" what's weighed, and
## how heavily (Karma).
## "short" and "kw" are on the switch itself (PowerLevers).
const DEFS := {
	HEATING: {
		"title": "Block heating", "kanji": "暖房", "feed": "HEATING MAIN", "short": "HEATING", "kw": 262, "color": Color(1.0, 0.45, 0.2),
		"warning": "People will suffer, and likely die.",
		"sum": "Floors 1 to 15 go cold tonight.\n2,210 people. Mostly the old ones, and the very small ones.",
		"toll": "LIVES", "level": 5,
		"deed": "Took the block's heating to run the lift", "weight": -14,
		"after": "Number one goes on burning. Nobody'll feel it. Somewhere under the floor a pipe ticks, and ticks, and stops.",
	},
	LAB: {
		"title": "Kronos Kings' lab", "kanji": "製薬所", "feed": "KINGS' LAB, FLOOR 2", "short": "FLOOR 2", "kw": 244, "color": Color(1.0, 0.74, 0.2),
		"warning": "Stopping the production of Kronos might take the Kings out of action. Who will replace them? Someone worse?",
		"sum": "The stills on Floor 2 stop.\nNo more Kronos. About a week of it left in the block.",
		"toll": "BALANCE", "level": 2,
		"deed": "Cut the power to the Kings' lab", "weight": -5,
		"after": "Two floors down a row of lamps goes out, and then a row of burners, and then there's shouting.",
	},
	FLOOR_SIX: {
		"title": "Floor 6, a hab block", "kanji": "六階", "feed": "FLOOR 6 RING", "short": "FLOOR 6", "kw": 251, "color": Color(0.45, 0.72, 1.0),
		"warning": "No one will know you did it, but the people of Floor 6 will suffer.",
		"sum": "Light, water pumps and door locks.\n148 homes, in the dark, with the landing doors bolted.",
		"toll": "SECRECY", "level": 4,
		"deed": "Put out the lights on Floor 6", "weight": -10,
		"after": "On the board a hundred and forty-eight green lamps go out, left to right. It takes about a second. Nothing makes a noise.",
	},
}

## The rest of what's on the board, and why it can't come from there. "tag" is
## what's wired to it on the wall, "why" the same for PowerBoard.
const REFUSED: Array[Dictionary] = [
	{"title": "Main fan", "short": "Main fan", "kw": 310, "tag": "Stop this\nand we all\nbreathe it", "why": "Stop it and the gas comes back."},
	{"title": "Lift 1's own feed", "short": "Lift 1", "kw": 240, "tag": "Withdrawn\nJ. Ashgrove", "why": "Somebody's taken the cable.", "gone": true},
	{"title": "Ground floor shops", "short": "Ground", "kw": 420, "tag": "Sealed\nDagbore's\nmeter", "why": "Dagbore's meter. Only they can switch it."},
	{"title": "Lower water pumps", "short": "Pumps", "kw": 90, "tag": "Too small", "why": "Too small to turn a lift."},
	{"title": "Stair lights", "short": "Stairs", "kw": 35, "tag": "Too small", "why": "Too small to turn a lift."},
]


static func choice() -> String:
	for id in ALL:
		if DialogueState.has_flag(PREFIX + id):
			return id
	return ""


static func feed_name() -> String:
	var id := choice()
	return DEFS[id]["feed"] if id != "" else "NONE"


## People are still freezing.
static func is_cold() -> bool:
	return choice() == HEATING and not DialogueState.has_flag(MENDED)


## Throws it: the lift runs, and it's on your scales.
static func take(id: String, player: Node) -> void:
	if choice() != "":
		return
	DialogueState.set_flag(PREFIX + id)
	DialogueState.set_flag(LiftStops.RUNNING)
	var def: Dictionary = DEFS[id]
	(player.get("karma") as Karma).record(def["deed"], def["weight"])


## What the lift's panel has to say about a floor, since.
static func word_about(stop: String) -> String:
	match [stop, choice()]:
		["2", LAB]:
			return "Lab circuit isolated. They've noticed."
		["6", FLOOR_SIX]:
			return "No lamps on this landing. No lamps on this floor."
		["15", HEATING]:
			return "Temperature at landing: 3 degrees."
	return ""
