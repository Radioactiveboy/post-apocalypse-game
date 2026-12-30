class_name RuneGuard
extends SecurityOfficer
## Contractor Bryn Oduya, on RuneTech's door in the evening and in front of its
## shutter all night (Contractor Lisk has the days, see GuardCast): a SecurityOfficer in RuneTech's gunmetal and green
## (SecurityArmour's "runetech" livery) with a shock baton. RuneTech won't
## give the guards guns. Staff discount only goes so far.
##
## Start anything with them and the shop bars you (RuneTech.bar()).
## Megablock._post_guards puts them at RuneTech's guard post.

const EXAMINE_THEM := "Gunmetal plate with a green stripe down it, all of it a size too new. There's a price tag still wired to one shoulder. The visor has a single green sight in it, and it's looking at you, and then at your pockets, and then at you."


func _init() -> void:
	super._init()
	npc_id = "rune_guard"
	display_name = "Contractor Oduya"
	role = "RuneTech door security"
	dialogue_id = "rune_guard"
	faction = ""
	idle = "Idle_Tough"
	voice = {"pitch": 104.0, "vowels": "aeo", "rasp": 0.4, "rate": 0.95}
	look["height"] = 1.08
	look["build"] = 1.2
	look["top"] = Color(0.1, 0.11, 0.12)
	look["skin"] = Color(0.07, 0.07, 0.07)
	livery = "runetech"
	examine = EXAMINE_THEM
	level = 21
	leash = 16.0
	baton_color = RuneKit.LIME
	baton_glow = 1.4
	draw_lines = ["Really? In front of the cameras?", "That's a breach of the terms and conditions.", "I'm paid per incident. Thank you."]
	shrug_lines = ["That's rated for that.", "Not even a scratch. Tell your friends.", "Three-year guarantee."]
	strike_lines = ["Incident.", "Demonstration over.", "Stay down, customer."]
	ko_lines = ["Have an adequate day.", "That's going on your account."]
	give_up_lines = ["And we've got your face!", "Run along. It's cheaper."]


func start_fight(foe: Node3D) -> void:
	super.start_fight(foe)
	var shop := RuneTech.find(get_tree())
	if shop and foe and foe.is_in_group(PLAYER_GROUP):
		shop.bar(foe)
