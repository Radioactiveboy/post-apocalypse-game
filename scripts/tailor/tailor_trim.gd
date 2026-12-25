class_name TailorTrim
extends RefCounted
## What shows of Orie Kasuga's work on whoever's wearing it (GearVisuals): the
## plates sewn on a jacket's chest or down the thighs, and the pockets. Set
## out in the survivor's rest pose, in metres, facing +Z, like NpcGear.

const STEEL := Color(0.4, 0.38, 0.35)
const CANVAS := Color(0.33, 0.27, 0.18)
const THREAD := Color(0.8, 0.76, 0.64)
## How far out a pocket sits on a vest, which is thicker than a jacket (m).
const OVER_VEST := 0.04
const PACK_PATH := "res://assets/tailor/porters_pack.glb"
const PACK_BONE := "spine_03"


## The pieces for one garment, each fixed to its bone. Free them to take the
## garment off.
static func attach(skeleton: Skeleton3D, id: String) -> Array[Node3D]:
	var pieces: Array[Node3D] = []
	if not Tailoring.is_made(id):
		return pieces
	var slot := Items.equip_slot(Tailoring.base(id))
	var dye := Tailoring.dye_of(id)
	var cloth: Color = (Tailoring.DYES[dye]["color"] as Color).darkened(0.25) if dye != "" else CANVAS
	if slot == "torso":
		var out := OVER_VEST if BodyArmour.is_vest(id) else 0.0
		if Tailoring.has_work(id, "plated"):
			_fix(pieces, skeleton, "spine_03", _chest_plates())
		if Tailoring.has_work(id, "pockets"):
			for side: float in [-1.0, 1.0]:
				_fix(pieces, skeleton, "spine_01", _pocket(cloth, Vector3(side * 0.085, 1.1, 0.128 + out), side * 22.0, 0.11))
	elif slot == "legs" and Tailoring.has_work(id, "pockets"):
		_fix(pieces, skeleton, "thigh_l", _pocket(cloth, Vector3(0.185, 0.72, 0.035), 84.0, 0.13))
		_fix(pieces, skeleton, "thigh_r", _pocket(cloth, Vector3(-0.185, 0.72, 0.035), -84.0, 0.13))
	return pieces


static func _fix(pieces: Array[Node3D], skeleton: Skeleton3D, bone_name: String, piece: Node3D) -> void:
	var bone := skeleton.find_bone(bone_name)
	if bone == -1:
		piece.free()
		return
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = bone_name
	skeleton.add_child(attachment)
	piece.transform = skeleton.get_bone_global_rest(bone).affine_inverse() * piece.transform
	attachment.add_child(piece)
	pieces.append(attachment)


## The porter's pack in the survivor's rest pose, on his back.
static func porters_pack() -> Node3D:
	var holder := Node3D.new()
	holder.name = "PortersPack"
	var model := pack_model()
	model.position = Vector3(0.0, 1.27, -0.19)
	model.rotation_degrees = Vector3(4.0, 180.0, 0.0)
	model.scale = Vector3.ONE * 0.9
	holder.add_child(model)
	# The straps, over the shoulders and down the chest.
	var hide := _material(Color(0.13, 0.08, 0.05), 0.7)
	for side: float in [-1.0, 1.0]:
		holder.add_child(_strap(hide, Vector3(side * 0.095, 1.5, -0.1), Vector3(side * 0.1, 1.535, 0.03)))
		holder.add_child(_strap(hide, Vector3(side * 0.1, 1.535, 0.03), Vector3(side * 0.11, 1.47, 0.118)))
		holder.add_child(_strap(hide, Vector3(side * 0.11, 1.47, 0.118), Vector3(side * 0.13, 1.3, 0.128)))
		holder.add_child(_strap(hide, Vector3(side * 0.13, 1.3, 0.128), Vector3(side * 0.185, 1.17, 0.03)))
		holder.add_child(_strap(hide, Vector3(side * 0.185, 1.17, 0.03), Vector3(side * 0.15, 1.12, -0.1)))
	return holder


## The pack by itself, its middle at the origin and its lid facing +Z.
static func pack_model() -> Node3D:
	var model := (load(PACK_PATH) as PackedScene).instantiate() as Node3D
	var canvas := FurnitureKit.cloth(Color(0.42, 0.34, 0.2))
	var looks := {
		"PackCanvas": canvas,
		"PackRoll": FurnitureKit.cloth(Color(0.45, 0.14, 0.1)),
		"PackStrap": _material(Color(0.16, 0.095, 0.055), 0.7),
		"PackBuckle": _material(Color(0.7, 0.52, 0.24), 0.4, 0.8),
		"PackPatch": _material(Color(0.16, 0.24, 0.44), 0.95),
	}
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		for kind: String in looks:
			if String(part.name).begins_with(kind):
				part.material_override = looks[kind]
	return model


## A tape measure hung round somebody's neck, the ends down their front.
static func tape_measure(skeleton: Skeleton3D) -> void:
	var tape := _material(Color(0.8, 0.62, 0.12), 0.6)
	var holder := Node3D.new()
	holder.name = "TapeMeasure"
	for side: float in [-1.0, 1.0]:
		var low := 1.12 if side < 0.0 else 1.2
		var points: Array[Vector3] = [Vector3(side * 0.02, 1.565, -0.055), Vector3(side * 0.075, 1.555, 0.02), Vector3(side * 0.072, 1.5, 0.125), Vector3(side * 0.07, 1.42, 0.17), Vector3(side * 0.066, 1.33, 0.192), Vector3(side * 0.062, low, 0.186)]
		for i in points.size() - 1:
			var strip := _strap(tape, points[i], points[i + 1])
			strip.scale = Vector3(0.42, 0.35, 1.0)
			holder.add_child(strip)
		holder.add_child(_box(_material(Color(0.6, 0.6, 0.58), 0.4, 0.8), Vector3(0.02, 0.012, 0.006), points[-1]))
	var pieces: Array[Node3D] = []
	_fix(pieces, skeleton, "spine_03", holder)


static func _strap(material: Material, from: Vector3, to: Vector3) -> MeshInstance3D:
	var strap := _box(material, Vector3(0.045, 0.012, from.distance_to(to) + 0.012), (from + to) / 2.0)
	strap.basis = Basis.looking_at(to - from, Vector3.UP if absf((to - from).normalized().y) < 0.9 else Vector3.BACK)
	return strap


## Two rows of cards cut from scrap, laced on across the chest.
static func _chest_plates() -> Node3D:
	var holder := Node3D.new()
	holder.name = "ChestPlates"
	var lace := _material(THREAD, 0.9)
	for row in 2:
		for i in 4:
			var steel := _material(STEEL.darkened(0.12 * ((i * 3 + row) % 3)), 0.5, 0.7)
			var across := (i - 1.5) * 0.058
			var turn := (i - 1.5) * 13.0
			var card := Node3D.new()
			card.position = Vector3(across, 1.415 - row * 0.088, 0.176 - (i - 1.5) * (i - 1.5) * 0.008 + row * 0.002)
			card.rotation_degrees = Vector3(-9.0 + row * 12.0, turn, 0.0)
			card.add_child(_box(steel, Vector3(0.054, 0.094, 0.005), Vector3.ZERO))
			for x: float in [-0.013, 0.013]:
				card.add_child(_box(lace, Vector3(0.005, 0.02, 0.003), Vector3(x, 0.031, 0.0035)))
			holder.add_child(card)
	return holder


static func _pocket(cloth: Color, at: Vector3, turn: float, size: float) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Pocket"
	holder.position = at
	holder.rotation_degrees.y = turn
	var body := _material(cloth, 0.95)
	var flap := _material(cloth.darkened(0.25), 0.95)
	holder.add_child(_box(body, Vector3(size, size * 1.05, 0.034), Vector3.ZERO))
	holder.add_child(_box(flap, Vector3(size * 1.06, size * 0.42, 0.012), Vector3(0.0, size * 0.36, 0.018)))
	holder.add_child(_box(_material(THREAD, 0.9), Vector3(size * 0.98, 0.004, 0.003), Vector3(0.0, size * 0.18, 0.024)))
	holder.add_child(_box(_material(Color(0.6, 0.45, 0.2), 0.4, 0.8), Vector3(0.014, 0.014, 0.005), Vector3(0.0, size * 0.25, 0.025)))
	return holder


static func _material(color: Color, rough: float, metal: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = rough
	material.metallic = metal
	return material


static func _box(material: Material, size: Vector3, at: Vector3) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	box.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = box
	instance.position = at
	return instance
