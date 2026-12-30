class_name Spar
extends RefCounted
## A fight that's only for show, between two CharacterModels stood toe to toe
## (the gym's sparring, a brawl in the street): on guard, throwing any of the
## punches, each landing on the other one.

const MOVES: Array[String] = ["punch_jab", "punch_jab", "punch_cross", "punch_hook", "punch_uppercut", "punch_body", "punch_body_cross", "punch_haymaker"]


## Loads the fighting clips and puts their fists up.
static func ready(model: CharacterModel) -> void:
	model.add_clip_library("res://assets/characters/player_combat.glb", "combat")
	for move: String in Fists.MOVES:
		model.add_action(move, [move])
	if model.enable_guard():
		model.fighting = true
		model._guard.snap()
	var skeleton := model.get_skeleton()
	if skeleton and not skeleton.has_node("StrikeReach"):
		var strike := StrikeReach.new()
		strike.name = "StrikeReach"
		strike.active = false
		skeleton.add_child(strike)


## `hitter` throws one at `other`. Returns how long till it lands (s).
static func swing(hitter: CharacterModel, other: CharacterModel, move := "") -> float:
	if move == "":
		move = MOVES.pick_random()
	var def: Dictionary = Fists.MOVES[move]
	var due: float = float(def["impact"]) / Fists.PLAYBACK
	hitter.play_action(move, Fists.PLAYBACK)
	var skeleton := hitter.get_skeleton()
	var strike := skeleton.get_node_or_null("StrikeReach") as StrikeReach if skeleton else null
	var target := other.get_skeleton()
	if strike and target:
		var ahead := other.global_position - hitter.global_position
		ahead.y = 0.0
		strike.point = Fists.aim_point(target, def["aim"], ahead.normalized())
		strike.start(def["limb"], due)
	return due
