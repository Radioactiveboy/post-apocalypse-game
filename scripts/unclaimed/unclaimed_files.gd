class_name UnclaimedFiles
extends RefCounted
## The dead on file at Dagbore's Unclaimed Effects (UnclaimedOffice): six
## hands from six sites, and the six things each had on them. The office sells
## it off a tin at a time, by site, unsorted; UnclaimedLedger keeps what you've
## had. UnclaimedThings builds each thing by its id.
##
## A hand: "name", "site" (what's stencilled on that dispenser) and "kanji",
## "number" on the file, "status" as Dagbore has it, "tone" for the paint on
## their site's tins, "story" once you've got all of it, and "items" in the
## order they stand on the rack (UnclaimedRack).
## A thing: "name", "rarity" (RARITY) and "text".
##
## About two tins in five hold only what Dagbore issued to everybody (ISSUE).

const RARITY := {
	"common": {"tickets": 4, "label": "LISTED"},
	"uncommon": {"tickets": 3, "label": "NOT LISTED"},
	"rare": {"tickets": 1, "label": "HIDDEN IN THE LINING"},
}
const ISSUE_CHANCE := 0.4

const HANDS := {
	"krail": {
		"name": "Edda Krail", "site": "Deep Shaft 7", "kanji": "第七縦坑", "number": "38-17",
		"status": "Roof fall, Crew 38. Recovered. Debt outstanding.", "tone": Color(0.42, 0.24, 0.08),
		"story": "Thirty-six of Crew 38 came up, and she was one of the four who didn't. She was a long way from where she'd been told to dig, and she'd been digging up.",
		"items": {
			"lamp_tag": {"name": "Lamp tag 38-17", "rarity": "common", "text": "It goes on the hook when you go down and comes off when you come up. Somebody else took this one off."},
			"cap_lamp": {"name": "Cap lamp", "rarity": "common", "text": "The glass is cracked, but it still lights. It was on when they got to her. That's how they got to her."},
			"chalk": {"name": "Stub of chalk", "rarity": "common", "text": "Worn flat on one side from writing on rock. Always the same short line, by the look of it. An arrow, maybe."},
			"harmonica": {"name": "Harmonica", "rarity": "uncommon", "text": "Two reeds gone. She'd learnt to play round them."},
			"rope_end": {"name": "Rope end", "rarity": "uncommon", "text": "Six feet of good line with a climber's knot in it. Shaft hands ride the cage. They aren't issued rope."},
			"letter": {"name": "Folded note", "rarity": "rare", "text": "\"AIR IN THE OLD DRIVE. TELL DOV.\" The fold's never been opened, so nobody told him. Not from this, anyway."},
		},
	},
	"vey": {
		"name": "Tomas Vey", "site": "Foundry 9", "kanji": "第九鋳造所", "number": "09-203",
		"status": "Deceased on shift. Heat 2 completed.", "tone": Color(0.27, 0.085, 0.04),
		"story": "They stopped Number Two line for eleven minutes. The castings from that heat went into a lift, and passed.",
		"items": {
			"glove": {"name": "Ladle glove", "rarity": "common", "text": "The left. The fingers have set the way he held things."},
			"goggles": {"name": "Skimmer's goggles", "rarity": "common", "text": "One lens is spotted with iron. He'd been told to change it, and there's a chit to say he'd be charged."},
			"flask": {"name": "Tin flask", "rarity": "common", "text": "Barley tea, mostly. It's salted. That's for the heat."},
			"brass_bull": {"name": "Pocket bull", "rarity": "uncommon", "text": "A copy of the one by the foundry door. It's rubbed so smooth that it hasn't got a face."},
			"slag_bead": {"name": "Slag on a wire", "rarity": "uncommon", "text": "Green glass, off the top of a pour. There's a hole through it. He was making a necklace, and this is as far as he got."},
			"ring": {"name": "Cast ring", "rarity": "rare", "text": "Poured from the last inch of a ladle, filed by hand, never worn. There's a woman's name inside. It isn't on his next of kin form."},
		},
	},
	"renn": {
		"name": "Bartho Renn", "site": "Haulage", "kanji": "輸送課", "number": "H-0066",
		"status": "Found in cab, engine running. Natural causes.", "tone": Color(0.33, 0.29, 0.12),
		"story": "Twenty-six years on the cargo spine, there and back, and four million kilometres. He was never more than ninety from this counter.",
		"items": {
			"permit": {"name": "Carrier permit", "rarity": "common", "text": "Stamped every year for twenty-six years. It's the same photograph. They never asked him for another."},
			"gear_knob": {"name": "Gear knob", "rarity": "common", "text": "He took it with him from cab to cab. There's a moth in the resin. Nobody could tell you what it is."},
			"cab_keys": {"name": "Nine keys", "rarity": "common", "text": "Eight for carriers that have been scrapped. The ninth doesn't fit a carrier."},
			"route_map": {"name": "Route map", "rarity": "uncommon", "text": "One road, drawn over so often that it's gone through the paper. He's pencilled in a turning that isn't there."},
			"lead_saint": {"name": "Dashboard Justicar", "rarity": "uncommon", "text": "Lead, painted once. You turn it to face the windscreen, so it doesn't see what you're carrying."},
			"postcard": {"name": "Postcard", "rarity": "rare", "text": "Blue at the top and blue at the bottom, with a line between. On the back, in his writing: ask somebody what this is."},
		},
	},
	"nishida": {
		"name": "Kiyo Nishida", "site": "Slag Reclamation", "kanji": "鉱滓回収", "number": "SR-1180",
		"status": "Aged out. Lungs.", "tone": Color(0.17, 0.25, 0.16),
		"story": "Fifty-one years picking over other people's waste. She sent the money up to a flat on nineteen. Somebody else has been living in it since year six.",
		"items": {
			"respirator": {"name": "Respirator", "rarity": "common", "text": "The filter's stamped GOOD FOR 30 DAYS. She's scratched a mark for each one. They go all the way round, twice."},
			"magnet": {"name": "Magnet on a string", "rarity": "common", "text": "For the ferrous. It still pulls. It's got a tooth of somebody's comb on it."},
			"enamel_mug": {"name": "Enamel mug", "rarity": "common", "text": "Chipped to the iron at the lip, on the side she drank from."},
			"claw": {"name": "Picker's claw", "rarity": "uncommon", "text": "Three tines, rebound in wire. She'd worn the handle to fit, and then her hand changed."},
			"teeth": {"name": "Tobacco tin", "rarity": "uncommon", "text": "Four gold teeth in cotton. She'd have been docked for not handing them in. None of them are hers."},
			"teacup": {"name": "Porcelain cup", "rarity": "rare", "text": "Broken in five and mended with gold solder, out of the slag heap, over years. It's the cleanest thing in this room."},
		},
	},
	"stack": {
		"name": "Lorne Stack", "site": "Site Watch", "kanji": "警備課", "number": "W-0419",
		"status": "Killed by persons unknown. Inquiry closed same day.", "tone": Color(0.12, 0.17, 0.26),
		"story": "He wrote down everything he was told not to, and then where he'd be that night. The inquiry took four hours, with lunch.",
		"items": {
			"truncheon": {"name": "Truncheon", "rarity": "common", "text": "Eleven notches. Site Watch say that's decoration. It's been cleaned, but not well."},
			"whistle": {"name": "Whistle", "rarity": "common", "text": "Bitten nearly flat. He'd had it in his teeth."},
			"watch_badge": {"name": "Site Watch badge", "rarity": "common", "text": "The bull, in brass. The pin's been bent straight, as if it was pulled off through the cloth."},
			"marked_card": {"name": "Marked card", "rarity": "uncommon", "text": "One of the horns on the back is a hair too long. He'd have won a lot, or known who was."},
			"notebook": {"name": "Watch book", "rarity": "uncommon", "text": "Times, doors, initials. The last four pages have been cut out with a razor. You can feel the writing through on the fifth."},
			"round": {"name": "One round", "rarity": "rare", "text": "Unfired. His name's scratched on the case, neatly, and spelt right. Somebody gave him this."},
		},
	},
	"dray": {
		"name": "Anselm Dray", "site": "Hab Lifts", "kanji": "昇降機係", "number": "L-0007",
		"status": "Fell. Own fault.", "tone": Color(0.28, 0.28, 0.27),
		"story": "He kept six lifts running on parts for two. Nobody was taken on in his place. That was the winter the lifts stopped.",
		"items": {
			"spanner": {"name": "Spanner", "rarity": "common", "text": "Nineteen millimetre. It's the only size anything in the shaft still is. He'd seen to that."},
			"grease_tin": {"name": "Grease tin", "rarity": "common", "text": "Bought out of his own packet. So was the tin before it. He kept the slips in case anybody ever asked."},
			"lift_button": {"name": "Lift button, 15", "rarity": "common", "text": "Worn through to the brass. It's the most pressed floor in the block, and somebody's thumb went a bit to the left."},
			"bell": {"name": "Car bell", "rarity": "uncommon", "text": "Off car four. It used to ring at every floor. People on the galleries set their clocks by it."},
			"photograph": {"name": "Photograph", "rarity": "uncommon", "text": "A child at a hab window with a hand up. You can't tell if it's waving or pushing at the glass."},
			"shoe": {"name": "Child's shoe", "rarity": "rare", "text": "Wrapped in his work shirt. He went down the shaft after something. It says so nowhere on the form."},
		},
	},
}

## What everybody was given and nobody wants. Five make a set of issue, which
## the returns hopper will take.
const ISSUE := {
	"spoon": {"name": "Issue spoon", "text": "Stamped DAGBORE. They'd have been charged for losing it."},
	"buttons": {"name": "Coat buttons", "text": "Three, with a bull on each. The coat was wanted for somebody else."},
	"bootlace": {"name": "Bootlace", "text": "One. The boots were wanted too."},
	"mess_token": {"name": "Mess token", "text": "Good for one hot meal, on a shift that's finished."},
}


static func ids() -> Array:
	return HANDS.keys()


## Whose it was, or "" for issue and anything that isn't on file.
static func hand_of(item: String) -> String:
	for id: String in HANDS:
		if (HANDS[id]["items"] as Dictionary).has(item):
			return id
	return ""


static func items(hand: String) -> Array:
	return (HANDS[hand]["items"] as Dictionary).keys()


static func item(id: String) -> Dictionary:
	if ISSUE.has(id):
		return ISSUE[id]
	var hand := hand_of(id)
	return HANDS[hand]["items"][id] if hand != "" else {}


## How it's put down on the slip.
static func listing(id: String) -> String:
	return "ISSUE" if ISSUE.has(id) else RARITY[item(id)["rarity"]]["label"]
