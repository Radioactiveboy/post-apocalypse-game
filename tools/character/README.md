# Character build scripts

These rebuild `assets/characters/player.glb` from MPFB 2 (MakeHuman for
Blender) with no Blender clicking, using Blender as a Python module.

Everything here and the assets used are CC0.

```sh
python3 -m venv /tmp/bpyvenv && /tmp/bpyvenv/bin/pip install bpy==5.3.1
mkdir -p /tmp/character-build && cp tools/character/* /tmp/character-build/ && cd /tmp/character-build
# One time: install MPFB 2.0.18 from extensions.blender.org, then the asset packs
/tmp/bpyvenv/bin/python -c "import bpy; bpy.ops.extensions.package_install_files(filepath='mpfb.zip', repo='user_default', enable_on_install=True); bpy.ops.wm.save_userpref()"
/tmp/bpyvenv/bin/python packs.py -- makehuman_system_assets_cc0.zip skins01_cc0.zip
# Build
/tmp/bpyvenv/bin/python build.py -- survivor.json     # body, clothes, hair, rig
python3 weather.py                                     # olive, dirty outfit and boots textures
/tmp/bpyvenv/bin/python finish.py -- survivor.blend survivor_anim.blend survivor.glb
/tmp/bpyvenv/bin/python render.py -- survivor_anim.blend preview.png 8 Walk   # optional preview
```

- `survivor.json`: body shape (age, muscle, height...), skin, hair, clothes.
  Change these to make NPCs. Asset names are folders in MPFB's data directory.
- `weather.py`: recolours the clothing textures and adds dirt.
- `finish.py`: simplifies materials for glTF, keys the Idle/Walk/Run/Jump
  animations on the `game_engine` rig, and exports the .glb.
