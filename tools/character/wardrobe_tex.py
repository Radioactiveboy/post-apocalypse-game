"""Weathers one clothing texture for wardrobe.py (runs under plain python3:
PIL inside Blender's process crashes). Prints "alpha" if the result keeps
see-through parts.
python3 wardrobe_tex.py SRC DST_WITHOUT_EXTENSION TONE_JSON GRIME RAMP SLOT"""
import os, sys, json, types
import numpy as np
from PIL import Image
W = types.ModuleType("W")
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "weather.py")).read().split("\nD = ")[0], W.__dict__)
src, dst, tone, grime, ramp, slot = sys.argv[1:7]
tone = json.loads(tone)
tmp = dst + ".tmp.png"
im = Image.open(src)
# Small pieces get half-size textures; they never fill much of the screen.
size = 1024 if slot in ("top", "full", "legs", "cutout") else 768 if slot == "hair" else 512
im.thumbnail((size, size), Image.LANCZOS)
im.save(tmp)
W.weather(tmp, tmp, W.tone(tone, 1.1, 0.35) if tone else (lambda a, lum, sat: a), grime=float(grime), ramp=float(ramp))
im = Image.open(tmp)
os.remove(tmp)
# Only hair-like items (beards) cut out; other alpha is unused texture space.
alpha = slot in ("beard", "hair", "cutout") and im.mode == "RGBA" and np.asarray(im.getchannel("A")).min() < 200
if alpha:
    im.save(dst + ".png")
else:
    im.convert("RGB").save(dst + ".jpg", quality=85)
print("alpha" if alpha else "opaque")
