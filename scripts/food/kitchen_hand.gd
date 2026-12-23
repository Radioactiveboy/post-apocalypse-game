class_name KitchenHand
extends KingsEnforcer
## Tetsu, who washes the pots at Fuku-Man (FukuBuns) and used to wrestle. By
## day he stands about in the shop, and comes at anyone who robs his uncle.
## Through curfew he sleeps on the kitchen floor, and he's all the alarm the
## place has.
##
## Asleep, he snores for a while, then goes quiet for a while. Move while
## he's snoring and he won't hear you; move while he's quiet and he starts to
## stir (`stir`, 0 to 1), and running wakes him whatever he's doing. Standing
## still lets him settle, and creeping about crouched is far quieter. Lockpicking and going through things is quiet.
## Woken, he gets up and fights, and he's seen your face.
##
## He's a KingsEnforcer for the talking and the size, but nobody's King: no
## pole, no crew, and he answers to the Heights.

const NAME := "Tetsu"
const HAND_LEVEL := 6
## Seconds of snoring, and of quiet (picked between the two).
const SNORE := 3.4
const QUIET := Vector2(1.8, 3.0)
## You've this long to stop when he goes quiet.
const GRACE := 0.45
## Slower than this is standing still, faster than that is running (m/s).
const STILL := 0.4
const RUNNING := 3.6
## How fast he stirs, a second: walking in the quiet, and running, in the
## quiet or through a snore. And how fast he settles.
const STIR_WALK := 0.85
const STIR_RUN := Vector2(2.6, 1.3)
const SETTLE := 0.22
## Creeping about crouched, he stirs this much as fast.
const STIR_CREEP := 0.35
const RISE_TIME := 0.9
const SLEEP_LINES: Array[String] = ["...no more buns...", "...wash it yourself...", "...'s not my shift..."]
const WAKE_LINES: Array[String] = ["Who's that? WHO'S THAT?", "Uncle? ...You're not Uncle.", "Oi! KITCHEN'S SHUT!"]

## The kitchen, in world space: who he can hear, and who he'll go for if
## he's up at night.
var room := AABB()
## Opens every door he uses for a moment, for baking: called with true, then false.
var hold_open: Callable
var asleep := false
var stir := 0.0
var snoring := false

var _breath := 0.0
var _since_quiet := 0.0
var _mumbled := false
var _rising := 0.0
var _snore: AudioStreamPlayer3D


func _init() -> void:
	super._init()
	level = HAND_LEVEL
	health_build = 1.25
	damage_build = 1.1
	display_name = NAME
	npc_id = "tetsu"
	role = "Kitchen hand"
	dialogue_id = "kitchen_hand"
	crew = "fuku_buns_crew"
	faction = "heights_dwellers"
	nameplate_detail = "Washes the pots"
	examine = "A very large young man in a very small apron. Ears like dumplings. He's holding a dishcloth as if he's afraid of hurting it."
	body_description = "Tetsu, who washed the pots at Fuku-Man. There's flour on his knuckles. He'd have given you a bun if you'd asked."
	loot = {"imperial_kin": 6, "steamed_bun": 2}
	voice = {"pitch": 88.0, "vowels": "oua", "rasp": 0.15, "rate": 0.85}
	voice_pitch = 0.76
	look = {
		"outfit": ["toigo_basic_tucked_t-shirt", "toigo_wool_pants", "toigo_ankle_boots_male"],
		"hair": Color(0.2, 0.18, 0.17), "top": Color(0.5, 0.47, 0.38), "legs": Color(0.4, 0.4, 0.46),
		"height": 1.05, "build": 1.24,
		"gear": [["headband", Color(0.32, 0.05, 0.04)], ["apron", Color(0.12, 0.14, 0.18)]],
		"face": NpcCast.face_for({"seed": 26, "race": "asian", "age": 0.25}),
	}
	ambush_lines = ["That's my uncle's!", "Put it BACK!", "Not the till!"]
	hurt_lines = ["Ow! Hey!", "That hurt!", "Mind the apron!"]
	armor_lines = ["I used to do this for a LIVING.", "Right. Ring's open."]
	taunt_lines = ["Uncle said no fighting. Uncle's not here.", "Say sorry!", "I'll put you in a steamer.", "You could've just bought one!"]
	dodge_lines = ["Too slow!", "Nope!"]
	haymaker_lines = ["DUMPLING DROP!", "HNNNGH!"]
	win_lines = ["...Oh no. Is he all right?", "You shouldn't have made me."]
	give_up_lines = ["And stay out!", "We know your FACE!"]


func _ready() -> void:
	super._ready()
	_model.use_clip("idle", "Idle_Arms_Crossed")
	_fists.reach = Fists.REACH
	_fists.hit_radius = Fists.HIT_RADIUS
	_snore = WorldSounds.emitter(self, -5.0, 0.4, 16.0)


## Empty hands.
func _attach_pole(_skeleton_node: Skeleton3D) -> void:
	pass


func _outfit() -> Dictionary:
	return {"feet": "hobnail_boots"}


func _build_navigation() -> void:
	hold_open.call(true)
	super._build_navigation()
	hold_open.call(false)


# --- Where he is ------------------------------------------------------------------

## Up and about in the shop, at `at`, facing `facing` (world space).
func stand(at: Vector3, facing: Vector3) -> void:
	asleep = false
	_rising = 0.0
	ambush_zone = AABB()
	_snore.stop()
	_model.play_action_smooth("interact", 0.0)
	_place(at, facing)


## On his back on the floor, his feet at `at`, pointing the way of `feet`.
func sleep(at: Vector3, feet: Vector3) -> void:
	_place(at, feet)
	asleep = true
	stir = 0.0
	snoring = false
	_breath = 0.0
	_mumbled = false
	_rising = 0.0
	ambush_zone = AABB()
	_talk(false)
	_model.hold_end("death")


func _place(at: Vector3, facing: Vector3) -> void:
	home = at
	lurk_facing = facing
	global_position = at
	velocity = Vector3.ZERO
	state = State.LURK
	_model.snap_facing(facing)
	_talk(true)


func _talk(on: bool) -> void:
	var zone := get_node_or_null("TalkZone") as Area3D
	if zone:
		zone.monitorable = on


## Up he gets, and then he comes for you.
func wake() -> void:
	if not asleep or state == State.DOWN:
		return
	asleep = false
	_rising = RISE_TIME
	_snore.stop()
	_model.play_action_smooth("interact", RISE_TIME)
	# If he loses you he'll wait up for you.
	ambush_zone = room
	_say(WAKE_LINES)


func provoke() -> void:
	if asleep:
		wake()
	elif _rising <= 0.0:
		super.provoke()


func take_hit(damage: float, attacker: Node3D, direction: Vector3) -> void:
	if asleep:
		asleep = false
		ambush_zone = room
		_snore.stop()
		_model.play_action_smooth("interact", 0.3)
	_rising = 0.0
	super.take_hit(damage, attacker, direction)


func is_fighting() -> bool:
	return asleep or _rising > 0.0 or super.is_fighting()


func nameplate_info() -> Dictionary:
	var info := super.nameplate_info()
	if asleep:
		info["detail"] = "Stirring" if stir >= 0.5 else ("Snoring" if snoring else "Asleep")
	return info


func load_state(saved: Dictionary) -> void:
	asleep = false
	_rising = 0.0
	_snore.stop()
	super.load_state(saved)


# --- Asleep -----------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if state == State.DOWN:
		super._physics_process(delta)
	elif asleep:
		_sleep(delta)
	elif _rising > 0.0:
		_rising -= delta
		if _rising <= 0.0:
			super.provoke()
	else:
		super._physics_process(delta)


func _sleep(delta: float) -> void:
	_breath -= delta
	_since_quiet += delta
	var heard := _player_alive() and room.has_point(_player.global_position)
	if _breath <= 0.0:
		snoring = not snoring
		_breath = SNORE if snoring else _rng.randf_range(QUIET.x, QUIET.y)
		_since_quiet = 0.0
		if snoring:
			_snore.stream = KitchenSounds.snore(SNORE)
			_snore.play()
		if heard:
			CombatText.say(self, "Zzzzzzz..." if snoring else "(He's stopped snoring.)", _breath)
	var rate := stir_rate(_noise()) if heard else -SETTLE
	if rate > 0.0 and Crouch.is_crouching(_player):
		rate *= STIR_CREEP
	stir = clampf(stir + rate * delta, 0.0, 1.0)
	if stir >= 1.0:
		wake()
	elif stir >= 0.5 and not _mumbled:
		_mumbled = true
		_say(SLEEP_LINES)
	elif stir < 0.2:
		_mumbled = false


func _noise() -> float:
	var speed: Vector3 = _player.get("velocity")
	return Vector2(speed.x, speed.z).length()


## How fast he stirs (or settles, below 0) with someone moving at `speed`.
func stir_rate(speed: float) -> float:
	if speed >= RUNNING:
		return STIR_RUN.y if snoring else STIR_RUN.x
	if speed < STILL or snoring:
		return -SETTLE
	return STIR_WALK if _since_quiet > GRACE else 0.0
