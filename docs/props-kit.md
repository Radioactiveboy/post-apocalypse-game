# Grime kit: props and materials for the hive city

A drop-in kit for dressing the megablock's streets: grimy PBR surfaces,
decals, rubbish, roller shutters, pipes, cables, vents, neon signs, crates,
barrels and lamps. Everything is built in code from static functions, and
works on both the desktop (Forward+) and web (Compatibility) renderers.

To see it all together, open `scenes/kit_showcase.tscn` and press F6.
Keys 1 to 4 switch between cameras. `scripts/kit/kit_showcase.gd` doubles as
a worked example of every call.

## Where things are

- `scripts/kit/grime_materials.gd`: `GrimeMaterials`, the surface materials.
- `scripts/kit/grime_kit.gd`: `GrimeKit`, the prop builders.
- `scripts/kit/kit_spinner.gd`, `neon_flicker.gd`: tiny helpers for vent fans
  and failing lights.
- `assets/kit/textures/`, `assets/kit/models/`: CC0 Poly Haven scans, fetched
  by `tools/fetch_kit_assets.py` (see `assets/kit/CREDITS.md`).
- `assets/kit/decals/`: stains, streaks, tags and stencils, painted by
  `tools/make_kit_decals.py`. Edit the script and re-run it to change them. The `den_*`
  ones, the writing in the Midnight, are drawn stroke by stroke by
  `tools/den/graffiti.py`.
- `assets/depot/`: Ration Depot 7's signs, posters, chalk and patched cloth,
  painted by `tools/depot/paint.py` and used through `DepotKit`.

## Materials

All cached, so call them as often as you like. Surfaces are mapped
triplanar in world space (texture repeats per metre stay the same however
a box is stretched), so put them straight on a `BoxMesh`.

| Call | Surface |
| --- | --- |
| `GrimeMaterials.concrete(tint)` | Stained wall concrete |
| `GrimeMaterials.concrete_floor(tint)` | Worn floor slab |
| `GrimeMaterials.dirty_concrete(tint)` | Muddy concrete for gutters |
| `GrimeMaterials.floor_plate(tint)` | Chequer-plate steel |
| `GrimeMaterials.metal_panel(tint)` | Painted panels rusting through |
| `GrimeMaterials.rusted_metal(tint)` | Heavy rust |
| `GrimeMaterials.floor_grate(tint)` | Rusty grating |
| `GrimeMaterials.container_metal(tint)` | Corrugated container steel |
| `GrimeMaterials.shutter_metal(rusty, tint)` | Roller-shutter slats (mapped in object space so they move with the shutter) |
| `GrimeMaterials.hazard_stripes()` | Worn yellow and black stripes |
| `GrimeMaterials.rubber(tint)` | Dull dark rubber and plastic |
| `GrimeMaterials.glow(color, strength)` | Unshaded emissive colour for lamps and screens |
| `GrimeMaterials.decal(kind)` | The blended material behind `GrimeKit.decal()` |

## Props

Each builder adds its piece under `parent` at a local `pos` and returns the
node it added. Solid pieces are `StaticBody3D`s with collision. "Faces +Z"
means the front looks toward +Z before `rot_y_deg` turns it.

| Call | What you get |
| --- | --- |
| `decal(parent, kind, pos, size: Vector2, rot_y_deg, wall := false)` | A stain or tag as a blended quad (Decal nodes don't render on the web). Kinds: dirt, oil, puddle, scorch, leak, rust_streak, graffiti_1/2/3, stencil_sector, stencil_warning. Flat on the floor, or upright facing +Z with `wall`. |
| `rubbish_pile(parent, pos, radius, seed)` | Bin bags, boxes, cans and a tyre over a dirt stain, with litter around it and a low collision mound |
| `litter(parent, center, radius, count, seed)` | Flat paper scraps, one multimesh per kind, no collision |
| `shutter(width, height, rusty)` | A closed roller shutter, not added to anything. Origin at the bottom centre, faces +Z, no collision. Move it up on Y to open it. |
| `shutter_housing(parent, pos, width, rot_y_deg, height)` | The roll box above an opening (`pos` = top centre of the opening), plus side rails if `height` is given. Solid. |
| `crate(parent, pos, rot_y_deg, kind)` | "cargo" (steel box), "military", "plastic" or "cardboard" |
| `barrel(parent, pos, rot_y_deg)` | An oil drum |
| `burn_barrel(parent, pos)` | A fire barrel with a flickering glow |
| `trash_can(parent, pos, rot_y_deg, rusty)` | A metal bin |
| `pipe_run(parent, from, to, radius, material)` | A straight pipe with flanges, no collision |
| `cable_run(parent, from, to, sag, count)` | Sagging cables, no collision |
| `vent(parent, pos, rot_y_deg, fan, size)` | Louvred wall vent with a turning fan. `pos` = centre of its back on the wall. |
| `aircon_unit(parent, pos, rot_y_deg)` | Wall air-con box |
| `junction_box(parent, pos, rot_y_deg, variant)` | Electrical cabinet with a red status lamp, variant 1 or 2 |
| `neon_sign(parent, pos, text, color, rot_y_deg, flicker)` | Glowing sign that lights the wall around it. `flicker` makes it stutter. |
| `strip_light(parent, pos, rot_y_deg, flicker, color)` | Ceiling fluorescent with a downward spotlight; `pos` is the ceiling point |
| `cage_lamp(parent, pos, color)` | Hanging caged bulb with warm light; `pos` is the ceiling point |
| `security_camera(parent, pos, rot_y_deg)` | Wall camera |
| `hazard_kerb(parent, pos, length, rot_y_deg, height)` | A striped kerb along X. Solid. |
| `model(parent, asset, pos, rot_y_deg, scale, solid, variant)` | Any scan in `GrimeKit.MODEL_IDS`, with a fitted collision box when `solid` |
| `mesh_box(parent, size, pos, material)`, `solid_box(body, size, pos, material)` | Plain boxes, the second with collision |

## Plumbing, wiring and lamps

`ServiceFittings` (`scripts/world/megablock/service_fittings.gd`) has the pipes, clamps,
flanges, cable trays, fuse boxes and tube lamps of the ground floor's maintenance
tunnels, each with whatever fixes it to the building. After changing the tunnels
(`BackOfHouse`), run `tools/world/check_tunnels.gd`: it lists anything touching
nothing and any pipe that stops in mid air.

## Example

```gdscript
var street := Node3D.new()
add_child(street)
GrimeKit.rubbish_pile(street, Vector3(4, 0, -2), 1.2, 3)
GrimeKit.decal(street, "puddle", Vector3(1, 0, 1), Vector2(2.5, 1.8), 30.0)
GrimeKit.decal(street, "graffiti_1", Vector3(0, 1.4, -5.99), Vector2(2, 2), 0.0, true)
var door := GrimeKit.shutter(3.0, 2.8)
door.position = Vector3(-4, 0, -6)
street.add_child(door)
GrimeKit.shutter_housing(street, Vector3(-4, 2.8, -5.95), 3.0, 0.0, 2.8)
GrimeKit.neon_sign(street, Vector3(-4, 3.55, -5.95), "MEDIKIT", Color(0.2, 0.9, 0.6))
```

## Size budget

Small props use 512 px textures and the rest 1K, keeping the kit around
47 MB on disk. Godot only exports what's in the project, so drop any models
you don't use from `MODELS` in `tools/fetch_kit_assets.py` and delete their
folders to shrink the web build.
