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

## A quest started or moved on. `started` is true for a brand new quest.
signal updated(quest_id: String, started: bool)
## A save has been loaded and the world put back as it was: time to work
## out waypoints again, quietly. Nothing has started or moved on.
signal restored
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
				"place": "Hab lift lobby, north side",
				"text": "Twelve hours on the line at the Dagbore foundry, and the walk back across the Sector took another two. Home's up on Floor 15, where the family will be waiting up.\n\nThe hab lifts are across the atrium, in the lobby on the north side. Up, wash the soot off, eat, sleep. Same as every night.",
			},
			{
				"id": "find_way_up",
				"objective": "Find another way up to Floor 15",
				"place": "Hab lift lobby, north side",
				"text": "The lifts are dead. All three. No power, no hum in the shafts, one set of doors forced apart on a black drop. Fifteen floors up, and no way to get there that doesn't mean climbing.\n\nThere's a stair hall off the east concourse. If it isn't sealed, that's the way up.",
			},
			{
				"id": "keep_climbing",
				"objective": "Keep climbing to Floor 15",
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
				"place": "Fenn's Wash & Fold, Floor 1, south gallery",
				"text": "Brask, the Crown who runs the Kronos Kings' gym, has a job for me. Fenn keeps the laundrette on the first floor, south side, and owes the Kings three weeks. He says the machines ate it.\n\nGo and get it. Do this right and the Kings might start treating me like something better than a rat.",
			},
			{
				"id": "break_in",
				"objective": "Pick the lock on Fenn's booth and take the money",
				"place": "Fenn's Wash & Fold, Floor 1, south gallery",
				"text": "Fenn won't pay. He sits behind armoured glass with a deadlock on his booth door and laughs at me through the grille.\n\nA lock's only a lock. Pick it, go in, and take the Kings' money off him.",
			},
			{
				"id": "return",
				"objective": "Take the laundrette takings to Brask in the gym",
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
				"place": "Kronos Kings' gym, Floor 2",
				"text": "Brask says there's a place in the Kronos Kings for me, if I can stand up in a pit. Until I've shown him that, I don't get to fight in them.\n\nSo it's a matched fight. A Rep called Eleventy, about my weight, in the end pit by Brask's dais. Fists only. Nobody dies and nobody stops until one of us can't get up. If it's me, I can go again.\n\nBrask says Eleventy reaches for a pin when he's losing. Hit him while it's in his hand and he'll drop it.",
			},
			{
				"id": "report",
				"objective": "See what Brask has to say",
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
				"place": "Maintenance bay, behind the sleep pods, north side",
				"text": "Crake rents beds in drawers on the north concourse, and the lights in them won't stay on. He says it's the wiring in the maintenance bay behind the shop. He went to look, heard something scratching and came straight back in.\n\nForty Kin to sort it out. He's opened the back shutter: across the service corridor, first door.",
			},
			{
				"id": "kill_rats",
				"objective": "Kill the Sub-Rats chewing the cables",
				"place": "Maintenance bay, behind the sleep pods, north side",
				"text": "Rats. Except rats are the size of a boot, and these are the size of a dog. Blue-grey, spines all down the back, a tail like a bundle of wire. Sub-Rats, up out of the sumps and eating Crake's cables.\n\nThey're fast. They hiss just before they jump.",
			},
			{
				"id": "report",
				"objective": "Tell Crake about the Sub-Rats",
				"place": "Sleep pods, north concourse",
				"text": "Both Sub-Rats are dead. The cable run's a mess: chewed clean through in two places. Killing them hasn't put the lights back on.\n\nCrake ought to know, and he might have something to mend it with.",
			},
			{
				"id": "rewire",
				"objective": "Replace the chewed cables in the maintenance bay",
				"place": "Maintenance bay, behind the sleep pods, north side",
				"text": "Crake dug out two lengths of armoured cable from the old cold plant. There are two places where the rats went right through. Pull the chewed bit, clip in the new one.",
			},
			{
				"id": "collect",
				"objective": "Tell Crake his lights are fixed",
				"place": "Sleep pods, north concourse",
				"text": "New cable in both places, and the junction box has stopped spitting. The pod lights should be steady.\n\nForty Kin, he said.",
			},
			{
				"id": "done",
				"complete": true,
				"objective": "Crake's lights are steady, and nothing's chewing on them",
				"rewards": ["40 Kin", "Half-price sleep pods"],
				"place": "Sleep pods, north concourse",
				"text": "Crake paid up, forty Kin, and he'll let me have a pod for half price from now on.\n\nSub-Rats don't come this far up, he says. Something must have moved them.",
			},
		],
	},
	# The first shift for Dagbore (DagboreShift, DagboreDepot, DeepShaft).
	"shaft_seven": {
		"title": "Forty hands",
		"stages": [
			{
				"id": "report",
				"objective": "Report to Vetch at the transit gate",
				"place": "Transit gate, south side",
				"text": "I've put my thumb to Dagbore's glass. Deep Shaft 7, fifteen Kin a shift. The board wants forty hands to replace forty hands and doesn't say what became of the first lot.\n\nA crew boss called Vetch is waiting at the transit gate. The one that's welded shut.",
			},
			{
				"id": "kit",
				"objective": "Draw a pick from the depot stores",
				"place": "Dagbore Depot 9",
				"text": "The gate was never welded. Dagbore open it when they want somebody, and shut it after.\n\nThis is Depot 9, where they sort hands into carriers and carriers into holes. Vetch is walking me to the stores for a lamp and a pick.",
			},
			{
				"id": "cage",
				"objective": "Take the cage down Deep Shaft 7",
				"place": "Dagbore Depot 9",
				"text": "One pick, on credit. The cage is at the far end of the depot, under the big wheel. Eleven kilometres down.",
			},
			{
				"id": "dig",
				"objective": "Open up the main drive",
				"place": "Deep Shaft 7",
				"text": "Three falls between the cage and the face, Vetch says, and nothing running since the last crew went. Get the drive open, come back for my pay.\n\nNobody's said what brought the roof down.",
			},
			{
				"id": "power",
				"objective": "Start the generator at the chasm",
				"place": "Deep Shaft 7, the great chamber",
				"text": "The steam's off. Past it the drive just stops being a drive. There's a hole in the floor with a glow at the bottom of it, and I can't see the roof.\n\nThere's a bridge, and it's up. There's a generator on this side.",
			},
			{
				"id": "blast",
				"objective": "Blow the great rockfall",
				"place": "Deep Shaft 7, past the chasm",
				"text": "The lights are on and the bridge is down, and now I know how big it is in here I liked it better before.\n\nThe next fall's too big for a pick. There's a crate of cutting charges on this side of it. Set one, and be somewhere else.",
			},
			{
				"id": "last_fall",
				"objective": "Dig out the last rockfall",
				"place": "Deep Shaft 7, past the chasm",
				"text": "One more between me and the face. This one's the right size for a person.",
			},
			{
				"id": "rats",
				"objective": "Kill the Sub-Rats in the dark",
				"place": "Deep Shaft 7, the face",
				"text": "The last fall came down and the lights went with it. There's something at the face. Several somethings.\n\nThe crew's lamps are still on up there, standing in a row on the floor.",
			},
			{
				"id": "tapping",
				"objective": "Find out who's knocking behind the rock",
				"place": "Deep Shaft 7, past the face",
				"text": "The rats are dead, and now that it's quiet I can hear it. Three knocks, a gap, three knocks. From behind the fall at the far end.\n\nRats don't count to three.",
			},
			{
				"id": "answer",
				"objective": "Go back up and decide what to tell Vetch",
				"place": "Dagbore Depot 9",
				"text": "They're alive. Dov Brannick and the last of Crew 41. Nothing ate them. They put down their lamps, pulled the roof in behind them and stopped working for Dagbore, and most of them have already gone up an old air raise and home.\n\nVetch will want to know what I found. If I say nothing they get away. If I tell him, he pays a bounty.",
			},
			{
				"id": "covered",
				"complete": true,
				"objective": "As far as Dagbore know, Crew 41 is dead",
				"rewards": ["15 Kin", "Happy Heights Dwellers standing"],
				"place": "Dagbore Depot 9",
				"text": "I told Vetch there was nobody down there. He looked at me for a good while, wrote forty in a column and paid me.\n\nThey'll be up the raise and home by now. People in the Heights will hear who kept quiet. There's a shift for me at the gate whenever I want one.",
			},
			{
				"id": "reported",
				"complete": true,
				"objective": "Dagbore have their crew back",
				"rewards": ["40 Kin", "Better pay at Shaft 7", "The Heights won't forget"],
				"place": "Dagbore Depot 9",
				"text": "I told Vetch where they were. He sent wardens down with a cutter and paid me forty Kin, and he shook my hand.\n\nCrew 41 is reassigned. He says there'll be more in my packet from now on. Those people had families in the Heights.",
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
				"place": "Transit gate, south side",
				"text": "Dagbore have me down for the foundry line. Same foundry I've been walking to on day chits for years, except now they've got my thumb.\n\nThe card on the board said the last ladle hand is \"still with us, in a sense\". There's a crew boss called Vetch at the transit gate with a carrier.",
			},
			{
				"id": "kit",
				"objective": "Draw an apron from the depot stores",
				"place": "Dagbore Depot 9",
				"text": "Depot 9, where hands get sorted. Mine's the door with the green lamp, but they won't let me through it without an apron. Stores first.",
			},
			{
				"id": "door",
				"objective": "Go through to Foundry 9",
				"place": "Dagbore Depot 9",
				"text": "One leather apron, on credit, with somebody's name inked out in the collar. The foundry door's on the right-hand wall.",
			},
			{
				"id": "first_heat",
				"objective": "Work a heat on Number Two line",
				"place": "Foundry 9",
				"text": "Melt it, skim it, pour it, stack it. That's a heat, and two of them's a shift. The lamp's lit over whichever job is next.\n\nBerta Kolvane runs the line. She says the ladle is mine now, and didn't say it like a present.",
			},
			{
				"id": "breakout",
				"objective": "Ram the breakout shut with the clay gun",
				"place": "Foundry 9, Number Two furnace",
				"text": "The furnace wall's gone low down and there's metal all over the floor. There's a clay gun beside it. Ram the hole shut, and don't stand in it.",
			},
			{
				"id": "second_heat",
				"objective": "Work the second heat",
				"place": "Foundry 9",
				"text": "The hole's plugged and the floor's still glowing. Nobody's stopped work. One more heat and that's the shift.",
			},
			{
				"id": "tally",
				"objective": "Decide what to tell Kolvane",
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
				"place": "The Baseline Boozer, south concourse",
				"text": "Goro's toilets have been out of order for a while. The plumbing's the least of it. Something came up through the floor, two of them, and he's bolted the door and turned the jukebox up.\n\nThirty-five Kin to go in and clear them out. He's taken the bolt off. It's the door on the back wall, left of the bar.",
			},
			{
				"id": "clear",
				"objective": "Kill the two Sub-Rats in the toilets",
				"place": "The Baseline Boozer's toilets",
				"text": "Sub-Rats. They've torn the floor open in the far corner and pulled half the wall down for bedding.\n\nThey're low and they're fast. They hiss just before they jump.",
			},
			{
				"id": "report",
				"objective": "Tell Goro his toilets are clear",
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
	# Down that hole: what's driving the Sub-Rats up (BelowBaselineQuest, Sewers).
	"below_baseline": {
		"title": "Below the Baseline",
		"stages": [
			{
				"id": "go_down",
				"objective": "Climb down the hole in the Boozer's toilets",
				"place": "The Baseline Boozer's toilets",
				"text": "Something's knocking on Goro's plate, and it's had three of the bolts out from underneath. There's more Sub-Rats down there, and they all want to be up here.\n\nSixty Kin if I can make it stop. He's put a hinge on. There's rungs, a red light, and I don't know what else. I'll want the flashlight.",
			},
			{
				"id": "sluices",
				"objective": "Open both sluices and drain the main",
				"place": "Sewerway B-417, the Underhive",
				"text": "It's a sewer, big as a street, and it's full to the brim. There are steps going down into the water at the east end, and a way on at the bottom of them that I can't get to.\n\nThe wheels that let it out are off the far walkway: one in the filter hall, across the west bridge, and one in the pump room, across the east. Neither room's empty.",
			},
			{
				"id": "nest",
				"objective": "Go through the culvert and kill the brood mother",
				"place": "The low culvert, Sewerway B-417",
				"text": "The main's empty. That's what moved them: an old mineshaft broke through down there, the sluices jammed, and the water came up over their nest. So they climbed.\n\nThe steps at the east end go down to the bottom, and there's a culvert at the end of it. There's a big one in there. While she's breeding, they'll keep coming.",
			},
			{
				"id": "report",
				"objective": "Tell Goro it's stopped",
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
	# Mending Lift 2 (LiftQuest, LiftWorks), and getting about by it (LiftService).
	"going_up": {
		"title": "Going up",
		"stages": [
			{
				"id": "look_in",
				"objective": "Look in at the lift works on the north concourse",
				"place": "Lift works, north concourse",
				"text": "Dunmore says nobody needs Dagbore's codes to mend the lifts, only fuses, relays and grease. The lift works is on the north concourse, past the alley from the lobby. Somebody in there never went home.\n\nFifteen floors is a lot of stairs.",
			},
			{
				"id": "attendant",
				"objective": "Ask the attendant about the lifts",
				"place": "Lift works, north concourse",
				"text": "Behind the green front there's a control room: forty-eight floor lamps, a long desk of dials, and all of it dead. There's an old woman in white gloves standing by the desk as if the next car's due.",
			},
			{
				"id": "gate",
				"objective": "Get through the machine hall gate",
				"place": "Lift works, north concourse",
				"text": "Yone Kuramoto has looked after Lift 2 for forty-one years, and nobody's told her to stop. Lift 2 can be mended: power, relays, a wheel for the gearbox, a rope, and then a test.\n\nThe machine hall gate's locked. The Residents' Association hands out permits. It's also not much of a lock.",
			},
			{
				"id": "power",
				"objective": "Put fuses in the board and switch a feeder over",
				"place": "The substation, lift works",
				"text": "The machines are as big as cars, and there's a shrine in the middle of them. It's black in there. The substation's on the left at the bottom of the steps: the fuse board wants two packs of fuses, and Arata Denki sells them.\n\nThere's no spare feeder. Whatever I give the lifts, I'm taking off somebody.",
			},
			{
				"id": "relays",
				"objective": "Mend Lift 2's relays",
				"place": "The control room, lift works",
				"text": "The lights came on all the way down the hall. Somewhere, somebody else's went off.\n\nThe racks behind the desk have been picked over for copper. Lift 2's wants two coils and a circuit board from Arata Denki, and then I have to turn the traces till the current gets across.",
			},
			{
				"id": "gear",
				"objective": "Find a bronze wheel for Lift 2's gearbox",
				"place": "The machine hall, lift works",
				"text": "The relays are clicking to themselves like they never stopped. The gearbox is next, and the big bronze wheel's gone out of it.\n\nBerta Kolvane's line at Foundry 9 cast the first one. Or there's one just like it in Lift 1's gearbox, a few metres away. Lift 1 wouldn't run again.",
			},
			{
				"id": "rope",
				"objective": "Sling the new rope and haul it on",
				"place": "The rope store and machine hall, lift works",
				"text": "The wheel's in, and it turns. Now it needs something to turn.\n\nThere's a reel of new rope in the store on the right of the hall. Hook it to the crane, then haul it over the drum till it takes the weight of the car.",
			},
			{
				"id": "test",
				"objective": "Test Lift 2 from the lever on the desk",
				"place": "The control room, lift works",
				"text": "The car's hanging on its own rope, level and quiet.\n\nThe lever's on the desk upstairs, under the window. Bring it level with each floor, hold it there, and don't rush it. Yone's doing the announcements.",
			},
			{
				"id": "ride",
				"objective": "Ride Lift 2",
				"place": "Hab lift lobby, north side",
				"text": "The whole board went green. Ground, one and two: the other floors' doors are still dead, but the lift doesn't mind which way they come back.\n\nThe lobby's round the corner. I think I'm supposed to ring for it.",
			},
			{
				"id": "done",
				"complete": true,
				"rewards": ["Lift 2: quick travel between floors", "Standing with the Heights Dwellers"],
				"objective": "Lift 2 is in service",
				"place": "Hab lift lobby, north side",
				"text": "It works. It rattles, it smells of hot dust and oranges, and it goes up. Yone was in the car with her gloves on. She called every floor, including the ones we couldn't stop at.\n\nLift 2 goes to the ground, one and two. More of those buttons will light as more of this block gets mended.",
			},
		],
	},
}

## The journal the quests are written into, if any.
var journal: Journal
## Quest id -> index of its current stage, in the order they were started.
var _stages := {}


## Starts a quest on its first stage. Does nothing if it's already going.
func start(quest_id: String) -> void:
	if _stages.has(quest_id) or not QUESTS.has(quest_id):
		return
	_stages[quest_id] = 0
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
	_stages[quest_id] = index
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


## Quests under way, oldest first.
func active() -> Array[String]:
	var ids: Array[String] = []
	for id: String in _stages:
		if is_active(id):
			ids.append(id)
	return ids


## For saves: [quest id, stage id] in the order they were started. By stage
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
	for entry: Array in state:
		var index := _stage_index(entry[0], entry[1])
		if index >= 0:
			_stages[entry[0]] = index
			_write(entry[0])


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
