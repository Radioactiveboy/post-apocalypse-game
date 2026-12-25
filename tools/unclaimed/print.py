#!/usr/bin/env python3
"""Prints everything flat for Dagbore's Unclaimed Effects (scripts/unclaimed):

    papers.png      seven papers found on the dead, and the label off a tin, 4 x 2
    portraits.png   the photographs off their files, 3 x 2
    *-Unclaimed.ttf three fonts cut to the characters the office uses: a brush
                    (Yuji Boku), a stencil (Saira Stencil One) and a
                    typewriter (Special Elite)

Get the fonts from https://github.com/google/fonts (ofl/yujiboku,
ofl/sairastencilone, apache/specialelite) into one folder. Run it again after
writing new Japanese in scripts/unclaimed.

    pip install pillow numpy fonttools
    python3 tools/unclaimed/print.py path/to/fonts
"""

import math
import random
import sys
from pathlib import Path

import numpy as np
from fontTools import subset
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/unclaimed"
CELL = 512
PAPER = (176, 158, 122)
INK = (38, 30, 26)
RED = (122, 34, 24)
FONTS = {"brush": "YujiBoku-Regular.ttf", "stencil": "SairaStencilOne-Regular.ttf", "type": "SpecialElite-Regular.ttf"}
SOURCE = Path()
RNG = np.random.default_rng(1180)


def font(name: str, size: int) -> ImageFont.FreeTypeFont:
	return ImageFont.truetype(str(SOURCE / FONTS[name]), size)


def cloud(w: int, h: int, cells: int, seed: int) -> np.ndarray:
	"""Soft blotches, 0 to 1."""
	rng = np.random.default_rng(seed)
	total = np.zeros((h, w), np.float32)
	for octave in range(4):
		n = cells * 2 ** octave
		small = Image.fromarray((rng.random((n, n)) * 255).astype(np.uint8))
		total += np.asarray(small.resize((w, h), Image.BICUBIC), np.float32) / 255 / 2 ** octave
	total -= total.min()
	return total / total.max()


def age(im: Image.Image, seed: int, dirt: float = 0.6) -> Image.Image:
	"""Folds, foxing, thumbs and a dark edge."""
	w, h = im.size
	rgb = np.asarray(im.convert("RGB"), np.float32) / 255
	stain = cloud(w, h, 4, seed)
	fine = cloud(w, h, 60, seed + 1)
	yy, xx = np.mgrid[0:h, 0:w]
	edge = np.minimum(np.minimum(xx, w - xx) / w, np.minimum(yy, h - yy) / h)
	dark = 1 - dirt * (0.62 * np.clip(stain - 0.45, 0, 1) * 1.6 + 0.16 * fine + 0.5 * np.exp(-edge * 26))
	for at in (0.5,):
		dark *= 1 - 0.22 * np.exp(-((xx / w - at) * 170) ** 2)
		dark *= 1 - 0.18 * np.exp(-((yy / h - at) * 170) ** 2)
	tint = np.array([1.0, 0.95, 0.86])
	rgb = rgb * dark[..., None] * (tint ** (1.6 * (1 - dark))[..., None])
	return Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8))


def sheet(tone=PAPER) -> tuple:
	im = Image.new("RGB", (CELL, CELL), tone)
	return im, ImageDraw.Draw(im)


def scrawl(d, text, x, y, size, ink=INK, name="brush", anchor="mm"):
	d.text((x, y), text, font=font(name, size), fill=ink, anchor=anchor)


def stamp(im: Image.Image, text: str, at, size: int, turn: float, ink=RED) -> None:
	f = font("stencil", size)
	w = int(f.getlength(text)) + 40
	layer = Image.new("L", (w, size + 40), 0)
	d = ImageDraw.Draw(layer)
	d.rectangle((4, 4, w - 5, size + 35), outline=255, width=5)
	d.text((w / 2, size / 2 + 20), text, font=f, fill=255, anchor="mm")
	worn = cloud(w, size + 40, 8, size)
	layer = Image.fromarray((np.asarray(layer) * np.clip(worn * 2.2 - 0.35, 0, 0.9)).astype(np.uint8)).rotate(turn, expand=True, resample=Image.BICUBIC)
	im.paste(ink, (int(at[0] - layer.width / 2), int(at[1] - layer.height / 2)), layer)


def letter():
	im, d = sheet((170, 154, 120))
	for y in range(70, 500, 44):
		d.line((0, y, CELL, y), fill=(140, 130, 112), width=2)
	scrawl(d, "AIR IN THE", 256, 170, 68)
	scrawl(d, "OLD DRIVE.", 256, 282, 68)
	scrawl(d, "TELL DOV.", 256, 396, 68)
	return age(im, 1)


def postcard():
	im, d = sheet((168, 170, 158))
	sky = Image.new("RGB", (456, 456))
	px = np.zeros((456, 456, 3), np.float32)
	for y in range(456):
		t = y / 456
		if t < 0.56:
			px[y] = np.array([92, 128, 150]) * (1 - t) + np.array([186, 186, 164]) * t
		else:
			px[y] = np.array([44, 78, 96]) * (1.5 - t)
	glare = np.exp(-(((np.arange(456) - 270) / 38) ** 2))
	for y in range(262, 456):
		if (y // 5) % 2:
			px[y] += (glare * 52)[:, None]
	sky = Image.fromarray(np.clip(px, 0, 255).astype(np.uint8))
	ImageDraw.Draw(sky).ellipse((240, 150, 300, 210), fill=(222, 212, 176))
	im.paste(sky.filter(ImageFilter.GaussianBlur(2.5)), (28, 28))
	return age(im, 2, 0.75)


def bust(w: int, h: int, seed: int, hat: str) -> Image.Image:
	"""An identity photograph that's been in a wet drawer: you can see that
	there was somebody."""
	im = Image.new("L", (w, h), 118)
	d = ImageDraw.Draw(im)
	for k in range(6):
		d.line((0, h * k / 6 + 20, w, h * k / 6 + 20), fill=104, width=2)
	cx, top = w * 0.5, h * 0.24
	wide = w * (0.19 + 0.012 * (seed % 4))
	d.polygon([(cx - w * 0.44, h), (cx - w * 0.36, h * 0.76), (cx - wide * 0.55, h * 0.67), (cx + wide * 0.55, h * 0.67), (cx + w * 0.36, h * 0.76), (cx + w * 0.44, h)], fill=44)
	d.rectangle((cx - wide * 0.45, h * 0.52, cx + wide * 0.45, h * 0.72), fill=122)
	d.ellipse((cx - wide, top, cx + wide, h * 0.62), fill=158)
	d.ellipse((cx + wide * 0.1, top + 8, cx + wide, h * 0.6), fill=128)
	eye = h * 0.42
	for s in (-1, 1):
		d.ellipse((cx + s * wide * 0.42 - 13, eye - 9, cx + s * wide * 0.42 + 13, eye + 9), fill=62)
		d.line((cx + s * wide * 0.2, eye - 20, cx + s * wide * 0.7, eye - 22), fill=76, width=6)
	d.line((cx + 3, eye + 6, cx + 8, eye + h * 0.07), fill=104, width=7)
	d.line((cx - wide * 0.35, h * 0.545, cx + wide * 0.35, h * 0.545), fill=78, width=6)
	d.line((cx - wide * 1.3, h, cx - wide * 0.3, h * 0.72), fill=66, width=5)
	if hat == "helmet":
		d.pieslice((cx - wide * 1.18, top - h * 0.08, cx + wide * 1.18, h * 0.5), 180, 360, fill=70)
		d.rectangle((cx - wide * 1.32, h * 0.2 + h * 0.09, cx + wide * 1.32, h * 0.31), fill=54)
		d.ellipse((cx - 17, h * 0.18, cx + 17, h * 0.18 + 34), fill=190)
	elif hat == "cap":
		d.pieslice((cx - wide * 1.12, top - h * 0.06, cx + wide * 1.12, h * 0.46), 180, 360, fill=48)
		d.ellipse((cx - wide * 1.1, h * 0.28, cx + wide * 1.1, h * 0.35), fill=30)
	elif hat == "scarf":
		d.pieslice((cx - wide * 1.2, top - h * 0.05, cx + wide * 1.2, h * 0.62), 172, 368, fill=86)
		d.ellipse((cx - wide * 0.86, h * 0.3, cx + wide * 0.86, h * 0.61), fill=150)
		for s in (-1, 1):
			d.ellipse((cx + s * wide * 0.42 - 11, eye - 6, cx + s * wide * 0.42 + 11, eye + 7), fill=66)
		d.line((cx - wide * 0.3, h * 0.545, cx + wide * 0.3, h * 0.545), fill=82, width=5)
	else:
		d.pieslice((cx - wide * 1.06, top - h * 0.035, cx + wide * 1.06, h * 0.5), 176, 364, fill=54 if hat == "hair" else 140)
	if hat == "beard":
		d.pieslice((cx - wide * 1.02, h * 0.36, cx + wide * 1.02, h * 0.68), 8, 172, fill=128)
	px = np.asarray(im.filter(ImageFilter.GaussianBlur(5.5)), np.float32)
	px = px * (0.72 + 0.5 * cloud(w, h, 5, seed * 7)) + RNG.normal(0, 11, (h, w))
	wet = cloud(w, h, 3, seed * 13 + 2)
	px = np.where(wet > 0.74, px * 0.4 + 105, px)
	out = np.stack([px * 1.0, px * 0.86, px * 0.66], -1)
	return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))


def permit():
	im, d = sheet((150, 148, 116))
	d.rectangle((0, 0, CELL, 84), fill=(72, 60, 34))
	scrawl(d, "CARRIER PERMIT", 256, 44, 50, PAPER, "stencil")
	im.paste(bust(176, 246, 3, "cap"), (28, 112))
	for k, line in enumerate(["RENN, B.", "NO. H-0066", "CARGO SPINE", "DAYS & NIGHTS"]):
		scrawl(d, line, 226, 140 + k * 50, 34, name="type", anchor="lm")
	for k in range(26):
		x, y = 38 + (k % 13) * 36, 398 + k // 13 * 50
		d.ellipse((x - 14, y - 14, x + 14, y + 14), outline=RED if k % 3 else INK, width=4)
	return age(im, 4)


def route_map():
	im, d = sheet((160, 150, 122))
	rng = random.Random(5)
	for k in range(15):
		d.line((k * 36, 0, k * 36, CELL), fill=(146, 136, 110), width=1)
		d.line((0, k * 36, CELL, k * 36), fill=(146, 136, 110), width=1)
	for _ in range(16):
		x, y = rng.randrange(20, 440), rng.randrange(20, 440)
		d.rectangle((x, y, x + rng.randrange(24, 80), y + rng.randrange(24, 80)), outline=(112, 102, 82), width=3)
	road = [(38, 468), (90, 396), (176, 372), (214, 300), (300, 270), (330, 180), (420, 142), (472, 44)]
	for k in range(9):
		d.line([(x + rng.uniform(-6, 6), y + rng.uniform(-6, 6)) for x, y in road], fill=INK if k % 3 else RED, width=4, joint="curve")
	for t in range(9):
		x, y = 330 + t * 14, 184 + t * 26
		d.line((x, y, x + 7, y + 13), fill=(70, 66, 60), width=4)
	scrawl(d, "?", 458, 436, 52, (70, 66, 60))
	scrawl(d, "9", 38, 430, 44)
	return age(im, 6, 0.8)


def photograph():
	im = Image.new("L", (CELL, CELL), 26)
	d = ImageDraw.Draw(im)
	d.rectangle((76, 40, 436, 440), fill=186)
	d.rectangle((248, 40, 262, 440), fill=46)
	d.rectangle((76, 226, 436, 238), fill=46)
	d.ellipse((168, 190, 262, 300), fill=64)
	d.polygon([(132, 470), (150, 336), (190, 296), (244, 296), (286, 340), (300, 470)], fill=52)
	d.line((270, 340, 336, 218), fill=60, width=30)
	d.ellipse((312, 168, 364, 226), fill=66)
	for k in range(4):
		d.line((324 + k * 11, 190, 318 + k * 16, 146), fill=68, width=9)
	px = np.asarray(im.filter(ImageFilter.GaussianBlur(5)), np.float32) + RNG.normal(0, 10, (CELL, CELL))
	out = Image.fromarray(np.clip(np.stack([px, px * 0.88, px * 0.68], -1), 0, 255).astype(np.uint8))
	framed = Image.new("RGB", (CELL, CELL), (184, 170, 140))
	framed.paste(out.resize((464, 464)), (24, 24))
	return age(framed, 8, 0.7)


def notebook():
	im, d = sheet((158, 148, 118))
	for y in range(60, 512, 38):
		d.line((0, y, CELL, y), fill=(128, 128, 122), width=2)
	d.line((74, 0, 74, CELL), fill=(150, 82, 70), width=3)
	rows = ["22:10  gate 4   H.R.", "22:40  gate 4   H.R.", "23:05  store 2  open", "23:06  store 2  shut", "01:15  carrier, no no.", "01:20  told to go home", "01:25  didnt", "02:00  gate 4   H.R.", "02:10  they saw me"]
	for k, row in enumerate(rows):
		scrawl(d, row, 88, 82 + k * 38, 34, anchor="lm")
	d.rectangle((0, 432, CELL, CELL), fill=(132, 122, 96))
	return age(im, 9)


def marked_card():
	im, d = sheet((168, 156, 126))
	d.rounded_rectangle((22, 22, 490, 490), 26, fill=(86, 26, 20))
	for k in range(-14, 28):
		d.line((22 + k * 36, 22, 22 + k * 36 + 468, 490), fill=(114, 48, 34), width=4)
		d.line((22 + k * 36, 490, 22 + k * 36 + 468, 22), fill=(114, 48, 34), width=4)
	d.rounded_rectangle((8, 8, 504, 504), 26, outline=(168, 156, 126), width=22)
	d.ellipse((140, 140, 372, 372), fill=(86, 26, 20), outline=(168, 140, 84), width=8)
	tone = (168, 140, 84)
	d.polygon([(210, 214), (302, 214), (290, 300), (272, 340), (240, 340), (222, 300)], fill=tone)
	d.polygon([(212, 222), (170, 214), (152, 168), (184, 192), (222, 206)], fill=tone)
	d.polygon([(300, 222), (342, 214), (366, 150), (328, 192), (290, 206)], fill=tone)
	return age(im, 10, 0.7)


def tin_label():
	im, d = sheet((164, 146, 108))
	d.rectangle((14, 14, 498, 498), outline=INK, width=6)
	scrawl(d, "DAGBORE INDUSTRIES", 256, 58, 44, name="stencil")
	d.line((14, 94, 498, 94), fill=INK, width=4)
	scrawl(d, "無縁品", 256, 188, 138)
	scrawl(d, "UNCLAIMED EFFECTS", 256, 296, 42, name="stencil")
	d.line((14, 332, 498, 332), fill=INK, width=4)
	scrawl(d, "SOLD AS FOUND", 36, 372, 32, name="type", anchor="lm")
	scrawl(d, "TO OFFSET DEBT", 36, 416, 32, name="type", anchor="lm")
	scrawl(d, "NO RETURNS", 36, 460, 32, name="type", anchor="lm")
	stamp(im, "90 DAYS", (384, 414), 46, 14)
	return age(im, 11, 0.75)


def cut_fonts() -> None:
	latin = {chr(c) for c in range(0x20, 0x7F)}
	japanese = set()
	for script in (ROOT / "scripts/unclaimed").glob("*.gd"):
		japanese |= {c for c in script.read_text(encoding="utf-8") if ord(c) > 0x2E7F}
	for name, file in FONTS.items():
		options = subset.Options(layout_features=["kern"], hinting=False, name_IDs=["*"])
		cut = subset.load_font(str(SOURCE / file), options)
		wanted = latin | (japanese if name == "brush" else set("·—×“”’"))
		missing = sorted(c for c in wanted if ord(c) not in cut.getBestCmap())
		if missing:
			print("not in", file, "".join(missing))
		cutter = subset.Subsetter(options)
		cutter.populate(text="".join(wanted))
		cutter.subset(cut)
		out = ROOT / "assets/fonts" / file.replace("-Regular", "-Unclaimed")
		subset.save_font(cut, str(out), options)
		print(out.relative_to(ROOT), f"{out.stat().st_size / 1024:.0f} KB")


def main() -> None:
	global SOURCE
	SOURCE = Path(sys.argv[1])
	OUT.mkdir(parents=True, exist_ok=True)
	papers = Image.new("RGB", (1024, 512))
	for i, make in enumerate((letter, postcard, permit, route_map, photograph, notebook, marked_card, tin_label)):
		papers.paste(make().resize((256, 256), Image.LANCZOS), (i % 4 * 256, i // 4 * 256))
	papers.save(OUT / "papers.png")
	portraits = Image.new("RGB", (576, 512))
	for i, hat in enumerate(("helmet", "hair", "cap", "scarf", "cap", "beard")):
		portraits.paste(age(bust(384, 512, i + 1, hat), 20 + i, 0.55).resize((192, 256), Image.LANCZOS), (i % 3 * 192, i // 3 * 256))
	portraits.save(OUT / "portraits.png")
	cut_fonts()


if __name__ == "__main__":
	main()
