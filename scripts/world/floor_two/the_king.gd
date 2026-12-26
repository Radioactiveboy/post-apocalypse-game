class_name TheKing
extends KingsSentry
## Maximus Vell, the King of the Kronos Kings, who runs the ground floor, 1
## and 2 from a dais in the old distillery (KingsDistillery) and is fighting
## somebody for 3. Two metres and a bit, crowned in welded rebar. He stands
## about being looked at, talks to you if his men let you in, and is far more
## than anyone down here can fight.

const KING_LEVEL := 24
const KING_HEALTH_BUILD := 2.6
const KING_DAMAGE_BUILD := 1.6
## Set once he's dead, for whoever wants to know.
const DEAD_FLAG := "king_dead"


func _init() -> void:
	super._init()
	level = KING_LEVEL
	health_build = KING_HEALTH_BUILD
	damage_build = KING_DAMAGE_BUILD
	npc_id = "kings_king"
	display_name = "Maximus Vell, the King"
	role = "The Kronos King"
	dialogue_id = "kings_king"
	nameplate_detail = "King of the ground, 1 and 2"
	voice = {"pitch": 66.0, "vowels": "aou", "rasp": 0.5, "rate": 0.8}
	voice_pitch = 0.58
	examine = "He'd have to duck under most doors in the Heights, so he's had the doors taken off. A crown of welded rebar, scars where other people had ideas, amber glowing at a port in each shoulder. He watches you with his head on one side, like a man trying to remember a word. Then the word goes, and he smiles instead."
	body_description = "The King. It took the floor three goes to stop shaking. The crown's rolled a little way off, and nobody's in a hurry to pick it up."
	loot = {"imperial_kin": 180, "kronos": 5, "scaffold_pole": 1}
	look = {
		"outfit": ["gym_stringer", "joggers", "trainers", "learning_mma_fighting_gloves", "rehmanpolanski_beard_viking"],
		"prints": {"gym_stringer": "crown", "joggers": "amber"}, "top": KingsLook.DARK_RED, "legs": KingsLook.BLACK, "boots": Color(1.0, 0.75, 0.3), "hair": Color(0.45, 0.3, 0.2), "wraps": Color(0.85, 0.6, 0.2), "bald": true,
		"height": 1.18, "build": 1.46, "body": "bruiser", "sweat": true, "scars": 2,
		"gear": [["weight_belt", Color(0.55, 0.36, 0.1)], ["pauldron", Color(0.85, 0.62, 0.2)], ["rebar_crown", Color(0.85, 0.62, 0.2)]],
		"face": NpcCast.face_for({"seed": 7001, "race": "caucasian", "age": 0.5, "skin": "face_tattoos"}),
	}
	ambush_lines = ["Oh, GOOD.", "Leave him! He's MINE!", "Somebody count this for me."]
	hurt_lines = ["Ha!", "Again.", "Is that... was that you?"]
	armor_lines = ["ENOUGH.", "GOLD!", "Now me."]
	taunt_lines = ["I used to be clever, you know.", "Eight. Nine. ELEVENTY.", "I've benched bigger than you.", "Kneel. It's quicker."]
	win_lines = ["Next.", "Somebody sweep that up.", "What was he after?"]
	give_up_lines = ["Come BACK!", "Boring. Boring!"]
	lines = ["Who's counting? Somebody count.", "It was a word. It'll come.", "Three's mine. Three's MINE. Tell them that.", "More heat on two, Doc."]


func _ready() -> void:
	super._ready()
	defeated.connect(func() -> void: DialogueState.set_flag(DEAD_FLAG))
