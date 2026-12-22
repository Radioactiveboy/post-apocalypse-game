"""Paints two Morami textures: Renji Seto's lab coat (his suit's jacket gone
white, the shirt, tie and trousers left alone) and the crest stencilled on
the curfew shutters.

    python3 tools/morami/print.py    (needs bpy, for the crest in item_icons/morami.py)
"""

import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
ASSETS = os.path.join(HERE, "..", "..", "assets")
sys.path.insert(0, os.path.join(HERE, "..", "ui", "item_icons"))

# The jacket's pieces on the suit texture (0 to 1): sleeves, fronts, backs,
# lapels, collar and pocket flaps.
JACKET = [(0.21, 0.23, 0.45, 0.53), (0.235, 0.54, 0.60, 0.975), (0.595, 0.54, 0.90, 0.975), (0.24, 0.065, 0.42, 0.155),
          (0.435, 0.295, 0.56, 0.35), (0.45, 0.36, 0.515, 0.54), (0.825, 0.435, 0.90, 0.47)]


def coat() -> None:
    suit = Image.open(os.path.join(ASSETS, "characters", "wardrobe_toigo_male_suit_3.jpg")).convert("RGB")
    size = suit.width
    mask = Image.new("L", suit.size, 0)
    draw = ImageDraw.Draw(mask)
    for x0, y0, x1, y1 in JACKET:
        draw.rectangle((x0 * size, y0 * size, x1 * size, y1 * size), fill=255)
    # The weave and shading of the cloth, kept faintly in the white.
    weave = np.asarray(suit.convert("L"), np.float32)
    soft = np.asarray(suit.convert("L").filter(ImageFilter.GaussianBlur(24)), np.float32)
    shade = np.clip(226 + (weave - soft) * 0.7, 170, 246)[..., None] * np.array([0.98, 1.0, 1.0])
    white = Image.fromarray(shade.astype(np.uint8))
    Image.composite(white, suit, mask).save(os.path.join(ASSETS, "characters", "morami_coat.jpg"), quality=90)


def crest() -> None:
    import morami
    img = Image.new("RGBA", (1024, 1024), (255, 255, 255, 0))
    morami.crest(ImageDraw.Draw(img), 512, 512, 480, (255, 255, 255, 255))
    img.resize((512, 512), Image.LANCZOS).save(os.path.join(ASSETS, "signs", "morami_crest.png"))


coat()
crest()
