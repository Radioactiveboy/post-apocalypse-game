class_name PhoneBook
extends RefCounted
## Who you can ring from a pay phone. Home is HomeCall; the rest are
## recordings, said a line at a time, and then they hang up on you.

const COST := 2
const HOME := "1508"
## "free" costs nothing. "says" is the recording; "voice" who recorded it.
## "floor" is where in the block it rings; without one, it's outside.
## "if" swaps in other words once a flag's set: [flag, words].
const NUMBERS: Array[Dictionary] = [
	{"number": HOME, "name": "HOME", "note": "Floor 15. Mum and Dad.", "mine": true, "floor": 15},
	{"number": "0410", "name": "LIFT OFFICE", "note": "Faults and enquiries", "floor": 0,
		"voice": {"pitch": 150.0, "vowels": "eia", "rasp": 0.1, "rate": 1.05},
		"says": ["Thank you for calling the lift office. All three lifts are running normally.", "If you are calling because the lifts are not running, please take a lift to the ground floor and report it at the window.", "You are caller three hundred and eleven."],
		"if": ["lift_running", ["Thank you for calling the lift office. Lift one is running.", "We did not do it, we don't know who did, and we would like to thank them.", "Please queue."]]},
	{"number": "2200", "name": "CURFEW LINE", "note": "Zone I-22 Administration", "free": true,
		"voice": {"pitch": 118.0, "vowels": "oae", "rasp": 0.05, "rate": 0.9, "wobble": 0.1},
		"says": ["Curfew is from ten at night until six in the morning. It is for your safety.", "To report a neighbour, press one. To report yourself, stay where you are.", "Everything is in order. Good night."]},
	{"number": "3838", "name": "DAGBORE INTAKE", "note": "There is a place for you",
		"voice": {"pitch": 104.0, "vowels": "aou", "rasp": 0.3, "rate": 0.95},
		"says": ["Dagbore Industries. If you are reporting an injury, please hold with the other hand.", "If you are calling on behalf of a hand who has died, their shift still starts at six.", "For vacancies in Deep Shaft Seven, hang up. We will find you."]},
	{"number": "7070", "name": "MORAMI CARE LINE", "note": "The Emperor endures; so can you",
		"voice": {"pitch": 196.0, "vowels": "eia", "rasp": 0.0, "rate": 0.88, "wobble": 0.2},
		"says": ["You are through to Morami. Please describe your pain, from one to ten Kin.", "That is not enough.", "Be well."]},
	{"number": "0001", "name": "LOYALTY LINE", "note": "Say something nice about the House", "free": true,
		"voice": {"pitch": 126.0, "vowels": "aeo", "rasp": 0.0, "rate": 0.85, "wobble": 0.5},
		"says": ["His Imperial Majesty thanks you for your call.", "After the tone, please say what you are grateful for. You have four seconds.", "That was three seconds of silence. It has been noted."]},
]
## Not in the book. Somebody's scratched it into the phone.
const SCRATCHED := {"number": "1111", "name": "1111", "note": "Scratched into the enamel. You were told.", "free": true, "floor": 1,
	"voice": {"pitch": 172.0, "vowels": "aoe", "rasp": 0.2, "rate": 0.72, "wobble": 0.05},
	"says": ["The third telephone. The one with the light on.", "You are standing very close to it.", "Hang up, please. We are still listening to the last one."]}
const NOBODY: Array[String] = ["The number you have rung is not in use.", "The person you have rung may not be in use either.", "Your Kin is not returned."]


static func find(number: String) -> Dictionary:
	for entry in NUMBERS:
		if entry["number"] == number:
			return entry
	if number == SCRATCHED["number"]:
		return SCRATCHED
	return {"number": number, "name": "NO SUCH NUMBER", "note": "", "says": NOBODY, "voice": {"pitch": 142.0, "vowels": "eoa", "rasp": 0.05, "rate": 0.92, "wobble": 0.1}}


static func says(entry: Dictionary) -> Array:
	var other: Array = entry.get("if", [])
	return other[1] if not other.is_empty() and DialogueState.has_flag(other[0]) else entry["says"]
