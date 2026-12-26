class_name Luck
extends RefCounted
## The survivor's luck: the paper fortune they last drew in the Hall of Names
## (HallOfNames), good or bad, for a day by the hive's clock. Which one comes
## out leans on their karma (Karma.tilt()), and a little further on a stick of
## incense lit beforehand.
##
## Anything in the world that comes down to chance can ask for it: pass a
## chance of something bad through bad(), or of something good through good().
## With no fortune drawn both hand it back as it was.
##
## In `state`, saved with the run (SaveGame), hours are game hours to go:
##   "fortune"  which of FORTUNES was drawn     "left"     hours it has left
##   "tied"     it's been tied up in the hall   "number"   printed on the slip
##   "verse"    which of its verses             "grace"    lean on the next draw
##   "incense", "name"  hours till lighting incense or paying for a name counts again
##   "paid"     how many names you've paid for, ever

const DAY := 24.0
## "value" runs from 1, the best, to -1, the worst. "weight" is how many of
## them are in the box, before karma leans on it.
const FORTUNES: Array[Dictionary] = [
	{"kanji": "大吉", "name": "Great blessing", "value": 1.0, "weight": 10.0, "verses": [
		"The lift arrives before you press for it. Get in. Don't ask it why.",
		"A dropped coin rolls all the way home. Follow it down the stairs."]},
	{"kanji": "吉", "name": "Blessing", "value": 0.6, "weight": 22.0, "verses": [
		"Somebody left the light on. It was for you.",
		"The queue is long, but the window is open."]},
	{"kanji": "小吉", "name": "Small blessing", "value": 0.3, "weight": 22.0, "verses": [
		"Half a bun is still warm in the middle.",
		"It rains in the shaft. You are standing one step to the left."]},
	{"kanji": "末吉", "name": "Blessing to come", "value": 0.0, "weight": 18.0, "verses": [
		"Not today. The letter is still going round the sorting room.",
		"The kettle has been filled. Nobody has lit the ring."]},
	{"kanji": "凶", "name": "Curse", "value": -0.5, "weight": 18.0, "verses": [
		"The stair you know best is missing a step.",
		"Two people are talking about you. One of them is wrong."]},
	{"kanji": "大凶", "name": "Great curse", "value": -1.0, "weight": 10.0, "verses": [
		"Every door is a door. Tonight they all open towards you.",
		"The dog that never barks has stopped not barking."]},
]
const CURSED := 5
## How hard karma pulls the draw one way or the other.
const PULL := 1.4
const INCENSE_GRACE := 0.3
## What the best or worst luck does to a chance, either way.
const REACH := 0.5
## Tying a bad fortune to the wire leaves this much of it with you.
const TIED := 0.5
## With the best luck, how often something you search has Kin in it you'd have
## missed, and the most there can be.
const FIND_CHANCE := 0.4
const FIND_MOST := 4
const GOOD_COLOR := Color(1.0, 0.8, 0.42)
const BAD_COLOR := Color(0.78, 0.4, 0.42)
const PLAIN_COLOR := Color(0.78, 0.76, 0.7)

static var state := {}


## Time's gone by on the hive's clock.
static func pass_hours(hours: float) -> void:
	for key: String in ["left", "incense", "name"]:
		if state.has(key):
			state[key] = float(state[key]) - hours
			if float(state[key]) <= 0.0:
				state.erase(key)
	if not state.has("left"):
		for key: String in ["fortune", "tied", "number", "verse"]:
			state.erase(key)


static func has_fortune() -> bool:
	return state.has("fortune")


static func fortune() -> Dictionary:
	return FORTUNES[clampi(int(state.get("fortune", 3)), 0, FORTUNES.size() - 1)]


## Your luck right now, from -1 (terrible) to 1 (wonderful), 0 for none.
static func value() -> float:
	if not has_fortune():
		return 0.0
	return float(fortune()["value"]) * (TIED if state.get("tied", false) else 1.0)


## `chance` (0 to 1) of something you wouldn't want.
static func bad(chance: float) -> float:
	return clampf(chance * (1.0 - REACH * value()), 0.0, 1.0)


## `chance` (0 to 1) of something you would.
static func good(chance: float) -> float:
	return clampf(chance * (1.0 + REACH * value()), 0.0, 1.0)


## How likely each of FORTUNES is, adding up to 1, for somebody whose scales
## lean `tilt` (Karma.tilt()).
static func odds(tilt: float) -> Array[float]:
	var lean := clampf(tilt + float(state.get("grace", 0.0)), -1.0, 1.0)
	var result: Array[float] = []
	var total := 0.0
	for entry in FORTUNES:
		var weight := float(entry["weight"]) * exp(PULL * lean * float(entry["value"]))
		result.append(weight)
		total += weight
	for i in result.size():
		result[i] /= total
	return result


## Draws a fortune for the day. `roll` is 0 to 1.
static func draw(tilt: float, roll := randf()) -> void:
	var chances := odds(tilt)
	var pick := chances.size() - 1
	for i in chances.size():
		roll -= chances[i]
		if roll < 0.0:
			pick = i
			break
	state.erase("grace")
	_take(pick)


## The dead saw what you did.
static func curse() -> void:
	_take(CURSED)


static func _take(which: int) -> void:
	state["fortune"] = which
	state["left"] = DAY
	state["number"] = randi_range(1, 99)
	state["verse"] = randi() % (FORTUNES[which]["verses"] as Array).size()
	state.erase("tied")


## A bad fortune can be tied up and half of it left behind.
static func can_tie() -> bool:
	return value() < 0.0 and not state.get("tied", false)


static func tie() -> void:
	if can_tie():
		state["tied"] = true


## Kin that turns up in something searched for the first time, in good luck.
static func extra_kin(roll := randf()) -> int:
	var chance := FIND_CHANCE * maxf(value(), 0.0)
	if roll >= chance:
		return 0
	return 1 + int(FIND_MOST * roll / chance)


## The same, put in with the rest of what's there.
static func sweeten(contents: Dictionary) -> void:
	var found := extra_kin()
	if found > 0:
		contents[Traders.KIN] = int(contents.get(Traders.KIN, 0)) + found


static func color() -> Color:
	if is_zero_approx(value()):
		return PLAIN_COLOR
	return GOOD_COLOR if value() > 0.0 else BAD_COLOR


## "Great curse, tied", for the HUD and the karma page.
static func title() -> String:
	return String(fortune()["name"]) + (", tied" if state.get("tied", false) else "")


static func hours_left() -> int:
	return ceili(float(state.get("left", 0.0)))


## "GREAT CURSE  21H", in its colour, for under the character card.
static func hud_line() -> String:
	return "[color=#%s]%s  %dH[/color]" % [color().lightened(0.15).to_html(false), title().to_upper(), hours_left()]


## What it does for you, in a line.
static func effect() -> String:
	if is_zero_approx(value()):
		return "No luck either way, for a day."
	if value() > 0.0:
		return "For a day, small chances go your way. Things you search may have a little Kin in them, and bad water sits easier."
	return "For a day, small chances go against you. Bad water turns on you sooner, and thugs slip more of your punches."
