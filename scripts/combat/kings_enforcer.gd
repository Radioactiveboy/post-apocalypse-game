class_name KingsEnforcer
extends Thug
## A Kronos Kings enforcer on the toll gate at the foot of the Kings' stair
## (KingsStair): the back-alley thug's fighting brain in a far bigger body.
## Stim-pumped, half again your weight, in the Kings' mail tunic and red
## pauldron, swinging a length of scaffold pole that reaches further and hits
## three times as hard as a fist. He soaks up punishment and calls his mates
## in when it starts: a fight on the gate is a fight with every King on it.
## For now, nobody on the ground floor can win it.
##
## He stands at `home` minding the gate and doesn't jump anyone (no
## ambush_zone): he waits to be paid, and only a menu choice or a punch
## (provoke(), take_hit()) sets him off. Everyone in the same `crew` group
## joins in when one of them is set off.

## Thug.MAX_HEALTH is 90; you land 8 or 13 a punch.
const ENFORCER_HEALTH := 420.0
## Scales Fists.MOVES: a pole jab for 16, a full swing for 26, a shouted
## haymaker for over 40. The player has 100.
const ENFORCER_DAMAGE := 2.0
const POLE_REACH := 1.15
const POLE_RADIUS := 0.6
const POLE_COLOR := Color(0.42, 0.4, 0.38)
const NPC_CLIPS := "res://assets/characters/npc_clips.glb"

## Group shared by every enforcer on the same post.
@export var crew := "kings_toll_crew"
## NpcLook for him (see KingsStair for the two on the gate).
@export var look := {}

var _calling_crew := false


func _init() -> void:
	max_health = ENFORCER_HEALTH
	damage_scale = ENFORCER_DAMAGE
	display_name = "Kronos Kings enforcer"
	body_description = "A Kronos King, the size of a door, face down beside the toll gate. The pole's still in his fist. Amber stains crust round the port in his shoulder."
	loot = {"imperial_kin": 25, "scrap": 1}
	voice_pitch = 0.68
	ambush_lines = ["Toll's twenty. Pay or bleed.", "Kings' stair, rat.", "Wrong answer.", "Get him!"]
	hurt_lines = ["Heh.", "Tickles.", "That it?"]
	armor_lines = ["My turn.", "Kronos, baby!", "ENOUGH."]
	taunt_lines = ["Should've paid.", "Twenty Kin. Was it worth it?", "I'll fold you up.", "Lift, bro. Lift.", "Who let the rat up here?"]
	dodge_lines = ["Slow.", "Nope.", "Ha!"]
	haymaker_lines = ["HRRAAGH!", "CROWN HIM!"]
	win_lines = ["Toll's still twenty.", "Drag him down the stairs.", "Should've paid, rat."]
	give_up_lines = ["Yeah, run.", "Come back with twenty."]


func _ready() -> void:
	ambush_zone = AABB()
	add_to_group(crew)
	super._ready()
	_model.add_clip_library(NPC_CLIPS, "npc")
	_model.use_clip("idle", "Idle_Tough")
	_fists.reach = POLE_REACH
	_fists.hit_radius = POLE_RADIUS
	engaged_changed.connect(_on_engaged_changed)


func take_hit(damage: float, attacker: Node3D, direction: Vector3) -> void:
	super.take_hit(damage, attacker, direction)
	_call_crew()


func _apply_look(model: Node3D) -> void:
	var character := model as CharacterModel
	if character == null:
		return
	NpcLook.apply(character, look)
	var skeleton: Skeleton3D = null
	for node in character.find_children("*", "Skeleton3D", true, false):
		skeleton = node
		break
	if skeleton:
		_attach_pole(skeleton)


## The tunic and the rest are the NPC wardrobe's, not the thug's equipment,
## so a stripped body stays dressed.
func _show_worn(_model_node: Node3D, _worn: Equipment) -> void:
	pass


func _outfit() -> Dictionary:
	return {"face": "kings_rag", "hands": "knuckle_wraps", "feet": "hobnail_boots"}


func _on_engaged_changed(engaged: bool) -> void:
	if engaged:
		_call_crew()


## Sets off everyone else on the post.
func _call_crew() -> void:
	if _calling_crew or state == State.DOWN:
		return
	_calling_crew = true
	for node in get_tree().get_nodes_in_group(crew):
		if node != self and node is Thug:
			(node as Thug).provoke()
	_calling_crew = false


## A length of scaffold pole gripped in the right fist, mostly out in front
## of the knuckles, with tape round the grip and a welded lump on the end.
func _attach_pole(skeleton: Skeleton3D) -> void:
	var bone := skeleton.find_bone("hand_r")
	if bone == -1:
		return
	var attachment := BoneAttachment3D.new()
	attachment.name = "Pole"
	attachment.bone_name = "hand_r"
	skeleton.add_child(attachment)
	var holder := Node3D.new()
	# Placed in the rest pose (as NpcGear does), then into the bone's space.
	holder.transform = skeleton.get_bone_global_rest(bone).affine_inverse()
	attachment.add_child(holder)
	# Through the curled fingers, index side forward.
	var index := skeleton.get_bone_global_rest(skeleton.find_bone("index_01_r")).origin
	var pinky := skeleton.get_bone_global_rest(skeleton.find_bone("pinky_01_r")).origin
	var thumb := skeleton.get_bone_global_rest(skeleton.find_bone("thumb_01_r")).origin
	var hand := skeleton.get_bone_global_rest(bone).origin
	var middle := skeleton.get_bone_global_rest(skeleton.find_bone("middle_01_r")).origin
	# Tilted toward the fingers, so it hangs down-forward at his side and
	# points at you when he swings.
	var axis := ((index - pinky).normalized() + (middle - hand).normalized() * 1.2).normalized()
	var grip := (index + pinky) / 2.0 + (thumb - (index + pinky) / 2.0) * 0.35
	var steel := StandardMaterial3D.new()
	steel.albedo_color = POLE_COLOR
	steel.metallic = 0.7
	steel.roughness = 0.45
	var tape := StandardMaterial3D.new()
	tape.albedo_color = Color(0.35, 0.06, 0.05)
	tape.roughness = 0.95
	var basis := _basis_along(axis)
	holder.add_child(_rod(steel, 0.022, 1.7, Transform3D(basis, grip + axis * 0.45)))
	holder.add_child(_rod(tape, 0.026, 0.22, Transform3D(basis, grip)))
	holder.add_child(_rod(steel, 0.045, 0.12, Transform3D(basis, grip + axis * 1.25)))


static func _rod(material: Material, radius: float, length: float, xform: Transform3D) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 8
	mesh.rings = 1
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.transform = xform
	return instance


## A basis whose Y axis runs along `direction` (cylinders stand along Y).
static func _basis_along(direction: Vector3) -> Basis:
	var y := direction.normalized()
	var x := y.cross(Vector3.FORWARD)
	if x.length_squared() < 0.01:
		x = y.cross(Vector3.RIGHT)
	x = x.normalized()
	return Basis(x, y, x.cross(y))
