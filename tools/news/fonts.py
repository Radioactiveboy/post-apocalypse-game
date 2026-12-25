#!/usr/bin/env python3
"""Cuts the Kawaraban's fonts (scripts/news) down to the characters it uses.
Run it again after writing new Japanese in scripts/news/.

All under the SIL Open Font License, from https://github.com/google/fonts:
ofl/shipporiminchob1 (ExtraBold), ofl/yujiboku, ofl/oldstandardtt (Regular,
Bold, Italic) and ofl/unifrakturmaguntia.

    pip install fonttools
    python3 tools/news/fonts.py <folder with the full .ttf files in>
"""

import sys
from pathlib import Path

from fontTools import subset

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/news/fonts"
LATIN = {chr(c) for c in range(0x20, 0x7F)} | set("·£°—–‘’“”…№")
# Source (end of its file name): [written as, with the Japanese?]
FONTS = {
	"ShipporiMinchoB1-ExtraBold.ttf": ("ShipporiMincho-News.ttf", True),
	"YujiBoku-Regular.ttf": ("YujiBoku-News.ttf", True),
	"OldStandard-Regular.ttf": ("OldStandard-Regular.ttf", False),
	"OldStandard-Bold.ttf": ("OldStandard-Bold.ttf", False),
	"OldStandard-Italic.ttf": ("OldStandard-Italic.ttf", False),
	"UnifrakturMaguntia-Book.ttf": ("UnifrakturMaguntia.ttf", False),
}


def main() -> None:
	japanese: set[str] = set()
	for script in (ROOT / "scripts/news").rglob("*.gd"):
		japanese |= {c for c in script.read_text(encoding="utf-8") if ord(c) > 0x2E7F}
	OUT.mkdir(parents=True, exist_ok=True)
	for source in sorted(Path(sys.argv[1]).glob("*.ttf")):
		for name, (written, has_japanese) in FONTS.items():
			if not source.name.endswith(name):
				continue
			used = LATIN | (japanese if has_japanese else set())
			options = subset.Options(layout_features=["kern"], hinting=False, name_IDs=["*"])
			font = subset.load_font(str(source), options)
			missing = sorted(c for c in used if ord(c) > 0x2E7F and ord(c) not in font.getBestCmap())
			if missing:
				print("not in", source.name, "".join(missing))
			cutter = subset.Subsetter(options)
			cutter.populate(text="".join(used))
			cutter.subset(font)
			subset.save_font(font, str(OUT / written), options)
			print(written, f"{(OUT / written).stat().st_size / 1024:.0f} KB")


if __name__ == "__main__":
	main()
