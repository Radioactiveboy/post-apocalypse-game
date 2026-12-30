class_name HitZones
extends RefCounted
## Which part of somebody a blow lands on, and how much worse or better that is
## for them. The head, jaw, throat and kidneys are weak spots; arms and legs
## can take it. What they wear there (Armour) is worked out on top.
##
## Parts are capsules on the bones, so they're where the body is: crouched,
## doubled over or on the floor. Anyone on the survivor's skeleton has them.
## Anything else can say for itself with zone_at(at: Vector3) -> String, or is
## the same all over ("").
##
## Wounds.strike() does all this for every blow; guns ask along() where each
## round goes in.

const HEAD := "head"
const FACE := "face"
const JAW := "jaw"
const THROAT := "throat"
const SHOULDER := "shoulder"
const CHEST := "chest"
const BELLY := "belly"
const BACK := "back"
const KIDNEYS := "kidneys"
const ARM := "arm"
const HAND := "hand"
const HIPS := "hips"
const LEG := "leg"
const FOOT := "foot"

## Scale on the damage of a blow there.
const DAMAGE := {
	HEAD: 1.4, FACE: 1.25, JAW: 1.4, THROAT: 1.6,
	CHEST: 1.0, BELLY: 1.1, BACK: 1.0, KIDNEYS: 1.4,
	SHOULDER: 0.85, ARM: 0.7, HAND: 0.6, HIPS: 0.9, LEG: 0.75, FOOT: 0.5,
}
## Rounds do this much more again to anything above the shoulders.
const SHOT := 1.3
const ABOVE_SHOULDERS: Array[String] = [HEAD, FACE, JAW, THROAT]
const LIMBS: Array[String] = [SHOULDER, ARM, HAND, LEG, FOOT]
## What the one who found a weak spot is told.
const CALLED := {HEAD: "HEAD", JAW: "JAW", THROAT: "THROAT", KIDNEYS: "KIDNEYS"}

## [zone, bone, from, to (in the body at rest), radius (m)].
const PARTS := [
	[HEAD, "head", Vector3(0.0, 1.8, 0.04), Vector3(0.0, 1.73, 0.07), 0.1],
	[THROAT, "neck_01", Vector3(0.0, 1.57, 0.02), Vector3(0.0, 1.64, 0.04), 0.06],
	[CHEST, "spine_03", Vector3(-0.08, 1.4, 0.03), Vector3(0.08, 1.4, 0.03), 0.135],
	[BELLY, "spine_01", Vector3(-0.05, 1.15, 0.02), Vector3(0.05, 1.15, 0.02), 0.125],
	[HIPS, "pelvis", Vector3(-0.07, 0.96, 0.01), Vector3(0.07, 0.96, 0.01), 0.12],
	[SHOULDER, "upperarm_l", Vector3(0.19, 1.5, 0.02), Vector3(0.25, 1.45, 0.02), 0.075],
	[SHOULDER, "upperarm_r", Vector3(-0.19, 1.5, 0.02), Vector3(-0.25, 1.45, 0.02), 0.075],
	[ARM, "upperarm_l", Vector3(0.3, 1.39, 0.02), Vector3(0.39, 1.29, 0.02), 0.05],
	[ARM, "upperarm_r", Vector3(-0.3, 1.39, 0.02), Vector3(-0.39, 1.29, 0.02), 0.05],
	[ARM, "lowerarm_l", Vector3(0.39, 1.29, 0.02), Vector3(0.51, 1.18, 0.19), 0.045],
	[ARM, "lowerarm_r", Vector3(-0.39, 1.29, 0.02), Vector3(-0.51, 1.18, 0.19), 0.045],
	[HAND, "hand_l", Vector3(0.53, 1.16, 0.22), Vector3(0.58, 1.11, 0.29), 0.045],
	[HAND, "hand_r", Vector3(-0.53, 1.16, 0.22), Vector3(-0.58, 1.11, 0.29), 0.045],
	[LEG, "thigh_l", Vector3(0.12, 0.88, 0.01), Vector3(0.16, 0.54, 0.03), 0.075],
	[LEG, "thigh_r", Vector3(-0.12, 0.88, 0.01), Vector3(-0.16, 0.54, 0.03), 0.075],
	[LEG, "calf_l", Vector3(0.16, 0.54, 0.03), Vector3(0.21, 0.15, 0.01), 0.055],
	[LEG, "calf_r", Vector3(-0.16, 0.54, 0.03), Vector3(-0.21, 0.15, 0.01), 0.055],
	[FOOT, "foot_l", Vector3(0.21, 0.06, 0.0), Vector3(0.21, 0.03, 0.15), 0.05],
	[FOOT, "foot_r", Vector3(-0.21, 0.06, 0.0), Vector3(-0.21, 0.03, 0.15), 0.05],
]
## The middle of the skull at rest; the face is what's in front of it, up to
## the brow, and the jaw everything there from the mouth down.
const SKULL := Vector3(0.0, 1.77, 0.055)
const FACE_FRONT := 0.5
const BROW := 1.79
const MOUTH := 1.688
## Longer than any shot goes (m).
const FAR := 200.0

## Where the blow being dealt right now lands, or "": Wounds.strike() says, for
## as long as it's calling take_hit().
static var struck := ""


## The part of `target` nearest `at`, for a blow going `direction`. `limbs`
## false for one that's gone past their arms and legs.
static func at_point(target: Node, at: Vector3, direction: Vector3, limbs := true) -> String:
	return _find(target, at, at, direction, limbs)["zone"]


## The part of `target` a round from `from` going `way` goes into: {"zone",
## "at" (where, in the world)}.
static func along(target: Node, from: Vector3, way: Vector3) -> Dictionary:
	return _find(target, from, from + way.normalized() * FAR, way, true)


## What a blow of `kind` (see Armour) there does, as a scale on its damage.
static func scale(zone: String, kind: String) -> float:
	return float(DAMAGE.get(zone, 1.0)) * (SHOT if kind == Armour.BULLET and zone in ABOVE_SHOULDERS else 1.0)


static func _find(target: Node, from: Vector3, to: Vector3, direction: Vector3, limbs: bool) -> Dictionary:
	if target.has_method("zone_at"):
		# Level with the target, near enough, is where it goes in.
		var middle := (target as Node3D).global_position
		var near := Geometry3D.get_closest_points_between_segments(from, to, middle, middle + Vector3.UP * 2.0)[0]
		return {"zone": target.call("zone_at", near), "at": near}
	var skeleton := Wounds.skeleton_of(target)
	if skeleton == null:
		return {"zone": "", "at": from}
	var size := skeleton.global_basis.get_scale().y
	var best := {"zone": "", "at": from}
	var best_score := INF
	for part: Array in PARTS:
		if not limbs and part[0] in LIMBS:
			continue
		var bone := skeleton.find_bone(part[1])
		if bone == -1:
			continue
		var posed := _posed(skeleton, bone)
		var near := Geometry3D.get_closest_points_between_segments(from, to, posed * (part[2] as Vector3), posed * (part[3] as Vector3))
		var radius := float(part[4]) * size
		var off := near[0].distance_to(near[1]) - radius
		# Of the parts a round goes through, the first; else whichever's nearest.
		var score := off
		var at := near[0]
		if off < 0.0 and from != to:
			at -= (to - from).normalized() * sqrt(maxf(radius * radius - (off + radius) * (off + radius), 0.0))
			score = from.distance_to(at) - FAR
		if score < best_score:
			best_score = score
			best = {"zone": part[0], "at": at, "posed": posed}
	if best_score < INF:
		best["zone"] = _refine(best["zone"], best["posed"], best["at"], direction)
	best.erase("posed")
	return best


## Tells the face and jaw from the rest of the head, and the back from the front.
static func _refine(zone: String, posed: Transform3D, at: Vector3, direction: Vector3) -> String:
	var into := posed.affine_inverse()
	var way := (into.basis * direction).normalized()
	match zone:
		HEAD:
			var place := into * at
			# From the front it's the side of him the blow came from that counts.
			var out := (place - way * 0.05 - SKULL) * Vector3(1.0, 0.0, 1.0)
			if out.normalized().z < FACE_FRONT or place.y > BROW:
				return HEAD
			return JAW if place.y < MOUTH else FACE
		CHEST:
			return BACK if way.z > 0.3 else CHEST
		BELLY:
			return KIDNEYS if way.z > 0.3 else BELLY
	return zone


## Takes a point of the body at rest to where `bone` has it now.
static func _posed(skeleton: Skeleton3D, bone: int) -> Transform3D:
	return skeleton.global_transform * LimpBody.pose_of(skeleton, bone) * skeleton.get_bone_global_rest(bone).affine_inverse()
