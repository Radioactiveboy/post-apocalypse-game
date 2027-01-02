# Character build scripts

These rebuild `assets/characters/player.glb` from MPFB 2 (MakeHuman for
Blender) with no Blender clicking, using Blender as a Python module.

The scripts and most of what they use are CC0 (MPFB, MakeHuman assets, and
Quaternius' Universal Animation Library). The motion capture isn't: see
`docs/characters.md` for whose it is and what credit it needs.

```sh
python3 -m venv /tmp/bpyvenv && /tmp/bpyvenv/bin/pip install bpy==5.3.1
mkdir -p /tmp/character-build && cp tools/character/* /tmp/character-build/ && cd /tmp/character-build
# One time: install MPFB 2.0.18 from extensions.blender.org, then the asset packs
/tmp/bpyvenv/bin/python -c "import bpy; bpy.ops.extensions.package_install_files(filepath='/tmp/character-build/mpfb.zip', repo='user_default', enable_on_install=True); bpy.ops.wm.save_userpref()"
/tmp/bpyvenv/bin/python packs.py -- $PWD/makehuman_system_assets_cc0.zip $PWD/skins01_cc0.zip \
    $PWD/shirts01_cc0.zip $PWD/suits02_cc0.zip $PWD/gloves01_cc0.zip   # from MakeHuman's asset packs page
# Build
/tmp/bpyvenv/bin/python build.py -- survivor.json     # body, clothes, hair, rig
python3 weather.py                                     # grimy, patched, holed rags and grimy skin
# Animations: download the free "Universal Animation Library" (Standard) from
# https://quaternius.com/packs/universalanimationlibrary.html and unzip it
/tmp/bpyvenv/bin/python finish.py -- survivor.blend survivor_anim.blend survivor.glb \
    "Universal Animation Library[Standard]/Unreal-Godot/UAL1_Standard.glb"
# Fighting clips only (no MPFB needed; REPO is this repository's path; the
# captures are downloaded into the folder in the middle if it's empty)
/tmp/bpyvenv/bin/python fight_clips.py -- $REPO/assets/characters/player.glb /tmp/accad $REPO/assets/characters/player_combat.glb
/tmp/bpyvenv/bin/python render.py -- survivor_anim.blend preview.png 8 Walk   # optional preview
```

- `survivor.json`: body shape (age, muscle, height...), skin, hair, clothes.
  Change these to make NPCs. Asset names are folders in MPFB's data directory.
- `weather.py`: recolours the clothing textures, adds soot, darned patches and
  see-through holes, smudges the skin, and tones down the whites of the eyes.
- `finish.py`: simplifies materials for glTF, tears the jumper's hem and
  sleeves, shrinks clothing textures to 1K, removes the eyes' cornea shell,
  retargets the UAL clips listed in `CLIPS`, and exports the .glb.
- `fight_clips.py`: cuts guards, steps, blows and slips out of ACCAD's captures
  (read by `accad.py`, put on the rig by `mocap.py`) and exports
  `player_combat.glb` (skeleton and clips only). It prints the timings and
  speeds that `Fists.MOVES` and `GuardStance.STEPS` need.
- `retarget.py`: copies UAL's T-pose mannequin animation onto the A-pose MPFB
  rig bone by bone in world space, so limbs point where the clip says despite
  different rest poses and proportions.

## NPC faces

NPCs share the survivor's mesh but each gets its own face: MakeHuman face
shapes (head shape, nose, chin, cheeks, ears..., plus heritage and age) are
mixed into a copy of the head meshes at spawn (`scripts/npc/npc_face.gd`).

```sh
/tmp/bpyvenv/bin/python extract_faces.py -- /tmp/faceshapes/   # sparse deltas, glTF coordinates
godot --headless -s res://tools/character/bake_face_shapes.gd -- /tmp/faceshapes/
python3 npc_skins.py ../../assets/characters/skins             # weathered 1.5K skins
```

- `extract_faces.py`: rebuilds the survivor (from `survivor.json`), loads each
  face target onto the body and carries it to the eyes, brows, lashes, teeth,
  tongue and hair through their .mhclo fitting weights. Heritage and age
  shapes come from rebuilt humans, kept to the head with the head's overall
  move taken out, so the face changes but the head stays on its bones.
- `bake_face_shapes.gd`: matches those vertices to player.glb's imported
  meshes by rest position and saves `assets/characters/face_shapes.res`.
  Re-run both after rebuilding player.glb.
- The whole-body shapes (`BODIES`) are made here too: see docs/characters.md.
- `skin_maps.py`: pores, muscle, creases, sweat and scars for every skin. Needs
  `skins02_cc0.zip` and scipy: `/tmp/bpyvenv/bin/python skin_maps.py ../../assets/characters/skins`.
- `wound_maps.py`: bruises, cuts, holes, burns, bites and floor blood, painted from
  noise alone. Needs numpy, scipy and pillow: `python3 tools/character/wound_maps.py assets/characters/wounds`.
- `bake_body_points.gd`: the spots on the body a blow can land on (`body_points.res`).
- `npc_skins.py`: MakeHuman's young/middle-aged/old African, Asian and
  Caucasian male skins plus bearded and tattooed ones, with the survivor's
  grime, evened out in tone (CC0 packs).

## Faces that move

```sh
# faceunits01.zip and visemes02.zip from MakeHuman's functional asset packs (CC0), unzipped into PACKS_DIR
/tmp/bpyvenv/bin/python extract_expressions.py -- /tmp/expressions/ PACKS_DIR
godot --headless --path . -s res://tools/character/bake_expressions.gd -- /tmp/expressions/
```

- `extract_expressions.py`: mixes the packs' 52 face shapes and mouth shapes
  down to the game's 29 (`SHAPES`), carries them to the eyes, brows, lashes,
  teeth and tongue, turns the eyeballs, and adds a shape that keeps half-shut
  lids outside the eye.
- `bake_expressions.gd` keys them to the imported meshes and to beards and
  masks, in `assets/characters/face_expressions.res`. Run it again after
  `bake_face_shapes.gd`.
- `face_stage.gd` films them; `check_faces.gd` checks them.

## NPC wardrobe

```sh
/tmp/bpyvenv/bin/python packs.py -- shirts01_cc0.zip pants01_cc0.zip shoes01_cc0.zip gloves01_cc0.zip \
    hats01_cc0.zip masks01_cc0.zip suits01_cc0.zip suits02_cc0.zip bodyparts05_cc0.zip   # CC0 packs
/tmp/bpyvenv/bin/python extract_faces.py -- /tmp/faceshapes/ --wardrobe wardrobe.json
/tmp/bpyvenv/bin/python wardrobe.py -- /tmp/faceshapes/wardrobe.blend wardrobe.json \
    ../../assets/characters/wardrobe.glb /tmp/faceshapes/wardrobe_hides.json /tmp/faceshapes/tex
godot --headless -s res://tools/character/bake_face_shapes.gd -- /tmp/faceshapes/
```

- `wardrobe.json`: the clothing, its slot, recolour and grime.
- `extract_faces.py --wardrobe`: fits every item to the survivor with MPFB
  and records how each item vertex follows the body, so face shapes carry
  over to hats, hoods, masks and beards.
- `wardrobe.py`: one weathered texture per item (`wardrobe_tex.py`, 1K for
  clothes, 512 for small pieces), heavy meshes decimated, and the list of body
  vertices under each item (MPFB's delete groups plus a ray test along the
  skin's normals), then exports a full body and all items on the survivor rig.

## Dagbore workwear

The clothes from Dagbore's company outlet are the survivor's own meshes in
other cloth: `python workwear_tex.py` (needs numpy, scipy and pillow) paints
`assets/characters/workwear/`, and `GearVisuals.FABRICS` says what wears it.

## Gym kit and head coverings

The Kings' sportswear, and the thugs' ski masks and caps, are cut out of whole
MakeHuman clothes (CC0) and painted from scratch. Needs `hats02_cc0.zip`
installed with `packs.py` as well, and `pip install numpy scipy pillow` in the
Blender venv.

```sh
/tmp/bpyvenv/bin/python extract_faces.py -- /tmp/gymshapes/ --wardrobe gymwear.json
/tmp/bpyvenv/bin/python gymwear.py -- /tmp/gymshapes/wardrobe.blend gymwear.json \
    /tmp/gymshapes/gymwear.glb /tmp/gymshapes/wardrobe_hides.json /tmp/gymshapes/tex \
    ../../assets/characters/prints
cp /tmp/gymshapes/gymwear.glb ../../assets/characters/
/tmp/bpyvenv/bin/python gear.py -- /tmp/gymshapes/wardrobe.blend /tmp/gymshapes/gymwear.glb \
    ../../assets/characters/wardrobe.glb ../../assets/characters/gear.glb /tmp/gymshapes/
godot --headless --import
godot --headless -s res://tools/character/bake_face_shapes.gd -- /tmp/gymshapes/ add
```

- `gymwear.json`: each item, the MakeHuman piece it's cut from, its cut and paint.
- `gymwear.py`: cuts the shape, lifts the cloth clear of the skin and trousers, exports.
- `gymwear_tex.py`: paints the cloth, and the prints as see-through PNGs.
- `gear.py`: belts, plates, helmets, scarves and so on (`NpcGear.FITTED`), wrapped
  round the body and whatever's worn under them. `NpcGear` paints them.
- `add` merges these items into `face_shapes.res` and keeps what's there. Baking
  the main wardrobe without it drops them, so run this again afterwards.

## The Mechanicators' gear

`mechanicators.py` builds what Jakob's Boyz wear over their clothes: welding
masks, cutting gear, tool belts, and armour out of the scrap bin (chestplates,
arm and shin guards, shoulders), and Jakob's helmet, shoulders, belt, limb
plates and boiler. It bakes one mesh a piece, with its dents, into
`assets/characters/mechanicators.glb` and `jakob_armour.glb`, which
`MechanicatorGear` hangs on bones. Limb plates are built for the left side
only and turned over in the game, and everything's built round an ordinary man
and let out for the big ones (`MechanicatorGear.ROOM`).

```
/tmp/bpyvenv/bin/python battered_plate.py                                  # Jakob's black plate, as a tile
BAKE_DIR=/tmp/bake-men /tmp/bpyvenv/bin/python mechanicators.py men        # about ten minutes each,
BAKE_DIR=/tmp/bake-jakob /tmp/bpyvenv/bin/python mechanicators.py jakob    # and they can run together
/tmp/bpyvenv/bin/python mechanicators.py --preview /tmp/x.png jakob_helm   # only a picture
```

Drax's contractors' armour (`DraxArmour`) is made the same way, by
`tools/drax/armour.py`, into `assets/drax/armour.glb`.

Who gets which scrap is `BoyzLook.SCRAP`: by chance, but the same every time
the game's loaded.

The mark painted on it all is `tools/world/boyz_mark.py`, which
`tools/world/war_paint.py` sprays on walls.

## Everyday movement (motion capture)

```sh
/tmp/bpyvenv/bin/python mocap_clips.py -- ../../assets/characters/player.glb CMU_DIR ../../assets/characters/motion.glb
```

Standing, walking, jogging, running and waiting about are real motion capture
from the CMU Graphics Lab Motion Capture Database (mocap.cs.cmu.edu, free for
any use; "The data used in this project was obtained from mocap.cs.cmu.edu.
The database was created with funding from NSF EIA-0196217."), in Bruce
Hahne's .bvh conversion. `CMU_DIR` is any folder; takes it lacks are
downloaded from https://github.com/una-dinosauria/cmu-mocap.

- `mocap.py` reads a take, finds the stride of a walk (`cycle`) or the
  stretch of a standing take (`window`) that loops best, bends it shut, and
  bakes it onto our rig. Things it corrects on the way: CMU's added T-pose is
  not how the actor really stood, so the torso's and legs' average tilt over
  the clip is taken out; the collarbones drop when the arms hang (our rig
  rests in an A-pose, and lowering only the arms leaves square shoulders);
  fingers are given a relaxed curl (CMU captured none); the lower foot is
  kept on the floor. Every stride starts on the left foot so walk, jog and
  run can be swapped mid-stride.
- Steps to other sides (`step`) come from the 100STYLE dataset (Ian Mason,
  CC BY 4.0), which is walked in curves: the curve is straightened out. Takes
  are read out of its zip on Zenodo a piece at a time.
- Every clip's planted feet are pinned to the ground (`_plant`), bending the
  legs to suit.
- `mocap_clips.py` lists which take becomes which clip (`CLIPS`) and prints
  each walk's and run's ground speed, which goes in
  `CharacterModel.MOTION_SPEEDS`.

`CharacterModel` loads motion.glb for every character; its `Idle`, `Walk`,
`Jog` and `Run` replace the model's own.

## The player's own moves (motion capture)

```sh
/tmp/bpyvenv/bin/python player_moves.py -- ../../assets/characters/player.glb TAKES_DIR ../../assets/characters/player_moves.glb
```

Crouching, aiming, jumping, landing and rolling, from CMU and 100STYLE takes
(downloaded as above). It prints how fast each step goes over the ground, which
goes in `PlayerMoves`. To see or measure them on the real player, with every
weapon, use `player_stage.gd` (its comments say how).

## Hits, falls and getting up (motion capture)

```sh
/tmp/bpyvenv/bin/python hit_clips.py -- ../../assets/characters/player.glb TAKES_DIR ../../assets/characters/reactions.glb
```

TAKES_DIR holds the CMU takes and ACCAD's `Male2_*.bvh`, downloaded as above.
How far each clip moves and turns the body goes on the bone `Root`, which
`CharacterModel` takes back out and `Reactions` moves the body by. Falls nobody
would do on purpose are people getting up, played backwards. To see and
measure them, use `tools/combat/reaction_stage.gd`.

## The townsfolk's movements (motion capture)

```sh
/tmp/bpyvenv/bin/python npc_motion.py -- ../../assets/characters/player.glb CMU_DIR OLD_NPC_CLIPS.glb ../../assets/characters/npc_clips.glb
```

Personal walks (100STYLE) and everything people do in the hive: sitting,
leaning, eating, warming their hands, talking, cooking, mending (CMU, and a
few from 100STYLE). `WALKS` and `CLIPS` list the takes and what's done to
them. Clips it doesn't make are kept from the old file (a copy of npc_clips.glb); `only=Sit,Eat`
makes just those. A new walk's printed speed goes in
`CharacterModel.MOTION_SPEEDS`, and its pace in `NpcGait.WALKS`.

- `clip_gallery.gd` takes pictures of each clip from the front and side.
- `npc_stage.gd` films a street of walkers and a row of people busy, for
  before and after, and prints how far planted feet slide.
- `atrium_check.gd` watches the real atrium for people getting stuck.

## NPC-only poses

```sh
/tmp/bpyvenv/bin/python npc_clips.py -- ../../assets/characters/player.glb UAL2_Standard.glb ../../assets/characters/npc_clips.glb
```

Two ways of standing with no good take in CMU's library: `Idle_Hands_Behind`
is written as directions for each bone in world space (`POSES`), breathing
over six seconds, and `Idle_Arms_Crossed` is `Idle_FoldArms_Loop` from
Quaternius' Universal Animation Library 2 (Standard, CC0), with the legs,
back and head held in our standing pose.

This writes the file afresh: run `npc_motion.py` after it.

NPCs load them through `CharacterModel.extra_clips_path` and `use_clip()`.

## Longer hair

Hairstyles for the `hair` slot in `NpcOutfit`, from MakeHuman's system assets
and `hair01_cc0.zip` (CC0; install it with `packs.py`):

```sh
/tmp/bpyvenv/bin/python extract_faces.py -- /tmp/hairshapes/ --wardrobe hair.json
/tmp/bpyvenv/bin/python wardrobe.py -- /tmp/hairshapes/wardrobe.blend hair.json \
    ../../assets/characters/hair.glb /tmp/hairshapes/wardrobe_hides.json /tmp/hairshapes/tex nobody
godot --headless --import
godot --headless -s res://tools/character/bake_face_shapes.gd -- /tmp/hairshapes/ add
```

What swings in each is a line in `LooseCloth.PIECES`.
