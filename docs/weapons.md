# Weapons

Melee first, then [guns](#guns).

## Melee

Seven weapons (RuneTech's baton uses the lead pipe's moves), each a held item (`equip: "weapon"` in `scripts/survival/items.gd`)
with its own model, icon, two attack animations and fighting numbers.

Dagbore's company outlet sells three more, modelled in
`tools/weapons/dagbore.py` and baked by `export_dagbore.py` to
`assets/weapons/dagbore.glb`: a pry bar (the lead pipe's moves), a miner's pick
and a tempered pick (the bat's). The tempered pick is the plain one in another
colour, and the warden's breastplate is RuneTech's plate vest in another:
`Weapons.RETINTED`.

## In the game

- `scripts/combat/weapons.gd` (`Weapons`): per weapon, its moves in combo order
  (damage, stamina, impact/chain/length in clip seconds, reach and hit radius),
  playback speed, the kind of sound it makes and whether it takes two hands.
  Also loads the meshes and works out where the grip sits in the hand.
- `scripts/combat/fists.gd`: `Fists.arm(id)` swaps the jab and cross for the
  weapon's moves (and loads its clips onto the model the first time);
  `arm("")` goes back to bare hands. The player calls it whenever the Weapon
  slot changes.
- `scripts/character/gear_visuals.gd`: puts the weapon in the right hand
  (a `BoneAttachment3D` on `hand_r`, offset by `Weapons.grip_in_hand()`), and
  turns on a `GripModifier` (`scripts/combat/grip_modifier.gd`) that closes the
  fingers round it, since the everyday movement clips leave them straight.
- `scripts/combat/combat_sounds.gd`: `weapon_swing()` synthesises a blade's
  whistle, a pipe's hum and a heavy weapon's deep rush; `weapon_hit()` is the
  recorded blow that goes with each (see [Sounds](#sounds)).

To tune a weapon, change its numbers in `Weapons.DEFS`. Keep `impact` and
`length` in step with the clip (they're the times keyed in `animate.py`).

## Assets and how to rebuild them

Everything is built in code with Blender as a Python module (CC0, no .blend
files): `python3 -m venv /tmp/bpyvenv && /tmp/bpyvenv/bin/pip install bpy==5.3.1 pillow numpy`.

| What | Script | Output |
| --- | --- | --- |
| Models (geometry and node materials) | `tools/weapons/models.py` | used by the two below |
| In-game meshes, materials baked to textures | `tools/weapons/export_models.py` | `assets/weapons/weapons.glb` |
| Backpack icons | `tools/ui/item_icons/render.py <ids>` then `finish.py` | `assets/ui/items/<id>.png` |
| Attack animations | `tools/weapons/animate.py` | `assets/characters/weapon_clips.glb` |

```sh
/tmp/bpyvenv/bin/python tools/weapons/export_models.py
/tmp/bpyvenv/bin/python tools/weapons/animate.py
/tmp/bpyvenv/bin/python tools/ui/item_icons/render.py shiv lead_pipe meat_cleaver pipe_wrench nail_bat scaffold_pole
python3 tools/ui/item_icons/finish.py /tmp/sheet.png shiv lead_pipe meat_cleaver pipe_wrench nail_bat scaffold_pole
```

Every model is built round its grip: the origin is the middle of the right
hand's grip, the shaft runs up +Z (+Y in Godot) and the striking side faces
-Y (+Z in Godot).

The animations are motion capture: each move is a stretch of a take from
the CMU Graphics Lab Motion Capture Database (free for any use, the same
source as the walks and idles) of an actor doing sword cuts and thrusts,
chopping wood or swinging a baseball bat, put on the rig by
`tools/character/mocap.py`. `animate.py` retimes the stretch so the blow
lands when `weapons.gd` says, turns it to face the blow, closes the fingers,
points the weapon along the arm (trailing the hand a little in a swing, held
on target in a thrust, within what a wrist allows) and, for two-handed
moves, slides the left hand onto the shaft. The takes and stretches are
listed in `MOVES` at the top of the script. To see the swings without the
game:

```sh
/tmp/bpyvenv/bin/python tools/weapons/animate.py --preview /tmp/weapon-preview Pipe_Swing Bat_Swing
```

And in the game's own renderer, with a check that every move lands on a
training dummy:

```sh
godot --path . --rendering-method gl_compatibility --script res://tools/weapons/showcase.gd -- shots=/tmp/weapon-shots
```

The grip numbers (`GRIP_PALM`, `GRIP_BACK`, `GRIP_TILT`) and the finger curl
are kept the same in `animate.py`, `weapons.gd` and `grip_modifier.gd`;
change them together and rebuild the clips. All three tell which way the palm
faces from the tip of the thumb (`thumb_03`): its first joint lies level with
the knuckles and says nothing.

Between swings `scripts/character/weapon_arms.gd` (`WeaponArms`) holds the
weapon, by its `hold` in `weapons.gd`: the bat and pole rest over the shoulder
till there's trouble, then come up in both hands. A move's `step` is how far (m)
it carries him forward, planted; `animate.py` steps the feet to match, so
rebuild the clips after changing it.

## Guns

Jakob's Boyz' three (`pipe_pistol`, `slam_gun`, `rattler`), Jakob's own
`final_notice` and the `rivets` it fires are built by
`tools/weapons/boyz.py` and exported by `export_boyz.py` to
`assets/weapons/boyz.glb`. A gun with `"misfire"` in `Guns.DEFS` sometimes
only clicks, whoever's holding it.

Drax's Assayer (`drax_carbine`), a white bullpup rifle carried by its
contractors and not sold, is built by `tools/weapons/drax.py` and exported by
`export_drax.py` to `assets/weapons/drax.glb`. Its sounds are
`tools/audio/drax_sounds.py`, made from the SMG's.

RuneTech's three: the T9 pistol, the Raido machine pistol and the Thurs
shotgun. They're weapon-slot items like the rest, and rounds are ordinary items
in the backpack.

- `scripts/combat/guns.gd` (`Guns.DEFS`): damage, pellets, spread from the hip
  and aimed, rate of fire, magazine, reload time and range. Where a round
  goes in counts for a lot (`HitZones`, see the README).
- `scripts/combat/gun.gd` (`Gun`, the player's `gun`): firing, reloading and
  what's left in each gun, which is saved. It hits anything with `take_hit()`,
  won't fire at an `Npc` that has none, and calls `heard_shot(at, shooter)` on
  the group `Gun.HEARS_SHOTS`.
- `scripts/character/gun_arms.gd` (`GunArms`): puts both hands on the gun and
  points it where you're looking, with the chest side-on behind a stock. The
  legs square up and step with it (the aim stance in docs/characters.md).
- `gun_fx.gd`, `gun_sounds.gd` and `scripts/ui/gun_sight.gd`: the flash, tracers
  and holes; what each gun sounds like, fired and loaded; the crosshair and the
  ammunition plate.
- The flashlight's beam passes over the player and whatever they hold
  (`CharacterModel.PLAYER_LAYER`), or the gun would burn out white and shade
  half the view. Its small "spill" light lights them instead: see
  `scripts/flashlight/flashlight.gd`.
- `scripts/character/body_armour.gd` (`BodyArmour`): the vests, which bend with
  the back, and the helmet.

Guns are built with the origin in the right hand's grip and the barrel along
-Y (+Z in Godot). To rebuild the models and icons:

```sh
/tmp/bpyvenv/bin/python tools/weapons/export_runetech.py
/tmp/bpyvenv/bin/python tools/ui/item_icons/render.py rune_pistol rune_smg   # and so on, then finish.py
```

To check them, or see them held, aimed and fired:

```sh
godot --headless --fixed-fps 60 --path . --script res://tools/weapons/guns_check.gd    # or with shots=, see the script
```

## Sounds

Gunfire, rounds landing, reloads and blows are in `assets/audio/combat`, built by
`tools/audio/gun_combat_sounds.py` mostly from recordings of the real thing. They're
all CC0, so nothing needs a credit; the script lists where each pack is from.

- `gun_sounds.gd` (`GunSounds`): each gun's shot up close and from across the
  shaft ("sound" in `Guns.DEFS`), and the three stages of loading it ("works").
  "drops" is the empty that lands by your feet.
- `combat_audio.gd` (`CombatAudio`): plays everything else from a shared handful of
  speakers. `bullet()` for a round in the world, `body()` for one in somebody
  (flesh, head, padding or plate, by what `Armour` has there), `passing()` for one
  that just missed your ear. `Wounds.strike()` and the guns call these; anything new
  that deals its blows with `Wounds.strike()` gets them for nothing.
- `surfaces.gd` (`Surfaces`): what a round hit: concrete, metal, sheet metal, wood,
  glass or something soft. It goes by the material `MeshBatch`, `Scenery` and
  `GrimeKit` leave on each collision shape. Where that guesses wrong, say so on the
  body: `body.set_meta(Surfaces.IS, Surfaces.WOOD)`.

To add a take, drop `<name>_<next number>.ogg` in the folder. To check it all, or
record the game's own mix of it to listen to:

```sh
godot --headless --fixed-fps 60 --path . --script res://tools/combat/sound_check.gd    # or with play=, see the script
```
