class_name Karma
extends RefCounted
## The weight of the survivor's good and bad deeds, shown as a set of scales
## on the Reputation page. Each deed adds weight to one pan: record() with a
## positive weight for a good deed, negative for a bad one. The atrium's events
## do (AtriumEvent.deed()); later, how people treat the survivor can read
## tilt() or tier().

signal changed

## Below this much total weight the scales can't swing all the way over, so
## a single small deed only nudges them.
const SETTLE_WEIGHT := 20
## How many deeds the ledger keeps.
const LEDGER_SIZE := 30
## From most wicked to most virtuous; a tier holds while tilt() is below "below".
const TIERS: Array[Dictionary] = [
	{"name": "Wicked", "below": -0.6, "color": Color(0.95, 0.24, 0.22),
		"text": "Your pan of sins drags the beam to the floor. Word of what you've done travels the stairwells ahead of you."},
	{"name": "Callous", "below": -0.2, "color": Color(0.95, 0.52, 0.26),
		"text": "The scales lean against you. You do what it takes, and people have started to notice."},
	{"name": "Grey", "below": 0.2, "color": Color(0.78, 0.76, 0.7),
		"text": "The beam hangs near level. In Happy Heights, that makes you about as honest as anyone."},
	{"name": "Decent", "below": 0.6, "color": Color(0.45, 0.88, 0.72),
		"text": "The scales lean your way. A few people in the block would vouch for you, quietly."},
	{"name": "Virtuous", "below": 2.0, "color": Color(0.4, 0.9, 1.0),
		"text": "Your good deeds outweigh the rest by a distance. In a place like this, that's rarer than clean water."},
]

## Total weight of good deeds and of bad deeds (both 0 or more).
var good := 0
var bad := 0
## Recent deeds, oldest first: {"text": String, "weight": int}.
var deeds: Array[Dictionary] = []


## Weighs a deed: positive weight for good, negative for bad.
func record(text: String, weight: int) -> void:
	if weight == 0:
		return
	if weight > 0:
		good += weight
	else:
		bad -= weight
	deeds.append({"text": text, "weight": weight})
	if deeds.size() > LEDGER_SIZE:
		deeds.pop_front()
	changed.emit()


func save_state() -> Dictionary:
	return {"good": good, "bad": bad, "deeds": deeds.duplicate(true)}


func load_state(state: Dictionary) -> void:
	good = state.get("good", 0)
	bad = state.get("bad", 0)
	deeds.assign((state.get("deeds", []) as Array).duplicate(true))
	changed.emit()


## Good minus bad.
func balance() -> int:
	return good - bad


## Which way the scales lean, from -1 (all bad) to 1 (all good).
func tilt() -> float:
	var total := good + bad
	if total == 0:
		return 0.0
	return clampf(float(good - bad) / float(maxi(total, SETTLE_WEIGHT)), -1.0, 1.0)


func tier() -> Dictionary:
	return tier_for(tilt())


static func tier_for(value: float) -> Dictionary:
	for entry in TIERS:
		if value < float(entry["below"]):
			return entry
	return TIERS[TIERS.size() - 1]
