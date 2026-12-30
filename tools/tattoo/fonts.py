#!/usr/bin/env python3
"""Cuts the Sumi-ba's own copies of the two Japanese fonts down to the
characters scripts/tattoo/ uses, the way tools/ui/boozer_fonts.py does for the
shared ones. Run it again after writing new Japanese in there.

    pip install fonttools
    python3 tools/tattoo/fonts.py DelaGothicOne-Regular.ttf YujiBoku-Regular.ttf
"""

import sys
from pathlib import Path

from fontTools import subset

ROOT = Path(__file__).resolve().parents[2]


def main() -> None:
	used = {chr(c) for c in range(0x20, 0x7F)}
	for script in (ROOT / "scripts/tattoo").glob("*.gd"):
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
		out = ROOT / "assets/fonts" / f"{source.stem.split('-')[0]}-SumiBa.ttf"
		subset.save_font(font, str(out), options)
		print(out.relative_to(ROOT), f"{out.stat().st_size / 1024:.0f} KB")


if __name__ == "__main__":
	main()
