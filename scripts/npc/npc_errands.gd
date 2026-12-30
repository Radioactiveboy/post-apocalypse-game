class_name NpcErrands
extends RefCounted
## What townsfolk go out and do on their daily rounds (NpcDay says who and
## when, NpcRoutine does the walking): a bowl of noodles at Ozzo's, selling
## what they've found or buying odds and ends at Grue's, something from the
## Ration-Mat in his lobby, cells and fuses at Arata Denki, a hot bun
## at Fuku-Man, a box of rounds at RuneTech, something wet at Nigori Mizu,
## a tray of balls at Tengoku, today's news at the Kawaraban, a minute with
## somebody in the Hall of Names, a word with the lift works' door, a form at the Residents' Association, a mask at Men-ya, a drawer at Crake's Sleep Pods.
##
## The goods are real: what they sell turns up in the trader's stock for the
## player to buy, and what they buy comes out of it (Traders), within limits,
## so nobody strips a shop bare or buys the last of anything. The same goes
## for the Ration-Mat's coils.
##
## Each errand:
##   "task"    the spot they do it at (Marker3Ds in Townsfolk.SPOT_GROUP)
##   "place"   the trader whose ShopHours it keeps, if it shuts for curfew
##   "keeper"  npc_id of who serves them, if anyone
##   "trader", "sell" / "buy"  item ids to pick from, one a visit
##   "vend"    item ids to pick from in the machine
##   "bring", "take"  what's in their hand on the way there, and after
##             (NpcCarry.KINDS)
##   "ask"     what they say at the counter
##   "reply"   what the keeper says; left out, it's one of the trader's own
##             lines ("bought" or "sold")
##   "bed"     true for a pod: once they've paid they go and lie down
const DEFS := {
	"noodles": {
		"task": "eat", "place": "ozzo", "keeper": "ozzo", "trader": "ozzo", "buy": ["noodle_bowl"],
		"ask": ["Bowl of the usual, Ozzo.", "One bowl. Extra broth.", "Noodles. Don't tell me what's in them.", "Same as yesterday. Better than yesterday, if you can."],
	},
	"sell_scrap": {
		"task": "eat", "place": "ozzo", "keeper": "ozzo", "trader": "ozzo", "sell": ["scrap"], "bring": "sack",
		"ask": ["Bit of scrap for you, Ozzo. Knock it off a bowl?", "Copper, mostly. What's it worth?", "Found this down the shaft. Any use?"],
	},
	"sell_finds": {
		"task": "pawn_counter", "place": "pawnbroker", "keeper": "grue", "trader": "pawnbroker",
		"sell": ["brass_lighter", "canned_food", "lockpick", "data_slate", "bandage_roll"], "bring": "sack",
		"ask": ["What'll you give me for this?", "It was my uncle's. How much?", "Don't ask where I got it.", "Come on, Grue, it's worth twice that."],
	},
	"buy_supplies": {
		"task": "pawn_counter", "place": "pawnbroker", "keeper": "grue", "trader": "pawnbroker",
		"buy": ["bandage_roll", "canned_food", "brass_lighter", "lockpick"], "take": "bag",
		"ask": ["How much for that one? No, behind you.", "That can't be the price.", "I'll take it. Bag it up.", "You had one of these last week. Cheaper."],
	},
	"buy_parts": {
		"task": "electrics_counter", "place": "electrics", "keeper": "arata", "trader": "electrics",
		"buy": ["batteries", "fuse_pack", "copper_coil"], "take": "bag",
		"ask": ["Two cells. Not the ones that leak.", "Same fuse as last time. It went again.", "Have you got one of these, but working?", "It hums. Should it hum?"],
	},
	"buy_rounds": {
		"task": "rune_counter", "place": "runetech", "keeper": "magnus", "trader": "runetech",
		"buy": ["pistol_rounds", "shotgun_shells"], "take": "bag",
		"ask": ["Box of nines. The ones that go off.", "It's for rats.", "Do you do gift wrap?", "Last lot jammed. Same again."],
	},
	"mending": {
		"task": "tailor_counter", "place": "tailor", "keeper": "orie", "trader": "tailor",
		"buy": ["patched_trousers", "work_gloves", "straw_hat"], "take": "bag",
		"ask": ["Can you take these in? Again?", "Is it ready? It's my good one.", "Same as this, but without the hole.", "Don't you get lonely in there, Orie?"],
	},
	"buy_water": {
		"task": "water_counter", "place": "water", "keeper": "shimizu", "trader": "water",
		"buy": ["recycled_water", "siphoned_water"], "take": "bag",
		"ask": ["One cloudy. Not from the bottom.", "Two Kin for the siphoned? It was free when it was Morami's.", "Is that an eel?", "Same as yesterday. No, not that one."],
	},
	"buy_buns": {
		"task": "buns_counter", "place": "buns", "keeper": "fukuda", "trader": "buns",
		"buy": ["steamed_bun", "steamed_bun", "rice_ball", "grilled_skewer", "barley_tea"], "take": "bag",
		"ask": ["Two buns. Lucky ones.", "What's the surprise today?", "One of those. No, the fat one.", "Rice ball, Haru. I'm late for shift."],
	},
	"ask_lifts": {
		"task": "lift_notice",
		"ask": ["Still says under adjustment.", "Hello? Is it today?", "Nineteen years I've been going to be fifteen minutes late.", "I can hear something in there. Somebody's humming."],
	},
	"permit": {
		"task": "residents_counter", "place": "residents", "keeper": "hanada", "take": "bag",
		"ask": ["It's about the bulb on the stairs.", "I've come about the letter. No, the other letter.", "Is there a form for that?", "They've turned the water off again. Can you write to somebody?", "I'd like to complain about my last complaint."],
		"reply": ["I'll make a note of it, dear.", "There's a form. There's always a form.", "Oh, I know. I know. Sign here.", "Write to them? I'll write to them twice."],
	},
	"buy_mask": {
		"task": "mask_counter", "place": "masks", "keeper": "kure", "trader": "masks",
		"buy": ["blank_mask", "fox_mask"], "take": "bag",
		"ask": ["It's for a party. There isn't a party.", "New filter in the old one, please. It whistles.", "Has that one always been there?", "Something my landlord won't know me in."],
	},
	"buy_basics": {
		"task": "dagmart_counter", "place": "dagmart", "keeper": "minato", "trader": "dagmart",
		"buy": ["dag_bento", "mystery_rice", "water", "kaff_can", "batteries"], "take": "bag",
		"ask": ["Bento. Whichever's nearest warm.", "Are you still here?", "Just the cells. No, I haven't got a points card.", "What's in the mystery one? No, don't tell me."],
	},
	# At the Sumi-ba. Nobody's ever sure enough.
	"see_flash": {
		"task": "tattoo_counter", "place": "sumi_ba", "keeper": "sumire",
		"ask": ["Still thinking about the carp.", "How long would the dragon take? Still?", "My cousin says it doesn't hurt.", "Do you do small ones?", "Is that one new?"],
		"reply": ["Think slower.", "Look with your eyes.", "Come back when you've stopped asking.", "No small ones. No names.", "Your cousin cried."],
	},
	# Nobody's paying: a bit of something for the squatters' pot (RationDepot).
	"feed_pot": {
		"task": "depot_pot", "place": "depot", "bring": "bag",
		"ask": ["Half a loaf, Fumi. Don't ask whose half.", "Turnips. Or something that thinks it's a turnip.", "For the pot. No, I've eaten. Sort of.", "Is it soup again? Good."],
	},
	"buy_news": {
		"task": "news_counter", "place": "news", "keeper": "fude",
		"ask": ["Put today's on this. Is there a cat in it?", "Fill her up. What happened with the ferryman?", "Am I in it?", "It's gone dark again. I did hit it.", "Can you take the newsreel off? No? No."],
		"reply": ["There. Don't sit on it.", "It's on. Page two's the good one. I say that every day.", "Two Kin. Cheaper than finding out for yourself.", "Mind the glass. That crack's older than you."],
	},
	"snack": {
		"task": "vend", "place": "pawnbroker", "vend": ["ration_bar", "kaff_can", "water"], "take": "bag",
		"ask": ["Come on, drop...", "B2. Always B2.", "Don't you dare jam."],
	},
	"look_for_name": {
		"task": "unclaimed",
		"ask": ["They said ninety days. It's only been eighty.", "He had a watch. It might be in one of these.", "It's not alphabetical. It's not anything.", "Third time I've been through this row.", "Just the boots. I'd settle for the boots."],
	},
	"pay_respects": {
		"task": "pay_respects", "keeper": "sogabe",
		"ask": ["Is he still on the top row? He liked a view.", "Only passing. I thought I'd say hello.", "I've got two Kin toward keeping her on.", "You've spelt her right. Nobody ever did."],
		"reply": ["Second row. Mind the cables.", "Take your time. They do.", "That's kind. They heard you.", "Go on up. It's a quiet night."],
	},
	"pachinko": {
		"task": "pachinko_play",
		"ask": ["One tray. Then home.", "Come on, come on, down the left...", "It's my lucky one, this. They're all my lucky one.", "It nearly went! Did you see that?"],
	},
	"pod": {
		"task": "pod_desk", "keeper": "crake", "bed": true,
		"ask": ["One sleep. Somewhere near the bottom.", "Same drawer as last night, if it's going.", "Ten Kin. Count it.", "Just wake me for first shift."],
		"reply": ["Boots off. Lamp's on the front.", "In you get. Mind your head.", "Ta. Sleep tight, there isn't any other way in there."],
		"full": ["Every drawer's got somebody in it. Sorry."],
	},
}

## Townsfolk don't buy the last of anything, nor sell a trader more than
## this many of one thing.
const LEAVE := 1
const MOST_STOCK := 5
## The Ration-Mat keeps this many in each coil for the player.
const LEAVE_IN_COIL := 2
## No setting off to a shop that shuts for curfew later than this.
const LAST_ORDERS := 21.0


static func def(id: String) -> Dictionary:
	return DEFS.get(id, {})


## True if the place is open, with time to get there and be served.
static func is_open(tree: SceneTree, id: String) -> bool:
	var place: String = def(id).get("place", "")
	if place == "":
		return true
	var clock := HiveClock.find(tree)
	if clock and (clock.curfew or clock.hour >= LAST_ORDERS):
		return false
	return ShopHours.is_trading(tree, place)


## Changes the goods over. `machine` is the vending machine at the spot, if
## that's where they are.
static func trade(id: String, machine: VendingMachine = null) -> void:
	var errand := def(id)
	if errand.has("vend") and machine:
		_vend(errand["vend"], machine)
		return
	var trader: String = errand.get("trader", "")
	if trader == "":
		return
	var stock := Traders.stock(trader)
	var goods: Array = (errand.get("sell", errand.get("buy", [])) as Array).duplicate()
	goods.shuffle()
	for item: String in goods:
		var have := int(stock.get(item, 0))
		if errand.has("sell") and have >= 0 and have < MOST_STOCK:
			stock[item] = have + 1
			return
		if errand.has("buy") and (have < 0 or have > LEAVE):
			if have > 0:
				stock[item] = have - 1
			return


static func _vend(items: Array, machine: VendingMachine) -> void:
	var coils := machine.coils.filter(func(coil: Dictionary) -> bool:
		return coil["id"] in items and int(coil["count"]) > LEAVE_IN_COIL and coil["code"] != machine.jammed)
	if not coils.is_empty():
		var coil: Dictionary = coils.pick_random()
		coil["count"] = int(coil["count"]) - 1


## What the keeper says back.
static func reply(id: String) -> String:
	var errand := def(id)
	if errand.has("reply"):
		return (errand["reply"] as Array).pick_random()
	if errand.has("trader"):
		return Traders.line(errand["trader"], "sold" if errand.has("sell") else "bought")
	return ""
