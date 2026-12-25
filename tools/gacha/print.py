#!/usr/bin/env python3
"""Prints everything flat for the gacha alley (scripts/gacha): the enamel
badges, the picture cards, the cards in the machines' windows, and the alley's
own cut-down font.

    badges.png    six enamel badges, 3 x 2
    cards.png     six woodblock picture cards, 3 x 2
    inserts.png   eight window cards for the machines, 4 x 2
    MochiyPopOne-Gacha.ttf   only the characters the alley uses

Mochiy Pop One is under the SIL Open Font License; get the full .ttf from
https://github.com/google/fonts (ofl/mochiypopone). Run it again after writing
new Japanese in scripts/gacha.

    pip install pillow fonttools
    python3 tools/gacha/print.py MochiyPopOne-Regular.ttf
"""

import math
import random
import sys
from pathlib import Path

from fontTools import subset
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/gacha"
## Drawn this many times too big, then shrunk, for clean edges.
UP = 3
FONT = ""

INK = (38, 24, 34)
CREAM = (244, 230, 200)
PINK = (238, 88, 134)
RED = (206, 44, 40)
GOLD = (236, 176, 62)
TEAL = (42, 158, 156)
NAVY = (30, 40, 84)
SKY = (118, 196, 214)
GREEN = (92, 168, 92)
PURPLE = (120, 82, 170)
ORANGE = (240, 130, 48)


class Art:
	"""A picture `w` by `h`, drawn in its own units whatever UP is."""

	def __init__(self, w: int, h: int, fill=None):
		self.w, self.h = w, h
		self.im = Image.new("RGBA", (w * UP, h * UP), (*fill, 255) if fill else (0, 0, 0, 0))
		self.d = ImageDraw.Draw(self.im)

	def pts(self, points):
		return [(x * UP, y * UP) for x, y in points]

	def poly(self, points, fill, line=0, ink=INK):
		self.d.polygon(self.pts(points), fill=fill)
		if line:
			self.path([*points, points[0]], ink, line)

	def path(self, points, fill, width):
		self.d.line(self.pts(points), fill=fill, width=round(width * UP), joint="curve")
		r = width / 2
		for x, y in points:
			self.d.ellipse([(x - r) * UP, (y - r) * UP, (x + r) * UP, (y + r) * UP], fill=fill)

	def oval(self, x, y, rx, ry, fill, line=0, ink=INK):
		if line:
			self.d.ellipse([(x - rx - line) * UP, (y - ry - line) * UP, (x + rx + line) * UP, (y + ry + line) * UP], fill=ink)
		self.d.ellipse([(x - rx) * UP, (y - ry) * UP, (x + rx) * UP, (y + ry) * UP], fill=fill)

	def box(self, x0, y0, x1, y1, fill, r=0, line=0, ink=INK):
		self.d.rounded_rectangle([x0 * UP, y0 * UP, x1 * UP, y1 * UP], r * UP, fill=fill, outline=ink if line else None, width=round(line * UP))

	def fade(self, y0, y1, top, bottom):
		"""Bokashi: one ink wiped into another down the block."""
		for y in range(round(y0 * UP), round(y1 * UP)):
			t = (y - y0 * UP) / max((y1 - y0) * UP, 1)
			self.d.line([(0, y), (self.w * UP, y)], fill=mix(top, bottom, t))

	def words(self, text, x, y, size, fill, edge=0, ink=INK, upright=False):
		font = ImageFont.truetype(FONT, round(size * UP))
		for i, part in enumerate(text if upright else [text]):
			self.d.text((x * UP, (y + i * size * 1.08) * UP), part, font=font, fill=fill, anchor="mm", stroke_width=round(edge * UP), stroke_fill=ink)

	def burst(self, x, y, r, rays, a, b):
		self.oval(x, y, r, r, a)
		for i in range(rays):
			t0, t1 = math.tau * i / rays, math.tau * (i + 0.5) / rays
			self.poly([(x, y), (x + r * math.cos(t0), y + r * math.sin(t0)), (x + r * math.cos(t1), y + r * math.sin(t1))], b)

	def done(self):
		return self.im.resize((self.w, self.h), Image.LANCZOS)


def mix(a, b, t):
	return tuple(round(p + (q - p) * t) for p, q in zip(a, b))


# --- Badges -----------------------------------------------------------------

def badge(face, rim, draw):
	art = Art(256, 256)
	art.oval(128, 128, 124, 124, mix(rim, INK, 0.45))
	art.oval(126, 125, 121, 121, rim)
	art.oval(128, 128, 108, 108, mix(rim, INK, 0.35))
	art.oval(128, 129, 105, 105, face)
	draw(art)
	# The shine on the enamel.
	gloss = Image.new("RGBA", art.im.size)
	d = ImageDraw.Draw(gloss)
	d.ellipse([40 * UP, 28 * UP, 190 * UP, 118 * UP], fill=(255, 255, 255, 52))
	d.ellipse([28 * UP, 52 * UP, 214 * UP, 180 * UP], fill=(0, 0, 0, 0))
	art.im = Image.alpha_composite(art.im, gloss.filter(ImageFilter.GaussianBlur(2 * UP)))
	return art.done()


def bull(a):
	for s in (-1, 1):
		a.poly([(128 + s * 30, 96), (128 + s * 66, 88), (128 + s * 84, 56), (128 + s * 80, 104), (128 + s * 40, 124)], CREAM, 4)
		a.poly([(128 + s * 36, 112), (128 + s * 70, 118), (128 + s * 42, 136)], (150, 84, 40), 4)
	a.poly([(92, 88), (164, 88), (170, 124), (152, 190), (104, 190), (86, 124)], (186, 110, 52), 5)
	a.poly([(104, 162), (152, 162), (150, 194), (106, 194)], (222, 160, 110), 4)
	for s in (-1, 1):
		a.oval(128 + s * 20, 126, 7, 9, INK)
		a.oval(128 + s * 11, 178, 5, 6, INK)
	a.d.arc([112 * UP, 180 * UP, 144 * UP, 212 * UP], 0, 180, fill=GOLD, width=6 * UP)


def sun_block(a):
	a.burst(128, 104, 62, 14, (250, 190, 70), (252, 218, 120))
	a.oval(128, 104, 38, 38, (250, 178, 56), 4)
	for s in (-1, 1):
		a.oval(128 + s * 13, 98, 4, 6, INK)
	a.d.arc([114 * UP, 98 * UP, 142 * UP, 120 * UP], 10, 170, fill=INK, width=4 * UP)
	for x0, x1, y in ((74, 108, 146), (104, 154, 126), (150, 184, 152)):
		a.box(x0, y, x1, 200, TEAL, 0, 4)
		for wy in range(y + 10, 194, 14):
			for wx in range(x0 + 8, x1 - 8, 11):
				a.box(wx, wy, wx + 6, wy + 7, (252, 226, 140))


def crown(a):
	a.poly([(66, 160), (58, 92), (94, 124), (128, 70), (162, 124), (198, 92), (190, 160)], GOLD, 6)
	a.box(64, 156, 192, 184, (250, 206, 104), 3, 5)
	for x, y in ((58, 88), (128, 64), (198, 88)):
		a.oval(x, y, 9, 9, (250, 214, 120), 4)
	for x in (92, 128, 164):
		a.oval(x, 170, 6, 6, RED, 2)


def camellia(a):
	for i in range(5):
		t = math.tau * i / 5 - math.pi / 2
		a.oval(128 + 42 * math.cos(t), 128 + 42 * math.sin(t), 35, 35, (246, 222, 206), 4, (150, 110, 60))
	for i in range(5):
		t = math.tau * (i + 0.5) / 5 - math.pi / 2
		a.path([(128, 128), (128 + 52 * math.cos(t), 128 + 52 * math.sin(t))], (212, 160, 130), 3)
	a.oval(128, 128, 20, 20, GOLD, 4, (150, 110, 60))
	for i in range(9):
		t = math.tau * i / 9
		a.oval(128 + 12 * math.cos(t), 128 + 12 * math.sin(t), 3, 3, (255, 240, 180))


def rune(a):
	a.path([(100, 196), (100, 62)], (214, 246, 220), 18)
	a.path([(100, 66), (152, 92), (104, 128), (160, 194)], (214, 246, 220), 18)


def datum(a):
	a.poly([(92, 78), (164, 78), (128, 124)], CREAM, 5)
	a.path([(58, 126), (198, 126)], CREAM, 7)
	a.words("0.00", 128, 160, 42, CREAM)


def badges():
	sheet = Image.new("RGBA", (768, 512))
	made = [
		badge((92, 48, 26), (196, 132, 66), bull), badge((242, 228, 196), (120, 150, 146), sun_block), badge((26, 22, 26), (176, 128, 52), crown),
		badge((70, 26, 26), (168, 162, 152), datum), badge((30, 74, 56), (150, 158, 160), rune), badge((18, 88, 84), (232, 200, 130), camellia),
	]
	for i, im in enumerate(made):
		sheet.paste(im, (i % 3 * 256, i // 3 * 256))
	return sheet


# --- Picture cards ------------------------------------------------------------

def waves(a, y0, y1, r, dark, light):
	"""Seigaiha: rows of overlapping scallops."""
	row, y = 0, y0
	while y < y1 + r:
		x = -r + (r if row % 2 else 0)
		while x < a.w + r:
			for k, c in ((1.0, light), (0.86, dark), (0.62, light), (0.48, dark), (0.24, light)):
				a.oval(x, y + r, r * k, r * k, c)
			x += r * 2
		y += r * 0.5
		row += 1


def towers(a, rng, base, tone, lit, low, high):
	x = -6
	while x < a.w:
		w = rng.randint(18, 40)
		top = base - rng.randint(low, high)
		a.box(x, top, x + w, base + 40, tone)
		for wy in range(top + 8, base, 11):
			for wx in range(x + 5, x + w - 5, 8):
				if rng.random() < 0.4:
					a.box(wx, wy, wx + 3, wy + 5, lit)
		x += w + rng.randint(0, 5)


def card_tree(a, rng):
	a.fade(0, 384, (18, 26, 52), (40, 96, 98))
	for k in range(7):
		# The galleries, closing in on a scrap of sky.
		i = k * 17
		a.d.rectangle([i * UP, i * 0.9 * UP, (256 - i) * UP, (270 - i * 0.5) * UP], outline=mix((60, 120, 120), (20, 40, 60), k / 7), width=3 * UP)
	a.oval(128, 118, 24, 24, (250, 224, 160))
	a.path([(128, 330), (124, 250), (130, 180)], (150, 250, 190), 12)
	for s, y in ((-1, 250), (1, 232), (-1, 214), (1, 200)):
		a.path([(127, y), (128 + s * 34, y - 26), (128 + s * 52, y - 34)], (150, 250, 190), 6)
	for _ in range(90):
		t, r = rng.uniform(0, math.tau), 70 * math.sqrt(rng.random())
		a.oval(128 + r * 1.1 * math.cos(t), 186 + r * 0.72 * math.sin(t), 9, 7, rng.choice([(98, 226, 160), (170, 255, 204), (60, 180, 136)]))
	a.oval(128, 336, 70, 14, (34, 50, 56), 3)
	a.oval(128, 332, 40, 7, (170, 255, 204))


def card_shaft(a, rng):
	a.fade(0, 384, (242, 128, 60), (70, 14, 30))
	for x, w, c in ((0, 58, (92, 24, 32)), (198, 58, (92, 24, 32)), (0, 36, (52, 12, 26)), (222, 40, (52, 12, 26))):
		pts = [(x, 0), (x + w, 0)] + [(x + w + rng.randint(-8, 8) * (1 if x == 0 else 0), y) for y in range(24, 384, 24)] + [(x + w, 384), (x, 384)]
		a.poly(pts, c)
	a.path([(128, 0), (128, 206)], INK, 4)
	a.path([(140, 0), (140, 206)], INK, 4)
	a.box(104, 200, 164, 262, (236, 176, 62), 3, 5)
	for x in range(112, 164, 10):
		a.path([(x, 206), (x, 256)], INK, 2)
	for x in (118, 134, 150):
		a.oval(x, 236, 6, 6, (246, 208, 170), 2)
		a.box(x - 7, 226, x + 7, 232, RED, 2, 1)
		a.box(x - 6, 242, x + 6, 257, (70, 84, 120))
	for i in range(8):
		y = 278 + i * 14
		a.path([(40 + i * 9, y), (216 - i * 9, y)], mix((255, 140, 60), (80, 14, 30), i / 8), 3)


def card_carrier(a, rng):
	a.fade(0, 260, (54, 44, 96), (246, 146, 96))
	a.oval(182, 128, 44, 44, (250, 226, 170))
	towers(a, rng, 226, (110, 58, 92), (255, 214, 130), 50, 130)
	towers(a, rng, 240, (62, 34, 70), (255, 190, 90), 20, 84)
	a.poly([(0, 246), (256, 226), (256, 384), (0, 384)], (38, 26, 48))
	a.poly([(0, 296), (256, 270), (256, 384), (0, 384)], (70, 52, 74))
	for x in range(-10, 260, 44):
		a.poly([(x, 356 - x * 0.1), (x + 24, 353 - x * 0.1), (x + 24, 359 - x * 0.1), (x, 362 - x * 0.1)], GOLD)
	a.poly([(46, 236), (60, 206), (182, 198), (204, 226), (206, 280), (48, 290)], (134, 96, 52), 5)
	a.poly([(166, 206), (182, 204), (198, 228), (170, 232)], (255, 226, 150), 4)
	for x in (74, 100, 126):
		a.box(x, 220, x + 15, 230, INK, 2)
	for x in (78, 128, 178):
		a.oval(x, 288, 17, 17, INK)
		a.oval(x, 288, 7, 7, (150, 140, 140))
	a.oval(204, 256, 6, 6, (255, 250, 210), 2)


def card_ship(a, rng):
	a.fade(0, 384, (16, 24, 58), (38, 118, 134))
	for _ in range(5):
		x, y = rng.randint(0, 256), rng.randint(24, 150)
		for k in range(3):
			a.box(x - 50 + k * 16, y + k * 9, x + 40 + k * 14, y + 8 + k * 9, (54, 92, 124), 4)
	beam = Image.new("RGBA", a.im.size)
	ImageDraw.Draw(beam).polygon(a.pts([(120, 150), (134, 150), (206, 384), (60, 384)]), fill=(255, 244, 180, 120))
	a.im = Image.alpha_composite(a.im, beam)
	a.d = ImageDraw.Draw(a.im)
	towers(a, rng, 350, (22, 32, 60), (255, 206, 110), 20, 110)
	a.poly([(40, 124), (92, 96), (176, 96), (222, 116), (208, 142), (152, 156), (84, 152)], (176, 186, 190), 5)
	a.poly([(160, 100), (182, 100), (206, 116), (164, 118)], (90, 210, 224), 4)
	a.poly([(52, 118), (30, 78), (62, 80), (88, 104)], RED, 5)
	for x in (74, 176):
		a.oval(x, 154, 18, 8, INK)
		a.oval(x, 156, 12, 5, (140, 236, 255))
	a.oval(127, 152, 9, 7, (255, 246, 190), 3)
	a.words("I-22", 116, 122, 18, RED)


def card_pour(a, rng):
	a.fade(0, 384, (44, 18, 30), (150, 44, 26))
	a.burst(142, 214, 210, 22, (150, 44, 26), (182, 66, 32))
	a.path([(90, 0), (90, 60)], INK, 7)
	a.poly([(30, 62), (142, 46), (158, 74), (134, 146), (66, 152)], (74, 62, 74), 6)
	a.path([(38, 84), (150, 70)], (124, 106, 112), 6)
	a.path([(148, 72), (172, 100), (176, 170), (176, 282)], (255, 150, 40), 22)
	a.path([(150, 74), (171, 104), (176, 170), (176, 282)], (255, 238, 150), 10)
	a.poly([(118, 270), (234, 270), (222, 344), (130, 344)], (62, 48, 58), 6)
	a.oval(176, 272, 52, 10, (255, 226, 120), 4)
	for _ in range(46):
		t, r = rng.uniform(math.pi, math.tau), rng.uniform(26, 120)
		a.oval(176 + r * math.cos(t), 268 + r * 0.8 * math.sin(t), 2.6, 2.6, (255, 230, 130))
	a.oval(52, 262, 16, 17, (238, 184, 140), 4)
	a.poly([(32, 256), (36, 238), (68, 238), (74, 256)], GOLD, 4)
	a.box(30, 282, 78, 384, (74, 88, 122), 12, 5)
	a.path([(76, 300), (112, 268)], (74, 88, 122), 14)


def card_door(a, rng):
	a.fade(0, 384, (14, 16, 26), (20, 44, 44))
	for k in range(6):
		r = 150 - k * 19
		c = mix((92, 48, 40), (28, 20, 30), k / 6)
		a.oval(128, 190, r, r * 1.12, c, 3)
	a.box(96, 146, 160, 246, (70, 18, 24), 0, 5)
	a.box(104, 156, 152, 246, (124, 28, 30), 0, 3)
	a.oval(144, 204, 4, 4, GOLD)
	a.oval(128, 128, 9, 9, (255, 80, 60), 3)
	glow = Image.new("RGBA", a.im.size)
	ImageDraw.Draw(glow).ellipse([60 * UP, 62 * UP, 196 * UP, 196 * UP], fill=(255, 50, 30, 130))
	a.im = Image.alpha_composite(a.im, glow.filter(ImageFilter.GaussianBlur(22 * UP)))
	a.d = ImageDraw.Draw(a.im)
	waves(a, 262, 384, 22, (16, 58, 62), (58, 128, 120))
	for i in range(6):
		a.path([(92 + i * 3, 268 + i * 14), (164 - i * 3, 268 + i * 14)], (200, 60, 44), 3)
	for x, y in ((40, 236), (52, 232), (212, 240), (224, 236)):
		a.oval(x, y, 3, 3, (255, 210, 90))


def cards():
	sheet = Image.new("RGBA", (768, 768))
	made = [(card_tree, "光の木", TEAL), (card_shaft, "縦穴", RED), (card_carrier, "輸送車", PURPLE), (card_ship, "巡回船", NAVY), (card_pour, "鋳込み", ORANGE), (card_door, "赤い扉", (150, 30, 34))]
	for i, (draw, title, tone) in enumerate(made):
		a = Art(256, 384)
		draw(a, random.Random(40 + i))
		tall = 16 + 25 * len(title)
		a.box(202, 26, 238, 26 + tall, tone, 3, 3)
		a.words(title, 220, 26 + tall / 2 - 25 * (len(title) - 1) / 2, 23, CREAM, upright=True)
		a.box(18, 332, 42, 356, RED, 3)
		a.words("匠", 30, 344, 17, CREAM)
		# The paper's border, over the bleed.
		a.box(0, 0, 256, 384, None, 0, 14, CREAM)
		a.box(13, 13, 243, 371, None, 0, 2.5, INK)
		im = a.done().convert("RGB")
		grain = Image.effect_noise(im.size, 26).convert("RGB")
		sheet.paste(Image.blend(im, grain, 0.055), (i % 3 * 256, i // 3 * 384))
	return sheet.convert("RGB")


# --- Window cards ---------------------------------------------------------------

def capsule(a, x, y, r, tone):
	a.oval(x, y, r, r, tone, 4)
	a.d.pieslice([(x - r) * UP, (y - r) * UP, (x + r) * UP, (y + r) * UP], 0, 180, fill=(250, 248, 240))
	a.path([(x - r, y), (x + r, y)], INK, 4)
	a.oval(x - r * 0.4, y - r * 0.45, r * 0.2, r * 0.13, (255, 255, 255))


def folk(a, x, y, s, skin, hair, coat, hat=None):
	a.box(x - 20 * s, y + 18 * s, x + 20 * s, y + 62 * s, coat, 9 * s, 3)
	a.oval(x, y, 28 * s, 26 * s, skin, 3)
	a.d.pieslice([(x - 29 * s) * UP, (y - 29 * s) * UP, (x + 29 * s) * UP, (y + 23 * s) * UP], 185, 355, fill=hair)
	if hat:
		a.box(x - 34 * s, y - 14 * s, x + 34 * s, y - 7 * s, hat, 3, 2)
		a.box(x - 20 * s, y - 34 * s, x + 20 * s, y - 10 * s, hat, 7 * s, 2)
	for k in (-1, 1):
		a.oval(x + k * 10 * s, y + 5 * s, 3.2 * s, 4.6 * s, INK)
		a.oval(x + k * 17 * s, y + 12 * s, 4 * s, 2.6 * s, (240, 140, 130))


def rat(a, x, y, s):
	a.path([(x + 40 * s, y + 24 * s), (x + 70 * s, y + 30 * s), (x + 82 * s, y + 4 * s)], (222, 150, 160), 6 * s)
	a.oval(x + 12 * s, y + 14 * s, 42 * s, 27 * s, (92, 112, 150), 4)
	for k in (-46, -16):
		a.oval(x + k * s, y - 24 * s, 13 * s, 13 * s, (222, 150, 160), 4)
	a.oval(x - 30 * s, y, 28 * s, 23 * s, (112, 134, 172), 4)
	for k in (-42, -20):
		a.oval(x + k * s, y - 3 * s, 4 * s, 5 * s, (255, 226, 90), 2)
	a.oval(x - 34 * s, y + 9 * s, 5 * s, 4 * s, PINK, 2)
	a.box(x - 39 * s, y + 15 * s, x - 28 * s, y + 25 * s, (255, 250, 236), 1, 2)


def cat(a, x, y, s):
	for k in (-1, 1):
		a.poly([(x + k * 12 * s, y - 28 * s), (x + k * 34 * s, y - 48 * s), (x + k * 36 * s, y - 12 * s)], (250, 246, 236), 4)
	a.oval(x, y + 48 * s, 34 * s, 36 * s, (250, 246, 236), 4)
	a.oval(x, y - 4 * s, 38 * s, 32 * s, (250, 246, 236), 4)
	a.path([(x + 36 * s, y + 34 * s), (x + 48 * s, y - 24 * s)], INK, 24 * s)
	a.path([(x + 36 * s, y + 34 * s), (x + 48 * s, y - 24 * s)], (250, 246, 236), 17 * s)
	for k in (-1, 1):
		a.d.arc([(x + (k * 16 - 8) * s) * UP, (y - 12 * s) * UP, (x + (k * 16 + 8) * s) * UP, (y + 6 * s) * UP], 180, 360, fill=INK, width=round(4 * s * UP))
	a.oval(x, y + 6 * s, 4 * s, 3 * s, PINK)
	a.box(x - 30 * s, y + 24 * s, x + 30 * s, y + 32 * s, RED, 3, 2)
	a.oval(x, y + 58 * s, 14 * s, 20 * s, GOLD, 3)


def inserts():
	paste = [Image.open(OUT / "badges.png").convert("RGBA"), Image.open(OUT / "cards.png").convert("RGBA")]

	def stick(a, source, box, x, y, size, turn=0):
		im = source.crop(box)
		im = im.resize((round(size * UP), round(size * UP * im.height / im.width)), Image.LANCZOS).rotate(turn, expand=True, resample=Image.BICUBIC)
		a.im.alpha_composite(im, (round(x * UP - im.width / 2), round(y * UP - im.height / 2)))
		a.d = ImageDraw.Draw(a.im)

	def one(a):
		folk(a, 78, 126, 1.05, (240, 196, 156), (60, 48, 46), (236, 226, 206))
		folk(a, 178, 128, 1.05, (226, 182, 148), (200, 194, 186), (98, 86, 76), (84, 70, 62))
		folk(a, 128, 146, 1.2, (240, 200, 160), (190, 200, 224), (56, 84, 126))

	def two(a):
		folk(a, 76, 128, 1.05, (242, 200, 168), (120, 74, 48), (110, 128, 84), (204, 88, 74))
		folk(a, 180, 126, 1.05, (134, 88, 62), (40, 32, 30), (58, 84, 116), (70, 58, 50))
		folk(a, 128, 146, 1.2, (232, 180, 146), (44, 36, 36), (146, 34, 30))

	def three(a):
		rat(a, 128, 136, 1.5)

	def four(a):
		for i, (x, y, t) in enumerate(((74, 112, 12), (182, 112, -10), (128, 162, 4))):
			stick(a, paste[0], (i % 3 * 256, 0, i % 3 * 256 + 256, 256), x, y, 96, t)

	def five(a):
		for i, x, t in ((4, 74, 14), (0, 182, -14), (3, 128, 0)):
			stick(a, paste[1], (i % 3 * 256, i // 3 * 384, i % 3 * 256 + 256, i // 3 * 384 + 384), x, 138 if t else 142, 88, t)

	def six(a):
		cat(a, 122, 122, 1.25)

	def seven(a):
		for x, y, c in ((78, 156, PINK), (178, 156, TEAL), (128, 108, GOLD)):
			capsule(a, x, y, 40, c)

	def eight(a):
		a.words("完売", 128, 122, 92, CREAM, 7)

	made = [
		(one, "住人 其の一", (250, 190, 60), (252, 214, 112), RED), (two, "住人 其の二", (72, 176, 180), (112, 204, 200), NAVY),
		(three, "下水の仲間", (126, 196, 96), (164, 216, 124), PURPLE), (four, "街のバッジ", (238, 110, 130), (246, 150, 158), NAVY),
		(five, "名所絵札", (90, 120, 196), (126, 152, 214), RED), (six, "お守り", (238, 84, 70), (246, 122, 92), (190, 34, 60)),
		(seven, "おまけ", (244, 160, 190), (250, 192, 210), TEAL), (eight, "またね", (96, 88, 92), (112, 104, 106), NAVY),
	]
	sheet = Image.new("RGB", (1024, 512))
	for i, (draw, title, a_tone, b_tone, band) in enumerate(made):
		a = Art(256, 256, a_tone)
		a.burst(128, 130, 200, 16, a_tone, b_tone)
		draw(a)
		a.box(-10, 202, 266, 270, band)
		a.path([(0, 202), (256, 202)], CREAM, 4)
		a.words(title, 128, 229, min(40, 220 / len(title)), CREAM)
		a.box(10, 12, 86, 44, RED if band != RED else NAVY, 16, 3, CREAM)
		a.words("1キン", 48, 28, 20, CREAM)
		sheet.paste(a.done().convert("RGB"), (i % 4 * 256, i // 4 * 256))
	return sheet


def cut_font(source: Path) -> None:
	used = {chr(c) for c in range(0x20, 0x7F)}
	for script in (ROOT / "scripts/gacha").glob("*.gd"):
		used |= {c for c in script.read_text(encoding="utf-8") if ord(c) > 0x7F}
	options = subset.Options(layout_features=[], hinting=False, name_IDs=["*"])
	font = subset.load_font(str(source), options)
	missing = sorted(c for c in used if ord(c) > 0x2E7F and ord(c) not in font.getBestCmap())
	if missing:
		print("not in", source.name, "".join(missing))
	cutter = subset.Subsetter(options)
	cutter.populate(text="".join(used))
	cutter.subset(font)
	out = ROOT / "assets/fonts/MochiyPopOne-Gacha.ttf"
	subset.save_font(font, str(out), options)
	print(out.relative_to(ROOT), f"{out.stat().st_size / 1024:.0f} KB")


def main() -> None:
	global FONT
	FONT = sys.argv[1]
	OUT.mkdir(parents=True, exist_ok=True)
	random.seed(1)
	badges().save(OUT / "badges.png")
	cards().save(OUT / "cards.png")
	inserts().save(OUT / "inserts.png")
	cut_font(Path(FONT))


if __name__ == "__main__":
	main()
