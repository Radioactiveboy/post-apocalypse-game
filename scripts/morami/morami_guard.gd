class_name MoramiGuard
extends SecurityOfficer
## Morami's own security, on the concourse outside the pharmacy (Warden Ito by
## day, and Warden Sato from the evening, see GuardCast): the same
## breed as Wesland's officer (talk, examine, or make a serious mistake) in
## spotless white plate with a jade sight.

const PLATE := Color(0.86, 0.93, 0.97)
const PLATE_DARK := Color(0.16, 0.18, 0.2)
const VISOR_SIGHT := Color(0.15, 1.0, 0.7)
const MORAMI_EXAMINE := "White plate without a scratch on it, which down here is the most frightening thing about it. A gold camellia on the shoulder where a badge number should be. The jade sight behind the visor rests on your hands, then your pockets, then your hands."
const MORAMI_KO_LINES: Array[String] = ["Mind the step.", "Morami wishes you a swift recovery.", "We do sell something for that."]

const MARCH_SPEED := 1.25

var _route: Array[Vector3] = []
var _route_face := Vector3.INF


func _init() -> void:
	super._init()
	npc_id = "morami_guard"
	display_name = "Warden Ito"
	role = "Morami security warden"
	dialogue_id = "morami_guard"
	faction = "morami"
	voice = {"pitch": 88.0, "vowels": "eoi", "rasp": 0.25, "rate": 0.9}
	ko_lines = MORAMI_KO_LINES
	examine = MORAMI_EXAMINE
	look = look.duplicate()
	look["top"] = Color(0.1, 0.12, 0.14)
	look["boots"] = Color(0.2, 0.21, 0.23)


func _ready() -> void:
	super._ready()
	_repaint()


## Walks `points` (world space) one after another, straight there: they're
## inside, where the townsfolk's navigation doesn't go. He takes up his post
## at the last, looking toward `facing`. A fight comes first.
func march(points: Array[Vector3], facing: Vector3) -> void:
	_legs.clear()
	stop()
	_stand_still()
	_route = points.duplicate()
	_route_face = facing


func is_marching() -> bool:
	return not _route.is_empty()


func _physics_process(delta: float) -> void:
	if _route.is_empty() or is_fighting() or in_conversation:
		super._physics_process(delta)
		return
	var step := _route[0] - global_position
	step.y = 0.0
	if step.length() < 0.08:
		_route.remove_at(0)
		if _route.is_empty():
			face(_route_face)
		return
	var pace := minf(MARCH_SPEED * delta, step.length())
	global_position += step.normalized() * pace
	_turn_and_animate(step.normalized() * MARCH_SPEED, delta)


## Street thugs swinging at the player catch him now and then. He doesn't
## leave his post, or a door standing open, over that.
func take_hit(damage: float, attacker: Node3D, direction: Vector3) -> void:
	if attacker and not attacker.is_in_group(PLAYER_GROUP):
		if not is_fighting():
			_say(shrug_lines)
		return
	super.take_hit(damage, attacker, direction)


## Swaps Wesland's orange for white over the shared armour, without touching
## the officer who's wearing the same meshes.
func _repaint() -> void:
	var skeleton := model.get_skeleton()
	if skeleton == null:
		return
	var white := SecurityArmour._material("plate").duplicate() as StandardMaterial3D
	# Without the wear and dirt painted into Wesland's.
	white.albedo_texture = null
	white.vertex_color_use_as_albedo = false
	white.albedo_color = PLATE
	white.roughness = 0.45
	var dark := SecurityArmour._material("dark").duplicate() as StandardMaterial3D
	dark.albedo_texture = null
	dark.vertex_color_use_as_albedo = false
	dark.albedo_color = PLATE_DARK
	var sight := SecurityArmour._visor_material().duplicate() as ShaderMaterial
	if sight:
		sight.set_shader_parameter("sight", VISOR_SIGHT)
	var hidden := StandardMaterial3D.new()
	hidden.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	hidden.albedo_color = Color(0.0, 0.0, 0.0, 0.0)
	for node in skeleton.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.mesh == null:
			continue
		for i in part.mesh.get_surface_count():
			var source: Material = part.get_active_material(i)
			if source == SecurityArmour._material("plate"):
				part.set_surface_override_material(i, white)
			elif source == SecurityArmour._material("dark"):
				part.set_surface_override_material(i, dark)
			elif source is ShaderMaterial and sight and (source as ShaderMaterial).shader == sight.shader:
				part.set_surface_override_material(i, sight)
			elif source is StandardMaterial3D and _is_decal(source as StandardMaterial3D):
				# Wesland's name off his chest.
				part.set_surface_override_material(i, hidden)
	_add_crest(skeleton)


static func _is_decal(material: StandardMaterial3D) -> bool:
	return material.albedo_texture != null and material.albedo_texture.resource_path.begins_with(SecurityArmour.DECAL_DIR)


## The camellia in gold on his breastplate.
func _add_crest(skeleton: Skeleton3D) -> void:
	var bone := skeleton.find_bone("spine_03")
	if bone == -1:
		return
	var holder := BoneAttachment3D.new()
	holder.name = "Crest"
	holder.bone_name = "spine_03"
	skeleton.add_child(holder)
	var rest := Node3D.new()
	rest.transform = skeleton.get_bone_global_rest(bone).affine_inverse()
	holder.add_child(rest)
	var batch := MeshBatch.new()
	MoramiKit.crest(batch, Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0.0, 1.41, 0.2)), 0.062, MoramiKit.gold(), MoramiKit.gold(), MoramiKit.jade(2.0))
	batch.build(rest, "Mesh", false)
