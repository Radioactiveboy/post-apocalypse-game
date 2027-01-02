class_name DagboreLabour
extends RefCounted
## Dagbore Industries' books at the Employment Centre: the lines of work they
## hire for, what's pinned to their noticeboards, the aptitude test, and the
## player's own record once they've signed on.
##
## The record is kept in DialogueState.flags, so conversations can test
## ENROLLED like any other flag and anything that saves the flags saves it.
## The work itself is DagboreShift's, and FoundryShift's for the foundry line:
## signing on starts it.

const ENROLLED := "dagbore_enrolled"
const CARD := "dagbore_card"
const LEAD := "dagbore_signed"
## Set while the line signed on to is the foundry, for conversations to test.
const FOUNDRY := "dagbore_foundry"

## What finishing a shift does for your standing with them (Relations), and
## turning up without filling the quota.
const FACTION := "dagbore_industries"
const SHIFT_STANDING := 5
const SHORT_STANDING := 1
## The company outlet's Traders id: what it'll sell you goes by all this.
const OUTLET := "dagbore"

## The lines you can sign on to. "pay" is Kin a shift, "hazard" is out of
## five, "vacancies" is where the board's count starts. Only the ones in
## OPEN_LINES are taking hands on; the rest are listed as PENDING.
const LINES: Array[Dictionary] = [
	{
		"id": "foundry", "name": "FOUNDRY LINE", "place": "Foundry 9", "shift": "12 HOURS", "pay": 9, "hazard": 3, "vacancies": 212,
		"text": "Pour, skim and stack. The heat is considerable and so is the noise. Hands who have worked the line as day labour will find nothing has changed except the paperwork.",
		"loss": "Fingers, chiefly.",
	},
	{
		"id": "shaft", "name": "DEEP SHAFT 7", "place": "Cutting crews", "shift": "16 HOURS", "pay": 15, "hazard": 5, "vacancies": 1140,
		"text": "Follow the cutter head down and clear what it leaves behind. Eleven kilometres by cage. Lamps, air and rope are issued and must be returned, by you or by whoever finds them.",
		"loss": "See vacancies.",
	},
	{
		"id": "haulage", "name": "HAULAGE", "place": "Cargo spine", "shift": "14 HOURS", "pay": 10, "hazard": 2, "vacancies": 87,
		"text": "Ore up, rations down. Load, lash and ride the haulers between the shaft head and the rail yards. A strong back is wanted. A good memory for what was in the crates is not.",
		"loss": "Backs and knees.",
	},
	{
		"id": "slag", "name": "SLAG RECLAMATION", "place": "East Tip", "shift": "10 HOURS", "pay": 7, "hazard": 4, "vacancies": 356,
		"text": "Walk the tips behind the foundries and pick out anything that shines. Short shifts, on medical advice. Masks are available for hire.",
		"loss": "Lungs, over time.",
	},
	{
		"id": "watch", "name": "SITE WATCH", "place": "Gates and stores", "shift": "12 HOURS", "pay": 12, "hazard": 3, "vacancies": 19,
		"text": "Keep Dagbore property on the right side of the fence. Baton and lamp supplied. Applicants should be comfortable being disliked by everyone they know.",
		"loss": "Friends.",
	},
]

## The lines there's work on so far. Add a line's id here once it has a site
## to send people to.
const OPEN_LINES: Array[String] = ["shaft", "foundry"]
const PENDING := "Pending open vacancies"

## The aptitude test. Each answer leans toward one of the LINES.
const QUESTIONS: Array[Dictionary] = [
	{
		"text": "The siren sounds. Your line has stopped. What do you do?",
		"answers": [["Clear the jam by hand. Quotas don't wait.", "foundry"], ["Go and see what's making that noise further down.", "shaft"], ["Find out whose fault it is.", "watch"]],
	},
	{
		"text": "A crate marked NOT TO BE OPENED has come open. You:",
		"answers": [["Nail it shut and say nothing.", "haulage"], ["Check it for anything worth reclaiming.", "slag"], ["Stand by it until a foreman comes.", "watch"]],
	},
	{
		"text": "How do you feel about the dark?",
		"answers": [["I don't mind it.", "shaft"], ["I'd sooner have a furnace at my back.", "foundry"], ["Depends what's lying about in it.", "slag"]],
	},
]

## What you agree to. Nobody has ever read as far as the last one.
const CLAUSES: Array[String] = [
	"The Hand shall present for work when called, wherever called, in whatever condition.",
	"Tools, lamps, air and rations are issued on credit and recovered from pay.",
	"Time spent injured is time not spent working and will be entered as such.",
	"The Hand's lungs, back and eyes remain the Hand's own responsibility.",
	"Debts outstanding at death pass to the next of kin, or to the next of bunk.",
	"This agreement ends when Dagbore Industries says it does.",
]

## The two noticeboards. "title" is on the card, "text" is what it says close
## up, "from" signs it off. "paper" is the card's colour. One with a "lead"
## can be copied into the journal: [category, title, place, text].
const BOARDS := {
	"work": {
		"title": "SITUATIONS VACANT",
		"notices": [
			{
				"title": "CUTTING CREW, SHAFT 7", "paper": Color(0.86, 0.78, 0.58), "from": "Shaft Office, Deep Shaft 7",
				"text": "A FULL CREW WANTED AT ONCE to replace a full crew.\n\nSixteen-hour shift. Fifteen Kin. Bring your own boots if you have a preference about boots.\n\nThe crew before you left the face in good order. Their lamps are still on.",
				"lead": ["Leads", "The crew before", "Dagbore Employment Centre", "A card on the Dagbore board wants a full crew for Shaft 7, \"to replace a full crew.\" It says the last crew left the face in good order and their lamps are still on.\n\nIt doesn't say where the crew went."],
			},
			{
				"title": "NIGHT HAULIERS", "paper": Color(0.74, 0.72, 0.66), "from": "Cargo Spine Dispatch",
				"text": "Reliable hands for unlisted loads, curfew to first bell.\n\nDouble pay. No manifest. If a crate is warm, ride at the other end of the wagon.\n\nAsk for Dispatch. Do not ask Dispatch anything else.",
				"lead": ["Leads", "Warm crates", "Dagbore Employment Centre", "Dagbore's paying double for hauliers to shift loads with no manifest through curfew. \"If a crate is warm, ride at the other end of the wagon.\"\n\nSomebody ought to look in one of those crates."],
			},
			{
				"title": "SLAG PICKERS", "paper": Color(0.80, 0.70, 0.62), "from": "Reclamation, East Tip",
				"text": "Small hands an advantage. Seven Kin a shift, plus a tenth of anything you declare.\n\nPickers are reminded that swallowing is not declaring.",
			},
			{
				"title": "LADLE HAND", "paper": Color(0.88, 0.82, 0.68), "from": "Foundry 9",
				"text": "Steady nerve wanted for Number Two ladle. Previous ladle hand is still with us, in a sense, and the casting passed inspection.\n\nNine Kin. Apron provided.",
			},
			{
				"title": "GATE WATCH", "paper": Color(0.66, 0.70, 0.70), "from": "Site Watch",
				"text": "Two needed on the ore gate. Must be able to count hands in and count hands out.\n\nIt does not matter if the numbers are different. It matters that they are written down.",
			},
			{
				"title": "TEST SUBJECT", "paper": Color(0.80, 0.80, 0.74), "from": "Workforce Welfare",
				"text": "Volunteers to try a new breakfast. Three Kin and the breakfast.\n\nNot open to anyone who took part last time, should any of them come forward.",
			},
		],
	},
	"notices": {
		"title": "NOTICES TO HANDS",
		"notices": [
			{
				"title": "DAY CHITS WITHDRAWN", "paper": Color(0.90, 0.80, 0.56), "from": "Labour Intake",
				"text": "From this cycle NO HAND will be admitted to any Dagbore site on a day chit.\n\nAll casual labour must enrol at a terminal in this office and carry a card. Hands already on a line should enrol before their next shift, or not come to it.",
				"lead": ["Notes", "Day chits withdrawn", "Dagbore Employment Centre", "Dagbore have stopped taking day chits. No card, no shift. If I want to see the inside of the foundry again I'll have to put my name to something.\n\nThere are terminals along the wall in their office on the west concourse."],
			},
			{
				"title": "LIFT OUTAGE", "paper": Color(0.76, 0.74, 0.68), "from": "Block Services",
				"text": "The hab lifts in Happy Heights are out of service.\n\nThe lifts were built by Dagbore, are owned by Dagbore, and are not the responsibility of Dagbore.\n\nLateness due to stairs will be docked at the usual rate.",
			},
			{
				"title": "TODAY'S SAFETY THOUGHT", "paper": Color(0.70, 0.78, 0.66), "from": "Workforce Harmony",
				"text": "\"An accident is only a lesson nobody survived to teach.\"\n\nDays since last incident: see over.\n\nThere is nothing written on the back.",
			},
			{
				"title": "LOST: ONE FOREMAN", "paper": Color(0.86, 0.80, 0.72), "from": "Level 4 Stores",
				"text": "Answers to Haskett. Last seen going down to Sub-Level 4 to shout at someone about a noise.\n\nThe noise has stopped. Reward of ten Kin, or five for the helmet.",
				"lead": ["Leads", "Foreman Haskett", "Dagbore Employment Centre", "There's a card up for a missing Dagbore foreman, Haskett. He went down to Sub-Level 4 to shout at someone about a noise and never came back.\n\nTen Kin for him. Five for his helmet."],
			},
			{
				"title": "KRONOS IS NOT ISSUED KIT", "paper": Color(0.84, 0.62, 0.48), "from": "Site Medical",
				"text": "Hands are reminded that Kronos has not been a Dagbore ration for some years.\n\nHands who feel they can work three shifts without stopping should stop, and report to a medic, and leave the pin on the desk.",
			},
			{
				"title": "CANTEEN", "paper": Color(0.78, 0.76, 0.60), "from": "Provisions",
				"text": "Monday: broth. Tuesday: broth. Wednesday: loaf, or broth.\n\nThe question of what is in the broth was raised at the last meeting and has been referred to the meeting before.",
			},
		],
	},
}


static func find_line(id: String) -> Dictionary:
	for entry in LINES:
		if entry["id"] == id:
			return entry
	return {}


static func is_open(id: String) -> bool:
	return id in OPEN_LINES


# --- The player's record ---------------------------------------------------

static func is_enrolled() -> bool:
	return DialogueState.has_flag(ENROLLED)


## The line signed on to ("foundry"), or "".
static func line() -> String:
	return DialogueState.flags.get("dagbore:line", "")


## The hand's number, "DI-14-4118", or "".
static func number() -> String:
	return DialogueState.flags.get("dagbore:number", "")


## The line the aptitude test picked, or "".
static func aptitude() -> String:
	return DialogueState.flags.get("dagbore:aptitude", "")


static func enrol(line_id: String, suited_to: String) -> void:
	DialogueState.set_flag(ENROLLED)
	transfer(line_id)
	DialogueState.flags["dagbore:aptitude"] = suited_to
	if number() == "":
		DialogueState.flags["dagbore:number"] = "DI-14-%04d" % randi_range(4100, 9899)


## Hands signed to a line that isn't taking anyone go to one that is.
static func place_on_open_line() -> bool:
	if not is_enrolled() or is_open(line()):
		return false
	transfer(OPEN_LINES[0])
	return true


static func transfer(line_id: String) -> void:
	DialogueState.flags["dagbore:line"] = line_id
	if line_id == "foundry":
		DialogueState.set_flag(FOUNDRY)
	else:
		DialogueState.clear_flag(FOUNDRY)


## The line most of the answers lean to; the first answer settles a tie.
static func judge(answers: Array[String]) -> String:
	var best := answers[0]
	for id in answers:
		if answers.count(id) > answers.count(best):
			best = id
	return best


# --- What they think of your work ------------------------------------------

## Shifts paid for on "shaft" or "foundry", or on both.
static func shifts_worked(on := "") -> int:
	if on == "":
		return shifts_worked("shaft") + shifts_worked("foundry")
	return int(DialogueState.flags.get(on + "_shifts", 0))


## Puts a paid shift on the player's record and moves their standing. Returns
## what to tell them about it, to go after what they were paid.
static func credit_shift(player: Node, on: String, points: int) -> String:
	var relations := player.get("relations") as Relations
	var before := Traders.unlocked(OUTLET, relations)
	var tier: String = relations.tier(FACTION)["name"]
	var standing := relations.standing(FACTION)
	DialogueState.flags[on + "_shifts"] = shifts_worked(on) + 1
	DialogueState.flags["dagbore_credited"] = int(DialogueState.flags.get("dagbore_credited", 0)) + 1
	relations.change(FACTION, points)
	return _news(relations, before, tier, standing)


## Shifts done before Dagbore kept count (older saves) count too. "" if
## there's nothing owing.
static func credit_past(player: Node) -> String:
	var owing := shifts_worked() - int(DialogueState.flags.get("dagbore_credited", 0))
	if owing <= 0:
		return ""
	var relations := player.get("relations") as Relations
	var tier: String = relations.tier(FACTION)["name"]
	var standing := relations.standing(FACTION)
	DialogueState.flags["dagbore_credited"] = shifts_worked()
	relations.change(FACTION, owing * SHIFT_STANDING)
	return "Dagbore have caught up with your record" + _news(relations, Traders.unlocked(OUTLET, relations), tier, standing)


static func _news(relations: Relations, before: Array[String], tier: String, standing: int) -> String:
	var text := ""
	var moved := relations.standing(FACTION) - standing
	if moved != 0:
		text = ". Dagbore standing %+d" % moved
	var now: String = relations.tier(FACTION)["name"]
	if now != tier:
		text += ": you're %s" % now
	var fresh: PackedStringArray = []
	for id in Traders.unlocked(OUTLET, relations):
		if id not in before:
			fresh.append(Items.display_name(id).to_lower())
	if not fresh.is_empty():
		text += "\nThe company outlet will sell you more now: " + ", ".join(fresh)
	return text
