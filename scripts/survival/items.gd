class_name Items
extends RefCounted
## Item definitions. "eat", "drink" and "heal" say what using one does;
## items without them are materials, kept for crafting later.
## "weight" is in kg per item, "stack" is how many fit in one backpack slot,
## "equip" names the equipment slot a wearable item goes in, and "value" is
## what it's worth in Imperial Kin (see Traders for buying and selling); an
## item with no value can't be sold. "stim" makes a usable combat stim:
## {seconds, strength (punch damage scale), endurance (stamina cost scale),
## thirst (water it costs you)}, see SurvivalStats.take_stim(). "boost" makes
## a medicine that works for a while: {seconds, and any of mend (health a
## second), hurt (scale on damage taken), wind (scale on stamina recovery)},
## see SurvivalStats.add_boost(), which also has "overdose" and "after".
## "protect" is the share of each kind of damage it takes off when worn, and
## "bulk" how much more stamina running in it takes: see Armour. "covers" lists the parts of the body
## it does that for, if not just the usual ones for where it's worn.
## "hides" is a mask nobody knows you in (Disguise), and "filter" how well it
## cleans bad air, 0 to 1 (BadAir).
## "narcotic" keeps respectable shops from buying it (Traders). "effect" says what that does in a tooltip.
## "foul" is the chance, 0 to 1, that it turns your stomach
## (SurvivalStats.upset_stomach()).
## "booze" is how many drinks it counts as (SurvivalStats.drunk).
## "tool" marks something that's used without being used up, and "fits"
## something that goes into another item (its id); Player.use_slot() handles
## both. "opens" marks something with something else inside
## (AtriumEvents.open_package), and "read" something to read (NewsReader),
## which isn't used up either. "box" is how many come in a box, for things
## traders only sell by the box: about a magazine's worth of ammunition.

## What a top with arms in it covers (HitZones).
const SLEEVED: Array[String] = [HitZones.CHEST, HitZones.BELLY, HitZones.BACK, HitZones.KIDNEYS, HitZones.SHOULDER, HitZones.ARM]

static var DEFS := {
	"canned_food": {"name": "Canned beans", "eat": 35.0, "color": Color(0.7, 0.55, 0.3), "key": "1", "weight": 0.4, "value": 4, "stack": 10, "short": "Can"},
	"water": {"name": "Water bottle", "drink": 45.0, "color": Color(0.35, 0.6, 0.85), "key": "2", "weight": 0.5, "value": 3, "stack": 5, "short": "H2O"},
	"medkit": {"name": "First aid kit", "heal": 40.0, "color": Color(0.85, 0.2, 0.2), "key": "3", "weight": 0.8, "value": 18, "stack": 3, "short": "+"},
	"scrap": {"name": "Scrap metal", "color": Color(0.5, 0.5, 0.52), "weight": 1.5, "value": 1, "stack": 20, "short": "Scrap"},
	"straw_hat": {"name": "Straw hat", "color": Color(0.85, 0.72, 0.42), "weight": 0.3, "value": 2, "stack": 1, "equip": "head", "short": "Hat", "description": "Keeps the sun off. Barely."},
	# Imperial Kin: the Imperium's scrip, stamped brass chits paid out for
	# work at the Wesland Working Terminus. Weightless, stacks without limit.
	"imperial_kin": {"name": "Imperial Kin", "color": Color(0.85, 0.66, 0.28), "weight": 0.0, "stack": 99999, "short": "Kin", "description": "Stamped brass chits, the Emperor's aquila on one face and a tithe number on the other. Honest wages for honest toil."},
	"lockpick": {"name": "Lockpick", "color": Color(0.7, 0.72, 0.76), "weight": 0.02, "value": 3, "stack": 20, "short": "Pick", "description": "A bent sliver of spring steel. Snaps if you force it."},
	# What thugs and Kings wear, and what you can strip off them.
	"kings_rag": {"name": "Blood-red rag", "color": Color(0.45, 0.08, 0.07), "weight": 0.1, "value": 2, "stack": 1, "equip": "face", "short": "Rag", "description": "Blood-red cloth tied over the mouth. Half the bruisers in the Heights wear one. Smells of him."},
	"stained_sweater": {"name": "Stained knit sweater", "color": Color(0.42, 0.24, 0.2), "weight": 0.9, "value": 3, "stack": 1, "equip": "torso", "protect": {"blunt": 0.06, "blade": 0.05, "bite": 0.08}, "covers": SLEEVED, "short": "Knit", "description": "Moth-eaten wool, stiff with old blood. Not all of it his."},
	"knuckle_wraps": {"name": "Knuckle wraps", "color": Color(0.38, 0.33, 0.3), "weight": 0.2, "value": 2, "stack": 1, "equip": "hands", "protect": {"blunt": 0.15, "bite": 0.1}, "short": "Wraps", "description": "Grimy wraps, split across the knuckles from use."},
	"patched_trousers": {"name": "Patched trousers", "color": Color(0.32, 0.32, 0.36), "weight": 0.8, "value": 3, "stack": 1, "equip": "legs", "protect": {"blunt": 0.06, "blade": 0.05, "bite": 0.15}, "short": "Trou", "description": "More patch than trouser. The knees have seen a lot of floor."},
	"scrap_pauldron": {"name": "Scrap shoulder plate", "color": Color(0.38, 0.34, 0.3), "weight": 1.1, "value": 6, "stack": 1, "equip": "back", "protect": {"blunt": 0.35, "blade": 0.45, "bite": 0.4, "bullet": 0.2}, "bulk": 0.04, "short": "Plate", "description": "A dented sheet of hull metal on a greasy strap. Stops a blade, once."},
	"hobnail_boots": {"name": "Hobnail boots", "color": Color(0.3, 0.24, 0.18), "weight": 1.4, "value": 6, "stack": 1, "equip": "feet", "protect": {"blunt": 0.3, "blade": 0.25, "bite": 0.5, "bullet": 0.05}, "bulk": 0.02, "short": "Boots", "description": "Heavy, studded, still warm inside."},
	# Isamu Kure's masks (MenYa): what they hide is Disguise's, and what they
	# filter is BadAir's.
	"blank_mask": {"name": "Blank mask", "color": Color(0.88, 0.85, 0.76), "weight": 0.3, "value": 14, "stack": 1, "equip": "face", "hides": true, "protect": {"blunt": 0.05}, "short": "Blank", "description": "White lacquer over cypress, with nobody on it. Broken once and mended with gold. People look at it and remember nothing."},
	"fox_mask": {"name": "Fox mask", "color": Color(0.9, 0.86, 0.78), "weight": 0.5, "value": 28, "stack": 1, "equip": "face", "hides": true, "filter": 0.6, "protect": {"blunt": 0.12, "blade": 0.08, "bite": 0.1}, "short": "Fox", "description": "A white fox with red whiskers, smiling. Two filter cans under the jaw, and a mesh behind the teeth."},
	"old_man_mask": {"name": "Old man mask", "color": Color(0.8, 0.72, 0.56), "weight": 0.7, "value": 36, "stack": 1, "equip": "face", "hides": true, "filter": 1.0, "protect": {"blunt": 0.12, "blade": 0.08, "bite": 0.1}, "short": "Okina", "description": "An old man laughing, tied at the jaw. The beard's real, Kure won't say whose. Behind it is the best filter he makes."},
	"demon_mask": {"name": "Demon mask", "color": Color(0.62, 0.08, 0.05), "weight": 1.0, "value": 44, "stack": 1, "equip": "face", "hides": true, "filter": 0.4, "protect": {"blunt": 0.3, "blade": 0.4, "bite": 0.4, "bullet": 0.1}, "bulk": 0.02, "short": "Demon", "description": "Red lacquer over steel plate, brass teeth, two good horns. It was made to be hit."},
	# Off Jakob's Boyz, for the dark side of Floor 4 (PlantGas).
	"plant_respirator": {"name": "Plant respirator", "color": Color(0.24, 0.26, 0.22), "weight": 1.1, "value": 30, "stack": 1, "equip": "face", "hides": true, "filter": 1.0, "protect": {"blunt": 0.1, "blade": 0.08, "bite": 0.12}, "short": "Resp", "description": "Mechanicators' issue: black rubber, two round eyepieces, and a can that screws into the jaw. J.B. 4 is stamped on the strap. It goes on by itself when there's gas."},
	"plant_filter": {"name": "Gas filter", "color": Color(0.46, 0.5, 0.3), "weight": 0.3, "value": 6, "stack": 6, "short": "Filter", "description": "A tin the size of your fist, packed with charcoal. Good for three or four minutes of what's on Floor 4. Fits the plant respirator."},
	"fool_mask": {"name": "Fool's mask", "color": Color(0.85, 0.74, 0.6), "weight": 0.4, "value": 20, "stack": 1, "equip": "face", "hides": true, "filter": 0.8, "protect": {"blunt": 0.08, "blade": 0.05, "bite": 0.05}, "short": "Fool", "description": "A man whistling through a crooked spout, with a spotted cloth round his head. Kure's own, from before he sold them. You breathe through the whistle."},
	# Work clothes that happen to stop things: off Grue's shelf, or off
	# somebody's back.
	"miners_helmet": {"name": "Miner's helmet", "color": Color(0.72, 0.47, 0.1), "weight": 0.9, "value": 20, "stack": 1, "equip": "head", "protect": {"blunt": 0.4, "blade": 0.35, "bite": 0.4, "bullet": 0.1}, "bulk": 0.02, "short": "Helmet", "description": "A Dagbore pit helmet in chipped yellow, a dent in the crown the shape of a good day. The lamp's been sold. The dent came free."},
	"quilted_jacket": {"name": "Quilted jacket", "color": Color(0.26, 0.31, 0.22), "weight": 1.8, "value": 22, "stack": 1, "equip": "torso", "protect": {"blunt": 0.22, "blade": 0.15, "bite": 0.2, "bullet": 0.04}, "covers": SLEEVED, "bulk": 0.03, "short": "Quilt", "description": "Militia winter issue, stuffed with shredded blanket and stitched in fat squares. A fist gets lost in it on the way in."},
	"work_gloves": {"name": "Rigger's gloves", "color": Color(0.5, 0.34, 0.16), "weight": 0.3, "value": 9, "stack": 1, "equip": "hands", "protect": {"blunt": 0.2, "blade": 0.3, "bite": 0.4}, "short": "Gloves", "description": "Thick hide gloves with a double palm, stiff with somebody else's work. You can catch a cable in these. Or a wrist."},
	"plated_trousers": {"name": "Plated trousers", "color": Color(0.3, 0.27, 0.22), "weight": 2.2, "value": 18, "stack": 1, "equip": "legs", "protect": {"blunt": 0.25, "blade": 0.3, "bite": 0.5, "bullet": 0.1}, "bulk": 0.04, "short": "Plated", "description": "Canvas trousers with a strip of ducting strapped down each shin. You clank. The rats hate them."},
	# Dagbore's own, from the company outlet (CompanyOutlet). Which of it they'll
	# sell you goes by your standing and the shifts you've done (Traders "needs").
	"dagbore_jacket": {"name": "Dagbore work jacket", "color": Color(0.8, 0.34, 0.07), "weight": 1.7, "value": 26, "stack": 1, "equip": "torso", "protect": {"blunt": 0.2, "blade": 0.2, "bite": 0.25, "bullet": 0.04}, "covers": SLEEVED, "bulk": 0.02, "short": "Jacket", "description": "Charcoal wool with an orange yoke and a band of silver tape, so they can find you. The company's name is across the shoulders, so they can prove it."},
	"dagbore_trousers": {"name": "Dagbore work trousers", "color": Color(0.33, 0.3, 0.25), "weight": 1.1, "value": 14, "stack": 1, "equip": "legs", "protect": {"blunt": 0.18, "blade": 0.18, "bite": 0.3}, "short": "Trou", "description": "Heavy canvas, orange at the knees where the kneeling goes. The pockets are sewn shut at the factory. Tools have been going missing."},
	"pit_boots": {"name": "Pit boots", "color": Color(0.35, 0.22, 0.12), "weight": 1.6, "value": 14, "stack": 1, "equip": "feet", "protect": {"blunt": 0.45, "blade": 0.3, "bite": 0.55, "bullet": 0.08}, "bulk": 0.02, "short": "Boots", "description": "Hide boots with a steel cap over the toes, tested by dropping an anvil on them. The tester has asked for a different job."},
	"foundry_gauntlets": {"name": "Foundry gauntlets", "color": Color(0.72, 0.72, 0.7), "weight": 0.5, "value": 18, "stack": 1, "equip": "hands", "protect": {"blunt": 0.25, "blade": 0.4, "bite": 0.5}, "effect": "Steadier hands skimming metal at Foundry 9", "short": "Gaunt", "description": "Silvered hide, stitched double, orange at the cuff. You can hold a ladle in these and still have an opinion about it afterwards."},
	"foreman_coat": {"name": "Foreman's coat", "color": Color(0.6, 0.4, 0.19), "weight": 2.6, "value": 60, "stack": 1, "equip": "torso", "protect": {"blunt": 0.32, "blade": 0.35, "bite": 0.35, "bullet": 0.15}, "covers": SLEEVED, "bulk": 0.03, "short": "Coat", "description": "Black felt, bronze across the shoulders, and thin plate sewn in where a dissatisfied hand might aim. Nobody meets your eye in it."},
	"site_plate": {"name": "Warden's breastplate", "color": Color(0.7, 0.46, 0.22), "weight": 7.0, "value": 120, "stack": 1, "equip": "torso", "protect": {"blunt": 0.45, "blade": 0.6, "bite": 0.55, "bullet": 0.6}, "bulk": 0.13, "short": "Plate", "description": "Bronzed plate, front and back, the pattern the site wardens wear. Dagbore cast it themselves and it shows: it'll outlast whoever's in it."},
	# From Orie Kasuga (KasugaTailor). "carry" is how much more you can carry
	# with it on, in kg. What she makes of other clothes is in Tailoring.
	"sashiko_coat": {"name": "Sashiko coat", "color": Color(0.16, 0.24, 0.44), "weight": 1.3, "value": 26, "stack": 1, "equip": "torso", "protect": {"blunt": 0.16, "blade": 0.2, "bite": 0.22}, "covers": SLEEVED, "short": "Coat", "description": "Indigo work coat, darned all over in white hemp-leaf stitching until there was more thread than cloth. Firemen wore these once. Soaked, they'd walk into a burning house."},
	"porters_pack": {"name": "Porter's pack", "color": Color(0.3, 0.26, 0.18), "weight": 1.2, "value": 34, "stack": 1, "equip": "back", "carry": 6.0, "short": "Pack", "description": "A lift porter's canvas pack on a wide strap, patched with whatever was going. Holds a family's washing, or whatever you tell people it is."},
	# Sold by Ozzo, the vendor machine in the Pawn Brokers, and the broker.
	"noodle_bowl": {"name": "Synth noodles", "eat": 45.0, "color": Color(0.85, 0.7, 0.45), "weight": 0.5, "value": 3, "stack": 4, "short": "Noodle", "description": "Ozzo's finest: grey noodles in a tin bowl of broth nobody asks about."},
	"ration_bar": {"name": "Ration bar", "eat": 20.0, "color": Color(0.6, 0.55, 0.35), "weight": 0.15, "value": 2, "stack": 10, "short": "Bar", "description": "Compressed synth-starch in a foil wrap. Tastes of the wrapper."},
	"kaff_can": {"name": "Can of kaff", "drink": 25.0, "color": Color(0.35, 0.22, 0.15), "weight": 0.35, "value": 2, "stack": 6, "short": "Kaff", "description": "Bitter black kaff, cold from the machine. Keeps a hab worker upright through a fourteen-hour shift."},
	# From Fuku-Man (FukuBuns).
	"steamed_bun": {"name": "Steamed bun", "eat": 30.0, "color": Color(0.9, 0.86, 0.76), "weight": 0.2, "value": 3, "stack": 8, "short": "Bun", "description": "A fat white bun, still hot, pleated by hand. Vat pork and ginger, and onion that's seen the inside of a drain. One in a hundred is lucky."},
	"rice_ball": {"name": "Rice ball", "eat": 20.0, "color": Color(0.88, 0.86, 0.78), "weight": 0.15, "value": 2, "stack": 8, "short": "Rice", "description": "Real rice, or something that's studied rice closely, pressed into a triangle with a strip of black weed to hold it by."},
	"grilled_skewer": {"name": "Grilled skewers", "eat": 42.0, "color": Color(0.5, 0.2, 0.08), "weight": 0.2, "value": 5, "stack": 6, "short": "Skewer", "description": "Two sticks of glazed vat meat and leek, charred at the corners. Ask what it was and he'll tell you what it is: delicious."},
	"barley_tea": {"name": "Barley tea", "drink": 32.0, "color": Color(0.4, 0.19, 0.06), "weight": 0.3, "value": 2, "stack": 6, "short": "Tea", "description": "Brown tea in a clay cup with a paper lid. Tastes of toast. He'd like the cup back."},
	# Only at the Dag-Mart (DagMart). None of it's food, by law.
	"dag_bento": {"name": "Dag-Bento", "eat": 38.0, "color": Color(0.9, 0.55, 0.15), "weight": 0.4, "value": 4, "stack": 4, "short": "Bento", "description": "Rice-style rice, five brown things and a plum, under a paper band. The poster says you'll feel as though it's warm."},
	"mystery_rice": {"name": "Mystery rice ball", "eat": 22.0, "foul": 0.12, "color": Color(0.35, 0.26, 0.6), "weight": 0.15, "value": 2, "stack": 8, "short": "Rice?", "description": "A rice ball in black film. Where the others say plum or salmon, this one has a question mark, and it's not being playful."},
	"overtime_can": {"name": "Overtime", "drink": 15.0, "boost": {"seconds": 120.0, "wind": 1.3, "after": {"id": "overtime_crash", "label": "Clocked off", "seconds": 60.0, "wind": 0.75}}, "effect": "Stamina comes back 30% faster for 120 s, then slower for 60 s", "color": Color(0.95, 0.75, 0.08), "weight": 0.35, "value": 4, "stack": 6, "short": "O.T.", "description": "A tall yellow can that tastes of coins and pears. SLEEP IS A HABIT, it says, and round the back, in small print, who to ring."},
	# Taken away from the Baseline Boozer.
	"draft_bottle": {"name": "Bottled Baseline", "drink": 20.0, "booze": 1.0, "color": Color(0.5, 0.28, 0.1), "weight": 0.6, "value": 3, "stack": 6, "short": "Draft", "description": "Baseline Draft in brown glass with a crimped cap, bottled by Goro in the back. The label gives the altitude instead of the strength."},
	"shochu": {"name": "Foundry shochu", "heal": 12.0, "drink": -10.0, "booze": 2.5, "color": Color(0.8, 0.5, 0.15), "weight": 0.5, "value": 6, "stack": 4, "short": "Shochu", "description": "Still-run spirit in a reagent flask, stoppered with a rag. The label is hand-brushed. Takes the edge off a cracked rib, and the enamel off a sink."},
	# From Nigori Mizu (NigoriMizu): cheaper than a clean bottle, and
	# worse. (He sells barley tea too, the same as Fuku-Man's.)
	"recycled_water": {"name": "Cloudy water", "drink": 30.0, "foul": 0.25, "color": Color(0.42, 0.4, 0.2), "weight": 0.5, "value": 1, "stack": 5, "short": "Cloudy", "description": "Recycled water in a bottle that's been several other bottles. Things turn over in it, slowly. The label says 再生, reborn, which is one word for it."},
	"siphoned_water": {"name": "Siphoned water", "drink": 40.0, "foul": 0.08, "color": Color(0.4, 0.62, 0.6), "weight": 0.5, "value": 2, "stack": 5, "short": "Siphon", "description": "Drawn off somebody else's main through a rubber hose, and it tastes of both. Nearly clear, if you're quick."},
	"water_jug": {"name": "Big water jug", "drink": 100.0, "foul": 0.08, "color": Color(0.3, 0.5, 0.6), "weight": 4.0, "value": 4, "stack": 2, "short": "Jug", "description": "Four litres off the siphon in a blue plastic jug with a rope handle. Drink it all at once or don't start."},
	# From the Kawaraban (NewsShop): the news comes to it every morning, and
	# using it opens it (NewsReader).
	"news_tile": {"name": "News tile", "read": true, "color": Color(0.25, 0.88, 0.82), "weight": 0.3, "value": 12, "stack": 1, "short": "Tile", "description": "A scorched handheld slab with a grip like a roof tile, a cracked bright screen and a slot in the side for Kin. The Daily Tile lands on it every morning. 瓦版, says the grip: tile print. Use it to read it."},
	"bandage_roll": {"name": "Bandage roll", "heal": 15.0, "color": Color(0.85, 0.82, 0.72), "weight": 0.1, "value": 5, "stack": 5, "short": "Band", "description": "A roll of grey gauze, sealed in waxed paper. Probably clean."},
	"wrist_chrono": {"name": "Wrist chrono", "color": Color(0.75, 0.62, 0.35), "weight": 0.1, "value": 28, "stack": 1, "short": "Chrono", "description": "A wind-up chrono on a cracked leather strap, brass gone green at the edges. Still keeps shift time."},
	"data_slate": {"name": "Cracked data-slate", "color": Color(0.3, 0.45, 0.4), "weight": 0.6, "value": 12, "stack": 1, "short": "Slate", "description": "A hand-held slate with a spidered screen. It still boots, to a lock screen in someone else's name."},
	# The Kronos Kings' combat stim (Brask pays you in it).
	"kronos": {"name": "Kronos", "stim": {"seconds": 120.0, "strength": 1.5, "endurance": 0.5, "thirst": 15.0}, "color": Color(0.95, 0.62, 0.22), "weight": 0.1, "value": 45, "stack": 5, "short": "Kronos", "description": "A brass auto-injector of amber Kronos, CORP. MINING DIVISION still stamped on the barrel. Made to keep crystal miners swinging through three shifts. Hits like a hauler and leaves you parched."},
	# Dispensed by the Morami Corporation (MoramiPharmacy).
	"hydrasol": {"name": "Hydrasol sachet", "drink": 60.0, "eat": 10.0, "color": Color(0.4, 0.72, 1.0), "weight": 0.1, "value": 6, "stack": 10, "short": "Hydra", "description": "A foil sachet of blue salts and sugars that turns any cup of water into a better one. Tastes of nothing, expensively."},
	"moramend": {"name": "Moramend tablets", "boost": {"seconds": 30.0, "mend": 2.0}, "effect": "Mends 60 health over 30 s", "color": Color(0.25, 0.9, 0.7), "weight": 0.05, "value": 16, "stack": 10, "short": "Mend", "description": "A blister of jade-green tablets, the camellia pressed into each one. Wounds close while you walk. Itches like sin."},
	"vigoril": {"name": "Vigoril", "boost": {"seconds": 150.0, "wind": 1.7}, "effect": "Stamina comes back 70% faster for 150 s", "color": Color(1.0, 0.72, 0.25), "weight": 0.05, "value": 18, "stack": 10, "short": "Vigor", "description": "Gold capsules in a white bottle. Inner city clerks take one with breakfast. Your lungs feel two sizes bigger."},
	"numbrel": {"name": "Numbrel", "boost": {"seconds": 150.0, "hurt": 0.65}, "effect": "Hits hurt 35% less for 150 s", "color": Color(0.62, 0.55, 0.95), "weight": 0.05, "value": 24, "stack": 5, "short": "Numb", "description": "A violet painkiller strip for under the tongue. Whatever hits you happens to somebody else, slightly to your left."},
	"renewal_serum": {"name": "Renewal serum", "heal": 100.0, "color": Color(0.3, 1.0, 0.8), "weight": 0.15, "value": 42, "stack": 3, "short": "Renew", "description": "A glass ampoule in a white and gold injector, glowing faintly. The people's edition, says the card: a thousandth part of what keeps the Emperor breathing."},
	# Cooked by Mama Suda in the squat behind Arata Denki (DrugDen, Glimmer).
	"glim": {"name": "Glim", "boost": {"seconds": 90.0, "hurt": 0.6, "wind": 1.4, "overdose": 35.0, "after": {"id": "glim_comedown", "label": "Comedown", "seconds": 60.0, "wind": 0.6, "thirst": 12.0}}, "narcotic": true, "effect": "Hits hurt 40% less, stamina comes back 40% faster for 90 s. Then you pay for it. Never take two", "color": Color(0.62, 0.36, 1.0), "weight": 0.05, "value": 9, "stack": 10, "short": "Glim", "description": "The sawn-off end of a light tube, half full of violet dust and stoppered with rag. It shouldn't still be glowing. Nothing hurts, and everything has gold edges, and then it stops."},
	# Off Tengoku's prize counter (Tengoku), and only worth anything round the back.
	"heaven_plaque": {"name": "Heaven plaque", "color": Color(0.8, 0.8, 0.84), "weight": 0.1, "value": 20, "stack": 10, "short": "Plaque", "description": "A stamped bar of something silver, sealed in red lacquer. 天国, it says: heaven. A keepsake from the Tengoku prize counter, of no cash value whatever, as they'll tell you twice."},
	"heaven_plaque_gold": {"name": "Gold Heaven plaque", "color": Color(1.0, 0.72, 0.24), "weight": 0.1, "value": 100, "stack": 10, "short": "Gold", "description": "The same bar in gold, or in a good story about gold, on black lacquer. People have sat still for nineteen hours for one of these. There's a hatch in the service corridor that never asks how you came by it."},
	# Collected for the Kings from the laundrette on Floor 1 (BraskJob).
	"kings_dues": {"name": "Laundrette takings", "color": Color(0.55, 0.5, 0.42), "weight": 0.4, "stack": 1, "short": "Dues", "description": "A dented steel cash box from the laundrette, heavy with Kin. Three weeks of what Fenn owes the Kronos Kings. Brask is expecting it."},
	# From the atrium's random events (AtriumEvents). "opens" is what's inside.
	"till_takings": {"name": "Stolen takings", "opens": "takings", "color": Color(0.5, 0.42, 0.28), "weight": 0.3, "stack": 1, "short": "Takings", "description": "A canvas money bag, somebody's whole day tied up with red cord. The keeper it was snatched from would like it back. Or you could undo the cord."},
	"courier_parcel": {"name": "Courier's parcel", "opens": "parcel", "color": Color(0.5, 0.34, 0.19), "weight": 0.8, "stack": 1, "short": "Parcel", "description": "Brown paper, good string, URGENT stamped on it in red. For somebody up on Floor 31. It rattles."},
	# From Crake at the sleep pods, to mend his lights (BadWiringQuest).
	"cable_loom": {"name": "Armoured cable", "color": Color(0.85, 0.4, 0.12), "weight": 0.6, "stack": 4, "short": "Cable", "description": "A metre of orange armoured cable with a brass clip crimped on each end, coiled and tied. Too tough for a rat. Probably."},
	# Printed by the sign-up terminals in the Dagbore Employment Centre.
	"dagbore_card": {"name": "Dagbore labour card", "color": Color(0.74, 0.50, 0.26), "weight": 0.02, "stack": 1, "short": "Card", "description": "A stamped card with your face on it, a number, and a bronze bull that seems pleased about something. Property of Dagbore Industries. So, it turns out, are you."},
	# Kiku Hanada's, for going on the residents' register (ResidentsPermits).
	"permit_book": {"name": "Permit book", "color": Color(0.2, 0.42, 0.33), "weight": 0.05, "stack": 1, "short": "Permits", "description": "A little green book with a smiling sun on the cover. Every page is a thing you're allowed to do, signed by somebody who isn't allowed to stop you."},
	"brass_lighter": {"name": "Brass lighter", "color": Color(0.8, 0.62, 0.3), "weight": 0.08, "value": 8, "stack": 1, "short": "Light", "description": "A heavy flip-top lighter, the aquila worn off the lid by somebody's thumb."},
	# F switches the flashlight on; it runs off the batteries (see Flashlight).
	"flashlight": {"name": "Flashlight", "tool": true, "color": Color(0.36, 0.4, 0.22), "key": "F", "weight": 0.4, "stack": 1, "short": "Torch", "description": "A militia angle-head lamp, olive paint worn down to the steel. Clips to your chest and leaves both hands free."},
	"batteries": {"name": "Batteries", "fits": "flashlight", "color": Color(0.85, 0.5, 0.12), "weight": 0.2, "value": 5, "stack": 10, "short": "Cells", "description": "Two fat Voltex heavy cells, taped together so nobody sells you one good one and one dud. A full charge for a flashlight."},
	# From Arata Denki (ArataDenki). Parts to trade, till there's something to mend.
	"fuse_pack": {"name": "Ceramic fuses", "color": Color(0.86, 0.82, 0.72), "weight": 0.1, "value": 4, "stack": 10, "short": "Fuses", "description": "A card of five ceramic fuses, one of them already brown. The other four stand between you and whatever's in the wall."},
	"digi_deck": {"name": "Ma Spanner's hacking deck", "color": Color(0.36, 0.86, 0.68), "weight": 0.9, "value": 90, "stack": 1, "short": "Deck", "description": "A bread-bin lid, a green board and two coils, with a crocodile clip on a length of bell wire. Hold it against a Digi-Lock and it asks the lock nicely, several thousand times a second. MA'S is scratched on the back, in case you lose it."},
	# From the service ways behind Floor 1's flats (TunnelProps).
	"wash_ticket": {"name": "Wash house ticket", "color": Color(0.75, 0.7, 0.55), "weight": 0.0, "value": 0, "stack": 1, "short": "Ticket", "description": "Half a pink ticket from the wash house behind the flats. C. TESK, and under it: ONE SHIRT, WHITE. IRONED."},
	"nells_key": {"name": "Copied key", "color": Color(0.75, 0.6, 0.3), "weight": 0.1, "value": 0, "stack": 1, "short": "Key", "description": "A door key, filed by hand from a copy. Somebody's written N.A. on a bit of tape round the top, in a very neat hand, and there's blue soap in the teeth of it."},
	"chalk_map": {"name": "Wallpaper map", "color": Color(0.8, 0.76, 0.66), "weight": 0.1, "value": 2, "stack": 1, "short": "Map", "description": "The tunnels behind Floor 1, in chalk, on the back of some wallpaper. Two ways in off the landing and one from the lift. The Drip's in the middle, with arrows to TILE STREET, THE FLUES, THE BILGE (wet!!) and THE SHELVES (shh). Behind the shrine it says SOMEBODY LIVES HERE NOW. At the far end of the Bilge it says NOBODY COMES HERE, and somebody's drawn a fish."},
	"motor_key": {"name": "Motor room key", "color": Color(0.4, 0.7, 0.5), "weight": 0.1, "value": 0, "stack": 1, "short": "Key", "description": "A long steel key on a green tag. MOTOR RM, in a nineteen-year-old's best capitals."},
	"drax_case": {"name": "White sample case", "color": Color(0.9, 0.92, 0.87), "weight": 1.6, "value": 0, "stack": 1, "short": "Case", "description": "Bone-white plastic, with a patch ground off the lid. Inside: an empty cylinder in cut foam, a stopwatch, and a brochure on good paper. LOT ONE. PLANT DECK, 41 HEAD. RESULT: EXCELLENT. There's a list of who's been sent one. House Takahashi is at the top. On the last page, SECOND DEMONSTRATION: HAB FLOOR, and a corner torn off where the number was."},
	"copper_coil": {"name": "Copper coil", "color": Color(0.8, 0.42, 0.2), "weight": 0.5, "value": 6, "stack": 10, "short": "Coil", "description": "Enamelled copper wound tight on a bobbin. Half the motors in the Heights are missing one of these. The other half are about to be."},
	"circuit_board": {"name": "Salvaged circuit board", "color": Color(0.14, 0.46, 0.3), "weight": 0.2, "value": 9, "stack": 5, "short": "Board", "description": "A green board out of something that used to think for a living. The gold's still on the contacts, which is more than you can say for most of them."},
	"recording_core": {"name": "Recording core", "color": Color(0.25, 0.8, 0.76), "weight": 0.2, "value": 28, "stack": 5, "short": "Core", "description": "A glass slug in a brass clip, out of a drawer in the Hall of Names. It's warm. If you hold it to your ear there's somebody in there, about to say something."},
	"soldering_iron": {"name": "Soldering iron", "color": Color(0.82, 0.36, 0.12), "weight": 0.3, "value": 14, "stack": 1, "short": "Iron", "description": "A pencil iron with a cork grip and a scorched flex. The end that's hot looks exactly like the end that isn't."},
	"pocket_vox": {"name": "Pocket vox", "color": Color(0.7, 0.16, 0.12), "weight": 0.35, "value": 22, "stack": 1, "short": "Vox", "description": "A pocket receiver in a red bakelite case. Tuned to Dagbore, Dagbore and Dagbore, but there's a dial, so somebody once had hopes."},
	# Out of the walls of Deep Shaft 7 (Ores, OreSeam). The last three have no
	# business being down there.
	"iron_ore": {"name": "Iron ore", "color": Color(0.55, 0.26, 0.16), "weight": 1.0, "value": 3, "stack": 10, "short": "Iron", "description": "A fist of red-brown rock that weighs more than it looks. Dagbore turn it into girders, the girders into floors, and the floors into rent."},
	"copper_ore": {"name": "Copper ore", "color": Color(0.86, 0.42, 0.2), "weight": 1.0, "value": 4, "stack": 10, "short": "Copper", "description": "Bright copper in green rock. Somewhere up top there's a wire waiting to be this."},
	"silver_ore": {"name": "Silver ore", "color": Color(0.8, 0.82, 0.86), "weight": 0.9, "value": 7, "stack": 10, "short": "Silver", "description": "Dark stone with a white shine running through it. They count the pieces twice when it's this."},
	"veyrite": {"name": "Veyrite", "color": Color(0.1, 0.8, 0.66), "weight": 0.6, "value": 12, "stack": 10, "short": "Veyrite", "description": "Teal spars, warm on one side whichever way you turn it. Not on any list Dagbore will show you. Hum near it and it hums back, slightly flat."},
	"ossium": {"name": "Ossium", "color": Color(0.88, 0.82, 0.68), "weight": 0.7, "value": 14, "stack": 10, "short": "Ossium", "description": "A metal the colour of bone, and it grows in knuckles. The old hands won't have it in the cage with them. It's only metal. It's only ever been metal."},
	"lachrym": {"name": "Lachrym", "color": Color(0.55, 0.28, 0.95), "weight": 0.5, "value": 18, "stack": 10, "short": "Lachrym", "description": "Violet beads that never quite set, in a cup of black rock. Tip it and they take a moment to decide to move. Something this heavy shouldn't look this wet."},
	# Melee weapons, held in the hand (see Weapons for how each one fights).
	"shiv": {"name": "Shiv", "color": Color(0.55, 0.52, 0.48), "weight": 0.2, "value": 6, "stack": 1, "equip": "weapon", "short": "Shiv", "description": "A sliver of sheet steel ground to a point, the tang bound in rag and wire. Quick in, quick out. Somebody's blood is still in the wrapping."},
	"lead_pipe": {"name": "Lead pipe", "color": Color(0.42, 0.42, 0.44), "weight": 1.6, "value": 8, "stack": 1, "equip": "weapon", "short": "Pipe", "description": "Half a metre of hab water pipe with the elbow still screwed on the end. Black tape round the grip. Swings forehand and back."},
	"meat_cleaver": {"name": "Meat cleaver", "color": Color(0.5, 0.48, 0.45), "weight": 0.9, "value": 12, "stack": 1, "equip": "weapon", "short": "Cleave", "description": "A noodle-bar cleaver, the edge honed bright and the handle black with grease. Chops through vat-meat gristle. And other gristle."},
	"pipe_wrench": {"name": "Pipe wrench", "color": Color(0.5, 0.12, 0.08), "weight": 2.4, "value": 15, "stack": 1, "equip": "weapon", "short": "Wrench", "description": "A plumber's pipe wrench as long as your forearm, union red paint mostly worn off. Slow to get going. Hits like a falling hab."},
	"nail_bat": {"name": "Nail bat", "color": Color(0.42, 0.33, 0.22), "weight": 1.8, "value": 10, "stack": 1, "equip": "weapon", "short": "Bat", "description": "Packing-crate timber whittled to a handle and shot through with nails. Takes both hands. Leaves a mark."},
	"scaffold_pole": {"name": "Scaffold pole", "color": Color(0.46, 0.46, 0.45), "weight": 3.2, "value": 9, "stack": 1, "equip": "weapon", "short": "Pole", "description": "A snapped length of scaffold tube, a coupler still bolted on the end, taped where the hands go. What the Kronos Kings carry. Keeps trouble at arm's length, and then some."},
	# From Dagbore's outlet. The picks dig as well: see PickWork.bite().
	"pry_bar": {"name": "Pry bar", "color": Color(0.6, 0.2, 0.04), "weight": 1.7, "value": 12, "stack": 1, "equip": "weapon", "short": "Pry", "description": "Half a metre of six-sided steel with a claw at one end and a chisel at the other. For opening things. It isn't fussy which things."},
	"dagbore_pick": {"name": "Miner's pick", "color": Color(0.55, 0.36, 0.18), "weight": 2.8, "value": 26, "stack": 1, "equip": "weapon", "effect": "Digs faster than an issue pick on a shift", "short": "Pick", "description": "Your own pick, with an edge on it. The issue ones have been sharpened by forty people who weren't coming back for them. Takes both hands."},
	"tempered_pick": {"name": "Tempered pick", "color": Color(0.35, 0.38, 0.46), "weight": 2.6, "value": 62, "stack": 1, "equip": "weapon", "effect": "Has ore out of the wall in one blow on a shift", "short": "T. Pick", "description": "Blue steel, tempered at Foundry 9 by somebody who cared. It goes into rock like it had been invited. Takes both hands."},
	# From RuneTech (scripts/runetech/). Guns takes it from here for the first three.
	"rune_pistol": {"name": "T9 pistol", "color": Color(0.3, 0.33, 0.35), "weight": 0.9, "value": 60, "stack": 1, "equip": "weapon", "short": "T9", "description": "A square grey pistol with an arrow on the slide, in case you forget which end. RuneTech make forty thousand a week and test one of them."},
	"rune_smg": {"name": "Raido machine pistol", "color": Color(0.2, 0.22, 0.24), "weight": 2.6, "value": 130, "stack": 1, "equip": "weapon", "short": "Raido", "description": "Pressed steel, a wire stock and no opinion about where any of it goes. The brochure calls it area reassurance."},
	"rune_shotgun": {"name": "Thurs shotgun", "color": Color(0.26, 0.28, 0.3), "weight": 3.4, "value": 105, "stack": 1, "equip": "weapon", "short": "Thurs", "description": "A pump gun for corridors, stairwells and disagreements. The spare shells ride on the side. They're for show. Everything's for show until it isn't."},
	# Off Jakob's Boyz on Floor 3, who make them. Guns takes these too.
	"pipe_pistol": {"name": "Pipe pistol", "color": Color(0.5, 0.33, 0.22), "weight": 1.1, "value": 14, "stack": 1, "equip": "weapon", "short": "Pipe", "description": "Water pipe, a nail, a spring out of a bed and somebody's banister. One round at a time, out of the front, usually. The Boyz lose about a finger a week to these."},
	"slam_gun": {"name": "Slam gun", "color": Color(0.46, 0.34, 0.24), "weight": 2.9, "value": 24, "stack": 1, "equip": "weapon", "short": "Slam", "description": "Two pipes, one inside the other, and a floorboard. Pull the front one back hard and it goes off. It'll also go off if you drop it, lean it or look at it."},
	"drax_carbine": {"name": "Drax Assayer", "color": Color(0.86, 0.88, 0.82), "weight": 2.5, "value": 240, "stack": 1, "equip": "weapon", "short": "Drax", "description": "A rifle with its magazine behind the grip and two sealed green tubes down the side. Bone white, and it weighs nothing. It doesn't bang, it coughs. There's a six-sided badge on the butt, leaking, and a small plate: EVALUATION UNIT. NOT FOR RESALE. There's nowhere on it to put a serial number."},
	"rattler": {"name": "Rattler", "color": Color(0.48, 0.47, 0.44), "weight": 2.4, "value": 38, "stack": 1, "equip": "weapon", "short": "Rattle", "description": "A box, a tube and a stock bent out of a bed frame. It empties itself in about two seconds whether you wanted it to or not, and the name's what's left in it by the end."},
	"final_notice": {"name": "Final Notice", "color": Color(0.16, 0.17, 0.17), "weight": 5.8, "value": 190, "stack": 1, "equip": "weapon", "short": "Notice", "description": "Jakob's own. A Mechanicator's rivet gun, off the girders, with a bottle for a stock and half a saw blade under the nose. It's the only gun on Floor 3 that's ever had a service. The four bands of paint round it were meant as warnings. You get the one."},
	"rivets": {"name": "Rivets", "color": Color(0.7, 0.48, 0.2), "weight": 0.05, "value": 2, "stack": 40, "box": 8, "short": "Rivets", "description": "Steel, round-headed, as long as your thumb. Made for holding buildings up. They'll hold most things to most other things."},
	"pistol_rounds": {"name": "9 mm rounds", "color": Color(0.72, 0.5, 0.25), "weight": 0.012, "value": 1, "stack": 60, "box": 10, "short": "9 mm", "description": "Copper noses in brass jackets, loose out of the box. MOST OF THEM GO OFF, says the lid, and it's hard to argue."},
	"shotgun_shells": {"name": "Shotgun shells", "color": Color(0.7, 0.12, 0.08), "weight": 0.045, "value": 2, "stack": 25, "box": 5, "short": "Shells", "description": "Red card, brass ends, twelve bore. The safety advice is five words long and four of them are POINT AWAY FROM FACE."},
	"rune_baton": {"name": "Telescopic baton", "color": Color(0.45, 0.47, 0.5), "weight": 0.6, "value": 18, "stack": 1, "equip": "weapon", "short": "Baton", "description": "Three lengths of steel tube that live inside a rubber handle until you flick your wrist. The noise does half the work."},
	"padded_vest": {"name": "Padded vest", "color": Color(0.3, 0.33, 0.35), "weight": 2.2, "value": 35, "stack": 1, "equip": "torso", "protect": {"blunt": 0.2, "blade": 0.25, "bite": 0.25, "bullet": 0.35}, "short": "Vest", "description": "Quilted panels over something the label calls ballistic-adjacent fibre. Takes the sting out of most things and the edge off the rest."},
	"plate_vest": {"name": "Plate vest", "color": Color(0.36, 0.4, 0.42), "weight": 7.5, "value": 95, "stack": 1, "equip": "torso", "protect": {"blunt": 0.35, "blade": 0.55, "bite": 0.5, "bullet": 0.65}, "bulk": 0.15, "short": "Plate", "description": "Two pressed plates in a webbing carrier, front and back. Whoever had the sample on the counter was shot twice in it, and only complained about the second."},
	"ballistic_helmet": {"name": "Ballistic helmet", "color": Color(0.36, 0.4, 0.42), "weight": 1.5, "value": 45, "stack": 1, "equip": "head", "protect": {"blunt": 0.4, "blade": 0.45, "bite": 0.45, "bullet": 0.5}, "bulk": 0.03, "short": "Helmet", "description": "A pot of pressed laminate with a green stripe down the middle. Rated for one good knock. It doesn't say whose."},
}

## The order items show in the HUD and the action that uses each.
const USABLE := {
	"use_food": "canned_food",
	"use_water": "water",
	"use_medkit": "medkit",
}


static func display_name(id: String) -> String:
	return DEFS.get(id, {}).get("name", id)


static func is_usable(id: String) -> bool:
	var def: Dictionary = DEFS.get(id, {})
	return def.has("eat") or def.has("drink") or def.has("heal") or def.has("stim") or def.has("tool") or def.has("fits") or def.has("boost") or def.has("opens") or def.has("read")


static func weight(id: String) -> float:
	return DEFS.get(id, {}).get("weight", 0.0)


static func max_stack(id: String) -> int:
	return DEFS.get(id, {}).get("stack", 1)


## How many you get when you buy one from a trader: a boxful, or just the one.
static func box(id: String) -> int:
	return DEFS.get(id, {}).get("box", 1)


## What an item is worth in Imperial Kin; 0 if it can't be traded.
static func value(id: String) -> int:
	return DEFS.get(id, {}).get("value", 0)


static func color(id: String) -> Color:
	return DEFS.get(id, {}).get("color", Color.WHITE)


static func short_name(id: String) -> String:
	return DEFS.get(id, {}).get("short", display_name(id).left(4))


## The equipment slot an item is worn in, or "" if it can't be worn.
static func equip_slot(id: String) -> String:
	return DEFS.get(id, {}).get("equip", "")


## One or two lines describing an item, for tooltips.
static func describe(id: String) -> String:
	var def: Dictionary = DEFS.get(id, {})
	var lines: PackedStringArray = [display_name(id)]
	if def.has("description"):
		lines.append(def["description"])
	if def.has("eat"):
		lines.append("Food +%d" % int(def["eat"]))
	if def.has("drink"):
		lines.append("Water %+d" % int(def["drink"]))
	if def.has("heal"):
		lines.append("Health +%d" % int(def["heal"]))
	if def.has("foul"):
		lines.append("Might turn your stomach" if float(def["foul"]) >= 0.2 else "Probably won't turn your stomach")
	if def.has("booze"):
		lines.append("Strong stuff" if float(def["booze"]) >= 2.0 else "Alcoholic")
	if def.has("stim"):
		var stim: Dictionary = def["stim"]
		lines.append("Punches +%d%%, stamina costs -%d%% for %d s" % [roundi((float(stim["strength"]) - 1.0) * 100.0), roundi((1.0 - float(stim["endurance"])) * 100.0), int(stim["seconds"])])
	if def.has("effect"):
		lines.append(def["effect"])
	if Weapons.is_weapon(id):
		var damage := Weapons.damage_range(id)
		lines.append("Damage %d-%d, reach %.1f m%s" % [int(damage.x), int(damage.y), Weapons.reach(id), ", two hands" if Weapons.DEFS[id].get("two_handed", false) else ""])
	elif Guns.is_gun(id):
		lines.append(Guns.describe(id))
	elif Guns.is_ammo(id):
		lines.append(Guns.fits(id))
	elif def.has("equip"):
		lines.append("Worn on: %s" % Equipment.slot_name(def["equip"]))
	if def.get("hides", false):
		lines.append("Hides your face: rob someone and they'll only know the mask")
	if def.has("filter"):
		lines.append("Filter %d%%: work is easier in sewers, shafts and foundries" % roundi(float(def["filter"]) * 100.0))
	if Armour.describe(id) != "":
		lines.append("%s protection for the %s" % [Armour.grade(id), Armour.describe_cover(id)])
		lines.append("Stops: %s" % Armour.describe(id))
	if Armour.bulk_of_item(id) > 0.0:
		lines.append("Heavy: sprinting and jumping cost %d%% more stamina" % roundi(Armour.bulk_of_item(id) * 100.0))
	if def.has("carry"):
		lines.append("Pockets: carry %d kg more" % roundi(float(def["carry"])))
	if value(id) > 0:
		lines.append("Worth about %d Kin" % value(id))
	lines.append("%.1f kg each, stacks to %d" % [weight(id), max_stack(id)])
	return "\n".join(lines)


## Applies an item's effect to the stats.
static func apply(id: String, stats: SurvivalStats) -> void:
	var def: Dictionary = DEFS.get(id, {})
	if def.has("eat"):
		stats.eat(def["eat"])
	if def.has("drink"):
		stats.drink(def["drink"])
	if def.has("heal"):
		stats.heal(def["heal"])
	if def.has("stim"):
		stats.take_stim(def["stim"])
	if def.has("boost"):
		stats.add_boost(id, def["boost"])
	if def.has("booze"):
		stats.booze(def["booze"])
	if def.has("foul") and randf() < Luck.bad(float(def["foul"])):
		stats.upset_stomach()
