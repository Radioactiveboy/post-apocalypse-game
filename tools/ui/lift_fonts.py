#!/usr/bin/env python3
"""Cuts the lift hall's Japanese fonts down to the characters scripts/lifts
uses, so writing something new there never touches the shop signs' fonts
(tools/ui/boozer_fonts.py). Run it again after writing new Japanese in
scripts/lifts.

Dela Gothic One, Yuji Boku and DotGothic16 are under the SIL Open Font
License; get the full .ttf files from https://github.com/google/fonts
(ofl/delagothicone, ofl/yujiboku and ofl/dotgothic16).

    pip install fonttools
    python3 tools/ui/lift_fonts.py DelaGothicOne-Regular.ttf YujiBoku-Regular.ttf DotGothic16-Regular.ttf
"""

import sys
from pathlib import Path

from fontTools import subset

ROOT = Path(__file__).resolve().parents[2]
LATIN = {chr(c) for c in range(0x20, 0x7F)}


def main() -> None:
	used = set(LATIN)
	for script in [*(ROOT / "scripts/lifts").glob("*.gd"), ROOT / "scripts/story/lift_power.gd", ROOT / "scripts/world/floor_four/motor_room.gd"]:
		used |= {c for c in script.read_text(encoding="utf-8") if ord(c) > 0x2E7F}
	for source in map(Path, sys.argv[1:]):
		options = subset.Options(layout_features=[], hinting=False, name_IDs=["*"])
		font = subset.load_font(str(source), options)
		missing = sorted(c for c in used if ord(c) not in font.getBestCmap())
		if missing:
			print("not in", source.name, "".join(missing))
		cutter = subset.Subsetter(options)
		cutter.populate(text="".join(used))
		cutter.subset(font)
		out = ROOT / "assets/fonts" / f"{source.stem.split('-')[0]}-Lift.ttf"
		subset.save_font(font, str(out), options)
		print(out.relative_to(ROOT), f"{out.stat().st_size / 1024:.0f} KB")


if __name__ == "__main__":
	main()
