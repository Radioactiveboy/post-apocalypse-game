# Character build scripts

These rebuild `assets/characters/player.glb` from MPFB 2 (MakeHuman for
Blender) with no Blender clicking, using Blender as a Python module.

Everything here and the assets used are CC0 (MPFB, MakeHuman assets, and
Quaternius' Universal Animation Library).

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
# Fighting clips only (no MPFB needed; REPO is this repository's path)
/tmp/bpyvenv/bin/python combat.py -- $REPO/assets/characters/player.glb $REPO/assets/characters/player_combat.glb \
    "Universal Animation Library[Standard]/Unreal-Godot/UAL1_Standard.glb"
/tmp/bpyvenv/bin/python render.py -- survivor_anim.blend preview.png 8 Walk   # optional preview
```

- `survivor.json`: body shape (age, muscle, height...), skin, hair, clothes.
  Change these to make NPCs. Asset names are folders in MPFB's data directory.
- `weather.py`: recolours the clothing textures, adds soot, darned patches and
  see-through holes, smudges the skin, and tones down the whites of the eyes.
- `finish.py`: simplifies materials for glTF, tears the jumper's hem and
  sleeves, shrinks clothing textures to 1K, removes the eyes' cornea shell,
  retargets the UAL clips listed in `CLIPS`, and exports the .glb.
- `combat.py`: retargets the UAL punches onto the rig read from `player.glb`
  and exports `player_combat.glb` (skeleton and clips only).
- `retarget.py`: copies UAL's T-pose mannequin animation onto the A-pose MPFB
  rig bone by bone in world space, so limbs point where the clip says despite
  different rest poses and proportions.
