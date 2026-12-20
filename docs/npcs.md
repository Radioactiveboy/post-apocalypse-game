# NPCs and dialogue

Everyone in the world is built on the player's body: the same `player.glb`,
skeleton and animations, dressed differently. A crowd therefore costs no
extra download, and every NPC can use any clip the player has.

## The pieces

| Script | What it does |
|---|---|
| `scripts/npc/npc.gd` (`Npc`) | A CharacterBody3D with the player's `CharacterModel`, a `NavigationAgent3D` (with avoidance), a talk area and a voice. Knows how to `walk_to()`, `face()`, `play_action()`, `say()` and `mutter()`; emits `arrived` / `blocked`. No decisions of its own. |
| `scripts/npc/npc_face.gd` (`NpcFace`) | Random faces: mixes face shapes into the head (heritage, age, head shape and 7-12 features) and picks a matching weathered skin texture. See tools/character/README.md. |
| `scripts/npc/npc_outfit.gd` (`NpcOutfit`) | Clothing: swaps the player's body and clothes for fitted MakeHuman pieces from `assets/characters/wardrobe.glb` (shirts, jackets, overalls, a robe, trousers, boots, hats, a helmet, a mask, beards, gloves), and cuts the skin away under each piece so nothing pokes through. `ITEMS` lists them by slot. |
| `scripts/npc/npc_look.gd` (`NpcLook`) | Dresses a model: tints for skin, hair, jumper, trousers, boots and wraps, height and build, hair or wraps left off, and gear. |
| `scripts/npc/npc_gear.gd` (`NpcGear`) | Gear built from primitives and fixed to bones: beanie, cap, hood wrap, headband, goggles, respirator, scarf, backpack, satchel, apron, pauldron. Placeholders until there are gear models, like the straw hat. |
| `scripts/npc/npc_routine.gd` (`NpcRoutine`) | The townsfolk brain: goes to spots, does the spot's task (holding a pose like `crouch` and repeating a gesture like `interact`), wanders in between, glances at the player and calls out lines. |
| `scripts/npc/townsfolk.gd` (`Townsfolk`) | Added by a level: bakes the navigation mesh from the level's collision at run time, spawns the cast, and hands out spots one person at a time. |
| `scripts/npc/npc_cast.gd` (`NpcCast`) | Who lives in the atrium: named characters plus seeded random drifters. |
| `scripts/npc/npc_navigation.gd` (`NpcNavigation`) | The run-time navmesh bake (synchronous, so it works on the single-threaded web build). |
| `scripts/dialogue/dialogue_box.gd` (`DialogueBox`) | The conversation window and camera. |
| `scripts/dialogue/dialogue_library.gd` (`DialogueLibrary`) | Every conversation and every call-out line. |
| `scripts/dialogue/dialogue_voice.gd` (`DialogueVoice`) | Synthesised voice blips, one set per voice, on the Voices bus. |
| `scripts/dialogue/dialogue_state.gd` (`DialogueState`) | Names the player has learned and flags set by replies. |

## Adding someone

Add an entry to `NpcCast.ATRIUM`:

```gdscript
{
	"id": "vex", "idle": "Idle_Arms_Crossed", "name": "Vex", "role": "Fixer", "dialogue": "fixer",
	"likes": ["watch", "chat", "warm"], "wander": 0.2,
	"face": {"seed": 3, "race": "african", "age": 0.7},  # or leave out "race"/"age" for random
	"look": {"outfit": ["toigo_fisherman_sweater", "cortu_cargo_pants", "shoes03", "jujube_newsboy_cap"], "top": Color(0.4, 0.4, 0.5)},
	"voice": {"pitch": 140.0, "vowels": "eia", "rasp": 0.2, "rate": 1.1},
}
```

- `idle` is how they stand about, one of `Npc.IDLES`: `Idle`, `Idle_Tough`,
  `Idle_Hands_On_Hips`, `Idle_Check_Watch`, `Idle_Smoke` (motion capture,
  assets/characters/motion.glb), `Idle_Arms_Crossed` or `Idle_Hands_Behind`
  (assets/characters/npc_clips.glb). Left out, they get one of the plainer
  ones. NPCs walk with `Walk_Casual` and switch to `Idle_Talk` (explaining
  with their hands) while the player talks to them.
- `likes` are spot tasks from `NpcRoutine.TASKS`; repeat one to make it
  likelier. `"post": "cook"` pins someone to the first spot with that task
  for good (and lets them stand inside other collision, behind a counter).
- Spots are `Marker3D`s in the `npc_spot` group with a `task` and a `face`
  meta; the megablock places them in `_add_townsfolk()`.

## Writing a conversation

Conversations are dictionaries of nodes in `DialogueLibrary.CONVERSATIONS`;
the comment at the top of that file lists every key. In short: a node has
`text` (a line, or an Array to pick from), then either `choices`, a shared
`choices_from` menu, or nothing (the conversation ends, or goes to `next`).
A choice has `text` and `next`, and can be shown only `if` a flag is set,
`unless` it's set; it can `cost` items and `set` flags (replies already said are greyed, not hidden); nodes can
`give` items and `intro` the speaker, after which their name shows instead of
their role. `{name}` in a line becomes the speaker's name, so one
conversation can serve many drifters. Add short call-outs to `BARKS`.

## Voices

Each voice is a few short vowel-like syllables synthesised when first
needed (a buzzy tone through two formant filters, sometimes with a
consonant click), played as the text types out, one blip every two letters,
with a little random pitch. `pitch`, `vowels`, `rasp`, `rate` and `wobble`
shape it; see `dialogue_voice.gd`. Nearby NPCs mutter with the same voices
in 3D. They play on the **Voices** bus, which has its own volume slider.

## Enemies

`Npc` has no behaviour, so an enemy can reuse it with its own brain node:
call `walk_to(target, true)` to run, `face()`, and `play_action("hit")` /
`play_action("death")`, and leave `dialogue_id` empty so it can't be
talked to.
