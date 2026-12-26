class_name LocoStance
extends RefCounted
## Another way of standing and stepping about, blended over a character's
## ordinary one: creeping along crouched, or behind a raised gun. It has a
## still pose and a step each way (ahead, back, to the sides), picked by where
## the body goes against where it faces, at the pace it goes.
##
## Make one, give it to CharacterModel.add_stance(), and set `goal` as it
## should come and go.

const WAYS := {"ahead": Vector2(0.0, 1.0), "right": Vector2(1.0, 0.0), "back": Vector2(0.0, -1.0), "left": Vector2(-1.0, 0.0)}
## Standing blends into stepping between these speeds (m/s).
const MOVE_START := 0.1
const MOVE_FULL := 0.7
const MOVE_FADE := 0.2
## How quickly the steps swing round to a new direction (per second).
const STEER := 9.0
const MIN_PLAYBACK := 0.6
const MAX_PLAYBACK := 1.9

var name := ""
## The clips (with their library): "still", each of WAYS, and "turn_left"
## and "turn_right" to step round on the spot.
var clips := {}
## Ground speed (m/s) of each of WAYS' clips, and how fast the turns go
## (radians a second).
var speeds := {}
## How much it should show, 0 to 1, and how long it takes to get there (s).
var goal := 0.0
var fade := 0.22

var _tree: AnimationTree
var _amount := 0.0
var _move := 0.0
var _turn := 0.0
var _heading := Vector2(0.0, 1.0)


func _init(stance_name: String, stance_clips: Dictionary, stance_speeds: Dictionary) -> void:
	name = stance_name
	clips = stance_clips
	speeds = stance_speeds


## Adds its nodes after `source` (a node of `root` that's connected to nothing
## now). Returns the node that puts out the result, or "" if a clip's missing.
func build(tree: AnimationTree, root: AnimationNodeBlendTree, player: AnimationPlayer, source: String) -> String:
	for clip: String in clips.values():
		if not player.has_animation(clip):
			return ""
		# The motion library's strides loop already, and may be shared.
		var animation := player.get_animation(clip)
		if animation.loop_mode != Animation.LOOP_LINEAR:
			animation.loop_mode = Animation.LOOP_LINEAR
	_tree = tree
	root.add_node(name + "_still", _node(clips["still"]))
	var steps := AnimationNodeBlendSpace2D.new()
	steps.sync_mode = AnimationNodeBlendSpace2D.SYNC_MODE_CYCLIC_MUTABLE
	steps.min_space = Vector2(-10.0, -10.0)
	steps.max_space = Vector2(10.0, 10.0)
	for way: String in WAYS:
		steps.add_blend_point(_node(clips[way]), WAYS[way] * float(speeds[way]), -1, way)
	root.add_node(name + "_steps", steps)
	root.add_node(name + "_pace", AnimationNodeTimeScale.new())
	root.connect_node(name + "_pace", 0, name + "_steps")
	var standing := name + "_still"
	if clips.has("turn_left"):
		var side := AnimationNodeTransition.new()
		side.input_count = 2
		side.xfade_time = 0.2
		root.add_node(name + "_side", side)
		for i in 2:
			var turn: String = ["turn_left", "turn_right"][i]
			side.set_input_name(i, turn)
			root.add_node("%s_%s" % [name, turn], _node(clips[turn]))
			root.connect_node(name + "_side", i, "%s_%s" % [name, turn])
		root.add_node(name + "_turn_pace", AnimationNodeTimeScale.new())
		root.connect_node(name + "_turn_pace", 0, name + "_side")
		root.add_node(name + "_turn", AnimationNodeBlend2.new())
		root.connect_node(name + "_turn", 0, standing)
		root.connect_node(name + "_turn", 1, name + "_turn_pace")
		standing = name + "_turn"
	root.add_node(name + "_move", AnimationNodeBlend2.new())
	root.connect_node(name + "_move", 0, standing)
	root.connect_node(name + "_move", 1, name + "_pace")
	root.add_node(name, AnimationNodeBlend2.new())
	root.connect_node(name, 0, source)
	root.connect_node(name, 1, name + "_move")
	return name


## Every physics frame: how the body moves over the ground in its own axes
## (X to its right, Y ahead, m/s), and how fast it turns (radians a second).
func drive(delta: float, velocity: Vector2, turning: float) -> void:
	_amount = move_toward(_amount, goal, delta / fade)
	_tree.set("parameters/%s/blend_amount" % name, smoothstep(0.0, 1.0, _amount))
	if _amount <= 0.0:
		return
	var speed := velocity.length()
	_move = move_toward(_move, smoothstep(MOVE_START, MOVE_FULL, speed), delta / MOVE_FADE)
	_tree.set("parameters/%s_move/blend_amount" % name, _move)
	if speed > 0.05:
		var heading := velocity / speed
		_heading = heading if _move < 0.05 else Vector2.from_angle(lerp_angle(_heading.angle(), heading.angle(), 1.0 - exp(-STEER * delta)))
	var reach := _reach(_heading)
	_tree.set("parameters/%s_steps/blend_position" % name, _heading * reach)
	_tree.set("parameters/%s_pace/scale" % name, clampf(speed / reach, MIN_PLAYBACK, MAX_PLAYBACK))
	if clips.has("turn_left"):
		var wanted := smoothstep(CharacterModel.TURN_START, CharacterModel.TURN_FULL, absf(turning)) if speed < MOVE_FULL else 0.0
		_turn = move_toward(_turn, wanted, delta / 0.2)
		_tree.set("parameters/%s_turn/blend_amount" % name, _turn)
		if wanted > 0.0:
			var way := "turn_left" if turning > 0.0 else "turn_right"
			if _tree.get("parameters/%s_side/current_state" % name) != way:
				_tree.set("parameters/%s_side/transition_request" % name, way)
			_tree.set("parameters/%s_turn_pace/scale" % name, clampf(absf(turning) / float(speeds[way]), MIN_PLAYBACK, MAX_PLAYBACK))


## How far out the steps lie that way: on the line between the two either side.
func _reach(heading: Vector2) -> float:
	var ahead: float = speeds["ahead" if heading.y >= 0.0 else "back"]
	var side: float = speeds["right" if heading.x >= 0.0 else "left"]
	return 1.0 / (absf(heading.y) / ahead + absf(heading.x) / side)


func _node(clip: String) -> AnimationNodeAnimation:
	var node := AnimationNodeAnimation.new()
	node.animation = clip
	return node
