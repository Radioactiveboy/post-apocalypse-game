# Hive City - The Thirteenth Son

A 3D survival game set in the hive cities of Ichiro Prime, built in [Godot 4.8](https://godotengine.org/) with GDScript.

## Play the current build

Every push to `main` builds Web, Windows and Linux versions with GitHub Actions
(see the Actions tab, artifact **builds**). Once itch.io is set up, builds
are also uploaded to a private itch.io page.
The main menu shows the build's number in the bottom right corner (v0.1.316 is
run 316 in the Actions tab); v0.1.0 means it was run from the project folder.

## Run locally

1. Install [Godot 4.8](https://godotengine.org/download) (standard build, not .NET).
2. Open Godot, click **Import**, choose this folder's `project.godot`.
3. Press F5.

Controls: WASD to move, Shift to sprint, Space to jump, mouse to look
(click to capture the mouse, Alt to free it so you can click prompts).
Esc pauses the game: Resume, Options, Quit to Title or Quit. E opens doors, talks, and
opens the search menu on containers and bodies,
1 eats, 2 drinks, 3 uses a first aid kit. F switches the flashlight on and off
(or changes its batteries when they're flat). U opens the character menu
(Tab or I opens it on the backpack, O on the quests, J on the journal, M on the
map; Q and E switch tabs). K makes the next quest under way the current one. Left click punches: a jab first, and click again quickly
to carry on into crosses, hooks, body shots, uppercuts and haymakers. Each punch costs stamina. Hold right click to block, Q rolls out of
the way and C crouches (see [Blocking, dodging and
crouching](#blocking-dodging-and-crouching)). With a gun in hand left click fires,
right click aims and R reloads (see [RuneTech](#runetech)). V switches between
the view over the shoulder and first person (see [First person
view](#first-person-view)). A training dummy stands just inside the
gate hall barricade to practise on.

## Blocking, dodging and crouching

- **Block (hold right click):** a blow from in front does 30% of its damage to
  bare arms and 15% to a weapon, for stamina by how hard it was. Run out and
  the guard breaks. Raise it just as the blow lands (within 0.22 s) for a
  perfect block: no damage, no cost, and whoever threw it staggers. Thugs
  answer a held guard with more haymakers.
- **Dodge (Q):** a roll of about 3 m the way you're moving, or straight back
  if you're not. Nothing thrown at you lands for most of it. Costs 16 stamina.
  Security batons go through a guard, so roll out of those.
- **Crouch (C, on and off):** slower, softer steps, lower than low cover. Night
  thugs, Sub-Rats and lurking thugs notice you from about half as far (much
  further with the flashlight on), Tetsu barely stirs, and a tenant with their
  back to the door doesn't hear you come in. Sprinting, jumping or punching
  stands you up. A blow out of a crouch from behind someone who hasn't noticed
  you does double damage. The plate bottom left says whether anyone's seen you.

Numbers are at the top of `scripts/combat/defence.gd` and
`scripts/character/crouch.gd`. Anything new that watches for the player should
multiply its ranges by `Crouch.visibility(player)`; anything new that strikes
them should check `is_evading()` first, as `Fists` does. To check it all:

```sh
godot --headless --fixed-fps 60 --path . --script res://tools/combat/check_defence.gd    # or with shots=, see the script
```

## First person view

V, or "First person view" in Options, looks out of the survivor's own eyes
instead of over their shoulder. It's remembered in `user://settings.cfg` with
the other options. You see their real body, so clothes, wraps, weapons and
every punch are the same ones everyone else sees. The body always faces where
you look, so there's no sprinting backwards, and E goes for what you're looking
at. Conversations, dying and being knocked out are still seen from outside.

`scripts/character/first_person.gd` moves the player's camera in to the eyes and
`scripts/character/head_tuck.gd` finds them and hides the head. Where a weapon is
held to be in view is `"view"` in `scripts/character/weapon_arms.gd`. To check it:

```sh
godot --headless --fixed-fps 60 --path . --script res://tools/character/first_person_check.gd    # or with shots=, see the script
```

## Flashlight

You start with a flashlight and two spare sets of batteries. F switches it on;
it hangs on your chest and shines where you look, so it works with any weapon.
A set of batteries gives eight minutes of light, shown bottom left while it's
on and on its slot in the backpack. Below 25% the beam dims, below 12% it
flickers, and at 0% it cuts out: press F to fit a spare set, or use the
batteries from the backpack at any time (whatever was left in the old ones is
lost). The charge is kept in saves. Batteries are worth 5 Kin; no shop stocks
them yet. To sell them, add `"batteries"` to a trader's `stock` in
`scripts/shop/traders.gd`. The numbers are at the top of
`scripts/flashlight/flashlight.gd`. How it's made and checked:

```sh
/tmp/bpyvenv/bin/python tools/ui/item_icons/render.py flashlight batteries  # icons, then finish.py
/tmp/bpyvenv/bin/python tools/flashlight/export_model.py                    # in-game models
python3 tools/audio/flashlight_sounds.py assets/audio/sfx
godot --headless --path . --script res://tools/flashlight/check.gd          # or with shots=, see the script
```

## Melee weapons

Six scavenged weapons fight alongside your fists, each with its own model,
backpack icon and pair of moves that chain into a combo like the jab and
cross. Wield one from the backpack (it goes in the Weapon slot on the
Equipment tab) and left click swings it instead of punching; put it away to
go back to bare hands. They hit harder and reach further than a fist, but
cost more stamina, the heavy ones most of all.

| Weapon | Moves | Damage | Where to find one |
| --- | --- | --- | --- |
| Shiv | quick stab, ripping slash | 14-18 | Grue's Pawn Brokers; the stash crate in apartment 1-08 |
| Lead pipe | forehand swing, backhand | 18-20 | Grue's; the boiler crew's tool locker on Floor 1 |
| Meat cleaver | overhead chop, diagonal hack | 20-24 | Grue's; Korven's locker in the apartments |
| Pipe wrench | overhead slam, hooking swing | 28-34 | The open workshop on the south concourse |
| Nail bat | two-handed swing, overhead smash | 30-34 | The gang stash in the service corridors behind the shops; Dozer, at the sleep pods |
| Scaffold pole | two-handed thrust, wide sweep | 22-26, longest reach | The open workshop on the north concourse; the Kings' enforcers carry them |

How each weapon fights is in `scripts/combat/weapons.gd`; the models,
animations and icons are made by scripts in `tools/weapons/` (see
`docs/weapons.md`).

## Picking and hacking locks

Two lock games, three levels each. Both can be tried without a run from
**Lock Bench** on the main menu (`scripts/menu/lock_bench.gd`).

- **Tumbler locks** (`scripts/loot/lockpick_game.gd`; the 3D lock is
  `lock_model.gd`): find the pin that binds, hold click and push the mouse up
  (or hold W) until its gap meets the shear line, and let go. Holding a
  binding pin strains the pick, and past the line it soon snaps. Level 2 and 3
  locks have spool pins, which hang up part way and need pushing twice.
- **Digi-Locks** (`scripts/loot/digilock_game.gd`; the picture is
  `digilock_dial.gdshader`): hold click or Space to brake a ring, and let go
  when the glyph shown in the core is in the gate at the top. The trace fills
  all the while, and jumps if you let go on the wrong glyph or are holding when
  the red sweep crosses the gate.

The Lockpicking skill widens the mark in both. To put a Digi-Lock on
something, set `digital` on a `Stash`, a `KingsGate` or a flat's entry in
`Apartments`, or call `LockPick.open_digital()`. Hacking one takes the item in
`DigiLock.TOOL` (`digi_deck`), **which isn't in `Items.DEFS` yet**, so no
Digi-Locks are placed in the world for now.

`tools/loot/check_locks.gd` plays both and checks how they're offered.

## The back-alley thug

Take the service alley off the south concourse, west of the gate hall (the
one marked SERVICE ACCESS), and a thug jumps you from round the corner at the
far end. He fights with the same punches as you, and a front kick (`scripts/combat/thug.gd`)
and finds his way round on a navigation mesh he bakes for his patch, so he
follows you round corners instead of snagging on walls. In a fight he hangs
just out of reach and circles, steering away from walls, then comes in with a
jab, often two or three together, and backs off again. Now and then he feints a rush to bait
a swing, or shouts and winds up a harder haymaker. He often covers up against your
punches as they start (a third gets through) or slips them to whichever side is
clear, and counters straight away, and he presses harder when you're hurt or out of breath. Each punch that
lands staggers whoever it hits and breaks off their swing. Hit him twice in
quick succession and he shrugs off the next blows for a moment and swings
back. Run far enough, or out of his sight for long enough, and he gives up.
Kill him (level 2, 90 health) and he stays dead: he drops some scrap and a can of food,
and townsfolk who see the body stop and remark on it, the first of them
saying someone should get a Recycler Crew to take it away. About 45 seconds
after that call (or a couple of minutes on, if nobody makes it) the crew turn
up from the service corridor: two workers in orange coveralls and
respirators, one pushing a flatbed cart. They bag the body, load it and wheel
it off, along with anything you left on him; stand over it and they wait and
tell you to move along (`scripts/npc/recycler_crew.gd`). They take everybody
who's lying about in one round, stacked on the cart, then rest for four
minutes; during curfew they let the bodies build up first, so it's one big
sweep rather than a visit each. `tools/combat/check_recyclers.gd` checks it. His health shows
on a plate over his head while you fight (`scripts/ui/nameplates.gd`). He
counts as one of the Local Thugs, not the Kronos Kings.

## Enemy levels

Everyone who fights you has a level (`scripts/combat/enemy_level.gd`), on the
same scale as yours. It sets their health (70 + 10 a level), how hard they hit
(65% of your bare-handed base + 5 points a level) and what knocking them out is worth
(15 XP + 10 a level); each kind of enemy has a build on top that makes them
frailer or tougher. Levels are fixed per enemy and don't follow yours: the
alley thug is 2, people in the flats 1 to 4, the curfew thugs 3 to 6 (their mates 1 to 3), pod raiders 2 to 4,
Dozer at the sleep pods 8, Sub-Rats 1, the toll gate enforcers 15 and the Wesland officer 25 (his health and baton are
his own). The skulls on a nameplate compare their level with yours: one for
your level or below, two from 1 above, three from 3, four from 5 and all five
from 9.

## The Kings' stair and gym

Straight across the atrium from where the east stair comes out, on the
west side of the first-floor gallery, the Kronos Kings have walled off their
stair up to Floor 2: a gatehouse of cast concrete buttresses, a spiked
I-beam lintel, sandbags, razor wire and a steel gate, with two enforcers on
it, Slab and Hod (`scripts/world/megablock/kings_stair.gd`, pieces in
`brutalist_kit.gd`). Walk up to either and press E for the same menu as on the
Wesland officer: Talk, Examine, Fight (`toll_enforcer.gd`, `kings_toll.gd`).
Talk to them to pay the toll of 20 Kin, and the gate
slides open and stays open (the Kings like you a little better for it, and
tell you to go and see Brask in the gym), ask what's up there or try to
haggle. Fight, and it's one you can't
win yet: the enforcers (`scripts/combat/kings_enforcer.gd`) fight with the
thug's brain but are half again your size, are level 15 with 420 health each and swing
metal poles that reach further and hit two to three times as hard as a
fist; hit either one and both come for you. Starting on them costs you
standing with the Kings.

Up the stair, doors off the Floor 2 landing lead out onto the Floor 2
gallery, its own area behind a loading screen so the block doesn't build it
until you go up (`scripts/world/floor_two.gd`, see Floor 2 below): walkable
right round the atrium like the first floor's
(`scripts/world/megablock/second_floor.gd`).
It loads in place, so you still look down on the real atrium and ground
floor. The landing also has the old
wellness centre's doors, and
through them (behind a loading screen, like the Wesland Terminus) is the
Kings' gym (`scripts/world/kings_gym.gd`): a recessed sports hall whose
basketball court, a storey below the entrance gallery, has been dug into
four fighting pits rimmed with tyres, mats and chain-link. Reps spar in two
of them, round each other on their feet, in rounds with a breather between
(`sparring_pair.gd`, `pit_boxer.gd`), while Kings watch over the fences and
shout from the bleachers; Brask, the Crown
of the floor, watches from a throne of weight plates under the scoreboard
and will talk to you. Iron, two heavy bags with somebody on each
(`heavy_bag.gd`, `bag_man.gd`) and a glowing Kronos pump station fill the
entrance gallery. It's all finished in the same filth as Floor 2, plus the
centre's old court boards, canvas and tiles (`gym_finish.gd`).

Through the curtain in the court's back right corner is the Sweatbox
(`kings_sweatbox.gd`), the old locker room, where the Kings go when they're
done: a wall of speakers, sofas, a bar in the showers and a sauna. The music's
four CC0 (public domain) industrial and hard techno tracks from the Free Music
Archive, listed in `tools/audio/sweatbox_tracks.py`; you hear it thump through the
wall from the gym, and the score gives way to it as you get near
(`sweatbox_sound.gd`). Subs, on the decks, talks, and will put another one
on if you ask. These are all in `scripts/world/kings_gym/`.

`tools/kings/check.gd` checks the gym (that everyone's feet are on the
ground, too) and Brask's trial.

## Floor 1: the flats

Nineteen of the doors round the Floor 1 gallery open. The older ones are in
`Apartments.UNITS`, and twelve more, right round the south, north and west
sides, are in `FlatTenants.UNITS` (`scripts/apartments/flat_tenants.gd`);
`Apartments.units()` is all of them. Each new one has a second room behind the
first (`FlatSideRooms`): a clock workshop, birds in cages, a clinic, a mushroom
farm, an informer's files, a card room. `FlatSqueeze` is what every flat has in
common: the air duct under a low ceiling, the coin meter, the lens over the
door, the damp, and everything anyone's ever owned stacked up the walls.

A flat with `welcome` set belongs to someone who'll open the door if you knock.
The door stays open to you and they'll talk (`FlatLines`). Take anything of
theirs and they turn on you, and the door's locked again. The others are empty,
or don't want company.

    godot --headless --fixed-fps 60 --path . --script res://tools/apartments/check.gd      # or with shots=, see the script
    godot --headless --path . --script res://tools/world/check_wall_art.gd -- flats      # signs that float or are hidden

## Floor 1: the service ways

Behind the flats, from the east and north doors off the gallery
(`FirstFloorBackways` is the plan and the rooms). Each stretch has a look of its
own (`scripts/tunnels/tunnel_looks.gd`): Tile Street, the Drip, the Flues, the
Lines, the Shelves, the Bilge and the Sump, with a wash house, a boiler room, a
shrine, a still and the Kings' den off them (`tunnel_rooms.gd` is what's piled
in those).

| File (`scripts/tunnels/`) | What it is |
| --- | --- |
| `tunnel_folk.gd` | Who lives and works there, where they can be, and the hours they keep |
| `tunnel_routine.gd`, `tunnel_life.gd` | Getting them about, only while you're on the floor; what they say in passing; Wen's walk home |
| `tunnel_market.gd` | The night market at the bottom of the Drip, and the patrol that clears it |
| `tunnel_vermin.gd` | Rats, lamps failing one after another, and the steam leak |
| `tunnel_props.gd` | The food hatches, the chute, the shrine's panel, the pipework you can turn |
| `tunnel_quests.gd`, `tunnel_lines.gd` | *Three knocks*, *Do not feed bodies*, *The whistle* and *Nobody on shift*, and everything anyone says |

The web lights each mesh with eight lamps at most, so each stretch is on a
render layer that only its own lamps light (`FirstFloorBackways._keep_light_in()`).
Anything added down there later needs `lit_from_here()`.

    godot --headless --fixed-fps 60 --path . --script tools/tunnels/check.gd -- only=people      # or lines, market, quests, walk_night, walk_day

## Floor 2: the Kings' quarter

Everything behind the Floor 2 gallery that the Kings hold is in
`scripts/world/floor_two/`, and loads with the gallery:

- **The barrack** (north side, through a hole in the front): six flats with
  most of the walls between them knocked down. Kings on bunks and sofas, the
  iron, a hole through to Floor 3, and Kronos junkies on mattresses. Ounce
  sells pins, Wren wants one.
- **Back corridors and seven flats**, 2-20 to 2-26, tagged and guarded, with
  things in them worth taking.
- **The Court** (the old distillery, east side, behind a gate of scrap): stills, vats and four
  little labs cooking Kronos (`kings_labs.gd`: mixing, boiling, drying and
  packing, each behind a plastic strip curtain), eight of the Kings' best, Doc Pell, and the King,
  Maximus Vell, on his dais. He's level 24. There's a locked delivery door
  round the back, off the alley.
- **The stair to Floor 3** (south side), barricaded, with a fight going on
  above it. Ask Brick, at the bottom, and he'll let you up.
- **The lift bay** (`lift_bay.gd`), through the back wall of the barrack behind
  the bunks: three empty shafts right over the sealed ones on the ground floor.
  In front of it are sandbags, plate, a concrete barrier and a barred gate, and
  Penny, who takes a 20 Kin toll for lifts that, to begin with, don't run. Where the
  lifts go on every floor is in `scripts/world/megablock/lift_core.gd`: keep
  that space clear when you build a floor.
- **The south side** (`south_rows.gd`, `south_flats.gd`), either side of the
  Floor 3 stair: flats 2-31 to 2-37, where people who aren't Kings live and pay for
  it, and the maintenance corridors behind them, with a boiler room, a pump
  room and a switch room. The corridors come out at a locked gate by the Court's
  delivery door. Hask Orlin (2-33) has the key, or you can pick it.
- **Sabo's** (`scripts/sabos/`), a family food shop on the south gallery behind
  its own loading screen. The Kings take a shelf and a cut, so it's dearer than
  downstairs, and Haunch stands by the window to see that they get it.

Walls, floors and ceilings are all one shader, `kings_surface.gdshader`
(chipped paint, brick, lino, cracks), put on by `FloorGrime.coat_*()`.
The ground floor, its shops and Floor 1 are built in the same finish: use
`MegablockKit.old_concrete()`, `old_gallery()` (Floor 1) or `old_room()`
(interiors behind a loading screen) for walls, floors and ceilings there.
`gallery_iron.gd` rusts and bolts up the railings, ducts and pipes. The boards
over the railings are `kings_boards.gd` (see Floor 3).

Anything flat against that concrete shows in front of it, because the shader
draws the concrete a hair further off. Other surfaces still have to be kept
apart by hand, or they flicker. This lists the ones that aren't:

    godot --headless --path . --script res://tools/world/check_overlaps.gd      # or with min= or floor_two, see the script

None of the old front doors along the gallery opens, so each is planked,
barred or plated over, inside as well as out (`boarded_doors.gd`). The Kings'
signs are painted by `tools/world/kings_graffiti.py`: add one to its `SIGNS`.

The gallery, barrack and corridors are open to anyone who's paid the toll.
The distillery isn't: walk up to it and Slate stops you and says so (you can
tell him you're going in anyway). Talk to him for a pass (free if the Kings
like you or you're a Rep, 60 Kin if not), or go in without one, get seen, and you have
five seconds to leave (they have to be close to spot you crouched). Being seen taking something of the Kings' starts a
fight with whoever's on that post (`kings_crew.gd` has the rules, and
`south_folk.gd` the south side's and the lift toll's), and a
fight costs you standing and your pass. Who's dead, what's been taken and the back
door and the gates are remembered between visits and saved.

    godot --headless --path . --script res://tools/world/check_floor_two.gd      # or with only= or shots=, see the script

The Kings' graffiti is drawn by `tools/world/kings_graffiti.py`, and the soot,
damp and mould over everything by `tools/world/kings_grime.py` (`FloorGrime`
puts it on, with the rubbish).

## Floor 3: the turf war

Up Brick's stair, past everything the Kings have piled on it (a 15 second
film, `scripts/world/floor_three/stair_climb.gd`, played by `RideScreen`), and
into a fight. The film's shot in the place itself: both floors have the same
stair (`scripts/world/floor_two/three_well.gd`), so change it there and the
film goes with it. Everything's in `scripts/world/floor_three/`:

- **The Kings' front** (`kings_front.gd`, south side): the head of the stair,
  Tannis's redoubt, a sick bay, stores, and a flat of people who live there.
- **The Boyz' front** (`boyz_front.gd`, north side): their line of bags, the
  residents' committee chamber where Jakob sits, Ma Spanner's workshop (she
  sells the guns), the armoury with the committee's chair wired up in it,
  bunks, and round the west side the stair to Floor 4
  (`floor_four_stair.gd`). That and the one from 4 to 5 are
  `scripts/world/block_stair.gd`: the Kings' stair from 1 to 2 over again, to
  its sizes and in its finish.
- **The sides** (`east_rows.gd` and `west_rows.gd`, on `war_rows.gd`): seven
  flats to duck into, most with their fronts blown out, and behind them the
  maintenance tunnels. Those run from the Kings' back hall round to the Boyz'
  rooms on both sides, so you can cross the floor without crossing the
  gallery, with a cistern, boilers, a meter room, stores and people hiding off
  them. In the south-east corner is a riser shaft with a ladder to Floor 4,
  hatch shut (`HATCH_TO`).
- **Space for the lifts**: x -6.6..6.6, z -41.4..-47.6 is kept clear on the
  north side, as on every floor.
- **The gallery** (`war_gallery.gd`) is what they shoot across.

`war_crew.gd` runs the war: a lull, a firefight, and most times a push, when
two or three from each side meet hand to hand on the east or west gallery.
Every two or three rounds somebody rings a bell for the kettle and there's a
truce: about a minute and a half with no shooting at all, and a second bell ten
seconds before it's over. The times are constants at the top.
People die, get carried off and get replaced, so it never ends. Nobody minds
you until you hit one of them, or steal from the Kings in front of them; then
that side's against you and the other likes you a bit more. Stray shots hurt.
`war_fighter.gd` is one of them. Bullet holes, burns and blood are painted by
`tools/world/war_paint.py` and thrown about by `WarDamage.ravage()`. From the
other floors you can see and hear it going on, with nobody in it: tracers, flashes,
sparks and smoke (`far_fire.gd`, in `floor_three_fronts.gd`), in the same rounds
of fighting and quiet. It belongs to the block, so any floor built in place over
it (`in_place()`), 5 and 6 included when they come, sees it without doing
anything. To end the war as seen from there, set the flag `WarCrew.WAR_OVER`
(`three_war_over`): it stops at once and is saved with the other flags. What
WarCrew itself does about it is still to be built.

    godot --headless --path . --script res://tools/world/check_far_fire.gd --fixed-fps 60

That far gunfire only ever goes straight across Floor 3. It's in case the Boyz
ever shoot down at the Kings that the railings on Floors 1 and 2 are boarded up to the slab, right round (`scripts/world/megablock/kings_boards.gd`):
plywood, planks, flat doors and tin on scaffold poles, solid to people, bullets and the
camera. Each side has slots and blown-out holes to see the fight through; which bay
is which is `ROWS`.

    godot --headless --path . --script res://tools/world/check_floor_three.gd --fixed-fps 60      # or with only= or shots=, see the script

## Floor 4: the plant deck

Up the Boyz' stair. The north side is where Jakob's Boyz come from and still
sleep. The rest is welded off, dark, and not empty. Everything's in
`scripts/world/floor_four/`, put together by `scripts/world/floor_four.gd`:

- **The Boyz' side** (`north_deck.gd`, `boyz_quarter.gd`): the mess and the lift
  hall, bunks, a wash house, Jakob's, the little ones' and Nan Tallow's flats,
  the control room, and the boiler hall, with the plate Peg minds. The lift
  lobby, x -7.6..7.4, z -41.4..-44.4, is in the same place as on every floor.
- **The run and the switchroom** (`switchroom.gd`), behind the lifts.
- **The Rows** (`south_deck.gd`): hot bunks, the foreman's flat, a schoolroom.
- **The air plant** (`east_deck.gd`): the fan, and the stair to Floor 5, which
  is shut from above.
- **The west side** (`west_deck.gd`): the pumps, a skybridge, and a door in
  the weld that makes a short cut once it's open.

`four_crew.gd` is who lives on the Boyz' side and how they take to you, and
`four_routine.gd` where each of them is at any hour: meals, shifts, cards, bed,
and whose stool is whose.

`plant_kit.gd` has the machines (boilers, switchgear, the fan and its belt,
pumps, ducts, control desks) and `plant_fittings.gd` what's on the walls and
under the roof, the tables, and what was left behind by whoever let the gas out.
The check below measures every prop against the walls, roof, floor, doorways and
each other (`only=fit`), so run it after moving anything.

`night_watch.gd` runs what happens there: the lights, the fan, what makes a
noise and who hears it, the things you see that aren't there, and the end of it,
when the fan clears the gas and the night shift scream and drop one by one.
`plant_gas.gd` is the gas: how thick it is where, what it does to you, and the
Boyz' respirator, whose filters last three or four minutes each and change
themselves from your bag.

`night_shift.gd` is one of the night shift. They're blind and hunt by ear:
creeping is nearly silent, walking isn't, and running brings them. They can be
knocked down, and while there's gas they get up again. There are three kinds
(`scripts/creatures/mutant_look.gd`): reachers, crawlers and bloats, sculpted
and painted by `tools/character/mutants.py`. `mutant_pose.gd` bends whatever
clip they're playing: folded over and twitching, or scuttling on hands and feet
with each one placed where it lands. `python3 tools/character/mutants.py
assets/characters` makes them again.

The job (**Night shift**, from Nan Tallow) is in
`scripts/story/night_shift_quest.gd`. The writing on the walls is drawn by
`tools/world/night_paint.py`. The sounds are made by
`tools/audio/night_shift_sounds.py` and `tools/audio/mutant_sounds.py`, the
second from screams, shrieks and croaks generated with
[ElevenLabs](https://elevenlabs.io) (`tools/audio/recordings/mutants`).

    godot --headless --path . --script res://tools/world/check_floor_four.gd --fixed-fps 60      # or with only= or shots=, see the script

## Saving and loading

Esc, then Save Game or Load Game: five slots, each showing a picture, where
you were, your level and when. You can't save dead or in the middle of a
fight. The game also autosaves to a slot of its own at milestones: when a quest
moves on, when you get to another floor, after a sleep and at the end of a
shift. Quitting keeps your place in a separate slot, *Where you left off*
(written every five minutes too, in case the game's cut short), which Continue
picks up. Die, and you can start again with nothing or load your last save (L):
the last autosave or save of your own, whichever you made or loaded last. Saves are in
`user://saves` (in the browser, its own storage for the page). How it works,
and how to make something new get saved, is in
[docs/saving.md](docs/saving.md).

## Main menu and options

The game opens on the title screen (`scenes/main_menu.tscn`): Continue (the
latest save, once there is one), New Game, Load Game, Options and Quit (desktop only).
Options has volume sliders for Master, Music, Effects and Ambience, full
screen, first person view, a screen effects strength slider and mouse sensitivity. Changes apply
at once and are saved to `user://settings.cfg` by the `GameSettings` autoload
(`scripts/settings/game_settings.gd`).

Audio buses are laid out in `default_bus_layout.tres`: Music, SFX, Ambience and
Voices, all sending to Master. Put new sounds on one of those so the sliders cover them.

In game, `GameMusic` (`scripts/audio/game_music.gd`) plays gentle synthwave
that follows the action: three loops start together (a pad bed, a calm
exploring layer and a drum and bass fight layer), and it fades between them
when an enemy in the `enemies` group picks a fight or the fight ends, with a
low hit as a fight starts and a resolving chord when you win. It dips under
conversations. There are four songs built this way (hive, undercroft, neon and
ash); when one has played through, the next crossfades in, though never in the
middle of a fight.

The music and UI sounds are synthesised by scripts in `tools/audio/` (needs
`numpy`, `scipy` and `ffmpeg`), so they have no third-party licences
(the exceptions are the Sweatbox's techno, `assets/audio/music/sweatbox_*`, which
is CC0, and the gunfire and blows in `assets/audio/combat`, built from CC0
recordings: `tools/audio/sweatbox_tracks.py` and `gun_combat_sounds.py` say where
each is from):

```sh
python3 tools/audio/menu_music.py assets/audio/music/hive_city_theme.ogg
python3 tools/audio/game_music.py assets/audio/music
python3 tools/audio/ui_sounds.py assets/audio/ui
python3 tools/audio/dialogue_sounds.py assets/audio/ui
python3 tools/audio/shop_sounds.py assets/audio/ui
python3 tools/audio/quest_sting.py assets/audio/ui/quest_update.ogg
python3 tools/audio/quest_complete.py assets/audio/ui/quest_complete.ogg
```

The title font is [Orbitron](https://github.com/theleagueof/orbitron) (SIL Open
Font License, see `assets/fonts/OFL-Orbitron.txt`).

## Quests

Quests and their stages are in `scripts/story/quest_log.gd` (`QuestLog`,
`player.quests`). `quests.set_stage(quest, stage)` moves one on (stages only
go forward, so the world can report things freely); each stage's objective is
the call to action on screen and its text is the survivor's account of it.
`QuestTracker` (`scripts/ui/quest_tracker.gd`) shows a banner and a brass
sting when a quest starts or moves on, the objective in the top right, and a
waypoint over where to go. Every stage needs a `hint` too: how to do it and
where, in plain words. It's shown under the objective on screen and on the
Quests page. When
the objective's in another area the waypoint is on the next door towards it, or
the lift (`scripts/story/way_there.gd`; a new area goes in its tables).

One quest at a time is the current one (`quests.current()`): the one on screen.
That's whichever last moved on, until the player picks one on the Quests page or
with K (`quests.track()`); then it stays until it's finished, and news of the
others only gets a banner. The Quests page (O,
`scripts/ui/character_menu/quests_page.gd`) has a card for each quest and lays
out the one picked: its next step, what's done, choices, what's promised and who
gave it. A new quest needs a line in `QuestLog.ABOUT` for that, and a picture in
`assets/ui/quests/`, cropped from a screenshot of the place:

    python3 tools/ui/quest_art.py /mnt/project-files

A stage that's up to the player has `options`, each with who it is, and the
`outcome` of choosing them. Those are listed in the tracker and on the Quests page,
marked CHOOSE over the people themselves (`QuestTracker.set_choices()`), and
shown under the reply that settles it, which names it with
`"option": [quest, option]`.

What's been found out about Floor 4 is in `scripts/story/evidence.gd`. Each
piece goes with a flag: when that's set, a card says what was found and what it
shows, and it's written up in the journal under Evidence.

Anything else the game has to say goes out on `player.message`. `Notices`
(`scripts/ui/notices.gd`) sorts it by its words: things changing hands are cards
down the left, and the rest is a plate low in the middle, for something you
notice, something said, or something you can't do.

    godot --headless --path . --script res://tools/ui/check_guidance.gd --fixed-fps 60      # or with only= or shots=, see the script

A stage marked `"complete": true` finishes the quest: its `objective` says
what came of it and `rewards` lists what you got. The quest leaves the
tracker (which goes back to whatever else is under way), its card moves to
Finished, and `QuestComplete` (`scripts/ui/quest_complete.gd`)
stamps a brass seal on screen with the name, outcome and rewards, once any
conversation or menu is closed. Every quest should end on such a stage.

The first quest is **Get home** (`scripts/story/get_home_quest.gd`): back
from a shift at the Dagbore foundry, the survivor heads for the family hab on
Floor 15. It comes up a few seconds into the game and points at the hab
lifts in the north lobby. They're out of service, and trying one,
or being told so by somebody there, sends you to the east stair; reaching the
first floor moves it on to "Keep climbing to Floor 15", where it waits for the floors above.

## The lift hall

`scripts/lifts/` is the north lobby and everyone in it:

| File | What it does |
| --- | --- |
| `lift_hall.gd` | The three passenger lifts, under the shafts on the floors above (`LiftCore`), their board (`led_ticker.gd`) and the hall itself |
| `cargo_lift.gd` | The caged cargo lift, which goes up and down by itself and won't take you |
| `lift_office.gd` | The lift office, let into the side wall |
| `lift_commotion.gd` | The crowd: who's here when, what they do, and the PA announcement |
| `lift_lines.gd` | Who they are and what they say |
| `lift_kit.gd` | Materials, lettering and signs |
| `passenger_lift.gd` | Lift 1, which you can stand in: where it is, where it's going and its doors |
| `lift_car.gd`, `lift_shaft.gd` | The car, and the shaft that goes past the window |
| `lift_landing.gd` | Its doors on each floor, and what's in the way of them |
| `world/megablock/first_floor_lifts.gd` | Floor 1's lobby, off the service corridors. `tools/world/check_lift_gaps.gd` looks for holes round every landing |
| `lift_riders.gd`, `lift_rider.gd` | The people who get in and out |
| `lift_stops.gd` | The floors, who holds each, and what it takes to stop there |
| `machine_screen.gd` | What the lift's screens are drawn with: `lift_panel.gd` (pick a floor) and `power_board.gd` (pick who goes without) |

The hall is full until the first curfew (the flag `lifts_first_day_done`).
After that only the regulars come, by day. What they've told you about Floor 4
goes in the journal as one lead, which grows with the flags `lift_rumour`,
`lift_crates` and `lift_smell`.

### Hold the doors

Getting Lift 1 going, in three quests (`scripts/story/lift_quest.gd`), after
*Night shift*:

1. **The motor room** (`motor_room.gd`), on Floor 4 behind the lifts. Get the
   key from Jakob (or off the hook), find it's no good, have Ma Spanner build a Digi-Deck,
   and hack the lock. Then take the power from somebody (`lift_power.gd`).
2. **Every floor wants something**: a queue on the ground, a toll on Floor 2,
   and the plates off Floor 3.
3. **Who signed for it**: what's in the cargo lift after curfew, whose badge it
   is, and who you tell. Telling Jakob or the King ends the war on Floor 3.

What people say is `lift_quest_lines.gd`, laid over their own conversations by
`DialogueLibrary`. The cold deaths are `scripts/events/cold_night.gd`, and the
company behind it is in `scripts/drax/`: `DraxVisit` has them walk in from the
transit gate, and `DraxArmour` is what the contractors wear.

Riding, `AreaLoader` loads the next floor while you're between two, with no
loading screen. `tools/world/check_lift.gd` rides it to every floor and
`tools/story/check_lift_quest.gd` plays the quests through.

After writing new Japanese in `scripts/lifts`, run `tools/ui/lift_fonts.py`.
`tools/lifts/check.gd` plays the lot through.

## The Dagbore Employment Centre

Dagbore Industries' labour office takes a double unit on the west concourse
(`scripts/dagbore/employment_centre.gd`, `EmploymentCentre`). The clerk and
the queue are in `NpcCast`; the queue goes home at curfew and is back in the
morning. The terminals along the left wall open
`EnrolmentTerminal`: a photograph, three aptitude questions, a choice of line
(Foundry 9 and Deep Shaft 7 are taking hands; the rest are "Pending open vacancies", see
`DagboreLabour.OPEN_LINES`), a contract signed by holding your thumb to the glass, and a labour
card for the backpack. Use one again to change line or replace a lost card.
The noticeboards on the right open `NoticeboardScreen`, where some cards can
be copied into the journal.

Past the noticeboards a way out the back, signed and with an orange line to
follow, crosses the service corridor to the **company outlet**
(`CompanyOutlet`, `scripts/dagbore/company_outlet.gd`), a stores room of its
own right behind the office. There Orrin Pell sells tools, kit and
work clothes (`Traders`, "dagbore"; his lines are in `outlet_lines.gd`). What
he'll sell you goes by the shifts you've been paid for and your standing with
Dagbore, which finishing shifts raises (`DagboreLabour.credit_shift`):

| Open to you | What |
| --- | --- |
| Anyone they're not fed up with | batteries, bandages, work gloves, pry bar, miner's helmet |
| One shift on either line | work trousers, pit boots |
| One shift down Deep Shaft 7 | miner's pick (two blows for one at the seams and falls) |
| One shift at Foundry 9 | foundry gauntlets (a steadier hand at skimming) |
| Liked (15) | work jacket, first aid kits, 8% off |
| Trusted (40) | foreman's coat, 15% off; after three shifts down the shaft, the tempered pick (three blows for one) |
| Honoured (75) | warden's breastplate, 25% off |

The lamps over the counter show how far up you are. Anyone who hasn't
enrolled pays a quarter more, and below -14 he won't serve you. Stock comes up
again when the curfew lifts. Locks, prices and discounts are the trader's
"needs", "stranger", "discounts" and "bar", which any trader with a "faction"
can have. `tools/dagbore/outlet_check.gd` checks it all and takes pictures.

Outside stands Warden Harrow (`DagboreGuard`), a `SecurityOfficer` in Dagbore's
own livery of `SecurityArmour`, with a `RiotShield` held up by `ShieldArm`. He
attacks any `Thug` he can see within 11 m of his post, such as the ones
who come out after curfew, and the thug fights back. Blows from in front stop on
the shield. He's as bad an idea to fight as the Wesland officers.

The lines, questions, clauses and notices are all tables in `DagboreLabour`
(`scripts/dagbore/dagbore_labour.gd`), which is also what a quest should ask:
`is_enrolled()`, `line()`, `number()`; the flag `dagbore_enrolled` works in
dialogue. The badge (`DagboreEmblem`) is one faceted model for the 3D signs,
the menus and the posters; `tools/dagbore/posters.py` paints the posters and
the card's icon from it.

## A shift down Deep Shaft 7

Once you've enrolled, Rurik Vetch (`CrewBoss`) waits at the transit gate.
`DagboreShift` (`scripts/dagbore/shift/`) runs the rest: the gate
(`TransitGate`) slides open on a crew carrier, which takes you to the
`DagboreDepot`. Vetch walks you to the stores for a pick and on to the cage,
and the cage goes down to the `MineWorkings`. The rides are `RideScreen`s,
loading cards `AreaLoader` shows in place of its own: a live film of the
journey in a little world of its own, cut between three or four shots
(`CarrierRide`, `CageRide`, both `RideStage`s). `RideStreet` is street level outside the carrier (shops,
crowd, banners, brawl) and `RideTraffic` what flies over it. `RideSkyline` builds the
megablocks outside (`ride_walls.gdshader` gives them their windows and dirt,
`RideClutter` bolts on the balconies, pipes and tanks) and the works in the cavern, `CarrierCabin` the inside of
the carrier. E hurries them along.

The first shift is the quest *The lost crew* (`shaft_seven`), in `DeepShaft`:
dig out a rockfall (`RockFall`: E to swing), shut off a burst steam main
(`SteamLeak`), start the generator at the great chasm (`MineGenerator`) to
bring up the floodlights and let the drawbridge down, and blow a fall that's
too big to dig (`BlastFall`; stand well back). Then the lights go, Sub-Rats
come, and behind the last fall is the crew, alive and hiding. Covering for
them or reporting them to Vetch changes your standing with the Heights, your
karma and what later shifts pay (15 Kin, or 18).

Every shift after that is somewhere different. `OreDrives` lays out four of
six kinds of room from a number rolled for the shift (flag `shaft_seed`), with
ore in the walls (`OreSeam`, `Ores`): iron, copper, silver, and three alien
metals, veyrite, ossium and lachrym. Eight pieces is a shift. Three of six
things happen: a steam main goes, the power fails, rats, a hand to dig out, a
hidden crate, or a sealed pocket of rich seams to blast into. Vetch weighs in
what's in your pack and pays extra for the alien metals, or you can keep them
back to sell in the block and hope he doesn't look in your boots. A shift
takes sixteen hours of the day.

To add a kind of room, give it a line in `OreDrives.ROOMS` and a case in
`_furnish()`. Something else that can happen is a bit in `Event`, a place in
`EVENTS` and its setting up in `_place_events()`.

To open another line, add its id to `DagboreLabour.OPEN_LINES` and give it
somewhere to go from the depot, as the foundry's is below.

    godot --headless --path . --script res://tools/dagbore/shift_play.gd

plays the first shift and two ordinary ones from start to finish and checks
them (`-- report` for the other ending). `tools/audio/dagbore_sounds.py` makes
the sounds.

## A shift at Foundry 9

Choose the foundry at an enrolment terminal and the same carrier takes you to
the depot, where Pike hands out an apron and Vetch points you at the foundry
door. Hands can change line at a terminal, or by asking Vetch. `FoundryShift`
(`scripts/dagbore/foundry/`) runs the shift and lists its flags at the top;
`FoundryFloor` is the hall, and Berta Kolvane runs it.

A shift is two heats of metal, and each heat is four jobs. Each is a
`StationGame`: the camera swings round to the station, and you work the props
you see there with the left mouse button or Space (Esc steps away). Each has an
instrument of its own, drawn in code from `FoundryArt` (cast iron, brass,
enamel, molten metal, stamped paper), and the verdict's stamped across the
screen at the end:

- **Blast** (`BlastGame`): hold the valve open and keep the furnace's needle
  in the green until the charge melts. It answers slowly, cold scrap goes in
  part way, and holding it steady melts it faster. Redline it and the dial
  cracks.
- **Skim** (`SkimGame`): rake the slag off the ladle's lip before it cools. A
  spring balance weighs what you've got off.
- **Pour** (`PourGame`): tip the ladle to fill five moulds as they come past.
  A sight glass shows how full each is. It keeps running after you let go. A bad melt or a dirty ladle makes the
  good stretch narrower.
- **Stack** (`StackGame`): drop the castings from a swinging crane, square on
  the ones below. Watch the spirit level.

Six castings stacked is a shift, at 9 Kin, with a Kin for each one over and
three more for all ten. Fewer pays a Kin apiece. The furnace wall can go
between heats (`Breakout`: push clay into it from the gun, and keep your feet
out of the metal), or a hand can faint. The line runs faster the more shifts
you've done. A shift takes ten hours of the day.

The first shift is the quest *Number Two ladle*: the last hand on it never
clocked off, and his brass tally is in the slag.

    godot --headless --path . --fixed-fps 30 --script res://tools/dagbore/foundry_play.gd

plays the first shift and an ordinary one from start to finish (`-- hand` for
the other ending). `tools/audio/foundry_sounds.py` makes the sounds.

## Brask's job: the Kings' cut

Talk to Brask in the Kings' gym and ask for work: Fenn, who runs the
laundrette on the first floor's south gallery, owes the Kings three weeks.
That starts **The Kings' cut** (`scripts/laundrette/kings_cut_quest.gd`).
Fenn's Wash & Fold (`scripts/laundrette/laundrette.gd`) is its own area
behind a loading card, like the flats: coin-op washers and stacked dryers
(`FurnitureKit.washing_machine()` and `dryer_stack()`), a folding table,
Poly Haven clutter, and Fenn's booth in the back corner behind a counter
and armoured glass. Talk to him through the grille and he refuses to pay;
pick the deadlock on his booth door (`BoothDoor`, using the flats'
`DoorMenu`) and he comes out swinging (`LaundretteKeeper`). Beat him down
and he gives up and hands over the takings. Bring them to Brask for two
doses of Kronos, better standing with the Kings, and an offer.

## A place in the Kings

With Fenn's money home, Brask asks if you want in. Say yes and **A place in
the Kings** starts (`scripts/story/kings_trial_quest.gd`): a matched fight in
the gym's end pit against Eleventy, a Rep on your own level
(`scripts/combat/pit_fighter.gd`, the thug's fighting brain). Tell him you're
ready and the gym gathers round, there's a count and a bell
(`scripts/world/kings_bout.gd`). Both of you start fresh, fists only (a
weapon's held for you till it's over), and there's no leaving. Below 45%
health he goes for a pin of Kronos: hit him while it's out and he drops it,
or he hits harder for twelve seconds and then crashes, too winded to punch.

Nobody dies in the pit. Lose and you come round in front of Brask with
everything you had, sore, and can go again (`SurvivalStats.knockout_only`).
Win and see Brask: he makes you a Rep (the `kings_rep` flag), with 40 Kin, a
red rag, better standing and the pits open to you, ready for what comes next.

```sh
godot --headless --fixed-fps 60 --path . --script res://tools/kings/check.gd   # or with shots=, see the script
/tmp/venv/bin/python tools/audio/event_sounds.py assets/audio/events crowd_cheer pit_bell
```

**Kronos** (`kronos` in `items.gd`) is the Kings' combat stim: for two
minutes punches hit half again as hard and cost half the stamina, stamina
comes back faster, and it leaves you thirsty. A timer shows under the
bio-monitor while it lasts, with an amber pulse round the screen
(`SurvivalStats.take_stim()`).

Dialogue nodes and replies can move quests on and change standing with
`"quest": [quest, stage]` and `"relation": {faction: amount}` (see
`DialogueLibrary`).

## Arata Denki

アラタ電気, a small electrical shop round the corner from the sleep pods
(`scripts/electrics/arata_denki.gd`, `ArataDenki`). Jiro Arata sells
batteries, fuses, coils, boards, a soldering iron and pocket voxes through the
mesh over his counter, and buys anything with a wire in it (`Traders`,
"electrics"). The parts don't do anything yet: they're for trading. Stock and
prices are in `scripts/shop/traders.gd`, what he says in `arata_lines.gd`.

At curfew he goes home and the shutter comes down over the whole front. The
back door on the service corridor (`ArataBackDoor`) can then be picked:

- Opening it starts the alarm pipping (`ArataAlarm`). Pick the alarm box just
  inside within 30 seconds and the bell and the floor are both dead.
- Until then the copper strips across the workshop floor go live in turn.
  Cross one while it's dark, or jump it.
- If the bell rings while you're in there a camera gets your face, and two
  Kronos Kings (`AlarmThug`) come down the corridor five seconds later.
- The till, the stock drawers and the parts cabinet hold what he really has in
  stock, so what you take he can't sell.

In the morning he welds the door, so it only works once. If he doesn't know
who did it he'll tell you all about it. If he does you're barred until you've
paid him 70 Kin. You can also hold him up over the counter by day; he has a
switch, a steel mat and Dozer next door.

    godot --headless --path . --script res://tools/electrics/check.gd      # or with shots=, see the script

## The Sumi-ba

墨場 ("ink place"), Sumire Onda's tattoo room on the west side between RuneTech
and the corner (`scripts/tattoo/sumi_ba.gd`, `SumiBa`). She puts one tattoo on
you, by hand, for good. It covers your back and both arms, and gives a small
lasting benefit (`Tattoos`). The colour is ground from the strange metals out
of [Deep Shaft 7](#a-shift-down-deep-shaft-7):

| Design | Costs | Gives |
| --- | --- | --- |
| Rising dragon | 4 veyrite, 40 Kin | +8% punch damage |
| Carp upstream | 3 lachrym, 40 Kin | +16% stamina recovery |
| Old tortoise | 3 ossium, 40 Kin | -5% damage taken |
| The Kings' crown | 2 of each, 60 Kin | +15 max health, and standing: Kronos Kings +10, dwellers -6. Only for a Rep of the Kings |

It takes five hours on the mat (`TattooSession`), so she won't start after a
quarter to five. From then on it shows on your skin wherever your clothes
don't cover it (`TattooInk`), on the equipment page, and in the mirror by her
mats, which shows you the whole back whenever you like. `Progression.ink` holds
which one you have and adds its benefit to the skills; it's saved with them.

The tattoos and the flash on the walls are made by `tools/tattoo/ink.py` from
Japanese paintings and prints in the Smithsonian's open collections (see
`assets/tattoo/CREDITS.md`). The room has its own cut of the two Japanese
fonts: after writing new Japanese in `scripts/tattoo/`, run
`tools/tattoo/fonts.py`.

    godot --headless --fixed-fps 60 --path . --script res://tools/tattoo/check.gd      # or with only= or shots=, see the script

## RuneTech

"Adequate protection. Affordable price." A middling corporation's gun shop on
the west concourse, where the shuttered ammo unit was
(`scripts/runetech/rune_tech.gd`, `RuneTech`). Magnus Thole sells three cheap
guns and what goes in them, a telescopic baton, two vests and a helmet, and
buys weapons and armour (`Traders`, "runetech"). What he says is in
`rune_lines.gd`.

It's well looked after:

- A contractor stands on the door day and night (`RuneGuard`), and a scanner
  just inside it lights up amber if you're armed, which is allowed.
- Fire a gun in the shop and two ceiling turrets fire back. They stop short of
  killing you: you come round on the concourse.
- Shooting in or at the shop, or starting on the guard, gets you barred until
  you've paid Thole 50 Kin.
- At curfew Thole asks you to leave, then the ceiling does. Then a blast
  shutter comes down over the front and three bars lock across it
  (`RuneShutter`) until morning. The vault door round the back has no way in.

**Guns** go in the weapon slot and start empty: ammunition's sold separately,
by the box (ten 9 mm rounds or five shells, a full pistol or shotgun).
Left click fires, right click aims, R reloads, and the plate bottom right
counts what's in it. A gun with nothing left for it leaves you your fists.
Numbers and how it all fits together are in [docs/weapons.md](docs/weapons.md#guns).

    godot --headless --fixed-fps 60 --path . --script res://tools/runetech/check.gd      # or with only= or shots=, see the script

## Kasuga Tailor

仕立屋, on the west concourse (`scripts/tailor/kasuga_tailor.gd`,
`KasugaTailor`). Dagbore repossessed the shop with Orie Kasuga still in it, so
she works through a gap in the grille. What she says is in `tailor_lines.gd`.

- **Sewing** (`TailorWindow`): quilt a lining into a garment, sew in plates
  (that takes scrap), add pockets, or dye it one of six colours. A garment
  keeps every job done to it, and each shows on you and on its icon. What each
  does and costs is at the top of `tailoring.gd`.
- **Carry weight**: pockets and the porter's pack she sells raise what you can
  carry (`Inventory.max_weight()`). You can't take off something whose room
  you're using.
- **The cage**: she owes 160 Kin. Pay it at the padlock, 20 at a time or all
  at once, or pick the padlock, which Dagbore holds against you. Either way the
  gate opens for good, the lamps are lit, she sells more and sews for a quarter
  less, and there's a coat in it for you.
- **The workroom and the loft**: five machinists work behind her counter
  (`tailor_floor.gd`), on Dagbore's quota until the shop's free and on their own
  account after. Steel stairs up the back wall go to where they all live
  (`tailor_loft.gd`). Who they are and what they say is in `tailor_crew.gd`;
  they're only drawn and run while you're near.
- The neon, the moving letters and the hologram out front are `tailor_neon.gd`.
- At curfew the shutter comes down, with everyone inside.

The cloths, the pack, the sound and the cut-down fonts are made by the scripts
in `tools/tailor/`.

    godot --headless --fixed-fps 60 --path . --script res://tools/tailor/check.gd      # or with only= or shots=, see the script

## Kawaraban

瓦版, "tile print", a news den in the burnt-out print shop between Dagbore's
Employment Centre and RuneTech (`scripts/news/news_shop.gd`, `NewsShop`).
There's no paper in it. Fude sells the **news tile** for twelve Kin: a scorched
handheld with a grip like a roof tile and a slot in the side for Kin. Fude also
sells batteries, kaff and ration bars, and buys scrap, dead slates, copper coil
and circuit boards (`Traders`, "news").

*The Daily Tile* lands on it **every morning** when curfew lifts (`NewsDesk`),
wherever you are. It leads with the biggest thing that's happened since the
last: what you've done (the Karma ledger), how the stories you're in have moved
on (dialogue flags) and what's gone on in the atrium (`AtriumEvents`). It never
knows it was you.

- Use the tile from your pack to read it (`NewsReader`). It has five pages: the
  top story, the rest of the block, a serial, notices (some for work you've not
  found yet) and the newsreel. W and S or 1 to 5 change page, A and D go back
  through the days you've paid for.
- The top story and the newsreel are free. The rest of a day's is two Kin in
  the slot (E). Today's comes with a new tile.
- The screen outside (`NewsBoard`) has the top story on it for nothing.
- Up one wall are the **televisions** (`NewsTv`), all on the one channel: the
  Zone I-22 Administration's newsreel (`NewsReel`), read by Nakamura Daiki,
  who says who he is one time in three.
  Whatever the Tile leads with, the Administration has its own version
  (`NewsBulletins`). There's a set in the Boozer, the laundrette, Fuku-Man, the
  sleep pods and the Residents' Association too, and big ones on two of the
  atrium's pillars (`NewsPublic`). It's the same moment on all of them: the
  picture's drawn once (`NewsStation`), a few times a second, and only while
  there's a set in view. `NewsTv.put()` hangs another anywhere;
  `tools/news/screens.gd` checks them.
- Tell Fude something nobody else knows and you're paid for it, and it's in
  tomorrow's. What Fude says is in `news_lines.gd`.
- At curfew the shutter comes down, but you can hear Granny (`NewsCore`), the
  machine it all goes out from, running behind it.

**To put something in the news**, add it to `scripts/news/news_stories.gd`: a
story under the exact words a deed has in the ledger, under a flag or under an
event's id, or a notice. Then check that it fits the screen:

    godot --headless --path . --script res://tools/news/check.gd -- only=fit      # or with nothing, or shots=, see the script

The pictures, screens and signs are drawn by `tools/news/news_art.py` (the
presenter is filmed from the game's own characters by `tools/news/presenter.gd`),
the sounds by `tools/audio/news_sounds.py`. The newsreel's voice is recorded at
[ElevenLabs](https://elevenlabs.io); after changing what it says, record that
part again and run `tools/audio/news_reel.py`, which cuts it up and also writes
when the presenter's mouth moves. The fonts
(SIL Open Font License, see `assets/news/fonts/`) are cut down to the characters
used, so run `tools/news/fonts.py` after writing new Japanese in `scripts/news/`.

## Nigori Mizu

濁り水, "cloudy water", between the Pawn Brokers and the Baseline Boozer
(`scripts/water/nigori_mizu.gd`, `NigoriMizu`). Genzo Shimizu sells recycled
and siphoned water, barley tea and big jugs, cheaper than a clean bottle, and
buys drinks and copper coil (`Traders`, "water"). An item's "foul" is its
chance of turning your stomach (`SurvivalStats.upset_stomach()`): one in four
for the cloudy, about one in twelve for the siphoned, never for the tea. What
he and his customers say is in `water_lines.gd`.

While you're in the shop by day, something happens every minute or so
(`WaterEvents`): a pipe bursts and wants shutting off, a docker can't pay for
a cup, the tanks run red, a regular gets the fourth bottle, or Morami's
auditor comes looking for a leak. What you tell the auditor lasts.

At curfew the shutter comes down and Shimizu goes up to his bunk in the back.
The back door on the service corridor (`WaterBackDoor`) is always locked, and
can only be picked then:

- Cords with wooden clappers are strung across the floor (`WaterWatch`). Jump
  them. The third rattle wakes him, and he turns a hose on you.
- The stopcock just inside (`WaterStopcock`) shuts the hose off, and says whose
  main he's tapped.
- The biscuit tin, the shelves and the tool chest hold what he really has.

In the morning he boards the door up. If he knows it was you, you're barred
until you've paid him 45 Kin. He can be held up over the counter too, but he
keeps the hose within reach.

    godot --headless --path . --script res://tools/water/check.gd      # or with only= or shots=, see the script

Its sounds are rendered by `tools/audio/water_sounds.py`, and its signs, graffiti
and mould are painted by `tools/water/grime.py`, stroke by stroke rather than in
a font.

## The Residents' Association

町内会, the block's permit office, on the side with the gate hall
(`scripts/residents/residents.gd`, `Residents`). Kiku Hanada runs it from
window 1 until curfew, and the Kings ignore all of it. What she and her one
regular say is in `residents_lines.gd`.

- **Odd jobs** (`ResidentsErrands`): go on the register, then take a slip off
  the board. There are six kinds (notices, meters, rubbish, post, a fuse, and
  fetching something for the office), five slips up at a time, and fresh ones
  every day. A slip on the HUD counts what's left, a green marker shows the
  nearest place, and Hanada pays a little Kin and Dweller standing. One at a
  time. The notices you put up are gone by morning.
- **Permits** (`ResidentsPermits`) are pages in one permit book. A trader's
  permit gets you a fifth more for what you sell in the ground floor's shops. A
  curfew pass does nothing. A toll exemption gives you something to say to the
  Kings on the stair.
- There's a complaints book, a ticket machine, a pot of tea on the mats once a
  day, and a board of missing persons outside.
- **The corner** (`ResidentsCorner`): the building turns down the thug's alley,
  two floors high. There's a back door in the alley to the office behind the
  counter (bolted through curfew, though it opens from inside), and a staff way
  round the end of the counter. An arch by the mats leads to the stair.
- **The meeting hall** upstairs (`ResidentsHall`) is only drawn while you're in
  the building. The three members who still come meet there from six till nine
  every evening and go through the agenda out loud (`ResidentsMeeting`). Sit
  through an item and it goes in the minutes (flag `residents_sat_in`).

**To use the meetings in a quest**, add an item to `ResidentsMeeting.TOPICS`
(a title, how it's minuted, and who says what), then:

    var meeting := Residents.find(get_tree()).meeting
    meeting.call_meeting("your_item")      # top of the agenda, whatever the hour, till it's been heard
    meeting.topic_done.connect(...)        # (id, whether the player was there for it)

`ResidentsMeeting.heard()` lists what the player's sat through, and is saved.
`ResidentsHall` has `seat(i)`, `seat_facing(i)`, `lectern_point()` and
`has_player()` for putting people in the room.

    godot --headless --path . --script res://tools/residents/check.gd      # or with only= or shots=, see the script

Its signs, notices and slips are painted by `tools/residents/make_papers.py`,
which also cuts its two fonts down to the characters in use: run it again after
writing any new Japanese there.

## Fuku-Man

福まん, a steamed bun shop under a torn awning next to Arata Denki, where
STIMS was (`scripts/food/fuku_buns.gd`, `FukuBuns`). Haru Fukuda sells buns,
rice balls, skewers and barley tea, a fresh batch every morning, and buys food
and drink (`Traders`, "buns"). Townsfolk stop there to eat. What he and his
nephew Tetsu say is in `fuku_lines.gd`, and the filth is in `fuku_grime.gd`.

At curfew he goes home and the shutter comes down over the whole front. The
kitchen door on the service corridor (`FukuBackDoor`) can then be picked.
There's no alarm, only Tetsu, asleep on the floor (`KitchenHand`):

- Move while he's snoring and he won't hear. Move while he's quiet and he
  stirs; stand still and he settles. Running wakes him either way.
- Awake, he fights, and tells his uncle about you in the morning.
- The till, the cold store and the shrine's offering bowl can be emptied. The
  cold store has what's really left in stock.

The door gets a better lock after that, but it can be done again. By day you
can hold Fukuda up over the counter; he has a ladle of boiling broth, and
Tetsu. If he knows it was you, you're barred until you've paid him 60 Kin. If
Tetsu's been killed the kitchen door is boarded up for good, and if Fukuda
knows you did it he never serves you again.

    godot --headless --path . --script res://tools/food/check.gd      # or with shots=, see the script

## Unclaimed Effects

無縁品, Dagbore's office for what dead hands had on them, next to Fuku-Man
(`scripts/unclaimed/unclaimed_office.gd`, `UnclaimedOffice`). Nobody minds it
and it never shuts, so it's open after curfew. Six dispensers
(`UnclaimedDispenser`), one to a site, sell sealed tins at one Kin each. A tin
holds one of six things that belonged to somebody who died there, or only
something Dagbore issued.

- What you find goes on the memorial rack at the back (`UnclaimedRack`), not in
  your backpack. Look at the rack to go through it all (`UnclaimedBook`).
- Nothing turns up twice, and the hidden things tend to turn up last. Finding
  all of somebody's things closes their file: you learn what happened, a candle
  is lit on their shelf and Dagbore pays 10 Kin. All six pay another 50.
- The hopper by the rack takes five pieces of issue for something of somebody's.

The dead, their things and the odds are in `unclaimed_files.gd`, the models are
built in code in `unclaimed_things.gd`, and what you've found is in
`UnclaimedLedger`. `tools/unclaimed/portraits.gd` photographs the dead from the
game's own character models, `tools/unclaimed/print.py` ages them and prints the
papers, photographs and lettering, `tools/unclaimed/thumbs.gd` photographs the
things for the menus and `tools/audio/unclaimed_sounds.py` renders the sounds.
Its lettering is Yuji Boku and Saira Stencil One (SIL Open Font License) and
Special Elite (Apache License); see `assets/fonts/OFL-YujiBoku.txt`, `OFL-SairaStencilOne.txt` and
`LICENSE-SpecialElite.txt`.

    godot --headless --path . --script res://tools/unclaimed/check.gd      # or with shots=, see the script

## Men-ya

面屋, the mask maker's on the east side, where FILTER MASKS was
(`scripts/masks/men_ya.gd`, `MenYa`): a dark, narrow shop with a wall of masks
looking at the door. Isamu Kure sells four and gives one away (`Traders`,
"masks"). He can't tell faces apart, so he's always meeting you for the first
time, unless you're wearing a mask. His lines are in `mask_lines.gd`. He shuts
at curfew.

They go in the Face slot:

| Mask | Hides you | Filter | Also |
| --- | --- | --- | --- |
| Blank | yes | none | the cheapest |
| Fox | yes | 60% | |
| Old man | yes | 100% | |
| Demon | yes | 40% | steel: decent armour for the face and jaw |
| Fool | yes | 80% | not for sale |

- **Hiding** (`Disguise`): rob Arata, Fukuda, Shimizu or RuneTech in a mask and
  they don't know it was you, so you aren't barred and nobody thinks less of
  you. It's still on your karma. They remember the mask: talk to them in the
  same one and they know. If they'd barred you before, a mask doesn't help. A
  shop's "he knows it was you" function should ask `Disguise.fooled()` first.
- **Filters** (`BadAir`): in the sewers, Shaft 7 and Foundry 9 a filter makes
  work cost up to 25% less stamina, and it comes back up to 60% faster. Without
  one nothing's worse than it was.
- **The wall** (`MaskWall`): each time you leave and come back, one mask is
  upside down, looking aside, weeping, repainted or gone. Look closely at the
  right one on three visits and Kure has something for you.

The masks are carved and painted by `tools/masks/sculpt.py`, their icons by
`tools/masks/icons.gd`, and the shop's sign fonts are cut by
`tools/masks/fonts.py`.

    godot --headless --path . --script res://tools/masks/check.gd      # or with shots=, see the script

## Dag-Mart

ダグマート, Dagbore's convenience store, at the end of the south concourse
(`scripts/dagmart/dag_mart.gd`, `DagMart`). It's the one brightly lit shop on
the floor, and it never shuts: a safe, bright place to be on your first curfew.
Minato sells bento, tins, water, cells and bandages at poor prices, and pays
next to nothing for food and drink (`Traders`, "dagmart"). Townsfolk shop there
too. What's been sold is topped up when curfew lifts.

- Bright, but filthy: Dagbore pays for the lights and not for a cleaner
  (`DagMartGrime`).
- The doors slide open with a chime for anyone (`DagMartDoors`).
- Overtime, the yellow can, brings your stamina back faster for two minutes and
  slower for one after that. The mystery rice ball sometimes disagrees with you.
- Ask Minato about his shifts and you can bring him a bun from Fuku-Man.
- Ask for the till and he'll hand it over. It comes out of his wages, and he
  still has to serve you. You can pay it back. What he says is in
  `dagmart_lines.gd`.
- Through curfew the windows are shuttered, but the door still opens.
- Two of the Dagbore Militia's lowest walk round it at night: along the front,
  down the alley, up the service corridor to the staff door and back
  (`MilitiaPatrol`, `MilitiaMan`). They leave you alone unless you start on one,
  take the till, or force the staff door where they can see it. There's a new
  pair the next night if anything happens to them.
- The staff door's on the service corridor (`DagMartBackDoor`): pick it, or feed
  Minato and he'll leave it off the latch. Behind it a ladder (`DagMartLadder`)
  goes up to the flat over the shop (`DagMartFlat`), with four bunks, a locker
  to pick and Minato's relief, Minato. The flat's only drawn and lit while
  you're up there, and the shop's lamps are off meanwhile.

    godot --headless --fixed-fps 60 --path . --script res://tools/dagmart/check.gd      # or with shots=, see the script

The packets, signs and posters are painted by `tools/dagmart/art.py`, and the
chime, the tune and the fridges are rendered by `tools/audio/dagmart_sounds.py`.

## The Hall of Names

慰霊堂, where the block keeps its dead, next door to the Dagbore Employment
Centre, where the GRILL was (`scripts/names/hall_of_names.gd`, `HallOfNames`;
the front is `HallFront`, the inside `HallRoom`, the keepers' home up the stairs
`HallLoft`, and the leaks, soot and patches `HallGrime`). Every wall is urn
drawers, each with a face lit up on it as long as somebody pays. It has no door
and never shuts. Ren Sogabe runs the desk, Itsuki patches the recordings
together at the terminal upstairs, and townsfolk drop in on their rounds. What
people say there is in `names_lines.gd`.

- **Drawers in arrears.** A rack of sixteen under the loft
  (`scripts/names/hall_ledger.gd`, `HallLedger`). Play one and they stand up
  over the projector (`HallGhost`) and say what they left. Every two days the
  one that's owed longest is wiped for good. Pay 5 Kin and they stay lit, a
  good deed once a day. Or take the recording core out: a bad deed, and
  Jiro Arata at Arata Denki buys them. A core can be put back.
- **The offering box.** Light incense (1 Kin), which helps the next fortune
  you draw. The lid can be forced once, for 18 Kin and a Great Curse; you can
  pay it back.
- **The fortune machine.** 1 Kin for a printed fortune (`FortuneSlip`), one of
  six from Great Blessing to Great Curse, good for a day. Which one leans on
  your karma. It's broken: kick it and one comes out for nothing, but more
  likely a bad one. A bad one can be tied to the cables, which halves it.
- **Names.** Once you've settled what to say at Foundry 9, Emric Sallow's
  drawer can be lit. If you've met Brannick's crew, you can tell Ren, and Harl Quill,
  whose boy is one of them.

The fortune is your **luck** (`scripts/names/luck.gd`, `Luck`). It shows under
the health card and on the Karma page. To make a chance feel it, pass it
through `Luck.bad(chance)` or `Luck.good(chance)`; with no fortune drawn they
hand it back as it was. At its best or worst it moves a chance by half. So far
it touches:

- bad water, and Vetch's look in your boots
- being caught skimming at the Midnight, or robbed asleep there
- Kenta's second go with the dice
- how often a thug slips a punch
- a little extra Kin in things you search (good luck only)

The dead are 38 made-up people (`HallFaces`), so the face on a drawer and the
recording over the projector are the same person. `tools/names/portraits.gd`
photographs them, and `tools/names/names_art.py` makes the sheet of faces out of
the photographs, paints the tablets and paper strips, and cuts the hall's fonts
down to the characters `scripts/names/` uses: run it again after adding
Japanese there. `tools/names/icon.gd` draws the recording core's icon, and
`tools/audio/names_sounds.py` makes the sounds.

    godot --headless --path . --script res://tools/names/check.gd     # or with shots=, see the script

## Tengoku

天国 ("heaven"), a pachinko parlour in the burnt-out Augmetic Repairs unit next
to the Boozer (`scripts/pachinko/tengoku_parlour.gd`, `TengokuParlour`). It
stays open through curfew. The machines came out of Dagbore's old welfare halls
and look it. `Tengoku` keeps the books, which are saved with the run.

- **Play:** 10 Kin buys a tray of 100 steel balls, from Banri at the prize
  counter or at the machine. Every ball, pin and pocket is simulated
  (`PachinkoBoard`); you only have the dial. Around 40 drops balls toward the
  middle pocket, which spins the reels. Three alike opens the big gate on the
  right: turn the dial right up. Hold Space or the mouse button to shoot, A and D
  or the wheel turn the dial, and C wedges it with a coin. Arrows on the board
  show which way to aim, and the card beside it (`PachinkoGuide`) lights the step
  you're on and nicks the dial where your last balls went in.
- **Machines:** Thousand Cranes wins often and pays little, Dragon Gate is in
  between, and Raijin hardly ever wins. A machine that has paid you 1500 balls
  shuts until morning.
- **Nails:** Banri taps the pins each morning. One machine a day is set to pay
  back slightly more than it takes, and Old Hachi at No. 8 knows which.
- **Kin:** balls only buy prizes. A Heaven plaque sells for Kin at the unmarked
  hatch behind the shop, on the service corridor (`PrizeHatch`), less a fifth
  for the Kings, or a twentieth if you're a Rep.

- **The minder:** Bench (`TengokuMinder`, a `PodGuard` with a pipe wrench), a
  Kronos King, stands on the step. He sees off thugs who come near, and comes in
  after you if you fire a gun inside. Kill him and he stays dead. Shim, with a
  lead pipe, takes over from 02:00 to 14:00.

What Banri, Bench and the regulars say is in `tengoku_lines.gd`. The parlour's Japanese
has a font of its own: after writing new characters in `scripts/pachinko/`, run
`tools/pachinko/font.py`. `tools/pachinko/art.js` paints the machines,
`weather.py` ages them and `faces.gd` photographs them for the 3D ones.

    godot --headless --path . --script res://tools/pachinko/check.gd      # or with only= or shots=, see the script
    godot --headless --path . --script res://tools/pachinko/odds.gd       # what each machine pays back

## The Midnight

真夜中, a squat in the old free clinic behind Arata Denki, across the service
corridor and through the pump room (`scripts/den/drug_den.gd`, `DrugDen`). In
there you can:

- Trade with Mama Suda ("den" in `Traders`), who pays well for medicine and
  sells Glim. Have one there or carry it off:
  90 seconds of hits hurting less and a very odd-looking world (`Glimmer`,
  `shaders/glimmer.gdshader`), then a minute's comedown, short of breath and
  thirsty. Two at once costs 35 health, but never the last of it.
- Bring Oren round with a first aid kit, Moramend or a renewal serum, and
  Suda gives you the key to the medicae cabinet. Or go through his pockets.
- Pick the cabinet, or skim the still, and hope nobody's looking. Tetch
  (`DenMinder`) comes for thieves, but not past the doors, and gives up before
  it kills him. It's forgotten when curfew lifts.
- Smash the still. They're gone for good by the time you come back.
- Sleep four hours on the spare mattress (`DenSleep`), for nothing: half what
  a pod mends, and your pockets may be lighter unless you're trusted.
- Talk to Halo on the sofa while you've had some Glim. She knows something
  about the wall (`DenHollow`).

What lasts is all `DialogueState` flags, listed at the top of `drug_den.gd`.
What they say is in `den_lines.gd`.

    godot --headless --path . --script res://tools/den/check.gd      # or with shots=, see the script

## Ration Depot 7

第七配給所, the east side's old ration depot, beside the stairs
(`scripts/depot/ration_depot.gd`, `RationDepot`). It's been shut for so long
that people have moved in: beds in the racking behind patched blankets, washing
on the lines and a cooking fire where the queue stood. By day you can:

- Talk to Fumi, who keeps the pot, old Toku, who's still waiting for number
  0418, Dorrin, who used to fill the racks, and Mame, who draws on things
  (`depot_lines.gd`). Names and lines are placeholders.
- Put some food in the pot and have a bowl out of it, each once a day. A bowl
  costs nothing; giving is a small good deed.
- Go round behind the hatches, where one ration case got missed.

The shutter comes down at curfew with them behind it. Townsfolk drop in with
something for the pot (`feed_pot` in `NpcErrands`). It's meant for a later
questline, so nobody knows why it shut and the goods shutter at the back stays
chained.

What lasts is `DialogueState` flags, listed at the top of `ration_depot.gd`.
The signs, posters, chalk and blankets are painted by `tools/depot/paint.py`
into `assets/depot/`, lettering included.

    godot --headless --path . --script res://tools/depot/check.gd      # or with shots=, see the script

## Crake's Sleep Pods

A small shop on the north concourse (`scripts/sleep_pods/sleep_pods.gd`,
`SleepPods`) in one of the empty units, open through curfew: fifteen beds in
drawers down one wall and Wendel Crake behind the counter. It was No. 4 cold
store once and still looks it: rusting enamel, iced-up pipes, 引出し宿 ("drawer
inn") painted over the old sign and a sleeper in neon above (`PodNeon`). Each
drawer's window shows whether there's anyone in it, and the board of lamps over
the bench (空室案内, vacancies) shows all fifteen. The parts are in `PodKit`, and
the pictures in `assets/sleep_pods` are painted by `tools/sleep_pods/paint.py`. Pay him 10 Kin and
he gives you one of the pods that's free at the time (more by day, fewer at
night); its lamp turns blue. Get into it (`PodSleep`) and choose how long to
sleep, 1 to 12 hours. The panel shows when you'd wake and what it does: eight
hours mends you completely, the clock runs on (`HiveClock.sleep()`), and you
wake a little hungrier and thirstier. You can't sleep with someone after you, and
climbing out without sleeping keeps the pod yours.

A Kronos King with a nail bat (`PodGuard`) stands outside: Dozer from
19:00, Rivet from 03:00, Gantry from 11:00. Each walks down from the Kings' floor
to relieve the last, who walks back up. The company shops' guards change over
twice a day too (docs/npcs.md, "Guards' shifts"). Press E
to talk to him, look him over or start a fight if you must: he's the toll gate's fighter in a leaner
body, and the Kings will think less of you.

To check it all, or take pictures of it:

    godot --headless --path . --script res://tools/sleep_pods/check.gd      # or with shots=, see the script

**Bad wiring** (`scripts/sleep_pods/bad_wiring_quest.gd`): the pod lights
stutter. Ask Crake about it and he opens the back shutter onto the service
corridor; in the maintenance bay opposite (`PodMaintenance`) two Sub-Rats are
eating the cables. Kill them, tell Crake, take the cable he gives you, replace
both chewed lengths (`ChewedCable`) and the lights hold steady. He pays 40 Kin
and pods are half price from then on. Killing the rats before you're asked
counts, and he'll replace lost cable.

### Sub-Rats

`SubRat` (`scripts/creatures/`) is a dog-sized rat from under the sumps:
thick blue-grey fur, a ridge of bristles, two pairs of deep grey eyes and a
tail like twisted wire. It's quick. It circles you, hisses as it hunches,
springs, and darts off again, and two of them take turns. Your punches and
weapon swings go after them: you bend down (`Stoop`), turn with the rat and
step in on it until the blow lands (`LOW_TARGET` and the `LOW_` numbers in
`Fists`), and their bites don't break off your swing. The fur is shells
drawn by a shader, fewer of them on the web. A dead one lies there for 20
seconds, then slowly wastes away. The model and sounds are made by
scripts:

```sh
python3 tools/creatures/sub_rat.py
python3 tools/audio/sub_rat_sounds.py
```

## The Baseline Boozer

A neon-lit izakaya at the end of the south concourse, past the Pawn Brokers.
The front
(`scripts/boozer/boozer_front.gd`, `BoozerFront`) takes shop slot 7, and its
door loads the inside as its own area (`BaselineBoozer`). It stays open
through curfew as a lock-in.

Goro keeps the bar. Order in his conversation, and he pours it and stands
it in front of you (`ServedDrink`); press E to drink it.

| Drink | Kin | Does |
|---|---|---|
| Baseline Draft | 2 | Water, a little food |
| Vat Sake | 3 | Water and more food |
| Foundry Shochu | 4 | Heals, but dries you out, and it's strong |
| Reclaimed water | 1 | Water, and sobers you up a little |

Drink adds to `SurvivalStats.drunk`, which wears off at one drink every 80
seconds. `Tipsy` sways and doubles the picture to match, scaled by the screen
effects setting. After about five Goro stops serving you. He also sells
bottles and food to take away (`Traders`, "goro").

The regulars (`BoozerPatron`) can all be talked to and examined. They sit and
drink with `DrinkerPose`, a skeleton modifier, as there are no sitting or
drinking clips. Kenta will throw dice against you for 2, 5 or 10 Kin; his dice
aren't quite straight. The jukebox (`Jukebox`) takes 1 Kin.

`BoozerEvents` starts something every 35 to 65 seconds, unless you're in a
conversation or a menu: a round on the house, a power cut, a fight over the
darts, a sing-song, a rat, the Kings' collector, Nix selling out of his coat,
or Goda (`BoozerBrawler`), who squares up to you. Buy him a drink, talk him
round or fight him; he gives up when he's had enough. To add an event, give it
a weight in `EVENTS` and a branch in `run()`.

Ask Goro what's wrong with the toilets and he'll pay you to clear them out:
the quest "Out of order" (`OutOfOrderQuest`). He takes the bolts off the door
at the back (`ToiletDoor`), which loads `BoozerToilets`, an area of its own
with two Sub-Rats in it. Kill both and tell him for 35 Kin and a drink on the
house every visit. Dead rats stay dead if you leave halfway, and there's a
plate over their hole after he's paid, until you take his next job (see
[The Underhive](#the-underhive)). The working tap (`WashBasin`) sobers
you up a little.

What everyone says is in `BoozerLines`. The sounds are made by a script:

```sh
python3 tools/audio/boozer_sounds.py assets/audio/boozer
```

The Japanese on its signs and menus uses two fonts cut down to just the
characters needed, because the engine's own font has none on the web. After
writing new Japanese in `scripts/boozer/`, run `tools/ui/boozer_fonts.py` (its
header says how) or the new characters won't show.

## The Underhive

The Underhive is everything under the hive: sewerways, old mineshafts and
caves, all running into each other. The first section is built:
**Sewerway B-417**, a storm main under Happy Heights (`Sewers`,
`scripts/underhive/`), and it's why there are Sub-Rats in the block. The way
in is the hole in the Baseline Boozer's toilets: down it while it's open, or
ask Goro about his plate once he's paid you for the toilets.

The quest is "Below the Baseline" (`BelowBaselineQuest`):

1. Climb down. The main is full to the brim, so its steps are chained off.
2. Turn two sluice wheels (`SluiceWheel`, three turns each), one in the
   filter hall over the west bridge and one in the pump room over the east.
   Each lets out half the water, and there are two Sub-Rats in each room.
3. Go down the steps, along the bottom and through the culvert to the nest,
   where an old mineshaft has broken in. Kill the Brood Mother (a `SubRat`
   with `bulk`, `build` and `title` set).
4. Tell Goro, for 60 Kin.

Nezu, the last of the flushers, lives in a valve room off the near walkway and
explains it all (`SewerLines`). There are four things to search, two of them
locked, and more numbered doors, all shut. Past the nest is a shaft and door
B-0000420: that's where the next section starts.

What you've done is in `Sewers.state` and the `sewers_` flags, and is saved.
The brickwork, lamps, water and glowcaps come from `SewerKit`, which should do
for any more sewers. The web's renderer lights a mesh with eight lamps at most,
so the side rooms are on a layer of their own (`_part_the_lights()`).

The textures and sounds are made by scripts, and a third plays the whole thing
through on foot:

```sh
python3 tools/underhive/textures.py
python3 tools/audio/sewer_sounds.py
godot --headless --fixed-fps 60 --path . --script res://tools/underhive/check.gd
```

## Character menu

U opens a full-screen character menu with seven tabs: Inventory (the backpack
and an item inspector), Equipment (the character on the block's registry wall,
gear slots, condition and the backpack), Skills, Quests (see [Quests](#quests)),
Journal (evidence, leads and notes in
the survivor's own words, see `scripts/story/journal.gd`), Map (the ground floor
plan drawn from the level's layout, with your position) and Reputation (your
standing with each faction, and your karma). The code is in `scripts/ui/character_menu/`.

Reputation's Factions view shows a card of artwork for each faction: the
Happy Heights Dwellers, the Kronos Kings, Dagbore Industries and the Morami
Corporation (all Neutral to start) and the Local Thugs (Despised). Buttons
above the cards filter them by group (Residents, Gangers, Corpos, from each
faction's "group"); the cards sit five to a row and scroll once there are more
than two rows. Click a card to see how that faction sees you at your current
standing, who they are and what sways them. Factions and what they say are in
`scripts/story/factions.gd`; standings (-100 to 100, Despised to Honoured) are
in `scripts/story/relations.gd`, and `player.relations.change(id, amount)`
moves one. The artwork is rendered like the item icons:

```sh
/tmp/bpyvenv/bin/python tools/ui/faction_art/render.py
/tmp/bpyvenv/bin/python tools/ui/faction_art/finish.py
```

Reputation's second view, Karma, is a set of holographic scales weighing good
deeds against sins: the beam springs towards the heavier pan, flexes as it
swings and the pans sway on their chains. `player.karma.record(text, weight)`
weighs a deed (positive for good, negative for bad) and drops weights into a
pan; `tilt()` (-1 to 1) and `tier()` (Wicked, Callous, Grey, Decent, Virtuous)
say where the beam has settled. Nothing records deeds yet. Debug builds show
test buttons beside the ledger. See `scripts/story/karma.gd` and
`scripts/ui/character_menu/karma_scales.gd`.

Its artwork (the hive skyline behind the menu, the registry wall, the journal
paper, the map sheet, the relations wall, the panel frame and the tab icons) is
painted by a script, so it can be tweaked and re-run:

```sh
python3 tools/ui/paint_character_menu.py
```

## Backpack and equipment

The backpack has 24 slots and carries up to 25 kg. Each item has a weight and
stacks up to a limit (10 cans, 5 water bottles, 3 first aid kits, 20 scrap).
Drag a stack onto another slot to move it, onto the same item to stack it, or
onto the hazard-striped patch (or outside the panels) to drop it on the ground; Shift+click splits a stack in half,
and Sort merges and tidies everything. Right-click uses food, water and medkits,
or puts on and takes off wearable items. Loot that doesn't fit stays where it is.

## Searching, lock picking and looting bodies

Nothing lies loose on the floor: loot is in containers and on bodies. Press E
on one for a small menu (`scripts/loot/loot_menu.gd`): **Search** opens it
next to your backpack (click an item to take it, click one of yours to leave
it there, R takes everything), **Examine** describes it, and a locked one
offers **Pick the lock** if you have lockpicks. A body (the thug, once he's
down) opens like your Equipment tab: his clothes on his figure, which you
strip off him piece by piece, and his pockets below.

Lock picking (`scripts/loot/lockpick_game.gd`) shows a cutaway pin tumbler
lock. Move the pick between pins with the mouse or A/D and hold the left
button (or W) to lift. One pin at a time binds: you feel it as a tick and a
tremor, and loose pins fly up and fall straight back. Let go when the binding
pin's gap sits on the glowing shear line and it sets. Lift too far and the
pick strains; strain it too much and it snaps, costing a pick and letting a
pin slip. Locks have 3 to 5 pins (`Stash.lock_level`). You start with five
lockpicks, and there's a locked militia footlocker by the burn barrel in the
gate hall to try them on.

The Equipment tab has slots for head, face, torso, hands, legs, feet and back,
with the backpack alongside so you can drag gear on and off. You start with a
straw hat to try it out; worn items show on the character and don't count
towards the weight limit. Everything stripped off the thug can be worn too:
his Kings rag and scrap shoulder plate go on as he wore them, and his
sweater, trousers, hand wraps and boots recolour yours to match
(`scripts/character/gear_visuals.gd`). Items are defined in
`scripts/survival/items.gd`; their icons are rendered in Blender by
`tools/ui/item_icons/`.

### Where blows land

A blow does more or less damage by the part of the body it lands on
(`scripts/combat/hit_zones.gd`), for you and for everybody else, with fists,
weapons and guns:

| Part | Damage |
| --- | --- |
| Throat | x1.6 |
| Head, jaw, kidneys (from behind) | x1.4 |
| Face | x1.25 |
| Belly | x1.1 |
| Chest, back | x1 |
| Hips | x0.9 |
| Shoulders | x0.85 |
| Legs | x0.75 |
| Arms | x0.7 |
| Hands | x0.6 |
| Feet | x0.5 |

Bullets do another x1.3 above the shoulders. Hitting a weak spot shows its name
over them. A blow caught on a guard counts as landing on the arms. The parts are
capsules on the bones, so they follow somebody crouching or lying on the floor.
`Wounds.strike()` works it out for every blow, so anything that hurts people
should go through that. Check it with
`godot --headless --fixed-fps 60 --path . --script res://tools/combat/hit_zones_check.gd`
(`-- rolls` prints where each weapon tends to land).

### Protection

Clothes take a share off what hits you, by the kind of blow: blunt (fists,
pipes, falling things), blades, bites (Sub-Rats) and bullets. They only do it
for the parts they cover: a helmet for the head, a vest for the chest, belly and
back, a jacket for the shoulders and arms as well. Nothing covers the throat.
Better pieces stop more, and the tooltip grades them from Flimsy to First rate.
What's worn over the same part adds up, to at most 70%, and the Equipment tab
shows it part by part. Heavy things make sprinting and jumping cost more
stamina. Silas Grue sells a miner's helmet, a quilted jacket, rigger's gloves
and plated trousers (which the rats hate).

An item carries it as data in `items.gd`: `"protect": {"blunt": 0.4, "bite":
0.4}`, `"bulk": 0.03`, and `"covers"` if it's not just the usual parts for its
slot (`Armour.COVERS`). The kind of a blow comes from whoever dealt it: an
attacker's `attack_kind()` if it has one, else the weapon in its hand
(`scripts/combat/armour.gd`). Enemies are protected by what you can strip off
them, and by the helmets, pads and belts in their looks (`Armour.PIECES`);
"ARMOUR" shows over them when it takes a good part of your blow. Security
officers' plate covers all of them but the neck. Check it with
`godot --headless --path . --script res://tools/combat/armour_check.gd`.

## Shops and Kin

Imperial Kin is the block's money; the counter in the top right shows what you
carry. Traders are defined in `scripts/shop/traders.gd` (stock, markup, what
they buy and their lines) and every item has a `value` in `items.gd`. Pick
"Let's trade" when talking to Ozzo or Silas Grue to open the shop window
(`scripts/shop/shop_window.gd`): click an item to put it on the ticket, set
the amount and press BUY or SELL, or right-click to deal one (Shift for five).
Traders pay well under what they charge, and only buy what they deal in.

The Pawn Brokers (`scripts/world/megablock/pawn_brokers.gd`) is on the ground
floor next to the gate hall: barred windows, a counter behind glass where you
speak through a grille to Silas Grue, shelves of pawned odds and ends, a
Ration-Mat vending machine (`scripts/shop/vending_machine.gd` and
`vending_screen.gd`: key in a code, VEND, and THUMP it if the coil jams) and a
staff door with a card lock you can examine but can't open without a card.

### The Morami Corporation Pharmacy

`scripts/morami/` is a corporate pharmacy on the north concourse, a double
unit next to the lifts (`morami_pharmacy.gd` builds it). A warden in white
plate stands outside, and the way in is a scanner airlock
(`morami_airlock.gd`): put your weapon away or the inner doors stay shut.
Inside:

- **Renji Seto** (`morami_keeper.gd`, white coat, cap, mask and visor from
  `morami_dress.gd`) sells from behind armoured glass:
  Hydrasol (drink), Moramend (heals over time), Vigoril (stamina comes back
  faster), Numbrel (hits hurt less) and renewal serum (full health), as well
  as bandages and first aid kits. The timed ones are "boosts": see
  `Items.DEFS` and `SurvivalStats.add_boost()`. Running boosts show on the
  HUD.
- **The Mora-Doc** (`mora_doc.gd`, `mora_doc_session.gd`) is a chair under a
  ceiling robot. Lie back, seen first person, and pay 25 Kin for a quick
  once-over (full health) or 60 for full service (fed, watered and a dose of
  Numbrel too). You can also book it through Seto. The anatomical scan on
  its screen is rendered by `tools/morami/anatomy.py` from
  [MyoSim](https://github.com/MyoHub/myo_sim)'s full-body model (Apache 2.0).
- **The ceiling** (`morami_turret.gd`, two rotary shock turrets that wind up
  and pour out 50 rounds a second each) objects if you draw a weapon, start on
  Seto or touch the Takahashi Reserve. It never kills: anyone it would finish
  wakes up outside.

At curfew anyone still inside gets two notices to leave, then the turrets.
Once they're out, the warden walks inside, thick crested shutters
(`morami_shutter.gd`) come down over the windows and door, and a force field
(`morami_field.gd`) lights up in front of the door. In the morning it all goes
back the other way. The coat and crest textures come from
`tools/morami/print.py`, and the sounds from
`tools/audio/morami_sounds.py`.

Item icons for the shop goods are rendered like the others:

```sh
/tmp/bpyvenv/bin/python tools/ui/item_icons/render.py
/tmp/bpyvenv/bin/python tools/ui/item_icons/finish.py
```

## Day and night shifts

The hive keeps time (`scripts/world/hive_clock.gd`), shown at the top centre
of the screen. A game hour is 90 seconds, so a whole day takes 36 minutes, and
you start at 17:00. From 18:00 the light down the atrium drains away, and by
22:00 it's black apart from the lamps, neon and fires (`Atmosphere.night`,
`AtmospherePreset.nightfall()`). At 21:30 the PA warns that curfew is coming,
and at 22:00 a klaxon sounds and curfew starts: Ozzo pulls shutters down
over his noodle stall, Grue rolls one down across the Pawn Brokers and Fenn
shuts the laundrette (`scripts/shop/shop_hours.gd`). They don't trade until
curfew lifts at 06:00, and a shutter won't come down while you're stood in
the shop or under it: the keeper tells you to get out first.

The townsfolk listen to the PA too. From the 21:30 warning they drop what
they're doing one by one and walk off home through the hab lift lobby or
the service alleys, so the atrium is empty by curfew, apart from Ozzo and
Grue behind their shutters and Rook, who's a King and owns the night
(`Townsfolk`, `NpcRoutine.go_home()`). They come back out over the first
minute or so after curfew lifts.

By day they keep a round of errands by the same clock (`NpcDay`,
`NpcErrands`): noodles at Ozzo's, scrap and finds carried in to sell, odds and
ends bought from Grue through the glass, something from the Ration-Mat in his
lobby. What they sell turns up in the shop's stock and what they buy leaves
it, though never the last one. The drifters, with no hab to go to, pay Crake
and climb into a drawer at the sleep pods for the night, and Rook sleeps his
mornings off in one.

During curfew thugs come out and walk beats on the west, north and east
concourses (`scripts/combat/night_thug.gd`, `night_prowlers.gd`). They're Local
Thugs, nobody's gang. They fight like the back-alley thug, but they walk
about, and jump you if they see you in front of them or get close. On the
north and east sides they go in twos, and start on one and you've got both. The
south side, by the gate where you start and come round, is left alone. In
the morning they go once you're not watching. One you kill stays dead, and
a new one walks his beat the next night.

Once a night three or four more try to rob the sleep pods
(`scripts/sleep_pods/pod_raid.gd`), and Dozer, on the door, fights them off
(`pod_guard.gd`). He goes for any thug who comes near the shop, and steps in if
you're being mugged outside it. Thugs can't kill him, but you can, and then
there's nobody to stop them. Land a blow on a raider and see it through beside
him, and he pays you and the Kings and the Heights think better of you. He'll
forgive you a stray swing or two.

`tools/combat/check_night.gd` plays all of this through.

Running from the editor (a debug build), F8 skips an hour.

## Things that happen in the atrium

Every minute or two, with you on the ground floor and not busy, something
happens (`scripts/events/`, picked by `AtriumEvents`). None comes round again
till five others have:

- **A pickpocket** bumps you and runs with your Kin. Chase him down, then take
  it back, take more, or let him keep it.
- **A shakedown**: two thugs have a shopper cornered. Fight them, pay them off,
  join in for a cut, or stand and watch.
- **A brawl** between a King and a docker, with a crowd round them and somebody
  taking bets.
- **A robbery**: a thief bolts out of Ozzo's or Grue's with the takings. Catch
  him and give the bag back to its keeper, or untie it.
- **Protection money**: the Kings' collector goes from shop to shop, and
  somebody's short. Pay it, tell on them, or see the Kings off.
- **A blackout**: the PA warns you, then every lamp, sign and screen goes dead
  bar the fires, Morami's own supply and red emergency lamps. Get your
  flashlight out. It goes with you up to Floor 2 and into the gym, laundrette,
  bar and flats; places off the block have their own power.
- **Something falls** down the shaft: junk, or a person. People scream, gather
  round and talk about it. A body can be searched, and the Recycler Crew come
  for it.
- **A street preacher** draws a crowd till the PA tells them to break it up.
- **A busker** plays the mouth organ with a hat out. Tips are good karma.
- **A lost child**, Wick, follows you if you'll help look for their mum.
- **A courier** runs past and drops a parcel. Give it back, or open it.
- **A stick-up**, after curfew only: Vex in front of you, Hobb behind, and they
  want fifteen Kin. Pay, plead poverty (if it's true), or fight them both.
- **A turf war**, after curfew only: two Kings against three local thugs. Stay
  out of it, or help a side and they'll thank you. If the thugs win without
  you, you're next.

What you do goes on your karma and your standing with the factions. After
curfew only the shakedown, the blackout, the fall, the stick-up and the turf
war happen, a little oftener than they used to. In a debug build
F9 starts the next one. The sounds are made by `tools/audio/event_sounds.py`;
[docs/npcs.md](docs/npcs.md#atrium-events) says how to add an event.

## Survival basics

Food and water run down with the hive's clock: from full, food lasts five
game days and water three. At zero they drain health, slowly: about a day to
starve, half a day to die of thirst. Hard work brings them on faster:
sprinting, fighting, Kronos and a shift down the shaft
(`scripts/survival/survival_stats.gd`). With both
kept above 60%, health slowly comes back. Sprinting and jumping cost stamina,
and running it dry leaves you winded until it recovers a little. Cans, water
bottles, first aid kits and scrap are scattered around the spawn.

## Atmosphere

`scripts/atmosphere/` sets the mood: `Atmosphere` builds the sky, sun, fog,
bloom, a full-screen grime pass (grain, vignette, lens dirt, fringing, colour
grade) and the ambient sound bed. Presets in `AtmospherePreset`: `amber` (the
megablock default), `toxic`, `neon` and `wasteland`; `blend_to()` fades between
them. Levels place `Marker3D`s in `atmo_*` groups (dust, drips, steam vents,
beacons, falling litter, machinery hum, distant crowds, faulty lights, zones)
and Atmosphere dresses them; see the comment at the top of `atmosphere.gd`.
Run `scenes/atmosphere_demo.tscn` to see everything (1-4 switch presets, G
toggles the screen grime). Sounds are synthesised by
`tools/atmosphere/make_ambience.py`.

Every minute or two the block's PA chimes and plays one of the corp's old
recorded announcements (`scripts/audio/pa_system.gd`), with the music and
background dipping under it so the words carry. When the Recycler Crew turn
up it warns everyone not to interfere, or risk a Justicar
incursion (once every ten minutes at most), and now and then a picked lock sets it off about tampering
(`PaSystem.announce_event`). The curfew has its own warning,
klaxon and morning all clear (see Day and night shifts). It waits while you're in
a conversation. The lines in `assets/audio/pa/` are spoken by an offline
neural text-to-speech voice ([Piper](https://github.com/rhasspy/piper) with its
LibriTTS model), then lightly vocoded, put through a tinny tannoy and the shaft's
echo by `tools/audio/pa_announcements.py`; edit `LINES` there and re-run to
change them (the script's header says how to get the voice). The voice model
is trained on [LibriTTS](https://www.openslr.org/60/) (CC BY 4.0, Zen et al.
2019, from LibriVox recordings), credited in the main menu's Credits.

## The noodle stall

Ozzo's counter in the atrium (`scripts/world/megablock/noodle_stall.gd`,
`NoodleStall`) is a ramen yatai: a tiled roof with upswept corners, red
lacquered posts, paper lanterns, banners, a split curtain and "ramen" in neon
on the ridge. He takes the curtain in when his shutters come down at curfew.

## People and dialogue

The atrium has townsfolk going about their day: Ozzo at the noodle stall,
Pip picking through rubbish, Dunmore tinkering with the dead hauler,
Brother Aske kneeling to the holo-tree, Rook of the Kronos Kings keeping an eye
on things, and a few drifters warming their hands, eating, browsing the
stalls and chatting. Walk up to anyone and press E to talk; pick replies with
1-9 or the mouse, E skips the typing, Esc walks away. Some replies trade
scrap for supplies. See [docs/npcs.md](docs/npcs.md) for how NPCs, their
routines and conversations are put together, and how to add more.

## Characters

See [docs/characters.md](docs/characters.md) for how character models are
made and added. Sideways, backward and turning steps are adapted from the
[100STYLE dataset](https://www.ianxmason.com/100style/) by Ian Mason
([CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)), and the fighting
from Ohio State University's [ACCAD Motion Lab](https://accad.osu.edu/research/motion-lab/system-data)
([CC BY 3.0](https://creativecommons.org/licenses/by/3.0/)); the main menu's
Credits (`scripts/menu/credits_panel.gd`) names everyone whose licence asks for
it. Drop a rigged `.glb` at `assets/characters/player.glb` and the
player uses it.

## itch.io setup (one time)

1. Create the game page on itch.io, set its visibility to **Restricted**,
   and tick "This file will be played in the browser" for the `web` upload.
2. Get an API key at <https://itch.io/user/settings/api-keys>.
3. In this repo: Settings → Secrets and variables → Actions:
   - Secret `BUTLER_API_KEY` = the API key
   - The itch.io page (`radioactiveboy/post-apoc-game`) is set in the workflow;
     a repo variable `ITCH_GAME` overrides it.

## Layout

- `scenes/` Godot scenes (`main.tscn` is the entry point)
- `scripts/` GDScript (`character/` models, `npc/` townsfolk, `dialogue/` conversations, `survival/` stats and items, `ui/` HUD, `kit/` props kit)
- `assets/characters/` character models (`.glb`)
- `assets/kit/` CC0 textures, models and decals for the grime props kit (see [docs/props-kit.md](docs/props-kit.md))
- `assets/tattoo/` the tattoos, flash and folding screen of the Sumi-ba, from CC0 Smithsonian pictures
- `docs/` design notes
- `export_presets.cfg` Web (single-threaded, no special headers needed), Windows, Linux
- `.github/workflows/build.yml` CI build and itch.io upload
