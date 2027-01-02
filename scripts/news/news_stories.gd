class_name NewsStories
extends RefCounted
## Everything the Daily Tile can print (NewsDesk picks, NewsReader puts
## it on the screen). Each story has:
##   "kanji"  the upright headline beside it (two to four characters)
##   "head"   the headline
##   "text"   the story
##   "art"    a picture in assets/news/cuts/
##   "rank"   how big a story it is: the biggest new one leads
##
## The paper never knows it was you. Descriptions are always of a person of
## ordinary height.
##
## After writing new Japanese here, run tools/news/fonts.py.

## By what the survivor did, word for word as it's in the ledger (Karma).
const DEEDS := {
	# Robbery.
	"Held up Arata Denki": {"rank": 8, "kanji": "強盗", "art": "thief", "head": "ELECTRICIAN ROBBED AT OWN COUNTER", "text": "Jiro Arata, fourth of that name to keep the counter at Arata Denki, was relieved of his takings yesterday by a person of ordinary height. \"They were quite polite,\" said Mr Arata. \"That was the worst of it.\""},
	"Burgled Arata Denki": {"rank": 7, "kanji": "盗難", "art": "thief", "head": "NIGHT CALLER AT ARATA DENKI", "text": "Persons unknown entered Arata Denki by the service corridor during curfew and left with stock. The alarm rang. The two gentlemen paid to come when it rings say they are looking into what an alarm sounds like."},
	"Held up Fuku-Man": {"rank": 8, "kanji": "強盗", "art": "bun", "head": "BUN SELLER HELD UP", "text": "Haru Fukuda was made to open his till yesterday in front of a full steamer. The robber took the money and, Mr Fukuda wishes it known, did not take a bun. \"Who does that?\" he asked this paper, twice."},
	"Burgled Fuku-Man": {"rank": 7, "kanji": "盗難", "art": "bun", "head": "KITCHEN RAIDED IN THE SMALL HOURS", "text": "Fuku-Man's back kitchen was turned over during curfew. Buns were on sale as usual at first shift. Mr Fukuda has asked whoever it was to come back and shut the cold store door."},
	"Took the offering from Fuku-Man's shrine": {"rank": 6, "kanji": "罰当", "art": "bun", "head": "THIEF ROBS KITCHEN GOD", "text": "The offering has gone from the shrine in Fuku-Man's kitchen. It was a few Kin and a rice ball. This paper prints a good many thefts, and has not until now felt the need to say that somebody should be ashamed."},
	"Killed Tetsu, who washed pots": {"rank": 10, "kanji": "訃報", "art": "bun", "head": "TETSU, WHO WASHED POTS", "text": "Tetsu, nephew of Haru Fukuda, was killed in his uncle's kitchen. He wrestled on Floor 9 as the Dumpling, and stopped because he had hurt somebody. He was very big and he slept on the floor so as not to be in the way. The pots are being done by a rota."},
	"Held up Nigori Mizu": {"rank": 8, "kanji": "強盗", "art": "water", "head": "WATER SELLER ROBBED, UNIMPRESSED", "text": "Genzo Shimizu gave up a biscuit tin of Kin yesterday to a person of ordinary height. Asked for a description, Mr Shimizu said: \"Wet. I had the hose.\""},
	"Burgled Nigori Mizu": {"rank": 7, "kanji": "盗難", "art": "water", "head": "WATER GONE IN THE NIGHT", "text": "Somebody has been into the back of Nigori Mizu by night and come out heavier. Mr Shimizu sleeps on the premises. He has strung more clappers, and asks customers to stop testing them."},
	"Caused an incident at RuneTech": {"rank": 8, "kanji": "発砲", "art": "gun", "head": "ADEQUATE PROTECTION TESTED", "text": "RuneTech's ceiling turrets were in action yesterday after what the branch calls an incident. Nobody is dead. Branch Associate Magnus Thole said that the turrets had performed adequately, and that he would like a sit down."},
	"Kept a shop's stolen takings": {"rank": 4, "kanji": "消失", "art": "thief", "head": "TAKINGS STILL MISSING", "text": "A shopkeeper's takings, snatched on the concourse, were last seen being picked up by somebody who seemed about to give them back. That was yesterday. The shopkeeper is no longer watching the door."},
	"Caught a shop thief, and kept the takings": {"rank": 5, "kanji": "横取", "art": "thief", "head": "THIEF CAUGHT, MONEY NOT", "text": "A shop thief was brought down on the concourse by a member of the public, to cheers. The cheers stopped when the member of the public walked off with the bag."},
	"Let a shop thief run": {"rank": 2, "kanji": "逃走", "art": "thief", "head": "THIEF OUTRUNS PUBLIC INTEREST", "text": "A shop thief got clean away across the concourse yesterday, past at least one person who could have put a foot out."},
	"Opened a parcel that wasn't yours": {"rank": 3, "kanji": "小包", "art": "thief", "head": "FLOOR 31 STILL WAITING", "text": "A parcel marked URGENT for a customer on Floor 31 has been found on the ground floor, in the sense that its string has. The courier is said to be taking the stairs up to explain, slowly."},
	"Robbed a pickpocket back, with interest": {"rank": 3, "kanji": "逆転", "art": "thief", "head": "PICKPOCKET REPORTS THEFT", "text": "A young man known to this paper wishes to report that his pocket was emptied yesterday by somebody whose pocket he had just emptied. He put it to us as a matter of principle."},
	# Trouble, and standing up to it.
	"Stood up for a stranger against two thugs": {"rank": 6, "kanji": "義侠", "art": "fist", "head": "TWO AGAINST ONE, AND THE ONE WON", "text": "Two thugs who had stopped a shopper on the concourse were themselves stopped. The shopper went home with their shopping. The person responsible did not give a name, and two witnesses gave three descriptions."},
	"Paid off two thugs for a stranger": {"rank": 4, "kanji": "人情", "art": "hand", "head": "STRANGER PAYS STRANGER'S BILL", "text": "A shopper cornered by two thugs was bought out of it yesterday by somebody they had never met. Economists on Floor 6 say this sort of thing can't go on. It hasn't, much."},
	"Helped two thugs rob a shopper": {"rank": 6, "kanji": "共犯", "art": "fist", "head": "THREE AGAINST ONE", "text": "A shopper was robbed on the concourse by two thugs and a third party who, up to then, had looked like help. The shopper would like to know what they did. This paper would like to know too."},
	"Saw off two muggers after curfew": {"rank": 5, "kanji": "撃退", "art": "fist", "head": "CURFEW MUGGERS PICK BADLY", "text": "Two men who go through pockets after dark were seen limping toward the south alley, holding each other up. They declined to comment, in a high voice."},
	"Covered a shopkeeper's protection money": {"rank": 5, "kanji": "人情", "art": "crown", "head": "KINGS PAID IN FULL, NOT BY SHOPKEEPER", "text": "The Kronos Kings' collector went away satisfied yesterday after a customer put in what a keeper was short. The Kings' position is that Kin is Kin."},
	"Informed on a shopkeeper to the Kings": {"rank": 6, "kanji": "密告", "art": "crown", "head": "SOMEBODY TOLD THE KINGS", "text": "A shopkeeper who had come up short was found out yesterday because somebody said so. We don't know who. The keepers on this concourse all think they do, and they don't agree, which is worse."},
	# Kindnesses.
	"Walked a lost child back to their mum": {"rank": 6, "kanji": "迷子", "art": "hand", "head": "LOST CHILD FOUND, WALKED HOME", "text": "A child lost on the concourse was taken by the hand and walked back to their mother. The child says it was an adventure. The mother says it was eleven minutes and she has aged in all of them."},
	"Left a lost child to it": {"rank": 3, "kanji": "迷子", "art": "hand", "head": "CHILD LOST FOR AN HOUR", "text": "A child stood crying on the concourse yesterday while the concourse went round them. Found in the end, by the smell of soup, at Ozzo's."},
	"Gave a courier's parcel back": {"rank": 3, "kanji": "小包", "art": "hand", "head": "PARCEL RETURNED WITH STRING ON", "text": "A dropped parcel was handed back to its courier unopened. He checked the knot, then checked it again, then had to go and stand by the fountain for a bit."},
	"Tipped a busker": {"rank": 2, "kanji": "街頭", "art": "voice", "head": "BUSKER EATS", "text": "Kin was seen to land in a busker's hat. He has been asked by several residents to spend it on a second tune."},
	"Gave to a street preacher": {"rank": 2, "kanji": "説法", "art": "voice", "head": "PREACHER GIVEN KIN, CARRIES ON", "text": "Money was given to a street preacher yesterday. It's hoped that this was in thanks and not to encourage him."},
	"Prayed with a street preacher": {"rank": 1, "kanji": "説法", "art": "voice", "head": "CONGREGATION OF ONE", "text": "A street preacher had company at his prayers. He told this paper it was a doubling."},
	"Heckled a holy man": {"rank": 2, "kanji": "説法", "art": "voice", "head": "SERMON INTERRUPTED", "text": "A street sermon was improved yesterday from the back of the crowd. The preacher has forgiven the heckler, by description."},
	"Let a pickpocket keep what he took": {"rank": 3, "kanji": "人情", "art": "hand", "head": "PICKPOCKET LET OFF, UPSET", "text": "Caught with his hand in a stranger's pocket, a lad was told to keep what was in it. He's been sitting by the fountain since, going over it."},
	"Stood a thirsty docker a drink": {"rank": 3, "kanji": "一杯", "art": "water", "head": "DOCKER STOOD A CUP", "text": "Hobb, a docker docked a whole shift's pay, was bought a cup of the cloudy at Nigori Mizu by another customer. He drank it. That's how thirsty he was."},
	"Gave a thirsty docker your clean water": {"rank": 4, "kanji": "一杯", "art": "water", "head": "CLEAN WATER GIVEN AWAY", "text": "A customer at Nigori Mizu gave a thirsty docker a sealed bottle of clean water, in front of Mr Shimizu, who has taken it personally."},
	"Shut off a burst pipe at Nigori Mizu": {"rank": 3, "kanji": "破裂", "art": "water", "head": "BURST PIPE SHUT OFF BY CUSTOMER", "text": "A pipe let go in the ceiling of Nigori Mizu and was shut off by somebody who had only come in for a drink. Mr Shimizu has pointed out that they got one."},
	"Lied to Morami for a water seller": {"rank": 4, "kanji": "漏水", "art": "water", "head": "MORAMI LEAK A MYSTERY", "text": "A Morami auditor has left the ground floor no wiser about four hundred litres a shift. A witness told him it was evaporation. This paper congratulates the witness on their spelling."},
	"Sold a water seller out to Morami": {"rank": 8, "kanji": "断水", "art": "water", "head": "MORAMI SHUT THE TAP", "text": "Morami Corporation have cut Nigori Mizu off Dispensary Main 2, after a tip. The cheap clear water is finished. Somebody was paid for that. Shared out along the south concourse, it's about a mouthful each."},
	"Brought a dying lad round in the Midnight": {"rank": 6, "kanji": "蘇生", "art": "lamp", "head": "LAD COMES ROUND", "text": "A young man who had taken more than he should was brought round in a back room off the north corridor by a visitor. We've been asked not to say which room. He'd like it known he remembers the voice."},
	"Robbed a dying lad in the Midnight": {"rank": 7, "kanji": "非道", "art": "lamp", "head": "ROBBED WHERE HE LAY", "text": "A sick lad's pockets were gone through while he lay too ill to stop it. There was very little in them. We put this story on the big screen outside so that whoever it was can read it from across the concourse."},
	"Broke the Glim still in the Midnight": {"rank": 7, "kanji": "破壊", "art": "lamp", "head": "GLIM STILL SMASHED", "text": "The still that made the ground floor's Glim is in pieces. Some are glad of it. Some have been sick since Tuesday. Both sorts came to our counter this morning, and both were shaking."},
	"Paid off Orie Kasuga's debt": {"rank": 7, "kanji": "人情", "art": "hand", "head": "TAILOR PAID FOR, KEPT", "text": "The balance on Kasuga Tailor has been paid at the padlock, and Dagbore's gate is open. The payer left no name. Orie Kasuga, listed among the contents, has asked for a receipt for herself."},
	"Let Orie Kasuga out of her own shop": {"rank": 6, "kanji": "破壊", "art": "thief", "head": "PADLOCK FAILS AT TAILOR'S", "text": "A Dagbore padlock on Kasuga Tailor has come undone with nothing paid into it. Asset Recovery are looking for a person of ordinary height. Orie Kasuga says that she saw it all, and that it was the damp."},
	# Work, and Floor 2.
	"Told Dagbore there was nobody left alive in Shaft 7": {"rank": 9, "kanji": "落盤", "art": "shaft", "head": "LOST CREW: DAGBORE CLOSE THE BOOK", "text": "Dagbore Industries have listed Dov Brannick and his whole crew as lost in Deep Shaft 7. This paper extends its sympathy to the families, who are being very brave about it."},
	"Told Dagbore where the last Shaft 7 crew were hiding": {"rank": 9, "kanji": "連行", "art": "shaft", "head": "LOST CREW BROUGHT UP IN IRONS", "text": "The last of Dov Brannick's crew, believed dead, were found alive in Deep Shaft 7 and brought up by Dagbore wardens with a cutter. They have been reassigned. A bounty was paid. Their families were told by this paper, because nobody else had."},
	"Dug a trapped hand out of Shaft 7": {"rank": 6, "kanji": "救出", "art": "shaft", "head": "HAND DUG OUT ALIVE", "text": "A hand trapped by a fall in Deep Shaft 7 was dug out by another on the same shift. Dagbore have docked them both for the time."},
	"Gave your water to a hand who'd fainted at Foundry 9": {"rank": 4, "kanji": "救護", "art": "foundry", "head": "WATER SHARED ON NUMBER TWO", "text": "A hand who went down in the heat at Foundry 9 was brought round with somebody else's water ration. The pour was not delayed. We're asked to print that the pour was not delayed."},
	"Kept a dead man's debt off his mother": {"rank": 5, "kanji": "人情", "art": "foundry", "head": "SALLOW ACCOUNT CLOSED", "text": "Nothing further is owed by the family of Emric Sallow, late of Number Two ladle. The tally that said so can't be found. His mother has asked us to thank nobody in particular."},
	"Handed in Emric Sallow's tally, and his debts with it": {"rank": 6, "kanji": "相続", "art": "foundry", "head": "DEAD MAN'S DEBTS FIND HIS MOTHER", "text": "Emric Sallow's tally has been handed in at Foundry 9, and what he owed has passed to his next of kin. Mrs Sallow is seventy-four. She starts Tuesday."},
	"Paid old Osk Tamm's rent to the Kings": {"rank": 5, "kanji": "家賃", "art": "crown", "head": "FLOOR 2'S LAST TENANT STAYS PUT", "text": "Osk Tamm, who has lived at 2-21 since before most of us were born, and through three gangs, is paid up. He didn't pay it. He says he knows who did, and that they looked as if they could do with a hot dinner."},
	"Fed a junkie in the Kings' barrack": {"rank": 3, "kanji": "人情", "art": "hand", "head": "HOT FOOD ON FLOOR 2", "text": "Somebody has been feeding people in the Kings' barrack who can't stand up to queue. The Kings haven't stopped it. They thought it was a new kind of pin."},
	"Gave a junkie another pin": {"rank": 3, "kanji": "薬物", "art": "crown", "head": "ONE MORE, SAYS EVERYBODY", "text": "Kronos is easier to get on Floor 2 than water. This paper has no comment on who's handing it out, except that they know."},
}
## For "Took Ozzo's stolen takings back" and the like.
const TAKINGS_DEED := {"rank": 5, "kanji": "返還", "art": "hand", "head": "TAKINGS RETURNED. YES, RETURNED", "text": "A shopkeeper's stolen takings were brought back yesterday with all the Kin in them. {who} counted it three times. We held the edition while we counted it too."}

## By DialogueState flag, the first morning after it's set. "until" leaves it
## out if that's been set as well.
const FLAGS := {
	# The lift, and what it cost (LiftPower, LiftQuest).
	"lift_running": {"rank": 8, "kanji": "昇降機", "art": "lamp", "head": "GOING UP", "text": "Hab lift one is running for the first time since the night Floor 4 went quiet. Superintendent Osgood Fell says that he fixed it. Asked what was wrong with it, Mr Fell went into a meeting."},
	"lift_power_heating": {"rank": 10, "kanji": "訃報", "art": "hand", "head": "HEATING OFF, AND THE FIRST OF THEM", "text": "The block's heating failed on the same night that the lift came back. Mrs I. Aldous, 81, of Floor 9, was found in her chair, in her coat. Nobody at Dagbore could say whether the two things are connected. This paper can count to two."},
	"lift_power_kings_lab": {"rank": 9, "kanji": "停電", "art": "crown", "head": "NO KRONOS: KINGS' LAB IN THE DARK", "text": "The lamps have gone out in the Kronos Kings' laboratory, and nothing's been made there since. The Kings say that it's under control, and have asked if anybody has a torch. Residents who've wished for this for years are asking each other, quietly, who's going to be next."},
	"lift_power_floor_six": {"rank": 9, "kanji": "停電", "art": "lamp", "head": "FLOOR 6 DOES NOT ANSWER", "text": "Every light on Floor 6 went out in the same second, along with its pumps and its doors. Every home on the floor. It's been put down to a fuse. We rang, and it rang. Anybody with family on six is asked to stop ringing this paper, because we don't know either."},
	"three_war_over": {"rank": 10, "kanji": "抗争", "art": "fist", "head": "THEY'VE STOPPED", "text": "There was no shooting on Floor 3 last night, and there's been none since. Kings and Boyz were seen round the same kettle. Nobody surrendered. One of them had been told something, and told the others, and after that, we understand, there wasn't a lot of point."},
	"proof_fude": {"rank": 12, "kanji": "密告", "art": "voice", "head": "FORTY-ONE HEAD", "text": "Floor 4 was not an accident. It was a sales demonstration, by Drax Industries, suppliers to House Takahashi, of a gas. We have the brochure. They called it a result. The names are down the side of this page, all forty-one, and they'll be there tomorrow as well. We had this from a person of ordinary height."},
	"proof_morami": {"rank": 6, "kanji": "逆転", "art": "water", "head": "MORAMI CONCERNED ABOUT COMPETITOR", "text": "Morami Corporation has expressed its deep concern about safety at Drax Industries, a younger firm, and has bought its glassware supplier. Asked what the concern was, a spokesman said that it was deep."},
	"kings_job_done": {"rank": 5, "kanji": "集金", "art": "crown", "head": "LAUNDRETTE SETTLES WITH KINGS", "text": "Three weeks' dues have gone up to Floor 2 from Fenn's Wash & Fold. Fenn says he was going to pay. The machines are taking an extra Kin a load until he's stopped being angry."},
	"kings_rep": {"rank": 7, "kanji": "新星", "art": "crown", "head": "NEWCOMER FELLS ELEVENTY", "text": "The end pit has a new Rep. Eleventy, a favourite with the Floor 2 crowd, went down and stayed down. Asked how many fingers we were holding up, he said Eleventy, and was carried out to applause."},
	"met_the_king": {"rank": 5, "kanji": "謁見", "art": "crown", "head": "KING RECEIVES VISITOR", "text": "Maximus Vell gave audience in the Court yesterday to somebody from downstairs, who came out again. That's two this year."},
	"pods_fixed": {"rank": 5, "kanji": "点灯", "art": "rat", "head": "POD LIGHTS STEADY AT LAST", "text": "The lamps at Crake's sleep pods have stopped going on and off. The cause was rats the size of dogs. Mr Crake asks us to print that the cause was wiring."},
	"pod_raid_helped": {"rank": 6, "kanji": "撃退", "art": "fist", "head": "POD RAIDERS SENT HOME", "text": "Thugs who came for the boots of sleeping customers met Dozer, Mr Crake's doorman, and a customer who'd woken up. Eleven people slept through it and are furious."},
	"toilets_clear": {"rank": 6, "kanji": "退治", "art": "rat", "head": "BOOZER'S TOILETS REOPEN, IN A SENSE", "text": "The two Sub-Rats in the gentlemen's at the Baseline Boozer are dead. The hole they left goes down further than Goro's mop. Customers are asked to use the bucket, and not to call into the hole."},
	"sewers_drained": {"rank": 6, "kanji": "排水", "art": "water", "head": "THE WATER'S GOING DOWN", "text": "Damp has gone back a full hand's width from the walls of the south cellars. Somebody has got the old storm sluices moving. Nobody has been paid to do that for eleven years."},
	"sewers_nest": {"rank": 9, "kanji": "退治", "art": "rat", "head": "BROOD MOTHER DEAD", "text": "The thing that sent Sub-Rats up through our floors has been killed in Sewerway B-417. We have it from a man called Nezu, who came up a ladder to tell us, had a cup of tea, looked at the lights and went back down."},
	"foundry_told": {"rank": 3, "kanji": "鋳造", "art": "foundry", "head": "NUMBER TWO LADLE FULLY STAFFED", "text": "Berta Kolvane has a new hand on Number Two line at Foundry 9. She describes them as \"still here\", which from Mrs Kolvane is a garland."},
	"wesland_checked_in": {"rank": 1, "kanji": "求人", "art": "tower", "head": "CLERKS WANTED, CLERKS FOUND", "text": "The Wesland Working Terminus reports another check-in at its pods. Honest toil, honest wages, and a chair. The queue starts up the east stair."},
	"kenta_done": {"rank": 3, "kanji": "賽子", "art": "thief", "head": "BOOZER DICE UNDER REVIEW", "text": "A regular at the Baseline Boozer has retired his dice after a customer asked to see them. They have been weighed. One of them is mostly lead, and we could use the metal."},
	# Fude's own, from what you've told them (NewsLines).
	"news_tip_rats": {"rank": 8, "kanji": "大鼠", "art": "rat", "head": "RATS BIG AS DOGS UNDER OUR BEDS", "text": "A reader who has stood in front of one tells this paper that Sub-Rats have come up as far as the ground floor. Blue-grey, bristled, and they hiss before they jump. If you hear a hiss, says our reader, don't stay to work out what it is."},
	"news_tip_king": {"rank": 8, "kanji": "醸造所", "art": "crown", "head": "THE KING SITS ON WEIGHTS", "text": "This paper can describe the Court of the Kronos Kings. It is the old whisky distillery. The throne is weight plates. There's a chemist, a great deal of copper, and nobody up there has thought to open a window."},
	"news_tip_osk": {"rank": 6, "kanji": "家賃", "art": "tower", "head": "A WHOLE LIFE AT 2-21", "text": "Osk Tamm made the casks the top floors' whisky slept in. Then the whisky stopped and the Kings came, and he's still there, behind the same door. He sands it in spring. \"It's a good door,\" he told a visitor."},
	"news_tip_flushers": {"rank": 7, "kanji": "掃除夫", "art": "water", "head": "THE LAST FLUSHER", "text": "There used to be sixty of them, and they had a band. They kept the storm mains moving under this block until the pay stopped, eleven years ago. One of them never heard that it had. His name's Nezu and he could do with some tea."},
	"news_tip_gate": {"rank": 8, "kanji": "鉄門", "art": "shaft", "head": "THE GATE WAS NEVER WELDED", "text": "Everybody knows the transit gate is welded shut. A reader has been through it. Dagbore open it for the crew carrier and shut it after, and there's a depot at the other end of the line. The company was asked for a comment and sent us an application form."},
}

## By what's gone on in the atrium lately (AtriumEvents), done by you or not.
const EVENTS := {
	"blackout": {"rank": 4, "kanji": "停電", "art": "lamp", "head": "LIGHTS OUT AGAIN", "text": "The atrium lost its lights yesterday for the usual reason, which nobody knows. The PA gave a warning. Readers with a lamp are asked to stop using it to look for people without one."},
	"falling": {"rank": 4, "kanji": "落下", "art": "tower", "head": "LOOK UP, SAYS BLOCK", "text": "Something came down the shaft yesterday and landed on the atrium floor. It's the third this week. Residents of the upper galleries are reminded that there's a floor down here, and that we're on it."},
	"brawl": {"rank": 3, "kanji": "喧嘩", "art": "fist", "head": "KING AND DOCKER DISAGREE", "text": "A Kronos King and a docker settled something in the atrium yesterday with a crowd round them and a man taking bets. Neither could afterwards say what it was. The man taking bets did well."},
	"preacher": {"rank": 2, "kanji": "説法", "art": "voice", "head": "SERMON CUT SHORT BY PA", "text": "The Shard was on its way again yesterday, according to a gentleman on a crate, until the PA asked him to stop gathering. He pointed out that he was on his own."},
	"busker": {"rank": 2, "kanji": "街頭", "art": "voice", "head": "MUSIC ON THE CONCOURSE", "text": "There was a tune in the atrium yesterday. Several people were seen to walk in time with it and then notice."},
	"protection": {"rank": 3, "kanji": "集金", "art": "crown", "head": "KINGS' COLLECTOR ON HIS ROUNDS", "text": "The Kings' man was round the shops yesterday with his book. He can't read the book. He shows it to people."},
	"pickpocket": {"rank": 3, "kanji": "掏摸", "art": "thief", "head": "MIND YOUR POCKETS", "text": "A pickpocket was working the atrium yesterday. If somebody bumps into you and says sorry, count your Kin. Nobody down here says sorry."},
	"shakedown": {"rank": 3, "kanji": "恐喝", "art": "fist", "head": "SHOPPERS SQUEEZED", "text": "Two thugs have been stopping shoppers on the concourse and asking them for help with money. Keep to the lit side, and in twos."},
	"robbery": {"rank": 4, "kanji": "盗難", "art": "thief", "head": "SMASH AND SPRINT", "text": "A shop's takings crossed the concourse at a run yesterday with the thief still attached. Keepers are advised to nail the bag down."},
	"courier": {"rank": 1, "kanji": "小包", "art": "tower", "head": "THIRTY-ONE FLOORS, NO LIFT", "text": "The courier for the upper floors went past our counter at a run, and then past it the other way."},
	"stickup": {"rank": 4, "kanji": "夜盗", "art": "thief", "head": "CURFEW'S NO TIME FOR A WALK", "text": "There are men about after curfew who want your Kin and aren't selling anything. The Boozer has a bolt on the door and the sleep pods have a man with a bat."},
	"turf_war": {"rank": 5, "kanji": "抗争", "art": "fist", "head": "KINGS AND LOCALS AT IT AFTER DARK", "text": "There was fighting on the concourse during curfew between the Kronos Kings and the local thugs. The PA told both sides to go home. One of them lives here."},
}

## For any day at all: each comes round once before any comes round again.
const FILLERS := {
	"lifts": {"rank": 3, "kanji": "昇降機", "art": "tower", "head": "LIFTS STILL OUT", "text": "All three hab lifts are out of order again today. This is the same out of order as yesterday. Dunmore, who fixes things, has been to look at them and came away without saying anything, which readers may take as they like."},
	"price": {"rank": 3, "kanji": "値上", "art": "water", "head": "WATER UP AGAIN", "text": "Water has gone up for the fifth time this month. The reason given was the fourth."},
	"cat": {"rank": 2, "kanji": "行方不明", "art": "cat", "head": "NEWSROOM CAT STILL NOT CAUGHT", "text": "The cat that walks across our keyboard has walked across it again. Its contribution was sent to every tile in the block: \"jjjjjjjjk\". Two readers have written in to agree with it."},
	"noodle": {"rank": 2, "kanji": "麺", "art": "bun", "head": "OZZO DENIES SECRET INGREDIENT", "text": "Ozzo, of the noodle stall, has denied that there's a secret ingredient in his broth. He says there's a secret broth in his ingredients. We've put it down as he said it."},
	"tree": {"rank": 2, "kanji": "大樹", "art": "tower", "head": "TREE DOING WELL", "text": "The atrium's tree is in full leaf, as it was yesterday, and as it was the day it was switched on. A man was seen to water it."},
	"bull": {"rank": 2, "kanji": "求人", "art": "foundry", "head": "HANDS WANTED, AGAIN", "text": "Dagbore's Employment Centre is looking for a whole new crew. It was looking for one last week. This paper can count, and would like somebody at window two to do it with us."},
	"morami": {"rank": 2, "kanji": "不老", "art": "lamp", "head": "RESERVE STILL NOT FOR SALE", "text": "The vial in the cage of light at the Morami pharmacy is still not for sale. A resident who asked the price was told that if he was asking, he had about thirty years."},
	"stairs": {"rank": 2, "kanji": "階段", "art": "tower", "head": "MAN REACHES FLOOR 22 ON FOOT", "text": "A resident who left for home on foot after the lifts went has arrived. He's lost weight, and his job. His wife had let the room, but they're all getting on."},
	"kingsgym": {"rank": 2, "kanji": "怪力", "art": "crown", "head": "KING LIFTS WHAT HE MEANT TO", "text": "There was cheering from Floor 2 last night. A King had lifted a very heavy thing and then, for once, put it down where he was asked."},
	"pa": {"rank": 2, "kanji": "放送", "art": "voice", "head": "PA THANKS US FOR OUR PATIENCE", "text": "The PA has thanked the residents of Happy Heights for their patience. It's been doing that every few minutes since before most of our readers were born. We make it four million thank-yous, and one apology, which was a mistake."},
	"teeth": {"rank": 1, "kanji": "拾得", "art": "hand", "head": "TEETH HANDED IN", "text": "A set of teeth has been handed in at our counter. They were found smiling on the edge of the fountain. The owner may have them back by describing them, as best they can."},
	"soup": {"rank": 1, "kanji": "豆", "art": "bun", "head": "BEANS: A WARNING", "text": "Some tins marked beans have been found to be marked wrongly. No harm's been reported. One reader says it was the best tin of beans he's ever had, and would like to know what it was."},
	"kettle": {"rank": 1, "kanji": "雨漏", "art": "water", "head": "LEAK PRAISED", "text": "Residents of the first-floor gallery have named a leak. It's called Auntie. It's never missed a day, they say, and you can't say that of the PA."},
	"floor3": {"rank": 3, "kanji": "三階", "art": "crown", "head": "BANGS FROM FLOOR 3", "text": "There were more bangs from above the barricade last night. The Kronos Kings say Floor 3 is theirs. We counted the bangs, and it seems to be taking some explaining."},
	"dozer": {"rank": 1, "kanji": "居眠", "art": "lamp", "head": "DOORMAN AWAKE", "text": "Dozer, who minds the door at the sleep pods, was seen to be awake on Thursday. He says the name's from the machine."},
	"window": {"rank": 1, "kanji": "青空", "art": "tower", "head": "SKY SEEN", "text": "The sky was visible for some minutes from the middle of the atrium. It was brown. A small crowd clapped."},
}

## A line or two each in the notices. One about something you've not
## found yet ("unless") comes before one that's only there to fill the column.
const NOTICES := {
	"crake": {"unless": "pods_job", "text": "WANTED. Somebody not afraid of noises, for wiring. Apply W. Crake, Sleep Pods, north concourse. Forty Kin."},
	"goro": {"unless": "toilets_job", "text": "THE BASELINE BOOZER regrets the toilets. Anybody with a stick and a strong stomach, see Goro, south concourse."},
	"dagbore": {"unless": ["shaft_told", "foundry_told"], "text": "HANDS WANTED, shaft and foundry. Fifteen Kin a shift. Thumb required. Dagbore Employment Centre, next door to this paper."},
	"brask": {"unless": "kings_job_taken", "text": "WORK. Must be big or think big. Ask for Brask, the gym, Floor 2. Bring twenty Kin for the stairs."},
	"wesland": {"unless": "wesland_checked_in", "text": "INDOOR WORK, seated. Paid in Kin by the task. Wesland Working Terminus, up the east stair."},
	"osk": {"unless": "osk_paid", "text": "OLD GENTLEMAN, Floor 2, would be glad of a visit. Knock at 2-21 and say you're not from the Kings."},
	"arata": {"text": "ARATA DENKI mends lamps, voxes and hearing trumpets. East concourse. Buys copper, silver and anything that hums."},
	"buns": {"text": "FUKU-MAN. Fresh batch at first shift. One in a hundred is lucky. Ninety-nine are still buns."},
	"water": {"text": "NIGORI MIZU. One Kin the cloudy, two the clear. You'll have had worse. South concourse."},
	"grue": {"text": "GRUE'S PAWN BROKERS lends on watches, tools and wedding rings. Large selection of wedding rings."},
	"rune": {"text": "RUNETECH, next door to this paper. Adequate protection at a price. Ask about our gloves. We don't have gloves."},
	"pip": {"text": "FOUND under the west gallery: eleven left boots. Ask for Pip. Rights also considered."},
	"flat": {"text": "TO LET. Half a room on Floor 9, the warm half. No lifts, no Kings, no snorers. Ask at the noodle stall."},
	"mahjong": {"text": "FOURTH PLAYER WANTED, evenings. The third would also like a word with the second."},
	"lead": {"text": "THIS PAPER BUYS SCRAP, dead slates and circuit boards. They go in as rubbish and come out as tiles. Ask at the counter."},
	"thumb": {"text": "LOST between the gate and Dagbore's window: one thumb. Sentimental value, and it was my good one."},
	"marriage": {"text": "RESPECTABLE WIDOWER, own kettle, seeks lady with own cup."},
	"singing": {"text": "WOULD WHOEVER SINGS in the third-row pods please learn the second verse, or stop."},
}

## What the ceiling's doing, in place of weather.
const DRIPS: Array[String] = [
	"Drips heavy under the north gallery. Dry by the noodle stall, for what that's worth.",
	"Fog in the shaft until second shift. It isn't fog.",
	"Fine and brown, with a light fall of ash from about Floor 30.",
	"Warm rain on the east side when Floor 12 does its washing.",
	"Drips light. A cold draught down the shaft after dusk. Bring a hat.",
	"Rust coming down in flakes by the west pillars. Do not catch it on the tongue.",
	"Close, with a smell of drains from the south. Clearing if somebody clears it.",
	"Dry. We don't trust it.",
]

## Readers' verses, three lines each, as readers send them in.
const VERSES: Array[String] = [
	"Lift out of order.\nI've grown to like the stairwell.\nIt has grown on me.",
	"The tree doesn't move.\nI told it about my day.\nNeither did my day.",
	"Curfew bell again.\nMy soup and I both go cold\nin the same doorway.",
	"One drip, then one drip.\nSomebody up on Floor Nine\nis thinking of me.",
	"New boots, fourth-hand boots.\nThree men have walked home in them.\nI hope they got there.",
	"Lamp, lamp, no lamp, lamp.\nYou can tell where he fell down\nby who's not singing.",
	"Cracked screen, last bar left.\nI read the news by the light\nof the news itself.",
	"Mother's old teacup.\nThe crack goes the whole way round\nand still it holds tea.",
	"I waved at the Kings.\nThey couldn't work out which hand\nto wave back at me with.",
	"Shift's end. In the grime\non the carrier's window\nI draw a window.",
]

## The serial. One part a day, in order, then no more.
const SERIAL_TITLE := "THE FERRYMAN OF FLOOR NINE"
const SERIAL: Array[String] = [
	"The year the pipes burst, Floor Nine stood a metre deep, and a man named Sato took his door off its hinges and began to charge for crossings. One Kin. Two with a bed.",
	"On the third night a woman stood at the stairhead with a covered birdcage. \"The far side,\" she said. \"There isn't one,\" said Sato. \"It's a corridor.\" She paid him anyway.",
	"They passed 9-14, and 9-40, and 9-88. Sato had lived on Nine all his life. It stopped at 9-60. He went on poling, because she'd paid.",
	"\"What's in the cage?\" he said, at 9-131. \"Listen,\" she said. He held the pole still. Under the cloth something was breathing in time with him.",
	"At 9-200 there were lamps in the water, a long way down, in rows, like a street. Somebody down there was poling a door the other way. He looked up. He looked like Sato.",
	"\"You can go back,\" she said. \"Everybody can. It's a Kin.\" He turned out his pockets. He had taken fares all week, and there was nothing in them but water.",
	"So she lifted the cloth. It was only a lamp, an ordinary one, the kind you leave on for somebody. \"Then you'd better work,\" she said, and stepped off, and didn't get wet.",
	"They pumped out Nine in the spring. The corridor stops at 9-60. But 9-60 has no door, and some nights, if you leave a Kin on the sill, it's damp in the morning, and gone. THE END.",
]
const SERIAL_OVER := "Our serial has ended. A new one will begin when somebody writes it. Fude pays by the line and counts them."

## Yesterday's mistakes, put right.
const CORRECTIONS: Array[String] = [
	"Yesterday we said Mr Grue was a pillar of the community. This should have read \"by a pillar\".",
	"The recipe for rat was sent out in error. It was meant to be a warning about rats.",
	"A headline said LIFTS WORKING. The word NOT was lost in transmission. We've found it.",
	"We called Floor 3 disputed. We've been visited, and it's not disputed. We've been visited again, and it is.",
	"Some tiles showed yesterday's edition upside down. Turn them round.",
	"The gentleman we reported dead has been in. He's agreed to say no more about it.",
	"There were no mistakes yesterday. This is a mistake.",
	"\"jjjjjjjjk\" was not a code. Please stop solving it.",
]


## The story behind a key NewsDesk keeps ("deed/...", "flag/...", "event/...",
## "fill/..."), or {} for one that's since been cut.
static func find(key: String) -> Dictionary:
	var name := key.get_slice("/", 1)
	match key.get_slice("/", 0):
		"deed":
			var deed := key.trim_prefix("deed/")
			if DEEDS.has(deed):
				return DEEDS[deed]
			if is_takings(deed):
				var story := TAKINGS_DEED.duplicate()
				story["text"] = String(story["text"]).format({"who": deed.trim_prefix("Took ").trim_suffix("'s stolen takings back")})
				return story
		"flag":
			return FLAGS.get(name, {})
		"event":
			return EVENTS.get(name, {})
		"fill":
			return FILLERS.get(name, {})
	return {}


static func is_takings(deed: String) -> bool:
	return deed.begins_with("Took ") and deed.ends_with("'s stolen takings back")
