class_name Traders
extends RefCounted
## Everyone the player can buy from and sell to, and what they pay, in
## Imperial Kin (item "imperial_kin", see Items). A trader sells what's in
## their stock at `markup` times an item's value (rounded up) and buys the
## kinds of thing in `buys` at `rate` times its value (rounded down, at least
## 1 Kin). What the player sells them goes into their stock to sell back.
## Stock lasts for the session, shared by every window onto that trader.
##
## A stock count of -1 never runs out (Ozzo's pot of noodles).
## "closed" is what the keeper says if asked to trade while the shop's shut
## for curfew (ShopHours).
## A trader with a "faction" goes by your standing with it (Relations): "needs"
## is what they want of you before they'll sell a thing, {"standing": the least
## it can be, "shifts", "shaft", "foundry": Dagbore shifts worked}, "discounts"
## is [standing, scale on the price], best first, "stranger" the scale for
## anyone who hasn't signed on, and below "bar" they won't deal with you at all.
## Everything that asks takes the player's Relations; without, you're nobody.
## `buys` lists item kinds: "food", "drink", "medical", "scrap", "clothes",
## "weapons", "narcotics", "goods" (anything else with a value), or "all"; or single items
## by id.

const KIN := "imperial_kin"

const DEFS := {
	"ozzo": {
		"title": "Ozzo's Synth Noodle",
		"kicker": "Noodle stall",
		"keeper": "Ozzo",
		"stock": {"noodle_bowl": -1, "canned_food": 4, "water": 3, "kaff_can": 4},
		"markup": 1.0,
		"buys": ["food", "drink", "scrap"],
		"rate": 0.5,
		"greeting": "Noodles, beans, water. Kin or scrap, I'm not fussy.",
		"bought": ["Enjoy! Bring the bowl back.", "Pleasure! Eat it while it's hot. Or warm.", "Ozzo thanks you."],
		"sold": ["Into the broth it goes.", "Good, good. Waste nothing.", "Hm. I'll find a use."],
		"refuse": "What am I, a pawn shop? Food, drink or scrap.",
		"broke": "No Kin, no noodles. Ozzo has a family. Somewhere.",
		"closed": "Pot's off, shutter's down. Curfew. Come back at first shift.",
	},
	# In the service ways behind Floor 1's flats: two kitchens with a hole in the
	# wall, the still, the Kings' rep, and the night market (TunnelFolk).
	"tun_dilys": {
		"title": "Dilys's hatch", "kicker": "Tile Street. Her own kitchen", "keeper": "Dilys",
		"stock": {"noodle_bowl": -1, "steamed_bun": 6, "barley_tea": 5}, "markup": 1.0, "buys": ["food"], "rate": 0.5,
		"greeting": "Hot bowls. Mind the drip. That's not mine, that's the ceiling.",
		"bought": ["Bring me the bowl back. I know where you're standing.", "Eat it while it's looking at you.", "There you are, love."],
		"sold": ["That'll go in the pot.", "Lovely. I won't ask."], "refuse": "Can I boil it? Then no, love.",
		"broke": "No Kin, no bowl. ...Oh, go and stand by the heat, at least.", "closed": "Pan's off.",
	},
	"tun_sal": {
		"title": "Things on sticks", "kicker": "Tile Street. Better than Dilys", "keeper": "Sal",
		"stock": {"grilled_skewer": -1, "rice_ball": 6, "canned_food": 3}, "markup": 1.0, "buys": ["food", "scrap"], "rate": 0.5,
		"greeting": "If it'll go on a stick, I've put it on a stick.",
		"bought": ["Hold it by the wood end.", "Tell her you liked it. Loudly.", "Crispy!"],
		"sold": ["I can get a stick through that.", "Good. Good."], "refuse": "Won't go on a stick.",
		"broke": "Smelling's free.", "closed": "Fire's out.",
	},
	"tun_ito": {
		"title": "The reclaim still", "kicker": "Clean water, near enough", "keeper": "Madam Ito",
		"stock": {"water": -1, "recycled_water": 8}, "markup": 0.67, "buys": ["drink", "scrap"], "rate": 0.5,
		"greeting": "Cheaper than downstairs. It's the same water. I'm just honest about where it's been.",
		"bought": ["Small sips.", "Hold it up to the lamp. See? Nothing in it. Hardly.", "Bring back the bottle."],
		"sold": ["Empties. Good. I never have enough empties.", "That will do."], "refuse": "I don't want that in my water.",
		"broke": "Then open your mouth and stand in the Drip.", "closed": "The lamp's out.",
	},
	"tun_tibbs": {
		"title": "Kronos, regional", "kicker": "Ask about our growth plans", "keeper": "Rep Tibbs",
		"stock": {"kronos": 4, "overtime_can": 5, "knuckle_wraps": 2}, "markup": 1.1, "buys": ["narcotics"], "rate": 0.5,
		"greeting": "There's a leaflet. There WAS a leaflet. Mott ate the leaflets.",
		"bought": ["That's going on my sheet!", "You've made my week. That's not a figure of speech.", "Side effects? No comment. Never again."],
		"sold": ["I can put that down as a return.", "Oh, good, stock."], "refuse": "I can't put that on the form.",
		"broke": "I do understand. I really, really do.", "closed": "Out of hours.",
	},
	"tun_dolly": {
		"title": "The night market", "kicker": "Hot food, and quick", "keeper": "Dolly Marsh",
		"stock": {"noodle_bowl": -1, "steamed_bun": 8, "grilled_skewer": 6, "shochu": 3}, "markup": 0.9, "buys": ["food", "drink"], "rate": 0.6,
		"greeting": "No names, no lamps, no change. What do you fancy?",
		"bought": ["Get that inside you.", "Eat it like you might have to run.", "Bless you. Next!"],
		"sold": ["That's tomorrow's soup.", "Ta, love."], "refuse": "I'm food. Try the lads.",
		"broke": "You can owe me. ...No, you can't. I'm sorry. I can't.", "closed": "We're not here.",
	},
	"tun_harry": {
		"title": "Left Harry's", "kicker": "Boots. All of them lefts", "keeper": "Left Harry",
		"stock": {"hobnail_boots": 2, "pit_boots": 1, "work_gloves": 2, "straw_hat": 1}, "markup": 0.7, "buys": ["clothes"], "rate": 0.5,
		"greeting": "Half price! Because they're half... because they're a bargain!",
		"bought": ["You'll lean a bit. It's distinguished.", "Walk them in. Walk them round.", "No returns. I mean it, I've nowhere to put them."],
		"sold": ["Is this a right? I don't touch rights. ...Go on.", "Lovely bit of sole."], "refuse": "You can't put a foot in that.",
		"broke": "You could hop.", "closed": "Packed up.",
	},
	"tun_ruck": {
		"title": "Ruck's blanket", "kicker": "Tools. Don't ask", "keeper": "Ruck",
		"stock": {"lockpick": 8, "pry_bar": 1, "pipe_wrench": 1, "batteries": 5, "soldering_iron": 1, "copper_coil": 2}, "markup": 1.0, "buys": ["scrap", "goods", "weapons"], "rate": 0.55,
		"greeting": "Don't ask.",
		"bought": ["You didn't get it here.", "Look after it. Somebody did.", "Right."],
		"sold": ["I didn't ask. See how easy that is?", "Fine.", "Right."], "refuse": "What would I do with that?",
		"broke": "Then put it down.", "closed": "No.",
	},
	"tun_quill": {
		"title": "Quill's tray", "kicker": "Something for everything", "keeper": "Quill",
		"stock": {"bandage_roll": 4, "numbrel": 3, "vigoril": 2, "moramend": 1, "medkit": 1}, "markup": 0.9, "buys": ["medical", "narcotics"], "rate": 0.6,
		"greeting": "What hurts? Point. No, higher. Is it THERE?",
		"bought": ["Half. Start with half.", "Sit down first. Trust me.", "If it goes purple, that's normal. If it doesn't, come back."],
		"sold": ["Ooh, I've not had one of these. I'll have one of these.", "I'll find it a good home."], "refuse": "You can't swallow that. I've tried.",
		"broke": "I do a free one. It's called lying down.", "closed": "Surgery's closed.",
	},
	# Over the bar at the Baseline Boozer, and the man who sidles in (BoozerEvents).
	"goro": {
		"title": "The Baseline Boozer",
		"kicker": "Bottles and tins to go",
		"keeper": "Goro",
		"stock": {"draft_bottle": -1, "shochu": 5, "ration_bar": 6, "canned_food": 3, "water": 4},
		"markup": 1.0,
		"buys": ["food", "drink"],
		"rate": 0.5,
		"greeting": "Bottles to carry out. Drink them on my step and I'll charge you rent.",
		"bought": ["Bring the empty back. Half a Kin off.", "Walk safe.", "Don't open it near a flame. Either of them."],
		"sold": ["I can use that.", "That goes on the shelf.", "Fair."],
		"refuse": "This is a bar. If I can't pour it or grill it, I don't want it.",
		"broke": "No credit. The last one who asked is still on the barred list.",
		"closed": "Bar's shut.",
	},
	# On Floor 2: dearer than downstairs, for the Kings' cut of it (Sabos).
	"sabos": {
		"title": "Sabo's General Provisions",
		"kicker": "Est. forty-three years. Protected premises",
		"keeper": "Ilka",
		"stock": {"canned_food": 8, "ration_bar": 6, "rice_ball": 6, "water": 6, "barley_tea": 4, "kaff_can": 5, "siphoned_water": 4},
		"markup": 1.35,
		"buys": ["food", "drink"],
		"rate": 0.5,
		"greeting": "Everything but the red shelf. And I'm sorry about the prices.",
		"bought": ["There you are. Eat it while you're stood up, it's safer.", "Lovely. Mind the step.", "That's one less for him."],
		"sold": ["I can shift that.", "Go on. Quick, before he sees it.", "That'll fill a gap."],
		"refuse": "We're food, love. Only food.",
		"broke": "I can't do credit. I'd like to. He counts.",
		"closed": "We're shut. Knock if it's a baby.",
	},
	"boozer_fence": {
		"title": "Nix's Coat",
		"kicker": "Keep your voice down",
		"keeper": "Nix",
		"stock": {"lockpick": 5, "wrist_chrono": 1, "brass_lighter": 1, "shiv": 1, "bandage_roll": 2},
		"markup": 0.8,
		"buys": ["goods", "weapons", "medical"],
		"rate": 0.55,
		"greeting": "Fell off a hauler. The hauler was moving. Quick, now.",
		"bought": ["Never saw me.", "Lovely. Don't show Grue.", "All yours. It always was."],
		"sold": ["Into the lining it goes.", "I know a man.", "No questions. I like that in a person."],
		"refuse": "Can't move that. Something small, something shiny.",
		"broke": "Kin, friend. I don't do promises.",
		"closed": "Not now.",
	},
	"pawnbroker": {
		"title": "Grue's Pawn Brokers",
		"kicker": "Through the glass",
		"keeper": "Silas Grue",
		"stock": {"wrist_chrono": 1, "data_slate": 1, "brass_lighter": 2, "lockpick": 6, "medkit": 1, "bandage_roll": 3, "canned_food": 2, "shiv": 2, "lead_pipe": 1, "meat_cleaver": 1, "work_gloves": 2, "plated_trousers": 1, "miners_helmet": 1, "quilted_jacket": 1},
		"markup": 1.4,
		"buys": ["all"],
		"rate": 0.4,
		"greeting": "Put it in the tray. Don't tap the glass.",
		"bought": ["Sold. No returns, no refunds, no questions.", "Pleasure. Mind how you go with that.", "Good choice. Better than you deserve."],
		"sold": ["I'll take it. Don't ask me what it's worth, I just told you.", "Into the back with that.", "Fair price. Fair for me."],
		"refuse": "I don't deal in that.",
		"broke": "Kin first. Then we talk.",
		"closed": "We're shut. Curfew. Come back when the lights are up.",
	},
	"morami": {
		"title": "Morami Dispensary",
		"kicker": "Morami Corporation",
		"keeper": "Renji Seto",
		"stock": {"hydrasol": -1, "bandage_roll": 6, "moramend": 8, "vigoril": 5, "numbrel": 4, "medkit": 3, "renewal_serum": 2},
		"markup": 1.5,
		"buys": ["medical"],
		"rate": 0.25,
		"greeting": "Everything on the shelf is genuine. The price reflects that.",
		"bought": ["Good health to you.", "Do read the leaflet. Nobody reads the leaflet.", "An excellent choice. The Emperor's own physicians would nod."],
		"sold": ["Hm. We shall incinerate it, with thanks.", "Unopened? Remarkable. Very well.", "Charitable of us, I think."],
		"refuse": "Morami accepts sealed medicines only. Not... that.",
		"broke": "Longevity is an investment. Do return when you have something to invest.",
		"closed": "The dispensary is closed for curfew. Do try to survive until morning.",
	},
	# Steamed buns under the striped awning, next to Arata's (FukuBuns). There's
	# a fresh batch every morning.
	"buns": {
		"title": "Fuku-Man",
		"kicker": "Lucky steamed buns",
		"keeper": "Haru Fukuda",
		"stock": {"steamed_bun": 12, "rice_ball": 10, "grilled_skewer": 6, "barley_tea": 8},
		"markup": 1.0,
		"buys": ["food", "drink"],
		"rate": 0.4,
		"greeting": "All hot! The rice isn't hot. The rice was never meant to be hot.",
		"bought": ["Two hands! It's hot!", "Eat, eat. Don't let it look at you.", "That's a lucky one. I can tell by the pleats.", "Good choice. They're all good choices."],
		"sold": ["In the pot with it. Nobody will ever know. I'll know.", "Hm! I can wrap that.", "Waste not. My mother's words. My mother's pot, too."],
		"refuse": "Can I steam it? No? Then what's it doing on my counter?",
		"broke": "No Kin? Tch. Come back when you've got two to rub together. Drink some water.",
		"closed": "Stoves are off. Curfew! Fresh batch at first shift.",
	},
	# Batteries and bits, next to the sleep pods (ArataDenki).
	"tailor": {
		"title": "Kasuga the Tailor",
		"kicker": "Second-hand, and better for it",
		"keeper": "Orie Kasuga",
		"stock": {"patched_trousers": 3, "stained_sweater": 2, "work_gloves": 3, "straw_hat": 3, "quilted_jacket": 1},
		"markup": 1.15,
		"buys": ["clothes"],
		"rate": 0.55,
		"greeting": "It's all been somebody's. I've got most of the somebody out.",
		"bought": ["Wear it in. It's shy.", "Cold wash. If you find any water.", "That'll see you out. I mean that nicely."],
		"sold": ["There's a good yard of cloth in that.", "I'll boil it first.", "I sewed this. I remember the elbow."],
		"refuse": "I can't thread a needle through that, dear. Clothes.",
		"broke": "Not on tick. You've seen what happens.",
		"closed": "Shutter's down. I'm still in here. It's just that I'm shut.",
	},
	"electrics": {
		"title": "Arata Denki",
		"kicker": "Parts, cells and repairs",
		"keeper": "Jiro Arata",
		"stock": {"batteries": 8, "fuse_pack": 6, "copper_coil": 5, "circuit_board": 3, "soldering_iron": 1, "pocket_vox": 2, "data_slate": 1, "wrist_chrono": 1},
		"markup": 1.2,
		"buys": ["scrap", "batteries", "fuse_pack", "copper_coil", "circuit_board", "recording_core", "soldering_iron", "pocket_vox", "data_slate", "wrist_chrono", "copper_ore", "silver_ore", "veyrite"],
		"rate": 0.5,
		"greeting": "Everything here works. If it doesn't work, it's parts. Parts always work.",
		"bought": ["Tested this morning. Twice.", "Keep it dry. Keep yourself dry too, while you're holding it.", "Good. That one was starting to hum at me."],
		"sold": ["Hm. There's a good capacitor in that.", "I'll have it singing by first shift.", "Somebody has been inside this with a spoon."],
		"refuse": "Does it take a current? No? Then what would I do with it?",
		"broke": "No Kin, no current. Even the Tree has to be plugged in.",
		"closed": "Shut for curfew. Come back when the lights are up.",
	},
	# Masks, and the filters behind their teeth, on the east side (MenYa).
	"masks": {
		"title": "Men-ya",
		"kicker": "Masks, carved and filtered",
		"keeper": "Isamu Kure",
		"stock": {"blank_mask": 4, "fox_mask": 3, "old_man_mask": 2, "demon_mask": 2},
		"markup": 1.2,
		"buys": ["blank_mask", "fox_mask", "old_man_mask", "demon_mask", "kings_rag"],
		"rate": 0.5,
		"greeting": "Pick whoever you like. I'll believe you.",
		"bought": ["It suits you. I think. I'd have to take your word for it.", "Tie it above the ears. Now, have we met?", "Good. That one was getting restless."],
		"sold": ["Welcome home, you.", "Ah, I know this one. It's the people I can't do.", "Somebody's been crying in this. I'll air it."],
		"refuse": "That hasn't got a face. I only know what to do with faces.",
		"broke": "No Kin? Then you'll have to go out as yourself. I'm sorry.",
		"closed": "Shut for curfew. They need the dark to settle.",
	},
	# What they fight over Floor 3 with, from the woman who makes it (WarCrew).
	"three_spanner": {
		"title": "Ma Spanner's Bench",
		"kicker": "Guns, mostly",
		"keeper": "Ma Spanner",
		"stock": {"pipe_pistol": 4, "slam_gun": 2, "rattler": 1, "pistol_rounds": 60, "shotgun_shells": 20, "rivets": 24},
		"markup": 1.0,
		"buys": ["scrap", "weapons", "copper_coil"],
		"rate": 0.5,
		"greeting": "All my own work. If it doesn't go off, bring it back. If it does and it shouldn't have, bring back what you can.",
		"bought": ["Lovely. Arm's length, dear.", "That one's a good one. I think it's that one.", "Don't drop it. Don't lend it. Don't look down it."],
		"sold": ["Ooh, that'll make a spring.", "I can get a barrel out of that.", "Waste not."],
		"refuse": "I can't make a gun out of that. I've thought about it.",
		"broke": "It's Kin or pipe, dear. I'm not a charity. I'm an armoury.",
		"closed": "Not now, dear, I'm counting.",
	},
	# Cheap guns behind thick glass, on the west concourse (RuneTech).
	"runetech": {
		"title": "RuneTech",
		"kicker": "Adequate protection",
		"keeper": "Magnus Thole",
		"stock": {"rune_pistol": 3, "rune_smg": 1, "rune_shotgun": 2, "pistol_rounds": -1, "shotgun_shells": -1, "rune_baton": 4, "padded_vest": 3, "plate_vest": 1, "ballistic_helmet": 2},
		"markup": 1.2,
		"buys": ["weapons", "padded_vest", "plate_vest", "ballistic_helmet"],
		"rate": 0.35,
		"greeting": "Everything on this side of the glass is for sale. The glass isn't.",
		"bought": ["An adequate choice.", "Point it away from the logo, please.", "That comes with a leaflet. The leaflet comes with a disclaimer.", "Congratulations. You're eleven per cent safer."],
		"sold": ["Hm. Hardly used. I shan't ask why.", "We'll recondition it. That means wipe it.", "Head Office will be thrilled. They won't, but I'll say so."],
		"refuse": "RuneTech buys arms and armour. That's neither. I'm not sure what that is.",
		"broke": "I'm afraid protection's affordable, not free. There is a difference, and it's on the label.",
		"closed": "RuneTech is closed for curfew. Adequate protection resumes at first shift.",
	},
	# Behind the Dagbore Employment Centre (CompanyOutlet, which tops
	# it up overnight). It keeps the Centre's hours: always open.
	"dagbore": {
		"title": "Dagbore Company Outlet",
		"kicker": "Tools, kit and clothing",
		"keeper": "Orrin Pell",
		"faction": "dagbore_industries",
		"stock": {"batteries": -1, "bandage_roll": 6, "work_gloves": 3, "pry_bar": 2, "miners_helmet": 2, "dagbore_trousers": 2, "pit_boots": 2, "dagbore_pick": 2, "foundry_gauntlets": 2, "dagbore_jacket": 2, "medkit": 2, "foreman_coat": 1, "tempered_pick": 1, "site_plate": 1},
		"needs": {
			"dagbore_trousers": {"shifts": 1},
			"pit_boots": {"shifts": 1},
			"dagbore_pick": {"shaft": 1},
			"foundry_gauntlets": {"foundry": 1},
			"dagbore_jacket": {"standing": 15},
			"medkit": {"standing": 15},
			"foreman_coat": {"standing": 40},
			"tempered_pick": {"standing": 40, "shaft": 3},
			"site_plate": {"standing": 75},
		},
		"bar": -14,
		"markup": 1.2,
		"stranger": 1.25,
		"discounts": [[75, 0.75], [40, 0.85], [15, 0.92]],
		"buys": ["miners_helmet", "work_gloves", "pry_bar", "dagbore_pick", "tempered_pick", "dagbore_jacket", "dagbore_trousers", "pit_boots", "foundry_gauntlets", "foreman_coat", "site_plate"],
		"rate": 0.4,
		"greeting": "Company outlet. What you can have depends on what you've done.",
		"bought": ["Sign here. And here. That one's just for me.", "It's yours. Until it's a claim.", "That's come out of a sealed crate. I unsealed it myself.", "Wear it in before you need it."],
		"sold": ["Returned to stores. I'll say it was never worn.", "I'll hose it down.", "Back on the shelf. It's had shorter trips."],
		"refuse": "I take back company kit. That isn't, and I'd have to fill in a form about it.",
		"locked": ["That shelf's not open to you yet. Put the shifts in.", "I can't put that in your hands. Your record's not long enough to reach it.", "Not on your card. Not yet."],
		"broke": "I can't dock it from your pay. Well, I can. You wouldn't like what's left.",
		"barred": "Your number's flagged. Work it off, then come and see me.",
		"closed": "Not now.",
	},
	# Recycled and siphoned, between Grue's and the Boozer (NigoriMizu, which
	# tops up what runs out overnight).
	"water": {
		"title": "Nigori Mizu",
		"kicker": "Recycled and siphoned water",
		"keeper": "Genzo Shimizu",
		"stock": {"recycled_water": -1, "siphoned_water": -1, "barley_tea": 6, "water_jug": 3},
		"markup": 1.0,
		"buys": ["drink", "copper_coil"],
		"rate": 0.5,
		"greeting": "Cloudy's one, siphoned's two, and the tea won't hurt you.",
		"bought": ["Drink it quick. It doesn't improve.", "Bring the bottle back. It's been round the block more than you have.", "Hold your nose and think of rain."],
		"sold": ["Into number one with it.", "I can stretch that. Two bottles, maybe three.", "Hm. Cleaner than mine. Don't tell anyone."],
		"refuse": "Is it wet? Was it ever wet? Then no.",
		"broke": "One Kin. It's ONE Kin. You'd pay more to be spat on.",
		"closed": "Shut for curfew. Come back when the lights are up.",
	},
	# Always open, at the end of the south concourse (DagMart, which tops up
	# what's sold every morning).
	"dagmart": {
		"title": "Dag-Mart",
		"kicker": "Everything. Always.",
		"keeper": "Minato",
		"stock": {"dag_bento": 8, "mystery_rice": 8, "ration_bar": 10, "canned_food": 6, "water": 10, "kaff_can": 8, "overtime_can": 6, "batteries": 6, "bandage_roll": 4},
		"markup": 1.75,
		"buys": ["food", "drink", "batteries"],
		"rate": 0.2,
		"greeting": "Would you like that heated? The microwave's more of a light.",
		"bought": ["Thank you for shopping at Dag-Mart.", "Do you want a bag? The bag's extra. It isn't, I just say that.", "Please enjoy it at a time of your choosing.", "That's the last fresh one. They're all the last fresh one."],
		"sold": ["I'll put it back on the shelf. That's where most of it comes from.", "There's a button for this. There.", "Head office pays a fifth. I'm sorry. I'd pay more, I haven't got more."],
		"refuse": "I can only take things we sell. It won't scan. Nothing I own scans.",
		"broke": "It says INSUFFICIENT. That's the till, that's not me. I'd never say it like that.",
		"closed": "We don't close. I don't know how you'd do it.",
	},
	# News tiles, from the burnt-out print shop on the west concourse
	# (NewsShop). The news itself is paid for on the tile (NewsDesk.pay).
	"news": {
		"title": "Kawaraban",
		"kicker": "Home of The Daily Tile",
		"keeper": "Fude",
		"stock": {"news_tile": 4, "batteries": 6, "kaff_can": 5, "ration_bar": 4},
		"markup": 1.0,
		"buys": ["scrap", "circuit_board", "data_slate", "copper_coil"],
		"rate": 0.5,
		"greeting": "Tiles are at the front. Today's is on it already. After that it's two Kin a day, in the slot.",
		"bought": ["Hold it by the ridge. The other end gets warm.", "If it goes dark, hit it. If it goes darker, bring it back.", "It's true by the time you've read it.", "All of it's true, except the corrections. Those are truer."],
		"sold": ["That'll be somebody's front page by Thursday.", "There's half a tile in that, if you squint.", "Granny'll eat it."],
		"refuse": "I can't get a signal out of that.",
		"broke": "Can't do it for less. You can read the top story off the board for nothing. Everybody does.",
		"closed": "Shut for curfew. That humming's tomorrow.",
	},
	# Mama Suda, in the squat across the corridor from him (DrugDen).
	"den": {
		"title": "The Midnight",
		"kicker": "Something for the dark",
		"keeper": "Mama Suda",
		"stock": {"glim": 6, "bandage_roll": 2, "water": 2, "numbrel": 1, "lockpick": 3, "brass_lighter": 1},
		"markup": 1.1,
		"buys": ["medical", "narcotics", "food"],
		"rate": 0.65,
		"greeting": "I pay well for medicine. Better than the people who made it.",
		"bought": ["One at a time. I mean it.", "Slowly, and sitting down.", "If you get cold, tell somebody."],
		"sold": ["Good. That's somebody's bad night sorted.", "I won't ask who's missing this.", "That'll keep one of them breathing."],
		"refuse": "Can they swallow it? Then what use is it to me?",
		"broke": "No. They all say tomorrow. It's never tomorrow in here.",
		"closed": "Not now.",
	},
	# A hatch with no sign on the service corridor, and whoever's behind it
	# (PrizeHatch): Kin for what Tengoku's counter gives out. The Kings' cut
	# comes off first, and a smaller one if they know you.
	"tengoku_hatch": {
		"title": "A hatch",
		"kicker": "There's no sign",
		"keeper": "A gloved hand",
		"stock": {},
		"markup": 1.0,
		"buys": ["heaven_plaque", "heaven_plaque_gold"],
		"rate": 0.8,
		"greeting": "The hand turns over and waits, palm up. A fifth of whatever's in it is the Kings'.",
		"bought": ["The hand slides it across."],
		"sold": ["The hand weighs it, once, and counts Kin on to the steel.", "The Kin comes out in a neat stack. One in five goes into a red tin first.", "Fingers tap the steel twice. That's a thank you, or a door closing."],
		"refuse": "The hand pushes it back out with one finger. Heaven, or nothing.",
		"broke": "The hand waits.",
		"closed": "The hatch is shut.",
	},
	"tengoku_hatch_rep": {
		"title": "A hatch",
		"kicker": "There's no sign, but they know you",
		"keeper": "A gloved hand",
		"stock": {},
		"markup": 1.0,
		"buys": ["heaven_plaque", "heaven_plaque_gold"],
		"rate": 0.95,
		"greeting": "The hand sees who it is, and turns the red tin to face the wall.",
		"bought": ["The hand slides it across."],
		"sold": ["The hand counts it out, then puts one more on top.", "The red tin stays shut. Mostly.", "Fingers tap the steel twice. Respect, from the wrist down."],
		"refuse": "The hand pushes it back out with one finger. Heaven, or nothing.",
		"broke": "The hand waits.",
		"closed": "The hatch is shut.",
	},
}

## Trader id -> {item id: count}, made from DEFS the first time it's asked for.
static var _stock := {}


## For saves: what's changed hands so far. load_state({}) starts afresh.
static func save_state() -> Dictionary:
	return _stock.duplicate(true)


static func load_state(state: Dictionary) -> void:
	_stock = {}
	for trader: String in state:
		if not DEFS.has(trader):
			continue
		var items: Dictionary = state[trader]
		_stock[trader] = {}
		for id: String in items:
			if Items.DEFS.has(id):
				_stock[trader][id] = items[id]
		# Sold out is kept as a 0, so anything missing is new since the save.
		var usual: Dictionary = DEFS[trader].get("stock", {})
		for id: String in usual:
			if not items.has(id):
				_stock[trader][id] = usual[id]


static func title(trader: String) -> String:
	return DEFS.get(trader, {}).get("title", trader)


static func line(trader: String, key: String) -> String:
	var value: Variant = DEFS.get(trader, {}).get(key, "")
	if value is Array:
		return (value as Array).pick_random()
	return String(value)


## What the trader has for sale: item id -> count (-1 for endless).
static func stock(trader: String) -> Dictionary:
	if not _stock.has(trader):
		_stock[trader] = (DEFS.get(trader, {}).get("stock", {}) as Dictionary).duplicate()
	return _stock[trader]


## The stock as an ordered list of [id, count], most expensive last.
static func listing(trader: String) -> Array:
	var result: Array = []
	var items := stock(trader)
	for id: String in items:
		if int(items[id]) != 0:
			result.append([id, int(items[id])])
	result.sort_custom(func(a: Array, b: Array) -> bool: return Items.value(a[0]) < Items.value(b[0]))
	return result


## True if they won't deal with somebody of this standing.
static func is_barred(trader: String, relations: Relations) -> bool:
	var def: Dictionary = DEFS.get(trader, {})
	return def.has("bar") and _standing(def, relations) < int(def["bar"])


## What the trader still wants of you before they'll sell this, a line each;
## empty if they'll sell it. See "needs".
static func unmet(trader: String, id: String, relations: Relations = null) -> PackedStringArray:
	var def: Dictionary = DEFS.get(trader, {})
	var needs: Dictionary = (def.get("needs", {}) as Dictionary).get(id, {})
	var lines: PackedStringArray = []
	if needs.has("standing") and _standing(def, relations) < int(needs["standing"]):
		lines.append("%s standing with %s" % [Factions.tier(int(needs["standing"]))["name"], Factions.DEFS[def["faction"]]["short"]])
	for work: Array in [["shifts", "", "worked for Dagbore"], ["shaft", "shaft", "down Deep Shaft 7"], ["foundry", "foundry", "at Foundry 9"]]:
		var left := int(needs.get(work[0], 0)) - DagboreLabour.shifts_worked(work[1])
		if left > 0:
			lines.append("%d%s shift%s %s" % [left, " more" if DagboreLabour.shifts_worked(work[1]) > 0 else "", "" if left == 1 else "s", work[2]])
	return lines


## Everything the trader deals in that they'd sell you, in stock or not.
static func unlocked(trader: String, relations: Relations) -> Array[String]:
	var ids: Array[String] = []
	for id: String in DEFS.get(trader, {}).get("stock", {}):
		if unmet(trader, id, relations).is_empty():
			ids.append(id)
	return ids


static func _standing(def: Dictionary, relations: Relations) -> int:
	return relations.standing(def["faction"]) if relations and def.has("faction") else 0


## Kin to buy one from the trader, or a box of them (Items.box).
static func buy_price(trader: String, id: String, relations: Relations = null) -> int:
	var def: Dictionary = DEFS.get(trader, {})
	var markup: float = def.get("markup", 1.0)
	if def.has("stranger") and not DagboreLabour.is_enrolled():
		markup *= float(def["stranger"])
	for discount: Array in def.get("discounts", []):
		if _standing(def, relations) >= int(discount[0]):
			markup *= float(discount[1])
			break
	return maxi(1, ceili(Items.value(id) * Items.box(id) * markup))


## Kin the trader pays for one, or 0 if they won't take it.
static func sell_price(trader: String, id: String) -> int:
	if not buys(trader, id):
		return 0
	var rate: float = DEFS.get(trader, {}).get("rate", 0.5)
	return maxi(1, floori(Items.value(id) * rate * ResidentsPermits.trade_bonus(trader)))


static func buys(trader: String, id: String) -> bool:
	if Items.value(id) <= 0 or id == KIN:
		return false
	var kinds: Array = DEFS.get(trader, {}).get("buys", [])
	return "all" in kinds or kind(id) in kinds or id in kinds


## The broad kind of an item, for what traders will buy.
static func kind(id: String) -> String:
	var def: Dictionary = Items.DEFS.get(id, {})
	if def.has("eat"):
		return "food"
	if def.has("drink"):
		return "drink"
	if def.has("narcotic"):
		return "narcotics"
	if def.has("boost") or def.has("heal"):
		return "medical"
	if Weapons.is_weapon(id) or Guns.is_gun(id) or Guns.is_ammo(id):
		return "weapons"
	if def.has("equip"):
		return "clothes"
	if id == "scrap":
		return "scrap"
	return "goods"


## Buys `amount` from the trader (in boxes, for what comes in them: see
## Items.box). Returns how many of those the player got; `why`
## (if given) gets "broke", "full", "sold_out" or "locked" when it's fewer.
static func buy(trader: String, id: String, amount: int, inventory: Inventory, why: Array = [], relations: Relations = null) -> int:
	if is_barred(trader, relations) or not unmet(trader, id, relations).is_empty():
		why.append("locked")
		return 0
	var items := stock(trader)
	var have := int(items.get(id, 0))
	if have == 0:
		why.append("sold_out")
		return 0
	if have > 0 and have < amount:
		amount = have
		why.append("sold_out")
	var price := buy_price(trader, id, relations)
	var affordable := inventory.count(KIN) / price
	if affordable < amount:
		amount = affordable
		why.append("broke")
	var box := Items.box(id)
	var fits := inventory.how_many_fit(id, amount * box) / box
	if fits < amount:
		amount = fits
		why.append("full")
	if amount <= 0:
		return 0
	inventory.remove(KIN, price * amount)
	inventory.add(id, amount * box)
	if id == NewsDesk.DEVICE:
		NewsDesk.bought()
	if have > 0:
		items[id] = have - amount
	return amount


## Sells `amount` of an item to the trader. Returns how many went.
static func sell(trader: String, id: String, amount: int, inventory: Inventory, why: Array = []) -> int:
	var price := sell_price(trader, id)
	if price <= 0:
		why.append("refused")
		return 0
	amount = mini(amount, inventory.count(id))
	if amount <= 0:
		return 0
	# The Kin needs a slot; selling a whole stack frees one up.
	if inventory.how_many_fit(KIN, price * amount) < price * amount and inventory.count(KIN) == 0 and inventory.count(id) > amount:
		why.append("full")
		return 0
	inventory.remove(id, amount)
	inventory.add(KIN, price * amount)
	var items := stock(trader)
	if int(items.get(id, 0)) >= 0:
		items[id] = int(items.get(id, 0)) + amount
	return amount
