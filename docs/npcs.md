# NPCs and dialogue

Everyone in the world is built on the player's body: the same `player.glb`,
skeleton and animations, dressed differently. A crowd therefore costs no
extra download, and every NPC can use any clip the player has.

## The pieces

| Script | What it does |
|---|---|
| `scripts/npc/npc.gd` (`Npc`) | A CharacterBody3D with the player's `CharacterModel`, a `NavigationAgent3D` (with avoidance), a talk area and a voice. Knows how to `walk_to()`, `face()`, `play_action()`, `perch()` on a seat or against a wall, `carry()` something, `say()` and `mutter()`; emits `arrived` / `blocked`. No decisions of its own. |
| `scripts/npc/npc_gait.gd` (`NpcGait`) | The walks: how fast each goes, the ways of standing that suit it, and who gets which when the cast doesn't say. |
| `scripts/npc/npc_face.gd` (`NpcFace`) | Random faces: mixes face shapes into the head (heritage, age, head shape and 7-12 features) and picks a matching weathered skin texture. See tools/character/README.md. |
| `scripts/character/character_face.gd` (`CharacterFace`) | Blinking, wandering eyes, mouths that move with speech, anger, pain. See docs/characters.md. |
| `scripts/npc/npc_outfit.gd` (`NpcOutfit`) | Clothing: swaps the player's body and clothes for fitted MakeHuman pieces from `assets/characters/wardrobe.glb` (shirts, jackets, overalls, a robe, trousers, boots, hats, a helmet, a mask, beards, a goatee, gloves), and cuts the skin away under each piece so nothing pokes through. `ITEMS` lists them by slot. Sportswear, caps, ski masks and the scrap helm come from `gymwear.glb`, and longer hair (the `hair` slot) from `hair.glb`. |
| `scripts/npc/npc_look.gd` (`NpcLook`) | Dresses a model: tints for skin, hair, jumper, trousers, boots and wraps, height and build, scars and sweat, hair or wraps left off, gear, and `prints`: pictures from `assets/characters/prints/` (stripes, crowns, slogans) laid over an item without taking its tint. |
| `scripts/npc/body_shape.gd` (`BodyShape`) | What sort of body somebody has: bruiser, cut, heavy, wiry, slight or old, or a mix. Picked from their build, height and age unless the look says (`"body": "bruiser"`). See docs/characters.md. |
| `scripts/npc/npc_gear.gd` (`NpcGear`) | Gear. The ones in `FITTED` (beanie, hood wrap, headband, goggles, respirator, scarf, satchel, pauldron, strap helmet, stewpot helmet, headguard, towel, weight belt, face rag, apron) are meshes shaped to the body and skinned to it, from `gear.glb` (tools/character/gear.py), so they bend with it and follow faces. The rest (cap, backpack, rebar crown) are still primitives on a bone. |
| `scripts/npc/npc_routine.gd` (`NpcRoutine`) | The townsfolk brain: goes to spots, does the spot's task (holding poses like `warm` or `hammer` in turn and repeating a gesture like `pick_up`), takes turns talking with whoever's at the next spot, wanders in between, glances at the player and calls out lines. |
| `scripts/npc/townsfolk.gd` (`Townsfolk`) | Added by a level: bakes the navigation mesh from the level's collision at run time, spawns the cast, and hands out spots one person at a time. |
| `scripts/npc/passers_by.gd` (`PassersBy`) | People passing through by day, alone or in talking pairs: out of one doorway, across the floor, perhaps a stop on the way, and off through another. Eight of them (four on the web) come round again and again, and only when you can't see the doorway. Nothing to say, nothing saved. |
| `scripts/npc/crowd_sense.gd` (`CrowdSense`) | Has people look round at somebody walking past, watch a fight nearby and back off from one that's too close. |
| `scripts/npc/npc_day.gd` (`NpcDay`) | Somebody's day: which errands they run and at what hour, by the hive's clock. |
| `scripts/npc/npc_errands.gd` (`NpcErrands`) | What the errands are: where, who serves them, what's said, what changes hands. |
| `scripts/npc/npc_bed.gd` (`NpcBed`) | Getting in and out of a drawer at the sleep pods. |
| `scripts/npc/npc_carry.gd` (`NpcCarry`) | What's in their hands: a sack, a carrier bag or a crate on the move, and the tools of a task (`TOOLS`: hammer, ladle, bowl and so on). |
| `scripts/npc/npc_interior.gd` (`NpcInterior`) | Marks a shop's lobby that townsfolk can walk into, so `Townsfolk` bakes navigation for it. |
| `scripts/npc/recycler_crew.gd` (`RecyclerCrew`) | The Recycler Crew: two workers and a cart who come for bodies (`Thug.BODY_GROUP`) once a townsperson has called for them, bag the body and wheel it away. Walks on the body's own navigation map when it lies outside the townsfolk's. |
| `scripts/npc/npc_cast.gd` (`NpcCast`) | Who lives in the atrium: named characters plus seeded random drifters. |
| `scripts/npc/npc_navigation.gd` (`NpcNavigation`) | The run-time navmesh bake (synchronous, so it works on the single-threaded web build). |
| `scripts/ui/nameplates.gd` (`Nameplates`), `scripts/ui/nameplate.gd` (`Nameplate`) | The holographic tags over people's heads, and the threat plates with health bars over whoever you're fighting. How a fight's going only shows from close to: the plates inside `PLATE_RANGE` or `RESULT_RANGE`, the numbers inside `CombatText.SEEN_FROM`. Anything in the `nameplates` group with a `nameplate_info()` gets one. `Npc.faction` picks the colour and emblem from `Nameplate.FACTIONS`. |
| `scripts/dialogue/dialogue_box.gd` (`DialogueBox`) | The conversation window and camera. |
| `scripts/dialogue/dialogue_library.gd` (`DialogueLibrary`) | Every conversation and every call-out line. |
| `scripts/dialogue/dialogue_voice.gd` (`DialogueVoice`) | Synthesised made-up speech, a bank of syllables per voice, spoken with intonation from the line's words and punctuation, on the Voices bus. |
| `scripts/ui/overheard_lines.gd` (`OverheardLines`) | Captions, low in the middle of the screen, for anything said outside a conversation (`Npc.say()`, `CombatText.say()`). Nothing is drawn over the speaker's head; their nameplate shows a small voice meter instead. |
| `scripts/dialogue/dialogue_state.gd` (`DialogueState`) | Names the player has learned and flags set by replies. |

## Adding someone

Add an entry to `NpcCast.ATRIUM`:

```gdscript
{
	"id": "vex", "idle": "Idle_Arms_Crossed", "walk": "Walk_Swagger", "name": "Vex", "role": "Fixer", "dialogue": "fixer",
	"likes": ["watch", "chat", "warm"], "wander": 0.2,
	"face": {"seed": 3, "race": "african", "age": 0.7},  # or leave out "race"/"age" for random
	"look": {"outfit": ["toigo_fisherman_sweater", "cortu_cargo_pants", "shoes03", "jujube_newsboy_cap"], "top": Color(0.4, 0.4, 0.5)},
	"voice": {"pitch": 140.0, "vowels": "eia", "rasp": 0.2, "rate": 1.1},
}
```

- `idle` is how they stand about, one of `Npc.IDLES`: `Idle`, `Idle_Tough`,
  `Idle_Hands_On_Hips`, `Idle_Check_Watch`, `Idle_Smoke` (motion capture,
  assets/characters/motion.glb), `Idle_Arms_Crossed` or `Idle_Hands_Behind`
  (assets/characters/npc_clips.glb, which has more). Left out, they get one
  that suits their walk. Every so often they shift into another. They switch to `Idle_Talk` (explaining
  with their hands) while the player talks to them.
- `walk` is how they walk, one of `NpcGait.WALKS`: `Walk_Rushed`,
  `Walk_Heavy`, `Walk_Stick` (with a stick in hand), `Walk_Swagger`,
  `Walk_Limp`, `Walk_Weary`, `Walk_Drunk` and so on. It sets their pace too.
  Left out, `NpcGait.pick()` goes by their age, build and faction. Loaded up
  they walk with `Walk_Casual`, or `Walk_Carry` with a crate.
- `likes` are spot tasks from `NpcRoutine.TASKS`; repeat one to make it
  likelier. `"post": "cook"` pins someone to the first spot with that task
  for good (and lets them stand inside other collision, behind a counter).
- `"commutes": true` with a `post` has them go home from it at curfew and walk
  back in the morning (the queue at the Dagbore Employment Centre). The shop
  needs an `NpcInterior` for them to walk through; give it a smaller
  `clearance` if there's a tight squeeze. `tools/dagbore/queue_check.gd` checks it.
- Spots are `Marker3D`s in the `npc_spot` group with a `task` and a `face`
  meta; the megablock places them in `_add_townsfolk()`.
- Somewhere to sit or lean is a spot from `Townsfolk.add_perch()` with the
  task `sit` or `lean`: say where their feet go (0.47 m in front of the middle
  of a 0.47 m high seat, 0.33 m in front of a wall) and which way they face.
  They walk up, turn, back on to it and settle, and get up by themselves when
  they have somewhere to go.

`tools/character/atrium_check.gd` watches them get on with it for a few
minutes and fails if anyone gets stuck, nobody passes through or a fight
doesn't clear a space.

## Daily rounds

Give someone a `"day"` in `NpcCast` and they break off for errands when the
hour comes round, then go back to their `likes`:

```gdscript
"day": [{"at": 12.4, "do": "noodles"}, {"at": 17.5, "do": "sell_finds"}, {"at": 20.2, "do": "pod", "until": 6.4}],
```

`do` is a key of `NpcErrands.DEFS`. An errand not started within an hour and a
half is skipped till the next day, and nobody sets off for a shop that shuts
at curfew after 21:00. At the counter they ask, the keeper answers a few
seconds later and the goods change hands in `Traders` (or the Ration-Mat).
They wait if you're dealing or talking to the keeper. Lines are only
spoken with the player nearby.

To open a new shop to them, in the shop's own script:

1. Call `NpcInterior.add()` with the lobby's floor area and a point either
   side of the doorway (not needed for a stall out on the concourse).
2. Place a spot with `Townsfolk.add_spot(self, "my_counter", where, facing)`.
3. Add `my_counter` to `NpcRoutine.TASKS`, an errand to `NpcErrands.DEFS`, and
   the errand to people's days.

## The lift hall

`LiftCommotion` keeps its own people (`LiftLines.PEOPLE`), each with a post to
stand at and a few things to do there, rather than giving them `NpcRoutine`s.
They come and go when nobody's looking, or else walk in and out by the hall's
mouth. `EXCHANGES` are said aloud in turn, and one isn't started unless
everybody in it is there.

## Atrium events

An event is a script in `scripts/events/` that extends `AtriumEvent`, plus a
line in `AtriumEvents.EVENTS` (`weight` for how often, `"night": true` if it
can happen after curfew, `"day": false` if it only happens then). Its people and what they say are in `event_lines.gd`.

- `can_start()` finds somewhere for it, usually with `stage()`, and returns
  false if it can't happen here and now.
- `run()` is the event from start to finish, written as a coroutine: `spawn()`
  somebody at an `entrance()`, `await walk()`, `line()`, `gather()` a crowd of
  the townsfolk who are free, `leave()`. It's over when `run()` returns.
- `on_action()` answers a dialogue choice with an `event_` action.
- `deed()` records karma and faction standing.

Everything the event adds goes with it, and dialogue flags and words that
start with `event_` are cleared. It can be called off at any point (you go
indoors), so check `alive()` after waiting. One that should carry on through a
loading screen, like the blackout, returns true from `goes_with_you()`.

    godot --headless --fixed-fps 60 --path . --script res://tools/events/check.gd

plays through all of them; `-- only=brawl,busker` picks some, and
`-- shots=/some/folder` (with a display) takes a picture of each.

## Writing a conversation

Conversations are dictionaries of nodes in `DialogueLibrary.CONVERSATIONS`;
the comment at the top of that file lists every key. In short: a node has
`text` (a line, or an Array to pick from), then either `choices`, a shared
`choices_from` menu, or nothing (the conversation ends, or goes to `next`).
A choice has `text` and `next`, and can be shown only `if` a flag is set,
`unless` it's set (a list means all of them, or none of them); it can `do` something
in the world (`dialogue_action()` on nodes in `DialogueBox.ACTION_GROUP`, as the sleep
pods rent you a pod), `cost` items and `set` flags (replies already said are greyed, not hidden); nodes can
`give` items and `intro` the speaker, after which their name shows instead of
their role. `{name}` in a line becomes the speaker's name, so one
conversation can serve many drifters; other `{words}` come from
`DialogueState.words`. Add short call-outs to `BARKS`. A conversation opens at `start`, or `again` once
you know their name; `openings` can send it elsewhere by flag (the Kings on the
toll gate greet you differently once you've paid).

## Voices

Each voice is a bank of syllables synthesised the first time it's needed,
a few per frame: a glottal pulse with jitter and breath through four formant
filters that glide from a consonant (stops, hisses, nasals, liquids) into a
vowel, sometimes a second vowel or a nasal ending, with a little room echo.
`DialogueVoice.plan()` turns a line into syllables: one per syllable of each
word (thinned when they'd come too fast), the same word always said with the
same sounds, pitch falling through a sentence, rising for questions and
before commas, louder for "!" and CAPS, trailing off on "...". `pitch`,
`vowels`, `rasp`, `rate` and `wobble` shape a voice; see `dialogue_voice.gd`.
Nearby NPCs mutter with the same voices in 3D. They play on the **Voices**
bus, which has its own volume slider. To hear the cast without playing:

```sh
godot --headless --script res://tools/audio/voice_preview.gd -- voices.wav
```

The conversation window has its own soft open, close, move and pick sounds
(`tools/audio/dialogue_sounds.py`), and the music dips while it's open.

## Enemies

`Npc` has no behaviour, so an enemy can reuse it with its own brain node:
call `walk_to(target, true)` to run, `face()`, and `play_action("hit")` /
`play_action("death")`, and leave `dialogue_id` empty so it can't be
talked to.

A guard you can talk to and fight is a `KingsEnforcer` (a `Thug`, not an
`Npc`) with a `dialogue_id`, `npc_id`, `role`, `voice` and `examine`: E opens
the Talk / Examine / Fight menu (`NpcActionMenu`) and the conversation runs in
the normal `DialogueBox`. Dozer and the others at the pods (`PodGuard`) and the toll gate's two
(`TollEnforcer`) work this way.

## Guards' shifts

Shop guards take turns on the door. A `GuardRota` (`scripts/npc/guard_rota.gd`)
holds two or more of them (`members`), the hour each takes over (`hours`), the
`post` and the `way_home`. Late in a shift the one on flags and grumbles; at
the hour the next comes walking, they have a word, and the tired one walks
home. When the clock jumps (you slept, or loaded) nobody walks: whoever should
be there is.

| Post | Who, and from when | Where they rest |
|---|---|---|
| Sleep Pods | Rivet 03:00, Gantry 11:00, Dozer 19:00 | the Kings' floor, up the Kings' stair |
| Tengoku | Shim 02:00, Bench 14:00 | the same |
| Wesland | the usual officer 07:30, Pell 19:30 | off the concourse |
| Dagbore | Tull 06:30, Harrow 18:30 | off the concourse |
| RuneTech | Lisk 08:30, the usual contractor 20:30 | off the concourse |
| Morami | the usual warden 09:00, Sato 20:00 | off the concourse |

- **A company's relief** is an entry in `GuardCast.COMPANIES`: the usual guard
  with some variables changed. `Megablock._post_guards()` makes the rota for
  any post whose "company" is in there. Their lines are in `GuardLines`.
- **Another King at the pods** is an entry in `PodGuard.PEOPLE`.
- **Kings on another door**: `PodGuard.take_turns()`, as `TengokuMinder` does.
- **Another post altogether**: make the guards (`KingsEnforcer` or
  `SecurityOfficer`, each with its own `npc_id` and `dialogue_id`), fill in a
  `GuardRota` and add it to the level. Keep whoever's on duty in one variable
  and change it on the rota's `changed` signal, so the shop deals with the
  right one.
- One who's killed leaves the post empty until the next change; after that
  the others cover for him.
- The toll gate's two and the kitchen's Tetsu don't change over.

    godot --headless --fixed-fps 60 --path . --script res://tools/world/check_shifts.gd

checks all of it; `-- only=pods,hours` picks parts.
