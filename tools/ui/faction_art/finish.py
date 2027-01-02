"""Sets render.py's emblem renders on their card backdrops, the square faction
artwork the Relations page loads, and lays them out on a showcase sheet.

    python3 tools/ui/faction_art/finish.py [sheet.png]
"""

from __future__ import annotations

import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
RAW = "/tmp/faction-art-raw"
OUT = os.path.join(ROOT, "assets", "ui", "factions")
FONT = os.path.join(ROOT, "assets", "fonts", "Orbitron-Variable.ttf")
ORDER = ["heights_dwellers", "kronos_kings", "jakobs_boyz", "local_thugs", "dagbore_industries", "morami_corporation", "drax"]
NAMES = {
    "heights_dwellers": "Happy Heights Dwellers",
    "kronos_kings": "Kronos Kings",
    "jakobs_boyz": "Jakob's Boyz",
    "local_thugs": "Local Thugs",
    "dagbore_industries": "Dagbore Industries",
    "morami_corporation": "Morami Corporation",
    "drax": "Drax Industries",
}
## The light behind each emblem: the sign's sodium lamp, the Kings' amber
## Kronos glow, the Boyz' green paint, the thugs' red alley lamp, Dagbore's foundry fire,
## Morami's jade and Drax's gas.
GLOW = {
    "heights_dwellers": (150, 120, 70),
    "kronos_kings": (190, 110, 30),
    "jakobs_boyz": (36, 130, 96),
    "local_thugs": (150, 30, 24),
    "dagbore_industries": (160, 80, 30),
    "morami_corporation": (40, 140, 110),
    "drax": (110, 140, 20),
}
SIZE = 512


def font(size: int, weight: int = 700) -> ImageFont.FreeTypeFont:
    f = ImageFont.truetype(FONT, size)
    try:
        f.set_variation_by_axes([weight])
    except Exception:
        pass
    return f


def backdrop(faction_id: str) -> Image.Image:
    """Grimy dark wall with a soft pool of coloured light in the middle."""
    rng = np.random.default_rng(len(faction_id))
    y, x = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32) / SIZE - 0.5
    r = np.sqrt(x * x + (y + 0.04) ** 2)
    pool = np.clip(1.0 - r / 0.62, 0, 1) ** 1.8
    small = rng.random((SIZE // 16, SIZE // 16)).astype(np.float32)
    grime = np.asarray(Image.fromarray((small * 255).astype(np.uint8)).resize((SIZE, SIZE), Image.BICUBIC), np.float32) / 255
    grain = rng.random((SIZE, SIZE)).astype(np.float32)
    base = np.array((14, 13, 11), np.float32)
    glow = np.array(GLOW[faction_id], np.float32)
    rgb = base + glow[None, None, :] * (pool * 0.8)[..., None]
    rgb *= (0.8 + grime * 0.3 + grain * 0.06)[..., None]
    vignette = np.clip(1.0 - (r / 0.75) ** 2.5, 0.25, 1)
    rgb *= vignette[..., None]
    return Image.fromarray(rgb.clip(0, 255).astype(np.uint8), "RGB").convert("RGBA")


def finish(faction_id: str) -> Image.Image:
    art = Image.open(os.path.join(RAW, faction_id + ".png")).convert("RGBA")
    inner = int(SIZE * 0.86)
    art = art.resize((inner, inner), Image.LANCZOS)
    rgb = art.convert("RGB").filter(ImageFilter.UnsharpMask(radius=1.2, percent=40, threshold=2))
    rgb.putalpha(art.getchannel("A"))
    card = backdrop(faction_id)
    # A soft contact shadow so the emblem sits on the wall.
    shadow = Image.new("RGBA", card.size, (0, 0, 0, 0))
    mask = rgb.getchannel("A").point(lambda a: int(a * 0.75))
    shadow.paste((0, 0, 0, 255), ((SIZE - inner) // 2 + 6, (SIZE - inner) // 2 + 12), mask)
    card.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(14)))
    card.alpha_composite(rgb, ((SIZE - inner) // 2, (SIZE - inner) // 2))
    os.makedirs(OUT, exist_ok=True)
    out = card.convert("RGB")
    out.save(os.path.join(OUT, faction_id + ".png"))
    return out


def sheet(cards: dict, path: str) -> None:
    pad, cell = 36, 420
    w = pad * 2 + cell * len(ORDER)
    img = Image.new("RGB", (w, 560), (17, 15, 12))
    d = ImageDraw.Draw(img)
    d.text((pad, 22), "FACTIONS", font=font(26, 800), fill=(214, 170, 92))
    for i, faction_id in enumerate(cards):
        x = pad + cell * i + (cell - 380) // 2
        img.paste(cards[faction_id].resize((380, 380), Image.LANCZOS), (x, 70))
        f = font(19, 700)
        name = NAMES[faction_id]
        d.text((pad + cell * i + (cell - d.textlength(name, font=f)) / 2, 474), name, font=f, fill=(226, 218, 200))
    img.save(path)


if __name__ == "__main__":
    # Only what's been rendered, so one can be redone on its own.
    cards = {faction_id: finish(faction_id) for faction_id in ORDER if os.path.exists(os.path.join(RAW, faction_id + ".png"))}
    if len(sys.argv) > 1:
        sheet(cards, sys.argv[1])
