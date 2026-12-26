"""Weathered 1.5K skin textures for NPCs (same treatment as the survivor's skin).
python3 npc_skins.py OUT_DIR"""
import sys, glob
import numpy as np
from PIL import Image
sys.path.insert(0, "/tmp/character-build")
import types
W = types.ModuleType("W")  # weather.py's helpers, without its survivor texture run
exec(open(__import__("os").path.join(__import__("os").path.dirname(__import__("os").path.abspath(__file__)), "weather.py")).read().split("\nD = ")[0], W.__dict__)

D = "/root/.config/blender/5.3/extensions/.user/user_default/mpfb/data/skins/"
out = sys.argv[1]
SIZE = 1536  # faces get close in conversation
warm = lambda m: (lambda a, lum, sat: np.clip(a * np.array(m, np.float32), 0, 1))
same = lambda a, lum, sat: a
SKINS = {}
for age in ("young", "middleage", "old"):
    for race in ("african", "asian", "caucasian"):
        src = glob.glob(D + f"{age}_{race}_male/*diffuse*.png")[0]
        # MakeHuman's Asian skins are near-white; warm and deepen them.
        SKINS[f"{age}_{race}"] = (src, same)
SKINS["bearded"] = (D + "jartur69_middleage_slavic_male_with_genitals_and_beard/Jartur_mid_old_Slavic_Male_with_Genitals_and_Beard_lsdif_lighter.png", warm((0.95, 0.88, 0.8)))
SKINS["old_bearded"] = (D + "jartur69_old_slavic_male_with_genitals_and_beard/Jartur_old_Slavic_Male_with_Genitals_and_beard_lsdif.png", warm((0.95, 0.88, 0.8)))
SKINS["tattooed"] = (D + "ken1138_caucasian_male_tattooed_skin/Caucasion_TatooedMale_Skin_Difuse.png", same)
SKINS["face_tattoos"] = (D + "rehmanpolanski_skin_viking_tattoos/viking_male_diffuse.png", warm((0.97, 0.92, 0.86)))
# Target face colours (sRGB); African skins are left as they come.
TONES = {"caucasian": (200, 150, 118), "asian": (178, 128, 92), "bearded": (192, 145, 112), "tattooed": (196, 148, 116), "tattoos": (180, 132, 100)}
for name, (src, recolor) in SKINS.items():
    tmp = f"/tmp/skin_{name}.png"
    W.weather(src, tmp, recolor, grime=0.22)
    im = Image.open(tmp).convert("RGB").resize((SIZE, SIZE), Image.LANCZOS)
    # Even out the tone between source skins: scale so the face's mean colour
    # hits a target (MakeHuman's Asian skins are near-white otherwise).
    target = TONES.get(name.split("_")[-1] if "_" in name and name.split("_")[-1] in TONES else name)
    if target is not None:
        a = np.asarray(im, np.float32)
        face = a[int(0.39 * SIZE):int(0.605 * SIZE), int(0.78 * SIZE):int(0.908 * SIZE)].reshape(-1, 3).mean(0)
        im = Image.fromarray(np.clip(a * (np.array(target, np.float32) / face), 0, 255).astype(np.uint8))
    im.save(f"{out}/{name}.jpg", quality=86)
    print(name)
