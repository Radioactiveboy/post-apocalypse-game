class_name DenMinder
extends Occupant
## Tetch, who minds the Midnight (DrugDen) from a crouch beside the fire. He's
## twitchy but he only fights if you give him cause: hit him, or steal while
## somebody's looking. He'll chase you as far as the doors, no further. At
## YIELD_AT of his health he's had enough, and cowers whenever he sees you.

signal provoked
signal yielded

const UNIT := "den_minder"
const YIELD_AT := 0.3
const SPEC := {
	"name": "Tetch", "role": "Twitchy squatter",
	"look": {
		"outfit": ["toigo_basic_tucked_t-shirt", "cortu_cargo_pants", "shoes02", "wdg_scruffy_beard"],
		"top": Color(0.4, 0.42, 0.34), "legs": Color(0.34, 0.31, 0.28), "hair": Color(0.45, 0.36, 0.28),
		"height": 0.99, "build": 0.84,
		"gear": [["hood_wrap", Color(0.28, 0.26, 0.3)]],
	},
	"face": {"seed": 3391, "race": "caucasian", "age": 0.42},
	"voice": {"pitch": 148.0, "vowels": "eia", "rasp": 0.4, "rate": 1.5},
	"temper": "fight",
	"level": 2, "health": 0.8, "damage": 0.85, "speed": 3.9, "cooldown": Vector2(0.5, 1.2), "combo": 0.6,
	"examine": "All elbows and eyelids. He's crouched so close to the fire that his sleeves have scorched, and he's still shivering. There's a violet stain round his nostrils. He's counting the doors under his breath, and getting a different number each time.",
	"body": "Tetch.",
	"loot": {},
	"wear": {},
	"bribe": 7,
	"lines": {
		"break_in": [], "back": [],
		"cower": ["Two doors. Two doors and I couldn't mind one.", "Don't. Don't. I'm not even here.", "Mama? Mama, he's still here."],
		"near": ["Stay there!", "I said I'm done!", "Not the hands!"],
		"bribe": ["Take it! It's all I've got! Take it!"],
		"fight": ["I KNEW you were a warden!", "Knew it knew it knew it!", "Get away from Mama!", "I can see you! I can see ALL of you!"],
		"hurt": ["Ah! Which one of you was that?", "Didn't feel it! Won't feel it till Thursday!", "Gnh!"],
		"win": ["And stay out! Is it out? Is it?", "I minded the door. Mama, I minded it!"],
		"yield": ["All right! ALL RIGHT! Take it, take whatever it is!"],
	},
}

## Where he crouches, and what he looks at (world space).
var post := Vector3.ZERO
var watching := Vector3.ZERO
## The room he won't leave: called with a point in world space.
var in_bounds := Callable()
var is_beaten := false


func _init() -> void:
	setup("minder", UNIT)


func spec_for(_occupant_kind: String) -> Dictionary:
	return SPEC


func _ready() -> void:
	super._ready()
	if is_beaten:
		_give_in()
	else:
		var way := watching - global_position
		model.snap_facing(Vector3(way.x, 0.0, way.z).normalized())
		face(watching)
		_crouch()


## Pockets and all: he only ever gives up, so there's no body to search.
func _build_body() -> void:
	super._build_body()
	_body.active = false


func start_fight(foe: Node3D) -> void:
	if is_beaten or mood in [Mood.FIGHT, Mood.STAGGER]:
		return
	super.start_fight(foe)
	provoked.emit()


func take_hit(damage: float, attacker: Node3D, direction: Vector3) -> void:
	if is_beaten:
		return
	if stats.health - damage > max_health * YIELD_AT:
		super.take_hit(damage, attacker, direction)
		return
	stats.health = max_health * YIELD_AT
	CombatText.popup(self, "%d" % roundi(damage), Color(1.0, 0.85, 0.4))
	health_changed.emit(stats.health, max_health)
	_foe = attacker
	_fists.cancel()
	_combo_in = -1.0
	model.play_action("hit")
	_say("yield", 3.0)
	is_beaten = true
	_give_in()
	yielded.emit()


## Off to his corner, and nothing more to say to you.
func _give_in() -> void:
	_set_engaged(false)
	remove_from_group(GameMusic.ENEMY_GROUP)
	dialogue_id = ""
	if is_instance_valid(_zone):
		_zone.queue_free()
	var talk := get_node_or_null("TalkZone")
	if talk and not talk.is_queued_for_deletion():
		talk.queue_free()
	mood = Mood.COWER
	_chatter_in = 5.0


func _foe_gone() -> bool:
	if super._foe_gone():
		return true
	return in_bounds.is_valid() and not in_bounds.call(_foe.global_position)


## Back to his place by the fire.
func _calm() -> Vector3:
	if _crouched or in_conversation:
		return Vector3.ZERO
	var home := post - global_position
	home.y = 0.0
	if home.length() > 0.25:
		model.face_direction(home, get_physics_process_delta_time())
		return home.normalized() * minf(1.6, home.length() * 3.0)
	face(watching)
	var facing := -model.global_basis.z
	var way := watching - global_position
	if absf(Vector2(facing.x, facing.z).angle_to(Vector2(way.x, way.z))) < 0.3 and velocity.length() < 0.1:
		_crouch()
	return Vector3.ZERO
