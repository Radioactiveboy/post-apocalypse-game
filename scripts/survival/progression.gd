class_name Progression
extends RefCounted
## The survivor's level and skills. Experience comes from knocking people
## out (EnemyLevel), picking locks and moving quests on (XP_REWARDS); each level
## raises max health and gives a skill point to put into any skill on the
## Skills page of the character menu. The player reads the skills back
## through bonus() and applies them (see player.gd).

signal changed
signal levelled_up(level: int)

const MAX_LEVEL := 30
const MAX_RANK := 10
const HEALTH_PER_LEVEL := 10.0
const POINTS_PER_LEVEL := 1
## Experience for the first level-up; each one after needs XP_STEP more.
const XP_BASE := 100
const XP_STEP := 60
## Experience for things the survivor does. A knockout pays by the level of
## whoever went down (EnemyLevel.experience).
const XP_REWARDS := {
	"lock_picked": 20,
	"quest_stage": 60,
}

## Skill id -> name, what it does, the bonus per rank and how to show it.
## "format" is filled with the total bonus as a percentage.
const SKILLS := {
	"strength": {
		"name": "Strength",
		"blurb": "Foundry arms. Every punch lands harder.",
		"per_rank": 0.05,
		"format": "+%d%% punch damage",
		"color": Color(0.95, 0.42, 0.24),
	},
	"endurance": {
		"name": "Endurance",
		"blurb": "Get your wind back faster after a sprint or a scrap.",
		"per_rank": 0.08,
		"format": "+%d%% stamina recovery",
		"color": Color(0.98, 0.74, 0.3),
	},
	"agility": {
		"name": "Agility",
		"blurb": "Light on your feet. Walk and run that bit quicker.",
		"per_rank": 0.02,
		"format": "+%d%% movement speed",
		"color": Color(0.55, 0.88, 0.5),
	},
	"toughness": {
		"name": "Toughness",
		"blurb": "Thick skin from a hard life. Hits hurt less.",
		"per_rank": 0.03,
		"format": "-%d%% damage taken",
		"color": Color(0.5, 0.72, 0.95),
	},
	"lockpicking": {
		"name": "Lockpicking",
		"blurb": "A steady hand on the pick, and on a cipher ring. The mark is easier to hit.",
		"per_rank": 0.08,
		"format": "+%d%% wider lock windows",
		"color": Color(0.85, 0.66, 0.98),
	},
	"metabolism": {
		"name": "Metabolism",
		"blurb": "Used to going without. Hunger and thirst creep up slower.",
		"per_rank": 0.04,
		"format": "-%d%% hunger and thirst",
		"color": Color(0.35, 0.9, 0.85),
	},
}
const ORDER: Array[String] = ["strength", "endurance", "agility", "toughness", "lockpicking", "metabolism"]

var level := 1
## Experience into the current level.
var xp := 0
## Skill points not yet spent.
var points := 0
## The design tattooed on them for good (Tattoos.DEFS), or "" for bare skin.
var ink := "":
	set(value):
		ink = value
		changed.emit()
var _ranks := {}  # skill id -> int


## Experience needed to go from the current level to the next.
func xp_to_next() -> int:
	return XP_BASE + (level - 1) * XP_STEP


func is_max_level() -> bool:
	return level >= MAX_LEVEL


## Max health bonus from levels so far, and the tattoo.
func bonus_health() -> float:
	return (level - 1) * HEALTH_PER_LEVEL + Tattoos.bonus_health(ink)


func rank(skill: String) -> int:
	return int(_ranks.get(skill, 0))


## The skill's total bonus as a fraction (0.15 for +15%), and the tattoo's.
func bonus(skill: String) -> float:
	return rank(skill) * float(SKILLS[skill]["per_rank"]) + Tattoos.bonus(ink, skill)


## What a skill gives at a rank, as shown on the Skills page.
static func describe(skill: String, at_rank: int) -> String:
	var def: Dictionary = SKILLS[skill]
	return def["format"] % roundi(at_rank * float(def["per_rank"]) * 100.0)


func can_raise(skill: String) -> bool:
	return points > 0 and rank(skill) < MAX_RANK


## Spends a skill point on a skill. Returns false if it can't.
func raise(skill: String) -> bool:
	if not SKILLS.has(skill) or not can_raise(skill):
		return false
	_ranks[skill] = rank(skill) + 1
	points -= 1
	changed.emit()
	return true


## Gives experience for something done (a key of XP_REWARDS).
func reward(deed: String) -> void:
	add_xp(int(XP_REWARDS.get(deed, 0)))


func add_xp(amount: int) -> void:
	if amount <= 0 or is_max_level():
		return
	xp += amount
	var gained := 0
	while not is_max_level() and xp >= xp_to_next():
		xp -= xp_to_next()
		level += 1
		points += POINTS_PER_LEVEL
		gained += 1
	if is_max_level():
		xp = 0
	changed.emit()
	if gained > 0:
		levelled_up.emit(level)


func save_state() -> Dictionary:
	return {"level": level, "xp": xp, "points": points, "ranks": _ranks.duplicate(), "ink": ink}


func load_state(state: Dictionary) -> void:
	level = clampi(int(state.get("level", 1)), 1, MAX_LEVEL)
	xp = int(state.get("xp", 0))
	points = int(state.get("points", 0))
	_ranks.clear()
	var ranks: Dictionary = state.get("ranks", {})
	for skill: String in ranks:
		if SKILLS.has(skill):
			_ranks[skill] = clampi(int(ranks[skill]), 0, MAX_RANK)
	var design := str(state.get("ink", ""))
	ink = design if Tattoos.DEFS.has(design) else ""
	changed.emit()
