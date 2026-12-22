"""Draws the kanji on the Morami pharmacy's signs as white-on-clear textures,
one character under another, so the game needn't ship a Japanese font.

    python3 tools/morami/kanji.py ShipporiMincho-Bold.ttf

The font is Shippori Mincho Bold (SIL Open Font License), from
https://github.com/google/fonts/tree/main/ofl/shipporimincho
"""

import os
import sys

from PIL import Image, ImageDraw, ImageFont

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "signs")
SIZE = 256
SIGNS = {
    "yakkyoku": "薬局",  # pharmacy
    "furo": "不老",  # never ageing...
    "choju": "長寿",  # ...and long life
}

font = ImageFont.truetype(sys.argv[1], 230)
for name, text in SIGNS.items():
    img = Image.new("L", (SIZE, SIZE * len(text)), 0)
    draw = ImageDraw.Draw(img)
    for i, char in enumerate(text):
        draw.text((SIZE / 2, SIZE * (i + 0.5)), char, font=font, fill=255, anchor="mm")
    sign = Image.new("RGBA", img.size, (255, 255, 255, 0))
    sign.putalpha(img)
    sign.save(os.path.join(OUT, "morami_%s.png" % name))
