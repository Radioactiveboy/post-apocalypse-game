class_name PitFighter
extends Thug
## Eleventy, the Kings' Rep who'll meet you in the end pit of the gym
## (KingsBout): the back-alley thug's fighting brain in a bigger body, fists
## only, on your own level. He waits in his pit and talks like an Npc
## (dialogue "kings_pit_rep"); nothing touches him till the bell.
##
## Losing (below PIN_AT of his health) he goes for a pin of Kronos. Hit him
## while he's got it out and he drops it. Leave him be and for SURGE he hits
## harder and barely tires, and then he crashes: no breath left to punch or
## slip with.
##
## Nobody dies in the pits. Beaten, he lies there till get_up().

signal talk_started
signal talk_ended

const FIGHTER_NAME := "Eleventy"
const NPC_CLIPS := "res://assets/characters/npc_clips.glb"
## His level is yours, within these.
const LEVELS := Vector2i(2, 14)
const FIGHTER_HEALTH_BUILD := 1.35
const FIGHTER_DAMAGE_BUILD := 1.15
## The number on his singlet's his own.
const LOOK := {
	"outfit": ["gym_singlet", "gym_trunks", "trainers", "learning_mma_fighting_gloves"], "prints": {"gym_singlet": "number", "gym_trunks": "stripes"},
	"top": Color(0.95, 0.5, 0.14), "legs": Color(0.15, 0.15, 0.16), "hair": Color(0.16, 0.12, 0.09), "height": 1.06, "build": 1.2, "body": "bruiser", "sweat": true,
	"gear": [["headband", Color(0.45, 0.08, 0.07)]],
}
const FACE := {"seed": 5711, "age": 0.28}
const PIN_AT := 0.45
## Seconds with the pin in his hand, wide open.
const PIN_TIME := 1.3
const SURGE := {"seconds": 12.0, "strength": 1.3, "endurance": 0.4}
const PIN_LINES: Array[String] = ["Juice! Juice juice juice!", "Hold on. Hold on. Medicine."]
const DROPPED_LINES: Array[String] = ["My pin!", "That was my good one!"]
const SURGE_LINES: Array[String] = ["OH that's GOLD!", "I can hear my ARMS!"]
const CRASH_LINES: Array[String] = ["Cold. Why's it cold?", "Wait. Wait, wait, wait."]
const WAITING_LINES: Array[String] = ["Not till the bell!", "Bell first. There's rules. One rule."]

## As on Npc, for NpcTalkZone and DialogueBox.
var npc_id := "kings_rep_eleventy"
var role := "Kings Rep"
var dialogue_id := "kings_pit_rep"
var voice := {"pitch": 104.0, "vowels": "aoe", "rasp": 0.35, "rate": 1.1}
var in_conversation := false
var model: CharacterModel:
	get:
		return _model

var _in_bout := false
var _pin_used := false
## Seconds till the pin goes in; -1 when he hasn't one out.
var _pin_left := -1.0
var _face_point := Vector3.INF
var _glow: OmniLight3D


func _init() -> void:
	health_build = FIGHTER_HEALTH_BUILD
	damage_build = FIGHTER_DAMAGE_BUILD
	display_name = FIGHTER_NAME
	loot = {}
	voice_pitch = 0.9
	faction = "kronos_kings"
	shows_tag = true
	nameplate_detail = role
	hurt_lines = ["Ow! That's one.", "Two! That was two!", "I'm counting those!"]
	armor_lines = ["My go!", "Enough reps!"]
	taunt_lines = ["Eight! Nine! Ten! Eleventy!", "Brask's watching. Is he watching?", "Come on, skinny!", "I've done this loads. Eleventy times."]
	dodge_lines = ["Missed! That's none!", "Ha! Zero!"]
	haymaker_lines = ["BIG ONE!", "LAST REP!"]
	win_lines = ["That's a set!", "Did you see? Did everyone see?"]


func _ready() -> void:
	ambush_zone = AABB()
	super._ready()
	# The ropes round the pit (KingsBout) hold him in too.
	collision_mask |= KingsBout.CAGE_LAYER
	_model.add_clip_library(NPC_CLIPS, "npc")
	_model.use_clip("idle", "Idle_Tough")
	_model.add_action("interact", ["interact"])
	stats.stim_changed.connect(_on_stim_changed)
	_glow = OmniLight3D.new()
	_glow.position.y = 1.4
	_glow.light_color = BrutalistKit.KRONOS_AMBER
	_glow.light_energy = 1.6
	_glow.omni_range = 2.6
	_glow.visible = false
	add_child(_glow)
	var zone := NpcTalkZone.new()
	zone.name = "TalkZone"
	zone.npc = self
	add_child(zone)


## The pit's an open square, so he needs no mesh to find his way about it.
func _build_navigation() -> void:
	pass


func _apply_look(character: Node3D) -> void:
	if character is CharacterModel:
		look = LOOK.duplicate()
		look["face"] = NpcCast.face_for(FACE)
		NpcLook.apply(character as CharacterModel, look)


func _show_worn(_character: Node3D, _worn: Equipment) -> void:
	pass


func _outfit() -> Dictionary:
	return {}


## Not one of the people saved: the gym's built afresh on every visit.
func save_key() -> String:
	return ""


# --- The bout (KingsBout) --------------------------------------------------------

## bind(), however many times you come back for more.
func bind_once(player: Node3D, player_stats: SurvivalStats) -> void:
	if _player == null:
		bind(player, player_stats)


## Fresh, on `player_level` or as near as he comes to it.
func square_up(player_level: int) -> void:
	level = clampi(player_level, LEVELS.x, LEVELS.y)
	max_health = EnemyLevel.health(level, health_build)
	damage_scale = EnemyLevel.damage(level, damage_build)
	_fists.damage_scale = damage_scale
	stats.reset()
	stats.health = max_health
	_pin_used = false
	_pin_left = -1.0
	_recent_hits = 0
	_armor_left = 0.0
	state = State.LURK


## That's the bell.
func begin() -> void:
	_in_bout = true
	_engage()
	state = State.FIGHT
	_cooldown = 0.6
	_set_plan(Plan.CIRCLE)


## It's over, whoever won.
func finish() -> void:
	_in_bout = false
	_pin_left = -1.0
	stats.stim_left = 0.0
	_glow.visible = false
	if state != State.DOWN:
		_stop_attack()
		state = State.LURK
	if _engaged:
		_engaged = false
		engaged_changed.emit(false)


## Back on his feet at `at`, looking along `facing`.
func get_up(at: Vector3, facing: Vector3) -> void:
	_reactions.reset()
	stats.reset()
	stats.health = max_health
	state = State.LURK
	velocity = Vector3.ZERO
	global_position = at
	lurk_facing = facing
	_model.snap_facing(facing)


func provoke() -> void:
	pass


func take_hit(damage: float, attacker: Node3D, direction: Vector3) -> void:
	if not _in_bout:
		if state != State.DOWN:
			_say(WAITING_LINES)
		return
	super.take_hit(damage, attacker, direction)
	if _pin_left >= 0.0 and state != State.DOWN:
		# Even braced, he can't hang on to it.
		_pin_left = -1.0
		CombatText.popup(self, "PIN DROPPED", Color(1.0, 0.62, 0.2), 0.9)
		_say(DROPPED_LINES)


## There's nowhere to run to, and nothing to lose sight of you behind.
func _check_chase(_delta: float) -> bool:
	return _in_bout and _player_alive()


func _fight(delta: float) -> Vector3:
	if _pin_left >= 0.0:
		_pin_left -= delta
		_model.face_direction(_flat(_player.global_position - global_position).normalized(), delta)
		if _pin_left < 0.0:
			stats.take_stim(SURGE)
			_say(SURGE_LINES)
		return Vector3.ZERO
	if not _pin_used and stats.health < max_health * PIN_AT and _windup < 0.0 and not _fists.is_swinging():
		_pin_used = true
		_pin_left = PIN_TIME
		_model.play_action("interact")
		_say(PIN_LINES)
		return Vector3.ZERO
	return super._fight(delta)


func _on_player_swung(move: String) -> void:
	if _pin_left < 0.0:
		super._on_player_swung(move)


func _on_stim_changed(active: bool) -> void:
	_glow.visible = active
	if not active and _in_bout and not stats.dead:
		stats.stamina = 0.0
		stats.exhausted = true
		_say(CRASH_LINES)


## Out cold, not dead: no body to search, and nobody sends for the recyclers.
func _on_died() -> void:
	state = State.DOWN
	_stop_attack()
	_reactions.die(_last_damage, _last_way)
	_vocals.death()
	CombatText.popup(self, "KO", Color(1.0, 0.3, 0.2), 1.5)
	finish()
	defeated.emit()


# --- Talking (what NpcTalkZone and DialogueBox ask of an Npc) ----------------------

func shown_name() -> String:
	return display_name if DialogueState.knows(npc_id) else role


func nameplate_info() -> Dictionary:
	var info := super.nameplate_info()
	info["title"] = shown_name()
	if not _in_bout and state != State.DOWN:
		info["detail"] = role if DialogueState.knows(npc_id) else "Name unknown"
	return info


func is_fighting() -> bool:
	return _in_bout or state == State.DOWN


func face(point: Vector3) -> void:
	_face_point = point


func stop() -> void:
	pass


func stop_action() -> void:
	pass


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if state != State.LURK or _in_bout:
		return
	var facing := lurk_facing
	if in_conversation and _face_point != Vector3.INF:
		facing = _flat(_face_point - global_position)
		_model.look_at_point(_face_point + Vector3.UP * 1.6)
	if facing.length_squared() > 0.0001:
		_model.face_direction(facing.normalized(), delta * 0.5)
