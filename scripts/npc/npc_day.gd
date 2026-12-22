class_name NpcDay
extends RefCounted
## Somebody's day: the errands they run (NpcErrands) and the hour of each,
## by the hive's clock. It comes round again every day. In between, they do
## whatever they like (NpcRoutine).
##
## Written in NpcCast as "day", a list of entries:
##   {"at": 12.5, "do": "noodles"}
##   {"at": 20.5, "do": "pod", "until": 6.5}   when they get up again

## An errand they haven't got round to within this many hours is skipped
## (nobody has breakfast at noon because the player slept through the morning).
const WINDOW := 1.5
## How often they'll set out again when something gets in the way.
const TRIES := 3

var entries: Array = []

## Per entry: how many times they've set out this time round.
var _tries: Array[int] = []


func _init(day: Array) -> void:
	entries = day
	_tries.resize(day.size())


## Index of the errand they ought to be on at `hour`, or -1.
func due(hour: float) -> int:
	var found := -1
	for i in entries.size():
		var late := fposmod(hour - float(entries[i]["at"]), 24.0)
		if late >= WINDOW:
			_tries[i] = 0  # Missed or long done: ready for next time round.
		elif found == -1 and _tries[i] < TRIES:
			found = i
	return found


func errand(index: int) -> String:
	return entries[index]["do"]


func set_out(index: int) -> void:
	_tries[index] += 1


## Done, or given up on till tomorrow.
func finish(index: int) -> void:
	_tries[index] = TRIES


## True once someone who went to bed on entry `index` should be up.
func is_morning(index: int, hour: float) -> bool:
	var at: float = entries[index]["at"]
	var until: float = entries[index].get("until", at + 8.0)
	return fposmod(hour - at, 24.0) >= fposmod(until - at, 24.0)
