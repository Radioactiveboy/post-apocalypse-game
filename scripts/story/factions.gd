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

## The groups factions are sorted into, in the order the Reputation page's
## filter shows them. Each faction's "group" is one of these.
const GROUPS: Array[String] = ["Residents", "Gangers", "Corpos"]

## Display order on the Reputation page.
const ORDER: Array[String] = ["heights_dwellers", "kronos_kings", "jakobs_boyz", "local_thugs", "dagbore_industries", "morami_corporation", "drax"]

## id -> what the page shows. "group" is one of GROUPS. "start" is the
## standing a new game begins at.
## "views" holds how they see the survivor, keyed by each tier's "view": a
## line of what's said about you and a description of how they treat you.
const DEFS := {
	"heights_dwellers": {
		"group": "Residents",
		"name": "Happy Heights Dwellers",
		"short": "The Dwellers",
		"art": "res://assets/ui/factions/heights_dwellers.png",
		"color": Color(0.36, 0.72, 0.7),
		"start": 0,
		"turf": "The hab floors, galleries and atrium of Happy Heights",
		"about": "The ordinary people of the Heights: hab families, stall keepers, shaft workers' widows and old-timers who remember when the lifts stopped at every floor. No guns and no gym, just a residents' association that still meets, each other, and long memories.",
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
		"group": "Gangers",
		"name": "Kronos Kings",
		"short": "The Kings",
		"art": "res://assets/ui/factions/kronos_kings.png",
		"color": Color(0.95, 0.62, 0.22),
		"start": 0,
		"turf": "Happy Heights from the ground floor up to floor 2, run from the King's Court, an old distillery on floor 2. Floor 3 is being fought over, room by room",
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
	"jakobs_boyz": {
		"group": "Gangers",
		"name": "Jakob's Boyz",
		"short": "The Boyz",
		"art": "res://assets/ui/factions/jakobs_boyz.png",
		"color": Color(0.24, 0.66, 0.54),
		"start": 0,
		"turf": "The north and west of floor 3, and the stair above it. The rest of floor 4, and whoever was on it, is shut behind a welded door",
		"about": "They were Mechanicators, who ran the block's heat, light and water from the plant deck on floor 4 until the wages stopped. They asked the residents' committee to pay them, and it ended in gunfights that left most of the committee dead and Jakob, in black boiler plate, in charge. A few weeks later something got into the air on floor 4. Jakob took a handful of them down to floor 3 to beg for help, and ran into the Kronos Kings, who were high and heard shouting. They've been fighting ever since. Their mark is a masked skull under a saw blade, and they stencil it on everything, people included.",
		"sways": "They respect noise, spare rounds and anybody who's put a King on his back. They've time for a good tool, too. Shooting at them, letting their prisoner go or saying what's behind that door out loud will get you shot at, more or less in your direction.",
		"views": {
			"despised": {
				"quote": "That one! THAT one! Use the good ones!",
				"text": "They've got your outline chalked on the workshop wall and they've been practising on it. The Boyz will open up the moment they see you, and somebody's been promised the good gun if they hit.",
			},
			"hostile": {
				"quote": "Bang. That's a warning. Next one's got a bullet in.",
				"text": "There's a tag on you now, and it says OUT OF ORDER. They'll start shooting on sight, and at that range even their guns get lucky.",
			},
			"neutral": {
				"quote": "You a King? You don't look like a King. Stand over there where I can hit you.",
				"text": "You're not big enough to be a King, which is all that's keeping you alive. Walk slowly, keep your hands out, and don't stand between them and the south side.",
			},
			"friendly": {
				"quote": "Oi, masks up. That one's all right.",
				"text": "They shout before you come round a corner, and most of them put the guns down while you talk. Somebody's offered to make you one. You've counted their fingers and said you'll think about it.",
			},
			"trusted": {
				"quote": "Jakob's had a mask made for you. Don't breathe in it yet.",
				"text": "You eat at the committee's table with your boots on it. They'd follow you down that stair to two tomorrow, which is a good reason not to say so out loud.",
			},
		},
	},
	"local_thugs": {
		"group": "Gangers",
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
	"dagbore_industries": {
		"group": "Corpos",
		"name": "Dagbore Industries",
		"short": "Dagbore",
		"art": "res://assets/ui/factions/dagbore_industries.png",
		"color": Color(0.86, 0.56, 0.28),
		"start": 0,
		"turf": "The deep shafts and foundries of Sector 14, the hab blocks it built, and its reopened Employment Centre on the Heights' west concourse",
		"about": "The industrial giant that digs the deep shafts, runs the foundries and built the Heights to house its workers. Where Krylaton is the prize, Dagbore is the machine that grinds it out of the ground. Its badge is a bronze bull's head on a cogged wheel; its motto, \"The fire of industry waits for no man.\"",
		"sways": "Turn up, carry your labour card and hit your quota: every shift you finish counts, and the better they think of you, the better the kit their company outlet will sell you. Missed shifts, damaged company property and asking what happened to the last crew on Deep Shaft 7 all go on your record.",
		"views": {
			"despised": {
				"quote": "Hand flagged. Do not hire. Notify site watch on sight.",
				"text": "Your labour number has a red line through it. Every gate scanner on Dagbore property knows your face, the site watch have your description, and the company would sooner close a line than let you near it.",
			},
			"hostile": {
				"quote": "Your record has been reviewed. Window two will not be serving you.",
				"text": "You're on file as a problem. No shifts, no overtime, and if you're seen near company property the site watch will want to know why. Dagbore doesn't hold grudges. It holds records, which is worse.",
			},
			"neutral": {
				"quote": "You're in the correct queue. That already puts you ahead of most of our applicants.",
				"text": "To Dagbore you're a pair of hands and a labour number, the same as ten thousand others in the Sector. Turn up, work the shift, take your pay and don't ask about Shaft 7.",
			},
			"friendly": {
				"quote": "A reliable hand. We like reliable hands. We like them to stay attached.",
				"text": "Your record's clean and your quotas are met. Foremen put you on the better shifts, the clerks at the Employment Centre remember your name, and somebody upstairs has noticed you exist.",
			},
			"trusted": {
				"quote": "Dagbore looks after its own. Keep it that way.",
				"text": "You're company. A foreman's armband, a pass that opens the gates nobody else can, and a hab assignment with working water. The fire of industry waits for no man, but it will wait a little for you.",
			},
		},
	},
	"morami_corporation": {
		"group": "Corpos",
		"name": "Morami Corporation",
		"short": "Morami",
		"art": "res://assets/ui/factions/morami_corporation.png",
		"color": Color(0.3, 0.92, 0.72),
		"start": 0,
		"turf": "The inner city and the Imperial court; in the Heights, the pharmacy on the north concourse",
		"about": "Physicians to House Takahashi, whose medicine has kept the Emperor alive for generations. One of the wealthiest houses in the inner city and the closest to the throne. What reaches the outer hive is what falls off that table: tablets, serums and ten minutes under a Mora-Doc, sold from white porcelain shop fronts that are wiped clean every morning.",
		"sways": "Pay promptly, keep your hands visible and don't make a scene on the premises. Theft, damage to their property and taking too close an interest in the Takahashi Reserve will not be forgiven, and Morami has a very long life to remember it in.",
		"views": {
			"despised": {
				"quote": "The Emperor endures. You, we think, will not.",
				"text": "Morami has written you off. The pharmacy doors stay sealed when you approach, the ceiling turrets track you down the concourse, and somewhere in the inner city a file with your name on it has been closed.",
			},
			"hostile": {
				"quote": "Hands visible. Further than that, please.",
				"text": "You're noted as a risk. Warden Ito watches you from the moment you step on the concourse, prices go up when you're at the counter, and the Mora-Doc is, regrettably, fully booked.",
			},
			"neutral": {
				"quote": "Live long. Spend well.",
				"text": "You're a customer, which is to say a source of income and, now and then, of data. They're courteous, immaculate and quite uninterested in you beyond your ability to pay.",
			},
			"friendly": {
				"quote": "A valued patient. We have so enjoyed your results.",
				"text": "You're a good customer with an interesting body. Renji Seto greets you by name, small discounts appear, and the Mora-Doc seems to take a particular interest in how you're healing.",
			},
			"trusted": {
				"quote": "The Emperor endures. So, with our help, can you.",
				"text": "Morami considers you an asset worth keeping alive. Better serums than the shelves carry, a Mora-Doc that never makes you wait, and the faint, unsettling sense that they'd like to keep you for a very long time.",
			},
		},
	},
	"drax": {
		"group": "Corpos",
		"name": "Drax Industries",
		"short": "Drax",
		"art": "res://assets/ui/factions/drax.png",
		"color": Color(0.78, 0.96, 0.2),
		"start": -10,
		"turf": "Nowhere in the Heights they'd put in writing. They come and go by the transit gate, and they've been seen on floors nobody let them onto",
		"about": "A chemical weapons company, new to this end of the galaxy and in a hurry to be known. They sell guns to House Takahashi, which is the polite side of the business. The story goes that Drax looks at a Hiver and sees cattle, something to try the next one out on, and that people go into their labs for a day's pay and come out as a figure in a table. Their badge is a sealed cell with a leak in it. Their motto is \"Breathe easy. We've tested it.\"",
		"sways": "They're very fond of people who mind their own business and sell them back what they've dropped. Showing anybody their paperwork won't be forgiven, and nor will breaking a contractor. Contractors are expensive.",
		"views": {
			"despised": {
				"quote": "Recover the sample. Condition is not a concern.",
				"text": "There's a sheet with your picture on it and a box at the bottom, already ticked. Anybody in a white hood has been told what you're worth, and it's the same alive or otherwise.",
			},
			"hostile": {
				"quote": "This one talks. Do make a note.",
				"text": "You've cost them a customer, or a contractor, and they've worked out which hurt more. They're still smiling at you. It's a different smile.",
			},
			"neutral": {
				"quote": "And what do we weigh? Roughly?",
				"text": "You're livestock. Nobody at Drax wishes you any harm, in the way that nobody wishes harm to a tray of eggs. They'll be charming to you for exactly as long as it takes to write you down.",
			},
			"friendly": {
				"quote": "Friend! Under friends. It's a very short page.",
				"text": "You've been useful, and it's gone in the book. The contractors look past you now and not at you, and somebody's written DO NOT SAMPLE next to your name. In pencil.",
			},
			"trusted": {
				"quote": "You should see the labs. No, really. As a guest.",
				"text": "You're on the other side of the glass. They tell you which floor to stay off and on which night, and they never say why, and you've stopped asking. That's the part they like best about you.",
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


## Faction ids in `group`, in display order; every faction if `group` is "".
static func in_group(group: String) -> Array[String]:
	var ids: Array[String] = []
	for id in ORDER:
		if group == "" or DEFS[id]["group"] == group:
			ids.append(id)
	return ids
