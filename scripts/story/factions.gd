class_name Factions
extends RefCounted
## The groups the survivor's standing is tracked with, and what each one
## thinks of them at every level of standing. Shown on the character menu's
## Relations page; the standings themselves live in Relations.
##
## The game takes place in Happy Heights ("the Heights"), a megablock in
## Zone I-22. See docs/lore.md.

## Standing runs from -100 to 100. Each tier starts at its "from" value.
const TIERS: Array[Dictionary] = [
	{"name": "Despised", "from": -100, "color": Color(0.85, 0.16, 0.14), "view": "despised"},
	{"name": "Hostile", "from": -74, "color": Color(0.9, 0.34, 0.2), "view": "hostile"},
	{"name": "Disliked", "from": -39, "color": Color(0.88, 0.56, 0.26), "view": "hostile"},
	{"name": "Neutral", "from": -14, "color": Color(0.72, 0.72, 0.68), "view": "neutral"},
	{"name": "Liked", "from": 15, "color": Color(0.6, 0.8, 0.42), "view": "friendly"},
	{"name": "Trusted", "from": 40, "color": Color(0.4, 0.82, 0.52), "view": "trusted"},
	{"name": "Honoured", "from": 75, "color": Color(0.95, 0.78, 0.36), "view": "trusted"},
]

## Display order on the Relations page.
const ORDER: Array[String] = ["heights_dwellers", "kronos_kings", "local_thugs"]

## id -> what the page shows. "start" is the standing a new game begins at.
## "views" holds how they see the survivor, keyed by each tier's "view": a
## line of what's said about you and a description of how they treat you.
const DEFS := {
	"heights_dwellers": {
		"name": "Happy Heights Dwellers",
		"short": "The Dwellers",
		"art": "res://assets/ui/factions/heights_dwellers.png",
		"color": Color(0.36, 0.72, 0.7),
		"start": 0,
		"turf": "The hab floors, galleries and atrium of Happy Heights",
		"about": "The ordinary people of the Heights: hab families, stall keepers, shaft workers' widows and old-timers who remember when the lifts worked. No guns and no gym, just a residents' association that still meets, each other, and long memories.",
		"sways": "Trade fair, help your neighbours and keep trouble out of the atrium. Theft, bloodshed where the kids play and running errands for the gangs will be remembered.",
		"views": {
			"despised": {
				"quote": "Not you. Not in the Heights. Keep walking.",
				"text": "Doors shut when you come along the gallery and stall shutters come down as you pass. Whatever you did, the whole block has heard about it, and the Heights doesn't forget.",
			},
			"hostile": {
				"quote": "We've heard about you. Mind yourself.",
				"text": "Word has gone round the hab floors and none of it is good. People still trade with you, short and wary, and they make sure somebody's watching while they do.",
			},
			"neutral": {
				"quote": "Another new face. They come, they go. Mostly they go.",
				"text": "Just another stranger off the concourse. They'll sell you a bowl of noodles and answer a question if you ask nicely, but nobody's giving you their name, or a key, or the time of day for free.",
			},
			"friendly": {
				"quote": "You're the one who helped out. Sit down, there's broth.",
				"text": "Word's going round that you're alright. People nod to you on the gallery, the noodle cook keeps a stool for you, and now and then somebody mentions something they wouldn't tell a stranger.",
			},
			"trusted": {
				"quote": "You're Heights now. Don't let anyone tell you different.",
				"text": "You're one of them. Doors open when you knock, kids run your messages, and if the Kings or anyone else come asking after you, the whole block has gone deaf and blind.",
			},
		},
	},
	"kronos_kings": {
		"name": "Kronos Kings",
		"short": "The Kings",
		"art": "res://assets/ui/factions/kronos_kings.png",
		"color": Color(0.95, 0.62, 0.22),
		"start": 0,
		"turf": "Happy Heights from the ground floor up to floor 3, run from the gym on floor 2",
		"about": "The gang that holds the bottom of the Heights this month. Huge, stim-pumped on Kronos and not very bright, they take a cut of everything that moves on their floors. Rank is earned by lifting, and every argument is settled with fists in the Pit.",
		"sways": "Pay the Kings' cut, sort out their problems and never make a Crown look small. Freelancing on their turf, dealing with the Saints or getting between a King and his Kronos will not go down well.",
		"views": {
			"despised": {
				"quote": "That's the one. Somebody get the Crown.",
				"text": "Your face is known on every floor the Kings hold. Spotters run ahead of you to the gym, and the next time they get you alone you'll be going to the Pit, or somewhere worse.",
			},
			"hostile": {
				"quote": "You. Gym wants a word.",
				"text": "You've got their attention, the bad kind. Kings stop lifting when you walk past, pins in, watching. They haven't come for you yet, but they're counting.",
			},
			"neutral": {
				"quote": "Kings' turf. You walk here, you walk careful.",
				"text": "To the Kings you're just a face on their floors, and every face on their floors pays. Nod, pay, don't use long words, and they've no reason to look at you twice.",
			},
			"friendly": {
				"quote": "You're alright. For a little one.",
				"text": "One of the Crowns says your name without spitting. Spotters wave you through the gate hall, and the cut they ask of you comes down a bit.",
			},
			"trusted": {
				"quote": "Lift with us. Kings forever.",
				"text": "The King knows your name. Reps get out of your way, Crowns ask what you think, and there's a bench in the gym on floor 2 with your name scratched on it.",
			},
		},
	},
	"local_thugs": {
		"name": "Local Thugs",
		"short": "The alley crews",
		"art": "res://assets/ui/factions/local_thugs.png",
		"color": Color(0.85, 0.22, 0.18),
		"start": -90,
		"turf": "The back alleys, service corridors and back lane behind the shops",
		"about": "Freelancers who don't pay the Kings and don't answer to anybody. They wait round corners in the service alleys of the Heights and jump whoever comes through for their boots, their scrap and whatever's in their pockets. Less a gang than a bad habit.",
		"sways": "Nothing gets you on their good side quickly. Standing up to them in a fight earns a grudging respect; running to the Kings about them earns a knife.",
		"views": {
			"despised": {
				"quote": "Boots off. Then the rest. Then we'll see.",
				"text": "To the alley crews you're fresh meat in good boots, and you've already been marked. They'll come at you on sight, from round corners and out of doorways, and they won't stop to talk.",
			},
			"hostile": {
				"quote": "Back again? Bold.",
				"text": "They still want what you're carrying, but they've learnt you hit back. They'll pick their moment now, two of them if they can, and they won't follow you far.",
			},
			"neutral": {
				"quote": "Keep walking, and we won't.",
				"text": "You're not a mark any more, just another face in the back lanes. They'll let you pass, as long as you don't look at them too long or ask what's in the sack.",
			},
			"friendly": {
				"quote": "Not that way. Take the long way round tonight.",
				"text": "They know you're handy and you keep your mouth shut around the Kings. Now and then there's a mark on the alley wall where a corridor's being watched.",
			},
			"trusted": {
				"quote": "Three ways, same as always.",
				"text": "You're one of the crew now. You know which doors are rigged, who's got what coming, and where the take gets split.",
			},
		},
	},
}

## Textures by faction id, loaded on first use.
static var _art := {}


static func tier_index(standing: int) -> int:
	var index := 0
	for i in TIERS.size():
		if standing >= int(TIERS[i]["from"]):
			index = i
	return index


static func tier(standing: int) -> Dictionary:
	return TIERS[tier_index(standing)]


## How a faction sees someone at this standing: {"quote", "text"}.
static func view(id: String, standing: int) -> Dictionary:
	return DEFS[id]["views"][tier(standing)["view"]]


static func art(id: String) -> Texture2D:
	if not _art.has(id):
		_art[id] = load(DEFS[id]["art"]) as Texture2D
	return _art[id]
