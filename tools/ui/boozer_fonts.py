#!/usr/bin/env python3
"""Cuts the Japanese fonts for the Baseline Boozer's, Arata Denki's and Ozzo's
signs down to the characters scripts/boozer/, scripts/electrics/ and noodle_stall.gd actually use (a full one is 2 to 8 MB, too much
for the web build). Run it again after writing new Japanese there.

Dela Gothic One and Yuji Boku are under the SIL Open Font License; get the
full .ttf files from https://github.com/google/fonts (ofl/delagothicone and
ofl/yujiboku).

    pip install fonttools
    python3 tools/ui/boozer_fonts.py DelaGothicOne-Regular.ttf YujiBoku-Regular.ttf
"""

import sys
from pathlib import Path

from fontTools import subset

ROOT = Path(__file__).resolve().parents[2]
LATIN = {chr(c) for c in range(0x20, 0x7F)}


def main() -> None:
	used = set(LATIN)
	for script in [*(ROOT / "scripts/boozer").glob("*.gd"), *(ROOT / "scripts/electrics").glob("*.gd")]:
		used |= {c for c in script.read_text(encoding="utf-8") if ord(c) > 0x2E7F}
	stall = ROOT / "scripts/world/megablock/noodle_stall.gd"
	used |= {c for c in stall.read_text(encoding="utf-8") if ord(c) > 0x2E7F}
	for source in map(Path, sys.argv[1:]):
		options = subset.Options(layout_features=[], hinting=False, name_IDs=["*"])
		font = subset.load_font(str(source), options)
		missing = sorted(c for c in used if ord(c) not in font.getBestCmap())
		if missing:
			print("not in", source.name, "".join(missing))
		cutter = subset.Subsetter(options)
		cutter.populate(text="".join(used))
		cutter.subset(font)
		out = ROOT / "assets/fonts" / f"{source.stem.split('_')[-1].split('-')[0]}-Boozer.ttf"
		subset.save_font(font, str(out), options)
		print(out.relative_to(ROOT), f"{out.stat().st_size / 1024:.0f} KB")


if __name__ == "__main__":
	main()
