class_name FallenThing
extends Node3D
## Something coming down the shaft from the floors above (the falling event):
## a person, a crate of supplies or a washing machine. fall() drops it on
## this node's position, with a scream or a whistle on the way down and its
## shadow growing underneath; anyone under it gets hurt. What's left stays: a
## body to go through (the Recycler Crew comes for it, and it's saved), or a
## burst crate to pick over.

signal hit_floor

const DROP := 58.0
const FALL_TIME := 3.0
const SPLASH := 1.5
const DAMAGE := 34.0
const SOUNDS := "res://assets/audio/events/%s.ogg"

## Who it was: how they looked, what their body's like to examine, and what
## they had on them.
const PEOPLE := {
	"fitter": {
		"name": "Lift fitter",
		"look": {"outfit": ["male_worksuit01", "toigo_ankle_boots_male", "toigo_gloves_short"], "top": Color(1.0, 0.62, 0.3), "hair": Color(0.4, 0.35, 0.3)},
		"face": {"seed": 6611, "race": "caucasian", "age": 0.45},
		"body": "A lift fitter in orange overalls, harness still buckled. The strap's been cut clean through. There's a work order in his top pocket: HAB LIFTS, FLOOR 4, ALL CARS, URGENT. It's three days old.",
		"loot": {"scrap": 2, "imperial_kin": 6, "batteries": 1}, "wear": {"feet": "hobnail_boots"},
	},
	"clerk": {
		"name": "Hab clerk",
		"look": {"outfit": ["male_casualsuit03", "shoes03"], "top": Color(0.7, 0.68, 0.6), "hair": Color(0.3, 0.27, 0.25)},
		"face": {"seed": 6622, "race": "asian", "age": 0.5},
		"body": "A clerk from one of the middle floors, ink on his cuffs. Somebody's stuffed a rent demand in his mouth. It's stamped OVERDUE.",
		"loot": {"imperial_kin": 11, "data_slate": 1}, "wear": {},
	},
	"gentleman": {
		"name": "Upper-floor gentleman",
		"look": {"outfit": ["toigo_male_suit_3", "shoes03", "rehmanpolanski_moustache_viking"], "top": Color(0.75, 0.35, 0.45), "hair": Color(1.1, 1.05, 1.0)},
		"face": {"seed": 6633, "race": "caucasian", "age": 0.7},
		"body": "You've never seen a coat this clean. From sixty floors up at least, and he still smells of soap. Whoever he argued with had a balcony.",
		"loot": {"imperial_kin": 27, "wrist_chrono": 1}, "wear": {},
	},
	# Didn't fall: sat down, and didn't get up (ColdNight).
	"cold_ada": {
		"name": "Ada Fenwick", "cold": true,
		"look": {"outfit": ["toigo_fisherman_sweater", "cortu_cargo_pants", "shoes02"], "top": Color(0.52, 0.5, 0.6), "legs": Color(0.3, 0.3, 0.34), "hair": Color(1.5, 1.5, 1.55), "height": 0.88, "build": 0.84, "skin": Color(0.8, 0.88, 1.0), "gear": [["scarf", Color(0.44, 0.2, 0.2)], ["hair_bun", Color(0.7, 0.7, 0.7)]]},
		"face": {"seed": 9811, "race": "caucasian", "age": 1.0},
		"body": "An old woman in two coats and a scarf, with her hands tucked in her sleeves. There's frost on her eyelashes. In her pocket there's a card for reporting heating faults, and it's been punched eleven times.",
		"loot": {"imperial_kin": 3}, "wear": {},
	},
	"cold_bram": {
		"name": "Bram Oduya", "cold": true,
		"look": {"outfit": ["toigo_basic_tucked_t-shirt", "toigo_wool_pants", "shoes03"], "top": Color(0.5, 0.5, 0.42), "hair": Color(1.4, 1.4, 1.4), "height": 0.95, "build": 0.88, "skin": Color(0.78, 0.86, 1.0), "gear": [["scarf", Color(0.3, 0.34, 0.42)], ["beanie", Color(0.32, 0.26, 0.2)]]},
		"face": {"seed": 9822, "race": "african", "age": 0.95},
		"body": "An old man with newspaper folded inside his shirt, front page outwards. He's put his shoes side by side next to him, the way you would at the end of a bed. He isn't wearing any socks. He'd got them on his hands.",
		"loot": {"imperial_kin": 2, "batteries": 1}, "wear": {},
	},
}
const COLD_LINES := {
	"first": ["They're stone cold.", "Is that... oh, no. Oh, love.", "It was the heating. I said. I SAID."],
	"others": ["That's the heating, that is.", "Third this week.", "In this day and age.", "Lift's working, though."],
	"recyclers": ["Somebody call the crew. Gently."],
	"stale": ["Nobody's even put a coat over them."],
}
const CRATE_LOOT := {"canned_food": 3, "water": 2, "ration_bar": 2, "bandage_roll": 1}
const WASHER_LOOT := {"scrap": 4, "imperial_kin": 3}

## A key of PEOPLE, "crate" or "washer".
var kind := ""
var landed := false

var _faller: Node3D
var _model: CharacterModel
var _body: Corpse
var _shadow: MeshInstance3D
var _spin := Vector3.ZERO
var _time := -1.0
var _voice: AudioStreamPlayer3D


func setup(what: String) -> void:
	kind = what


func is_body() -> bool:
	return PEOPLE.has(kind)


func _ready() -> void:
	_faller = Node3D.new()
	_faller.name = "Faller"
	add_child(_faller)
	if is_body():
		_build_person()
	elif kind == "washer":
		FurnitureKit.washing_machine(_faller, Vector3.ZERO, 0.0, Color(0.78, 0.75, 0.66), false, true)
	else:
		MegablockKit.crate(_faller, Vector3.ZERO)
	if not landed:
		_faller.visible = false
		set_process(false)


func _build_person() -> void:
	var who: Dictionary = PEOPLE[kind]
	var dress: Dictionary = (who["look"] as Dictionary).duplicate(true)
	dress["face"] = NpcCast.face_for(who["face"])
	_model = CharacterModel.new()
	_model.name = "Model"
	_model.model_path = Npc.MODEL_PATH
	_model.extra_clips_path = Npc.CLIPS_PATH
	_faller.add_child(_model)
	var clips: Array[String] = []
	clips.assign(Npc.ACTIONS["death"][0])
	_model.add_action("death", clips, false)
	NpcLook.apply(_model, dress)
	_body = Corpse.new()
	_body.name = "Body"
	_body.display_name = who["name"]
	_body.description = who["body"]
	_body.model_path = Npc.MODEL_PATH
	_body.model = _model
	_body.look = func(body_model: Node3D, _worn: Equipment) -> void:
		if body_model is CharacterModel:
			NpcLook.apply(body_model as CharacterModel, dress)
	_body.contents = (who["loot"] as Dictionary).duplicate()
	for slot: String in who["wear"]:
		_body.equipment.wear(slot, who["wear"][slot])
	add_child(_body)


# --- On the way down --------------------------------------------------------------

func fall() -> void:
	_time = 0.0
	_faller.visible = true
	_faller.position = Vector3.UP * DROP
	_spin = Vector3(randf_range(1.6, 2.6), randf_range(-1.2, 1.2), randf_range(-0.6, 0.6)) * (1.0 if is_body() else 0.7)
	_shadow = _build_shadow()
	_voice = WorldSounds.emitter(_faller, 6.0, 0.0, 120.0)
	_voice.unit_size = 12.0
	_voice.stream = load(SOUNDS % ("fall_scream" if is_body() else "fall_whistle"))
	_voice.play()
	set_process(true)


func _process(delta: float) -> void:
	if landed or _time < 0.0:
		return
	_time += delta
	var way := clampf(_time / FALL_TIME, 0.0, 1.0)
	_faller.position.y = DROP * (1.0 - way * way)
	_faller.rotation += _spin * delta
	if _model:
		_model.update_locomotion(0.0, false, Npc.RUN_SPEED, -8.0)
	var material := _shadow.material_override as StandardMaterial3D
	material.albedo_color.a = 0.85 * way * way
	_shadow.scale = Vector3.ONE * lerpf(2.6, 1.0, way)
	if way >= 1.0:
		_land()


func _build_shadow() -> MeshInstance3D:
	var shadow := MeshInstance3D.new()
	shadow.name = "Shadow"
	var quad := PlaneMesh.new()
	quad.size = Vector2.ONE * 2.6
	shadow.mesh = quad
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_texture = _blot()
	material.albedo_color = Color(0.0, 0.0, 0.0, 0.0)
	shadow.material_override = material
	shadow.position.y = 0.03
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)
	return shadow


## Dark in the middle, clear at the rim.
static func _blot() -> GradientTexture2D:
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 1, 1, 0))
	var texture := GradientTexture2D.new()
	texture.gradient = ramp
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 64
	texture.height = 64
	return texture


# --- Landing ------------------------------------------------------------------------

func _land() -> void:
	landed = true
	_shadow.queue_free()
	_faller.position = Vector3.ZERO
	_faller.rotation = Vector3.ZERO
	var thud := WorldSounds.emitter(self, 6.0, 0.2, 70.0)
	thud.unit_size = 10.0
	thud.stream = load(SOUNDS % ("body_land" if is_body() else "crate_land"))
	thud.play()
	_dust()
	if is_body():
		_lie(randf() * TAU)
		set_meta("died_at", Time.get_ticks_msec())
	else:
		_wreck()
	var player := get_tree().get_first_node_in_group(Npc.PLAYER_GROUP) as Node3D
	if player:
		var away := player.global_position - global_position
		var up := absf(away.y)
		away.y = 0.0
		if away.length() < 22.0:
			player.shake(lerpf(3.0, 0.6, away.length() / 22.0))
		if away.length() < SPLASH and up < 2.0:
			Wounds.strike(player, DAMAGE, self, away, "graze")
	hit_floor.emit()


func _lie(facing: float) -> void:
	_model.rotation.y = facing
	_model.hold_end("death")
	_body.active = true
	if PEOPLE[kind].get("cold", false):
		set_meta("witness_lines", COLD_LINES)
		add_to_group(Thug.BODY_GROUP)
		return
	set_meta("witness_lines", {
		"first": EventLines.LINES["splat_first"], "others": EventLines.LINES["splat_others"],
		"recyclers": EventLines.LINES["splat_recyclers"], "stale": EventLines.LINES["splat_stale"],
	})
	add_to_group(Thug.BODY_GROUP)
	var stain := MegablockKit.decal(self, "oil", Vector3(0.0, 0.0, 0.0), Vector3(2.6, 0.0, 2.2), rad_to_deg(facing))
	stain.name = "Stain"


## Burst on the floor at an angle, with what was in it there for the taking.
func _wreck() -> void:
	_faller.rotation = Vector3(0.14, randf() * TAU, 0.2)
	_faller.position.y = -0.07
	var stash := Stash.new()
	stash.name = "Spilled"
	stash.label = "burst supply crate" if kind == "crate" else "wrecked washing machine"
	stash.description = "Stencilled FLOOR 34 PANTRY. It's come thirty-four floors in three seconds, and most of it's survived better than you would." if kind == "crate" else "Somebody's washing machine, folded nearly in half. There's still a sock in the drum, and Kin in the coin tray."
	stash.contents = (CRATE_LOOT if kind == "crate" else WASHER_LOOT).duplicate()
	add_child(stash)
	# It's gone before long, so there's nothing to keep.
	stash.remove_from_group(SaveGame.GROUP)


func stash() -> Stash:
	return get_node_or_null("Spilled") as Stash


func _dust() -> void:
	var puff := CPUParticles3D.new()
	puff.name = "Dust"
	puff.one_shot = true
	puff.explosiveness = 0.95
	puff.amount = 36
	puff.lifetime = 1.6
	puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	puff.emission_sphere_radius = 0.4
	puff.direction = Vector3.UP
	puff.spread = 85.0
	puff.initial_velocity_min = 1.5
	puff.initial_velocity_max = 4.0
	puff.damping_min = 2.0
	puff.damping_max = 4.0
	puff.gravity = Vector3(0.0, -0.8, 0.0)
	puff.scale_amount_min = 0.6
	puff.scale_amount_max = 1.6
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 1.0, 1.0, 0.5))
	fade.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	puff.color_ramp = fade
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.vertex_color_use_as_albedo = true
	material.albedo_color = Color(0.36, 0.33, 0.29)
	material.albedo_texture = _blot()
	quad.material = material
	puff.mesh = quad
	puff.position.y = 0.2
	add_child(puff)
	puff.emitting = true
	puff.finished.connect(puff.queue_free)


# --- The Recycler Crew, and saves -------------------------------------------------------

## Where a body is, for the crew to crouch by (RecyclerCrew).
func body_position() -> Vector3:
	return global_position


func cart_away() -> void:
	remove_from_group(Thug.BODY_GROUP)
	queue_free()


func save_body() -> Dictionary:
	return {
		"kind": kind, "position": position, "facing": _model.rotation.y,
		"contents": _body.contents.duplicate(), "worn": _body.equipment.save_state(), "searched": _body.searched,
	}


## Already lying there: call before adding it to the tree.
func restore(state: Dictionary) -> void:
	kind = state["kind"]
	position = state["position"]
	landed = true
	ready.connect(func() -> void:
		_lie(state["facing"])
		_body.contents = (state["contents"] as Dictionary).duplicate()
		_body.equipment.load_state(state["worn"])
		_body.searched = state["searched"]
		set_meta("died_at", Time.get_ticks_msec()), CONNECT_ONE_SHOT)
