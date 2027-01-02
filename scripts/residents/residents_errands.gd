class_name ResidentsErrands
extends Node3D
## The Residents' Association's odd jobs (Residents): a handful of slips on
## the board, new ones every morning when the curfew lifts, one job at a time,
## paid at window 1 in a little Kin and a little standing with the Heights'
## dwellers. Also its complaints book, its tea and its ticket machine, since
## those go by the same days.
##
## A job is three small things to do round the ground floor or the first
## (PLACES), or something to bring to the counter. While one's under way the
## things to do are out in the world (ResidentsErrandSpot), and a slip in the
## corner of the screen says what's left (ResidentsSlip).
##
## Everything lives in `state`, which SaveGame keeps. The flags
## "residents_job", "residents_job_ready" and "residents_job_bring" follow
## it, for the dialogue.

## Everything that has happened, for the run. See _fresh().
static var state := {}

const KINDS := {
	"notices": {
		"icon": 0, "title": "Notices to go up", "kin": 9, "count": 3, "verb": "Put a notice up on", "label": "Pillar",
		"goal": "Put notices up on the pillars", "sound": "tap", "mark": "Posted",
		"texts": [
			"Three notices for the colonnade. High enough that the children can't draw on them, low enough that I can check.\n\nThe Kings take them down by morning. We put them up again. That's what a notice is, dear.",
			"QUIET HOURS, three copies. One each for the pillars nearest whoever's playing the drum.\n\nIf anybody asks who sent you, it was a committee.",
		],
	},
	"meters": {
		"icon": 1, "title": "Meters to be read", "kin": 10, "count": 3, "verb": "Read", "label": "Meter",
		"goal": "Read the meters behind the shops", "sound": "tap", "mark": "Read",
		"texts": [
			"Three meters in the service corridors want reading. Write down what they say, not what they ought to say.\n\nNobody's been billed since the billing office went. But if we stop reading them, we'll have stopped.",
			"Would somebody please read the meters behind the shops. Three of them. Mine was the last pencil down there and it's been a year.",
		],
	},
	"rubbish": {
		"icon": 2, "title": "Rubbish to be bagged", "kin": 11, "count": 3, "verb": "Bag up", "label": "Heap of rubbish",
		"goal": "Bag up the heaps", "sound": "rustle", "mark": "Bagged",
		"texts": [
			"Three heaps that weren't there yesterday. Bags provided. Gloves not.\n\nIf it moves, it's a rat. If it moves and says something, leave it be and tell me who.",
			"There's a smell. I've had four complaints about it and I agree with every one. Three heaps, please, before it gets a name.",
		],
	},
	"post": {
		"icon": 3, "title": "Post for Floor 1", "kin": 10, "count": 3, "verb": "Post a letter to", "label": "Letterbox",
		"goal": "Post the letters up on Floor 1", "sound": "tap", "mark": "Posted",
		"texts": [
			"Three letters for the first floor, up the east stair. The boxes are by the doors.\n\nThey came last spring. I think they're birthday cards. Don't say anything.",
			"Rent reminders for Floor 1. Nobody's to pay them, there's nobody to pay. But it's nice to be written to.",
		],
	},
	"fuse": {
		"icon": 4, "title": "A lamp that's gone out", "kin": 14, "count": 1, "verb": "Change the fuse in", "label": "Fuse box", "uses": "fuse_pack",
		"goal": "Change the fuse. You'll need ceramic fuses (Arata Denki)", "sound": "fuse", "mark": "Mended",
		"texts": [
			"One of the lamps in the service corridor's out and people are walking into each other. Some of them on purpose.\n\nIt'll be the fuse. Mr Arata sells them, on the east side. I'll cover what it costs you, and a bit.",
		],
	},
	"supplies": {
		"icon": 5, "title": "Something for the office", "kin": 0, "count": 0, "goal": "Bring it to window 1", "sound": "tap", "mark": "",
		"texts": [
			"The Association requires, for the use of the Association:\n\n%s.\n\nThe Association can't get down to the shops as quickly as it used to.",
			"For Friday's meeting, if there's a Friday:\n\n%s.\n\nThere are four of us left who come, and one of them's only there for the biscuits.",
		],
	},
}
## What the office runs short of: id, how many, and what it's worth to them.
const WANTS: Array = [["barley_tea", 3, 9], ["canned_food", 2, 9], ["batteries", 1, 7], ["bandage_roll", 1, 7], ["steamed_bun", 2, 9], ["water", 2, 8]]

## Where the jobs are, each in a side's frame (Megablock.side_frame): the
## side, the spot, which way it faces and what to call it.
const UP := EastStair.GALLERY_Y
const HALL := EastStair.FACADE_Z - 0.1
const BACK := BackOfHouse.CORRIDOR_START
const PLACES := {
	"notices": [
		[0, Vector3(-16.0, 1.75, 20.01), 0.0, "South side"], [0, Vector3(8.0, 1.75, 20.01), 0.0, "South side, by the gate"],
		[1, Vector3(-8.0, 1.75, 20.01), 0.0, "East side"], [1, Vector3(8.0, 1.75, 20.01), 0.0, "East side"],
		[2, Vector3(-16.0, 1.75, 20.01), 0.0, "North side"], [2, Vector3(8.0, 1.75, 20.01), 0.0, "North side"],
		[3, Vector3(-8.0, 1.75, 20.01), 0.0, "West side"], [3, Vector3(16.0, 1.75, 20.01), 0.0, "West side"],
	],
	"meters": [
		[0, Vector3(-18.0, 1.5, BACK), 0.0, "South corridor"], [0, Vector3(29.0, 1.5, BACK), 0.0, "South corridor"],
		[1, Vector3(-9.0, 1.5, BACK), 0.0, "East corridor"], [2, Vector3(-25.0, 1.5, BACK), 0.0, "North corridor"],
		[2, Vector3(20.0, 1.5, BACK), 0.0, "North corridor"], [3, Vector3(9.0, 1.5, BACK), 0.0, "West corridor"],
	],
	"rubbish": [
		[0, Vector3(-27.0, 0.0, 41.6), 0.0, "South corridor"], [1, Vector3(-20.0, 0.0, 41.6), 0.0, "East corridor"],
		[1, Vector3(4.0, 0.0, 41.6), 0.0, "East corridor"], [2, Vector3(-20.0, 0.0, 41.6), 0.0, "North corridor"],
		[2, Vector3(27.0, 0.0, 41.6), 0.0, "North corridor"], [3, Vector3(-12.0, 0.0, 41.6), 0.0, "West corridor"],
		[3, Vector3(24.0, 0.0, 41.6), 0.0, "West corridor"],
	],
	"post": [
		[1, Vector3(-17.9, UP + 1.25, HALL), 180.0, "Flat 1-01, Tarko"], [1, Vector3(-13.9, UP + 1.25, HALL), 180.0, "Flat 1-02, Widow Sann"],
		[1, Vector3(-9.9, UP + 1.25, HALL), 180.0, "Flat 1-03, D. Korven"], [1, Vector3(14.1, UP + 1.25, HALL), 180.0, "Flat 1-09, Scribe Prakk"],
		[0, Vector3(-5.9, UP + 1.25, HALL), 180.0, "Flat 1-12, M. Orren"], [0, Vector3(6.1, UP + 1.25, HALL), 180.0, "Flat 1-13, Sgt. Hollan"],
		[0, Vector3(-17.9, UP + 1.25, HALL), 180.0, "Flat 1-10, J. Pellow"], [0, Vector3(14.1, UP + 1.25, HALL), 180.0, "Flat 1-15, Cole"],
		[2, Vector3(2.1, UP + 1.25, HALL), 180.0, "Flat 1-20, E. Finch"], [2, Vector3(6.1, UP + 1.25, HALL), 180.0, "Flat 1-21, L. Speck"],
	],
	"fuse": [
		[1, Vector3(-4.0, 1.5, BACK), 0.0, "East corridor"], [2, Vector3(15.0, 1.5, BACK), 0.0, "North corridor"],
		[3, Vector3(-9.0, 1.5, BACK), 0.0, "West corridor"],
	],
}

## Slips on the board of a morning.
const SLIPS := 5
## Jobs done before Hanada says there's always tea.
const HELPER_AFTER := 5
const HELPER := "residents_helper"
const STANDING := 2
const XP := 20
## No getting all the way to beloved on odd jobs.
const MOST_STANDING := 40
const TEA := 30.0
const REST := 12.0

const COMPLAINTS := {
	"toll": {"title": "The Kings are charging to use the stairs", "answer": "RETURNED. \"What stairs.\""},
	"water": {"title": "The water's brown", "answer": "UPHELD. It is brown. No further action."},
	"lift": {"title": "None of the lifts work", "answer": "REFERRED to Lifts. Lifts is Mr Hanada, who retired."},
	"walls": {"title": "There's something living in the walls", "answer": "REFERRED to Housing, as it may be a tenant."},
	"noise": {"title": "Somebody's drumming on Floor 3", "answer": "RETURNED, with a drumstick through it."},
}

var _spots: Array[ResidentsErrandSpot] = []
var _posted := Node3D.new()
var _slip: ResidentsSlip


# --- The book ---------------------------------------------------------------------

static func _fresh() -> Dictionary:
	return {"day": 0, "shut": false, "offers": [], "job": {}, "finished": 0, "earned": 0, "standing": 0, "tea": -1, "ticket": 4116, "serving": 4112, "posted": [], "complaints": {}}


## For SaveGame.
static func load_state(saved: Dictionary) -> void:
	state = saved.duplicate(true)


static func book() -> Dictionary:
	if state.is_empty():
		state = _fresh()
		new_day()
	return state


## Fresh slips on the board. A job under way carries over.
static func new_day() -> void:
	var now := book()
	now["day"] = int(now["day"]) + 1
	if not (now["posted"] as Array).is_empty():
		DialogueState.set_flag("residents_torn")
	now["posted"] = []
	var kinds: Array = KINDS.keys()
	kinds.shuffle()
	var offers: Array = []
	for kind: String in kinds.slice(0, SLIPS):
		offers.append(make_offer(kind))
	now["offers"] = offers


static func make_offer(kind: String) -> Dictionary:
	var def: Dictionary = KINDS[kind]
	var offer := {"kind": kind, "text": randi() % (def["texts"] as Array).size(), "kin": int(def["kin"]) + randi_range(-1, 2), "places": [], "done": [], "taken": false}
	if kind == "supplies":
		var want: Array = WANTS.pick_random()
		offer["item"] = want[0]
		offer["count"] = want[1]
		offer["kin"] = want[2]
		return offer
	var places := range((PLACES[kind] as Array).size())
	places.shuffle()
	offer["places"] = places.slice(0, int(def["count"]))
	if kind == "notices":
		offer["notice"] = randi() % 8
	return offer


static func job() -> Dictionary:
	return book()["job"]


static func text_of(offer: Dictionary) -> String:
	var text: String = KINDS[offer["kind"]]["texts"][int(offer["text"])]
	return text % wanted(offer) if offer.has("item") else text


static func wanted(offer: Dictionary) -> String:
	return "%d x %s" % [int(offer["count"]), Items.display_name(offer["item"]).to_lower()]


static func left(offer: Dictionary) -> int:
	return (offer["places"] as Array).size() - (offer["done"] as Array).size()


static func is_ready() -> bool:
	return not job().is_empty() and not job().has("item") and left(job()) <= 0


## Why the board's slip `index` can't be taken, or "" if it can.
static func blocked(index: int) -> String:
	if not DialogueState.has_flag(ResidentsPermits.REGISTERED):
		return "RESIDENTS ONLY. ASK AT WINDOW 1"
	if not job().is_empty():
		return "ONE JOB AT A TIME"
	if bool(book()["offers"][index]["taken"]):
		return "TAKEN"
	return ""


## The flags the dialogue goes by.
static func sync_flags() -> void:
	var now := job()
	for flag: Array in [["residents_job", not now.is_empty()], ["residents_job_bring", now.has("item")], ["residents_job_ready", is_ready()]]:
		if flag[1]:
			DialogueState.set_flag(flag[0])
		else:
			DialogueState.clear_flag(flag[0])


static func serving() -> int:
	return int(book()["serving"])


static func take_ticket() -> int:
	book()["ticket"] = int(book()["ticket"]) + 1
	return int(book()["ticket"])


static func call_next() -> void:
	book()["serving"] = book()["ticket"]


## What's in the complaints book: [title, what's been done about it].
static func complaints() -> Array:
	var lines := []
	var filed: Dictionary = book()["complaints"]
	for id: String in filed:
		var today := int(filed[id]) >= int(book()["day"])
		lines.append([COMPLAINTS[id]["title"], "NOTED." if today else COMPLAINTS[id]["answer"]])
	return lines


## What happens when you sit down at the table.
static func drink_tea(player: Node) -> String:
	if not DialogueState.has_flag(HELPER):
		return "The pot's still warm. It'd be rude to help yourself. Perhaps if you'd done a few jobs for them."
	if int(book()["tea"]) == int(book()["day"]):
		return "You've had yours today. There's a cushion if you want to sit and look at the wall."
	book()["tea"] = book()["day"]
	var stats: SurvivalStats = player.get("stats")
	stats.drink(TEA)
	stats.heal(REST)
	return "Barley tea, and one cracker. You sit for a while. Nobody wants anything."


# --- Out in the block ------------------------------------------------------------------

func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_posted.name = "Posted"
	add_child(_posted)
	book()
	for kind: String in PLACES:
		for index in (PLACES[kind] as Array).size():
			var spot := ResidentsErrandSpot.new()
			spot.name = "%s%d" % [kind.capitalize(), index]
			spot.kind = kind
			spot.index = index
			spot.errands = self
			var place: Array = PLACES[kind][index]
			spot.setup(Megablock.side_frame(place[0]) * Transform3D(Basis(Vector3.UP, deg_to_rad(place[2])), place[1]))
			add_child(spot)
			_spots.append(spot)
	_slip = ResidentsSlip.new()
	_slip.name = "Slip"
	add_child(_slip)
	refresh()


## Called as the office opens and shuts, and once as the level starts.
func keep_hours(open: bool) -> void:
	if open and bool(book()["shut"]):
		new_day()
	book()["shut"] = not open
	refresh()


## Puts the world, the slip and the flags right for whatever job's under way.
func refresh() -> void:
	sync_flags()
	for spot in _spots:
		spot.wanted = _is_wanted(spot.kind, spot.index)
	for old in _posted.get_children():
		old.queue_free()
	if not (book()["posted"] as Array).is_empty():
		var batch := MeshBatch.new()
		for up: Array in book()["posted"]:
			var place: Array = PLACES["notices"][int(up[0])]
			var frame: Transform3D = Megablock.side_frame(place[0]) * Transform3D(Basis(Vector3.UP, deg_to_rad(place[2])), place[1])
			batch.quad_from_sheet(ResidentsKit.sheet(), Vector2(0.56, 0.84), frame * Transform3D(Basis(Vector3.BACK, 0.03), Vector3(0.0, 0.0, 0.012)), ResidentsKit.uv("notice", int(up[1])))
		batch.build(_posted, "Notices", false)
	_slip.refresh()


func _is_wanted(kind: String, index: int) -> bool:
	var now := job()
	return not now.is_empty() and now["kind"] == kind and _has(now["places"], index) and not _has(now["done"], index)


static func _has(list: Array, index: int) -> bool:
	return list.any(func(entry: Variant) -> bool: return int(entry) == index)


## Where there's still something to do, in the world.
func targets() -> Array[Vector3]:
	var points: Array[Vector3] = []
	for spot in _spots:
		if spot.wanted:
			points.append(spot.marker_position())
	if points.is_empty() and not job().is_empty():
		points.append(Residents.front_position())
	return points


## Takes slip `index` off the board.
func accept(index: int, player: Node) -> void:
	if blocked(index) != "":
		return
	var offer: Dictionary = book()["offers"][index]
	offer["taken"] = true
	book()["job"] = offer.duplicate(true)
	refresh()
	_write(player, "%s\n\n%d Kin, at window 1, when it's done." % [text_of(offer), int(offer["kin"])])
	player.emit_signal("message", "Took a job: %s" % String(KINDS[offer["kind"]]["title"]).to_lower())


## One of the things to do has been done. Called by its ResidentsErrandSpot.
func do_place(spot: ResidentsErrandSpot, player: Node) -> void:
	if not spot.wanted:
		return
	var def: Dictionary = KINDS[spot.kind]
	if def.has("uses") and not (player.get("inventory") as Inventory).remove(def["uses"], 1):
		player.emit_signal("message", "You need a card of ceramic fuses. Arata Denki has them, on the east side.")
		return
	var now := job()
	(now["done"] as Array).append(spot.index)
	if spot.kind == "notices":
		(book()["posted"] as Array).append([spot.index, int(now["notice"])])
	spot.finish()
	refresh()
	var remaining := left(now)
	var told := "%s. %d to go." % [def["mark"], remaining] if remaining > 0 else "That's the lot. Hanada pays at window 1."
	if spot.kind == "meters":
		told = "It says %05d. " % (40000 + (spot.index * 7919 + int(book()["day"]) * 137) % 59999) + told
	player.emit_signal("message", told)


## Called through Residents for a choice with "do".
func dialogue_action(action: String, player: Node) -> String:
	match action:
		"residents_register":
			ResidentsPermits.grant(ResidentsPermits.REGISTERED, player)
			refresh()
		"residents_pay":
			return _pay(player) if is_ready() else "not_done"
		"residents_bring":
			var now := job()
			if not now.has("item") or not (player.get("inventory") as Inventory).remove(now["item"], int(now["count"])):
				return "not_brought"
			player.emit_signal("message", "Gave %s" % wanted(now))
			return _pay(player)
		"residents_drop":
			book()["job"] = {}
			refresh()
			_write(player, _tally())
		"residents_saw_torn":
			DialogueState.clear_flag("residents_torn")
		"residents_ledger":
			# Once the dialogue's out of the way.
			ResidentsPapersScreen.open_for.call_deferred(player, "complaints")
		_:
			if action.begins_with("residents_permit_"):
				ResidentsPermits.grant("permit_" + action.trim_prefix("residents_permit_"), player)
			elif action.begins_with("residents_complain_"):
				(book()["complaints"] as Dictionary)[action.trim_prefix("residents_complain_")] = book()["day"]
	return ""


func _pay(player: Node) -> String:
	var now := book()
	var kin := int(now["job"]["kin"])
	(player.get("inventory") as Inventory).add(Traders.KIN, kin)
	player.emit_signal("message", "Paid %d Kin" % kin)
	(player.get("progression") as Progression).add_xp(XP)
	if int(now["standing"]) < MOST_STANDING:
		now["standing"] = int(now["standing"]) + STANDING
		(player.get("relations") as Relations).change("heights_dwellers", STANDING)
		(player.get("karma") as Karma).record("Did an odd job for the Residents' Association", 1)
	now["finished"] = int(now["finished"]) + 1
	now["earned"] = int(now["earned"]) + kin
	now["job"] = {}
	refresh()
	_write(player, _tally())
	BoozerKit.sound(self, "tap", Residents.front_position(), -8.0)
	if int(now["finished"]) >= HELPER_AFTER and not DialogueState.has_flag(HELPER):
		DialogueState.set_flag(HELPER)
		return "helper"
	return "paid"


func _tally() -> String:
	return "There's a board of odd jobs in the Residents' Association, on the south side by the alley. New slips every morning.\n\nJobs done: %d. Kin earned: %d." % [int(book()["finished"]), int(book()["earned"])]


func _write(player: Node, text: String) -> void:
	(player.get("journal") as Journal).write("residents_jobs", "Leads", "Odd jobs for the Association", text, "Residents' Association")
