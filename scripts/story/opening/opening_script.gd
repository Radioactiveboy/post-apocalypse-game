class_name OpeningScript
extends RefCounted
## The opening film's running order (OpeningFilm): which stage is on when,
## what's said and what's written up. Seconds from the start of the film; the
## score (tools/opening/score.py) is cut to the same times.

enum Set { FOUNDRY, ORBIT, RIDE, NONE, HALL }

const SOUNDS := "res://assets/audio/opening/%s.ogg"

## [when, which set, which of its shots]. Each lasts until the next.
const SHOTS: Array = [
	[0.0, Set.FOUNDRY, 0], [4.6, Set.FOUNDRY, 1], [7.2, Set.FOUNDRY, 2], [11.0, Set.FOUNDRY, 3], [16.2, Set.FOUNDRY, 4],
	[20.6, Set.RIDE, 0], [27.4, Set.ORBIT, 0], [37.5, Set.ORBIT, 2],
	[45.0, Set.RIDE, 1], [50.2, Set.RIDE, 4], [56.9, Set.RIDE, 2], [67.6, Set.RIDE, 3],
	[73.0, Set.ORBIT, 1], [93.9, Set.NONE, 0], [100.7, Set.HALL, 0], [105.5, Set.HALL, 1],
]
## When it's over, and the game's yours.
const LENGTH := 108.9

## Black, or smog, over the picture: [from, to, how much at each, colour].
const FADES: Array = [
	[0.0, 0.6, 1.0, 1.0, Color.BLACK], [0.6, 2.6, 1.0, 0.0, Color.BLACK],
	[20.1, 20.6, 0.0, 1.0, Color.BLACK], [20.6, 21.3, 1.0, 0.0, Color.BLACK],
	[26.0, 27.4, 0.0, 1.0, Color(0.16, 0.095, 0.06)], [27.4, 29.4, 1.0, 0.0, Color(0.16, 0.095, 0.06)],
	[44.2, 45.0, 0.0, 1.0, Color.BLACK], [45.0, 45.7, 1.0, 0.0, Color.BLACK],
	[72.3, 73.0, 0.0, 1.0, Color.BLACK], [73.0, 74.3, 1.0, 0.0, Color.BLACK],
	[92.9, 93.9, 0.0, 1.0, Color.BLACK], [93.9, 100.7, 1.0, 1.0, Color.BLACK], [100.7, 101.9, 1.0, 0.0, Color.BLACK],
]

## What's said: [when, the recording, [[from, to, words]...] (from the start of it)].
const VOICES: Array = [
	[11.6, "mother", [[0.2, 2.2, "Are you nearly finished, son?"], [2.3, 4.0, "It's been days."], [4.75, 6.2, "Come home."], [6.6, 8.1, "We need you."]]],
	[28.4, "planet", [[0.2, 2.6, "This is Ichiro Prime."], [3.0, 6.2, "And you live in the Hives of the Jade Palace."], [6.35, 8.8, "The biggest city in the galaxy."], [9.1, 10.95, "Run by House Takahashi..."], [11.0, 14.8, "...and the endlessly powerful Crown Prince Ichiro."]]],
	[45.7, "zone", [[0.1, 2.8, "This is Zone I-22."], [3.05, 6.5, "An industrial district, built for one purpose:"], [6.6, 11.0, "to fill the coffers of the corporations... and of the House."], [11.35, 13.5, "You are one such worker."], [13.7, 15.6, "One of billions."]]],
	[62.0, "home", [[0.1, 2.4, "Home is Happy Heights."], [2.5, 4.0, "Megablock One."], [4.1, 6.2, "Fifteen floors up."], [6.5, 9.0, "You need to get home."]]],
	[74.5, "destiny", [[0.1, 4.0, "And yet, without knowing it, you carry a secret."], [4.4, 6.35, "Written in your genetic code..."], [6.4, 11.1, "...is the truth that will unravel the very existence of the Imperial dynasty."], [11.7, 16.6, "One man's destiny, to change the future of the entire galaxy..."], [16.85, 19.0, "...starts at rock bottom."]]],
	[102.3, "driver", [[0.1, 2.5, "Happy Heights! End of the line!"], [2.9, 4.6, "Come on, get a move on."], [4.65, 6.4, "I haven't got all night."]]],
]
## The bus the foundry's own sounds are on, while it's up.
const DIN := &"OpeningDin"
## Who's talking, over their words, if it isn't plain.
const SPEAKERS := {"mother": "MUM", "driver": "CARRIER DRIVER"}

## The handset going, and being answered.
const RINGS := 9.4
const ANSWERED := 11.4

## Written up in the corner: [from, to, big, small].
const CAPTIONS: Array = [
	[2.2, 6.2, "DAGBORE FOUNDRY 9", "END OF SHIFT.  DAY FOUR."],
	[30.4, 35.0, "ICHIRO PRIME", "HIVES OF THE JADE PALACE"],
	[46.2, 50.0, "ZONE I-22", "INDUSTRIAL DISTRICT"],
]

const TITLE := 94.5
const TITLE_GONE := 100.5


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
