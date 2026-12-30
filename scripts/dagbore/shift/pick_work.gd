class_name PickWork
extends Node3D
## The player's issue pick: in their hands only while they swing it at a
## RockFall. Whatever weapon they carry is out of sight for the blow. Lives
## on the player's hand once used.

const CLIP := "Bat_Overhead"
const IMPACT := 0.5
const LENGTH := 1.1
const SPEED := 1.25

var _grip: GripModifier
var _worn: Node3D


## Picks of your own, best first -> how many blows with an issue pick one with
## it is worth.
const OWN := {"tempered_pick": 3, "dagbore_pick": 2}

var _shown := ""


## The best pick `player` has on them, or "" for the issue one.
static func own(player: Node) -> String:
	for id: String in OWN:
		if (player.get("equipment") as Equipment).get_item("weapon") == id or (player.get("inventory") as Inventory).count(id) > 0:
			return id
	return ""


static func bite(player: Node) -> int:
	return int(OWN.get(own(player), 1))


## The pick on `player`, made the first time it's asked for.
static func of(player: Node) -> PickWork:
	var model := player.get_node_or_null("Model") as CharacterModel
	var skeleton := model.get_skeleton() if model else null
	if skeleton == null or skeleton.find_bone("hand_r") == -1:
		return null
	var held := skeleton.get_node_or_null("IssuePick")
	if held:
		return held.get_child(0) as PickWork
	var attachment := BoneAttachment3D.new()
	attachment.name = "IssuePick"
	attachment.bone_name = "hand_r"
	skeleton.add_child(attachment)
	var pick := PickWork.new()
	pick.transform = Weapons.grip_in_hand(skeleton)
	pick.visible = false
	attachment.add_child(pick)
	pick._grip = GripModifier.new()
	pick._grip.name = "PickGrip"
	skeleton.add_child(pick._grip)
	pick._grip.setup(skeleton, "r")
	pick._grip.active = false
	if not model.has_action(CLIP):
		model.add_clip_library(Weapons.CLIPS_PATH, Weapons.CLIP_LIBRARY)
		model.add_action(CLIP, [CLIP.to_lower()], false, true)
	return pick


func _ready() -> void:
	build(self)


## The pick itself, its grip at the origin and the shaft up +Y.
static func build(parent: Node3D) -> void:
	var batch := MeshBatch.new()
	var ash := MegablockKit.flat(Color(0.36, 0.25, 0.15), 0.8)
	var iron := MegablockKit.metal_panel(Color(0.34, 0.32, 0.3))
	batch.rod(ash, 0.018, Vector3(0.0, -0.22, 0.0), Vector3(0.0, 0.62, 0.0), true)
	batch.box(iron, Vector3(0.05, 0.09, 0.07), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.6, 0.0)), false)
	for s: float in [-1.0, 1.0]:
		batch.rod(iron, 0.021, Vector3(0.0, 0.61, s * 0.02), Vector3(0.0, 0.59, s * 0.17), true)
		batch.rod(iron, 0.013, Vector3(0.0, 0.59, s * 0.16), Vector3(0.0, 0.53, s * 0.3), true)
	batch.box(MegablockKit.flat(Color(0.75, 0.42, 0.1), 0.7), Vector3(0.042, 0.07, 0.042), Transform3D(Basis.IDENTITY, Vector3(0.0, 0.32, 0.0)), false)
	batch.build(parent, "Pick", false)


## One go at something at `target` (world space): turns `player` to it, swings,
## and calls `hit` as the pick lands. Await it for the player to have their
## hands back.
static func strike(player: Node, target: Vector3, hit: Callable) -> void:
	player.input_locked = true
	var towards := target - (player as Node3D).global_position
	towards.y = 0.0
	(player.get_node("Model") as CharacterModel).snap_facing(towards.normalized())
	var pick := PickWork.of(player)
	if pick:
		await pick.swing(player)
	hit.call()
	await player.get_tree().create_timer((LENGTH - IMPACT) / SPEED * 0.8).timeout
	if pick:
		pick.stow()
	# Not if something else (a death, a menu) has taken over since.
	if not (player.stats as SurvivalStats).dead:
		player.input_locked = false


## Swings it once. Await until it lands.
func swing(player: Node) -> void:
	var model := player.get_node("Model") as CharacterModel
	var weapon := get_parent().get_parent().find_child("Weapon", true, false) as Node3D
	if weapon and weapon.visible:
		_worn = weapon
		_worn.visible = false
	_show_pick(own(player))
	visible = true
	_grip.active = true
	model.play_action(CLIP, SPEED)
	await get_tree().create_timer(IMPACT / SPEED).timeout


func _show_pick(id: String) -> void:
	if id == _shown:
		return
	_shown = id
	for child in get_children():
		child.free()
	if id == "":
		build(self)
	else:
		add_child(Weapons.make_model(id))


## Puts it away again.
func stow() -> void:
	visible = false
	_grip.active = false
	if is_instance_valid(_worn):
		_worn.visible = true
	_worn = null
