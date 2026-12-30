class_name RuneLines
extends RefCounted
## What's said at RuneTech, in DialogueLibrary's format, which looks here for
## ids it doesn't have: Magnus Thole over the counter, and the guard on the
## door (RuneGuard). The "do" actions are RuneTech.dialogue_action()'s, and
## the flags are listed there.

const CONVERSATIONS := {
	"rune_clerk": {
		"openings": [
			{"if": "runetech_that_mask", "next": "that_mask"},
			{"if": "runetech_barred", "next": "barred"},
			{"if": "runetech_masked", "unless": "runetech_masked_told", "next": "masked"},
		],
		"start": {
			"text": "Welcome to RuneTech. Adequate protection at an affordable price. I'm required to say both halves of that.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Welcome back to RuneTech. You're alive. I'll put that down as a testimonial.", "Ah, a returning customer. Statistically, that's encouraging.", "Adequate protection at an affordable price. What can I get you?"],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Anything else I can adequately do?",
			"choices": [
				{"text": "Show me what you've got.", "shop": "runetech"},
				{"text": "Who are you?", "next": "who"},
				{"text": "Is any of this stuff actually good?", "next": "good"},
				{"text": "How do I use one of these?", "next": "how"},
				{"text": "What would you wear, if you were me?", "next": "wear"},
				{"text": "What's with the runes?", "next": "runes"},
				{"text": "That's a lot of security.", "next": "security"},
				{"text": "What happens at curfew?", "next": "curfew"},
				{"text": "I'll leave you to it.", "next": "bye"},
			],
		},
		"who": {
			"text": "Magnus Thole, Branch Associate. There are nine hundred RuneTech branches and I've been Associate at four of them. The other three are why this one has glass.",
			"intro": true,
			"choices_from": "menu",
		},
		"good": {
			"text": [
				"It's adequate. Head Office won't let me say good. Good is a different company, up on Floor 90, and you can't afford the lift.",
				"The T9 fires when you pull the trigger, nearly every time. The Raido fires when you pull the trigger and for a while afterwards. The Thurs you don't so much aim as introduce.",
			],
			"choices_from": "menu",
		},
		"how": {
			"text": [
				"The end with the green dot goes away from you. Hold it up to your eye if you want to hit something in particular, keep an eye on what's left in it, and feed it before it's empty, not after.",
				"Ammunition's sold separately. Everything's sold separately. If you run dry, there's a baton. It never runs dry. That's the whole sales pitch for the baton.",
			],
			"choices_from": "menu",
		},
		"wear": {
			"text": "The padded vest, if you mean to run. The plate, if you've already decided not to. And the helmet either way. You've only the one head, and we don't stock those.",
			"choices_from": "menu",
		},
		"runes": {
			"text": "Focus groups. People feel eleven per cent safer near an old alphabet. The one over the door's just an R. Head Office paid forty thousand Kin for it. The one on the shotgun means 'giant', or possibly 'thorn'. Either way you wouldn't want it in your foot.",
			"choices_from": "menu",
		},
		"security": {
			"text": "Two turrets, four cameras, a scanner, ten centimetres of glass, and Oduya. We sell guns to strangers in a stairwell, more or less. Fire one in here and the ceiling fires back. It's a much better shot than you, and it's never been to a focus group.",
			"set": "heard_runetech_turrets",
			"choices_from": "menu",
		},
		"curfew": {
			"text": "Blast shutter, three bars, and the turrets stay awake. Nobody's ever got in. Somebody once got as far as the shutter. We kept the hat.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Have an adequate day.", "Mind how you go. No refunds if you don't.", "Do come back. Statistically, about half do."]},

		# After you've started something.
		# Whoever it was had a mask on (Disguise).
		"that_mask": {
			"text": "Ah. The {runetech_mask}. You're on our wall, in the back, under 'unidentified'. Thank you for clearing that up. That's fifty Kin.",
			"choices_from": "barred",
		},
		"masked": {
			"text": "Please excuse the paperwork. We had an incident, involving a customer dressed as a {runetech_mask}. Head office wants a name. I've written 'Mister {runetech_mask}'. Now, how can I adequately help?",
			"set": "runetech_masked_told",
			"choices_from": "menu",
		},
		"barred": {
			"text": "Your account's been suspended. There's a form about it. It says 'discharged a product, or a fist, on or near the premises'. Reinstatement is fifty Kin, and I'm not to call it a bribe.",
			"choices": [
				{"text": "Fifty Kin. Reinstate me.", "next": "square", "do": "runetech_reinstate", "cost": {"imperial_kin": 50}},
				{"text": "It went off in my hand.", "next": "excuse"},
				{"text": "Not today.", "next": "barred_bye"},
			],
		},
		"excuse": {
			"text": "They do that. It's in the leaflet. Fifty Kin.",
			"choices": [
				{"text": "Fine. Fifty Kin.", "next": "square", "do": "runetech_reinstate", "cost": {"imperial_kin": 50}},
				{"text": "Not today.", "next": "barred_bye"},
			],
		},
		"square": {
			"text": "Thank you. You're a valued customer again. I'll tell the ceiling.",
			"choices_from": "menu",
		},
		"barred_bye": {"text": "Then I'll have to ask you to have an adequate day somewhere else."},
	},
	"rune_guard": {
		"start": {
			"text": "Welcome to RuneTech. Keep it holstered inside. Or don't. I'm paid per incident.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["In or out, customer. You're blocking the camera.", "Back again. No incidents so far. Shame.", "Mind the scanner. It likes to be walked through properly."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Was there something else?",
			"choices": [
				{"text": "What is this place?", "next": "place"},
				{"text": "They sell guns, and you've got a stick?", "next": "stick"},
				{"text": "Are you out here all night?", "next": "night"},
				{"text": "When do you knock off?", "next": "shift"},
				{"text": "As you were.", "next": "bye"},
			],
		},
		"place": {
			"text": "Guns, vests, rounds. Cheap ones. Thole's the one behind the glass. If he smiles, it's in his contract.",
			"choices_from": "menu",
		},
		"stick": {
			"text": "Contractors can't carry stock. Insurance. They did offer me ten per cent off.",
			"choices_from": "menu",
		},
		"shift": {
			"text": "{relief} has the days, from {relief_at}. Smiles at people. You can hear it through the helmet.",
			"choices_from": "menu",
		},
		"night": {
			"text": "All night, in front of twenty centimetres of steel, guarding it. I've asked what from. They said it's the look of the thing.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Move along, then.", "Have an adequate day. They make us say it."]},
	},
}
