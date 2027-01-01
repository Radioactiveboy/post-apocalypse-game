#!/usr/bin/env python3
"""Download the CC0 Poly Haven textures and models used by the grime kit.

Run from the repository root:  python3 tools/fetch_kit_assets.py
Files land in assets/kit/textures/<id>/ and assets/kit/models/<id>/.
Everything here is CC0 (https://polyhaven.com/license), so no credit is
required, but assets/kit/CREDITS.md lists the sources anyway.
Already-downloaded files are skipped, so it is safe to re-run.
"""
import json
import os
import sys
import urllib.request

RES = "1k"
API = "https://api.polyhaven.com/files/"
ROOT = os.path.join("assets", "kit")

# Surface textures: id -> maps to fetch (Poly Haven map names).
TEXTURES = [
	"concrete_wall_006",        # stained wall concrete
	"concrete_floor_worn_001",  # worn floor slab
	"dirty_concrete",           # muddy outdoor concrete
	"metal_plate",              # chequer floor plate
	"rusty_metal_02",           # heavy rust
	"green_metal_rust",         # painted panels, rusting through
	"rusty_metal_shutter",      # roller shutter slats
	"painted_metal_shutter",    # cleaner roller shutter
	"metal_grate_rusty",        # floor and vent grating
	"container_side",           # corrugated cargo container
	"plywood",                  # sheet timber (KingsBoards)
]
# Shrunk like the small props: it's only ever seen on planks.
SMALL_TEXTURES = {"plywood"}
TEXTURE_MAPS = {"Diffuse": "diff", "nor_gl": "nor_gl", "arm": "arm"}

MODELS = [
	"metal_trash_can",
	"trashbag",
	"cardboard_box_01",
	"old_tyre",
	"can_rusted",
	"barrel_03",
	"barrel_stove",
	"plastic_crate_03",
	"old_military_crate",
	"utility_box_01",
	"utility_box_02",
	"exterior_aircon_unit",
	"security_camera_01",
	"security_light",
	"mounted_fluorescent_lights",
	"caged_hanging_light",
	"steel_frame_shelves_01",
	"concrete_road_barrier_02",
	"water_manhole_cover",
	"rusted_wheel_rim_01",
	"spray_paint_bottles_02",
	# Furniture and fittings for FurnitureKit (interiors, the noodle bar).
	"metal_stool_01",
	"metal_stool_02",
	"plastic_monobloc_chair_01",
	"SchoolChair_01",
	"sofa_02",
	"metal_office_desk",
	"Television_01",
	"CashRegister_01",
	"pot_enamel_01",
	"russian_food_cans_01",
	"plastic_jerrycan",
	"propane_tank",
	"hanging_industrial_lamp",
	"industrial_wall_lamp",
	"portable_searchlight",
	"worn_metal_rack",
	"metal_tool_chest",
	"drawer_cabinet",
	"standing_chalkboard_01",
	"street_rat",
	"portable_generator",
	"ceiling_fan",
	"tool_cart",
	# The Floor 1 laundrette (Laundrette).
	"bleach_bottle",
	"multi_cleaner_5_litre",
	"wicker_basket_01",
	"WetFloorSign_01",
	"wall_clock",
	# The Residents' Association (scripts/residents/).
	"vintage_electric_kettle",
	"desk_lamp_arm_01",
	"binder_notebook",
	"chinese_tea_table",
	"painted_wooden_cabinet",
	"painted_wooden_bench",
	"korean_fire_extinguisher_01",
	"hanging_picture_frame_01",
	"potted_plant_04",
	"modified_thermos",
	"wooden_bookshelf_worn",
	"Megaphone_01",
	# The tattoo room (SumiBa).
	"chinese_cabinet",
	"chinese_stool",
	"wooden_lantern_01",
	"ceramic_vase_01",
	# Ration Depot 7 (RationDepot).
	"wooden_crate_01",
	"wooden_stool_01",
	"wooden_bucket_01",
	"wooden_ladder_02",
	"wooden_bowl_02",
	"vintage_suitcase",
	"hand_truck",
	"long_life_food",
	"sweet_potato",
	"concrete_cat_statue",
	# Kasuga the tailor's (KasugaTailor).
	"chinese_screen_panels",
	"small_wooden_table_01",
	"wooden_bucket_02",
	"folding_wooden_stool",
	"ornate_mirror_01",
	"vintage_wooden_drawer_01",
]

# Every furniture piece above uses 512 px maps too: rooms are small and the
# player is close, but the web build has to stay light.
FURNITURE = set(MODELS[MODELS.index("metal_stool_01"):])

# Small props don't need 1K maps; their textures are shrunk to keep the web
# build light.
SMALL_PROPS = {
	"can_rusted", "spray_paint_bottles_02", "security_camera_01", "security_light",
	"caged_hanging_light", "rusted_wheel_rim_01", "water_manhole_cover", "trashbag",
	"old_tyre", "mounted_fluorescent_lights", "barrel_03", "cardboard_box_01",
	"exterior_aircon_unit",
}
SMALL_SIZE = 512

HEADERS = {"User-Agent": "godot-asset-fetch/1.0"}


def get(url: str) -> bytes:
	req = urllib.request.Request(url, headers=HEADERS)
	with urllib.request.urlopen(req, timeout=120) as resp:
		return resp.read()


def save(url: str, path: str) -> None:
	if os.path.exists(path):
		return
	os.makedirs(os.path.dirname(path), exist_ok=True)
	data = get(url)
	with open(path, "wb") as f:
		f.write(data)
	print(f"  {path} ({len(data) // 1024} KB)")


def fetch_texture(asset: str) -> None:
	files = json.loads(get(API + asset))
	for key, short in TEXTURE_MAPS.items():
		url = files[key][RES]["jpg"]["url"]
		path = os.path.join(ROOT, "textures", asset, f"{asset}_{short}.jpg")
		save(url, path)
		if asset in SMALL_TEXTURES:
			shrink(path)


def fetch_model(asset: str) -> None:
	files = json.loads(get(API + asset))
	gltf = files["gltf"][RES]["gltf"]
	folder = os.path.join(ROOT, "models", asset)
	save(gltf["url"], os.path.join(folder, f"{asset}.gltf"))
	for rel, info in gltf["include"].items():
		path = os.path.join(folder, rel)
		save(info["url"], path)
		if (asset in SMALL_PROPS or asset in FURNITURE) and path.endswith(".jpg"):
			shrink(path)


def shrink(path: str) -> None:
	from PIL import Image  # pip install pillow
	with Image.open(path) as image:
		if max(image.size) <= SMALL_SIZE:
			return
		image = image.resize((SMALL_SIZE, SMALL_SIZE), Image.LANCZOS)
		image.save(path, quality=90)


def main() -> int:
	for asset in TEXTURES:
		print(asset)
		fetch_texture(asset)
	for asset in MODELS:
		print(asset)
		fetch_model(asset)
	return 0


if __name__ == "__main__":
	sys.exit(main())
