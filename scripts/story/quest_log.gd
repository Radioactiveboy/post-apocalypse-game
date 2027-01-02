class_name QuestLog
extends RefCounted
## The survivor's quests: what they're trying to do and the step they're on.
## Each quest is a list of stages; the current stage's objective is the call
## to action on screen (QuestTracker) and its text is the quest's entry in
## the Quests section of the journal, rewritten as the quest moves on.
##
## Stages only move forward: set_stage() ignores a stage that's already
## behind the current one, so the world can report what happened freely.
##
## A stage marked "complete" ends the quest: it's no longer active, its
## journal entry moves to the Completed section, and completed fires, once,
## as it happens (QuestComplete puts the news on screen). Its objective is
## what came of it and its "rewards" are listed under that.
##
## Every other stage has a "hint": plainly, how to do it and where. One that's
## up to you has "options", each with who (or what) it is, the "short" of what
## comes of it, for the screen, and the "outcome" in full, for the journal and
## the conversation itself. "person" and "area" are where QuestTracker's CHOOSE
## markers go; "if" and "unless" are flags (DialogueState).
##
## One quest at a time is the current one (current()), which is what's on
## screen. That's whichever last moved on, until the player picks one (track()):
## then it's theirs until it's finished.

## A quest started or moved on. `started` is true for a brand new quest.
signal updated(quest_id: String, started: bool)
## A save has been loaded and the world put back as it was: time to work
## out waypoints again, quietly. Nothing has started or moved on.
signal restored
## The player's asked to follow this one (track()).
signal tracked(quest_id: String)
## A quest was finished, just after updated.
signal completed(quest_id: String)

const CATEGORY := "Quests"
const COMPLETED_CATEGORY := "Completed"

## Quests by id. Stages run in order; each has the on-screen objective, the
## place it's about and the journal text, in the survivor's own voice.
const QUESTS := {
	"get_home": {
		"title": "Get home",
		"stages": [
			{
				"id": "take_lift",
				"objective": "Take the hab lifts up to Floor 15",
				"hint": "Cross the atrium to the lift hall and try the lift doors.",
				"place": "Hab lift lobby, north side",
				"text": "Twelve hours on the line at the Dagbore foundry, and the walk back across the Sector took another two. Home's up on Floor 15, where the family will be waiting up.\n\nThe hab lifts are across the atrium, in the lobby on the north side. Up, wash the soot off, eat, sleep. Same as every night.",
			},
			{
				"id": "find_way_up",
				"objective": "Find another way up to Floor 15",
				"hint": "The stair starts at the archway on the east concourse.",
				"place": "Hab lift lobby, north side",
				"text": "The lifts are out, all three of them, and have been for three nights. The lift office says it's a technical failure in Floor 4's systems. Half the block's stood outside shouting, because the only other way home goes through floors that belong to somebody. Fifteen of them, and no way to get there that doesn't mean climbing.\n\nThere's a stair hall off the east concourse. If it isn't sealed, that's the way up.",
			},
			{
				"id": "keep_climbing",
				"objective": "Keep climbing to Floor 15",
				"hint": "The Kings' stair is on the west side of the first-floor gallery and costs 20 Kin. Brick's stair goes on to Floor 3, and the Boyz' stair to Floor 4. Nobody above that is opening their doors yet.",
				"place": "First floor gallery",
				"text": "Made it off the ground floor. Fourteen more to go, and everything up to floor two is Kings country. Nobody down here agrees whose floor three is.\n\nKeep moving, keep your head down and find the next stair. The family's waiting.",
			},
		],
	},
	# Brask's first job for the Kronos Kings (KingsCutQuest, Laundrette).
	"kings_cut": {
		"title": "The Kings' cut",
		"stages": [
			{
				"id": "collect",
				"objective": "Collect the Kings' money from the laundrette on Floor 1",
				"hint": "Talk to Fenn at his booth.",
				"place": "Fenn's Wash & Fold, Floor 1, south gallery",
				"text": "Brask, the Crown who runs the Kronos Kings' gym, has a job for me. Fenn keeps the laundrette on the first floor, south side, and owes the Kings three weeks. He says the machines ate it.\n\nGo and get it. Do this right and the Kings might start treating me like something better than a rat.",
			},
			{
				"id": "break_in",
				"objective": "Pick the lock on Fenn's booth and take the money",
				"hint": "You need a lockpick for the booth door.",
				"place": "Fenn's Wash & Fold, Floor 1, south gallery",
				"text": "Fenn won't pay. He sits behind armoured glass with a deadlock on his booth door and laughs at me through the grille.\n\nA lock's only a lock. Pick it, go in, and take the Kings' money off him.",
			},
			{
				"id": "return",
				"objective": "Take the laundrette takings to Brask in the gym",
				"hint": "Talk to Brask, on the throne under the scoreboard.",
				"place": "Kronos Kings' gym, Floor 2",
				"text": "Fenn's cash box: three weeks of dues and a tally slip with KINGS written across the bottom. He gave it up in the end.\n\nBrask is in the gym on Floor 2, up the Kings' stair.",
			},
			{
				"id": "done",
				"complete": true,
				"objective": "Brask got his money, and the Kings know your face",
				"rewards": ["2 Kronos", "Kronos Kings standing"],
				"place": "Kronos Kings' gym, Floor 2",
				"text": "Brask took the money without counting it and paid me in Kronos, the Kings' own stim. One pin before a fight and I'll hit like a King, he says. It'll leave me parched after.\n\nThere's more work for someone who gets it done, he says. And maybe a place.",
			},
		],
	},
	# Brask's trial for a place in the gang (KingsTrialQuest, KingsBout).
	"kings_trial": {
		"title": "A place in the Kings",
		"stages": [
			{
				"id": "fight",
				"objective": "Beat Eleventy in the end pit",
				"hint": "Talk to Eleventy by the end pit when you're ready. Fists only.",
				"place": "Kronos Kings' gym, Floor 2",
				"text": "Brask says there's a place in the Kronos Kings for me, if I can stand up in a pit. Until I've shown him that, I don't get to fight in them.\n\nSo it's a matched fight. A Rep called Eleventy, about my weight, in the end pit by Brask's dais. Fists only. Nobody dies and nobody stops until one of us can't get up. If it's me, I can go again.\n\nBrask says Eleventy reaches for a pin when he's losing. Hit him while it's in his hand and he'll drop it.",
			},
			{
				"id": "report",
				"objective": "See what Brask has to say",
				"hint": "Talk to Brask, on the throne under the scoreboard.",
				"place": "Kronos Kings' gym, Floor 2",
				"text": "Eleventy went down and stayed down, and a room full of Kings shouted about it. I don't think they minded which of us it was. They seem to mind now.\n\nBrask saw all of it. He wants a word.",
			},
			{
				"id": "done",
				"complete": true,
				"objective": "You're a Rep of the Kronos Kings, and the pits are open to you",
				"rewards": ["40 Kin", "Kings' colours", "Kronos Kings standing"],
				"place": "Kronos Kings' gym, Floor 2",
				"text": "I'm a Rep. Bottom rung, Brask says, but it's their ladder. He gave me the red rag and a cut of what the room had bet on me to lose.\n\nReps fight Reps, so the pits are open to me now. He'll have a name for me soon. Past that there's the King himself, somewhere on this floor with his stills, and Brask says he's going to hear about me.\n\nI came up here looking for the stairs home.",
			},
		],
	},
	# Mending the lights in Crake's sleep pods (BadWiringQuest, SleepPods).
	"bad_wiring": {
		"title": "Bad wiring",
		"stages": [
			{
				"id": "investigate",
				"objective": "Find out what's wrong with the wiring behind the sleep pods",
				"hint": "Go out of Crake's back shutter and across the service corridor. It's the first door.",
				"place": "Maintenance bay, behind the sleep pods, north side",
				"text": "Crake rents beds in drawers on the north concourse, and the lights in them won't stay on. He says it's the wiring in the maintenance bay behind the shop. He went to look, heard something scratching and came straight back in.\n\nForty Kin to sort it out. He's opened the back shutter: across the service corridor, first door.",
			},
			{
				"id": "kill_rats",
				"objective": "Kill the Sub-Rats chewing the cables",
				"hint": "They hiss just before they jump.",
				"place": "Maintenance bay, behind the sleep pods, north side",
				"text": "Rats. Except rats are the size of a boot, and these are the size of a dog. Blue-grey, spines all down the back, a tail like a bundle of wire. Sub-Rats, up out of the sumps and eating Crake's cables.\n\nThey're fast. They hiss just before they jump.",
			},
			{
				"id": "report",
				"objective": "Tell Crake about the Sub-Rats",
				"hint": "Talk to Crake at his counter. He may have new cable.",
				"place": "Sleep pods, north concourse",
				"text": "Both Sub-Rats are dead. The cable run's a mess: chewed clean through in two places. Killing them hasn't put the lights back on.\n\nCrake ought to know, and he might have something to mend it with.",
			},
			{
				"id": "rewire",
				"objective": "Replace the chewed cables in the maintenance bay",
				"hint": "Fit a length of cable at each of the two breaks.",
				"place": "Maintenance bay, behind the sleep pods, north side",
				"text": "Crake dug out two lengths of armoured cable from the old cold plant. There are two places where the rats went right through. Pull the chewed bit, clip in the new one.",
			},
			{
				"id": "collect",
				"objective": "Tell Crake his lights are fixed",
				"hint": "Talk to Crake at his counter for your 40 Kin.",
				"place": "Sleep pods, north concourse",
				"text": "New cable in both places, and the junction box has stopped spitting. The pod lights should be steady.\n\nTime to go and see Crake about my money.",
			},
			{
				"id": "done",
				"complete": true,
				"objective": "Crake's lights are steady, and nothing's chewing on them",
				"rewards": ["40 Kin", "Half-price sleep pods"],
				"place": "Sleep pods, north concourse",
				"text": "Crake paid up, and he'll let me have a pod for half price from now on.\n\nSub-Rats don't come this far up, he says. Something must have moved them.",
			},
		],
	},
	# The first shift for Dagbore (DagboreShift, DagboreDepot, DeepShaft).
	"shaft_seven": {
		"title": "The lost crew",
		"stages": [
			{
				"id": "report",
				"objective": "Report to Vetch at the transit gate",
				"hint": "Talk to Vetch and say you're ready.",
				"place": "Transit gate, south side",
				"text": "I've put my thumb to Dagbore's glass. Deep Shaft 7, fifteen Kin a shift. The board wants a whole new crew for Shaft 7, and doesn't say what became of the last one.\n\nA crew boss called Vetch is waiting at the transit gate. The one that's welded shut.",
			},
			{
				"id": "kit",
				"objective": "Draw a pick from the depot stores",
				"hint": "The stores hatch is on the left.",
				"place": "Dagbore Depot 9",
				"text": "The gate was never welded. Dagbore open it when they want somebody, and shut it after.\n\nThis is Depot 9, where they sort hands into carriers and carriers into holes. Vetch is walking me to the stores for a lamp and a pick.",
			},
			{
				"id": "cage",
				"objective": "Take the cage down Deep Shaft 7",
				"hint": "It's at the far end of the depot, under the big wheel.",
				"place": "Dagbore Depot 9",
				"text": "One pick, on credit. The cage is at the far end of the depot, under the big wheel. Eleven kilometres down.",
			},
			{
				"id": "dig",
				"objective": "Open up the main drive",
				"hint": "Break the rockfalls with your pick. Steam in the way has a valve somewhere behind you.",
				"place": "Deep Shaft 7",
				"text": "Three falls between the cage and the face, Vetch says, and nothing running since the last crew went. Get the drive open, come back for my pay.\n\nNobody's said what brought the roof down.",
			},
			{
				"id": "power",
				"objective": "Start the generator at the chasm",
				"hint": "Work the generator on this side of the chasm, then cross the bridge.",
				"place": "Deep Shaft 7, the great chamber",
				"text": "The steam's off. Past it the drive just stops being a drive. There's a hole in the floor with a glow at the bottom of it, and I can't see the roof.\n\nThere's a bridge, and it's up. There's a generator on this side.",
			},
			{
				"id": "blast",
				"objective": "Blow the great rockfall",
				"hint": "Take a charge from the crate, set it on the fall, and get well back.",
				"place": "Deep Shaft 7, past the chasm",
				"text": "The lights are on and the bridge is down, and now I know how big it is in here I liked it better before.\n\nThe next fall's too big for a pick. There's a crate of cutting charges on this side of it. Set one, and be somewhere else.",
			},
			{
				"id": "last_fall",
				"objective": "Dig out the last rockfall",
				"hint": "Break it with your pick.",
				"place": "Deep Shaft 7, past the chasm",
				"text": "One more between me and the face. This one's the right size for a person.",
			},
			{
				"id": "rats",
				"objective": "Kill the Sub-Rats in the dark",
				"hint": "They hiss just before they jump.",
				"place": "Deep Shaft 7, the face",
				"text": "The last fall came down and the lights went with it. There's something at the face. Several somethings.\n\nThe crew's lamps are still on up there, standing in a row on the floor.",
			},
			{
				"id": "tapping",
				"objective": "Find out who's knocking behind the rock",
				"hint": "Dig through the fall at the far end, past the face.",
				"place": "Deep Shaft 7, past the face",
				"text": "The rats are dead, and now that it's quiet I can hear it. Three knocks, a gap, three knocks. From behind the fall at the far end.\n\nRats don't count to three.",
			},
			{
				"id": "answer",
				"objective": "Go back up and decide what to tell Vetch",
				"hint": "Ride the cage back up and talk to Vetch.",
				"options": [
					{"id": "cover", "who": "Say there's nobody down there", "short": "Crew 41 get away", "outcome": "Crew 41 get home. You're paid 15 Kin, and the Heights trust you more."},
					{"id": "report", "who": "Say where Crew 41 are", "short": "Dagbore pay a bounty", "outcome": "Dagbore drag them back to work. You're paid 40 Kin and more each shift, and the Heights hold it against you."},
				],
				"place": "Dagbore Depot 9",
				"text": "They're alive. Dov Brannick and the last of his crew. Nothing ate them. They put down their lamps, pulled the roof in behind them and stopped working for Dagbore, and most of them have already gone up an old air raise and home.\n\nVetch will want to know what I found. If I say nothing they get away. If I tell him, he pays a bounty.",
			},
			{
				"id": "covered",
				"complete": true,
				"objective": "As far as Dagbore know, the lost crew is dead",
				"rewards": ["15 Kin", "Happy Heights Dwellers standing"],
				"place": "Dagbore Depot 9",
				"text": "I told Vetch there was nobody down there. He looked at me for a good while, wrote the whole crew off in a column and paid me.\n\nThey'll be up the raise and home by now. People in the Heights will hear who kept quiet. There's a shift for me at the gate whenever I want one.",
			},
			{
				"id": "reported",
				"complete": true,
				"objective": "Dagbore have their crew back",
				"rewards": ["40 Kin", "Better pay at Shaft 7", "The Heights won't forget"],
				"place": "Dagbore Depot 9",
				"text": "I told Vetch where they were. He sent wardens down with a cutter and paid me for it, and he shook my hand.\n\nBrannick's crew have been reassigned. He says there'll be more in my packet from now on. Those people had families in the Heights.",
			},
		],
	},
	# The first shift on the foundry line (FoundryShift, FoundryFloor).
	"number_two_ladle": {
		"title": "Number Two ladle",
		"stages": [
			{
				"id": "report",
				"objective": "Report to Vetch at the transit gate",
				"hint": "Talk to Vetch and say you're ready.",
				"place": "Transit gate, south side",
				"text": "Dagbore have me down for the foundry line. Same foundry I've been walking to on day chits for years, except now they've got my thumb.\n\nThe card on the board said the last ladle hand is \"still with us, in a sense\". There's a crew boss called Vetch at the transit gate with a carrier.",
			},
			{
				"id": "kit",
				"objective": "Draw an apron from the depot stores",
				"hint": "The stores hatch is across the hall.",
				"place": "Dagbore Depot 9",
				"text": "Depot 9, where hands get sorted. Mine's the door with the green lamp, but they won't let me through it without an apron. Stores first.",
			},
			{
				"id": "door",
				"objective": "Go through to Foundry 9",
				"hint": "It's on the right-hand wall, under the green lamp.",
				"place": "Dagbore Depot 9",
				"text": "One leather apron, on credit, with somebody's name inked out in the collar. The foundry door's on the right-hand wall.",
			},
			{
				"id": "first_heat",
				"objective": "Work a heat on Number Two line",
				"hint": "The lamp's lit over the next job: melt, skim, pour, stack.",
				"place": "Foundry 9",
				"text": "Melt it, skim it, pour it, stack it. That's a heat, and two of them's a shift. The lamp's lit over whichever job is next.\n\nBerta Kolvane runs the line. She says the ladle is mine now, and didn't say it like a present.",
			},
			{
				"id": "breakout",
				"objective": "Ram the breakout shut with the clay gun",
				"hint": "The clay gun is beside the furnace. Keep off the glowing metal.",
				"place": "Foundry 9, Number Two furnace",
				"text": "The furnace wall's gone low down and there's metal all over the floor. There's a clay gun beside it. Ram the hole shut, and don't stand in it.",
			},
			{
				"id": "second_heat",
				"objective": "Work the second heat",
				"hint": "The lamp's lit over the next job: melt, skim, pour, stack.",
				"place": "Foundry 9",
				"text": "The hole's plugged and the floor's still glowing. Nobody's stopped work. One more heat and that's the shift.",
			},
			{
				"id": "tally",
				"objective": "Decide what to tell Kolvane",
				"hint": "Talk to Berta Kolvane.",
				"options": [
					{"id": "keep", "who": "Say it was slag", "short": "His mother gets no bill", "outcome": "He's only late, so his debt isn't passed on. His mother never hears, and the Heights trust you more."},
					{"id": "hand", "who": "Hand over Sallow's tally", "short": "Dagbore pay you 12 Kin", "outcome": "Dagbore bill his mother for what he owed. You get 12 Kin and better pay, and the Heights hold it against you."},
				],
				"place": "Foundry 9",
				"text": "There was a brass tally in the slag I raked off. SALLOW, E. No. 2 LADLE. The last ladle hand. He never clocked off because he never got out.\n\nIf Kolvane gets it he's dead on shift, and whatever he owed goes to his next of kin. If she doesn't, he's only late.",
			},
			{
				"id": "kept",
				"complete": true,
				"objective": "Emric Sallow is running late",
				"rewards": ["A shift's pay", "Happy Heights Dwellers standing"],
				"place": "Foundry 9",
				"text": "I said it was slag, and she wrote him down as late. Then she looked at the clock while I put the tally in the furnace.\n\nHis mother's on Floor 9. She won't get the bill. She won't get the news, either. There's a shift for me on the line whenever I want one.",
			},
			{
				"id": "handed",
				"complete": true,
				"objective": "Emric Sallow's account is closed",
				"rewards": ["A shift's pay, and 12 Kin", "Better pay at Foundry 9", "The Heights won't forget"],
				"place": "Foundry 9",
				"text": "I gave Kolvane the tally and she gave me twelve Kin. Intake will send somebody up to his mother on Floor 9 with the news, and the four hundred he owed.\n\nThey're putting me on eleven a shift.",
			},
		],
	},
	# Clearing out the Baseline Boozer's toilets (OutOfOrderQuest, BoozerToilets).
	"out_of_order": {
		"title": "Out of order",
		"stages": [
			{
				"id": "go_in",
				"objective": "Go into the toilets at the back of the Baseline Boozer",
				"hint": "It's the door on the back wall, left of the bar.",
				"place": "The Baseline Boozer, south concourse",
				"text": "Goro's toilets have been out of order for a while. The plumbing's the least of it. Something came up through the floor, two of them, and he's bolted the door and turned the jukebox up.\n\nThirty-five Kin to go in and clear them out. He's taken the bolt off. It's the door on the back wall, left of the bar.",
			},
			{
				"id": "clear",
				"objective": "Kill the two Sub-Rats in the toilets",
				"hint": "They hiss just before they jump.",
				"place": "The Baseline Boozer's toilets",
				"text": "Sub-Rats. They've torn the floor open in the far corner and pulled half the wall down for bedding.\n\nThey're low and they're fast. They hiss just before they jump.",
			},
			{
				"id": "report",
				"objective": "Tell Goro his toilets are clear",
				"hint": "Talk to Goro behind the bar for your 35 Kin.",
				"place": "The Baseline Boozer, south concourse",
				"text": "Two dead Sub-Rats on Goro's tiles. The hole they came up goes down a long way, further than a drain ought to.\n\nThirty-five Kin, he said.",
			},
			{
				"id": "done",
				"complete": true,
				"objective": "The Baseline Boozer has toilets again",
				"rewards": ["35 Kin", "A drink on the house every visit"],
				"place": "The Baseline Boozer, south concourse",
				"text": "Goro paid me, and the first one's on the house whenever I'm in. He's bolting a plate over the hole.\n\nOld Tamaki says there are floors under the ground floor, and doors down there with numbers on. I didn't believe him. I've seen the hole now.",
			},
		],
	},
	# "Hold the doors": the lift, in three (LiftQuest). Into the motor room, and
	# what it runs on.
	"motor_room": {
		"title": "Hold the doors: The motor room",
		"stages": [
			{
				"id": "key",
				"objective": "Get the motor room key from Jakob",
				"hint": "Ask Jakob for it, or take it off the nail board in his rooms. If he's dead, Nan Tallow on Floor 4 has it.",
				"place": "The Boyz' front, Floor 3",
				"text": "Ines Vold has been over the lifts with her ear. Lift one's sound. It only wants power, and the thing that gives it power is in the motor room, behind the shafts on Floor 4, and that's locked.\n\nShe thinks Jakob has the key and won't say so. He had the shafts plated over before he'd got his boots off. He's afraid of what might come down. I can ask him, or I can find where he keeps it.",
			},
			{
				"id": "lock",
				"objective": "Try the key in the motor room door",
				"hint": "The door is in the gap behind the lift shafts.",
				"place": "The run, Floor 4",
				"text": "A long key on a green tag. MOTOR RM. The door's in the run, the two-metre gap behind the lift shafts.",
			},
			{
				"id": "deck",
				"objective": "Ask Ma Spanner for something to open a Digi-Lock",
				"hint": "Bring her 1 circuit board and 2 copper coils. Arata Denki on the ground floor sells both.",
				"place": "Workshop, Floor 3",
				"text": "The key doesn't fit, because the lock's been changed. There's a Digi-Lock in the door now, white and brand new, and somebody's ground the maker's badge off it. It's left a bright patch, a funny shape. Six sides, and something hanging off the bottom?\n\nMa Spanner on Floor 3 makes things. She'll want a circuit board and two copper coils. Arata Denki on the ground floor sells both.",
			},
			{
				"id": "hack",
				"objective": "Hack the Digi-Lock on the motor room",
				"hint": "Use the hacking deck on the white lock behind the lift shafts.",
				"place": "The run, Floor 4",
				"text": "It's the lid of a bread bin with a board in it, and it'll open any Digi-Lock there is. She's scratched MA'S on the back.",
			},
			{
				"id": "power",
				"objective": "Find the lift some power",
				"hint": "Use the board on the end wall. It says who loses out before you throw anything.",
				"place": "Motor room, Floor 4",
				"text": "I'm in. The machine's beautiful. Whoever changed the lock took the feed out as well, neatly, and taped the ends.\n\nThere's a board on the end wall with three feeds on it that could be put to the lift instead. Somebody's on the end of every one of them.",
			},
			{
				"id": "ride",
				"objective": "Ride the lift",
				"hint": "Step into lift one and pick a floor on its panel.",
				"place": "Lift lobby, Floor 4",
				"text": "I threw it. The wheel went round. Somewhere, somebody's lights went out, and nobody knows it was me.\n\nLift one's moving for the first time since that night. I ought to go and stand in it.",
			},
			{
				"id": "done",
				"complete": true,
				"objective": "Lift one is running",
				"rewards": ["A lift between floors", "A hacking deck that opens any Digi-Lock", "Jakob's Boyz standing"],
				"place": "Lift one",
				"text": "It works. There's a window in the back, and you can see the whole block go by.\n\nIt opens on the ground and on Floor 4. Every other landing has somebody stood on it who wants something.",
			},
		],
	},
	"every_floor": {
		"title": "Hold the doors: Every floor wants something",
		"stages": [
			{
				"id": "queue",
				"objective": "Find somebody who can make the crowd queue",
				"hint": "Talk to Kiku Hanada and tell her about the lift.",
				"place": "Residents' Association, ground floor",
				"text": "Everybody in the block wants to be in that lift, and it holds eight. Somebody's going to get hurt at those doors.\n\nIf anyone can make these people stand in a line, it's Kiku Hanada at the Residents' Association. She'll have a number for them.",
			},
			{
				"id": "two",
				"objective": "Pay the Kings' toll for the Floor 2 landing",
				"hint": "Talk to the toll man at the gate behind the Kings' barrack. It's 20 Kin.",
				"place": "Lift bay, Floor 2",
				"text": "The Kings have put a gate across their landing, and a man with a tin. Twenty Kin, and it's open for good. Or be somebody they like.",
			},
			{
				"id": "three",
				"objective": "Cut open the landing on Floor 3",
				"hint": "Use the cutter on the plated doors while nobody's shooting. The Boyz ring a bell for the kettle.",
				"place": "Lift lobby, Floor 3",
				"text": "Jakob had the doors on three plated over. The Boyz have a cutter. It takes a while and it lights you up like a shop window, so not while they're shooting. When they break for the kettle, or when they've stopped for good.",
			},
			{
				"id": "done",
				"complete": true,
				"objective": "Lift one stops at every landing it can",
				"rewards": ["The lift stops on the ground, 2, 3 and 4", "Karma", "Heights dwellers standing"],
				"place": "Lift one",
				"text": "Ground, two, three and four. Above that they've bolted their doors from the inside. They heard what happened on Floor 4, and nobody up there's opening up till somebody tells them it's over.",
			},
		],
	},
	"who_signed": {
		"title": "Hold the doors: Who signed for it",
		"stages": [
			{
				"id": "meet",
				"objective": "Meet the cargo lift after curfew",
				"hint": "Wait by the cargo lift after ten at night, and open its gate when it comes down.",
				"place": "Lift hall, ground floor",
				"text": "Percy Lund in the lift office showed me a booking sheet. The night it all stopped, two people took the cargo lift up to Floor 4. \"Livestock inspection. 41 head.\" Dagbore's stamp, only it isn't.\n\nTwo went up and one came down. There's still a car booked out, with something in it about as heavy as a man. Now it's got power, it'll come down by itself, after ten at night.",
			},
			{
				"id": "badge",
				"objective": "Find out whose badge was ground off",
				"hint": "Look at the lit advertisement in the lift hall, or ask a chemist.",
				"place": "Happy Heights",
				"text": "A technician in a sealed white suit, three days dead. The seal had gone at the neck. Empty gas bottles. A camera on a stand, pointed at nothing now. And a case, with a brochure in it.\n\nThere's a patch ground off everything they had with them, always the same shape: six sides, with a drop hanging out of the bottom. It was on the motor room lock too. They don't want anybody to see it. So somewhere they must be showing it off. Or I could ask a chemist: Doc Pell on two, or that man at Morami.",
			},
			{
				"id": "pell",
				"objective": "Ask a chemist what was in the bottles",
				"hint": "Ask either of them: \"What was in these?\"",
				"place": "Doc Pell, Floor 2, or Morami",
				"text": "It was on a wall the whole time, lit up, with a smiling family on it. DRAX INDUSTRIES. PROUD SUPPLIERS TO HOUSE TAKAHASHI.\n\nA chemist could tell me what they were supplying. Doc Pell, in the Kings' labs, or Renji Seto at Morami.",
			},
			{
				"id": "rep",
				"objective": "Decide who sees the proof",
				"hint": "The first person you show it to settles it. Go near anybody marked CHOOSE to read what may come of it.",
				"options": [
					{"id": "jakob", "who": "Jakob", "where": "Floor 3, north side", "area": "floor_three", "person": "three_jakob", "unless": "jakob_dead", "short": "ends the war", "outcome": "The war on Floor 3 should stop. Jakob's Boyz will owe you most, and the Kings a little. The rest of the block isn't told."},
					{"id": "nan", "who": "Nan Tallow", "where": "4-03, Floor 4", "area": "floor_four", "person": "four_tallow", "if": "jakob_dead", "short": "ends the war", "outcome": "She can call the Boyz off, so the war on Floor 3 should stop. The Boyz will owe you most. The rest of the block isn't told."},
					{"id": "tannis", "who": "Tannis", "where": "Floor 3, south side", "area": "floor_three", "person": "three_tannis", "unless": "tannis_dead", "short": "ends the war", "outcome": "The war on Floor 3 should stop. The Kronos Kings will owe you most, and the Boyz a little. The rest of the block isn't told."},
					{"id": "king", "who": "Maximus Vell", "where": "The Court, Floor 2", "area": "floor_two", "person": "kings_king", "short": "ends the war", "outcome": "The King can call his side off, so the war on Floor 3 should stop. The Kronos Kings will owe you most. He may forget why."},
					{"id": "fude", "who": "Fude", "where": "Daily Tile, ground floor", "area": "megablock", "person": "fude", "short": "tells the whole block", "outcome": "Everybody in the block learns what Drax did, and the Heights trust you more. The war on Floor 3 goes on for now."},
					{"id": "seto", "who": "Renji Seto", "where": "Morami, ground floor", "area": "megablock", "person": "seto", "short": "200 Kin, Morami's favour", "outcome": "Morami pay you 200 Kin and ruin Drax for their own ends. The block isn't told, and the war on Floor 3 goes on for now."},
					{"id": "ashgrove", "who": "The man from Drax", "where": "Lift hall, by day", "area": "megablock", "person": "drax_rep", "short": "500 Kin, buries it", "outcome": "Drax pay you 500 Kin and a gun you can't buy, and take the only proof. Nobody else can ever be shown it, and it weighs on your Karma."},
				],
				"place": "Floors 2 and 3, and the ground floor",
				"text": "It was a demonstration. Forty-one people, so that somebody could show a list of buyers how long it takes. House Takahashi's at the top. There's to be a second one, on a hab floor. The number's torn off.\n\nDrax will send somebody for that case. He'll be down by the lifts in the morning, and he'll have soldiers with him.\n\nI've the only copy. Jakob thinks he's fighting for a reason, and so does Tannis across from him. Either of them would stop if they read this. Fude would put it on every screen in the block. Morami would pay. So would Drax.",
			},
			{
				"id": "done",
				"complete": true,
				"objective": "Somebody knows who did it",
				"rewards": ["Depends who you told"],
				"place": "Happy Heights",
				"text": "It's out of my hands now.\n\nThere's a second demonstration coming. A hab floor, and I don't know which. Floor 15's a hab floor.",
			},
		],
	},
	# Across the dark side of Floor 4, to start the fan (NightShiftQuest, NightWatch).
	"night_shift": {
		"title": "Night shift",
		"stages": [
			{
				"id": "run",
				"objective": "Get through the plate in the boiler hall",
				"hint": "Talk to Peg by the plate, and put the respirator on first.",
				"place": "Boiler hall, Floor 4",
				"text": "Three nights ago somebody stopped the big fan on Floor 4 and something got into the air. The whole night crew were the other side of it. Jakob's Boyz welded the deck shut with them still in there. They're not themselves, Nan Tallow says, and didn't say what they are.\n\nStart the fan and the gas clears. She's given me a respirator and four filters. Three or four minutes each. Peg minds a plate at the back of the boiler hall that lets into the run, behind the lifts. They can't see. They can hear a shoelace. Crouch, go slow, and stop when they stop.",
			},
			{
				"id": "light",
				"objective": "Throw the three breakers in the switchroom",
				"hint": "They hunt by sound. Crouch, go slow, and stop when they stop.",
				"place": "Switchroom, Floor 4",
				"text": "The bar's down behind me. The run goes along behind the lift shafts in the dark and comes out in the switchroom. Three breakers and the power's back.\n\nThere's something in there. I can hear tapping, and then I can hear it on the wall.",
			},
			{
				"id": "crank",
				"objective": "Find the fan's hand crank in 4-31",
				"hint": "4-31 is the foreman's room, round on the south side.",
				"place": "The Rows, south side, Floor 4",
				"text": "Light. I liked it better before I could see.\n\nI've seen what they are now. They were people.\n\nThe fan's belt has to be wound on by hand before it'll start, and the crank hangs in the shift foreman's room: 4-31, on the Rows, round on the south side. That's where they slept.",
			},
			{
				"id": "air",
				"objective": "Wind on the fan belt and start the fan",
				"hint": "Wind the belt on three turns, then press the button. Have somewhere to hide.",
				"place": "Air hall, east side, Floor 4",
				"text": "I've got the crank. All the beds on the Rows are empty now.\n\nThree turns and then the button. Every one of them will hear it, and it takes a while to get up to speed. Have somewhere to be.",
			},
			# (From when the stair to five was the end of it: for old saves.)
			{
				"id": "stair",
				"objective": "Tell Nan Tallow what happened",
				"hint": "She's in 4-03, on the Boyz' side.",
				"place": "4-03, Floor 4",
				"text": "The fan's running. Nan Tallow ought to know.",
			},
			{
				"id": "report",
				"objective": "Tell Nan Tallow what happened",
				"hint": "She's in 4-03, on the Boyz' side. The door in the west weld is the short way.",
				"place": "4-03, Floor 4",
				"text": "The belt caught, the gas went, and they screamed. All of them at once. Then they dropped, one after another, till there was only the fan.\n\nIt was the gas that was keeping them up. I didn't know. I don't think Nan Tallow did. She's in 4-03, on the Boyz' side. There's a door in the west weld with the bar on my side of it.",
			},
			{
				"id": "tell",
				"objective": "Tell Ines Vold the deck's clear",
				"hint": "Ines is at the dials, along the row from Nan.",
				"place": "Plant control, Floor 4",
				"text": "I told her. She said it was a kindness with a terrible face on.\n\nSomebody did this. There were crates, with the marks scraped off. There was a man in a good suit, taking notes. Nobody'll say a name.\n\nIt was Ines on the dials who ran the lifts. She'll want to know she can get at them.",
			},
			{
				"id": "done",
				"complete": true,
				"objective": "The air's clean on Floor 4, and nobody's left on the night shift",
				"rewards": ["Kin, for a holiday", "Jakob's Boyz standing", "A respirator"],
				"place": "Plant control, Floor 4",
				"text": "The Boyz are going in to fetch their people out. Nan Tallow's saying the names.\n\nThe lift drive's on that deck. There's no power to it, the motor room's locked, and the key's gone. Ines wants a day to look it over and write a list, and then she'll want me. If she gets a car moving, it's the whole block in a minute.",
			},
		],
	},
	# Down that hole: what's driving the Sub-Rats up (BelowBaselineQuest, Sewers).
	"do_not_feed": {
		"title": "Do Not Feed Bodies",
		"stages": [
			{
				"id": "ticket",
				"objective": "Ask Bett at the wash house about the ticket",
				"hint": "The wash house is off Tile Street. Talk to Bett Marrow.",
				"place": "Behind the flats, Floor 1",
				"text": "There's a man in the refuse chute, head first, in a very good coat. He didn't climb in.\n\nHe had a wash house ticket in his pocket, and a key somebody had filed by hand. The wash house is just along from here. Somebody did his shirts.",
			},
			{
				"id": "porter",
				"objective": "Ask the porters who sent something heavy to the chute",
				"hint": "Garrow and Bolt push handcarts up and down the tunnels all day. Listen for the shouting.",
				"place": "Behind the flats, Floor 1",
				"text": "Corvin Tesk. He collected the rents along the landing, and he carried keys to half of it. Bett went white when I said the chute, and told me it was the steam.\n\nShe says nothing heavy moves through here without one of the porters moaning about it.",
			},
			{
				"id": "door",
				"objective": "Find the one door on the Lines",
				"hint": "The Lines is the lane full of washing at the far end of Tile Street. Use the dead man's key.",
				"place": "Behind the flats, Floor 1",
				"text": "Garrow carried a rug to the chute, late one night, tied up with washing line. The girl who gave it him paid in little coins. Nobody down there owns a rug.\n\nHe wouldn't say her name. He did say there's only one door on the Lines, and I've got a key.",
			},
			{
				"id": "nell",
				"objective": "Talk to Nell Arkin",
				"hint": "Nell works at the wash house, at the end tub.",
				"place": "Behind the flats, Floor 1",
				"text": "It's Nell's room. There was a chair broken by the door, where she'd wedged it under the handle, and it hadn't held. There was a flat iron on the floor, and his hat was on the peg. He'd hung it up.\n\nShe's the one at the end tub who keeps washing the same shirt.",
			},
			{
				"id": "choose",
				"objective": "Decide what happens to Nell",
				"hint": "Talk to Nell, to Bett, or to Kiku Hanada at the Residents' Association on the ground floor.",
				"options": [
					{"id": "key", "who": "Give Nell the key", "short": "She goes home", "outcome": "Nell gets the only copy of her key, and goes home. Nobody asks about the man in the chute.", "area": "megablock", "person": "tun_nell", "spot": Vector2(17.0, 36.0)},
					{"id": "money", "who": "Take Bett's savings", "short": "Bett pays you 55 Kin", "outcome": "Bett pays you 55 Kin to keep quiet. It was for her knees. Nell stays, and they both know.", "area": "megablock", "person": "tun_bett", "spot": Vector2(14.0, 35.0)},
					{"id": "tell", "who": "Tell Kiku Hanada", "short": "Nell's taken away", "outcome": "You get 20 Kin. Nell's taken away, and the Heights hold it against you.", "area": "megablock", "person": "hanada"},
				],
				"place": "Behind the flats, Floor 1",
				"text": "He had a copy of her key. He let himself in at night and sat on the end of her bed, and nobody came when she called. The last time, the iron was hot.\n\nShe isn't going to run. She's just waiting to find out what sort of person I am.",
			},
			{
				"id": "kept",
				"complete": true,
				"objective": "Nell Arkin sleeps with her door locked",
				"rewards": ["Happy Heights Dwellers standing"],
				"place": "Behind the flats, Floor 1",
				"text": "I gave her the key. She asked if it was the only one, and I said it was, and she went home. That's all she wanted to do. Shut a door.\n\nThe chute's been emptied. Nobody's asked me anything.",
			},
			{
				"id": "paid",
				"complete": true,
				"objective": "Nobody's talking about Corvin Tesk",
				"rewards": ["55 Kin"],
				"place": "Behind the flats, Floor 1",
				"text": "Bett gave me what was in the tin, and I never saw a thing. She'd been saving for her knees.\n\nNell's still at the end tub. She doesn't look up when I go by.",
			},
			{
				"id": "told",
				"complete": true,
				"objective": "Nell Arkin's gone",
				"rewards": ["20 Kin"],
				"place": "Behind the flats, Floor 1",
				"text": "I told Hanada, and Hanada sent a form, and two men came to the wash house in the middle of a morning. Nell asked Bett to finish the sheets.\n\nIt was Hanada who'd signed for Tesk's keys. She says she's stopped giving them out.",
			},
		],
	},
	"three_knocks": {
		"title": "Three Knocks",
		"stages": [
			{
				"id": "knock",
				"objective": "Knock on the loose panel in the shrine",
				"hint": "The shrine is off the Flues. The panel's by the back pew, on the left as you face the altar.",
				"place": "Behind the flats, Floor 1",
				"text": "Something in the shrine's wall knocks three times at night. Brother Ansel knocked back, and it answered him, and he's been crying on strangers ever since.\n\nIt's by the back pew, low down.",
			},
			{
				"id": "panel",
				"objective": "Take the panel off",
				"hint": "Use the panel again.",
				"place": "Behind the flats, Floor 1",
				"text": "I knocked three times, and something knocked three times back. That wasn't pipes.\n\nThe screws on that panel are only pushed in.",
			},
			{
				"id": "wen",
				"objective": "Find out who's in the wall",
				"hint": "Talk to the man behind the panel, and ask where he could go.",
				"place": "Behind the flats, Floor 1",
				"text": "It's a man. Wen Harrow, out of Deep Shaft 7. He climbed an old air raise with his back on one side and his boots on the other, and came out in the gap behind the shrine, and there he's stayed. They've been leaving him bread. He only knocked so that something would knock back.",
			},
			{
				"id": "choose",
				"objective": "Decide what to do about Wen",
				"hint": "Talk to Wen to walk him out or to keep him there. The Dagbore man is on Tile Street by day and at the north door by night.",
				"options": [
					{"id": "home", "who": "Walk Wen home", "short": "Cole gets a lodger", "outcome": "You get him past the Dagbore man and out to the landing, and he goes to live with Harker Cole. The shrine goes quiet.", "area": "megablock", "person": "tun_wen", "spot": Vector2(24.9, 26.4)},
					{"id": "keep", "who": "Keep him in the wall", "short": "The shrine keeps its miracle", "outcome": "Wen stays, and says goodnight to them through the wall. The shrine fills up. Somebody else will have to tell Harker Cole.", "area": "megablock", "person": "tun_wen", "spot": Vector2(24.9, 26.4)},
					{"id": "sell", "who": "Tell the Dagbore man", "short": "Dagbore pay 45 Kin", "outcome": "You're paid 45 Kin, and Dagbore take Wen back down. The shrine, and the Heights, hold it against you.", "area": "megablock", "person": "tun_watcher"},
				],
				"place": "Behind the flats, Floor 1",
				"text": "He was next to Harker Cole's boy when the roof came down. Dav had hold of his sleeve, and was telling him about the lamp his dad leaves in the window. Wen promised to go and say so. It's just along the landing, and he can't get out of the wall.\n\nDagbore have a man watching the ways out. And there's a room full of people next door who've never been so happy.",
			},
			{
				"id": "home",
				"complete": true,
				"objective": "Everybody's in",
				"rewards": ["Happy Heights Dwellers standing"],
				"place": "Flat 1-15, Floor 1",
				"text": "Wen's out. He stood at the end of the landing with his hand over his mouth, looking at a lamp in a window, and then he went and knocked. Three times.\n\nThe shrine's gone quiet. Ansel still leaves the crusts out.",
			},
			{
				"id": "sold",
				"complete": true,
				"objective": "There's nobody in the wall",
				"rewards": ["45 Kin", "Dagbore standing"],
				"place": "Behind the flats, Floor 1",
				"text": "They walked down the aisle with their helmets on. Wen said sorry to everybody on the way out.\n\nThe man on the door said I'd feel funny about it for a day or two.",
			},
			{
				"id": "kept",
				"complete": true,
				"objective": "It says goodnight to them",
				"rewards": ["The shrine fills up"],
				"place": "Behind the flats, Floor 1",
				"text": "The panel's back on. He's warm, he's fed, and he does a long one of a night: goodnight, God bless, mind the step. They clap.\n\nHe asked me to tell Harker Cole about the sleeve. I ought to do that.",
			},
		],
	},
	"the_whistle": {
		"title": "The Whistle",
		"stages": [
			{
				"id": "informer",
				"objective": "Find out who's telling Dagbore about the market",
				"hint": "Ask the children, and ask the Kings' rep in the den. Nobody minds what they say in front of a child.",
				"place": "Behind the flats, Floor 1",
				"text": "The children whistle, and the whole night market's gone in the time it takes to say so. It never used to happen. Now Dagbore come every night, straight to it.\n\nDolly Marsh thinks somebody's talking, and that it's somebody who's stood there and eaten her soup. She wants to know who. She sort of doesn't.",
			},
			{
				"id": "choose",
				"objective": "Decide what to do about L. Pride",
				"hint": "Talk to Dolly at the night market after curfew, or to Rep Tibbs in the Kings' den.",
				"options": [
					{"id": "free", "who": "Tell Dolly who it is", "short": "The market stays free", "outcome": "Pride leaves in the night. No more raids, and nobody takes a cut. The Heights trust you more.", "area": "megablock", "person": "tun_dolly", "spot": Vector2(27.4, 28.6)},
					{"id": "false", "who": "Have Dolly lie to him", "short": "Dagbore watch the wrong stairs", "outcome": "Pride tells Dagbore the wrong place for ever more. The market moves down to the Sump, and its feet are always wet.", "area": "megablock", "person": "tun_dolly", "spot": Vector2(27.4, 28.6)},
					{"id": "kings", "who": "Give him to the Kings", "short": "30 Kin, and the Kings get a fifth", "outcome": "No more raids, and you're paid 30 Kin. The Kings put a man at the market and take a fifth of everything.", "area": "megablock", "person": "tun_tibbs", "spot": Vector2(32.0, 47.5)},
				],
				"place": "Behind the flats, Floor 1",
				"text": "L. Pride, from the landing. Very ordinary, with a very neat mat. He stands in the red light in the Alley and hums, and his coat's a tape recorder. Dagbore give him three Kin a name.\n\nDolly would want to know. So would the Kings, who've been after a cut of the market since it started. Or nobody has to scare him off at all.",
			},
			{
				"id": "free",
				"complete": true,
				"objective": "The market's nobody's but theirs",
				"rewards": ["Happy Heights Dwellers standing", "No more raids"],
				"place": "The Drip, Floor 1",
				"text": "They put a note under his door with every one of their names on it, so he'd know that they could write as well. He was gone by the morning.\n\nDolly's hung her old shop bell up on a bit of string.",
			},
			{
				"id": "kings",
				"complete": true,
				"objective": "The Kings take a fifth",
				"rewards": ["30 Kin", "Kronos Kings standing", "No more raids"],
				"place": "The Drip, Floor 1",
				"text": "Nobody raids the market now. There's a King on a stool with a tin, and everything's gone up a bit. Tibbs wrote it up in his best handwriting.\n\nDolly still serves me. She doesn't say anything while she does it.",
			},
			{
				"id": "false",
				"complete": true,
				"objective": "Dagbore are waiting by the wrong stairs",
				"rewards": ["Happy Heights Dwellers standing", "The market's in the Sump"],
				"place": "The Sump, Floor 1",
				"text": "Mr Pride was told, very nicely, over a bowl, that they were moving up by the lifts. Dagbore have sat there every night since.\n\nThe market's down in the Sump, ankle deep, laughing itself sick.",
			},
		],
	},
	"nobody_on_shift": {
		"title": "Nobody on Shift",
		"stages": [
			{
				"id": "follow",
				"objective": "Follow the warm pipe out of the boiler room",
				"hint": "Go out of the boiler room's far door into the Bilge, and follow the pipe wrapped in sacking to its end.",
				"place": "Behind the flats, Floor 1",
				"text": "Coke isn't on shift. Nobody is: they cut the crew, and he came back anyway, because somebody had to let her down gently at night. Every evening the pressure drops, and he gets soup thrown at him.\n\nThe warm main leaves through the Bilge, up on the wall, in sacking. It's supposed to stop at the corner. He can't leave her to go and look.",
			},
			{
				"id": "choose",
				"objective": "Decide what to do about the Kings' steam",
				"hint": "Talk to Coke, shut the tap in the Kings' sweat room, or swing the junction over in the Bilge.",
				"options": [
					{"id": "shut", "who": "Shut the Kings' tap", "short": "The heat comes back", "outcome": "The Heights get their heat and trust you more. The Kings' sauna goes cold, and they hold it against you.", "area": "megablock", "spot": Vector2(41.85, 44.1)},
					{"id": "scribe", "who": "Swing the junction over", "short": "Scribe Prakk goes cold instead", "outcome": "The Kings keep their steam, and everybody else gets theirs back. Scribe Prakk, in 1-09, gets a cold bath.", "area": "megablock", "spot": Vector2(41.9, 18.6)},
					{"id": "books", "who": "Get Coke on the books", "short": "Coke gets the coat", "outcome": "Dagbore hire Coke to watch a main that's being stolen from, and bill the Kings for it. The sauna goes cold.", "area": "megablock", "person": "tun_coke", "spot": Vector2(37.0, 7.0)},
				],
				"place": "Behind the flats, Floor 1",
				"text": "It doesn't stop at the corner. It goes through the wall and into the Kings' den, and comes out as a sauna. Half the landing's chipping ice off the inside of its windows so that two lads can sit in a towel.\n\nThere's a wheel on it in there. There's a junction in the Bilge, where it goes past the Scribe's. And there's Coke, who's never been on the books.",
			},
			{
				"id": "tell",
				"objective": "Tell Coke to look at his needle",
				"hint": "Coke's in the boiler room, off the Flues.",
				"place": "Behind the flats, Floor 1",
				"text": "It's done. He'll have felt it before I get there.",
			},
			{
				"id": "shut",
				"complete": true,
				"objective": "The Kings are cold, and nobody else is",
				"rewards": ["Pipe wrench", "12 Kin", "Happy Heights Dwellers standing"],
				"place": "Boiler 1-NE, Floor 1",
				"text": "Every tap on the landing's running hot. Coke had something in his goggles.\n\nThere's a cold sauna next to the den, and two Kings in towels trying to work out whose fault it is.",
			},
			{
				"id": "scribe",
				"complete": true,
				"objective": "Scribe Prakk takes cold baths",
				"rewards": ["Pipe wrench", "12 Kin", "Happy Heights Dwellers standing"],
				"place": "Boiler 1-NE, Floor 1",
				"text": "The Kings have their steam, the landing has its heat, and the one cold flat belongs to a man who once billed Coke for breathing near a gauge.",
			},
			{
				"id": "books",
				"complete": true,
				"objective": "There's somebody on shift",
				"rewards": ["10 Kin", "Happy Heights Dwellers standing"],
				"place": "Boiler 1-NE, Floor 1",
				"text": "He's got the coat on. It's been on that hook for years, and he's ironed it every week in case.\n\nDagbore have sent the Kings a bill for the steam, and somebody up there is going to have to read it out to them.",
			},
		],
	},
	"below_baseline": {
		"title": "Below the Baseline",
		"stages": [
			{
				"id": "go_down",
				"objective": "Climb down the hole in the Boozer's toilets",
				"hint": "Use the hole in the far corner. Take the flashlight.",
				"place": "The Baseline Boozer's toilets",
				"text": "Something's knocking on Goro's plate, and it's had three of the bolts out from underneath. There's more Sub-Rats down there, and they all want to be up here.\n\nSixty Kin if I can make it stop. He's put a hinge on. There's rungs, a red light, and I don't know what else. I'll want the flashlight.",
			},
			{
				"id": "sluices",
				"objective": "Open both sluices and drain the main",
				"hint": "One wheel is in the filter hall over the west bridge. The other is in the pump room over the east one.",
				"place": "Sewerway B-417, the Underhive",
				"text": "It's a sewer, big as a street, and it's full to the brim. There are steps going down into the water at the east end, and a way on at the bottom of them that I can't get to.\n\nThe wheels that let it out are off the far walkway: one in the filter hall, across the west bridge, and one in the pump room, across the east. Neither room's empty.",
			},
			{
				"id": "nest",
				"objective": "Go through the culvert and kill the brood mother",
				"hint": "Go down the steps at the east end and through the culvert.",
				"place": "The low culvert, Sewerway B-417",
				"text": "The main's empty. That's what moved them: an old mineshaft broke through down there, the sluices jammed, and the water came up over their nest. So they climbed.\n\nThe steps at the east end go down to the bottom, and there's a culvert at the end of it. There's a big one in there. While she's breeding, they'll keep coming.",
			},
			{
				"id": "report",
				"objective": "Tell Goro it's stopped",
				"hint": "Climb back up and talk to Goro for your 60 Kin.",
				"place": "The Baseline Boozer, south concourse",
				"text": "She's dead, and so are the ones that were with her. It's quiet down there now, apart from the water.\n\nPast the nest there's a shaft that goes a lot further down, and a door on the other side of it. I've looked over the edge. I'm going up to tell Goro.",
			},
			{
				"id": "done",
				"complete": true,
				"objective": "Nothing's coming up that hole",
				"rewards": ["60 Kin", "The way down stays open"],
				"place": "The Baseline Boozer, south concourse",
				"text": "Goro paid me, and he's leaving the hinge on.\n\nThey call all of it the Underhive: sewers into mineshafts into caves. I've seen the first of it. Door 420 is on the far side of that shaft, and there wasn't a way across that I could see. Not yet.",
			},
		],
	},
}

## What the Quests page (QuestsPage) says about each, by id: whose quest it is
## ("faction" for its colour, or "kind"), who gave it you, what they promised,
## and "past", for steps that don't read right once they're behind you.
const ABOUT := {
	"get_home": {"kind": "Main story", "pay": "Your own bed", "past": {"take_lift": "Tried the hab lifts. They're out", "find_way_up": "Found another way up"}},
	"kings_cut": {"faction": "kronos_kings", "from": "Brask", "pay": "Standing with the Kings"},
	"kings_trial": {"faction": "kronos_kings", "from": "Brask", "pay": "A place in the gang"},
	"bad_wiring": {"kind": "Odd job", "from": "Crake", "pay": "40 Kin"},
	"shaft_seven": {"faction": "dagbore_industries", "from": "Vetch", "pay": "15 Kin a shift"},
	"number_two_ladle": {"faction": "dagbore_industries", "from": "Vetch", "pay": "A shift's pay"},
	"out_of_order": {"kind": "Odd job", "from": "Goro", "pay": "35 Kin"},
	"motor_room": {"kind": "Main story", "from": "Ines Vold", "pay": "A working lift"},
	"every_floor": {"kind": "Main story", "pay": "A lift that stops at every landing it can"},
	"who_signed": {"kind": "Main story", "from": "Percy Lund", "pay": "The truth about Floor 4", "past": {"rep": "Decided who sees the proof"}},
	"night_shift": {"kind": "Main story", "from": "Nan Tallow", "pay": "Clean air on Floor 4"},
	"below_baseline": {"kind": "Odd job", "from": "Goro", "pay": "60 Kin"},
}

## The journal the quests are written into, if any.
var journal: Journal
## The one the player's picked to be current, or "" to go with the latest.
var chosen := ""
## Quest id -> the ids of the stages it's been through, in order. A quest can
## jump over some, and those never happened.
var _been := {}
## Quest id -> index of its current stage, the one last touched at the end.
var _stages := {}


## Starts a quest on its first stage. Does nothing if it's already going.
func start(quest_id: String) -> void:
	if _stages.has(quest_id) or not QUESTS.has(quest_id):
		return
	_stages[quest_id] = 0
	_been[quest_id] = [stage(quest_id)]
	_write(quest_id)
	updated.emit(quest_id, true)


## Moves a quest on to a stage, starting it if need be. Returns false if
## the quest is already at or past that stage.
func set_stage(quest_id: String, stage_id: String) -> bool:
	var index := _stage_index(quest_id, stage_id)
	if index < 0:
		push_warning("QuestLog: no stage '%s' in quest '%s'" % [stage_id, quest_id])
		return false
	var started := not _stages.has(quest_id)
	if not started and int(_stages[quest_id]) >= index:
		return false
	_stages.erase(quest_id)  # To the end: it's the latest.
	_stages[quest_id] = index
	(_been.get_or_add(quest_id, []) as Array).append(stage_id)
	if chosen == quest_id and is_complete(quest_id):
		chosen = ""
	_write(quest_id)
	updated.emit(quest_id, started)
	if is_complete(quest_id):
		completed.emit(quest_id)
	return true


## Started and not finished.
func is_active(quest_id: String) -> bool:
	return _stages.has(quest_id) and not is_complete(quest_id)


func is_complete(quest_id: String) -> bool:
	return _stages.has(quest_id) and bool(_stage(quest_id).get("complete", false))


## What finishing it got you, for the screen. Empty until it's finished.
func rewards(quest_id: String) -> Array:
	return _stage(quest_id).get("rewards", []) if is_complete(quest_id) else []


## The id of the stage a quest is on, or "" if it hasn't started.
func stage(quest_id: String) -> String:
	if not _stages.has(quest_id):
		return ""
	return _stage(quest_id)["id"]


func title(quest_id: String) -> String:
	return QUESTS[quest_id]["title"] if QUESTS.has(quest_id) else ""


## The call to action for the stage a quest is on.
func objective(quest_id: String) -> String:
	if not _stages.has(quest_id):
		return ""
	return _stage(quest_id)["objective"]


## How to do it, and where, in plain words.
func hint(quest_id: String) -> String:
	return _stage(quest_id).get("hint", "") if _stages.has(quest_id) else ""


func place(quest_id: String) -> String:
	return _stage(quest_id).get("place", "") if _stages.has(quest_id) else ""


## What there is to choose between at the stage a quest is on, or [].
func options(quest_id: String) -> Array:
	if not _stages.has(quest_id):
		return []
	return (_stage(quest_id).get("options", []) as Array).filter(func(option: Dictionary) -> bool: return DialogueState.allows(option))


## One of a quest's options by its id, whatever stage it's at (DialogueBox).
static func option(quest_id: String, option_id: String) -> Dictionary:
	for entry: Dictionary in QUESTS[quest_id]["stages"]:
		for each: Dictionary in entry.get("options", []):
			if each["id"] == option_id:
				return each
	return {}


## Makes a quest the current one, and keeps it there until it's finished.
func track(quest_id: String) -> void:
	if not is_active(quest_id):
		return
	chosen = quest_id
	tracked.emit(quest_id)


## The quest to show on screen, or "" if there's nothing under way.
func current() -> String:
	if is_active(chosen):
		return chosen
	var going := active()
	return "" if going.is_empty() else going[-1]


## Moves the current quest on to the next one under way, in the order they're
## written here, so going round and round sees all of them.
func track_next() -> void:
	var going := QUESTS.keys().filter(is_active)
	if going.size() > 1:
		track(going[(going.find(current()) + 1) % going.size()])


## What's been done and what's to do, for the Quests page: each {"id", "text",
## "done"}, the one it's on last. Nothing about what's still to come.
func steps(quest_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not _stages.has(quest_id):
		return result
	var past: Dictionary = (ABOUT.get(quest_id, {}) as Dictionary).get("past", {})
	for entry: Dictionary in QUESTS[quest_id]["stages"]:
		var now: bool = entry["id"] == stage(quest_id)
		if entry.get("complete", false) or not (now or entry["id"] in _been.get(quest_id, [])):
			continue
		result.append({"id": entry["id"], "text": entry["objective"] if now else past.get(entry["id"], entry["objective"]), "done": not now})
	return result


## How far through it is: [steps behind it, steps in all].
func progress(quest_id: String) -> Array[int]:
	var all := (QUESTS[quest_id]["stages"] as Array).filter(func(entry: Dictionary) -> bool: return not entry.get("complete", false)).size()
	return [mini(int(_stages.get(quest_id, 0)), all), all]


## Quests under way, the one last touched at the end.
func active() -> Array[String]:
	var ids: Array[String] = []
	for id: String in _stages:
		if is_active(id):
			ids.append(id)
	return ids


## For saves: [quest id, stage id], the one last touched at the end. By stage
## id, so adding stages to a quest doesn't upset old saves.
func save_state() -> Array:
	var result: Array = []
	for id: String in _stages:
		result.append([id, stage(id)])
	return result


## Puts quests back where they were without announcing any of it (no
## updated(), so no banners or experience).
func load_state(state: Array) -> void:
	_stages.clear()
	_been.clear()
	chosen = ""
	for entry: Array in state:
		var index := _stage_index(entry[0], entry[1])
		if index >= 0:
			_stages[entry[0]] = index
			# Until load_choice() knows better: all of it, up to here.
			_been[entry[0]] = (QUESTS[entry[0]]["stages"] as Array).slice(0, index + 1).map(func(each: Dictionary) -> String: return each["id"])
			_write(entry[0])


## The rest of it for saves, kept apart so old ones still load: which quest
## the player picked, and the steps each has been through.
func save_choice() -> Dictionary:
	return {"chosen": chosen, "been": _been.duplicate(true)}


## After load_state().
func load_choice(state: Dictionary) -> void:
	chosen = state.get("chosen", "") if is_active(state.get("chosen", "")) else ""
	var been: Dictionary = state.get("been", {})
	for id: String in been:
		if _stages.has(id):
			_been[id] = (been[id] as Array).duplicate()


func _stage(quest_id: String) -> Dictionary:
	var stages: Array = QUESTS[quest_id]["stages"]
	return stages[int(_stages[quest_id])]


func _stage_index(quest_id: String, stage_id: String) -> int:
	if not QUESTS.has(quest_id):
		return -1
	var stages: Array = QUESTS[quest_id]["stages"]
	for i in stages.size():
		if stages[i]["id"] == stage_id:
			return i
	return -1


func _write(quest_id: String) -> void:
	if journal == null:
		return
	var current := _stage(quest_id)
	journal.write("quest_" + quest_id, COMPLETED_CATEGORY if is_complete(quest_id) else CATEGORY, title(quest_id), current["text"], current["place"])
