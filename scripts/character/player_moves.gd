class_name PlayerMoves
extends RefCounted
## What only the player's body does (tools/character/player_moves.py): it
## creeps crouched and steps about behind a raised gun in every direction,
## leaps, lands and rolls, all from motion capture. Kept in their own file so
## a crowd of NPCs doesn't carry them.

const CLIPS_PATH := "res://assets/characters/player_moves.glb"
const LIBRARY := "moves"
## Setting off faster than this (m/s) a jump is a leap off one foot.
const STRIDE_LEAP_SPEED := 3.0

## How each goes over the ground (m/s) and turns, as player_moves.py prints.
const CREEP_SPEEDS := {"ahead": 1.33, "left": 1.55, "right": 1.49, "back": 1.36, "turn_left": 1.03, "turn_right": 1.54}
const AIM_SPEEDS := {"ahead": 1.2, "left": 1.4, "right": 1.4, "back": 1.34, "turn_left": 1.24, "turn_right": 1.15}

var _model: CharacterModel
var _creep: LocoStance
var _aim: LocoStance


## Call once the model's loaded, and after Defence has bound its own roll.
func _init(model: CharacterModel) -> void:
	_model = model
	model.add_clip_library(CLIPS_PATH, LIBRARY)
	_creep = LocoStance.new("creep", _named("Creep", true), CREEP_SPEEDS)
	model.add_stance(_creep)
	var aim := _named("Aim", false)
	aim["turn_left"] = "motion/Turn_Left"
	aim["turn_right"] = "motion/Turn_Right"
	_aim = LocoStance.new("aim", aim, AIM_SPEEDS)
	_aim.fade = 0.18
	model.add_stance(_aim)
	model.add_action("roll", ["dodge_roll"], false, true)
	model.add_action("land", ["leap_land"])
	leap(0.0)


func _named(prefix: String, turns: bool) -> Dictionary:
	var clips := {"still": "%s/%s" % [LIBRARY, prefix]}
	for way: String in LocoStance.WAYS:
		clips[way] = "%s/%s_%s" % [LIBRARY, prefix, way.capitalize()]
	if turns:
		clips["turn_left"] = "%s/%s_Turn_Left" % [LIBRARY, prefix]
		clips["turn_right"] = "%s/%s_Turn_Right" % [LIBRARY, prefix]
	return clips


## Picks the jump for one that sets off at `speed` (m/s).
func leap(speed: float) -> void:
	var clip := "stride_leap" if speed > STRIDE_LEAP_SPEED else "leap"
	_model.add_action("jump", [clip])
	_model.add_action("air", [clip + "_air"], true)


## Every physics frame, before the model's update_locomotion(): down low, or square
## behind a raised gun or weapon.
func update(crouched: bool, squared_up: bool) -> void:
	_creep.goal = 1.0 if crouched else 0.0
	_aim.goal = 1.0 if squared_up and not crouched else 0.0
