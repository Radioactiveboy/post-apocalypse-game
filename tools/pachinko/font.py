#!/usr/bin/env python3
"""Cuts Tengoku's own copy of the Japanese sign font down to the characters
scripts/pachinko/ uses. Run it again after writing new ones there. (The other
shops share DelaGothicOne-Boozer.ttf, see tools/ui/boozer_fonts.py.)

Dela Gothic One is under the SIL Open Font License; get the full .ttf from
https://github.com/google/fonts (ofl/delagothicone).

    pip install fonttools
    python3 tools/pachinko/font.py DelaGothicOne-Regular.ttf
"""

import sys
from pathlib import Path

from fontTools import subset

ROOT = Path(__file__).resolve().parents[2]


def main() -> None:
	used = {chr(c) for c in range(0x20, 0x7F)}
	for script in (ROOT / "scripts/pachinko").glob("*.gd"):
		used |= {c for c in script.read_text(encoding="utf-8") if ord(c) > 0x2E7F or c in "·×–"}
	options = subset.Options(layout_features=[], hinting=False, name_IDs=["*"])
	font = subset.load_font(sys.argv[1], options)
	missing = sorted(c for c in used if ord(c) not in font.getBestCmap())
	if missing:
		print("not in the font:", "".join(missing))
	cutter = subset.Subsetter(options)
	cutter.populate(text="".join(used))
	cutter.subset(font)
	out = ROOT / "assets/fonts/DelaGothicOne-Tengoku.ttf"
	subset.save_font(font, str(out), options)
	print(out.relative_to(ROOT), f"{out.stat().st_size / 1024:.0f} KB")


if __name__ == "__main__":
	main()
