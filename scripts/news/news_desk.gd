class_name NewsDesk
extends RefCounted
## Makes up each day's Daily Tile, the news Fude sends out from the Kawaraban
## (NewsShop) to every tile in the block. There's a new edition every morning when curfew lifts. It leads
## with the biggest thing that's happened since the last one: what the
## survivor's done (the Karma ledger), how their stories have moved on
## (DialogueState flags) and what's gone on in the atrium (AtriumEvents). Old
## standbys fill the rest. The words are in NewsStories.
##
## An edition is a Dictionary of keys and numbers, not of words:
##   "no"       its number          "stories"  story keys, the lead first
##   "notices"  keys of NOTICES     "drip", "verse", "correction", "serial"
##                                  indexes into their lists (serial is -1
##                                  once it's ended)
##
## `state` is kept for the run and saved with it (SaveGame).

## What it's read on, and what an edition costs to put on it.
const DEVICE := "news_tile"
const PRICE := 2
const TRADER := "news"
## The first paper of a run. Fude's been at it a while.
const FIRST_NUMBER := 4118
## Stories in an edition, and notices.
const STORIES := 4
const NOTICES := 4
## How many of those can be news. The rest is what the readers buy it for.
const NEWS := 3
## Back numbers kept.
const KEEP := 14

## "last": the last edition's number. "editions": {number: edition}.
## "owned": numbers the survivor has on their tile, oldest first.
## "waiting": news that hasn't fitted yet. "told": flags that have been in.
## "good" and "bad": the ledger's totals when it was last read.
## "events": what had gone on in the atrium by then. "fillers": used lately.
static var state := {}


static func save_state() -> Dictionary:
	return state.duplicate(true)


static func load_state(saved: Dictionary) -> void:
	state = saved.duplicate(true)


## Today's edition, made up now if there hasn't been one yet.
static func today(player: Node) -> Dictionary:
	if state.is_empty():
		return publish(player)
	return edition(int(state["last"]))


static func edition(number: int) -> Dictionary:
	return (state.get("editions", {}) as Dictionary).get(number, {})


## What an edition leads with.
static func lead(of: Dictionary) -> Dictionary:
	var stories: Array = of.get("stories", [])
	return NewsStories.find(stories[0]) if not stories.is_empty() else {}


## The numbers the survivor's paid for that can still be read, oldest first.
static func owned() -> Array:
	return (state.get("owned", []) as Array).filter(func(number: int) -> bool: return not edition(number).is_empty())


## Today's is on their tile: paid for, or it came with it (Traders.buy).
static func bought() -> void:
	if state.is_empty():
		return
	var numbers: Array = state["owned"]
	if not int(state["last"]) in numbers:
		numbers.append(int(state["last"]))


static func has_today() -> bool:
	return not state.is_empty() and int(state["last"]) in state["owned"]


## Two Kin in the slot. False if they haven't got it.
static func pay(inventory: Inventory) -> bool:
	if state.is_empty() or has_today():
		return true
	if inventory.count(Traders.KIN) < PRICE:
		return false
	inventory.remove(Traders.KIN, PRICE)
	bought()
	return true


## Makes up the next edition and sends it out.
static func publish(player: Node) -> Dictionary:
	if state.is_empty():
		state = {"last": FIRST_NUMBER - 1, "editions": {}, "owned": [], "waiting": [], "told": [], "good": 0, "bad": 0, "events": [], "fillers": []}
	var number := int(state["last"]) + 1
	# The same paper however often you load the night before.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d/%d" % [SaveGame.run_id, number])
	var news: Array = state["waiting"]
	for key: String in _since(player):
		if not key in news:
			news.append(key)
	news = news.filter(func(key: String) -> bool: return not NewsStories.find(key).is_empty())
	news.sort_custom(func(a: String, b: String) -> bool: return _rank(a) > _rank(b))
	var stories := news.slice(0, NEWS)
	# What's left over keeps a day, if it's worth it, and then it's old.
	state["waiting"] = news.slice(NEWS, NEWS * 2).filter(func(key: String) -> bool: return _rank(key) >= 5)
	while stories.size() < STORIES:
		stories.append(_filler(rng, stories))
	if news.is_empty():
		stories.sort_custom(func(a: String, b: String) -> bool: return _rank(a) > _rank(b))
	var part := number - FIRST_NUMBER
	var made := {
		"no": number,
		"stories": stories,
		"notices": _notices(rng),
		"drip": rng.randi() % NewsStories.DRIPS.size(),
		"verse": (number * 7) % NewsStories.VERSES.size(),
		"correction": (number * 3) % NewsStories.CORRECTIONS.size(),
		"serial": part if part < NewsStories.SERIAL.size() else -1,
	}
	state["last"] = number
	state["editions"][number] = made
	state["editions"].erase(number - KEEP)
	return made


## Story keys for what's happened since the last edition.
static func _since(player: Node) -> Array[String]:
	var keys: Array[String] = []
	# Back through the ledger, till the scales are where they were.
	var karma: Karma = player.get("karma")
	var good := karma.good - int(state["good"])
	var bad := karma.bad - int(state["bad"])
	for i in range(karma.deeds.size() - 1, -1, -1):
		if good <= 0 and bad <= 0:
			break
		var weight := int(karma.deeds[i]["weight"])
		good -= maxi(weight, 0)
		bad -= maxi(-weight, 0)
		keys.append("deed/" + String(karma.deeds[i]["text"]))
	state["good"] = karma.good
	state["bad"] = karma.bad
	for flag: String in NewsStories.FLAGS:
		if DialogueState.has_flag(flag) and not flag in state["told"]:
			state["told"].append(flag)
			keys.append("flag/" + flag)
	var events := AtriumEvents.find(player.get_tree())
	var recent: Array = events.recent() if events else []
	for id: String in recent:
		if not id in state["events"]:
			keys.append("event/" + id)
	state["events"] = recent.duplicate()
	return keys


static func _rank(key: String) -> int:
	return int(NewsStories.find(key).get("rank", 0))


## A standby that hasn't been in for as long as possible.
static func _filler(rng: RandomNumberGenerator, stories: Array) -> String:
	var used: Array = state["fillers"]
	var fresh := NewsStories.FILLERS.keys().filter(func(id: String) -> bool: return not id in used and not "fill/" + id in stories)
	if fresh.is_empty():
		# All of them, but for what was in yesterday's.
		used.assign(used.slice(-STORIES))
		return _filler(rng, stories)
	var id: String = fresh[rng.randi() % fresh.size()]
	used.append(id)
	return "fill/" + id


## Two about something you've not found yet, if there are two, and the rest
## from people with something to sell.
static func _notices(rng: RandomNumberGenerator) -> Array:
	var jobs: Array = []
	var others: Array = []
	for id: String in NewsStories.NOTICES:
		var unless: Variant = NewsStories.NOTICES[id].get("unless", "")
		if unless is String and unless == "":
			others.append(id)
		elif not (unless if unless is Array else [unless]).any(DialogueState.has_flag):
			jobs.append(id)
	var picked: Array = []
	while picked.size() < NOTICES:
		var from := jobs if picked.size() < NOTICES / 2 and not jobs.is_empty() else others
		picked.append(from.pop_at(rng.randi() % from.size()))
	return picked
