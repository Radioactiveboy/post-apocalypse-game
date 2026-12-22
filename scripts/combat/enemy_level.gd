class_name EnemyLevel
extends RefCounted
## What an enemy's level is worth: health, how hard they hit, the experience
## for knocking them out, and the skulls on their nameplate.
##
## Levels belong to the enemy, on the same scale as the survivor's
## (Progression), and don't move as you level up: come back stronger and the
## same thug is easier. Each kind of enemy has a "build" on top, two
## multipliers that make a frail old woman or a stim-pumped King what they are
## at any level.

const HEALTH_BASE := 70.0
const HEALTH_PER_LEVEL := 10.0
## Share of Fists.MOVES' damage.
const DAMAGE_BASE := 0.65
const DAMAGE_PER_LEVEL := 0.05
const XP_BASE := 15
const XP_PER_LEVEL := 10
## Levels above the survivor at which each skull after the first lights up.
const SKULL_GAPS: Array[int] = [1, 3, 5, 9]


static func health(level: int, build := 1.0) -> float:
	return roundf((HEALTH_BASE + HEALTH_PER_LEVEL * level) * build)


static func damage(level: int, build := 1.0) -> float:
	return (DAMAGE_BASE + DAMAGE_PER_LEVEL * level) * build


## Experience for knocking them out.
static func experience(level: int) -> int:
	return XP_BASE + XP_PER_LEVEL * level


## Danger rating, 1 to 5, to a survivor of `player_level`.
static func skulls(level: int, player_level: int) -> int:
	var count := 1
	for gap in SKULL_GAPS:
		if level - player_level >= gap:
			count += 1
	return count
