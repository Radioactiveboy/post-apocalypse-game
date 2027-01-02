class_name DepotLines
extends RefCounted
## What the people living in Ration Depot 7 say (RationDepot), in
## DialogueLibrary's format, which looks here for ids it doesn't have. All of
## it, names included, is a placeholder.
##
## Nobody here says why the depot shut, because nobody told them: that's left
## open for the questline this place is meant for.

const CONVERSATIONS := {
	# Fumi, who keeps the pot.
	"depot_fumi": {
		"openings": [
			{"if": "depot_fed", "unless": "depot_thanked", "next": "thanks"},
		],
		"start": {
			"text": "Mind the fire. Mind the child. If you're from upstairs, we're not here. If you're hungry, there's a pot.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Still standing, then. So are we.", "Sit where you like. Not there, that's Toku's.", "It's soup today. It was soup yesterday. I'm working on it."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What else?",
			"choices": [
				{"text": "Who are you?", "next": "who"},
				{"text": "What is this place?", "next": "place"},
				{"text": "Can I have some of that?", "next": "pot"},
				{"text": "Why did the depot shut?", "next": "shut"},
				{"text": "How many of you are there?", "next": "many"},
				{"text": "What happens if they come to clear you out?", "next": "clear"},
				{"text": "I'll let you get on.", "next": "bye"},
			],
		},
		"who": {
			"text": "Fumi. I had a hab upstairs, and then I had a mattress on a landing, and now I have the best kitchen in the block. One pot. You'd be amazed how much of a kitchen is just the pot.",
			"intro": true,
			"choices_from": "menu",
		},
		"place": {
			"text": "Ration Depot 7. You brought your book to that hatch, you got your bowl from the next one. Three times a week, the whole east side. Look at the floor: you can see where everyone's feet went.",
			"choices_from": "menu",
		},
		"pot": {
			"text": "One rule. Everybody puts something in. If you haven't got anything, then you haven't got anything, and you eat. The rule's for people who have.",
			"choices_from": "menu",
		},
		"shut": {
			"text": "There was a notice. It's still up, you walked past it. It says it's shut. If anybody knows more than the notice, they haven't been in to tell us.",
			"choices_from": "menu",
		},
		"many": {
			"text": "Tonight? Four at the fire. The racks fill up when it's cold. I count the boots in the morning and halve it.",
			"choices_from": "menu",
		},
		"clear": {
			"text": "Then we pick up the pot and we go somewhere else. It's a good pot. It's been cleared out of better places than this.",
			"choices_from": "menu",
		},
		"thanks": {
			"text": "I saw what you put in. That's four people's supper, and Mame will have seconds. The bowl's yours whenever you're passing. I mean it, I've scratched a line on it.",
			"intro": true,
			"set": "depot_thanked",
			"choices_from": "menu",
		},
		"bye": {"text": ["Go careful. Pull the curtain, it keeps the smoke in the right place.", "Come back hungry. Everybody does."]},
	},
	# Toku, who's next.
	"depot_toku": {
		"start": {
			"text": "There's a queue, you know. I'm it.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["No, no news. They'll call it any minute.", "Behind me, please.", "You haven't seen anybody with a clipboard?"],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Was there something else? I don't want to miss it.",
			"choices": [
				{"text": "What are you waiting for?", "next": "ticket"},
				{"text": "You know the depot's shut?", "next": "shut"},
				{"text": "How long have you been sitting here?", "next": "long"},
				{"text": "What did they give you?", "next": "gave"},
				{"text": "I hope they call you.", "next": "bye"},
			],
		},
		"ticket": {
			"text": "That's my ticket. See? And now look at the board. It's only the one BEFORE mine! All my life I've queued in this hive, and I have never once been next. I'm not getting up now.",
			"intro": true,
			"choices_from": "menu",
		},
		"shut": {
			"text": "It's shut at the moment, yes. I can see that. I'm old, I'm not daft. But a number's a number. It doesn't say on it what day.",
			"choices_from": "menu",
		},
		"long": {
			"text": "I go to bed. I'm not a statue. The little one minds my place. She takes it very seriously, she wouldn't let ME back in once.",
			"choices_from": "menu",
		},
		"gave": {
			"text": "Barley. Beans. A tin with no label on Fridays, that was the best one. My wife used to shake it and guess. She was always wrong. She once got peaches.",
			"choices_from": "menu",
		},
		"bye": {"text": ["Thank you. I've a good feeling about today.", "Any minute."]},
	},
	# Dorrin, between jobs.
	"depot_dorrin": {
		"start": {
			"text": "If you're after work, so am I. If you've got some, sit down.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Back again. You must like the smell.", "Pull up a crate. We're not short of crates.", "Fire's good tonight. That was a desk."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "Go on.",
			"choices": [
				{"text": "What do you do?", "next": "work"},
				{"text": "Who built all this?", "next": "racks"},
				{"text": "Did you find any food in here?", "next": "food"},
				{"text": "Have you tried the Employment Centre?", "next": "centre"},
				{"text": "Keep warm.", "next": "bye"},
			],
		},
		"work": {
			"text": "Haulage. I pulled a hand truck between the lifts and these racks, nine years. Then there was nothing to put on it. I kept the truck.",
			"intro": true,
			"choices_from": "menu",
		},
		"racks": {
			"text": "Racks were here. We put the beds in. They're rated for a tonne a shelf, so you can have a good dinner and not worry. Top one's warmest. Top one's also a long way down.",
			"choices_from": "menu",
		},
		"food": {
			"text": "Swept clean. Whoever cleared it out was thorough. There might be the odd tin rolled under something round the back. If you find it, you find it.",
			"choices_from": "menu",
		},
		"centre": {
			"text": "They said I was overqualified for crates and underqualified for ore. Then they gave me a leaflet. It burned all right.",
			"choices_from": "menu",
		},
		"bye": {"text": ["You too. It's free, that's the good thing about it.", "Mind Toku. He'll think you're pushing in."]},
	},
	# Mame, seven or so.
	"depot_mame": {
		"start": {
			"text": "You're standing on six. You have to do a hop now. It's the rule.",
			"choices_from": "menu",
		},
		"again": {
			"text": ["Did you do your hop?", "I've done another cat. It's the same cat.", "Shh. I'm being the queue."],
			"choices_from": "menu",
		},
		"menu": {
			"text": "What?",
			"choices": [
				{"text": "Did you draw all this?", "next": "draw"},
				{"text": "What's that yellow thing?", "next": "sun"},
				{"text": "Where do you sleep?", "next": "sleep"},
				{"text": "Is Fumi your mum?", "next": "mum"},
				{"text": "Bye, then.", "next": "bye"},
			],
		},
		"draw": {
			"text": "Yes. That's everybody, and that's the cat, and that's upstairs. The numbers on the floor outside were already there, but I made them better.",
			"intro": true,
			"choices_from": "menu",
		},
		"sun": {
			"text": "It's a big lamp. Toku says it was over everything and you didn't have to pay for it. He makes things up.",
			"choices_from": "menu",
		},
		"sleep": {
			"text": "Shelf two. I used to be on shelf three but I rolled. It was fine, I landed on Dorrin.",
			"choices_from": "menu",
		},
		"mum": {
			"text": "No! She's Fumi. She's everybody's Fumi.",
			"choices_from": "menu",
		},
		"bye": {"text": ["You have to hop OUT as well.", "Bye. Don't step on the cat."]},
	},
}

## What Fumi calls out.
const CALLS := {
	"welcome": ["Come in or go out, you're letting the warm away!", "It's open. It's always been open, they just stopped saying so."],
	"fed": ["In it goes. Bless you.", "Now that's a soup.", "Mame! Meat! ...Probably!"],
	"bowl": ["Two hands. It's hotter than it looks.", "Eat. Then talk.", "There's a bit of everything in that. Don't look."],
}
