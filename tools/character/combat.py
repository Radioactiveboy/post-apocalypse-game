"""Builds assets/characters/player_combat.glb: the survivor's fighting clips.

Retargets Quaternius' Universal Animation Library punches onto the player's
rig, read straight from player.glb, and exports only the skeleton and its
clips. CharacterModel loads this file next to player.glb and matches the
tracks to bones by name, so fighting moves can be added or tuned without
rebuilding the whole character.

    /tmp/bpyvenv/bin/python tools/character/combat.py -- \\
        assets/characters/player.glb assets/characters/player_combat.glb \\
        "Universal Animation Library[Standard]/Unreal-Godot/UAL1_Standard.glb"
"""
import os, sys
import bpy

player_glb, out_glb, UAL = sys.argv[sys.argv.index("--") + 1:]
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import retarget

CLIPS = [  # (UAL clip, our name, loops)
	("Punch_Jab", "Punch_Jab", False),
	("Punch_Cross", "Punch_Cross", False),
]

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps = 30
# "BLENDER" keeps the glTF joint orientations, so the exported rest pose
# matches player.glb exactly.
bpy.ops.import_scene.gltf(filepath=os.path.abspath(player_glb), bone_heuristic="BLENDER")
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
for o in [o for o in bpy.data.objects if o is not arm]:
	bpy.data.objects.remove(o, do_unlink=True)
for act in list(bpy.data.actions):
	bpy.data.actions.remove(act)

src = retarget.import_source(os.path.abspath(UAL))
ours = [retarget.retarget(arm, src, *clip) for clip in CLIPS]
bpy.data.objects.remove(src, do_unlink=True)
for act in list(bpy.data.actions):
	if act not in ours:
		bpy.data.actions.remove(act)
retarget._set_action(arm, ours[0])

arm.select_set(True)
bpy.ops.export_scene.gltf(filepath=os.path.abspath(out_glb), export_format="GLB", use_selection=True,
	export_animations=True, export_animation_mode="ACTIONS", export_force_sampling=True,
	export_morph=False, export_skins=True, export_yup=True)
print("EXPORTED", out_glb)
