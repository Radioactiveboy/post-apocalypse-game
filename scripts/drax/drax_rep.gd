class_name DraxRep
extends BoozerPatron
## Julian Ashgrove, who looks after Drax Industries' customers in the lower
## hives: charming, spotless, and not wearing a mask. What he says is
## DraxLines "drax_rep"; who he brings with him is DraxVisit's business.

const ID := "drax_rep"


func _init() -> void:
	npc_id = ID
	display_name = "Julian Ashgrove"
	role = "Drax sales representative"
	dialogue_id = ID
	faction = "drax"
	idle = "Idle_Hands_Behind"
	anchored = true
	voice = {"pitch": 132.0, "vowels": "aei", "rasp": 0.02, "rate": 1.15}
	look = {
		"outfit": ["toigo_male_suit_3", "shoes03"], "top": Color(1.9, 1.92, 1.82), "boots": Color(0.9, 0.9, 0.86),
		"hair": Color(1.5, 1.35, 1.0), "height": 1.02, "build": 0.94,
		"face": NpcCast.face_for({"seed": 4141, "race": "caucasian", "age": 0.3}),
	}
	examine = "A white suit, on Floor Nought of a hab block, without a mark on it. He's had his teeth done. There's a horned drop in chlorine green on his lapel. He's the only person you've ever seen down here who looks as if he slept well, and he's smiling at you as though you'd already agreed to something."
	lines = ["Lovely acoustics, these old blocks.", "And everybody here's a resident? Marvellous.", "Do they always look this tired?", "No, no. Don't get up. Stay just like that."]


func _ready() -> void:
	super._ready()
	var skeleton := model.get_skeleton()
	if skeleton:
		var suit := skeleton.get_node_or_null(MoramiDress.SUIT) as MeshInstance3D
		if suit:
			# The wardrobe's is navy. His isn't.
			var white := (suit.mesh.surface_get_material(0) as BaseMaterial3D).duplicate() as BaseMaterial3D
			white.albedo_texture = null
			white.albedo_color = Color(0.66, 0.68, 0.62)
			white.roughness = 0.8
			suit.set_surface_override_material(0, white)
		# The badge on his lapel.
		var pin := Node3D.new()
		DraxKit.show(pin, "badge.png", Vector3(0.08, 1.4, 0.168), 12.0, Vector2(0.045, 0.045), 1.2, DraxKit.CHLORINE)
		SecurityArmour._fix(skeleton, "spine_03", [pin])
