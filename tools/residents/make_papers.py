#!/usr/bin/env python3
"""Draws the Residents' Association's paperwork and painted signs onto one
sheet, assets/residents/papers.jpg, for scripts/residents/residents_kit.gd
(SHEET there says what's where), and the permit book's icon, and cuts its two fonts down to the
characters scripts/residents/ uses.

Zen Antique and Klee One are under the SIL Open Font License; get the full
.ttf files from https://github.com/google/fonts (ofl/zenantique and
ofl/kleeone).

    pip install numpy pillow fonttools
    python3 tools/residents/make_papers.py ZenAntique-Regular.ttf KleeOne-SemiBold.ttf
"""

import math
import random
import sys
from pathlib import Path

import numpy as np
from fontTools import subset
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
SIZE = 2048
INK = (38, 30, 26)
RED = (168, 34, 24)
GREEN = (58, 98, 80)
GOLD = (226, 158, 42)
CREAM = (232, 218, 184)
PAPERS = [(226, 212, 176), (214, 204, 172), (232, 220, 190), (206, 190, 150), (196, 208, 184), (226, 196, 158)]

rng = random.Random(1201)
fonts: dict = {}


def font(kind: str, size: int) -> ImageFont.FreeTypeFont:
	key = (kind, size)
	if key not in fonts:
		fonts[key] = ImageFont.truetype(sys.argv[1 if kind == "sign" else 2], size)
	return fonts[key]


def worn(size, color, strength=26):
	"""A sheet of `color`, blotched, creased and darker at the edges."""
	w, h = size
	noise = Image.new("L", size, 128)
	for step in (170, 70, 26):
		blots = Image.effect_noise((max(w // step, 2) + 1, max(h // step, 2) + 1), 46).resize(size, Image.BICUBIC)
		noise = Image.blend(noise, blots, 0.45)
	fine = Image.effect_noise(size, 14)
	shade = Image.blend(noise, fine, 0.35)
	edge = Image.new("L", size, 90)
	ImageDraw.Draw(edge).rectangle((w * 0.05, h * 0.05, w * 0.95, h * 0.95), fill=128)
	edge = edge.filter(ImageFilter.GaussianBlur(min(w, h) * 0.05))
	base = Image.new("RGB", size, color)
	grey = ImageChops.add(shade, edge, scale=2)
	grey = grey.point(lambda v: max(0, min(255, int(128 + (v - 118) * strength / 26))))
	out = Image.merge("RGB", [ImageChops.multiply(band, grey.point(lambda v: min(255, int(v * 1.75)))) for band in base.split()])
	return out


def fit(draw, words, kind, size, width):
	while size > 8 and max(draw.textlength(line, font=font(kind, size)) for line in words.split("\n")) > width:
		size -= 1
	return font(kind, size)


def centred(draw, x, y, words, kind, size, color, width=9999):
	draw.multiline_text((x, y), words, font=fit(draw, words, kind, size, width), fill=color, anchor="ma", align="center", spacing=4)


def wrapped(draw, x, y, words, kind, size, color, width):
	"""Running text; returns where it ended."""
	face = font(kind, size)
	line = ""
	for word in words.split():
		if draw.textlength(line + " " + word, font=face) > width:
			draw.text((x, y), line, font=face, fill=color)
			y += int(size * 1.25)
			line = word
		else:
			line = (line + " " + word).strip()
	draw.text((x, y), line, font=face, fill=color)
	return y + int(size * 1.25)


def down(draw, x, y, words, kind, size, color):
	for i, c in enumerate(words):
		draw.text((x, y + i * size * 1.08), c, font=font(kind, size), fill=color, anchor="ma")


def sun(draw, cx, cy, r, ray, face, line, rays=16):
	"""The Association's badge: a smiling sun."""
	for i in range(rays):
		a = math.tau * i / rays
		half = math.tau / rays * 0.34
		draw.polygon([(cx + math.cos(a - half) * r * 0.62, cy + math.sin(a - half) * r * 0.62), (cx + math.cos(a) * r, cy + math.sin(a) * r), (cx + math.cos(a + half) * r * 0.62, cy + math.sin(a + half) * r * 0.62)], fill=ray)
	draw.ellipse((cx - r * 0.6, cy - r * 0.6, cx + r * 0.6, cy + r * 0.6), fill=face, outline=line, width=max(1, int(r * 0.04)))
	w = max(1, int(r * 0.06))
	for s in (-1, 1):
		draw.arc((cx + s * r * 0.24 - r * 0.13, cy - r * 0.2, cx + s * r * 0.24 + r * 0.13, cy + r * 0.08), 200, 340, fill=line, width=w)
	draw.arc((cx - r * 0.3, cy - r * 0.2, cx + r * 0.3, cy + r * 0.32), 25, 155, fill=line, width=w)


def crown(draw, cx, cy, r, color):
	"""The Kronos Kings' stamp."""
	draw.polygon([(cx - r, cy + r * 0.5), (cx - r, cy - r * 0.45), (cx - r * 0.45, cy + r * 0.05), (cx, cy - r * 0.8), (cx + r * 0.45, cy + r * 0.05), (cx + r, cy - r * 0.45), (cx + r, cy + r * 0.5)], fill=color)
	draw.rectangle((cx - r, cy + r * 0.6, cx + r, cy + r * 0.78), fill=color)


def stamp(sheet, cx, cy, words, color, size, turn, ring=False, kings=False):
	"""A rubber stamp, inked unevenly."""
	span = size * 5
	layer = Image.new("L", (span, span), 0)
	d = ImageDraw.Draw(layer)
	mid = span // 2
	if kings:
		crown(d, mid, mid - size * 0.2, size, 255)
		d.ellipse((mid - size * 1.6, mid - size * 1.6, mid + size * 1.6, mid + size * 1.6), outline=255, width=max(2, size // 8))
	else:
		face = font("sign", size)
		box = d.multiline_textbbox((mid, mid), words, font=face, anchor="mm", align="center")
		d.multiline_text((mid, mid), words, font=face, fill=255, anchor="mm", align="center")
		pad = size * 0.25
		outline = (box[0] - pad, box[1] - pad, box[2] + pad, box[3] + pad)
		if ring:
			d.ellipse(outline, outline=255, width=max(2, size // 12))
		else:
			d.rectangle(outline, outline=255, width=max(2, size // 12))
	layer = layer.rotate(turn, Image.BICUBIC)
	patchy = Image.effect_noise((max(span // 5, 2),) * 2, 130).resize((span, span), Image.BICUBIC).point(lambda v: min(225, max(60, int(v * 1.5))))
	sheet.paste(Image.new("RGB", (span, span), color), (int(cx - mid), int(cy - mid)), ImageChops.multiply(layer, patchy))


def face(sheet, x, y, w, h, seed):
	"""A passport photo: head and shoulders in grey ink."""
	r = random.Random(seed)
	photo = Image.new("RGB", (w, h), (132 + r.randrange(30),) * 3)
	d = ImageDraw.Draw(photo)
	skin = 150 + r.randrange(56)
	hair = 24 + r.randrange(60) if r.random() < 0.7 else 170
	coat = 40 + r.randrange(60)
	cx, cy = w / 2 + r.randrange(-6, 7), h * 0.43
	hw, hh = w * r.uniform(0.19, 0.23), h * r.uniform(0.21, 0.25)
	if r.random() < 0.5:
		d.ellipse((cx - hw * 1.35, cy - hh * 1.25, cx + hw * 1.35, cy + hh * r.uniform(1.2, 1.8)), fill=(hair,) * 3)
	d.ellipse((cx - w * 0.43, h * 0.76, cx + w * 0.43, h * 1.4), fill=(coat,) * 3)
	d.rectangle((cx - hw * 0.4, cy + hh * 0.5, cx + hw * 0.4, h * 0.82), fill=(int(skin * 0.8),) * 3)
	d.pieslice((cx - hw * 1.12, cy - hh * 1.2, cx + hw * 1.12, cy + hh * 0.7), 180, 360, fill=(hair,) * 3)
	d.ellipse((cx - hw, cy - hh * 0.92, cx + hw, cy + hh), fill=(skin,) * 3)
	d.pieslice((cx - hw * 1.05, cy - hh * 1.15, cx + hw * 1.05, cy + hh * r.uniform(0.0, 0.25)), 180 + r.randrange(0, 20), 360 - r.randrange(0, 30), fill=(hair,) * 3)
	for s in (-1, 1):
		ex, ey = cx + s * hw * 0.42, cy + hh * 0.12
		d.ellipse((ex - hw * 0.15, ey - hh * 0.06, ex + hw * 0.15, ey + hh * 0.06), fill=(30,) * 3)
		d.line((ex - hw * 0.24, ey - hh * 0.2, ex + hw * 0.24, ey - hh * 0.22), fill=(hair // 2,) * 3, width=3)
	d.line((cx, cy + hh * 0.18, cx - hw * 0.1, cy + hh * 0.42), fill=(int(skin * 0.7),) * 3, width=3)
	d.line((cx - hw * 0.26, cy + hh * 0.62, cx + hw * 0.26, cy + hh * r.uniform(0.6, 0.66)), fill=(int(skin * 0.45),) * 3, width=3)
	photo = photo.filter(ImageFilter.GaussianBlur(1.4))
	photo = ImageChops.multiply(photo, worn((w, h), (236, 222, 196)))
	sheet.paste(photo, (x, y))
	ImageDraw.Draw(sheet).rectangle((x, y, x + w, y + h), outline=(70, 60, 50), width=2)


def missing(index):
	who = [("MEI TANAKA", "Age 9. Red boots.", "Floor 5 stairs"), ("OLD BENNO", "Hums. Answers to Ben.", "The atrium"), ("S. OKAFOR", "Night shift, Foundry 9.", "Service lift"), ("THE DOYLES", "All four. Door open, kettle on.", "Flat 5-11"), ("RIN & JUN", "Twins. Went for water.", "Sub-level 1"), ("M. HANADA", "My son. Thirty years now.", "Floor 6"), ("PETAR V.", "Owes nobody anything.", "Kings' stair"), ("NOT A CAT", "(Is a cat.) Grey. Bites.", "Floor 1")][index]
	paper = worn((256, 384), PAPERS[index % 6])
	d = ImageDraw.Draw(paper)
	d.rectangle((0, 0, 256, 58), fill=RED if index % 3 != 1 else INK)
	centred(d, 128, 4, "尋ね人", "sign", 44, CREAM)
	if index == 7:
		photo = worn((168, 160), (150, 146, 138))
		c = ImageDraw.Draw(photo)
		c.polygon([(48, 70), (52, 22), (82, 48)], fill=(70, 70, 74))
		c.polygon([(120, 70), (116, 22), (86, 48)], fill=(70, 70, 74))
		c.ellipse((42, 40, 126, 124), fill=(78, 78, 82))
		c.ellipse((20, 112, 148, 230), fill=(74, 74, 78))
		for x in (66, 102):
			c.ellipse((x - 9, 70, x + 9, 88), fill=(214, 196, 90))
			c.ellipse((x - 3, 70, x + 3, 88), fill=(10, 10, 10))
		c.polygon([(79, 94), (89, 94), (84, 101)], fill=(150, 90, 90))
		paper.paste(photo.filter(ImageFilter.GaussianBlur(1)), (44, 68))
	else:
		face(paper, 44, 68, 168, 160, 40 + index)
	d = ImageDraw.Draw(paper)
	centred(d, 128, 236, who[0], "sign", 34, INK, 236)
	end = wrapped(d, 18, 280, who[1], "hand", 21, INK, 222)
	wrapped(d, 18, max(end, 338) + 2, "Last seen: " + who[2], "hand", 18, RED, 228)
	if index in (2, 6):
		stamp(paper, 190, 214, "", (120, 14, 10), 30, 14, kings=True)
	if index == 1:
		stamp(paper, 140, 190, "FOUND", (30, 90, 60), 34, 16)
	return paper


def notice(index):
	kanji, title, text = [
		("静かに", "QUIET HOURS", "Between second bell and first. That includes the drum on Floor 3. PLEASE."),
		("節水", "WATER", "One bucket per flat until the pipe is mended. The pipe is not being mended."),
		("値下げ願", "THE TOLL", "The Association respectfully asks that the stair toll be lowered to a fair ten Kin."),
		("火の用心", "MIND FIRE", "No burn barrels on the galleries. No burn barrels INDOORS, Mr Tull."),
		("灯火管制", "CURFEW", "Shutters down at ten. We didn't choose it either."),
		("ごみの日", "RUBBISH DAY", "Rubbish day is cancelled until there is somewhere for it to go."),
		("会合", "MEETING", "Residents' meeting, first of the month. Tea provided. Bring a chair."),
		("ありがとう", "THANK YOU", "To whoever mended the lamp on the east stair. We know it was you, dear."),
	][index]
	paper = worn((256, 384), PAPERS[(index + 2) % 6])
	d = ImageDraw.Draw(paper)
	d.rectangle((10, 10, 246, 374), outline=GREEN, width=3)
	sun(d, 128, 52, 34, GOLD, (238, 188, 86), INK)
	centred(d, 128, 88, kanji, "sign", 58, INK, 216)
	centred(d, 128, 160, title, "sign", 30, GREEN, 220)
	d.line((24, 200, 232, 200), fill=GREEN, width=2)
	wrapped(d, 24, 210, text, "hand", 22, INK, 212)
	if index in (2, 4):
		stamp(paper, 170, 270, "NO", RED, 62, 18)
		stamp(paper, 88, 316, "", (120, 14, 10), 26, -12, kings=True)
	else:
		stamp(paper, 208, 340, "町内\n会印", RED, 20, 0)
	return paper


def poster(index):
	paper = worn((384, 512), [(222, 208, 172), (196, 206, 186), (230, 220, 194), (60, 52, 44), (224, 200, 150)][index])
	d = ImageDraw.Draw(paper)
	if index == 0:  # The calendar.
		sun(d, 192, 110, 100, GOLD, (240, 190, 84), INK, 20)
		centred(d, 192, 216, "十二月", "sign", 52, RED)
		for i in range(31):
			x, y = 42 + (i % 7) * 50, 296 + (i // 7) * 40
			d.text((x, y), str(i + 1), font=font("hand", 24), fill=RED if i % 7 == 0 else INK, anchor="ma")
			if i < 24:
				d.line((x - 14, y + 26, x + 14, y + 4), fill=(120, 30, 24), width=3)
	elif index == 1:  # The block, floor by floor, and who has it.
		centred(d, 192, 14, "館内案内", "sign", 46, INK)
		centred(d, 192, 70, "YOUR BLOCK AND WHO TO ASK", "hand", 20, GREEN)
		for i, (floor, who) in enumerate([("15", "?"), ("10", "Morami"), ("7", "Ask upstairs"), ("5", "Us (some of it)"), ("3", "Kings"), ("2", "Kings"), ("1", "Us. Be nice."), ("G", "YOU ARE HERE")]):
			y = 106 + i * 47
			d.rectangle((24, y, 360, y + 40), outline=INK, width=2, fill=(214, 172, 80) if floor == "G" else None)
			d.text((40, y + 4), floor, font=font("sign", 30), fill=INK)
			d.text((104, y + 8), who, font=font("hand", 24), fill=RED if who == "Kings" else INK)
	elif index == 2:  # A permit form, and what the Kings think of it.
		centred(d, 192, 16, "許可申請書", "sign", 52, INK)
		centred(d, 192, 82, "APPLICATION FOR A PERMIT TO APPLY", "hand", 19, GREEN, 350)
		for i, label in enumerate(["Name", "Flat", "Floor (if any)", "Reason", "Real reason", "Signed"]):
			y = 124 + i * 50
			d.text((28, y), label, font=font("hand", 20), fill=INK)
			d.line((170, y + 28, 356, y + 28), fill=INK, width=2)
			if i < 5:
				for k in range(9):
					d.arc((176 + k * 18, y + 6, 198 + k * 18, y + 26), rng.randrange(360), rng.randrange(360, 640), fill=(40, 50, 110), width=2)
		stamp(paper, 262, 400, "", (150, 18, 12), 58, 12, kings=True)
		stamp(paper, 96, 452, "受付", RED, 32, -6)
	elif index == 3:  # The founding committee.
		photo = worn((336, 300), (176, 152, 112))
		p = ImageDraw.Draw(photo)
		p.rectangle((0, 0, 336, 120), fill=(196, 172, 130))
		for i in range(11):
			x = 20 + i * 27
			p.rectangle((x, 0, x + 14, 112), fill=(150, 126, 90))
		for rank, count in ((0, 7), (1, 6)):
			for i in range(count):
				x, y = 34 + i * 45 + rank * 22, 108 + rank * 62
				tone = rng.randrange(40, 90)
				p.ellipse((x - 24, y + 30, x + 24, y + 150), fill=(tone, int(tone * 0.85), int(tone * 0.65)))
				p.ellipse((x - 13, y, x + 13, y + 34), fill=(208, 180, 136))
				p.pieslice((x - 15, y - 5, x + 15, y + 26), 180, 360, fill=(50, 40, 30))
		paper.paste(photo.filter(ImageFilter.GaussianBlur(1.6)), (24, 24))
		d = ImageDraw.Draw(paper)
		centred(d, 192, 348, "町内会 創立記念", "sign", 36, (222, 196, 140))
		centred(d, 192, 402, "THE FOUNDING COMMITTEE\nBefore the shutters", "hand", 23, (206, 184, 140))
	else:  # Tea.
		d.ellipse((92, 196, 292, 396), fill=GREEN)
		d.rectangle((60, 180, 324, 270), fill=(224, 200, 150))
		d.ellipse((92, 240, 292, 300), fill=(130, 150, 70), outline=INK, width=5)
		d.arc((92, 196, 292, 396), 0, 180, fill=INK, width=5)
		d.rectangle((160, 392, 224, 412), fill=GREEN, outline=INK, width=4)
		for i in range(3):
			for k in range(28):
				y = 226 - k * 3.4
				x = 146 + i * 46 + math.sin(k * 0.35 + i) * 10
				d.ellipse((x - 4, y - 4, x + 4, y + 4), fill=(240, 226, 190))
		centred(d, 192, 24, "一服どうぞ", "sign", 62, RED, 350)
		centred(d, 192, 430, "SIT DOWN.\nIT WON'T GET ANY WORSE.", "hand", 26, INK, 350)
	return paper


def scroll():
	paper = worn((128, 512), (228, 216, 184), 16)
	d = ImageDraw.Draw(paper)
	for y in (0, 452):
		d.rectangle((0, y, 128, y + 60), fill=GREEN)
		for i in range(5):
			d.ellipse((i * 28 + 2, y + 20, i * 28 + 20, y + 38), outline=GOLD, width=2)
	down(d, 64, 82, "七転八起", "sign", 82, INK)
	stamp(paper, 100, 428, "菊", RED, 18, 0)
	return paper


def clouds(size, step, seed):
	"""Soft noise, 0 to 1, in blots about `step` pixels across, with finer edges."""
	w, h = size
	dice = np.random.default_rng(seed)
	total, weight = np.zeros((h, w), np.float32), 0.0
	for octave in range(5):
		cell = max(step / 2 ** octave, 2)
		grid = dice.random((int(h / cell) + 2, int(w / cell) + 2)).astype(np.float32)
		total += np.asarray(Image.fromarray(grid).resize(size, Image.BICUBIC)) * 0.6 ** octave
		weight += 0.6 ** octave
	low, high = np.percentile(total / weight, (1, 99))
	return np.clip((total / weight - low) / (high - low), 0, 1)


def ruined(sign, gone, seed, fade=0.4):
	"""Forty years outdoors for a painted metal `sign`: faded and sooty, with
	about `gone` of its paint off, rust where it was and rust run down below."""
	size = sign.size
	art = np.asarray(sign.convert("RGB"), np.float32)
	grey = art.mean(axis=2, keepdims=True)
	art = art * (1 - fade) + (grey * np.array([0.96, 0.9, 0.78]) * 0.9) * fade
	art *= (0.5 + 0.4 * clouds(size, 220, seed))[..., None]
	# Paint goes from the edges first.
	h, w = art.shape[:2]
	y, x = np.mgrid[0:h, 0:w]
	edge = np.minimum(np.minimum(x, w - x), np.minimum(y, h - y)) / min(w, h)
	loss = clouds(size, 110, seed + 1) + np.clip(0.16 - edge, 0, 1) * 1.6
	line = np.quantile(loss, 1 - gone)
	bare = np.clip((loss - line) * 40, 0, 1)
	lip = np.clip(1 - np.abs(loss - line + 0.012) * 60, 0, 1)
	rust = np.array([74, 38, 20]) * (0.45 + 0.9 * clouds(size, 40, seed + 2))[..., None]
	# Each run starts at a bare patch and thins as it goes.
	runs = np.zeros((h, w), np.float32)
	comb = clouds((w, 1), 9, seed + 3)[0]
	carry = np.zeros(w, np.float32)
	for row in range(h):
		carry = np.maximum(carry * 0.988, bare[row] * np.clip(comb * 1.8 - 0.7, 0, 1))
		runs[row] = carry
	art = art * (1 - runs[..., None] * 0.7) + np.array([58, 32, 18]) * runs[..., None] * 0.7
	art = art * (1 - lip[..., None] * 0.5) + np.array([128, 112, 88]) * lip[..., None] * 0.5
	art = art * (1 - bare[..., None]) + rust * bare[..., None]
	return Image.fromarray(np.clip(art, 0, 255).astype(np.uint8))


def stained(paper, seed, fade=0.35):
	"""Damp, tea and smoke on a printed `paper`."""
	size = paper.size
	art = np.asarray(paper.convert("RGB"), np.float32)
	art = art * (1 - fade) + art.mean(axis=2, keepdims=True) * np.array([1.0, 0.9, 0.7]) * fade
	damp = clouds(size, 150, seed)
	tide = np.clip(1 - np.abs(damp - 0.62) * 30, 0, 1) * 0.3 + (damp > 0.62) * 0.14
	art *= 1 - tide[..., None] * np.array([0.8, 1.0, 1.3])
	art *= (0.66 + 0.26 * clouds(size, 90, seed + 1))[..., None]
	return Image.fromarray(np.clip(art, 0, 255).astype(np.uint8))


def signboard():
	board = worn((2048, 400), (70, 122, 100), 34)
	d = ImageDraw.Draw(board)
	d.rectangle((14, 14, 2034, 386), outline=(224, 188, 104), width=8)
	d.rectangle((30, 30, 2018, 370), outline=(224, 188, 104), width=3)
	# Dropped shadow, then the paint.
	for shift, ink in ((9, (24, 44, 36)), (0, (240, 226, 186))):
		for i, c in enumerate("町内会"):
			d.text((250 + i * 292 + shift, 192 + shift), c, font=font("sign", 292), fill=ink, anchor="mm")
	d.line((1010, 60, 1010, 340), fill=(224, 188, 104), width=4)
	d.text((1052, 46), "RESIDENTS'", font=font("sign", 92), fill=(246, 206, 104))
	d.text((1052, 142), "ASSOCIATION", font=font("sign", 92), fill=(246, 206, 104))
	d.text((1054, 276), "PERMIT OFFICE  許可証・相談・鍵", font=fit(d, "PERMIT OFFICE  許可証・相談・鍵", "sign", 62, 700), fill=(236, 222, 184))
	sun(d, 1888, 196, 130, GOLD, (246, 196, 88), (90, 48, 16), 18)
	# Where it's flaked down to the primer, and what's run down it since.
	for _ in range(120):
		x, y = rng.randrange(2048), int(rng.triangular(0, 400, 390))
		r = rng.randrange(2, 10)
		d.ellipse((x, y, x + r * 2, y + r), fill=rng.choice([(104, 60, 34), (60, 40, 30), (140, 128, 104)]))
	streak = Image.new("L", board.size, 0)
	s = ImageDraw.Draw(streak)
	for _ in range(46):
		x = rng.randrange(2048)
		s.line((x, 0, x + rng.randrange(-4, 5), rng.randrange(80, 400)), fill=rng.randrange(40, 120), width=rng.randrange(3, 14))
	board.paste((52, 34, 24), (0, 0), streak.filter(ImageFilter.GaussianBlur(4)))
	return ruined(board, 0.17, 21)


def enamel_sun():
	size = 368
	badge = Image.new("RGBA", (size, size), (0, 0, 0, 0))
	disc = worn((size, size), (232, 214, 170), 18)
	d = ImageDraw.Draw(disc)
	d.pieslice((-60, 200, size + 60, size + 260), 180, 360, fill=GREEN)
	sun(d, 184, 146, 134, GOLD, (246, 192, 74), (84, 44, 14), 20)
	# The block, under it.
	d.polygon([(128, 330), (140, 236), (228, 236), (240, 330)], fill=(44, 50, 48))
	for row in range(4):
		for col in range(4):
			d.rectangle((150 + col * 19, 246 + row * 19, 159 + col * 19, 255 + row * 19), fill=(248, 206, 110) if (row * 3 + col) % 4 else (80, 80, 72))
	d.ellipse((4, 4, size - 4, size - 4), outline=(120, 74, 30), width=12)
	for _ in range(16):
		a, r = rng.random() * math.tau, rng.uniform(140, 178)
		x, y, s = 184 + math.cos(a) * r, 184 + math.sin(a) * r, rng.randrange(5, 16)
		d.ellipse((x - s, y - s, x + s, y + s), fill=(74, 42, 26))
	mask = Image.new("L", (size, size), 0)
	ImageDraw.Draw(mask).ellipse((3, 3, size - 3, size - 3), fill=255)
	badge.paste(ruined(disc, 0.3, 35), (0, 0), mask)
	return badge


def plate(kanji, english, color):
	board = worn((360, 184), color, 24)
	d = ImageDraw.Draw(board)
	d.rectangle((7, 7, 353, 177), outline=CREAM, width=4)
	centred(d, 180, 6, kanji, "sign", 106, CREAM)
	centred(d, 180, 134, english, "sign", 30, (240, 200, 110), 330)
	return board


def icon(kind):
	card = worn((184, 184), CREAM, 12)
	d = ImageDraw.Draw(card)
	d.ellipse((8, 8, 176, 176), outline=RED, width=7)
	down_kanji = {"notices": "貼", "meters": "検", "rubbish": "掃", "post": "便", "fuse": "灯", "supplies": "届"}[kind]
	d.text((92, 88), down_kanji, font=font("sign", 118), fill=RED, anchor="mm")
	return card


def permit_book():
	"""The permit book's picture for the backpack: green cloth, a sun, a string."""
	art = Image.new("RGBA", (512, 512), (0, 0, 0, 0))
	pages = Image.new("RGBA", (300, 400), (214, 200, 164, 255))
	art.paste(pages, (118, 66))
	cover = worn((300, 400), (56, 112, 88), 22)
	d = ImageDraw.Draw(cover)
	d.rectangle((0, 0, 30, 400), fill=(38, 78, 62))
	d.rectangle((46, 16, 284, 384), outline=(222, 184, 96), width=4)
	sun(d, 165, 130, 84, GOLD, (246, 196, 88), (84, 44, 14))
	centred(d, 165, 228, "許可手帳", "sign", 56, CREAM, 226)
	centred(d, 165, 306, "PERMITS", "sign", 40, (240, 200, 110), 226)
	art.paste(cover, (104, 52))
	d = ImageDraw.Draw(art)
	d.line((330, 52, 352, 470), fill=(150, 34, 24, 255), width=9)
	art = art.rotate(-9, Image.BICUBIC, expand=False)
	return art.resize((256, 256), Image.LANCZOS)


def main() -> None:
	sheet = Image.new("RGB", (SIZE, SIZE))
	for i in range(8):
		sheet.paste(stained(missing(i), 100 + i), (i * 256, 0))
		sheet.paste(stained(notice(i), 120 + i), (i * 256, 384))
	for i in range(5):
		sheet.paste(stained(poster(i), 140 + i), (i * 384, 768))
	sheet.paste(stained(scroll(), 160), (1920, 768))
	sheet.paste(signboard(), (0, 1280))
	for i, words in enumerate([("許可", "1  PERMITS", (52, 92, 76)), ("苦情", "2  COMPLAINTS", (120, 40, 28)), ("鍵", "3  KEYS", (54, 62, 84))]):
		sheet.paste(ruined(plate(*words), 0.1, 50 + i * 5, 0.25), (368 + i * 360, 1680))
	for i, kind in enumerate(["notices", "meters", "rubbish", "post", "fuse", "supplies"]):
		sheet.paste(icon(kind), (368 + i * 184, 1864))
	out = ROOT / "assets/residents/papers.jpg"
	out.parent.mkdir(exist_ok=True)
	sheet.save(out, quality=90)
	enamel_sun().save(out.with_name("sun.png"))
	permit_book().save(ROOT / "assets/ui/items/permit_book.png")
	print(out.relative_to(ROOT), f"{out.stat().st_size / 1024:.0f} KB")

	used = {chr(c) for c in range(0x20, 0x7F)} | set("·×’“”–")
	for script in (ROOT / "scripts/residents").glob("*.gd"):
		used |= {c for c in script.read_text(encoding="utf-8") if ord(c) > 0x2E7F}
	for source in map(Path, sys.argv[1:3]):
		options = subset.Options(layout_features=[], hinting=False, name_IDs=["*"])
		cut = subset.load_font(str(source), options)
		cutter = subset.Subsetter(options)
		cutter.populate(text="".join(used))
		cutter.subset(cut)
		path = ROOT / "assets/fonts" / f"{source.stem.split('_')[-1].split('-')[0]}-Residents.ttf"
		subset.save_font(cut, str(path), options)
		print(path.relative_to(ROOT), f"{path.stat().st_size / 1024:.0f} KB")


if __name__ == "__main__":
	main()
