# Character models

Characters are not built from primitives in code. Each one is a rigged,
textured humanoid made in a character tool, exported as `.glb`, and dropped
into `assets/characters/`. `scripts/character/character_model.gd` loads it,
finds its animations and plays idle/walk/run/jump from the player's movement.
Until a model exists, a capsule stands in.

## Current player model

`assets/characters/player.glb` is an underhive scavenger built with MPFB 2
entirely from scripts (`tools/character/`): male, about 1.89 m, short hair,
`game_engine` rig (UE-style bone names). He wears scavenged rags: a moth-eaten
knit jumper gone grey-brown with soot, its sleeves torn off below the elbow and
its hem ragged, with darned patches and see-through holes; wrapped trousers
with patches and holes; cracked leather boots; fingerless cloth hand wraps. His
skin carries grime smudges. About 34k polygons and 10 MB. Everything is CC0
(clothes from MakeHuman's shirts01, suits02 and gloves01 packs).

The rips are cut into the textures' alpha (`weather.py` paints holes and
patches; `finish.py` bakes the jumper's 3D shape into texture space to tear its
hem and sleeves), and `CharacterLook` draws torn cloth with an alpha cut-out on
both sides, so skin and the garment's inside show through.

Standing, walking and running are real motion capture from the CMU Graphics
Lab Motion Capture Database (free for any use), put onto the MPFB rig by
`tools/character/mocap.py` and kept in `assets/characters/motion.glb`, which
every character on this skeleton shares:

| Clip | CMU take | Used for |
|---|---|---|
| Idle | 18_08, listening before a conversation | standing |
| Walk | 35_01 | walking (1.26 m/s at 1x) |
| Jog | 16_45 | running slower than 5.4 m/s, such as the thug (4.02 m/s at 1x) |
| Run | 143_01 | sprinting (6.79 m/s at 1x) |
| Walk_Left/Right/Back, Jog_Left/Right/Back | 100STYLE Neutral_SW, BW, SR, BR | stepping sideways and backwards (0.5-0.75 and 1.3-1.5 m/s at 1x) |
| Turn_Left, Turn_Right | 100STYLE Neutral_TR1 | stepping round on the spot |
| Walk_Casual, Idle_Talk, Idle_Tough, Idle_Hands_On_Hips, Idle_Check_Watch, Idle_Smoke | 104_19, 18_08, 137_41, 80_28 | NPCs (see docs/npcs.md) |

The townsfolk's own walks, sitting, leaning, eating, chatting and working are
in `assets/characters/npc_clips.glb`, from the same two libraries
(`tools/character/npc_motion.py` lists which take is which). Only NPCs load it.

The 100STYLE takes are by Ian Mason, CC BY 4.0: keep them credited in
`scripts/menu/credits_panel.gd`.

What only the player does is captured too, and kept in its own file,
`assets/characters/player_moves.glb` (built by `tools/character/player_moves.py`,
played by `scripts/character/player_moves.gd`):

| Clip | Take | Used for |
|---|---|---|
| Creep, Creep_Ahead/Left/Right/Back, Creep_Turn_Left/Right | 100STYLE Crouched | crouching, and stepping any way while crouched |
| Aim, Aim_Ahead/Left/Right/Back | 100STYLE Swat | squared up behind a raised gun or a raised two-handed weapon |
| Leap, Leap_Air, Leap_Land | CMU 13_41 | jumping from a standstill or a walk, and landing |
| Stride_Leap, Stride_Leap_Air | CMU 127_21 | jumping at a run |
| Dodge_Roll | CMU 127_23 | dodging, timed to `Defence` |

Creeping and aiming are each a `LocoStance` (`scripts/character/loco_stance.gd`):
a still pose and a step each way, blended over the ordinary locomotion with
`CharacterModel.add_stance()`. Its speeds are the ones `player_moves.py` prints.

The rest are hand-animated clips from Quaternius' Universal Animation Library
(CC0), retargeted by `tools/character/retarget.py` and stored in `player.glb`
itself. Its Idle, Walk and Run are still in there but no longer play:

| Clip | From UAL | Used for |
|---|---|---|
| Idle | Idle_Loop (head lifted ~14 degrees) | standing |
| Walk | Walk_Loop | walking (1.12 m/s at 1x) |
| Run | Jog_Fwd_Loop, calmed (smaller arm swing and stride, more upright, less bounce) | sprinting (about 5.4 m/s at 1x) |
| Sprint | Sprint_Loop | not used yet |
| Jump_Start, Jump, Jump_Land | Jump_Start, Jump_Loop, Jump_Land | NPCs' jumps (the player has captured ones, above) |
| Crouch, Crouch_Walk | Crouch_Idle_Loop, Crouch_Fwd_Loop | `CharacterModel.can_crouch`, chest lifted by `crouch_pose.gd`; the player creeps instead (above) |
| Hit, Death | Hit_Chest, Death01 | Death: people asleep, ill or found dead. Hit isn't used: see "Hits, falls and getting up" |
| Roll | Roll | not used now: the player has Dodge_Roll |
| Pick_Up, Interact | PickUp_Table, Interact | not used yet |

Fighting clips live in their own small file, `assets/characters/player_combat.glb`
(just the skeleton and its clips), built by `tools/character/fight_clips.py`:
guard, guard steps, punches, a kick, slips and taunts, all motion capture of a
martial artist from Ohio State University's ACCAD Motion Lab ("Male2", CC BY
3.0: keep it credited in `scripts/menu/credits_panel.gd`). It needs building
again if the skeleton's rest pose changes. `CharacterModel.extra_clips_path` loads it into the
model's AnimationPlayer as the `extra` library and points each track at the
skeleton by bone name, so new moves can be added without re-exporting the
whole character.

Godot strips a trailing `_Loop` from clip names on import, which is why the
crouch idle shows up as `Crouch`.

### Playback: AnimationTree

`scripts/character/character_model.gd` plays everything through an
AnimationTree it builds in code (the AnimationPlayer only holds the clips):

- Strides sit on a 2D blend space (`STRIDES`) by the way each goes against
  where the character faces and the ground speed it was captured at: walk,
  jog and run ahead, walk and jog to the sides and back. `CharacterModel`
  works the direction out from its body's velocity, so callers only pass a
  speed to `update_locomotion()` and face the model where it should look.
  They blend with cyclic sync (`SYNC_MODE_CYCLIC_MUTABLE`), so they stay on
  the same foot while blending and the stride changes gradually with speed
  instead of switching clips. Outside the blend's range (slower than a walk,
  faster than a run) playback is scaled to the speed (0.7x-2x) so the feet
  don't skate.
- Turning on the spot steps round (`Turn_Left`, `Turn_Right`) as fast as the
  body turns.
- Clips are fitted to the skeleton once and shared between everyone on it
  (`_fitted`), so don't write a clip's `loop_mode`: use `_set_loop()`, which
  gives the one character its own copy.
- Standing blends into the stride over the first 0.9 m/s, so starting and
  stopping ease in and out. NPCs crossfade between ways of standing.
- Actions (punches, hits, death, jumps, NPC tasks) play in three slots that
  crossfade into each other and back to locomotion.

- Fighters stand side-on with their fists up while `CharacterModel.fighting`
  is set (`Fists` does it, in a fight and for 4 s after a swing or a knock).
  `enable_guard()` puts `GuardStance` (`guard_stance.gd`) into the tree over
  the locomotion: short guard steps by direction up to about 2.9 m/s, and only
  the hands up when going faster, turning on the spot or crouched.

### Landing blows

`Fists.MOVES` says when each blow connects, how far ahead of the hips it gets
and what it's aimed at (`AIMS`: face, chin, ribs...). While it's on its way the
fighter steps in, or gives a little ground, so that it reaches, and
`StrikeReach` (a skeleton modifier) bends the arm or leg the last few
centimetres onto the spot. `GuardPose` puts bare fists either side of the chin
for blocking and covering up. `tools/combat/fight_stage.gd` throws every move
and stages fights in front of a fixed camera, and prints how near blows land
and how much feet slide.

### Rig adjustments: `CharacterRig`

`scripts/character/character_rig.gd` adds Godot's skeleton modifiers after
the animation, for every character within 18 m of the camera:

- Foot IK (`foot_planter.gd` + `TwoBoneIK3D`): a ray finds the floor under
  each foot; the hips drop as far as the lower foot needs and each leg bends
  to put its foot on steps and rubble (up to 40 cm up, 35 cm down). On a flat
  floor the feet stay at the height the animation has them. A foot that
  carries weight is also held to its spot while the body moves over it, which
  takes up the last of any sliding. Off in the air and once dead.
- Momentum (`momentum_lean.gd`): the back leans into setting off and against
  stopping.
- Head tracking (`LookAtModifier3D` on neck and head): the player's head
  follows the camera, NPCs look at the player within 5 m (always while
  talking), and the thug watches the player once he's after them. The turn
  is limited to what a neck can do, eases in and out, and lets go of a target
  that's behind them.
- Forearm twist (`BoneTwistDisperser3D`): the rig has no twist bones, so a
  wrist's twist is spread along the arm to stop the skin pinching at the
  wrist.

- Folded arms (`FoldRoom`): on a bruiser the forearms swing out clear of his
  chest. Only the broad have one (`BodyShape.set_frame()`).

### Loose cloth and hair

`scripts/character/loose_cloth.gd` (`LooseCloth`) makes robes, aprons, scarves,
towels, satchels, shirt hems, shorts, long hair and long beards swing. The rig
stays as it is: when a piece goes on, a few bones called `loose_...` are added
to that person's skeleton and the piece's lower part is re-weighted to them.
Each frame a spring pulls every bone after the body and keeps it off the legs.

- `PIECES` says what's loose and how: where it starts and ends (`top`, `low`),
  how many bones (`round` or `x`, `rows`), and how it moves (`stiff`, `damp`,
  `drag`, `swing`, `hang`). `HEM` has the defaults. A new item needs a line
  there or it stays stiff.
- It only runs near the camera, for so many bones at once (`WAKE`, `MOST`; less
  on the web). Further off the cloth goes with the body as it used to.
- Clips never touch these bones, and code that goes through a skeleton should
  leave out any that `LooseCloth.is_loose_bone()` says are.
- `tools/character/cloth_stage.gd` films a row of people walking, stopping,
  turning and running in it.

### People further off

`CharacterModel._pace_animation()` moves people less often the less it shows:
every second frame from 16 m, every fourth from 30 m, every eighth when they're
out of view. Anyone fighting is always moved every frame. Set `always_smooth`
on a figure that has its own camera, such as one in a menu.

`scripts/character/character_look.gd` adds the shading glTF can't carry:
subsurface scattering and red transmittance on skin (Forward+ only), glossy
clear-coated eyes, soft-edged double-sided hair and brows, and a light rim on
everything. The eyes' cornea shell is removed at build time; it used to render
as a pale film over the iris.

## Faces that move

`CharacterFace` (`scripts/character/character_face.gd`) makes everyone blink,
look about, talk, scowl, wince and go slack. `CharacterModel` adds one to every
model (`model.face`), the player included. It uses blend shapes mixed from
MakeHuman's CC0 face units and visemes, kept in
`assets/characters/face_expressions.res`.

- **It works things out for itself**: `mood` in a fight (`engaged_changed`, or
  `model.fighting`), a wince from `Vocals.hurt()` or a "hit" clip, effort from
  a punch or a swing, dead from `stats.dead`, asleep when the "death" pose is
  used by somebody without `stats`. Everyone's resting face differs a little,
  by their `npc_id`.
- **To tell it something**: `CharacterFace.of(node)` finds the face of whoever
  `node` belongs to, or null. Set `mood` to a key of `MOODS` ("scared") and
  back to "" after; call `wince()`, or `talk(text)` for a line with no voice.
- **Mouths follow the sound**: each `DialogueVoice` syllable carries which
  consonant and vowels it's made of, and `DialogueVoice.speak()` passes it to
  the face the player node belongs to.
- **Eyes** go to whatever `look_at_point()` was given, before and after the
  head gets there, with glances away; with nothing to look at they wander and
  settle on people nearby.
- **Only near faces move** (`WAKE`, and `MOST` at once; fewer on the web). When
  the camera comes near, the head's meshes are swapped for copies with the
  shapes in, built over a few frames, and swapped back afterwards. The face's
  skin becomes its own mesh, `FaceSkin`, so the body doesn't carry the shapes.
  It copies the body's material each frame, so put tattoos, scars and overlays
  on the body as usual. Code that replaces a head mesh should go through
  `NpcLook.apply()`, or call `face.reset()` first.
- Soft things worn on the face move with it (`WORN` in `bake_expressions.gd`);
  anything over the mouth makes it move less (`MUFFLES`).

```sh
godot --headless --fixed-fps 60 --path . --script res://tools/character/check_faces.gd
godot --path . --script res://tools/character/face_stage.gd -- out=/tmp/faces take=shapes   # or idle, talk, fight
```

## Bodies

Everybody but the player has one of six bodies, or a mix (`BodyShape`,
`scripts/npc/body_shape.gd`): `bruiser`, `cut`, `heavy`, `wiry`, `slight` and
`old`. Each is a MakeHuman body rebuilt from its sliders and stored as how far
every vertex and normal moves, in `face_shapes.res` next to the faces.
`NpcFace` mixes them in when somebody's dressed, and clothes and fitted gear
follow the skin under them, a little further out so it can't poke through.

- A look's `build`, `height` and face `age` choose the body. `"body"` in the
  look overrides that with a name, a mix (`{"heavy": 0.6, "old": 0.4}`) or
  `"none"`. Use `"none"` under `SecurityArmour`, whose plates are cut to the
  survivor's own body.
- **The skeleton doesn't change**: the joints' movement is taken out of each
  body when it's made, so clips, grips and foot placement work on all of them.
  Only the shoulders are set wider or narrower (`BodyShape.set_frame`).
- Somebody with no `outfit` still wears the player's rags and body.
- The recipes are `BODIES` in `tools/character/extract_faces.py`. After changing
  one, run that, `gear.py` and both bakes as in `tools/character/README.md`.

## Skin

`CharacterLook.skin_surface()` gives skin its relief from
`assets/characters/skins/`: `detail_lean`, `detail_soft` and `detail_old`
(muscle, pores, creases) as normal maps and `sheen` or `sheen_wet` as roughness.
`NpcLook` picks them from the body and age; `"sweat": true` wets the skin and
`"scars": 1` to `3` adds a set of scars. Scars use the material's detail layer,
which tattoos use too, so whichever is put on last shows. All of it is made by
`tools/character/skin_maps.py` from Mindfront's CC0 skin in MakeHuman's
skins02 pack, on the same UV layout as every other skin.

To film the same people before and after a change:

```sh
godot --path . --script res://tools/character/film.gd -- out=/tmp/film take=line   # or skin, walk
```

## Hits, falls and getting up

`Reactions` (`scripts/combat/reactions.gd`) is how a fighter takes a blow. The
body owns one, `Reactions.on(self, model)`, calls `hit()` from `take_hit()` and
`die()` when it's killed, and adds `push(delta)` to its velocity each physics
frame. Thugs, Kings, residents, the pit fighter and the player all have one.

- **Flinch** (`flinch.gd`): the head snaps, the chest gives or the belly folds by
  where the blow lands (`Wounds.strike()` passes that on), over whatever they
  were doing. `play_action("hit")` does this too, for anyone with a
  `CharacterModel`, so nobody's arms drop out of their guard.
- **Staggers**: a step back, a stagger or a stumble by how much it hurt, or to
  the side or forwards. They're motion capture, and the clip itself says how
  far the body goes, so feet stay where they're put. `FootPlanter` picks up
  any foot that has to move, going in and coming out (`restep()`).
- **Knockdowns**: blows of 13 or more may floor them (never the player), at
  most once in 12 s. Nobody swings at them until they're up.
- **Limp bodies** (`limp_body.gd`): a captured fall turns into a body with
  nobody holding it up, which settles on whatever's there. It's points and
  sticks, not a ragdoll, so it's cheap enough for the web. How a body lies is saved.

The clips are in `assets/characters/reactions.glb`, made by
`tools/character/hit_clips.py` from ACCAD ("Male2") and CMU takes.

```sh
godot --headless --fixed-fps 60 --path . --script res://tools/combat/reaction_stage.gd   # measures; only=flinches,staggers,kings,floored,killed
```

Its comments say how to film it.

## Wounds and blood

`scripts/character/wounds.gd` marks people where they're hit: bruises, cuts,
slashes, bullet and pellet holes, burns and bites, on skin and through clothes.
Anything that hurts somebody should go through it rather than calling
`take_hit()` itself:

```gdscript
Wounds.strike(target, damage, attacker, direction)               # the weapon decides the mark
Wounds.strike(target, damage, attacker, direction, "burn")       # or say which it is
Wounds.strike(target, damage, attacker, direction, "", contact)  # and where it landed
```

It scales the damage by the part of the body hit (`HitZones`) and what's worn
there (`Armour`), calls `take_hit()` and leaves a mark only if health was lost, so a blocked
blow leaves none. A blow without a contact point finds one on the body from
`assets/characters/wounds/body_points.res` (`tools/character/bake_body_points.gd`
makes it from `player.glb`: bake it again if the body's shape changes).

A body carries up to twelve wounds. Each is held in the space of the bones
under it, and one see-through layer (`shaders/wounds.gdshader`, the
`material_overlay` of only the meshes it falls on) draws them all. It never
changes a skin or outfit material, so any new outfit works without extra
textures. The pictures are painted by `tools/character/wound_maps.py`.

Bruises redden, go purple, then yellow. Blood runs, soaks in and dries. Wounds
close as health comes back, and Baseline Boozer's wash basin takes the blood
off. `BloodFx` does the spray, drips, stains and pools, and `BloodScreen` what
you see when it's you. `mirror()` copies wounds onto the figures in menus and
the portrait.

```sh
godot --headless --fixed-fps 60 --path . --script res://tools/combat/check_wounds.gd
godot --path . --script res://tools/character/wounds_stage.gd -- shots=/tmp/wounds   # only=faces,bodies,stripped,moving,cost
```

## The thug

The back-alley thug (`scripts/combat/thug.gd`) is the same `player.glb` and
clips, restyled per instance by `scripts/combat/thug_look.gd`: shaved head
(hair mesh hidden), the jumper dyed a dark oxblood, darker trousers and wraps,
a red rag tied over his nose and jaw, and a sheet-metal plate strapped to his
left shoulder. The tints are surface override materials, so the player's
shared materials are untouched.

Every other thug (curfew thugs, pod raiders) wears one of the
ten `ThugLook.KITS`, with a random face, build and colours: `ThugLook.random()`.
`NightThug.dress_unlike()` keeps two of one crew out of the same kit. Stripping
a body takes off the pieces he's really wearing (`ThugLook.stripped()`).

The Kronos Kings dress for the gym: `KingsLook.guard(k)` for the ones on a door
(singlets, joggers, weight belts, scrap helmets and ski masks) and
`KingsLook.gym(k)` for the ones training. To see everybody in a row:

```sh
godot --path . --script res://tools/combat/lookbook.gd -- shots=/tmp/looks   # only=thugs,guards
```

Add `turn` to look for clipping: each of them close up, all the way round, in
the middle of a walk, a run, a punch and being hit. `clips` as well paints the
skin magenta so it shows wherever it pokes through.

## Recommended pipeline (free)

1. **Body: MPFB 2 (MakeHuman for Blender).** Free Blender add-on; its output is
   CC0, so it can ship in the game with no credit or fees. Sliders for age,
   build, face, skin; realistic PBR skin textures; game-ready "Game engine"
   skeleton; built-in LODs ("proxy" meshes) and hair/eyebrow/eyelash assets.
   Every character uses the same skeleton, so every NPC shares one animation set.
2. **Clothing: post-apocalyptic gear.** Start with MPFB's clothes, then add
   wear in Blender (dirt and rust masks, torn edges), or model/sculpt jackets,
   gas masks, packs and kit. AI tools (Meshy, Tripo, Hunyuan3D) are useful for
   quick props and gear pieces that are then cleaned up and skinned to the body.
3. **Animations.** Quaternius Universal Animation Library 1 and 2 (CC0, 250+
   clips, built for Godot), or Mixamo (free with an Adobe account, fine to use
   in games). `tools/character/retarget.py` retargets UAL onto the MPFB
   skeleton; add a row to `CLIPS` in `finish.py` for each new clip.
4. **Export.** In Blender: File > Export > glTF 2.0 (.glb), with "Apply
   modifiers", animations and skinning on. Name clips `Idle`, `Walk`, `Run`,
   `Jump` (the loader also accepts Mixamo and Quaternius names).
5. **Drop in.** Save as `assets/characters/player.glb`. Godot imports it on the
   next editor open, and the player uses it automatically.

## Step by step: the first character (MPFB 2)

1. Install [Blender](https://www.blender.org/download/) (4.2 or newer).
2. In Blender: Edit > Preferences > Get Extensions, search **MPFB**, Install.
   ([extension page](https://extensions.blender.org/add-ons/mpfb/))
3. Get the asset packs from [MPFB Downloads](https://static.makehumancommunity.org/mpfb/downloads.html)
   (at least the system assets pack, plus clothes/hair packs you like), then
   in the MPFB sidebar tab: Apply assets > Load pack from zip.
4. MPFB tab > New human > From scratch. Under Model, set gender, age, muscle,
   weight and face sliders. Under Skin, pick a realistic skin material.
5. Add eyes, eyebrows, eyelashes and hair from Apply assets. Add base clothes
   (trousers, shirt, boots) to dress up later.
6. Rigging > Add standard rig, choose **Game engine**.
7. Save the .blend into the repo as `assets/characters/source/player.blend`
   so we can both keep editing it.
8. Animations: load clips onto the rig (Quaternius or Mixamo), named
   Idle/Walk/Run/Jump, or export without them and I'll retarget in Godot.
9. File > Export > glTF 2.0, Format **glTF Binary (.glb)**, Include
   "Selected objects" off, Mesh "Apply modifiers" on, Animation on. Save as
   `assets/characters/player.glb`.

## Budgets (so the web build still runs)

| | Player | NPC (near) | NPC (far) |
|---|---|---|---|
| Triangles | 30-50k | 15-25k | 3-5k LOD |
| Textures | 2K body, 2K head, 2K outfit | 1-2K atlased | shared 512 |
| Bones | ~65 (faces use blend shapes, not bones) | same skeleton | same |

Desktop can use 4K textures and the full face rig; web should get the LODs and
2K textures via an export filter.

## Upgrades later

- **Character Creator + ActorCore (Reallusion, paid).** Most realistic
  route that is still game-ready, with good skin, hair cards and facial
  expressions; exports FBX/glTF with LODs.
- **MetaHuman.** Since June 2025 its licence allows use in Godot, but models
  are built for Unreal (very high poly, strand hair, Unreal-only face rig), so
  they need heavy reduction before they would run here, and they would not run
  on web at all without that.

## Making it look "HD" in Godot

The model is half of it; the other half is shading and light:

- Skin: StandardMaterial3D with subsurface scattering (Forward+ only), a
  normal map, and a roughness map. Eyes need a separate wet/clear coat layer.
- Hair: hair cards with alpha-hash transparency, not strands.
- Light: SSAO, SSIL and glow are on in the world environment (desktop only).
  SDFGI or baked lightmaps come with the real terrain.
