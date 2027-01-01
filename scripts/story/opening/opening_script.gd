class_name OpeningScript
extends RefCounted
## The opening film's running order (OpeningFilm): which stage is on when,
## what's said and what's written up. Seconds from the start of the film; the
## score (tools/opening/score.py) is cut to the same times.

enum Set { ORBIT, RIDE, WALL, NONE, HALL }

const SOUNDS := "res://assets/audio/opening/%s.ogg"

## [when, which set, which of its shots]. Each lasts until the next.
const SHOTS: Array = [
	[0.0, Set.RIDE, 0], [8.4, Set.ORBIT, 0], [20.4, Set.ORBIT, 2],
	[27.9, Set.RIDE, 1], [33.1, Set.RIDE, 4], [39.7, Set.RIDE, 5], [45.0, Set.RIDE, 6],
	[53.4, Set.WALL, 0], [63.0, Set.WALL, 1],
	[71.8, Set.RIDE, 7], [76.3, Set.RIDE, 2], [86.4, Set.RIDE, 3],
	[92.0, Set.ORBIT, 1], [112.9, Set.NONE, 0], [119.7, Set.HALL, 0], [124.5, Set.HALL, 1],
]
## When it's over, and the game's yours.
const LENGTH := 127.9

## Black, or smog, over the picture: [from, to, how much at each, colour].
const FADES: Array = [
	[0.0, 0.5, 1.0, 1.0, Color.BLACK], [0.5, 2.2, 1.0, 0.0, Color.BLACK],
	[7.0, 8.4, 0.0, 1.0, Color(0.16, 0.095, 0.06)], [8.4, 10.4, 1.0, 0.0, Color(0.16, 0.095, 0.06)],
	[27.1, 27.9, 0.0, 1.0, Color.BLACK], [27.9, 28.6, 1.0, 0.0, Color.BLACK],
	[52.9, 53.4, 0.0, 1.0, Color.BLACK], [53.4, 54.4, 1.0, 0.0, Color.BLACK],
	[71.1, 71.8, 0.0, 1.0, Color.BLACK], [71.8, 72.4, 1.0, 0.0, Color.BLACK],
	[91.3, 92.0, 0.0, 1.0, Color.BLACK], [92.0, 93.3, 1.0, 0.0, Color.BLACK],
	[111.9, 112.9, 0.0, 1.0, Color.BLACK], [112.9, 119.7, 1.0, 1.0, Color.BLACK], [119.7, 120.9, 1.0, 0.0, Color.BLACK],
]

## What's said: [when, the recording, [[from, to, words]...] (from the start of it)].
const VOICES: Array = [
	[11.3, "planet", [[0.2, 2.6, "This is Ichiro Prime."], [3.0, 6.2, "And you live in the Hives of the Jade Palace."], [6.35, 8.8, "The biggest city in the galaxy."], [9.1, 10.95, "Run by House Takahashi..."], [11.0, 14.8, "...and the endlessly powerful Crown Prince Ichiro."]]],
	[28.6, "zone", [[0.1, 2.8, "This is Zone I-22."], [3.05, 6.5, "An industrial district, built for one purpose:"], [6.6, 11.0, "to fill the coffers of the corporations... and of the House."], [11.35, 13.5, "You are one such worker."], [13.7, 15.6, "One of billions."]]],
	[45.5, "shift", [[0.35, 3.4, "Four days on the line at Foundry Nine."], [3.6, 5.75, "You have breathed its smoke..."], [5.8, 7.6, "...and paid for the air."]]],
	[54.5, "wall", [[0.1, 3.1, "Beyond the smog stands the Wall."], [3.35, 8.0, "Inside it, the Jade Palace, where the lamps never go out."], [8.5, 11.5, "Outside it... everyone else."], [12.5, 17.2, "No one from Zone I-22 has ever seen the other side."]]],
	[72.4, "calls", [[0.1, 3.2, "Your mother has called eleven times."], [3.75, 5.8, "\"Come home,\" she says."], [6.0, 7.7, "\"We need you.\""]]],
	[80.8, "home", [[0.1, 2.4, "Home is Happy Heights."], [2.5, 4.0, "Megablock One."], [4.1, 6.2, "Fifteen floors up."], [6.5, 9.0, "You need to get home."]]],
	[93.5, "destiny", [[0.1, 4.0, "And yet, without knowing it, you carry a secret."], [4.4, 6.35, "Written in your genetic code..."], [6.4, 11.1, "...is the truth that will unravel the very existence of the Imperial dynasty."], [11.7, 16.6, "One man's destiny, to change the future of the entire galaxy..."], [16.85, 19.0, "...starts at rock bottom."]]],
	[121.3, "driver", [[0.1, 2.5, "Happy Heights! End of the line!"], [2.9, 4.6, "Come on, get a move on."], [4.65, 6.4, "I haven't got all night."]]],
]
## Who's talking, over their words, if it isn't plain.
const SPEAKERS := {"driver": "CARRIER DRIVER"}

## Written up in the corner: [from, to, big, small].
const CAPTIONS: Array = [
	[13.3, 17.9, "ICHIRO PRIME", "HIVES OF THE JADE PALACE"],
	[29.1, 32.9, "ZONE I-22", "INDUSTRIAL DISTRICT"],
	[55.0, 59.6, "THE WALL", "INNER CITY.  NO ADMITTANCE."],
]

const TITLE := 113.5
const TITLE_GONE := 119.5


## Which of SHOTS is on at `time`.
static func shot_at(time: float) -> int:
	var on := 0
	for i in SHOTS.size():
		if time >= float(SHOTS[i][0]):
			on = i
	return on


static func shot_end(shot: int) -> float:
	return SHOTS[shot + 1][0] if shot + 1 < SHOTS.size() else LENGTH


## What's over the picture at `time`.
static func veil(time: float) -> Color:
	for fade: Array in FADES:
		if time >= float(fade[0]) and time < float(fade[1]):
			return Color(fade[4] as Color, lerpf(fade[2], fade[3], (time - float(fade[0])) / (float(fade[1]) - float(fade[0]))))
	return Color(0.0, 0.0, 0.0, 0.0)


## Somebody's part way through what they've got to say, pauses and all.
static func talking(time: float) -> bool:
	return VOICES.any(func(voice: Array) -> bool: return time >= float(voice[0]) and time < float(voice[0]) + float(voice[2][-1][1]))


## [who, words] at `time`, or [].
static func said(time: float) -> Array:
	for voice: Array in VOICES:
		for line: Array in voice[2]:
			if time >= float(voice[0]) + float(line[0]) and time < float(voice[0]) + float(line[1]):
				return [SPEAKERS.get(voice[1], ""), line[2]]
	return []
