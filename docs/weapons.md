# Melee weapons

Six weapons, each a held item (`equip: "weapon"` in `scripts/survival/items.gd`)
with its own model, icon, two attack animations and fighting numbers.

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
- `scripts/combat/combat_sounds.gd`: `weapon_swing()` and `weapon_hit()`
  synthesise a blade's whistle and wet slice, a pipe's hum and ringing crack,
  and a heavy weapon's deep rush and crunch.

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
change them together and rebuild the clips.
