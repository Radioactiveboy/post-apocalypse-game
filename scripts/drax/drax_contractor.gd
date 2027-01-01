class_name DraxContractor
extends WarFighter
## One of Drax Industries' armed contractors ("Field Assurance"): bone-white
## plate over a black suit, a respirator that makes the company's badge of
## his whole head (SecurityArmour's "drax" livery), and a carbine nobody in
## the block can buy. He doesn't shout, and he doesn't hurry.
##
## They come with the sales rep (DraxVisit) and stand where they're put. Hit
## one and the rest turn round. They're good: they can be beaten, and it'll
## cost you.

const FACTION := "drax"
const CREW := "drax_squad"
const GUN := "drax_carbine"
const LEVEL_OF := 18
const LOOK := {
	"height": 1.07, "build": 1.16, "body": BodyShape.NONE,
	"outfit": ["male_worksuit01", "rehmanpolanski_viking_boots", "toigo_gloves_short"],
	"top": Color(0.09, 0.1, 0.1), "boots": Color(0.1, 0.1, 0.1), "wraps": Color(0.1, 0.1, 0.1), "skin": Color(0.07, 0.07, 0.07), "bald": true,
}
const EXAMINE := "White plate, without one scratch on it. Somebody's wiped it down since breakfast. The helmet's the company's badge: two fins, two slits, and a grille that clicks when he breathes in. There's no number on him anywhere. He's turned his head to look at you, and then he's gone on looking."


func _init() -> void:
	super._init()
	piece = GUN
	armed = false
	crew = CREW
	faction = FACTION
	level = LEVEL_OF
	health_build = 1.5
	damage_build = 1.3
	display_name = "Drax contractor"
	role = "Drax contractor"
	nameplate_detail = "Field Assurance"
	examine = EXAMINE
	look = LOOK.duplicate(true)
	voice_pitch = 0.72
	voice = {"pitch": 84.0, "vowels": "aeo", "rasp": 0.7, "rate": 0.9}
	body_description = "A Drax contractor. The grille's still clicking, slower. Under the helmet it's just somebody about your age. There's a tag round his neck with a number on it and, where the name goes, PROPERTY OF."
	loot = {"imperial_kin": 45, GUN: 1, "pistol_rounds": 24}
	ambush_lines = ["Asset is hostile.", "Begin assurance.", "Contact. One. Local."]
	hurt_lines = ["Noted.", "Suit breach.", "Contact."]
	armor_lines = ["Plate holding.", "Continue."]
	taunt_lines = ["Hold still, please.", "This is being recorded.", "Good stock. Bad temper.", "Do not run. It spoils the sample."]
	dodge_lines = ["No.", "Missed."]
	haymaker_lines = ["Stand by."]
	win_lines = ["Tag it.", "Sample secured.", "Somebody get the case."]
	give_up_lines = ["Asset has left the area.", "Let it run. We have the address."]


func _ready() -> void:
	fx = WarFx.new()
	fx.name = "Fx"
	add_child(fx)
	ground = func() -> RID: return get_world_3d().navigation_map
	super._ready()
	_model.use_clip("idle", "Idle")


func _apply_look(shown: Node3D) -> void:
	super._apply_look(shown)
	if shown is CharacterModel:
		SecurityArmour.apply(shown as CharacterModel, "drax")
