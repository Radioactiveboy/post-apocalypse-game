class_name LiftStops
extends RefCounted
## The floors Lift 1 goes to (PassengerLift), what each needs before its doors
## will open there, and the rest of the block as the panel lists it
## (LiftPanel): floors that have shut their doors, or don't answer.
##
## Everything remembered is a flag (DialogueState), so it's saved with the rest.

## The drive's got its power back: there's a lift.
const RUNNING := "lift_running"
## Kiku Hanada has the crowd on the ground floor in a queue.
const QUEUE := "lift_queue"
## Floor 3's landing has been cut open.
const CUT := "lift_cut_three"

## Lift 1, in the north side's frame: across, and how far back its middle is.
const ACROSS := LiftCore.ACROSS[0]
const CAR_Z := 46.3

## Bottom to top. "area" is AreaLoader's, for the ones it stops at; "need" a
## flag without which it won't, and "why" what the panel says then.
## "storey" is how many floors up it is.
const LIST: Array[Dictionary] = [
	{"id": "g", "label": "G", "storey": 0, "area": "megablock", "name": "Ground", "kanji": "地上", "who": "Atrium, concourses, lift hall", "held": "Dagbore Lifts Ltd", "color": Color(1.0, 0.72, 0.34), "note": "Mind the queue."},
	{"id": "1", "label": "1", "storey": 1, "area": "megablock", "name": "First floor", "kanji": "一階", "who": "Hab gallery", "held": "Heights dwellers", "color": Color(0.36, 0.8, 0.76), "note": "Shoes off in the corridor, please."},
	{"id": "2", "label": "2", "storey": 2, "area": "floor_two", "name": "Kings' Two", "kanji": "二階", "who": "Lift bay, behind the barrack", "held": "Kronos Kings", "color": Color(1.0, 0.5, 0.2), "need": "kings_lift_paid", "why": "Gate shut at the landing. See the toll man on Floor 2. Bring twenty.", "note": "Smile. Nod. Don't lift anything."},
	{"id": "3", "label": "3", "storey": 3, "area": "floor_three", "name": "The Front", "kanji": "三階", "who": "Lift lobby, north side", "held": "Jakob's Boyz", "color": Color(0.36, 0.86, 0.68), "need": CUT, "why": "Landing plated over from outside. Cut it open from the lobby on Floor 3.", "note": "Keep low when the doors open."},
	{"id": "4", "label": "4", "storey": 4, "area": "floor_four", "name": "Plant deck", "kanji": "四階", "who": "Lift lobby, north side", "held": "The Mechanicators", "color": Color(0.32, 1.0, 0.62), "note": "The motor room is behind you."},
	{"id": "5", "label": "5", "storey": 5, "name": "Floor 5", "kanji": "五階", "who": "", "held": "No answer", "color": Color(0.5, 0.55, 0.6), "why": "Landing doors bolted from their side. Nobody's coming to let you in."},
	{"id": "6", "label": "6", "storey": 6, "name": "Hab block 6", "kanji": "六階", "who": "", "held": "Residents", "color": Color(0.5, 0.55, 0.6), "why": "Landing doors bolted from their side. They can hear the car go by."},
	{"id": "10", "label": "10", "storey": 10, "name": "Floors 7 to 14", "kanji": "中層", "who": "", "held": "No answer", "color": Color(0.5, 0.55, 0.6), "why": "No signal from these landings. The call lamps are out."},
	{"id": "15", "label": "15", "storey": 15, "name": "Home", "kanji": "我家", "who": "", "held": "Residents", "color": Color(1.0, 0.72, 0.5), "why": "Shut from above, the night the air stopped. Somebody up there is being careful. You'd have done the same."},
	{"id": "48", "label": "48", "storey": 15.9, "name": "Vista habs", "kanji": "上層", "who": "", "held": "Keyholders only", "color": Color(0.85, 0.4, 1.0), "why": "Insert key. You have not got a key."},
]


static func at(id: String) -> Dictionary:
	for stop in LIST:
		if stop["id"] == id:
			return stop
	return {}


static func serves(stop: Dictionary) -> bool:
	return stop.has("area")


## Whether the doors will open there.
static func is_open(stop: Dictionary) -> bool:
	return serves(stop) and DialogueState.has_flag(RUNNING) and (not stop.has("need") or DialogueState.has_flag(stop["need"]))


static func floor_y(id: String) -> float:
	match id:
		"1":
			return FirstFloor.FLOOR_Y
		"2":
			return SecondFloor.FLOOR_Y
		"3":
			return ThirdFloor.FLOOR_Y
		"4":
			return FourthFloor.FLOOR_Y
	return 0.0


## Where the car stands at a floor, in the world.
static func car_frame(id: String) -> Transform3D:
	return Megablock.side_frame(LiftCore.SIDE) * Transform3D(Basis.IDENTITY, Vector3(ACROSS, floor_y(id), CAR_Z))


## The floor whose area this is, or "".
static func of_area(area: String) -> String:
	for stop in LIST:
		if stop.get("area", "") == area:
			return stop["id"]
	return ""
