class_name StrikeReach
extends SkeletonModifier3D
## Puts a blow where it's aimed: as a punch or kick comes to full stretch, the
## arm or leg throwing it bends or straightens so the fist (or the ball of the
## foot) meets a point on the other body, then goes back to the captured
## move. Fists says where and when.

## Bones of each limb: root, middle, end, and what does the hitting.
const LIMBS := {
	"hand_l": ["upperarm_l", "lowerarm_l", "hand_l", "middle_01_l"],
	"hand_r": ["upperarm_r", "lowerarm_r", "hand_r", "middle_01_r"],
	"foot_l": ["thigh_l", "calf_l", "foot_l", "ball_l"],
}
## Seconds it takes to come in before the blow lands, stays, and lets go.
const COME_IN := 0.11
const STAY := 0.05
const LET_GO := 0.2
## Furthest it moves the fist off the captured path (m).
const FURTHEST := 0.4
## Knuckles lead the middle finger's own joint by this much (m).
const KNUCKLES := 0.03

var limb := ""
## In the world.
var point := Vector3.ZERO
## Seconds till the blow lands (negative once it has).
var due := -1.0


func start(which: String, seconds: float) -> void:
	limb = which if LIMBS.has(which) else ""
	due = seconds
	active = limb != ""


func stop() -> void:
	# Lets go smoothly from wherever it had got to.
	if due > 0.0:
		due = -STAY if due < COME_IN * 0.5 else -INF


func _process_modification_with_delta(delta: float) -> void:
	due -= delta
	if limb == "" or due < -STAY - LET_GO:
		active = false
		return
	var weight := 1.0 - smoothstep(0.0, COME_IN, due) if due > 0.0 else 1.0 - smoothstep(STAY, STAY + LET_GO, -due)
	if weight <= 0.0:
		return
	var skeleton := get_skeleton()
	var bones: Array[int] = []
	for bone_name: String in LIMBS[limb]:
		var bone := skeleton.find_bone(bone_name)
		if bone < 0:
			return
		bones.append(bone)
	var root := skeleton.get_bone_global_pose(bones[0]).origin
	var end := skeleton.get_bone_global_pose(bones[2]).origin
	var tip := skeleton.get_bone_global_pose(bones[3]).origin
	var goal := skeleton.global_transform.affine_inverse() * point
	# The hand keeps its own angle, so its wrist moves as far as the knuckles.
	var shift := (goal - (goal - root).normalized() * KNUCKLES - tip).limit_length(FURTHEST) * weight
	bend(skeleton, bones[0], bones[1], bones[2], end + shift)


## Bends a limb (three bones, by index) so the end of it is at `goal`, in the
## skeleton's space, or as near as it stretches. The elbow stays on the side
## it was, or goes towards `elbow` if that's given.
static func bend(skeleton: Skeleton3D, root_bone: int, middle_bone: int, end_bone: int, goal: Vector3, elbow := Vector3.ZERO) -> void:
	var root := skeleton.get_bone_global_pose(root_bone)
	var middle := skeleton.get_bone_global_pose(middle_bone)
	var end := skeleton.get_bone_global_pose(end_bone)
	var a := root.origin.distance_to(middle.origin)
	var b := middle.origin.distance_to(end.origin)
	var to_goal := goal - root.origin
	var far := clampf(to_goal.length(), absf(a - b) + 0.02, (a + b) * 0.995)
	var line := to_goal.normalized()
	var out := middle.origin - root.origin if elbow == Vector3.ZERO else elbow
	out -= line * out.dot(line)
	if out.length_squared() < 0.000001:
		return
	var along := (a * a - b * b + far * far) / (2.0 * far)
	var joint := root.origin + line * along + out.normalized() * sqrt(maxf(a * a - along * along, 0.0))
	var wrist := root.origin + line * far
	root.basis = Basis(Quaternion((middle.origin - root.origin).normalized(), (joint - root.origin).normalized())) * root.basis
	middle.basis = Basis(Quaternion((end.origin - middle.origin).normalized(), (wrist - joint).normalized())) * middle.basis
	middle.origin = joint
	end.origin = wrist
	skeleton.set_bone_global_pose(root_bone, root)
	skeleton.set_bone_global_pose(middle_bone, middle)
	skeleton.set_bone_global_pose(end_bone, end)
