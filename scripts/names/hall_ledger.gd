class_name HallLedger
extends RefCounted
## Whose drawers in the Hall of Names (HallOfNames) are paid for. Sixteen
## people (NamesLines.UNPAID) have nobody left to pay, and every couple of
## days, by the hive's clock, Ren has to wipe the next one to make room. You
## can pay to keep somebody lit, or have the core out of the drawer and sell
## it, and then there's nothing there to play.
##
## `state`, saved with the run (SaveGame), has KEPT, TAKEN or WIPED under the
## number of each person that's been settled one way or another, and hours to
## the next wipe under "left".

const KEPT := "kept"
const TAKEN := "taken"
const WIPED := "wiped"
const WIPE_EVERY := 48.0
## What the core out of a drawer is, as something to carry (Items).
const CORE := "recording_core"

static var state := {}


static func of(who: int) -> String:
	return state.get(who, "")


## Who'll be wiped next, or -1 if everybody's settled.
static func next() -> int:
	for i in NamesLines.UNPAID.size():
		if not state.has(i):
			return i
	return -1


static func hours_left() -> float:
	return float(state.get("left", WIPE_EVERY))


## How long somebody still owing has, with everyone ahead of them wiped first.
static func hours_for(who: int) -> float:
	var ahead := 0
	for i in who:
		if not state.has(i):
			ahead += 1
	return hours_left() + ahead * WIPE_EVERY


static func count(what: String) -> int:
	return state.values().count(what)


static func settle(who: int, what: String) -> void:
	if who == next():
		state["left"] = WIPE_EVERY  # The next one gets their full time.
	state[who] = what


## Time's gone by. Returns whoever it's been the end of.
static func pass_hours(hours: float) -> Array[int]:
	var wiped: Array[int] = []
	if next() < 0:
		return wiped
	var left := hours_left() - hours
	while left <= 0.0 and next() >= 0:
		wiped.append(next())
		state[next()] = WIPED
		left += WIPE_EVERY
	state["left"] = left
	return wiped
