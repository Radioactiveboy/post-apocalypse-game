class_name BodyShape
extends RefCounted
## Gives everybody their own body: the Kings' bulk, a thug's ribs, an old
## man's stoop of a belly. Six bodies (made by tools/character/extract_faces.py
## and baked into face_shapes.res) are mixed into the wearer's mesh and
## whatever's on it follows, so any clothes fit any body. The skeleton doesn't
## change, so neither do the clips, grips and gear that go on it.
##
## A look (NpcLook) needn't say anything: its "build", "height" and its face's
## "age" pick a body. To choose, give it a "body": one of KINDS, or a
## Dictionary of {kind: amount}. "none" keeps the survivor's own body, only
## scaled, for whoever wears plate cut to it (SecurityArmour).

## Hard muscle under some fat; lean muscle; a gut; skin and bone; narrow and
## soft; old.
const KINDS: Array[String] = ["bruiser", "cut", "heavy", "wiry", "slight", "old"]
const NONE := "none"
## Build over height that's all bruiser, and that's all wiry.
const BIG := 1.16
const THIN := 0.86
## Anybody shorter is a child.
const CHILD := 0.8
## How much of a "build" is still plain width once the body has changed.
const WIDTH := 0.4
## From what age (NpcFace, 0 to 1) a body starts to go, and by how much.
const OLD_AGE := 0.62
const OLDEST := 0.85

## How much further out the shoulders sit (a share of the collarbone). Only
## the rest of the arm moves with them, so it reaches just as far.
const SHOULDERS := {"bruiser": 0.16, "cut": 0.07, "heavy": 0.05, "wiry": -0.05, "slight": -0.12, "old": -0.08}


## {shape name: weight} for `look`, for NpcFace to mix in with the face.
static func of(look: Dictionary) -> Dictionary:
	var chosen: Variant = look.get("body", "")
	var mix := {}
	if chosen is Dictionary:
		mix = chosen
	elif chosen == NONE:
		return {}
	else:
		mix = _guess(look, chosen)
	var total := 0.0
	for kind: String in mix:
		total += mix[kind]
	var shapes := {}
	for kind: String in mix:
		if not kind in KINDS:
			push_warning("BodyShape: no body called " + kind)
		elif mix[kind] > 0.01:
			# More than a whole body is no longer a person.
			shapes["body-" + kind] = mix[kind] / maxf(total, 1.0)
	return shapes


## How the model is scaled for `look`. Bodies carry most of the difference in
## build, so a big man isn't also stretched sideways, head and all.
static func scale_of(look: Dictionary) -> Vector3:
	var height: float = look.get("height", 1.0)
	var width: float = look.get("build", 1.0)
	# The survivor's own rags have no other body to change to.
	if not of(look).is_empty() and not (look.get("outfit", []) as Array).is_empty():
		width = lerpf(height, width, WIDTH)
	return Vector3(width, height, width)


## Sets the shoulders for `shapes` (from of()). No clip moves a shoulder along
## its collarbone, so it stays where it's put.
static func set_frame(skeleton: Skeleton3D, shapes: Dictionary) -> void:
	var wider := 0.0
	for shape: String in shapes:
		wider += SHOULDERS.get(shape.trim_prefix("body-"), 0.0) * shapes[shape]
	for side: String in ["l", "r"]:
		var arm := skeleton.find_bone("upperarm_" + side)
		if arm != -1:
			skeleton.set_bone_pose_position(arm, skeleton.get_bone_rest(arm).origin * (1.0 + wider))
	FoldRoom.give(skeleton, shapes.get("body-bruiser", 0.0) + shapes.get("body-heavy", 0.0) * 0.4)


## `kind` is what he'd be if he's big or thin enough to be anything.
static func _guess(look: Dictionary, kind: String) -> Dictionary:
	var stout: float = look.get("build", 1.0) / look.get("height", 1.0)
	var age: float = look.get("face", {}).get("age", 0.45)
	var mix := {}
	if kind == "" and look.get("height", 1.0) < CHILD:
		# Wide for that height, not strong.
		return {"slight": 1.0}
	if kind != "":
		# Asked for, so never less than most of the way there.
		var far := (stout - 1.0) / (THIN - 1.0) if kind in ["wiry", "slight"] else (stout - 1.0) / (BIG - 1.0)
		mix[kind] = clampf(0.7 + 0.3 * far, 0.7, 1.0)
	elif stout >= 1.0:
		var big := clampf((stout - 1.0) / (BIG - 1.0), 0.0, 1.0)
		# It goes to fat with the years.
		var fat := smoothstep(0.35, 0.65, age)
		mix = {"bruiser": big * (1.0 - fat), "heavy": big * fat}
	else:
		var thin := clampf((stout - 1.0) / (THIN - 1.0), 0.0, 1.0)
		var boy := smoothstep(0.35, 0.15, age)
		mix = {"wiry": thin * (1.0 - boy), "slight": thin * boy}
	var gone := clampf((age - OLD_AGE) / (1.0 - OLD_AGE), 0.0, 1.0) * OLDEST
	for each: String in mix:
		mix[each] *= 1.0 - gone * 0.6
	mix["old"] = mix.get("old", 0.0) + gone
	return mix
