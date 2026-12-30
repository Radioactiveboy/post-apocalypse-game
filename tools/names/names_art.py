#!/usr/bin/env python3
"""Makes the Hall of Names' pictures (scripts/names) and cuts its fonts.

    pip install fonttools numpy pillow
    python3 tools/names/names_art.py YujiBoku-Regular.ttf ShipporiMincho-Bold.ttf DotGothic16-Regular.ttf DelaGothicOne-Regular.ttf

Writes into assets/names:
  faces.png   a sheet of COLS x ROWS screens, one for each drawer: a face out
              of tools/names/photos (portraits.gd takes them) over a name
  tags.png    the same names on the wooden tags that were there before
  tablets.png four black lacquer memorial tablets, side by side
  slips.png   eight paper strips with a few words brushed on, side by side
and the brush, dot and block fonts in assets/fonts (*-Names.ttf) with only the
characters the scripts in scripts/names use. Run it again after writing new
Japanese there. The brush has no English worth reading, so that's in the
second font. All are under the SIL Open Font License, from
https://github.com/google/fonts (ofl/yujiboku, shipporimincho, dotgothic16
and delagothicone).
"""

import sys
from pathlib import Path

import numpy as np
from fontTools import subset
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/names"
RNG = np.random.default_rng(4141)

COLS, ROWS = 10, 4
TAG = (96, 240)
SCREEN = (128, 176)
KANJI = [
	"田中正一", "佐藤ハナ", "鈴木健", "高橋清", "伊藤ミツ", "渡辺弘", "山本千代", "中村勇", "小林トメ", "加藤実",
	"吉田誠", "山田菊", "佐々木茂", "松本進", "井上キヨ", "木村博", "林光男", "清水春", "山崎守", "森フミ",
	"池田勝", "橋本静", "石川豊", "小川ヨシ", "岡田昇", "長谷川武",
]
LATIN = [
	"A. HOLLAND", "J. MARCHETTI", "R. OKORO", "T. VOSS", "B. LINDQVIST", "K. ADEYEMI", "P. GRELL",
	"S. NOVAK", "M. FARROW", "D. BRANNICK", "T. QUILL", "E. SALLOW",
]
TABLETS = ["忘れない", "安らかに", "名を残す", "無名の人"]
SLIPS = ["忘れない", "安らかに", "また会う日", "名を呼ぶ", "ありがとう", "おかえり", "お疲れ様", "帰り道"]


def smooth(h: int, w: int, cells: tuple[int, int]) -> np.ndarray:
	"""Noise 0..1 with this many lumps down and across."""
	small = Image.fromarray((RNG.random((cells[0] + 1, cells[1] + 1)) * 255).astype(np.uint8))
	return np.asarray(small.resize((w, h), Image.BICUBIC), dtype=np.float32) / 255


def wood(w: int, h: int, tone: tuple[int, int, int], grain: int, across: bool = False) -> Image.Image:
	"""A board with its grain running down it, or `across`."""
	if across:
		return wood(h, w, tone, grain).transpose(Image.ROTATE_90)
	level = 0.8 + 0.22 * (smooth(h, w, (3, grain)) - 0.5) + 0.16 * (smooth(h, w, (5, grain * 3)) - 0.5)
	level += 0.3 * (smooth(h, w, (4, 3)) - 0.5)
	return Image.fromarray(np.clip(np.asarray(tone, dtype=np.float32) * level[..., None], 0, 255).astype(np.uint8))


def brush(size: tuple[int, int], words: str, font: ImageFont.FreeTypeFont, step: float, dry: float) -> Image.Image:
	"""A mask of `words` written downward from the middle of the top."""
	mask = Image.new("L", size, 0)
	draw = ImageDraw.Draw(mask)
	top = (size[1] - step * (len(words) - 1)) / 2
	for i, char in enumerate(words):
		draw.text((size[0] / 2 + RNG.normal(0, size[0] * 0.012), top + i * step), char, font=font, fill=255, anchor="mm")
	return dried(mask, dry)


def dried(mask: Image.Image, dry: float) -> Image.Image:
	"""Ink that ran thin in places."""
	w, h = mask.size
	thin = 1 - dry * np.clip(smooth(h, w, (max(h // 14, 2), max(w // 5, 2))) * 1.6 - 0.6, 0, 1)
	return Image.fromarray((np.asarray(mask, dtype=np.float32) * thin).astype(np.uint8))


def tags(face: str, latin: str) -> Image.Image:
	sheet = Image.new("RGB", (COLS * TAG[0], ROWS * TAG[1]))
	names = KANJI + LATIN + ["", ""]
	assert len(names) == COLS * ROWS
	for i, name in enumerate(names):
		shade, warmth = RNG.uniform(0.8, 1.06), RNG.uniform(0.92, 1.08)
		tone = (int(204 * shade), int(164 * shade), int(114 * shade * warmth))
		tag = wood(*TAG, tone, 9)
		if i < len(KANJI):
			step = min(44, 176 / len(name))
			tag.paste((26, 18, 14), (0, 14), brush((TAG[0], TAG[1] - 14), name, ImageFont.truetype(face, int(step * 1.08)), step, 0.55))
		elif name:
			font = ImageFont.truetype(latin, 40)
			across = Image.new("L", (TAG[1] - 40, TAG[0]), 0)
			while font.getlength(name) > across.width - 6:
				font = ImageFont.truetype(latin, font.size - 1)
			ImageDraw.Draw(across).text((across.width / 2, across.height / 2), name, font=font, fill=255, anchor="mm")
			tag.paste((26, 18, 14), (-6, 26), dried(across, 0.5).transpose(Image.ROTATE_270))
		draw = ImageDraw.Draw(tag)
		if name:
			# The hall's seal, pressed on crooked.
			x, y = 66 + RNG.integers(-3, 4), 212 + RNG.integers(-4, 4)
			draw.rectangle((x - 9, y - 9, x + 9, y + 9), outline=(150, 34, 24), width=3)
			draw.line((x - 5, y, x + 5, y), fill=(150, 34, 24), width=3)
			draw.line((x, y - 5, x, y + 5), fill=(150, 34, 24), width=2)
		draw.ellipse((41, 9, 55, 23), fill=(20, 12, 8))
		draw.rectangle((0, 0, TAG[0] - 1, TAG[1] - 1), outline=(74, 50, 30), width=2)
		sheet.paste(tag, ((i % COLS) * TAG[0], (i // COLS) * TAG[1]))
	return sheet


def faces(dots: str) -> Image.Image:
	"""Brightness only: HallKit's shader gives each drawer its colour."""
	w, h = SCREEN
	sheet = Image.new("L", (COLS * w, ROWS * h))
	names = KANJI + LATIN
	for i in range(COLS * ROWS):
		screen = Image.new("L", SCREEN, 6)
		draw = ImageDraw.Draw(screen)
		if i < len(names):
			photo = Image.open(ROOT / f"tools/names/photos/{i:02d}.jpg").convert("L")
			photo = photo.crop((8, 24, 248, 282)).resize((w, h - 38), Image.LANCZOS)
			level = np.asarray(photo, dtype=np.float32) / 255
			low, high = np.percentile(level, (4, 99.3))
			level = np.clip((level - low) / (high - low), 0, 1) ** 0.8
			# What a cheap recorder does: lines torn sideways, and grain.
			for _ in range(RNG.integers(1, 5)):
				y, deep = RNG.integers(0, h - 50), RNG.integers(2, 8)
				level[y:y + deep] = np.roll(level[y:y + deep], RNG.integers(-14, 15), axis=1)
			level = np.clip(level * 0.94 + RNG.normal(0, 0.03, level.shape) + 0.03, 0, 1)
			screen.paste(Image.fromarray((level * 255).astype(np.uint8)), (0, 0))
			words, size = names[i], 32 if i < len(KANJI) else 24
			font = ImageFont.truetype(dots, size)
			while font.getlength(words) > w - 8:
				size -= 1
				font = ImageFont.truetype(dots, size)
			draw.rectangle((0, h - 38, w, h - 37), fill=200)
			draw.text((w / 2, h - 18), words, font=font, fill=255, anchor="mm")
		elif i == len(names):
			level = RNG.random((h // 2, w // 2)) ** 3
			screen.paste(Image.fromarray((level * 150).astype(np.uint8)).resize(SCREEN, Image.NEAREST), (0, 0))
			draw.rectangle((0, h // 2 - 26, w, h // 2 + 26), fill=10)
			draw.text((w / 2, h / 2), "通信不能", font=ImageFont.truetype(dots, 30), fill=255, anchor="mm")
		else:
			draw.text((w / 2, h / 2), "空き", font=ImageFont.truetype(dots, 40), fill=190, anchor="mm")
		sheet.paste(screen, ((i % COLS) * w, (i // COLS) * h))
	return sheet


def tablets(face: str, _latin: str) -> Image.Image:
	w, h = 128, 320
	sheet = Image.new("RGB", (w * len(TABLETS), h), (13, 10, 10))
	font = ImageFont.truetype(face, 56)
	for i, words in enumerate(TABLETS):
		one = Image.new("RGB", (w, h), (13, 10, 10))
		one.paste((214, 164, 72), (0, 0), brush((w, h), words, font, 62, 0.35))
		ImageDraw.Draw(one).rectangle((7, 7, w - 8, h - 8), outline=(168, 120, 46), width=3)
		sheet.paste(one, (i * w, 0))
	return sheet


def slips(face: str, _latin: str) -> Image.Image:
	w, h = 64, 256
	sheet = Image.new("RGB", (w * len(SLIPS), h))
	for i, words in enumerate(SLIPS):
		level = 0.9 + 0.16 * (smooth(h, w, (9, 3)) - 0.5)
		paper = Image.fromarray((np.asarray((226, 215, 190)) * level[..., None]).astype(np.uint8))
		step = min(46, 210 / len(words))
		paper.paste((30, 22, 20), (0, 0), brush((w, h), words, ImageFont.truetype(face, int(step)), step, 0.5))
		sheet.paste(paper, (i * w, 0))
	return sheet


def cut_font(face: str, name: str) -> None:
	used = {chr(c) for c in range(0x20, 0x7F)}
	for script in (ROOT / "scripts/names").glob("*.gd"):
		used |= {c for c in script.read_text(encoding="utf-8") if ord(c) > 0x2E7F}
	options = subset.Options(layout_features=[], hinting=False, name_IDs=["*"])
	font = subset.load_font(face, options)
	missing = sorted(c for c in used if ord(c) not in font.getBestCmap())
	if missing:
		sys.exit(f"not in {name}: " + "".join(missing))
	cutter = subset.Subsetter(options)
	cutter.populate(text="".join(used))
	cutter.subset(font)
	subset.save_font(font, str(ROOT / f"assets/fonts/{name}-Names.ttf"), options)


def main() -> None:
	face, latin, dots, block = sys.argv[1:5]
	OUT.mkdir(exist_ok=True)
	for name, paint in {"tags": tags, "tablets": tablets, "slips": slips}.items():
		paint(face, latin).save(OUT / f"{name}.png")
	faces(dots).save(OUT / "faces.png")
	for path, name in ((face, "YujiBoku"), (dots, "DotGothic16"), (block, "DelaGothicOne")):
		cut_font(path, name)


if __name__ == "__main__":
	main()
