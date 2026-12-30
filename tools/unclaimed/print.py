#!/usr/bin/env python3
"""Prints everything flat for Dagbore's Unclaimed Effects (scripts/unclaimed):

    papers.png      seven papers found on the dead, and the label off a tin, 4 x 2
    portraits.png   the photographs off their files, and six more for the
                    notices on the wall, 4 x 3 (from portraits.gd)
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
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/unclaimed"
# Taken by tools/unclaimed/portraits.gd.
PHOTOS = ROOT / "tools/unclaimed/photos"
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


def photo(name: str, w: int, h: int, seed: int, harm: float = 1.0, at: tuple = (0.3, 0.42, 0.7, 0.78)) -> Image.Image:
	"""One of portraits.gd's pictures, as a print that's spent years in a damp
	drawer: soft, grainy, browned, scratched and stained at the edges. `at` is where the face is."""
	im = Image.open(PHOTOS / f"{name}.jpg").convert("L")
	im = ImageOps.fit(im, (w, h), Image.LANCZOS)
	# The lines in a face, brought up, and then the lens taken down.
	im = im.filter(ImageFilter.UnsharpMask(radius=w * 0.02, percent=70, threshold=0)).filter(ImageFilter.GaussianBlur(w / 640))
	px = np.asarray(im, np.float32) / 255
	# Exposed for the face, whoever's it is.
	face = px[int(h * at[1]):int(h * at[3]), int(w * at[0]):int(w * at[2])]
	low, high = np.percentile(px, 2), np.percentile(face, 92)
	px = np.clip((px - low) / (high - low), 0, None)
	px = np.where(px > 0.8, 0.8 + 0.2 * np.tanh((px - 0.8) / 0.4), px) * 0.86
	grain = np.asarray(Image.fromarray((np.random.default_rng(seed).random((h, w)) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.7)), np.float32) / 255 - 0.5
	px += grain * 0.3 * (0.45 + px * (1 - px) * 2)
	yy, xx = np.mgrid[0:h, 0:w]
	out = np.hypot((xx / w - 0.5) * 1.15, yy / h - 0.46)
	px *= 1 - 0.6 * np.clip(out - 0.33, 0, 1) * 1.7
	px = 0.07 + px * 0.86
	# Damp, coming in from the edges but never as far as the eyes.
	wet = cloud(w, h, 3, seed * 13 + 2) * np.clip((out - 0.3) * 4, 0, 1) * harm
	soak = np.clip((wet - 0.56) / 0.14, 0, 1)
	px = px * (1 - 0.3 * soak) + 0.15 * soak
	px -= 0.07 * np.exp(-((wet - 0.62) * 22) ** 2)
	rgb = np.stack([px, px * 0.87, px * 0.68], -1)
	im = Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8))
	d = ImageDraw.Draw(im, "RGBA")
	rng = random.Random(seed)
	for _ in range(int(7 * harm)):
		x, y, a = rng.uniform(0, w), rng.uniform(0, h), rng.uniform(-0.3, 0.3)
		far = rng.uniform(0.08, 0.4) * h
		d.line((x, y, x + math.sin(a) * far, y + math.cos(a) * far), fill=(214, 194, 158, rng.randrange(40, 120)), width=1)
	for _ in range(int(26 * harm)):
		x, y, r = rng.uniform(0, w), rng.uniform(0, h), rng.uniform(0.4, 1.6)
		d.ellipse((x - r, y - r, x + r, y + r), fill=(206, 186, 150, 120))
	return im


def permit():
	im, d = sheet((150, 148, 116))
	d.rectangle((0, 0, CELL, 84), fill=(72, 60, 34))
	scrawl(d, "CARRIER PERMIT", 256, 44, 50, PAPER, "stencil")
	im.paste(photo("renn", 185, 246, 3, 0.4), (24, 112))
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
	framed = Image.new("RGB", (CELL, CELL), (184, 170, 140))
	framed.paste(photo("child", 456, 456, 8, 0.7, (0.18, 0.18, 0.45, 0.46)), (28, 28))
	return framed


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
	# The dead, in UnclaimedFiles' order, and then the people off the notices.
	sitters = ("krail", "vey", "renn", "nishida", "stack", "dray", *(f"wall_{k + 1}" for k in range(6)))
	portraits = Image.new("RGB", (1024, 1024))
	for i, name in enumerate(sitters):
		top, foot = round(i // 4 * 1024 / 3), round((i // 4 + 1) * 1024 / 3)
		portraits.paste(photo(name, 512, (foot - top) * 2, i + 1).resize((256, foot - top), Image.LANCZOS), (i % 4 * 256, top))
	portraits.save(OUT / "portraits.png")
	cut_fonts()


if __name__ == "__main__":
	main()
