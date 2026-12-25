class_name GachaSets
extends RefCounted
## Everything that comes out of the machines in the gacha alley (GachaAlley):
## six sets of six, one to a machine. GachaToys builds each thing by its id,
## GachaCollection keeps count of what you've got.
##
## A set: "title" and "kanji" on its machine, "tone" for its paint, "tune"
## the jingle it plays, "card" its window card in inserts.png, "blurb" what
## it says on it, and "items" in the order they stand in the cabinet.
## An item: "name", "rarity" (RARITY) and "text".

## How many tickets each has in the drum: the rare one is about 1 in 19.
const RARITY := {
	"common": {"tickets": 4, "stars": 1, "label": "COMMON", "color": Color(0.8, 0.84, 0.86)},
	"uncommon": {"tickets": 3, "stars": 2, "label": "UNCOMMON", "color": Color(0.45, 0.9, 1.0)},
	"rare": {"tickets": 1, "stars": 3, "label": "RARE", "color": Color(1.0, 0.78, 0.3)},
}

const SETS := {
	"folk_1": {
		"title": "Heights Folk, vol. 1", "kanji": "住人 其の一", "tone": Color(0.86, 0.5, 0.06), "tune": 1, "card": 0,
		"blurb": "Your neighbours, but small, and they can't ask you for anything.",
		"items": {
			"ozzo": {"name": "Ozzo", "rarity": "common", "text": "Noodles sculpted separately and glued in by hand. More care than goes into the real bowl."},
			"grue": {"name": "Silas Grue", "rarity": "common", "text": "The coin doesn't come out of his hand. People have tried. It's very lifelike."},
			"crake": {"name": "Wendel Crake", "rarity": "common", "text": "Comes with a pillow. Lie him in a drawer and he's happy."},
			"arata": {"name": "Jiro Arata", "rarity": "uncommon", "text": "The bulb's painted on. He has written to the makers about it, twice."},
			"fukuda": {"name": "Haru Fukuda", "rarity": "uncommon", "text": "The bun lifts off. Under it is a smaller bun."},
			"shimizu": {"name": "Genzo Shimizu", "rarity": "rare", "text": "Hold the bottle up to the light and something in it turns over. That's either a printing fault or love."},
		},
	},
	"folk_2": {
		"title": "Heights Folk, vol. 2", "kanji": "住人 其の二", "tone": Color(0.07, 0.42, 0.45), "tune": 2, "card": 1,
		"blurb": "More neighbours. Nobody asked them either.",
		"items": {
			"pip": {"name": "Pip", "rarity": "common", "text": "The real one has four Grues and not one of these, and says it's a conspiracy."},
			"dunmore": {"name": "Dunmore", "rarity": "common", "text": "Spanner included. It's the only one in the Heights that's where he left it."},
			"magnus": {"name": "Magnus Thole", "rarity": "common", "text": "Adequately painted. Not to scale. RuneTech accepts no liability for this figure."},
			"aske": {"name": "Brother Aske", "rarity": "uncommon", "text": "He carries a very small Tree. He's asked that nobody pray to it, and then stood looking at it for a while."},
			"goro": {"name": "Goro", "rarity": "uncommon", "text": "Polishing the same glass since the mould was cut. The licence isn't included, so don't put him near a drink."},
			"rook": {"name": "Rook", "rarity": "rare", "text": "Rare because the Kings bought most of them. They keep them on a shelf in the gym. Nobody is to mention it."},
		},
	},
	"vermin": {
		"title": "Friends from the Drain", "kanji": "下水の仲間", "tone": Color(0.24, 0.45, 0.13), "tune": 3, "card": 2,
		"blurb": "All the joy of the pipes and only some of the smell.",
		"items": {
			"rat": {"name": "Sub-Rat", "rarity": "common", "text": "One fortieth life size. The teeth are to scale with something else."},
			"roach": {"name": "Sump Roach", "rarity": "common", "text": "Falls on its feet whichever way you drop it. So do the real ones, from Floor 48."},
			"mushroom": {"name": "Drain Mushroom", "rarity": "common", "text": "DO NOT EAT is stamped on the base in four languages. Somebody's bitten this one already."},
			"pigeon": {"name": "Shaft Pigeon", "rarity": "uncommon", "text": "Nobody's seen a live one below Floor 30. This one looks as if it's heard that too."},
			"eel": {"name": "Unagi", "rarity": "uncommon", "text": "The eel from tank two at Nigori Mizu, by popular demand. The demand was Shimizu's."},
			"rat_king": {"name": "Sub-Rat, crowned", "rarity": "rare", "text": "Somebody at the factory has opinions about who really runs the lower floors."},
		},
	},
	"badges": {
		"title": "Badges of the Block", "kanji": "街のバッジ", "tone": Color(0.68, 0.12, 0.26), "tune": 4, "card": 3,
		"blurb": "Show your colours. Think first about where.",
		"items": {
			"badge_dagbore": {"name": "Dagbore bull", "rarity": "common", "text": "Free to employees, it says, and then, smaller, that it comes out of your first week."},
			"badge_heights": {"name": "Happy Heights sun", "rarity": "common", "text": "The Residents' Association handed these out to every new tenant, back when there were new tenants."},
			"badge_kings": {"name": "Kings' crown", "rarity": "uncommon", "text": "Wear it and Kings will ask who said you could. Don't wear it and it's just a nice crown."},
			"badge_baseline": {"name": "Baseline mark", "rarity": "common", "text": "0.00 m, exactly. Pin it anywhere else and it's wrong."},
			"badge_rune": {"name": "RuneTech R", "rarity": "uncommon", "text": "Forty thousand Kin of design work, for one Kin. Finally, an affordable price."},
			"badge_morami": {"name": "Morami camellia", "rarity": "rare", "text": "Real enamel. Morami say they never licensed it, and would like to know who has one."},
		},
	},
	"cards": {
		"title": "Famous Views of I-22", "kanji": "名所絵札", "tone": Color(0.13, 0.2, 0.52), "tune": 5, "card": 4,
		"blurb": "Woodblock prints of places you'll mostly regret going.",
		"items": {
			"card_tree": {"name": "The Tree by Night", "rarity": "common", "text": "First of the views. The artist sat by the fountain for a month, and says it only flickered when he looked away."},
			"card_shaft": {"name": "The Long Way Down", "rarity": "common", "text": "Three hands in a cage, somewhere above Deep Shaft 7. Nobody's drawn the fourth."},
			"card_carrier": {"name": "Carrier at Dusk", "rarity": "common", "text": "Six wheels, forty hands and one window. The sun's an artistic liberty."},
			"card_ship": {"name": "Patrol Overhead", "rarity": "uncommon", "text": "The light's looking for somebody. The print doesn't say who. That's what makes it popular."},
			"card_pour": {"name": "The First Pour", "rarity": "uncommon", "text": "Printed with real slag in the orange. Keep away from the mouth, and from the other cards."},
			"card_door": {"name": "The Red Door", "rarity": "rare", "text": "No place name on the back, only a number with a lot of noughts in it. The printers say they never cut this block."},
		},
	},
	"charms": {
		"title": "Pocket Blessings", "kanji": "お守り", "tone": Color(0.66, 0.07, 0.05), "tune": 6, "card": 5,
		"blurb": "Good fortune, one Kin. Fortune not guaranteed. Neither is good.",
		"items": {
			"daruma": {"name": "Daruma", "rarity": "common", "text": "Paint in one eye when you make a wish and the other when it comes true. They're all sold with one done."},
			"rain_doll": {"name": "Rain doll", "rarity": "common", "text": "Hang it up and it'll stay dry tomorrow. Unbeaten record: it's never once rained indoors."},
			"bun": {"name": "Lucky bun", "rarity": "common", "text": "One in a hundred of Fukuda's is lucky. This is that one, in resin, so that nobody eats it again."},
			"lantern": {"name": "Paper lantern", "rarity": "uncommon", "text": "Off the front of the Baseline, but smaller, and it's never been thrown at anyone."},
			"omamori": {"name": "Charm pouch", "rarity": "uncommon", "text": "You mustn't open it, or the blessing gets out. Inside there's a slip that says YOU OPENED IT."},
			"cat": {"name": "Beckoning cat", "rarity": "rare", "text": "Left paw for customers, right paw for money. This one's waving at somebody behind you."},
		},
	},
}


static func ids() -> Array:
	return SETS.keys()


## Which set an item belongs to, or "".
static func set_of(item: String) -> String:
	for id: String in SETS:
		if (SETS[id]["items"] as Dictionary).has(item):
			return id
	return ""


static func items(set_id: String) -> Array:
	return (SETS[set_id]["items"] as Dictionary).keys()


static func item(id: String) -> Dictionary:
	var owner := set_of(id)
	return SETS[owner]["items"][id] if owner != "" else {}


static func rarity(id: String) -> Dictionary:
	return RARITY[item(id)["rarity"]]


## One out of the drum.
static func draw(set_id: String) -> String:
	var drum: Array[String] = []
	for id: String in items(set_id):
		for i in int(rarity(id)["tickets"]):
			drum.append(id)
	return drum.pick_random()
