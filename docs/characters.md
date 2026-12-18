# Character models

Characters are not built from primitives in code. Each one is a rigged,
textured humanoid made in a character tool, exported as `.glb`, and dropped
into `assets/characters/`. `scripts/character/character_model.gd` loads it,
finds its animations and plays idle/walk/run/jump from the player's movement.
Until a model exists, a capsule stands in.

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
   in games). Retarget onto the MPFB skeleton in Blender, or in Godot with the
   import dialog's Retarget > Bone Map set to `SkeletonProfileHumanoid`.
4. **Export.** In Blender: File > Export > glTF 2.0 (.glb), with "Apply
   modifiers", animations and skinning on. Name clips `Idle`, `Walk`, `Run`,
   `Jump` (the loader also accepts Mixamo and Quaternius names).
5. **Drop in.** Save as `assets/characters/player.glb`. Godot imports it on the
   next editor open, and the player uses it automatically.

## Budgets (so the web build still runs)

| | Player | NPC (near) | NPC (far) |
|---|---|---|---|
| Triangles | 30-50k | 15-25k | 3-5k LOD |
| Textures | 2K body, 2K head, 2K outfit | 1-2K atlased | shared 512 |
| Bones | ~65 (no face bones on web) | same skeleton | same |

Desktop can use 4K textures and the full face rig; web should get the LODs and
2K textures via an export filter.

## Upgrades later

- **Character Creator 5 + ActorCore (Reallusion, paid).** Most realistic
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
