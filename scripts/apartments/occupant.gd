class_name Occupant
extends Npc
## Someone at home in one of the first-floor flats when you break in (see
## Apartments, ApartmentInterior). Nobody takes it well.
##
## What they do depends on their KINDS entry's "temper":
##   "cower"  backs into a corner, crouches and begs, shouts at you to keep
##            away when you come close and, the first time, throws some Kin
##            at you to make you go. Hit her (or pick a fight from the menu)
##            and she's cornered: she fights back, weakly, with her fists.
##   "fight"  tells you you've made a mistake and comes straight at you with
##            his fists: closes in, jabs, often follows with a cross, backs
##            off when you crowd him. Each hit you land staggers him.
## They throw punches with the same Fists as the player and the thug, so the
## same rules apply. Beaten, they stay dead, and you can go through their
## pockets and clothes (Corpse). Leave and come back and they remember you.
##
## Press the interact key on them for NpcActionMenu: examine, or fight.
##
## Somebody who let you in (FlatTenants) is a host: they stand about and talk
## until you hit them or they see you help yourself (robbed()), and then take it
## the way their temper does. After that the door's locked to you.

signal health_changed(health: float, max_health: float)
signal engaged_changed(engaged: bool)
signal defeated

enum Mood { CALM, COWER, FIGHT, STAGGER, DOWN }

const COMBAT_CLIPS := "res://assets/characters/player_combat.glb"
## Throws punches from this far (centre to centre); a fist reaches about 1.6 m.
const PUNCH_RANGE := 1.3
const TOO_CLOSE := 0.8
const STAGGER_TIME := 0.4
## Longer, when their punch meets a perfect block (Defence).
const PARRIED_TIME := 1.0
## With their back to you as you creep in crouched: how close they'll hear
## you, how far off they'd see you in front of them, and that field of view
## (cosine). They look round now and then, for LOOK_ROUND seconds.
const HEARS_CREEP := 1.05
const SEES_CREEP := 5.0
const CREEP_VIEW := 0.4
const LOOK_EVERY := Vector2(7.0, 12.0)
const LOOK_ROUND := 2.2
## Comes in close enough that she shouts at you.
const NEAR := 2.0
## Gives up on you this far away (you've left the flat).
const LEASH := 16.0

## Who lives where. Keys: name, role, look (NpcLook), face (NpcCast.face_for),
## voice, temper, level, health and damage (build, on top of what the level
## gives, see EnemyLevel), speed, cooldown
## (between attacks), combo (chance of a follow-up), examine, body (examine
## text once dead), loot (pockets), wear (equipment slot -> item), bribe
## (Kin thrown at you, 0 for none) and lines.
const KINDS := {
	"widow": {
		"name": "Widow Sann", "role": "Old woman",
		"look": {
			"outfit": ["donitz_monk_robe", "donitz_monk_robe_hood_down", "shoes03"],
			"top": Color(0.32, 0.22, 0.2), "hair": Color(0.75, 0.73, 0.7),
			"height": 0.9, "build": 0.86,
			"gear": [["scarf", Color(0.5, 0.12, 0.1)]],
		},
		"face": {"seed": 4402, "age": 0.95},
		"voice": {"pitch": 205.0, "vowels": "eio", "rasp": 0.3, "rate": 1.35},
		"temper": "cower",
		"level": 1, "health": 0.5, "damage": 0.57, "speed": 2.6, "cooldown": Vector2(1.2, 2.2), "combo": 0.2,
		"examine": "A tiny old woman in a threadbare robe, a red shawl clutched round her shoulders. She's shaking, but her eyes don't leave you. A rosary of brass chits is wound round one fist.",
		"body": "Widow Sann, curled on her own floor beside the shrine. The candles are still burning. Somebody will notice the smell in a week or two.",
		"loot": {"imperial_kin": 6, "water": 1},
		"wear": {"torso": "stained_sweater"},
		"bribe": 12,
		"lines": {
			"break_in": ["Who's there?! Get out! GET OUT!", "Thief! Thief in my home!"],
			"back": ["You came back?! Emperor save me...", "Not again. Please, not again."],
			"cower": ["Emperor protect me...", "Take what you want, just don't hurt me.", "I've nothing. I've nothing!", "My son works the docks. He'll find you.", "Help! Somebody, help!"],
			"near": ["Stay back!", "Don't you touch me!", "Keep away from me!"],
			"bribe": ["Here! Take it! Just go!"],
			"fight": ["Get away from me!", "I'll scratch your eyes out!", "Emperor give me strength!"],
			"hurt": ["Ah!", "Please!", "Mercy!"],
			"win": ["Thief! Let the wardens have what's left of you."],
		},
	},
	"docker": {
		"name": "Dagan Korven", "role": "Dock loader",
		"look": {
			"outfit": ["male_worksuit01", "rehmanpolanski_viking_boots", "toigo_gloves_short", "wdg_scruffy_beard"],
			"top": Color(0.32, 0.3, 0.26), "legs": Color(0.3, 0.29, 0.26), "boots": Color(0.25, 0.2, 0.15),
			"height": 1.08, "build": 1.22, "bald": true,
			"gear": [["apron", Color(0.28, 0.22, 0.16)]],
		},
		"face": {"seed": 5150, "age": 0.45},
		"voice": {"pitch": 82.0, "vowels": "aou", "rasp": 0.5, "rate": 0.9},
		"temper": "fight",
		"level": 3, "health": 1.0, "damage": 1.06, "speed": 3.6, "cooldown": Vector2(0.7, 1.4), "combo": 0.6,
		"examine": "Built like a cargo loader and about as friendly. Forearms like pistons, a union tattoo gone green with age, knuckles scarred white. He's between you and the door and he's not moving.",
		"body": "Dagan Korven of the Dock 7 Loaders, laid out on his own floor. Took a lot to put him down.",
		"loot": {"imperial_kin": 18, "scrap": 1, "lockpick": 1},
		"wear": {"hands": "work_gloves", "feet": "hobnail_boots"},
		"bribe": 0,
		"lines": {
			"break_in": ["You picked the wrong door.", "In MY home? You're dead."],
			"back": ["Couldn't stay away, eh?", "Round two."],
			"cower": [],
			"near": [],
			"bribe": [],
			"fight": ["Come here!", "I'll fold you in half.", "Nobody robs Korven.", "Stand still!"],
			"hurt": ["Hngh!", "That tickled.", "Lucky."],
			"win": ["And stay down, rat.", "Wardens can scrape you up."],
		},
	},
	"addict": {
		"name": "Sillo", "role": "Wretched squatter",
		"look": {
			"outfit": ["toigo_basic_tucked_t-shirt", "cortu_cargo_pants", "shoes02"],
			"top": Color(0.42, 0.4, 0.34), "legs": Color(0.3, 0.3, 0.28), "hair": Color(0.25, 0.2, 0.15),
			"height": 0.97, "build": 0.82,
			"gear": [["hood_wrap", Color(0.3, 0.28, 0.22)], ["goggles", Color(0.2, 0.25, 0.2)]],
		},
		"face": {"seed": 7731, "age": 0.3},
		"voice": {"pitch": 160.0, "vowels": "eia", "rasp": 0.45, "rate": 1.55},
		"temper": "fight",
		"level": 1, "health": 0.56, "damage": 0.79, "speed": 4.2, "cooldown": Vector2(0.4, 1.0), "combo": 0.75,
		"examine": "Skin and bone in a filthy hood, pupils blown so wide his eyes look black. His hands won't stop moving. He's grinning at you, and he doesn't seem to know he's doing it.",
		"body": "Sillo, twisted up on his own mattress. Whatever he was on, he's off it now.",
		"loot": {"lockpick": 2, "imperial_kin": 7},
		"wear": {"legs": "patched_trousers"},
		"bribe": 0,
		"lines": {
			"break_in": ["They sent you. THEY SENT YOU.", "Mine! It's all mine!"],
			"back": ["You again! You again you again!"],
			"cower": [],
			"near": [],
			"bribe": [],
			"fight": ["I'll open you up!", "Hehehe!", "Hold STILL!", "Teeth! Teeth!"],
			"hurt": ["Doesn't hurt! Doesn't hurt!", "Ahaha!", "Gnh!"],
			"win": ["Mine now. All mine.", "Hehe... shh. Sleep."],
		},
	},
	"veteran": {
		"name": "Sergeant Hollan", "role": "Old soldier",
		"look": {
			"outfit": ["toigo_wool_pants", "toigo_fisherman_sweater", "rehmanpolanski_viking_boots", "rehmanpolanski_moustache_viking"],
			"top": Color(0.28, 0.32, 0.22), "legs": Color(0.25, 0.27, 0.2), "boots": Color(0.15, 0.13, 0.1), "hair": Color(0.7, 0.7, 0.68),
			"height": 1.02, "build": 1.1, "bald": true,
		},
		"face": {"seed": 2140, "age": 0.85},
		"voice": {"pitch": 92.0, "vowels": "aoe", "rasp": 0.35, "rate": 0.95},
		"temper": "fight",
		"level": 4, "health": 1.0, "damage": 1.12, "speed": 3.1, "cooldown": Vector2(0.9, 1.6), "combo": 0.7,
		"examine": "Grey, heavy, and straight-backed as a rifle. A regimental tattoo on one forearm, a scar from ear to collar. He's taken a boxer's stance without thinking about it, chin tucked, eyes on your hands.",
		"body": "Sergeant Hollan, retired, face down under his own regiment's banner. Thirty years in the Guard and it was a burglar in his own flat.",
		"loot": {"imperial_kin": 12, "medkit": 1},
		"wear": {"torso": "quilted_jacket", "feet": "hobnail_boots"},
		"bribe": 0,
		"lines": {
			"break_in": ["Intruder. Right. Come on then.", "Wrong flat, citizen. Wrong man."],
			"back": ["Back for more? I admire that.", "Second wave. Same result."],
			"cower": [],
			"near": [],
			"bribe": [],
			"fight": ["Guard up!", "Sloppy footwork.", "I've killed better than you.", "For the 214th!"],
			"hurt": ["Hah! Again.", "Good one.", "Hngh."],
			"win": ["Dismissed.", "Tell the wardens Hollan sends his regards."],
		},
	},
	# Fenn of the laundrette (LaundretteKeeper), who has his own way of
	# losing: "glass" is said through his window, "yield" when he gives up.
	"launderer": {
		"name": "Fenn", "role": "Laundrette keeper",
		"look": {
			"outfit": ["male_worksuit01", "toigo_ankle_boots_male"],
			"top": Color(0.3, 0.4, 0.38), "legs": Color(0.28, 0.3, 0.3), "boots": Color(0.2, 0.17, 0.14),
			"hair": Color(0.55, 0.52, 0.48), "height": 0.97, "build": 1.08,
			"gear": [["apron", Color(0.62, 0.6, 0.52)]],
		},
		"face": {"seed": 6107, "age": 0.7},
		"voice": {"pitch": 118.0, "vowels": "eai", "rasp": 0.35, "rate": 1.15},
		"temper": "fight",
		"level": 2, "health": 0.94, "damage": 0.8, "speed": 3.0, "cooldown": Vector2(0.9, 1.7), "combo": 0.35,
		"examine": "A wiry old man in a laundrette apron gone grey from washing, sleeves rolled over stringy forearms. He smells of bleach and cheap lho. His eyes keep flicking to the cash box on his desk.",
		"body": "Fenn, curled up on his own floorboards. Still breathing.",
		"loot": {"imperial_kin": 9},
		"wear": {},
		"bribe": 0,
		"lines": {
			"break_in": ["Out! Get out of my booth!", "You picked my lock? MY lock?"],
			"back": ["You again?! I'll have your teeth!", "Back for more, are you?"],
			"cower": ["You've got it, you've got it all...", "Tell Brask I'm paid up. Tell him.", "Forty years I've run this place...", "My machines... my glass..."],
			"near": ["Stay back! I paid!", "Enough! It's yours!", "Don't! I gave you it!"],
			"bribe": [],
			"fight": ["I've wrung out bigger rags than you!", "Come on then!", "Get out of my booth!", "I'll put you through the mangle!"],
			"hurt": ["Ow!", "My ribs!", "Gah!"],
			"win": ["And stay down. Kings' errand boy."],
			"glass": ["Go on, punch the glass. I'll wait.", "Ha! Stops a slug, that glass.", "Through armoured glass? Be my guest."],
			"yield": ["Enough! ENOUGH! Take it! Take the bloody lot!", "Alright! Alright! It's in the box! Take it!"],
		},
	},
}

## A key of KINDS.
var kind := ""
## The flat they live in (Apartments.UNITS id), for remembering you.
var unit_id := ""
## Where they back off to when frightened (world space).
var cower_spot := Vector3.INF
var stats: SurvivalStats
var level := 1
var max_health := 0.0
var mood := Mood.CALM

var _spec: Dictionary
var _lines: Dictionary
var _fists: Fists
var _body: Corpse
var _zone: NpcTalkZone
var _foe: Node3D
var _rng := RandomNumberGenerator.new()
## How they take a blow, and go down; and the last one.
var _reactions: Reactions
var _last_damage := 0.0
var _last_way := Vector3.ZERO
var _timer := 0.0
var _cooldown := 0.0
var _combo_in := -1.0
var _chatter_in := 0.0
var _near_said := 0.0
var _engaged := false
var _crouched := false
## Someone's crept in who they haven't noticed yet, and whether it's happened before.
var _creeper: Node3D
var _creeper_again := false
var _look_in := 0.0
var _back := Vector3.ZERO


## The KINDS entry for `occupant_kind`, here or in FlatTenants, or {}.
static func kind_of(occupant_kind: String) -> Dictionary:
	return KINDS.get(occupant_kind, FlatTenants.KINDS.get(occupant_kind, {}))


func setup(occupant_kind: String, unit: String) -> void:
	kind = occupant_kind
	unit_id = unit
	_spec = spec_for(kind)
	_lines = _spec["lines"]
	level = _spec["level"]
	max_health = EnemyLevel.health(level, _spec["health"])
	npc_id = "apartment_%s" % unit
	display_name = _spec["name"]
	role = _spec["role"]
	voice = _spec["voice"]
	faction = _spec.get("faction", faction)
	if Apartments.is_welcome(unit):
		dialogue_id = _spec.get("dialogue", "")
	var dress: Dictionary = (_spec["look"] as Dictionary).duplicate(true)
	dress["face"] = NpcCast.face_for(_spec["face"])
	look = dress
	idle = "Idle_Arms_Crossed" if _spec["temper"] == "fight" else "Idle"


## The KINDS entry for `occupant_kind`; people who live elsewhere bring their own.
func spec_for(occupant_kind: String) -> Dictionary:
	return kind_of(occupant_kind)


## Notes how things stand ("angry" or "dead") for your next visit, and saves.
func _remember(how: String) -> void:
	var state := Apartments.state_of(unit_id)
	state["occupant"] = how
	if state.get("invited", false):
		# They locked it behind you; or there's nobody left to.
		state["unlocked"] = how == "dead"
		dialogue_id = ""


## Where to walk while nobody's fighting, as a velocity: nowhere.
func _calm() -> Vector3:
	return Vector3.ZERO


func _ready() -> void:
	super._ready()
	_rng.randomize()
	# Enemy layer (player.gd ENEMY_LAYER): the camera's spring arm ignores it.
	collision_layer = 2
	collision_mask = 1
	stats = SurvivalStats.new()
	stats.name = "Stats"
	stats.has_needs = false
	add_child(stats)
	stats.health = max_health
	stats.died.connect(_on_died)
	model.add_clip_library(COMBAT_CLIPS, "combat")
	model.add_action("punch_jab", ["punch_jab", "jab"])
	model.add_action("punch_cross", ["punch_cross", "cross", "punch"])
	_fists = Fists.new()
	_fists.name = "Fists"
	add_child(_fists)
	_fists.bind(self, stats, model)
	_reactions = Reactions.on(self, model)
	_fists.damage_scale = EnemyLevel.damage(level, _spec["damage"])
	_zone = get_node_or_null("TalkZone") as NpcTalkZone
	if _zone == null:
		_zone = NpcTalkZone.new()
		_zone.name = "TalkZone"
		_zone.npc = self
		add_child(_zone)
	_build_body()
	add_to_group(GameMusic.ENEMY_GROUP)


## For Nameplates.
func nameplate_info() -> Dictionary:
	var info := super.nameplate_info()
	info.merge({"fighting": _engaged, "down": mood == Mood.DOWN, "health": stats.health / max_health, "level": level}, true)
	return info


func examine_text() -> String:
	return _spec["examine"]


func is_fighting() -> bool:
	return mood == Mood.FIGHT or mood == Mood.STAGGER


func is_engaged() -> bool:
	return _engaged


## You've come through their door crouched, and they've their back to it.
## They're none the wiser until they hear or see you, or you stand up.
func creep_past(intruder: Node3D, again: bool, back_to: Vector3) -> void:
	_creeper = intruder
	_creeper_again = again
	_back = back_to
	_look_in = _rng.randf_range(LOOK_EVERY.x, LOOK_EVERY.y)
	face(back_to)


func _listen(delta: float) -> void:
	if not is_instance_valid(_creeper) or mood != Mood.CALM:
		_creeper = null
		return
	_look_in -= delta
	if _look_in <= -LOOK_ROUND:
		_look_in = _rng.randf_range(LOOK_EVERY.x, LOOK_EVERY.y)
		face(_back)
	elif _look_in <= 0.0 and _look_in + delta > 0.0:
		# Over the shoulder, the way of the door.
		face(global_position * 2.0 - _back)
	if _notices(_creeper):
		var found := _creeper
		_creeper = null
		alarm(found, _creeper_again)


func _notices(who: Node3D) -> bool:
	if not Crouch.is_crouching(who):
		return true
	var to_them := who.global_position - global_position
	to_them.y = 0.0
	var distance := to_them.length()
	if distance < HEARS_CREEP:
		return true
	if distance > SEES_CREEP or (-model.global_basis.z).dot(to_them.normalized()) < CREEP_VIEW:
		return false
	var query := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.6, who.global_position + Vector3.UP * Crouch.sight_height(who, 1.2), 1, [get_rid(), (who as CollisionObject3D).get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## You've knocked, been asked in, and come in.
func welcome(again: bool) -> void:
	_say("again" if again else "welcome", 3.0)


## You've taken something of theirs. They let it happen only if they didn't see.
func robbed(thief: Node3D) -> void:
	if mood == Mood.CALM and dialogue_id != "" and _notices(thief):
		alarm(thief, false, "robbed")


## You've just come through their door (`again`: and not for the first time), or
## something else has set them off that they've a line for.
func alarm(intruder: Node3D, again: bool, line := "") -> void:
	_foe = intruder
	_remember("angry")
	_say(line if line != "" else "back" if again else "break_in", 3.0)
	if _spec["temper"] == "fight":
		get_tree().create_timer(1.0).timeout.connect(func() -> void:
			if mood == Mood.CALM:
				start_fight(intruder))
	else:
		mood = Mood.COWER
		_chatter_in = _rng.randf_range(3.5, 5.0)


## From the action menu, or a punch: they come for you.
func start_fight(foe: Node3D) -> void:
	if mood == Mood.DOWN:
		return
	_foe = foe
	_remember("angry")
	if mood != Mood.FIGHT and mood != Mood.STAGGER:
		_say("fight", 2.5)
	_stand_up()
	mood = Mood.FIGHT
	_cooldown = 0.6
	_set_engaged(true)


## Called by Fists when the player's punch lands.
func take_hit(damage: float, attacker: Node3D, direction: Vector3) -> void:
	if mood == Mood.DOWN:
		return
	if _creeper != null and Thug.struck_unseen(self, model, attacker):
		damage *= Thug.SNEAK_DAMAGE
	_creeper = null
	_last_damage = damage
	_last_way = direction
	stats.damage(damage)
	CombatText.popup(self, "%d" % roundi(damage), Color(1.0, 0.85, 0.4))
	health_changed.emit(stats.health, max_health)
	if stats.dead:
		return  # _on_died takes it from here.
	if mood != Mood.FIGHT and mood != Mood.STAGGER:
		start_fight(attacker)
	elif _rng.randf() < 0.35:
		_say("hurt", 1.5)
	if Reactions.is_floored(self):
		_reactions.flinch(damage * 0.6, direction)
		return
	_fists.cancel()
	_combo_in = -1.0
	velocity *= Vector3(0.2, 1.0, 0.2)
	mood = Mood.STAGGER
	if _reactions.should_fall(damage, stats.health / max_health, _rng):
		_reactions.knock_down(damage, direction)
		return
	_timer = maxf(_reactions.hit(damage, direction), STAGGER_TIME)


## Their punch met a perfect block.
func parried(_by: Node3D) -> void:
	if mood != Mood.FIGHT:
		return
	_fists.cancel()
	_combo_in = -1.0
	velocity *= Vector3(0.2, 1.0, 0.2)
	_reactions.flinch(8.0, model.global_basis.z)
	_reactions.stagger("stagger_back")
	mood = Mood.STAGGER
	_timer = PARRIED_TIME


func _physics_process(delta: float) -> void:
	if mood == Mood.DOWN:
		return  # Lies where they fell.
	if _creeper != null:
		_listen(delta)
	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0
	_cooldown = maxf(_cooldown - delta, 0.0)
	_near_said = maxf(_near_said - delta, 0.0)
	_fists.wary = mood == Mood.FIGHT or mood == Mood.STAGGER
	var wanted := Vector3.ZERO
	match mood:
		Mood.CALM:
			wanted = _calm()
		Mood.COWER:
			wanted = _cower(delta)
		Mood.FIGHT:
			wanted = _fight(delta)
		Mood.STAGGER:
			_timer -= delta
			if Reactions.is_floored(self):
				if _reactions.advance(delta):
					mood = Mood.FIGHT
			elif _timer <= 0.0:
				mood = Mood.FIGHT
	var accel := ACCELERATION * 1.5 * delta
	velocity.x = move_toward(velocity.x, wanted.x, accel * maxf(wanted.length(), 2.0))
	velocity.z = move_toward(velocity.z, wanted.z, accel * maxf(wanted.length(), 2.0))
	var push := _reactions.push(delta) + _fists.lunge
	velocity += push
	move_and_slide()
	velocity -= push
	_look_at_player()
	if _crouched:
		return  # Holding the crouch.
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	if mood == Mood.CALM and flat.length() < 0.3 and _face_point != Vector3.INF:
		var to_point := _face_point - global_position
		to_point.y = 0.0
		if to_point.length_squared() > 0.01:
			model.face_direction(to_point, delta * 0.5)
	model.update_locomotion(flat.length(), is_on_floor(), RUN_SPEED)


## Back into the corner, down on her haunches, begging.
func _cower(delta: float) -> Vector3:
	var wanted := Vector3.ZERO
	var to_foe := _to_foe()
	if cower_spot != Vector3.INF and not _crouched:
		var to_spot := cower_spot - global_position
		to_spot.y = 0.0
		if to_spot.length() > 0.25:
			wanted = to_spot.normalized() * minf(_spec["speed"], to_spot.length() * 4.0)
			model.face_direction(to_spot, delta)
		else:
			if to_foe != Vector3.ZERO:
				model.face_direction(to_foe, 0.1)
			_crouch()
	elif to_foe != Vector3.ZERO and _crouched:
		model.face_direction(to_foe, delta * 0.4)
	if _foe and to_foe.length() < NEAR and _near_said <= 0.0:
		_near_said = 4.0
		var state := Apartments.state_of(unit_id)
		if int(_spec["bribe"]) > 0 and not state.get("bribed", false):
			state["bribed"] = true
			_say("bribe", 3.0)
			_throw_kin(int(_spec["bribe"]))
		else:
			_say("near", 2.0)
	_chatter_in -= delta
	if _chatter_in <= 0.0:
		_chatter_in = _rng.randf_range(5.0, 8.0)
		_say("cower", 3.0)
	return wanted


func _fight(delta: float) -> Vector3:
	if _foe_gone():
		_calm_down()
		return Vector3.ZERO
	var to_foe := _to_foe()
	var distance := to_foe.length()
	var dir := to_foe.normalized()
	if not _fists.is_swinging():
		model.face_direction(dir, delta * 1.6)
	if _combo_in > 0.0:
		_combo_in -= delta
		if _combo_in <= 0.0:
			_combo_in = -1.0
			_fists.punch(dir)
	if _fists.is_swinging():
		return dir * 0.4
	if distance > PUNCH_RANGE:
		return dir * float(_spec["speed"])
	if distance < TOO_CLOSE:
		return -dir * 1.2
	if _cooldown <= 0.0 and _fists.punch(dir):
		_cooldown = _rng.randf_range(_spec["cooldown"].x, _spec["cooldown"].y)
		if _rng.randf() < float(_spec["combo"]):
			_combo_in = 0.15
		if _rng.randf() < 0.12:
			_say("fight", 2.0)
	return Vector3.ZERO


func _foe_gone() -> bool:
	if not is_instance_valid(_foe):
		return true
	var foe_stats: SurvivalStats = _foe.get("stats")
	if foe_stats and foe_stats.dead:
		_say("win", 3.0)
		return true
	return _foe.global_position.distance_to(global_position) > LEASH


## The fight's over (you left, or lost): back to wary.
func _calm_down() -> void:
	_fists.cancel()
	_combo_in = -1.0
	_set_engaged(false)
	stats.health = max_health
	health_changed.emit(stats.health, max_health)
	mood = Mood.COWER if _spec["temper"] == "cower" else Mood.CALM


func _to_foe() -> Vector3:
	if not is_instance_valid(_foe):
		return Vector3.ZERO
	var to := _foe.global_position - global_position
	to.y = 0.0
	return to


func _crouch() -> void:
	if _crouched:
		return
	_crouched = true
	velocity = Vector3.ZERO
	play_action("crouch")


func _stand_up() -> void:
	if not _crouched:
		return
	_crouched = false
	stop_action()


func _set_engaged(on: bool) -> void:
	if _engaged == on:
		return
	_engaged = on
	engaged_changed.emit(on)
	if on:
		health_changed.emit(stats.health, max_health)


## A few chits of Kin flung on the floor between you.
func _throw_kin(amount: int) -> void:
	var pickup := Pickup.new()
	pickup.item_id = "imperial_kin"
	pickup.amount = amount
	get_parent().add_child(pickup)
	var to_foe := _to_foe()
	pickup.global_position = global_position + (to_foe.normalized() * minf(1.0, to_foe.length() * 0.5) if to_foe != Vector3.ZERO else Vector3.ZERO) + Vector3.UP * 0.05


func _say(key: String, seconds: float) -> void:
	var lines: Array = _lines.get(key, [])
	if lines.is_empty():
		return
	say(lines[_rng.randi_range(0, lines.size() - 1)], seconds)


# --- Down ---------------------------------------------------------------------

## What's left once they're down: pockets and clothes to go through.
func _build_body() -> void:
	_body = Corpse.new()
	_body.name = "Body"
	_body.display_name = display_name
	_body.description = _spec["body"]
	_body.model_path = MODEL_PATH
	_body.model = model
	var dress := look
	_body.look = func(body_model: Node3D, _worn: Equipment) -> void:
		if body_model is CharacterModel:
			NpcLook.apply(body_model as CharacterModel, dress)
	_body.contents = (_spec["loot"] as Dictionary).duplicate()
	var wear: Dictionary = _spec["wear"]
	for slot: String in wear:
		_body.equipment.wear(slot, wear[slot])
	add_child(_body)


func _on_died() -> void:
	mood = Mood.DOWN
	_fists.cancel()
	_stand_up()
	if is_instance_valid(_zone):
		_zone.queue_free()
	_reactions.die(_last_damage, _last_way)
	CombatText.popup(self, "KO", Color(1.0, 0.3, 0.2), 1.5)
	_body.active = true
	_remember("dead")
	add_to_group(Thug.BODY_GROUP)
	remove_from_group(GameMusic.ENEMY_GROUP)
	defeated.emit()
	_set_engaged(false)
