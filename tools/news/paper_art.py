#!/usr/bin/env python3
"""Paints the Kawaraban's woodcuts, front pages, signs and ink (scripts/news).

    pip install numpy scipy pillow
    python3 tools/news/paper_art.py <folder with the full fonts in> [name ...]

The fonts are the ones tools/news/fonts.py cuts down. Names: cuts, page,
fronts, strips, sign, paws, splash, type_rack, icon.
"""

import math
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/news"
RNG = np.random.default_rng(4118)
INK = (26, 22, 20)
RED = (176, 40, 24)
PAPER = (205, 191, 158)
FONTS = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(".")


def font(name: str, size: int) -> ImageFont.FreeTypeFont:
	return ImageFont.truetype(str(next(FONTS.glob("*" + name))), size)


MINCHO = "ShipporiMinchoB1-ExtraBold.ttf"
BRUSH = "YujiBoku-Regular.ttf"
BOLD = "OldStandard-Bold.ttf"
FRAKTUR = "UnifrakturMaguntia-Book.ttf"


def noise(h: int, w: int, cell: float) -> np.ndarray:
	small = RNG.random((int(h / cell) + 3, int(w / cell) + 3)).astype(np.float32)
	return np.clip(ndimage.zoom(small, cell, order=1)[:h, :w], 0, 1)


def fbm(h: int, w: int, cell: float) -> np.ndarray:
	total = sum(noise(h, w, max(cell / 2**k, 1.5)) * 0.5**k for k in range(4))
	return (total - total.min()) / np.ptp(total)


def paper(h: int, w: int, tone=PAPER) -> np.ndarray:
	"""Cheap pulp, gone brown at the edges and spotted all over."""
	y, x = np.mgrid[0:h, 0:w].astype(np.float32)
	edge = np.minimum(np.minimum(x, w - x), np.minimum(y, h - y)) / min(h, w)
	level = 0.9 + 0.12 * fbm(h, w, 90) - 0.2 * np.exp(-edge * 22) * (0.4 + fbm(h, w, 50))
	fibres = ndimage.gaussian_filter(RNG.random((h, w)).astype(np.float32), (0.5, 4)) - 0.5
	return np.clip(np.asarray(tone, np.float32) * (level + fibres * 0.35)[..., None], 0, 255)


def press(base: np.ndarray, mask: np.ndarray, color, strength=0.93) -> np.ndarray:
	"""Prints a mask (0..1) in one colour: patchy, a little spread, a little missed."""
	h, w = mask.shape
	worn = np.clip(0.72 + 0.5 * fbm(h, w, 40), 0, 1) * (RNG.random((h, w)) > 0.012)
	a = ndimage.gaussian_filter(mask * worn, 0.5) * strength
	return base * (1 - a[..., None]) + np.asarray(color, np.float32) * a[..., None]


def wobble(mask: np.ndarray, amount: float, cell: float) -> np.ndarray:
	"""A knife's line, not a ruler's."""
	h, w = mask.shape
	y, x = np.mgrid[0:h, 0:w].astype(np.float32)
	return ndimage.map_coordinates(mask, [y + (noise(h, w, cell) - 0.5) * amount, x + (noise(h, w, cell) - 0.5) * amount], order=1)


# --- Woodcuts ---------------------------------------------------------------

W, H = 960, 720


class Block:
	"""Three blocks: ink, tone (hatched grey) and red."""

	def __init__(self) -> None:
		self.layers = {k: Image.new("L", (W, H), 0) for k in ("tone", "red", "ink")}
		self.pens = {k: ImageDraw.Draw(v) for k, v in self.layers.items()}

	def poly(self, layer, pts, fill=255):
		self.pens[layer].polygon([tuple(p) for p in pts], fill=fill)

	def oval(self, layer, cx, cy, rx, ry=None, fill=255, width=0):
		ry = ry or rx
		box = (cx - rx, cy - ry, cx + rx, cy + ry)
		if width:
			self.pens[layer].ellipse(box, outline=fill, width=width)
		else:
			self.pens[layer].ellipse(box, fill=fill)

	def line(self, layer, pts, width, fill=255):
		pts = [tuple(p) for p in pts]
		self.pens[layer].line(pts, fill=fill, width=width, joint="curve")
		r = width / 2
		for x, y in (pts[0], pts[-1]):
			self.pens[layer].ellipse((x - r, y - r, x + r, y + r), fill=fill)

	def stroke(self, layer, pts, widths, fill=255):
		"""A line through points that swells and thins."""
		pts = np.array(pts, float)
		t = np.linspace(0, 1, len(pts))
		tt = np.linspace(0, 1, 160)
		k = min(3, len(pts) - 1)
		from scipy.interpolate import make_interp_spline
		curve = make_interp_spline(t, pts, k=k)(tt)
		wide = np.interp(tt, np.linspace(0, 1, len(widths)), widths)
		for (x, y), r in zip(curve, wide / 2):
			self.pens[layer].ellipse((x - r, y - r, x + r, y + r), fill=fill)

	def white(self, fn):
		"""Cuts away from every block."""
		for layer in self.layers:
			fn(layer)

	def rays(self, cx, cy, inner, count, width, layer="ink"):
		for i in range(count):
			a = math.tau * (i + RNG.uniform(-0.2, 0.2)) / count
			r = inner * RNG.uniform(1.0, 1.25)
			half = width * RNG.uniform(0.4, 1.0) / 900
			self.poly(layer, [(cx + math.cos(a) * r, cy + math.sin(a) * r), (cx + math.cos(a - half) * 1200, cy + math.sin(a - half) * 1200), (cx + math.cos(a + half) * 1200, cy + math.sin(a + half) * 1200)])

	def printed(self) -> Image.Image:
		base = paper(H, W, (214, 201, 168))
		grain = ndimage.gaussian_filter(RNG.random((H, W)).astype(np.float32), (1.2, 40))
		grain = (grain - grain.min()) / np.ptp(grain)
		get = lambda k: wobble(np.asarray(self.layers[k], np.float32) / 255, 7, 12)
		tone = get("tone") * (0.75 + 0.5 * grain)
		out = press(base, np.clip(tone, 0, 1) * 0.62, (92, 98, 104))
		red = np.roll(get("red"), (3, 4), (0, 1))
		out = press(out, red * np.clip(0.6 + 0.8 * grain, 0, 1), RED)
		out = press(out, get("ink") * np.clip(0.72 + 0.7 * grain, 0, 1), INK, 0.97)
		img = Image.fromarray(out.astype(np.uint8))
		d = ImageDraw.Draw(img)
		d.rectangle((14, 14, W - 15, H - 15), outline=INK, width=9)
		return img.resize((W // 2, H // 2), Image.LANCZOS)


def tone_fade(b: Block, top: float, bottom: float, y0=0, y1=H):
	"""Bokashi: a wash wiped lighter down the block."""
	a = np.asarray(b.layers["tone"], np.float32).copy()
	ramp = np.interp(np.arange(H), [y0, y1], [top, bottom], left=0 if y0 else top, right=0 if y1 < H else bottom)
	a = np.maximum(a, ramp[:, None])
	b.layers["tone"] = Image.fromarray(a.astype(np.uint8))
	b.pens["tone"] = ImageDraw.Draw(b.layers["tone"])


def cut_tower(b):
	"""Straight up the shaft."""
	cx, cy = 500, 330
	b.oval("red", cx, cy, 74)
	for i in range(11):
		s = 105 * 1.27**i
		b.pens["ink"].rectangle((cx - s, cy - s * 0.8, cx + s, cy + s * 0.8), outline=255, width=int(3 + i * 1.6))
		if i == 10:
			continue
		m = s * 1.13
		n = 7
		for k in range(n):
			for sx, sy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
				if RNG.random() < 0.25:
					continue
				u = (k + 0.5) / n * 2 - 1
				x = cx + (sx * m if sx else u * s)
				y = cy + (sy * m if sy else u * s) * 0.8
				r = s * 0.045
				layer = "red" if RNG.random() < 0.08 else "ink"
				b.pens[layer].rectangle((x - r * (1 if sx else 1.5), y - r * (1.5 if sx else 1), x + r * (1 if sx else 1.5), y + r * (1.5 if sx else 1)), fill=255)
	for sx, sy in ((1, 1), (-1, 1), (1, -1), (-1, -1)):
		b.line("ink", [(cx + sx * 105, cy + sy * 84), (cx + sx * 1300, cy + sy * 1040)], 13)
	# A bridge, and something coming down.
	b.poly("ink", [(0, 520), (960, 470), (960, 500), (0, 556)])
	for x in range(20, 960, 34):
		b.line("ink", [(x, 520 - x * 0.052), (x, 484 - x * 0.052)], 5)
	b.line("ink", [(0, 484), (960, 434)], 6)
	tone_fade(b, 200, 40)


def cut_thief(b):
	b.oval("red", 700, 220, 130)
	tone_fade(b, 210, 0, 0, 520)
	for i in range(12):
		y = 180 + i * 38 + RNG.uniform(-8, 8)
		b.stroke("ink", [(20, y), (250 + RNG.uniform(-90, 60), y + 4)], [2, 9, 1])
	# Roofs behind, one step up at a time.
	for x, y in ((0, 610), (240, 585), (520, 600), (770, 570)):
		b.poly("ink", [(x - 20, y + 60), (x + 30, y), (x + 230, y), (x + 280, y + 60)])
	b.pens["ink"].rectangle((0, 640, W, H), fill=255)
	# Legs, body, arm, head in its scarf, and the sack.
	b.stroke("ink", [(520, 430), (600, 470), (690, 450), (730, 520)], [74, 62, 44, 34])
	b.stroke("ink", [(730, 520), (775, 510)], [30, 20])
	b.stroke("ink", [(505, 430), (450, 510), (370, 520), (320, 580)], [74, 60, 42, 30])
	b.stroke("ink", [(320, 580), (300, 545)], [28, 18])
	b.stroke("ink", [(500, 440), (530, 350), (580, 285)], [90, 108, 80])
	b.stroke("ink", [(575, 300), (640, 350), (700, 320)], [40, 34, 26])
	b.oval("ink", 620, 225, 52, 56)
	b.stroke("ink", [(580, 240), (520, 215), (455, 235)], [40, 26, 8])
	b.stroke("ink", [(580, 225), (530, 185), (480, 180)], [30, 18, 6])
	b.poly("ink", [(612, 205), (672, 208), (668, 232), (612, 230)], 0)
	b.oval("ink", 652, 219, 7)
	b.oval("ink", 420, 330, 118, 104)
	b.stroke("ink", [(480, 270), (560, 262)], [60, 26])
	for r in (70, 45):
		b.pens["ink"].arc((420 - r, 330 - r, 420 + r, 330 + r), 120, 250, fill=0, width=7)


def cut_fist(b):
	cx, cy = 470, 350
	b.rays(cx, cy, 300, 64, 46)
	b.poly("red", [(cx + math.cos(i * math.tau / 24) * (330 if i % 2 else 235), cy + math.sin(i * math.tau / 24) * (300 if i % 2 else 215)) for i in range(24)])
	def part(box, r):
		b.white(lambda l: b.pens[l].rounded_rectangle(box, r, fill=0))
		b.pens["ink"].rounded_rectangle(box, r, outline=255, width=13)
	part((355, 470, 600, 760), 26)
	for y in range(505, 720, 30):
		b.line("ink", [(362, y + 14), (592, y)], 9)
	part((320, 210, 640, 500), 70)
	for i in range(4):
		part((312 + i * 84, 168 - (10 if i in (1, 2) else 0), 402 + i * 84, 372), 40)
		b.stroke("ink", [(332 + i * 84, 236), (380 + i * 84, 236)], [2, 8, 2])
	part((300, 340, 545, 432), 46)
	b.stroke("ink", [(330, 386), (345, 362), (372, 356)], [3, 7, 2])
	for i in range(9):
		b.stroke("ink", [(560 + i * 8, 400 + i * 3), (610 + i * 2, 470 + i)], [1, 5, 1])


def cut_water(b):
	tone_fade(b, 150, 10, 0, 420)
	# Seigaiha: wave on wave.
	r = 78
	for row in range(8):
		y = 440 + row * 38
		for col in range(-1, 9):
			x = col * r * 2 * 0.86 + (row % 2) * r * 0.86
			for l in ("ink", "tone"):
				b.oval(l, x, y + r, r, fill=0)
			for k, w in ((1.0, 9), (0.74, 7), (0.48, 6), (0.24, 5)):
				b.oval("ink", x, y + r, r * k, width=w)
			if (row * 3 + col) % 5 == 0:
				b.oval("tone", x, y + r, r * 0.95)
	# The tap, and what's coming out of it.
	b.poly("ink", [(0, 120), (430, 120), (430, 180), (0, 180)])
	b.pens["ink"].rounded_rectangle((390, 105, 520, 200), 30, fill=255)
	b.poly("ink", [(440, 190), (512, 190), (506, 275), (446, 275)])
	b.pens["ink"].rectangle((436, 268, 516, 292), fill=255)
	b.pens["ink"].rectangle((446, 52, 466, 112), fill=255)
	b.pens["ink"].rounded_rectangle((372, 34, 540, 62), 14, fill=255)
	for x in (40, 130, 220, 310):
		b.line("ink", [(x, 134), (x + 60, 134)], 7, 0)
	b.stroke("red", [(476, 330), (476, 350), (476, 380)], [6, 34, 56])
	b.oval("red", 476, 388, 32)
	for k in (1, 2):
		b.oval("ink", 476, 470, 50 * k, 14 * k, width=7)


def cut_lamp(b):
	b.pens["ink"].rectangle((0, 0, W, H), fill=255)
	cx, cy = 480, 300
	for i in range(30):
		a = math.tau * i / 30
		b.poly("ink", [(cx, cy), (cx + math.cos(a) * 900, cy + math.sin(a) * 900), (cx + math.cos(a + 0.05) * 900, cy + math.sin(a + 0.05) * 900)], 0)
	b.oval("ink", cx, cy, 250, 240, 0)
	b.oval("tone", cx, cy, 250, 240, 90)
	b.oval("tone", cx, cy, 200, 192, 0)
	b.line("ink", [(cx, 0), (cx, 150)], 12)
	b.oval("red", cx, cy, 122, 140)
	for k in range(-4, 5):
		y = cy + k * 30
		w = 122 * math.sqrt(max(1 - (k * 30 / 140) ** 2, 0.02))
		b.stroke("ink", [(cx - w, y - 4), (cx, y + 8), (cx + w, y - 4)], [7, 5, 7])
	for y in (150, 430):
		b.pens["ink"].rounded_rectangle((cx - 62, y - 8, cx + 62, y + 24), 8, fill=255)
	b.line("ink", [(cx, 454), (cx, 520)], 9)
	# People, looking up.
	for x, s in ((90, 1.0), (215, 0.86), (330, 0.7), (640, 0.72), (755, 0.92), (880, 1.05)):
		b.oval("ink", x, 590 - 60 * s, 46 * s + 7, 50 * s + 7, 0)
		b.oval("ink", x, 590 - 60 * s, 46 * s)
		b.pens["ink"].rounded_rectangle((x - 82 * s - 7, 600 - 7, x + 82 * s + 7, 800), 50, fill=0)
		b.pens["ink"].rounded_rectangle((x - 82 * s, 600, x + 82 * s, 800), 48, fill=255)


def cut_rat(b):
	tone_fade(b, 0, 190, 330, H)
	b.oval("red", 250, 190, 105)
	b.stroke("ink", [(250, 545), (150, 520), (70, 590), (110, 660), (300, 650), (420, 668)], [34, 24, 18, 14, 9, 3])
	b.stroke("ink", [(300, 520), (400, 390), (560, 400), (690, 450)], [150, 270, 250, 130])
	b.stroke("ink", [(690, 440), (780, 455), (860, 505)], [150, 116, 26])
	b.oval("ink", 700, 350, 44, 52)
	b.oval("ink", 704, 354, 22, 28, 0)
	b.oval("red", 704, 354, 20, 26)
	for i in range(26):
		t = i / 25
		x = 250 + t * 430
		y = 470 - 190 * math.sin(math.pi * (0.12 + t * 0.7))
		b.poly("ink", [(x, y + 60), (x - 46 - 20 * math.sin(i * 2.1), y - 40 - 16 * math.cos(i * 1.7)), (x + 30, y + 60)])
	for x, dx in ((330, -20), (420, 24), (620, -10), (700, 30)):
		b.stroke("ink", [(x, 500), (x + dx, 620), (x + dx + 46, 636)], [58, 30, 12])
	b.oval("ink", 782, 436, 17, 14, 0)
	b.oval("red", 782, 436, 13, 11)
	for k in range(4):
		b.stroke("ink", [(840, 498), (900, 480 + k * 18), (940, 470 + k * 34)], [4, 3, 1])
	b.poly("ink", [(832, 512), (842, 548), (852, 512)])
	for k in range(26):
		x, y = 380 + (k * 53) % 320, 380 + (k * 37) % 150
		b.stroke("ink", [(x, y), (x - 26, y + 9)], [1, 5, 1], 0)


def cut_crown(b):
	b.rays(480, 300, 270, 40, 60, "red")
	b.white(lambda l: b.oval(l, 480, 300, 268, fill=0))
	pts = [(270, 420), (235, 170), (370, 290), (480, 110), (590, 290), (725, 170), (690, 420)]
	b.poly("ink", pts)
	b.poly("ink", [(308, 392), (284, 252), (378, 336), (480, 180), (582, 336), (676, 252), (652, 392)], 0)
	b.poly("tone", [(308, 392), (284, 252), (378, 336), (480, 180), (582, 336), (676, 252), (652, 392)], 200)
	for x, y in ((235, 160), (480, 100), (725, 160)):
		b.oval("ink", x, y, 27)
		b.oval("red", x, y, 15)
		b.oval("ink", x, y, 15, fill=0)
	b.pens["ink"].rectangle((262, 412, 698, 452), fill=255)
	# The barbell, bending a bit.
	b.stroke("ink", [(60, 590), (480, 556), (900, 590)], [22, 22, 22])
	for s in (-1, 1):
		for d, h in ((250, 120), (300, 100), (346, 70)):
			x = 480 + s * d
			b.pens["ink"].rounded_rectangle((x - 20, 572 - h, x + 20, 572 + h), 12, fill=255)
			b.line("ink", [(x - 7, 572 - h + 20), (x - 7, 572 + h - 20)], 5, 0)


def cut_foundry(b):
	tone_fade(b, 230, 60)
	b.white(lambda l: b.poly(l, [(560, 0), (960, 0), (960, 260)], 0))
	# The ladle, tipped, and what's in it.
	b.poly("ink", [(170, 150), (470, 90), (540, 300), (440, 390), (290, 420), (190, 340)])
	b.poly("ink", [(196, 176), (452, 124), (458, 146), (204, 200)], 0)
	b.poly("red", [(196, 176), (452, 124), (458, 146), (204, 200)])
	b.stroke("ink", [(170, 160), (250, -20)], [18, 18])
	b.stroke("ink", [(470, 96), (330, -20)], [18, 18])
	b.stroke("red", [(500, 120), (560, 190), (590, 350), (596, 560)], [44, 52, 44, 40])
	for x in (250, 330, 410):
		b.stroke("ink", [(x, 210), (x + 24, 370)], [3, 8, 2], 0)
	b.poly("ink", [(440, 560), (760, 560), (720, 690), (480, 690)])
	b.poly("red", [(470, 560), (730, 560), (724, 582), (476, 582)])
	for k in range(26):
		a = RNG.uniform(-math.pi, 0)
		r = RNG.uniform(60, 250)
		x, y = 596 + math.cos(a) * r, 550 + math.sin(a) * r * 0.9
		b.stroke("red", [(x, y), (x + math.cos(a) * 22, y + math.sin(a) * 22)], [3, 9, 2])
	b.stroke("ink", [(860, 720), (850, 520), (820, 440)], [120, 110, 70])
	b.oval("ink", 820, 380, 46, 50)
	b.stroke("ink", [(770, 366), (870, 352)], [18, 18])
	b.stroke("ink", [(830, 480), (730, 500), (640, 440)], [44, 34, 18])


def cut_shaft(b):
	b.pens["ink"].rectangle((0, 330, W, H), fill=255)
	for y in range(360, 720, 34):
		b.stroke("ink", [(0, y + 6), (240, y - 8), (330, y + 8)], [2, 8, 3], 0)
		b.stroke("ink", [(630, y), (760, y + 14), (960, y - 6)], [2, 8, 3], 0)
	b.pens["ink"].rectangle((370, 330, 590, H), fill=0)
	b.pens["tone"].rectangle((370, 330, 590, H), fill=210)
	b.oval("red", 780, 150, 90)
	for s in (-1, 1):
		b.line("ink", [(480 + s * 40, 90), (480 + s * 200, 340)], 20)
		b.line("ink", [(480 + s * 40, 90), (480 + s * 110, 340)], 13)
	for y, w in ((180, 100), (260, 150)):
		b.line("ink", [(480 - w, y), (480 + w, y)], 12)
	b.oval("ink", 480, 90, 74, width=14)
	for i in range(8):
		a = i * math.pi / 4
		b.line("ink", [(480, 90), (480 + math.cos(a) * 70, 90 + math.sin(a) * 70)], 7)
	b.line("ink", [(480, 160), (480, 470)], 8)
	b.pens["ink"].rectangle((410, 470, 550, 640), fill=255)
	b.pens["ink"].rectangle((424, 490, 536, 626), fill=0)
	b.pens["tone"].rectangle((424, 490, 536, 626), fill=0)
	for x in (448, 482, 514):
		b.oval("ink", x, 532, 15)
		b.pens["ink"].rounded_rectangle((x - 18, 550, x + 18, 630), 12, fill=255)
	b.oval("red", 482, 508, 9)


def cut_hand(b):
	tone_fade(b, 0, 170, 300, H)
	b.oval("red", 240, 190, 105)
	# Somebody tall, somebody small, going the same way.
	def person(x, y, s):
		b.oval("ink", x, y - 330 * s, 52 * s, 56 * s)
		b.poly("ink", [(x - 60 * s, y - 262 * s), (x + 60 * s, y - 262 * s), (x + 112 * s, y - 20 * s), (x - 112 * s, y - 20 * s)])
		b.stroke("ink", [(x - 40 * s, y - 40 * s), (x - 52 * s, y + 40 * s)], [40 * s, 30 * s])
		b.stroke("ink", [(x + 40 * s, y - 40 * s), (x + 66 * s, y + 34 * s)], [40 * s, 30 * s])
		b.line("ink", [(x - 82 * s, y - 150 * s), (x + 82 * s, y - 150 * s)], int(20 * s), 0)
	person(430, 600, 1.28)
	person(690, 610, 0.72)
	b.stroke("ink", [(490, 290), (560, 380), (610, 440)], [46, 36, 26])
	b.stroke("ink", [(610, 440), (650, 450), (680, 470)], [24, 24, 28])
	b.stroke("ink", [(730, 460), (800, 430)], [26, 14])
	b.line("ink", [(800, 432), (846, 250)], 4)
	b.oval("red", 850, 205, 46, 52)
	b.stroke("ink", [(0, 650), (400, 640), (960, 655)], [14, 8, 14])
	for i in range(14):
		x = 30 + i * 68
		b.stroke("ink", [(x, 676 + (i % 3) * 10), (x + 40, 674 + (i % 3) * 10)], [1, 6, 1])


def cut_bun(b):
	tone_fade(b, 170, 20, 0, 420)
	for x in (300, 470, 640):
		b.white(lambda l, x=x: b.stroke(l, [(x, 280), (x - 56, 200), (x + 50, 130), (x - 26, 30)], [44, 52, 40, 8], 0))
		b.stroke("ink", [(x, 280), (x - 56, 200), (x + 50, 130), (x - 26, 30)], [3, 11, 8, 2])
	b.white(lambda l: b.oval(l, 480, 440, 240, 170, 0))
	b.oval("ink", 480, 440, 240, 170, width=13)
	for i in range(13):
		a = math.pi + math.pi * (i + 0.5) / 13
		b.stroke("ink", [(480 + math.cos(a) * 24, 300 + math.sin(a) * 10), (480 + math.cos(a) * 100, 350 + math.sin(a) * 40), (480 + math.cos(a) * 186, 430 + math.sin(a) * 90)], [12, 7, 1])
	b.oval("red", 480, 296, 22, 16)
	b.pens["ink"].rounded_rectangle((170, 500, 790, 670), 26, fill=255)
	b.pens["ink"].rectangle((192, 520, 768, 540), fill=0)
	for x in range(200, 770, 26):
		b.line("ink", [(x, 560), (x + 14, 650)], 6, 0)
		b.line("ink", [(x + 14, 560), (x, 650)], 4, 0)


def cut_cat(b):
	b.oval("red", 480, 300, 250)
	b.stroke("ink", [(470, 660), (460, 520), (480, 400), (500, 330)], [330, 320, 220, 160])
	b.oval("ink", 505, 240, 112, 96)
	for s in (-1, 1):
		b.poly("ink", [(505 + s * 100, 220), (505 + s * 92, 96), (505 + s * 22, 156)])
	b.stroke("ink", [(590, 640), (770, 650), (830, 520), (760, 430), (800, 360)], [54, 50, 44, 36, 20])
	for s in (-1, 1):
		b.oval("ink", 505 + s * 44, 236, 25, 17, 0)
		b.oval("ink", 505 + s * 44, 236, 6, 16)
	b.poly("ink", [(493, 268), (517, 268), (505, 282)], 0)
	for s in (-1, 1):
		for k in range(3):
			b.stroke("ink", [(505 + s * 40, 278 + k * 9), (505 + s * 90, 270 + k * 16)], [2, 4, 1], 0)
			b.stroke("ink", [(505 + s * 108, 266 + k * 18), (505 + s * 190, 250 + k * 30)], [4, 3, 1])
	b.pens["ink"].rectangle((0, 668, W, H), fill=255)
	for i in range(5):
		paw(b.pens["ink"], 90 + i * 74, 622 - i * 28 + (i % 2) * 34, 22, 0.6, 255)


def paw(d, x, y, r, turn, fill):
	d.ellipse((x - r, y - r * 0.8, x + r, y + r * 0.8), fill=fill)
	for k in range(4):
		a = -math.pi / 2 + turn + (k - 1.5) * 0.55
		px, py = x + math.cos(a) * r * 1.55, y + math.sin(a) * r * 1.5
		q = r * 0.42
		d.ellipse((px - q, py - q, px + q, py + q), fill=fill)


def cut_voice(b):
	b.oval("red", 300, 360, 190)
	b.line("ink", [(300, 380), (300, 720)], 26)
	b.poly("ink", [(180, 320), (270, 300), (520, 170), (520, 550), (270, 420), (180, 400)])
	b.oval("ink", 520, 360, 62, 192)
	b.oval("ink", 528, 360, 40, 160, 0)
	b.oval("tone", 528, 360, 40, 160, 220)
	b.oval("ink", 520, 360, 17, 46)
	for x in (300, 370, 440):
		b.stroke("ink", [(x, 350 - (x - 260) * 0.35), (x + 40, 330 - (x - 260) * 0.45)], [3, 9, 2], 0)
	for i, r in enumerate((120, 190, 260, 330, 400)):
		b.pens["ink"].arc((560 - r, 360 - r, 560 + r, 360 + r), -34, 34, fill=255, width=22 - i * 3)
	tone_fade(b, 150, 0, 0, 300)


def cut_gun(b):
	b.rays(760, 270, 150, 42, 50)
	b.poly("red", [(760 + math.cos(i * math.tau / 18) * (170 if i % 2 else 80), 270 + math.sin(i * math.tau / 18) * (150 if i % 2 else 70)) for i in range(18)])
	b.white(lambda l: b.poly(l, [(90, 190), (660, 190), (660, 400), (440, 420), (360, 690), (110, 690)], 0))
	b.pens["ink"].rounded_rectangle((130, 210, 650, 318), 12, fill=255)
	b.pens["ink"].rectangle((640, 236, 680, 292), fill=255)
	b.poly("ink", [(150, 318), (330, 318), (300, 460), (290, 650), (120, 650), (160, 470)])
	b.pens["ink"].rounded_rectangle((316, 316, 470, 430), 34, outline=255, width=20)
	b.stroke("ink", [(376, 330), (366, 370), (384, 400)], [20, 16, 8])
	b.poly("ink", [(156, 212), (176, 176), (206, 212)])
	b.line("ink", [(330, 240), (620, 240)], 7, 0)
	for k in range(6):
		b.line("ink", [(160 + k * 14, 226), (160 + k * 14, 300)], 5, 0)
		b.line("ink", [(170 - k * 5, 480 + k * 28), (276, 470 + k * 28)], 6, 0)


CUTS = ["tower", "thief", "fist", "water", "lamp", "rat", "crown", "foundry", "shaft", "hand", "bun", "cat", "voice", "gun"]


def cuts() -> None:
	(OUT / "cuts").mkdir(parents=True, exist_ok=True)
	for name in CUTS:
		b = Block()
		globals()["cut_" + name](b)
		b.printed().save(OUT / "cuts" / f"{name}.jpg", quality=84)


# --- Paper ------------------------------------------------------------------

def page() -> None:
	"""The sheet NewsReader prints on: opened out, with its folds."""
	h, w = 672, 1160
	img = paper(h, w, (212, 199, 167))
	y, x = np.mgrid[0:h, 0:w].astype(np.float32)
	for d, strength in ((x - w / 2, 0.24), (y - h / 2, 0.09)):
		img *= (1 - strength * np.exp(-np.abs(d) / 7) - strength * 0.5 * np.exp(-np.abs(d) / 46))[..., None]
		img += (14 * strength * 4 * np.exp(-((d + 9) ** 2) / 30))[..., None]
	# What's on the other side, showing through.
	ghost = np.zeros((h, w), np.float32)
	for cx in range(40, w - 40, 26):
		if abs(cx - w / 2) < 30:
			continue
		for cy in range(50, h - 50, 13):
			if RNG.random() < 0.75:
				ghost[cy:cy + 7, cx:cx + 9] = RNG.uniform(0.3, 1)
	ghost = ndimage.gaussian_filter(ghost, 2.4)
	img *= (1 - 0.07 * ghost)[..., None]
	Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).save(OUT / "page.jpg", quality=86)


def upright(d: ImageDraw.ImageDraw, words: str, x: float, y: float, size: int, name=MINCHO, fill=255, gap=1.02) -> None:
	f = font(name, size)
	for i, c in enumerate(words):
		d.text((x, y + size * (i * gap + 0.5)), c, font=f, fill=fill, anchor="mm")


def stories() -> list[tuple[str, str]]:
	text = (ROOT / "scripts/news/news_stories.gd").read_text(encoding="utf-8")
	return re.findall(r'"kanji": "([^"]+)", "art": "([^"]+)"', text)


FRONTS = [("昇降機", "tower", "LIFTS STILL OUT"), ("値上", "water", "WATER UP AGAIN"), ("怪力", "crown", "KING LIFTS IT"), ("行方不明", "cat", "CAT AT LARGE"), ("停電", "lamp", "LIGHTS OUT"), ("大鼠", "rat", "BIG AS DOGS")]


def front(kanji: str, art: str, head: str, w=512, h=704) -> Image.Image:
	"""A front page for the shop's racks and walls, read from across the room."""
	base = paper(h, w)
	ink = Image.new("L", (w, h), 0)
	d = ImageDraw.Draw(ink)
	d.rectangle((14, 14, w - 15, h - 15), outline=255, width=3)
	# The masthead goes top right, as it always has.
	d.rectangle((w - 118, 24, w - 26, 232), fill=255)
	upright(d, "瓦版", w - 72, 32, 88, BRUSH, 0)
	d.text((30, 32), "The Daily Tile", font=font(FRAKTUR, 54), fill=255)
	d.line((30, 100, w - 134, 100), fill=255, width=5)
	d.line((30, 109, w - 134, 109), fill=255, width=2)
	size = min(118, int(330 / len(kanji)))
	upright(d, kanji, w - 72, 250, size)
	hf = font(BOLD, 10)
	size_h = 60
	while hf.getlength(head) < w - 170 and size_h > 0:
		hf = font(BOLD, hf.size + 1)
	d.text((30, 118), head, font=hf, fill=255)
	top = 118 + int(hf.size * 1.12)
	cut_w = w - 164
	cut_h = int(cut_w * 0.75)
	# Columns of type, small enough that it's only a texture.
	def columns(x0, y0, x1, y1):
		x = x1 - 8
		while x > x0:
			y = y0
			while y < y1 - 6:
				if RNG.random() < 0.06:
					y += 8
				d.rectangle((x - 5, y, x, y + 6), fill=int(RNG.uniform(120, 215)))
				if RNG.random() < 0.5:
					d.point((x - 3, y + 3), 0)
				y += 8.5
			x -= 11
	columns(30, top + cut_h + 20, w - 134, h - 32)
	columns(w - 126, max(270 + int(size * 1.02 * len(kanji)), 480), w - 26, h - 32)
	img = press(base, np.asarray(ink, np.float32) / 255, INK)
	out = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))
	pic = Image.open(OUT / "cuts" / f"{art}.jpg").resize((cut_w, cut_h), Image.LANCZOS)
	out.paste(pic, (30, top + 8))
	return out


def fronts() -> None:
	"""Six front pages on one sheet, three by two."""
	sheet = Image.new("RGB", (512 * 3, 704 * 2))
	for i, spec in enumerate(FRONTS):
		sheet.paste(front(*spec), (i % 3 * 512, i // 3 * 704))
	sheet.resize((1152, 1056), Image.LANCZOS).save(OUT / "fronts.jpg", quality=84)


STRIPS = [("号外", 0), ("昇降機止", 1), ("王者怪力", 2), ("水値上", 0), ("猫逃走", 1), ("大鼠出没", 2), ("停電", 1), ("三階爆音", 0)]


def strips() -> None:
	"""Eight upright headline bills, side by side."""
	w, h = 160, 640
	sheet = Image.new("RGB", (w * len(STRIPS), h))
	for i, (words, kind) in enumerate(STRIPS):
		back, fore = [((212, 199, 167), INK), (INK, (222, 210, 180)), ((158, 36, 22), (226, 214, 184))][kind]
		ink = Image.new("L", (w, h), 0)
		d = ImageDraw.Draw(ink)
		d.rectangle((8, 8, w - 9, h - 9), outline=255, width=4)
		size = min(138, int((h - 60) / len(words) / 1.02))
		upright(d, words, w / 2, (h - size * 1.02 * len(words)) / 2, size, BRUSH if words == "号外" else MINCHO)
		img = press(paper(h, w, back), wobble(np.asarray(ink, np.float32) / 255, 2, 14), fore)
		sheet.paste(Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)), (i * w, 0))
	sheet.save(OUT / "strips.jpg", quality=86)


def sign() -> None:
	"""The board over the shop: the old PRINT SHOP one, burnt, painted over."""
	h, w = 320, 1920
	y, x = np.mgrid[0:h, 0:w].astype(np.float32)
	grain = ndimage.gaussian_filter(RNG.random((h, w)).astype(np.float32), (0.8, 60))
	grain = (grain - grain.min()) / np.ptp(grain)
	img = np.asarray((46, 38, 33), np.float32) * (0.55 + 0.75 * grain)[..., None]
	for k in range(1, 4):
		img *= (1 - 0.8 * np.exp(-np.abs(y - k * h / 4) / 2.2))[..., None]
	# What it used to say.
	old = Image.new("L", (w, h), 0)
	ImageDraw.Draw(old).text((w / 2 + 330, h / 2), "PRINT SHOP", font=font(BOLD, 250), fill=255, anchor="mm")
	a = np.asarray(old, np.float32) / 255 * (fbm(h, w, 60) > 0.42) * 0.3
	img = img * (1 - a[..., None]) + np.asarray((74, 100, 120), np.float32) * a[..., None]
	# Charred from the right-hand end.
	char = np.clip((x / w - 0.5) * 1.6 + (fbm(h, w, 120) - 0.5) * 1.1, 0, 1)
	img *= (1 - 0.72 * char)[..., None]
	paint = Image.new("L", (w, h), 0)
	d = ImageDraw.Draw(paint)
	for i, c in enumerate("瓦版"):
		d.text((330 + i * 290, h / 2 - 8), c, font=font(BRUSH, 290), fill=255, anchor="mm")
	d.text((800, 122), "KAWARABAN", font=font(BOLD, 128), fill=255, anchor="lm")
	d.text((806, 236), "The Daily Tile", font=font(FRAKTUR, 104), fill=255, anchor="lm")
	d.text((1478, 244), "still wet", font=font("OldStandard-Italic.ttf", 50), fill=255, anchor="lm")
	bristle = ndimage.gaussian_filter(RNG.random((h, w)).astype(np.float32), (0.8, 11))
	bristle = (bristle - bristle.min()) / np.ptp(bristle)
	a = wobble(np.asarray(paint, np.float32) / 255, 3, 16) * np.clip(0.35 + 1.3 * bristle, 0, 1) * np.clip(1.5 - fbm(h, w, 30), 0.3, 1)
	img = img * (1 - a[..., None]) + np.asarray((226, 212, 178), np.float32) * a[..., None]
	seal = Image.new("L", (w, h), 0)
	d = ImageDraw.Draw(seal)
	d.rounded_rectangle((60, 46, 168, 270), 16, fill=255)
	d.rounded_rectangle((1690, 66, 1856, 250), 20, fill=255)
	upright(d, "新聞", 114, 58, 98, MINCHO, 0)
	d.text((1773, 156), "筆", font=font(BRUSH, 150), fill=0, anchor="mm")
	a = wobble(np.asarray(seal, np.float32) / 255, 4, 20) * np.clip(1.4 - fbm(h, w, 24) * 0.9, 0, 1) * 0.95
	img = img * (1 - a[..., None]) + np.asarray((186, 40, 22), np.float32) * a[..., None]
	Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).save(OUT / "sign.jpg", quality=88)


def see_through(name: str, mask: np.ndarray, color) -> None:
	h, w = mask.shape
	img = np.zeros((h, w, 4), np.uint8)
	img[..., :3] = color
	img[..., 3] = (np.clip(mask, 0, 1) * 235).astype(np.uint8)
	Image.fromarray(img).save(OUT / f"{name}.png")


def paws() -> None:
	"""Where the cat went."""
	img = Image.new("L", (1024, 256), 0)
	d = ImageDraw.Draw(img)
	for i in range(11):
		paw(d, 50 + i * 92, 128 + (34 if i % 2 else -34) + 14 * math.sin(i * 0.9), 20, math.pi / 2 + 0.1 * math.sin(i), int(255 * (1 - i * 0.07)))
	see_through("paws", wobble(np.asarray(img, np.float32) / 255, 4, 9) * (0.6 + 0.5 * fbm(256, 1024, 18)), (14, 12, 14))


def splash() -> None:
	"""Ink on a floor, over years."""
	s = 512
	img = Image.new("L", (s, s), 0)
	d = ImageDraw.Draw(img)
	for _ in range(130):
		a, r = RNG.uniform(0, math.tau), abs(RNG.normal(0, 105))
		q = max(RNG.exponential(9) * (1.6 - r / 260), 1.5)
		x, y = s / 2 + math.cos(a) * r, s / 2 + math.sin(a) * r
		d.ellipse((x - q, y - q, x + q, y + q), fill=int(RNG.uniform(120, 255)))
	d.ellipse((176, 196, 320, 316), fill=230)
	d.ellipse((190, 206, 306, 304), fill=170)
	y, x = np.mgrid[0:s, 0:s].astype(np.float32)
	fade = np.clip((250 - np.hypot(x - s / 2, y - s / 2)) / 60, 0, 1)
	see_through("splash", wobble(np.asarray(img, np.float32) / 255, 16, 22) * fade, (12, 11, 14))


def type_rack() -> None:
	"""Thirteen shelves of lead type: every character, back to front, with
	gaps where it melted. The far end was nearest the fire."""
	rows, across, cell = 13, 28, 50
	pool = "一二三四五六七八九十百千人大小中上下左右水火木金土日月山川田天地空雨花犬猫鼠鳥魚虫車門戸口目耳手足心力王者町村道駅店酒米茶飯麺新聞瓦版印刷活字号外朝夜春夏秋冬東西南北父母兄弟姉妹男女子老若生死夢愛怒笑泣走歩止立入出開閉高低長短白黒赤青銀鉄紙筆墨"
	img = np.zeros((rows * cell, across * cell, 3), np.float32) + (14, 12, 11)
	for r in range(rows):
		for c in range(across):
			if RNG.random() < 0.03 + 0.4 * max(c / across - 0.45, 0):
				continue
			sort = Image.new("L", (cell, cell), 0)
			big = 36 + int(RNG.integers(0, 6))
			ImageDraw.Draw(sort).text((cell / 2, cell / 2 + 2), pool[int(RNG.integers(len(pool)))], font=font(MINCHO, big), fill=255, anchor="mm")
			raised = np.asarray(sort.transpose(Image.FLIP_LEFT_RIGHT), np.float32) / 255
			inky = RNG.random() < 0.35
			back = RNG.uniform(48, 74) * (0.5 if inky else 1.0)
			face = RNG.uniform(120, 175) * (0.55 if inky else 1.0)
			# Light from above catches the top edge of each stroke.
			edge = np.clip(raised - np.roll(raised, 2, axis=0), 0, 1)
			tone = back * (1 - raised) + face * raised + edge * 55
			tile = tone[..., None] * np.asarray((1.0, 1.0, 1.04), np.float32)
			top = 5 + int(RNG.integers(0, 4))
			img[r * cell + top:(r + 1) * cell - 4, c * cell + 2:(c + 1) * cell - 2] = tile[top:cell - 4, 2:cell - 2]
	img *= (0.75 + 0.5 * fbm(*img.shape[:2], 90))[..., None]
	Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).save(OUT / "type.jpg", quality=84)


def icon() -> None:
	"""The folded paper, for the backpack."""
	s = 1024
	out = Image.new("RGBA", (s, s), (0, 0, 0, 0))
	face = front("号外", "tower", "LIFTS STILL OUT").convert("RGBA").crop((0, 0, 512, 470))

	def lay(img, corners, shade=1.0):
		w, h = img.size
		rows = []
		for (X, Y), (x, y) in zip(corners, [(0, 0), (w, 0), (w, h), (0, h)]):
			rows += [[X, Y, 1, 0, 0, 0, -x * X, -x * Y], [0, 0, 0, X, Y, 1, -y * X, -y * Y]]
		c = np.linalg.solve(np.array(rows, float), np.array([v for p in [(0, 0), (w, 0), (w, h), (0, h)] for v in p], float))
		warped = img.transform((s, s), Image.PERSPECTIVE, c, Image.BICUBIC)
		a = np.asarray(warped, np.float32).copy()
		a[..., :3] *= shade
		out.alpha_composite(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)))

	shadow = Image.new("L", (s, s), 0)
	ImageDraw.Draw(shadow).polygon([(190, 250), (800, 180), (930, 780), (270, 890)], fill=170)
	out.putalpha(shadow.filter(ImageFilter.GaussianBlur(26)))
	blank = Image.fromarray(paper(300, 512, (190, 176, 142)).astype(np.uint8)).convert("RGBA")
	# The sheets underneath, then the fold, then the front.
	for k in range(5, 0, -1):
		lay(blank, [(150 + k * 5, 210 + k * 13), (770 + k * 7, 130 + k * 13), (880 + k * 7, 730 + k * 13), (230 + k * 5, 840 + k * 13)], 0.62 + 0.09 * (k % 3))
	lay(face, [(150, 210), (770, 130), (880, 730), (230, 840)], 1.04)
	out.resize((256, 256), Image.LANCZOS).save(ROOT / "assets/ui/items/newspaper.png")


def main() -> None:
	OUT.mkdir(parents=True, exist_ok=True)
	wanted = sys.argv[2:] or ["cuts", "page", "fronts", "strips", "sign", "paws", "splash", "type_rack", "icon"]
	for name in wanted:
		globals()[name]()
		print(name)


if __name__ == "__main__":
	main()
