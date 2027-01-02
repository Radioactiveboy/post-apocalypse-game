"""Scales render.py's 512 px renders down to the 256 px icons the game loads,
and lays them out on a showcase sheet.

    python3 tools/ui/item_icons/finish.py [sheet.png [item_id ...]]

With item ids, only those are finished and shown on the sheet.
"""

from __future__ import annotations

import os
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
RAW = "/tmp/item-icons-raw"
OUT = os.path.join(ROOT, "assets", "ui", "items")
FONT = os.path.join(ROOT, "assets", "fonts", "Orbitron-Variable.ttf")
ORDER = ["canned_food", "water", "medkit", "scrap", "straw_hat", "noodle_bowl", "ration_bar", "kaff_can", "draft_bottle", "shochu", "bandage_roll", "wrist_chrono", "data_slate", "brass_lighter", "kronos", "kings_dues", "cable_loom", "till_takings", "courier_parcel", "flashlight", "batteries",
         "fuse_pack", "copper_coil", "circuit_board", "soldering_iron", "pocket_vox",
         "iron_ore", "copper_ore", "silver_ore", "veyrite", "ossium", "lachrym",
         "steamed_bun", "rice_ball", "grilled_skewer", "barley_tea",
         "recycled_water", "siphoned_water", "water_jug",
         "hydrasol", "moramend", "vigoril", "numbrel", "renewal_serum", "glim",
         "heaven_plaque", "heaven_plaque_gold",
         "kings_rag", "stained_sweater", "knuckle_wraps", "patched_trousers", "scrap_pauldron", "hobnail_boots",
         "miners_helmet", "quilted_jacket", "work_gloves", "plated_trousers", "sashiko_coat", "porters_pack",
         "dagbore_jacket", "dagbore_trousers", "pit_boots", "foundry_gauntlets", "foreman_coat", "site_plate", "dagbore_pick", "tempered_pick", "pry_bar",
         "shiv", "lead_pipe", "meat_cleaver", "pipe_wrench", "nail_bat", "scaffold_pole",
         "rune_pistol", "rune_smg", "rune_shotgun", "pistol_rounds", "shotgun_shells", "rune_baton", "pipe_pistol", "slam_gun", "rattler", "final_notice", "rivets", "drax_carbine", "padded_vest", "plate_vest", "ballistic_helmet",
         "dag_bento", "mystery_rice", "overtime_can"]
NAMES = {
    "glim": "Glim",
    "heaven_plaque": "Heaven plaque",
    "heaven_plaque_gold": "Gold Heaven plaque",
    "canned_food": "Canned beans",
    "water": "Water bottle",
    "medkit": "First aid kit",
    "scrap": "Scrap metal",
    "straw_hat": "Straw hat",
    "noodle_bowl": "Synth noodles",
    "ration_bar": "Ration bar",
    "kaff_can": "Can of kaff",
    "draft_bottle": "Bottled Baseline",
    "shochu": "Foundry shochu",
    "bandage_roll": "Bandage roll",
    "wrist_chrono": "Wrist chrono",
    "data_slate": "Data-slate",
    "brass_lighter": "Brass lighter",
    "kronos": "Kronos",
    "kings_dues": "Laundrette takings",
    "cable_loom": "Armoured cable",
    "till_takings": "Stolen takings",
    "courier_parcel": "Courier's parcel",
    "hydrasol": "Hydrasol sachet",
    "moramend": "Moramend tablets",
    "vigoril": "Vigoril",
    "numbrel": "Numbrel",
    "renewal_serum": "Renewal serum",
    "flashlight": "Flashlight",
    "batteries": "Batteries",
    "fuse_pack": "Ceramic fuses",
    "copper_coil": "Copper coil",
    "circuit_board": "Circuit board",
    "soldering_iron": "Soldering iron",
    "pocket_vox": "Pocket vox",
    "iron_ore": "Iron ore",
    "copper_ore": "Copper ore",
    "silver_ore": "Silver ore",
    "veyrite": "Veyrite",
    "ossium": "Ossium",
    "lachrym": "Lachrym",
    "steamed_bun": "Steamed bun",
    "rice_ball": "Rice ball",
    "grilled_skewer": "Grilled skewer",
    "barley_tea": "Barley tea",
    "recycled_water": "Cloudy water",
    "siphoned_water": "Siphoned water",
    "water_jug": "Big water jug",
    "kings_rag": "Blood-red rag",
    "stained_sweater": "Stained sweater",
    "knuckle_wraps": "Knuckle wraps",
    "patched_trousers": "Patched trousers",
    "scrap_pauldron": "Shoulder plate",
    "hobnail_boots": "Hobnail boots",
    "miners_helmet": "Miner's helmet",
    "quilted_jacket": "Quilted jacket",
    "work_gloves": "Rigger's gloves",
    "plated_trousers": "Plated trousers",
    "sashiko_coat": "Sashiko coat",
    "porters_pack": "Porter's pack",
    "dagbore_jacket": "Dagbore work jacket",
    "dagbore_trousers": "Dagbore work trousers",
    "pit_boots": "Pit boots",
    "dagbore_pick": "Miner's pick",
    "pry_bar": "Pry bar",
    "foundry_gauntlets": "Foundry gauntlets",
    "foreman_coat": "Foreman's coat",
    "site_plate": "Warden's breastplate",
    "tempered_pick": "Tempered pick",
    "shiv": "Shiv",
    "lead_pipe": "Lead pipe",
    "meat_cleaver": "Meat cleaver",
    "pipe_wrench": "Pipe wrench",
    "nail_bat": "Nail bat",
    "scaffold_pole": "Scaffold pole",
    "rune_pistol": "T9 pistol",
    "rune_smg": "Raido machine pistol",
    "rune_shotgun": "Thurs shotgun",
    "pipe_pistol": "Pipe pistol",
    "slam_gun": "Slam gun",
    "rattler": "Rattler",
    "final_notice": "Final Notice",
    "rivets": "Rivets",
    "drax_carbine": "Drax Assayer",
    "pistol_rounds": "9 mm rounds",
    "shotgun_shells": "Shotgun shells",
    "rune_baton": "Telescopic baton",
    "padded_vest": "Padded vest",
    "plate_vest": "Plate vest",
    "ballistic_helmet": "Ballistic helmet",
    "dag_bento": "Dag-Bento",
    "mystery_rice": "Mystery rice ball",
    "overtime_can": "Overtime",
}
SIZE = 256


def font(size: int, weight: int = 700) -> ImageFont.FreeTypeFont:
    f = ImageFont.truetype(FONT, size)
    try:
        f.set_variation_by_axes([weight])
    except Exception:
        pass
    return f


def finish(item_id: str) -> Image.Image:
    img = Image.open(os.path.join(RAW, item_id + ".png")).convert("RGBA")
    img = img.resize((SIZE, SIZE), Image.LANCZOS)
    # Downscaling softens the edges; bring back a little bite.
    rgb = img.convert("RGB").filter(ImageFilter.UnsharpMask(radius=1.2, percent=45, threshold=2))
    rgb.putalpha(img.getchannel("A"))
    os.makedirs(OUT, exist_ok=True)
    rgb.save(os.path.join(OUT, item_id + ".png"))
    return rgb


def slot(icon: Image.Image, size: int) -> Image.Image:
    """An icon in a backpack slot, roughly as the game draws it."""
    s = Image.new("RGBA", (size, size), (14, 13, 11, 255))
    d = ImageDraw.Draw(s)
    d.rounded_rectangle((0, 0, size - 1, size - 1), 3, outline=(64, 58, 46, 255))
    s.alpha_composite(icon.resize((size - 4, size - 4), Image.LANCZOS), (2, 2))
    return s


def sheet(icons: dict, path: str) -> None:
    order = [item_id for item_id in ORDER if item_id in icons]
    cell, pad = 300, 36
    w = pad * 2 + cell * len(order)
    h = 520
    img = Image.new("RGBA", (w, h), (17, 15, 12, 255))
    d = ImageDraw.Draw(img)
    # Warm haze behind each icon.
    glow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    for i in range(len(order)):
        cx = pad + cell * i + cell // 2
        gd.ellipse((cx - 120, 70, cx + 120, 300), fill=(120, 80, 30, 60))
    img.alpha_composite(glow.filter(ImageFilter.GaussianBlur(40)))
    d.text((pad, 22), "ITEMS", font=font(26, 800), fill=(214, 170, 92))
    for i, item_id in enumerate(order):
        x = pad + cell * i + (cell - SIZE) // 2
        img.alpha_composite(icons[item_id], (x, 64))
        name = NAMES[item_id]
        f = font(17, 700)
        tw = d.textlength(name, font=f)
        d.text((pad + cell * i + (cell - tw) / 2, 336), name, font=f, fill=(226, 218, 200))
        # The same icon at backpack size, 60 px, and in a 2x-density slot.
        small = slot(icons[item_id], 60)
        big = slot(icons[item_id], 120)
        img.alpha_composite(small, (pad + cell * i + cell // 2 - 100, 400))
        img.alpha_composite(big, (pad + cell * i + cell // 2 - 26, 370))
    img.convert("RGB").save(path)


if __name__ == "__main__":
    # Only items that have been rendered: render.py can do a few at a time.
    wanted = sys.argv[2:] or ORDER
    icons = {item_id: finish(item_id) for item_id in wanted if os.path.exists(os.path.join(RAW, item_id + ".png"))}
    if len(sys.argv) > 1:
        sheet(icons, sys.argv[1])
