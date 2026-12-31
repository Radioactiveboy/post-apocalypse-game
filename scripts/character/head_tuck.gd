class_name HeadTuck
extends SkeletonModifier3D
## Finds where a character's eyes are once everything else has posed them, and
## while `tucked` shrinks the head away to nothing, with the hair, hat and mask
## on it, so FirstPerson can look out from there. A plain shape casts the
## head's shadow meanwhile.
##
## The skeleton gets its own pose back after each frame, so nothing else sees
## the head go. Has to come after the modifiers that turn the head.

const HEAD := "head"
## What's shrunk: the neck and so the head on it, or from a step behind the
## eyes (a raised guard) the neck would be in the way.
const NECK := "neck_01"
## From the head bone to between the eyes and just clear of the face, with the
## body at rest, facing +Z (m).
const EYES := Vector3(0.0, 0.045, 0.125)
## How high they are, stood still (m).
const STANDING := 1.73
## Not quite nothing: a bone of no size has no inverse.
const TINY := 0.001
## The head's shadow: its middle from the head bone, and its size (m).
const SHADOW_AT := Vector3(0.0, 0.06, 0.02)
const SHADOW_SIZE := Vector3(0.17, 0.26, 0.21)

var tucked := false
## Where the eyes are in the character's own space (it faces -Z).
var eyes := Vector3(0.0, STANDING, -0.15)

var _head := -1
var _neck := -1
var _character: Node3D
var _upright: Basis
var _shadow: MeshInstance3D


func setup(skeleton: Skeleton3D, character: CharacterModel) -> bool:
	_head = skeleton.find_bone(HEAD)
	_neck = skeleton.find_bone(NECK)
	if _head == -1 or _neck == -1:
		return false
	_character = character
	_upright = skeleton.get_bone_global_rest(_head).basis.orthonormalized().inverse()
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 16
	ball.rings = 8
	_shadow = MeshInstance3D.new()
	_shadow.name = "HeadShadow"
	_shadow.mesh = ball
	_shadow.visible = false
	character.add_child(_shadow)
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	return true


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	var pose := skeleton.get_bone_global_pose(_head)
	# How the head's turned from rest, about the bone.
	var turned := Transform3D(pose.basis.orthonormalized() * _upright, pose.origin)
	var to_character := _character.global_transform.affine_inverse() * skeleton.global_transform
	eyes = to_character * (turned * EYES)
	_shadow.visible = tucked
	if tucked:
		_shadow.transform = to_character * turned * Transform3D(Basis.from_scale(SHADOW_SIZE), SHADOW_AT)
		skeleton.set_bone_pose_scale(_neck, Vector3.ONE * TINY)
