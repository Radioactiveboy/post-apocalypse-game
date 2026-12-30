class_name ResidentsPermits
extends RefCounted
## The permits Kiku Hanada hands out over window 1 (Residents). They're all
## pages in one permit book (the "permit_book" item, which you get for going
## on the register): each one held is a DialogueState flag, so they save
## themselves, and the journal keeps a list.
##
## What they're good for:
##  - the register: needed for everything else, and for the job board;
##  - trading: the ground floor's shops pay a fifth more for what you sell
##    (Traders.sell_price());
##  - curfew: nothing at all;
##  - the Kings' toll: something to say to the men on the gate;
##  - the lift works: for whoever builds the lift's quest. Set
##    LIFT_WANTED when the player needs it and Hanada will offer it; it's
##    been granted once "permit_lift_works" is set.

const BOOK := "permit_book"
const REGISTERED := "residents_registered"
const LIFT_WANTED := "lift_permit_wanted"
## Flag -> what's written on the page, in the order they're listed.
const DEFS := {
	REGISTERED: {"kanji": "住民登録", "name": "Residency", "note": "On the register of Happy Heights."},
	"permit_trade": {"kanji": "商い許可", "name": "Trader's permit", "note": "To sell odds and ends on the ground floor. The shops there pay me a bit better for it."},
	"permit_curfew": {"kanji": "夜間通行", "name": "Curfew pass", "note": "To be out after ten. Not recognised by the wardens, the Kings, or the curfew."},
	"permit_toll": {"kanji": "通行税免除", "name": "Toll exemption", "note": "Says the Kings can't charge me for their stair. I'd like to be there when they read it."},
	"permit_lift_works": {"kanji": "昇降機工事", "name": "Lift plant permit", "note": "To enter the lift machine rooms and carry out works. Comes with a key on a bit of string."},
}
const TRADE_FLAG := "permit_trade"
## Whose shops honour a trader's permit, and how much more they pay.
const TRADE_SHOPS: Array[String] = ["ozzo", "pawnbroker", "electrics", "buns", "water", "runetech"]
const TRADE_BONUS := 1.2


## What Traders multiplies its price by when you're the one selling.
static func trade_bonus(trader: String) -> float:
	return TRADE_BONUS if trader in TRADE_SHOPS and DialogueState.has_flag(TRADE_FLAG) else 1.0


static func held() -> Array[String]:
	var flags: Array[String] = []
	for flag: String in DEFS:
		if DialogueState.has_flag(flag):
			flags.append(flag)
	return flags


## Stamps `flag` into the player's book, giving them one if it's their first.
static func grant(flag: String, player: Node) -> void:
	DialogueState.set_flag(flag)
	var inventory: Inventory = player.get("inventory")
	if inventory.count(BOOK) == 0:
		inventory.add(BOOK, 1)
	var lines := "A little green book with a sun on the cover. Every page has to be stamped by somebody who's allowed to have the stamp.\n"
	for page in held():
		lines += "\n%s. %s" % [DEFS[page]["name"], DEFS[page]["note"]]
	(player.get("journal") as Journal).write("permit_book", "Notes", "My permit book", lines, "Residents' Association")
	player.emit_signal("message", "Stamped in your permit book: %s" % String(DEFS[flag]["name"]).to_lower())
