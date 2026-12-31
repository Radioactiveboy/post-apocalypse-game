class_name BeatNod
extends SkeletonModifier3D
## Nods somebody's head, and rolls their shoulders a little, to whatever the
## Sweatbox is playing (SweatboxSound.nod()), over what they're doing already.

## [bone, how much of the nod it gets, how much of the sway].
const PARTS: Array = [["spine_01", 0.12, 0.5], ["spine_03", 0.22, 0.35], ["neck_01", 0.5, -0.3], ["head", 0.7, -0.35]]

var sound: SweatboxSound
## How far (radians), and how far behind the beat (in nods).
var depth := 0.2
var sway := 0.07
var late := 0.0

var _bones: Array[int] = []


static func give(model: CharacterModel, sound: SweatboxSound, depth: float, sway: float, late: float) -> void:
	var skeleton := model.get_skeleton()
	if skeleton == null:
		return
	var nod := BeatNod.new()
	nod.name = "BeatNod"
	nod.sound = sound
	nod.depth = depth
	nod.sway = sway
	nod.late = late
	skeleton.add_child(nod)


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	if sound == null or skeleton == null:
		return
	if _bones.is_empty():
		for part: Array in PARTS:
			_bones.append(skeleton.find_bone(part[0]))
	var beat := sound.nods() - late
	# Down hard on the beat and up slow.
	var part := fposmod(beat, 1.0)
	var down := pow(1.0 - part, 2.2) * smoothstep(0.0, 0.12, part) - 0.18
	var side := sin(beat * PI)
	for i in _bones.size():
		if _bones[i] < 0:
			continue
		var pose := skeleton.get_bone_global_pose(_bones[i])
		pose.basis = Basis(Vector3.RIGHT, down * depth * float(PARTS[i][1])) * Basis(Vector3.BACK, side * sway * float(PARTS[i][2])) * pose.basis
		skeleton.set_bone_global_pose(_bones[i], pose)
