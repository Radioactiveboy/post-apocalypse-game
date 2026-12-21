# Furniture kit: HD furniture and brutalist fittings

`FurnitureKit` (`scripts/kit/furniture_kit.gd`) is the grime kit's partner
for interiors and set pieces: heavy grimdark furniture, cast-concrete and
welded-steel structure, barricades and cogitator screens. It has two halves:

- **Code-built pieces**, chamfered on every edge (`MeshBatch.bevel_box`) and
  batched into one mesh per piece, using the grime kit's PBR scans.
- **HD scanned furniture** from Poly Haven (CC0), placed with
  `GrimeKit.model()`: stools, chairs, a sofa, a desk, a TV, cooking pots and
  more. The list is `FurnitureKit.FURNITURE_MODELS`.

Everything works on both the desktop (Forward+) and web (Compatibility)
renderers. To see it all, open `scenes/furniture_showcase.tscn` and press
F6 (keys 1 to 5 switch cameras). `scripts/kit/furniture_showcase.gd` builds
a noodle bar, a hab room and a guarded checkpoint and doubles as a worked
example of every call.

## Conventions

Each builder adds its piece under `parent` at a local `pos` and returns the
`Node3D` it added. Pieces stand on `pos` and face +Z before `rot_y_deg`
turns them: the customer side of a counter, the screen of a terminal, the
front of a barricade. Solid pieces carry their own `StaticBody3D`. Pieces
with a light take an option to leave it out, because the web renderer only
lights each mesh with a handful of lights.

## Structure and barricades

| Call | What you get |
| --- | --- |
| `pillar(parent, pos, height, width, rot_y_deg, accent)` | Square cast-concrete column: stepped plinth, bolted steel collar, recessed channels, hazard band, stepped capital. Give `accent` an alpha to light the channels. Solid. |
| `wall_rib(parent, pos, height, depth, rot_y_deg, thickness)` | Tapering concrete fin standing out from a wall (its back on `pos`, out toward +Z). Solid. |
| `gate_arch(parent, pos, width, height, rot_y_deg, lamps)` | Massive portal frame: chamfered jambs, deep lintel with a stepped crown, hazard-edged steel liner, amber warning lamps. `width`/`height` are the clear opening. Solid. |
| `jersey_barrier(parent, pos, rot_y_deg, length, striped)` | Concrete barrier along X with a hazard band and lifting loops. Solid. |
| `plate_barricade(parent, pos, rot_y_deg, width, height, rng_seed, stencil, stencil_color)` | Welded steel plates over I-beam posts, braced from behind (-Z), sharpened rebar on top, a peep slot, and an optional sprayed `stencil` such as "TOLL 20 KIN". Solid. |
| `razor_wire(parent, from, to, radius, coils_per_metre)` | Coiled, barbed wire between two points. No collision. |
| `floodlight(parent, pos, rot_y_deg, color, tilt_deg, lit)` | Tripod site light with a shadowless spotlight toward +Z. Solid. |
| `banner(parent, pos, rot_y_deg, color, trim, width, length, emblem)` | Swallowtail cloth banner on a crossbar (`pos` = the bar), bordered in `trim`, optional emblem text. |

## Counters, kitchens and tables

| Call | What you get |
| --- | --- |
| `service_counter(parent, pos, rot_y_deg, length, accent, body_tint)` | Fluted steel counter on concrete ends, thick overhanging top on the customer side (+Z), `accent` light strip under the lip, pass shelf at the back. Solid. |
| `cooking_range(parent, pos, rot_y_deg, length, burners, hood, ceiling)` | Steel range worked from +Z: oven doors, knobs, glowing burners under cast grates, and an extractor hood with a duct up to `ceiling`. Burner centres are in the returned node's `"burners"` meta, to stand `pot_enamel_01` on. Solid. |
| `steel_table(parent, pos, rot_y_deg, size, top_tint)` | Welded table with a chamfered top, deep apron, square legs and a cross rail. Solid. |
| `round_table(parent, pos, top_color, radius)` | Café table on a cast pedestal with a rubber edge. Solid. |
| `bench(parent, pos, rot_y_deg, length)` | Cast-concrete slab on steel trestles. Solid. |

## Living quarters

| Call | What you get |
| --- | --- |
| `bunk(parent, pos, rot_y_deg, blanket, double)` | Tube-frame bunk (head toward -Z) with a spring grate, buttoned mattress, pillow and turned-back blanket. `double` stacks a second with a ladder. Solid. |
| `locker_bank(parent, pos, rot_y_deg, count, tint, first_number)` | Row of vented steel lockers with handles, hasps, numbers and a sloped top. Solid. |
| `wall_shelf(parent, pos, rot_y_deg, width, clutter, rng_seed)` | Steel shelf on welded brackets (`pos` = back of the board on the wall), filled with tins, jars and boxes. |
| `rug(parent, pos, size, rot_y_deg, color, trim)` | Bordered rug with a diamond and fringe. |
| `curtain(parent, from, to, drop, color)` | Pleated curtain hung on a wire between two points. |
| `planter(parent, pos, rot_y_deg, length, lit, rng_seed)` | Concrete trough of hydroponic greens under a magenta grow-lamp. Solid. |

## Machines, screens and lamps

| Call | What you get |
| --- | --- |
| `terminal(parent, pos, rot_y_deg, color, lines, lit)` | Chunky cogitator: pedestal, raked keyboard, deep monitor with a scanline screen showing `lines`. Solid. |
| `wall_screen(parent, pos, rot_y_deg, size, color, text, text_size)` | Framed wall screen (`pos` = centre of its back on the wall) for menus, adverts and decrees. |
| `pendant_lamp(parent, pos, drop, color, energy, light_range, kind)` | The HD enamel pendant hung `drop` below a ceiling point, with a `PracticalLight`. |
| `ceiling_fan(parent, pos, turns_per_second)` | The HD ceiling fan hung from a ceiling point, blades turning. |

## Laundry

| Call | What you get |
| --- | --- |
| `washing_machine(parent, pos, rot_y_deg, tint, running, broken, number, rng_seed)` | Coin-op front loader: enamel body, chrome porthole and drum, raked panel with dial, coin slot and lamp. `running` adds suds and turning washing; `broken` tapes an OUT OF ORDER sign on. Solid. |
| `dryer_stack(parent, pos, rot_y_deg, tint, running, number)` | Two tumble dryers stacked on one frame, big portholes, lint traps and coin boxes; the top drum glows warm when `running`. Solid. |

## Materials

`cast_concrete()`, `gunmetal()`, `steel()`, `paint(tint)`, `bright_metal()`,
`black_iron()`, `glass()`, `vinyl(color)`, `cloth(color)` (two-sided), `glow(color,
strength)` and `screen(color, strength)` (scanline phosphor, unshaded). All
cached.

## Geometry helpers on MeshBatch

`MeshBatch` gained three primitives the kit is built from, free to use
anywhere:

- `bevel_box(material, size, xform, bevel, solid)`: a box with chamfered
  edges and corners.
- `prism(material, profile, depth, xform, solid)`: a 2D outline pushed
  along Z, for wedges, kerbs, brackets and stepped concrete.
- `triangle(material, a, b, c, xform)`.

`cylinder()` also takes an optional `sides` count for smooth discs.

## HD furniture scans

Place these with `GrimeKit.model(parent, id, pos, rot_y_deg, scale, solid)`:

| Id | What it is |
| --- | --- |
| `metal_stool_01`, `metal_stool_02` | Bar stool, low workshop stool |
| `plastic_monobloc_chair_01` | White plastic garden chair |
| `SchoolChair_01` | Institutional chair |
| `sofa_02` | Battered black leather sofa |
| `metal_office_desk`, `drawer_cabinet` | Steel desk, drawer unit |
| `Television_01`, `CashRegister_01` | Old CRT set, till |
| `pot_enamel_01`, `russian_food_cans_01`, `plastic_jerrycan`, `propane_tank` | Kitchen and survival clutter |
| `hanging_industrial_lamp`, `industrial_wall_lamp`, `ceiling_fan` | Lamps and a fan (see `pendant_lamp()` and `ceiling_fan()`) |
| `portable_searchlight`, `portable_generator` | Site kit |
| `worn_metal_rack`, `metal_tool_chest`, `tool_cart` | Workshop storage |
| `standing_chalkboard_01` | A-board for a menu or notices |
| `bleach_bottle`, `multi_cleaner_5_litre`, `wicker_basket_01`, `WetFloorSign_01`, `wall_clock` | Laundrette clutter: bleach, a jug of cleaner, a washing basket, a wet floor sign, a wall clock |
| `street_rat` | A rat |

All use 512 px textures to keep the web build light (about 15 MB for the
set). `tools/fetch_kit_assets.py` re-downloads them; credits are in
`assets/kit/CREDITS.md`.
