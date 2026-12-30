class_name MilitiaMan
extends KingsEnforcer
## One of the two Dagbore Militia conscripts who walk round the Dag-Mart
## through curfew (MilitiaPatrol): the lowest rank there is, in a works
## overall and a helmet that used to be something else, with a length of pole,
## since batons are for wardens. A KingsEnforcer underneath, for the pole and
## the talking, at a fraction of the size.
##
## They leave you be, curfew or not: they're paid to look after the windows.
## Start on one, rob the till or break in where they can see it, and they
## both come (raise_alarm()).

const MILITIA_LEVEL := 5
const PAUSE := Vector2(2.0, 5.0)
## Trying to reach one point this long, he gives up on it for the next.
const POINT_TIMEOUT := 25.0
## The second man keeps this near the first, and hurries past HURRY.
const BESIDE := 1.7
const HURRY := 4.5
const IN_THE_WAY := 0.9
const PACE := 1.35
const LAMP := Color(1.0, 0.7, 0.36)
const BARK_EVERY := Vector2(14.0, 30.0)
const BARK_RANGE := 9.0
const BARKS: Array[String] = ["Curfew. In or out, citizen.", "All's well. Mostly.", "Is it still tonight?", "Shutters are down. Door's round the, no, it's there.", "I heard something. It was you.", "They said there'd be boots."]

## The two of them (dress_as()).
const RECRUITS: Array[Dictionary] = [
	{
		"id": "militia_osk", "name": "Private Osk", "dialogue": "militia_osk", "pitch": 112.0,
		"examine": "A conscript, nineteen at the outside. The overall says DAGBORE MILITIA over a name that's been unpicked, and the helmet has a handle. He's holding the pole the way you'd hold somebody else's baby.",
		"look": {
			"face": {"seed": 71, "race": "caucasian", "age": 0.12}, "outfit": ["male_worksuit01", "rehmanpolanski_viking_boots", "toigo_gloves_short"],
			"top": Color(0.72, 0.5, 0.27), "boots": Color(0.25, 0.23, 0.21), "height": 1.0, "build": 0.94,
			"gear": [["pot_helmet", Color(0.62, 0.3, 0.06)], ["weight_belt", Color(0.16, 0.1, 0.07)], ["scarf", Color(0.42, 0.05, 0.03)]],
		},
	},
	{
		"id": "militia_bray", "name": "Lance-Private Bray", "dialogue": "militia_bray", "pitch": 92.0,
		"examine": "The senior one, by eleven days. Somebody else's jumper, a rider's helmet with no bike to go with it, Dagbore's amber round one arm, and one stripe, drawn on. Looks at every shutter as they pass it, and counts.",
		"look": {
			"face": {"seed": 83, "race": "african", "age": 0.38}, "outfit": ["toigo_fisherman_sweater", "cortu_cargo_pants", "rehmanpolanski_viking_boots", "toigo_gloves_short", "culturalibre_motorcycle_helmet"],
			"top": Color(0.85, 0.62, 0.36), "legs": Color(0.75, 0.62, 0.45), "hat": Color(0.75, 0.36, 0.06), "boots": Color(0.22, 0.2, 0.19), "height": 1.05, "build": 1.12,
			"gear": [["pauldron", Color(0.42, 0.22, 0.07)], ["satchel", Color(0.24, 0.17, 0.1)]],
		},
	},
]

## The beat, a loop in world space.
var patrol: Array[Vector3] = []
## Whose beat it is, if he's only keeping up.
var leader: MilitiaMan

var _point := 0
var _pause := 0.0
var _on_point := 0.0
var _bark_in := 6.0
## Seen something: he goes for the player as soon as they've stopped talking.
var _alarmed := false


func _init() -> void:
	super._init()
	level = MILITIA_LEVEL
	health_build = 1.0
	damage_build = 0.7
	crew = "dagmart_militia"
	faction = "dagbore"
	role = "Dagbore Militia"
	nameplate_detail = "Night patrol"
	voice_pitch = 0.95
	loot = {"imperial_kin": 4, "kaff_can": 1, "scaffold_pole": 1}
	body_description = "A Dagbore conscript, a long way from the barracks and no further from the bottom of the ladder. The helmet's rolled off. It was a saucepan."
	ambush_lines = ["Oi! That's company property!", "Stop! In the name of... stop!", "Halt! I said it! I said halt!"]
	hurt_lines = ["Ow! Ow.", "They said there'd be padding!", "That was my good arm!"]
	armor_lines = ["Right. RIGHT.", "I've had training! A day!"]
	taunt_lines = ["We've got a form for this!", "I'm telling the sergeant!", "Stay still, will you?", "This is going on the sheet!"]
	dodge_lines = ["Ha! Oh.", "Missed! Did you miss?"]
	haymaker_lines = ["FOR THE COMPANY!", "Mind OUT!"]
	win_lines = ["Is he... he's breathing. Write that down.", "We did it. We did one!", "And stay out of the window."]
	give_up_lines = ["Yes! And don't... yes!", "Leave it. It's not in the beat."]


func dress_as(recruit: int) -> void:
	var who := RECRUITS[recruit]
	npc_id = who["id"]
	display_name = who["name"]
	dialogue_id = who["dialogue"]
	examine = who["examine"]
	look = (who["look"] as Dictionary).duplicate(true)
	voice = {"pitch": who["pitch"], "vowels": "aeu", "rasp": 0.2, "rate": 1.05}


func _ready() -> void:
	super._ready()
	_model.use_clip("idle", "Idle_Look_Around" if leader == null else "Idle_Wait")
	collision_mask = 1 | 2
	# (Neither can block the other in the service corridor.)
	if leader:
		_pass_through(true)
		engaged_changed.connect(func(engaged: bool) -> void: _pass_through(not engaged))


## Whether the two of them can walk through each other: not in a fight.
func _pass_through(through: bool) -> void:
	if not is_instance_valid(leader):
		return
	if through:
		add_collision_exception_with(leader)
		leader.add_collision_exception_with(self)
	else:
		remove_collision_exception_with(leader)
		leader.remove_collision_exception_with(self)


func _apply_look(model_node: Node3D) -> void:
	super._apply_look(model_node)
	var character := model_node as CharacterModel
	var skeleton := character.get_skeleton() if character else null
	if skeleton:
		_add_armband(skeleton)
		if leader == null:
			_add_lamp(skeleton)


## Company amber round the left arm, with a black line in it.
func _add_armband(skeleton: Skeleton3D) -> void:
	var bone := skeleton.find_bone("upperarm_l")
	var elbow := skeleton.find_bone("lowerarm_l")
	if bone == -1 or elbow == -1:
		return
	var from := skeleton.get_bone_global_rest(bone).origin
	var to := skeleton.get_bone_global_rest(elbow).origin
	var along := (to - from).normalized()
	var side := along.cross(Vector3.BACK).normalized()
	var place := Transform3D(Basis(side, along, side.cross(along)), from.lerp(to, 0.52))
	var holder := _on_bone(skeleton, bone)
	for band: Array in [[Color(0.85, 0.42, 0.05), 0.1, 0.066], [Color(0.05, 0.045, 0.04), 0.022, 0.0675]]:
		var tube := CylinderMesh.new()
		tube.top_radius = band[2]
		tube.bottom_radius = band[2]
		tube.height = band[1]
		tube.radial_segments = 14
		tube.cap_top = false
		tube.cap_bottom = false
		var piece := MeshInstance3D.new()
		piece.mesh = tube
		piece.material_override = FurnitureKit.cloth(band[0])
		piece.transform = place
		holder.add_child(piece)


## The lamp's on the one in front's belt.
func _add_lamp(skeleton: Skeleton3D) -> void:
	var bone := skeleton.find_bone("pelvis")
	if bone == -1:
		return
	var holder := _on_bone(skeleton, bone)
	var batch := MeshBatch.new()
	var at := Vector3(0.2, 1.0, 0.07)
	batch.box(DagMartKit.enamel(DagMartKit.AMBER), Vector3(0.07, 0.11, 0.06), Transform3D(Basis.IDENTITY, at), false)
	batch.cylinder(MegablockKit.glow(LAMP, 3.0), 0.026, 0.02, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(0.0, 0.015, 0.035)))
	batch.build(holder, "Lamp", false)
	var light := OmniLight3D.new()
	light.position = at + Vector3(0.12, 0.05, 0.45)
	light.light_color = LAMP
	light.light_energy = 1.6
	light.omni_range = 5.0
	light.light_specular = 0.2
	holder.add_child(light)


## A node on a bone, for things placed in the model's rest pose.
static func _on_bone(skeleton: Skeleton3D, bone: int) -> Node3D:
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = skeleton.get_bone_name(bone)
	attachment.set_meta(NpcGear.META, true)
	skeleton.add_child(attachment)
	var holder := Node3D.new()
	holder.transform = skeleton.get_bone_global_rest(bone).affine_inverse()
	attachment.add_child(holder)
	return holder


## A fresh pair's sent every night, so they aren't saved.
func save_key() -> String:
	return ""


func reset_to_home() -> void:
	if _engaged:
		_disengage()
	global_position = home
	velocity = Vector3.ZERO
	state = State.LURK
	_point = 0
	_pause = 0.0
	_on_point = 0.0
	_alarmed = false
	_model.snap_facing(lurk_facing)


## Comes on at that point of the beat.
func start_at(point: int) -> void:
	_point = point
	global_position = patrol[point] + (Vector3.ZERO if leader == null else (patrol[(point + 1) % patrol.size()] - patrol[point]).normalized())


## Something's being robbed, and he's seen who by.
func raise_alarm() -> void:
	_alarmed = true


func _lurk() -> Vector3:
	var delta := get_physics_process_delta_time()
	if _alarmed and _player and not _player.get("input_locked"):
		_alarmed = false
		provoke()
		return Vector3.ZERO
	if in_conversation or _attend_left > 0.0:
		return Vector3.ZERO
	_mutter(delta)
	if leader and is_instance_valid(leader) and leader.state != State.DOWN:
		var gap := _flat(leader.global_position - global_position).length()
		if gap < IN_THE_WAY and leader.velocity.length() > 0.1:
			# Out of the way: he's coming back.
			return leader.lurk_facing.cross(Vector3.UP).normalized() * PACE
		if gap < BESIDE:
			lurk_facing = leader.lurk_facing
			return Vector3.ZERO
		return _walk(leader.global_position, PACE * (1.9 if gap > HURRY else 1.1))
	if patrol.is_empty():
		return Vector3.ZERO
	if _pause > 0.0:
		_pause -= delta
		return Vector3.ZERO
	_on_point += delta
	if _flat(patrol[_point] - global_position).length() < 0.7 or _on_point > POINT_TIMEOUT:
		_point = (_point + 1) % patrol.size()
		_on_point = 0.0
		_pause = randf_range(PAUSE.x, PAUSE.y)
		return Vector3.ZERO
	return _walk(patrol[_point], PACE)


func _walk(to: Vector3, speed: float) -> Vector3:
	var heading := _path_direction(to)
	if heading != Vector3.ZERO:
		lurk_facing = heading  # (KingsEnforcer turns him to it.)
	return heading * speed


## Walking back to his beat is just walking his beat.
func _return_home(_delta: float) -> Vector3:
	state = State.LURK
	return _lurk()


func _mutter(delta: float) -> void:
	_bark_in -= delta
	if _bark_in > 0.0:
		return
	_bark_in = randf_range(BARK_EVERY.x, BARK_EVERY.y)
	if _player and global_position.distance_to(_player.global_position) < BARK_RANGE:
		CombatText.say(self, BARKS.pick_random())
