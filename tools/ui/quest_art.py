"""Crops the quest cards' pictures (assets/ui/quests) out of in-game
screenshots: 960 x 300, graded to sit under the character menu's brass.

    python3 tools/ui/quest_art.py /mnt/project-files

Each is (screenshot, left, top, width as fractions of it): the height follows.
For a new quest, take any picture of the place with no HUD in the crop, and
nothing in it the quest hasn't told you about when it starts.
"""
import sys
from pathlib import Path

from PIL import Image, ImageEnhance, ImageFilter

SIZE = (960, 300)
SHOTS = {
    "get_home": ("screenshots/floor-two/f2_across_shaft.png", 0.05, 0.36, 0.95),
    "kings_cut": ("laundrette/02-inside.jpg", 0.0, 0.36, 1.0),
    "kings_trial": ("screenshots/kings-stair-gym/gym_dais.jpg", 0.0, 0.25, 1.0),
    "bad_wiring": ("sleep-pods/4-pods.png", 0.0, 0.2, 1.0),
    "shaft_seven": ("dagbore-shift/5-rockfall.jpg", 0.0, 0.3, 1.0),
    "number_two_ladle": ("dagbore-foundry/pour.jpg", 0.3, 0.2, 0.7),
    "out_of_order": ("screenshots/baseline-boozer/toilets-hole.png", 0.0, 0.28, 1.0),
    "motor_room": ("lift-control/winding-machine.jpg", 0.0, 0.25, 1.0),
    "every_floor": ("lift-hall/lift-hall.png", 0.0, 0.22, 1.0),
    "who_signed": ("lift-hall/cargo-lift.png", 0.0, 0.2, 1.0),
    "night_shift": ("floor-4/floor-4-rework.png", 0.003, 0.37, 0.327),
    "three_knocks": ("floor-one-tunnels/shots/shrine.jpg", 0.12, 0.32, 0.88),
    "do_not_feed": ("floor-one-tunnels/shots/tile.jpg", 0.0, 0.2, 1.0),
    "the_whistle": ("floor-one-tunnels/shots/drip2.jpg", 0.0, 0.38, 1.0),
    "nobody_on_shift": ("floor-one-tunnels/shots/boiler.jpg", 0.0, 0.2, 1.0),
    "below_baseline": ("underhive/02_main_flooded.jpg", 0.0, 0.25, 1.0),
}


def main() -> None:
    source = Path(sys.argv[1])
    out = Path(__file__).resolve().parents[2] / "assets/ui/quests"
    for quest, (shot, left, top, wide) in SHOTS.items():
        image = Image.open(source / shot).convert("RGB")
        x, y, w = left * image.width, top * image.height, wide * image.width
        image = image.crop((int(x), int(y), int(x + w), int(y + w * SIZE[1] / SIZE[0]))).resize(SIZE, Image.LANCZOS)
        # Dark places read as black at this size: lift them to about the same.
        grey = image.convert("L").resize((1, 1), Image.BOX).getpixel((0, 0))
        image = ImageEnhance.Brightness(image).enhance(min(max(62.0 / max(grey, 1), 0.8), 2.2))
        image = ImageEnhance.Contrast(image).enhance(1.08).filter(ImageFilter.UnsharpMask(2, 60, 2))
        image.save(out / f"{quest}.jpg", quality=86)


main()
