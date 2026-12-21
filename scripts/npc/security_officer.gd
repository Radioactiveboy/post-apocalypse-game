class_name SecurityOfficer
extends Npc
## A Wesland security officer: a big man in thick orange plate and a visored
## helmet (SecurityArmour), standing his post. He doesn't wander; he stands
## where he is put, hands behind his back, and watches whoever comes near.
## Talk to him for a few curt words about the Terminus.
##
## Drop scenes/npc/security_officer.tscn anywhere, or let Megablock spawn one
## at each Marker3D in the GUARD_POST_GROUP group (meta "face": a point to
## look towards).

const GUARD_POST_GROUP := "guard_post"


func _init() -> void:
	npc_id = "wesland_guard"
	display_name = "Officer Vosk"
	role = "Wesland security"
	dialogue_id = "wesland_guard"
	idle = "Idle_Hands_Behind"
	anchored = true
	# A deep, gravelly voice, slow and clipped through the helmet.
	voice = {"pitch": 76.0, "vowels": "aou", "rasp": 0.55, "rate": 0.8}
	look = {
		# Big: a head taller and much broader than anyone else in the atrium.
		"height": 1.13, "build": 1.3,
		"outfit": ["male_worksuit01", "rehmanpolanski_viking_boots", "toigo_gloves_short"],
		"top": Color(0.32, 0.32, 0.35), "boots": Color(0.35, 0.33, 0.32), "wraps": Color(0.3, 0.3, 0.3),
		"bald": true,
	}


func _ready() -> void:
	super._ready()
	SecurityArmour.apply(model.get_skeleton())
