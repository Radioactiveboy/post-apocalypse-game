class_name GuardStance
extends RefCounted
## The fighting stance of a CharacterModel, blended over its locomotion while
## `fighting` is set: stood side-on with the fists up, moving in short guard
## steps (player_combat.glb, made by tools/character/fight_clips.py). Going
## faster than those can carry them, or turning on the spot, the legs go back
## to the everyday strides and only the hands stay up.
##
## Adds these to the model's blend tree, after whatever fed "top":
##
##   guard_hands (Blend2, back and arms only): the locomotion as it was, with
##   the guard's upper body over it
##   guard (Blend2): that, with guard_move over it: guard_still or guard_steps,
##   a blend space of the steps by the way they go and their speed

## Which way each step goes (X to the right, Y ahead) at the ground speed
## (m/s) it was captured at, as fight_clips.py prints them.
const STEPS := {
	"Guard_Forward": Vector2(0.0, 0.65), "Guard_Forward_Fast": Vector2(0.0, 2.12),
	"Guard_Back": Vector2(0.0, -0.62), "Guard_Back_Fast": Vector2(0.0, -2.17),
	"Guard_Left": Vector2(-0.71, 0.0), "Guard_Right": Vector2(0.67, 0.0),
}
## Speeds the steps stretch to, ahead or back and to the sides: from there to
## RUN_OFF times that, the everyday strides take over the legs.
const FASTEST := Vector2(1.45, 2.9)
const RUN_OFF := 1.35
const MAX_PLAYBACK := 2.0
const FADE := 0.22
const MOVE_FADE := 0.15
## How quickly the steps take up a new way of going (per second).
const SWING_ROUND := 18.0
const UPPER: Array[String] = ["spine_01", "spine_02", "spine_03", "neck_01", "head", "clavicle", "upperarm", "lowerarm", "hand", "thumb", "index", "middle", "ring", "pinky"]

var _model: CharacterModel
var _tree: AnimationTree
var _amount := 0.0
var _legs := 0.0
var _move := 0.0
## How they're moving, as STEPS has it (m/s), smoothed: from ahead to back
## it goes through standing, not round by the side.
var _going := Vector2.ZERO


static func build(model: CharacterModel) -> GuardStance:
	var anim := model._anim
	# Whichever library the fighting clips were loaded as.
	var from := ""
	for library in anim.get_animation_library_list():
		if anim.has_animation(library + "/Guard"):
			from = library + "/"
	if from == "":
		return null
	for clip: String in ["Guard"] + STEPS.keys():
		anim.get_animation(from + clip).loop_mode = Animation.LOOP_LINEAR
	var stance := GuardStance.new()
	stance._model = model
	stance._tree = model._tree
	var root := model._tree_root
	var hands := AnimationNodeBlend2.new()
	hands.filter_enabled = true
	var guard_clip := anim.get_animation(from + "Guard")
	for track in guard_clip.get_track_count():
		var path := guard_clip.track_get_path(track)
		for part in UPPER:
			if path.get_concatenated_subnames().begins_with(part):
				hands.set_filter_path(path, true)
	var steps := AnimationNodeBlendSpace2D.new()
	steps.sync_mode = AnimationNodeBlendSpace2D.SYNC_MODE_CYCLIC_MUTABLE
	steps.min_space = Vector2(-4.0, -4.0)
	steps.max_space = Vector2(4.0, 4.0)
	for clip: String in STEPS:
		steps.add_blend_point(model._clip_node(from + clip), STEPS[clip], -1, clip)
	root.add_node("guard_up", model._clip_node(from + "Guard"))
	root.add_node("guard_still", model._clip_node(from + "Guard"))
	root.add_node("guard_steps", steps)
	root.add_node("guard_speed", AnimationNodeTimeScale.new())
	root.add_node("guard_move", AnimationNodeBlend2.new())
	root.add_node("guard_hands", hands)
	root.add_node("guard", AnimationNodeBlend2.new())
	root.disconnect_node("top", 0)
	root.connect_node("guard_speed", 0, "guard_steps")
	root.connect_node("guard_move", 0, "guard_still")
	root.connect_node("guard_move", 1, "guard_speed")
	root.connect_node("guard_hands", 0, model._loco_out)
	root.connect_node("guard_hands", 1, "guard_up")
	root.connect_node("guard", 0, "guard_hands")
	root.connect_node("guard", 1, "guard_move")
	root.connect_node("top", 0, "guard")
	model._loco_out = "guard"
	stance._show()
	return stance


## Every physics frame, with how fast they cross the ground.
func drive(speed: float, delta: float) -> void:
	var up := _model.fighting and not _model.crouched and not _model.in_stance()
	_amount = move_toward(_amount, 1.0 if up else 0.0, delta / FADE)
	if _amount <= 0.0:
		if _legs > 0.0:
			_legs = 0.0
			_show()
		return
	var body := _model.get_parent() as CharacterBody3D
	var velocity := body.velocity if body else Vector3.ZERO
	var local := _model.global_basis.orthonormalized().inverse() * velocity
	_going = _going.lerp(Vector2(local.x, -local.z), 1.0 - exp(-SWING_ROUND * delta))
	var heading := _going.normalized() if _going.length() > 0.05 else Vector2(0.0, 1.0)
	speed = _going.length()
	var fastest := _ellipse(heading, FASTEST)
	var off := smoothstep(fastest, fastest * RUN_OFF, speed)
	# Turning round on the spot is the everyday steps' job as well.
	off = maxf(off, _model._turn)
	_legs = move_toward(_legs, 1.0 - off, delta / FADE)
	_move = move_toward(_move, smoothstep(0.08, 0.4, speed), delta / MOVE_FADE)
	var ahead: float = (STEPS["Guard_Forward_Fast"] if heading.y >= 0.0 else STEPS["Guard_Back_Fast"]).length()
	var slow_ahead: float = (STEPS["Guard_Forward"] if heading.y >= 0.0 else STEPS["Guard_Back"]).length()
	var side: float = (STEPS["Guard_Right"] if heading.x >= 0.0 else STEPS["Guard_Left"]).length()
	var slowest := _diamond(heading, Vector2(side, slow_ahead))
	var pace := clampf(speed, slowest, maxf(_diamond(heading, Vector2(side, ahead)), slowest))
	_tree.set("parameters/guard_steps/blend_position", heading * pace)
	_tree.set("parameters/guard_speed/scale", clampf(speed / pace, CharacterModel.MIN_PLAYBACK, MAX_PLAYBACK))
	_show()


## Straight onto guard, for somebody nobody calls drive() for.
func snap() -> void:
	_amount = 1.0
	_legs = 1.0
	_move = 0.0
	_show()


func _show() -> void:
	_tree.set("parameters/guard_hands/blend_amount", smoothstep(0.0, 1.0, _amount))
	_tree.set("parameters/guard/blend_amount", smoothstep(0.0, 1.0, _amount) * smoothstep(0.0, 1.0, _legs))
	_tree.set("parameters/guard_move/blend_amount", _move)


## How far out along `heading` the straight line between a point on each axis
## lies (as CharacterModel._ring_radius()), and an ellipse through them.
static func _diamond(heading: Vector2, axes: Vector2) -> float:
	return 1.0 / (absf(heading.x) / axes.x + absf(heading.y) / axes.y)


static func _ellipse(heading: Vector2, axes: Vector2) -> float:
	return 1.0 / Vector2(heading.x / axes.x, heading.y / axes.y).length()
