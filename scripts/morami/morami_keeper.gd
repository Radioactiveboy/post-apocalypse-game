class_name MoramiKeeper
extends Npc
## Renji Seto, who keeps the Morami pharmacy: a professional in a white coat,
## cap, mask and jade visor (MoramiDress), behind glass that has never needed cleaning. Talk to him
## (DialogueLibrary "pharmacist") to buy from the dispensary or to book the
## Mora-Doc; examine him; or start something, which he leaves to the ceiling
## (MoramiPharmacy.punish).

const EXAMINE := "White coat, pressed. White cap, white mask, and a jade visor with small figures running down the inside of it: yours, you suspect. The strip of skin in between has the poreless look of somebody who takes his own products. He could be thirty. He could be ninety. Every so often the visor tips up to the turrets, fondly."
const GREETINGS: Array[String] = ["Welcome to Morami.", "Good health to you.", "Do come in. Touch nothing."]
const IDLE_LINES: Array[String] = ["One moment. I am counting.", "Longevity is a habit.", "The Emperor endures. So might you."]
const FIGHT_LINES: Array[String] = ["The ceiling handles that sort of thing.", "Oh dear. Security?", "How very local of you."]

var pharmacy: MoramiPharmacy

var _busy_in := 5.0


func _init() -> void:
	npc_id = "seto"
	display_name = "Renji Seto"
	role = "Morami pharmacist"
	dialogue_id = "pharmacist"
	faction = "morami"
	idle = "Idle_Hands_Behind"
	anchored = true
	voice = {"pitch": 128.0, "vowels": "eio", "rasp": 0.04, "rate": 0.95}
	look = {
		"outfit": ["toigo_male_suit_3", "shoes03", "joepal_medical_mouth_protection"],
		"face": NpcCast.face_for({"seed": 46, "race": "asian", "age": 0.42, "skin": "young_asian"}),
		"hair": Color(0.22, 0.2, 0.2), "bald": true, "mask": Color(0.95, 1.0, 1.0), "boots": Color(0.3, 0.3, 0.32),
		"height": 1.02, "build": 0.94,
	}


func _ready() -> void:
	super._ready()
	MoramiDress.apply(model)


func examine_text() -> String:
	return EXAMINE


func greet() -> void:
	if not in_conversation:
		say(GREETINGS.pick_random(), 3.0)


## Nobody lays a hand on him; the shop does the rest.
func start_fight(foe: Node3D) -> void:
	say(FIGHT_LINES.pick_random(), 3.0)
	pharmacy.punish(foe)


func take_hit(_damage: float, attacker: Node3D, _direction: Vector3) -> void:
	start_fight(attacker)


func _process(delta: float) -> void:
	super._process(delta)
	_busy_in -= delta
	if _busy_in > 0.0 or in_conversation:
		return
	_busy_in = randf_range(9.0, 18.0)
	play_action("interact")
	if pharmacy.is_player_inside() and randf() < 0.35:
		say(IDLE_LINES.pick_random(), 3.0)
