class_name SewingPose
extends DrinkerPose
## Puts a seated machinist's hands either side of the needle, over the sitting
## clip: they feed the cloth through, stop, and go back for more (TailorHand).

## Where the hands go, in world space: the left one and the right one.
var left_hand := Vector3.ZERO
var right_hand := Vector3.ZERO
## Which way the cloth goes, away from them (world space).
var away := Vector3.FORWARD
## False with the hands back where the clip has them.
var working := true
## How long one seam takes (seconds), and how far along they started.
var seam := 2.4
var phase := 0.0

const FLAT_CURL: Array[float] = [0.18, 0.45, 0.7]
const FEED := 0.075

var _time := 0.0
var _left := Basis.IDENTITY


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null or (_body.is_empty() and not _find_body(skeleton)):
		return
	if not working:
		return
	curl = FLAT_CURL
	_time += delta
	var along := fposmod(_time / seam + phase, 1.0)
	# Slowly through under the needle, then quickly back.
	var pushed := smoothstep(0.0, 0.75, along) * (1.0 - smoothstep(0.82, 1.0, along))
	var lifted := 0.02 * sin(PI * clampf(inverse_lerp(0.8, 1.0, along), 0.0, 1.0))
	var shift := away * (pushed - 0.5) * FEED + Vector3.UP * lifted
	var to_skeleton := skeleton.global_transform.affine_inverse()
	_lay_hand(skeleton, "l", to_skeleton * (left_hand + shift))
	_lay_hand(skeleton, "r", to_skeleton * (right_hand + shift))


func _lay_hand(skeleton: Skeleton3D, side: String, target: Vector3) -> void:
	var out := 1.0 if side == "l" else -1.0
	_reach(skeleton, side, target, Vector3(out * 0.8, -0.6, -0.35))
	# Flat on the cloth: the hand bone turned from how it rests, palm down.
	var index: int = _arms[side][2]
	var hand := skeleton.get_bone_global_pose(index)
	var fingers := Vector3(-out * 0.28, -0.12, 1.0).normalized()
	if side == "r":
		var inward := Vector3.UP.cross(fingers).normalized()
		hand.basis = Basis(fingers, inward.cross(fingers), inward) * Basis(_along, _out, _toward_index).inverse()
	else:
		var axes := _left_axes(skeleton)
		var inward := fingers.cross(Vector3.UP).normalized()
		hand.basis = Basis(fingers, fingers.cross(inward), inward) * axes.inverse()
	skeleton.set_bone_global_pose(index, hand)
	if side == "r":
		_close_hand(skeleton)


## The left hand's own axes, as BatGrip works out the right's: along the
## fingers, out of the palm and toward the forefinger.
func _left_axes(skeleton: Skeleton3D) -> Basis:
	if _left != Basis.IDENTITY:
		return _left
	var from_hand := skeleton.get_bone_global_rest(_arms["l"][2]).affine_inverse()
	var first := from_hand * skeleton.get_bone_global_rest(skeleton.find_bone("index_01_l")).origin
	var last := from_hand * skeleton.get_bone_global_rest(skeleton.find_bone("pinky_01_l")).origin
	var knuckles := (first + last) / 2.0
	var toward := (first - last).normalized()
	var along := (knuckles - toward * knuckles.dot(toward)).normalized()
	_left = Basis(along, along.cross(toward), toward)
	return _left

