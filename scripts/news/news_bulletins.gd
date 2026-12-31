class_name NewsBulletins
extends RefCounted
## What the Zone I-22 Administration has to say for itself, in the newsreel
## that plays on every television at the Kawaraban (NewsReel, NewsTv) and on
## the player's own tile (NewsReader). Whatever the Daily Tile leads with, the
## Administration has its own version of it, by the story's picture.
##
## Each is read aloud: assets/audio/news/reel/<id>.ogg, made from these words
## by tools/audio/news_reel.py. Run that again after changing any, and
## tools/news/fonts.py after new Japanese.

## Who reads it. Nobody's ever met him.
const PRESENTER := "NAKAMURA DAIKI"

const OPENING := {"id": "opening", "kanji": "官報", "head": "THE ADMINISTRATION SPEAKS", "say": "Good day, Zone I Twenty-Two. This is your Administration. Everything is in order."}
## Now and then, after that, he says who he is.
const HELLO := {"id": "hello", "kanji": "官報", "head": "YOUR DESIGNATED BROADCASTER", "say": "I am your Zone's designated broadcaster, Nakamura Daiki, bringing you everything you need to know, and nothing that you don't."}
const CLOSING := {"id": "closing", "kanji": "以上", "head": "THAT WAS THE TRUTH", "say": "That was the truth. Thank you for watching it. Do not look for more."}

## By the picture on the Tile's lead story.
const OFFICIAL := {
	"thief": {"kanji": "移転", "head": "PROPERTY MOVES FREELY", "say": "There was no theft in Happy Heights. Property changed hands without paperwork. The paperwork has been fined."},
	"bun": {"kanji": "食料", "head": "NUTRITION TARGETS MET", "say": "Residents have never eaten better. Residents who disagree have been counted twice, to be fair."},
	"water": {"kanji": "給水", "head": "WATER REMAINS WET", "say": "Water quality is excellent. The colour is a feature. Please do not hold it up to the light."},
	"gun": {"kanji": "静粛", "head": "LOUD NOISES EXPLAINED", "say": "The noise you heard was maintenance. The second noise was also maintenance. Maintenance is now over."},
	"fist": {"kanji": "健康", "head": "FITNESS ON THE RISE", "say": "Voluntary exercise between residents is up eleven per cent. The Administration applauds all who took part, and has their names."},
	"crown": {"kanji": "協力", "head": "COMMUNITY PARTNERS PRAISED", "say": "There are no gangs in Zone I Twenty-Two. There are community partners. They have asked us to say so."},
	"hand": {"kanji": "親切", "head": "KINDNESS DETECTED", "say": "An act of kindness was recorded on the concourse. It is being looked into."},
	"voice": {"kanji": "公認", "head": "APPROVED OPINIONS UPDATED", "say": "The list of approved opinions has been revised. Yours is no longer on it. A new one will be issued."},
	"lamp": {"kanji": "節電", "head": "DARKNESS: A GIFT", "say": "Scheduled darkness is provided free of charge. Residents who were not told of the schedule were not scheduled."},
	"shaft": {"kanji": "安全", "head": "SAFEST SHIFT ON RECORD", "say": "No accidents were reported at Deep Shaft Seven. Reports of accidents have been discontinued."},
	"foundry": {"kanji": "増産", "head": "OUTPUT UP AGAIN", "say": "Foundry Nine has passed its target. The target was moved to meet it, in a spirit of welcome."},
	"rat": {"kanji": "愛玩", "head": "NO RATS OF ANY SIZE", "say": "There are no rats beneath Happy Heights. Residents are reminded not to feed them."},
	"tower": {"kanji": "昇降", "head": "ALL LIFTS ARE IN PLACE", "say": "One hundred per cent of lifts are where we left them. Stairs remain available, in both directions."},
	"cat": {"kanji": "無許可", "head": "UNLICENSED CAT SOUGHT", "say": "An unlicensed cat is at large on the west concourse. Do not approach it. Do not give it a name."},
}

## The rest of the bulletin, a few at a time, whatever's happened.
const STANDING: Array[Dictionary] = [
	{"id": "queue", "kanji": "行列", "art": "bun", "head": "QUEUES AT FULL STRENGTH", "say": "Queues are longer than ever. This shows how many of you there are, and how patient."},
	{"id": "air", "kanji": "空気", "art": "tower", "head": "AIR: STILL AVAILABLE", "say": "Air will continue to be provided this quarter. Breathe in moderation. Others are waiting."},
	{"id": "sky", "kanji": "青空", "art": "lamp", "head": "THE SKY IS BLUE", "say": "The Administration confirms that the sky is blue. If yours is brown, you are looking at the wrong part."},
	{"id": "forms", "kanji": "書類", "art": "hand", "head": "FORM NINE REPLACES FORM NINE", "say": "Form Nine has been replaced by Form Nine. Residents holding the old Form Nine should apply for permission to destroy it, on Form Nine."},
	{"id": "tile", "kanji": "警告", "art": "voice", "head": "BEWARE UNOFFICIAL NEWS", "say": "Unlicensed news tiles are circulating on the west concourse. They contain errors, and names. If you are watching this on one, look away."},
	{"id": "survey", "kanji": "満足", "art": "fist", "head": "RESIDENTS HAPPY, SAYS SURVEY", "say": "Nine in ten residents say they are happy. The tenth has been visited, and it is now ten."},
	{"id": "prince", "kanji": "皇太子", "art": "crown", "head": "CROWN PRINCE THINKS OF US", "say": "The Crown Prince has been told that Zone I Twenty-Two exists. He is said to have nodded. A public holiday will not be held."},
	{"id": "smile", "kanji": "笑顔", "art": "cat", "head": "THIS WEEK'S EXPRESSION", "say": "This week's expression is quiet confidence. Last week's expression should be handed in at the gate."},
]
## How many of those in a bulletin.
const EACH := 2


## The bulletin that goes with an edition of the Tile (NewsDesk): each
## {"id", "kanji", "head", "say"} and an "art" if it's a picture and not the
## presenter. He introduces himself if `hello`.
static func bulletin(edition: Dictionary, hello := false) -> Array[Dictionary]:
	var items: Array[Dictionary] = [OPENING]
	if hello:
		items.append(HELLO)
	var number := int(edition.get("no", 0))
	var lead := String(NewsDesk.lead(edition).get("art", "tower"))
	var others := range(EACH).map(func(k: int) -> Dictionary: return STANDING[posmod(number * EACH + k, STANDING.size())])
	items.append(official(lead))
	items.append_array(others)
	items.append(CLOSING)
	return items


static func official(art: String) -> Dictionary:
	var item: Dictionary = OFFICIAL[art].duplicate()
	item["id"] = art
	item["art"] = art
	return item


static func clip(id: String) -> String:
	return "res://assets/audio/news/reel/%s.ogg" % id
