class_name Evidence
extends Node
## What the survivor's found out about the night Floor 4 stopped. Each piece
## goes with a flag something else sets (DialogueState); as soon as it's set
## this writes the piece into the journal, under Evidence, and puts a card on
## screen (EvidenceCard) saying what it is and what it shows.
##
## To add one: an entry in DEFS. That it's been written down is a flag as well
## (LOGGED), so it's all saved with the rest.

const CATEGORY := "Evidence"
const LOGGED := "evidence:"
## The quest whose journal page and tracker count these.
const CASE := "who_signed"
## Id -> "flag", "title", "place" (where it was), "shows" (what it proves, in
## plain words) and "text" (the thing itself). In the order you'd likely find
## them.
const DEFS := {
	"clipboard": {"flag": "four_watch", "title": "The watcher's clipboard", "place": "Foreman's room, 4-31, Floor 4",
		"shows": "Somebody sat and watched the gas work, and took notes for a client.",
		"text": "\"Exposed 41. Dead in bed 11. Ambulant 15. Removed for study 15. CLIENT WILL BE PLEASED.\" No name and no firm. Emery Tallow's wristwatch was clipped to it, in a bag with a number on."},
	"lock": {"flag": "motor_key_tried", "title": "The changed lock", "place": "Motor room door, Floor 4",
		"shows": "Somebody with money shut the block out of its own lift, and hid whose lock it was.",
		"text": "A white Digi-Lock, brand new, where Jakob's key used to fit. The maker's badge has been ground off it, and there's a bright patch left in the shape of a drop with horns."},
	"log": {"flag": "motor_log", "title": "The motor room log", "place": "Motor room, Floor 4",
		"shows": "The fan and the lift were switched off on purpose, by a J. Ashgrove.",
		"text": "Forty years of the same six names, then one that isn't: \"04:10. MAIN FAN ISOLATED. 04:10. LIFT DRIVE ISOLATED, FEED WITHDRAWN. RELEASE NOMINAL. J. ASHGROVE.\""},
	"booking": {"flag": "who_signed_told", "title": "The cargo lift booking", "place": "Lift office, ground floor",
		"shows": "Two strangers went up to Floor 4 that night on a forged Dagbore stamp. Only one came down.",
		"text": "\"Livestock inspection. 41 head.\" Percy Lund knows Dagbore's stamp from his wages, and says this one was cut out of a potato."},
	"case": {"flag": "tech_found", "title": "The white sample case", "place": "Cargo lift, ground floor",
		"shows": "The gas was a sales demonstration, and a second one is planned for a hab floor. This is the proof people will want.",
		"text": "It was with a dead technician in a sealed white suit. Inside there's an empty cylinder, a stopwatch and a brochure: \"LOT ONE. PLANT DECK, 41 HEAD. RESULT: EXCELLENT.\" House Takahashi is at the top of the list of buyers. The last page says \"SECOND DEMONSTRATION: HAB FLOOR\", and the number's torn off."},
	"badge": {"flag": "drax_known", "title": "The horned drop", "place": "Happy Heights, ground floor",
		"shows": "The badge ground off the lock and the case belongs to Drax Industries.",
		"text": "A drop, with horns. It's on a lit advertisement in the lift hall: \"DRAX INDUSTRIES. PROUD SUPPLIERS TO HOUSE TAKAHASHI.\""},
	"chemist": {"flag": "pell_told", "title": "A chemist's word", "place": "Happy Heights",
		"shows": "What was in the bottles was never medicine. It's a weapon, and Drax timed how long it takes.",
		"text": "I showed the bottle and the papers to somebody who'd know. It isn't a formula, it's a brochure. They'd measured how long it takes a person to stop being one."},
}

var _journal: Journal
var _card: EvidenceCard
var _look := 0.0


func bind(player: Node3D, quests: QuestLog) -> void:
	_journal = player.get("journal")
	_card = EvidenceCard.new()
	_card.name = "EvidenceCard"
	add_child(_card)
	_card.bind(player)
	# A save from before there was any of this: written up, with no fuss.
	_write_up(true)
	quests.restored.connect(_write_up.bind(true))


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0 and _journal:
		_look = 0.3
		_write_up(false)


## Writes down anything new. `quietly` puts nothing on screen.
func _write_up(quietly: bool) -> void:
	for id: String in DEFS:
		var piece: Dictionary = DEFS[id]
		if not DialogueState.has_flag(piece["flag"]) or DialogueState.has_flag(LOGGED + id):
			continue
		DialogueState.set_flag(LOGGED + id)
		var was := _journal.last_written
		_journal.add("evidence_" + id, CATEGORY, piece["title"], "What it shows: %s\n\n%s" % [piece["shows"], piece["text"]], "Found: " + String(piece["place"]))
		if quietly:
			_journal.last_written = was
		else:
			_card.announce(piece, found().size())


## The ids of what's been found.
static func found() -> Array:
	return DEFS.keys().filter(func(id: String) -> bool: return DialogueState.has_flag(DEFS[id]["flag"]))
