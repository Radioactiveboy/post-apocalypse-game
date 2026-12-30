#!/usr/bin/env python3
"""Paints the Kawaraban's woodcuts, screens, signs and ink, the tile it sells and
the Administration's newsreel (scripts/news).

    pip install numpy scipy pillow
    python3 tools/news/news_art.py <folder with the full fonts in> [name ...]

The fonts are the ones tools/news/fonts.py cuts down. Names: cuts,
fronts, strips, sign, paws, splash, type_rack, presenter (needs the frames from
tools/news/presenter.gd in /tmp/presenter), badge, tile, icon.
"""

import math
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


HEAVY = "DelaGothicOne-Regular.ttf"
BRUSH = "YujiBoku-Regular.ttf"
DOTS = "DotGothic16-Regular.ttf"
TECH = "ChakraPetch-Bold.ttf"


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


def woodcuts() -> dict[str, Image.Image]:
	if not _woodcuts:
		for name in CUTS:
			b = Block()
			globals()["cut_" + name](b)
			_woodcuts[name] = b.printed()
	return _woodcuts


_woodcuts: dict[str, Image.Image] = {}
FRONTS = [("昇降機", "tower", "LIFTS STILL OUT"), ("値上", "water", "WATER UP AGAIN"), ("怪力", "crown", "KING LIFTS IT"), ("行方不明", "cat", "CAT AT LARGE"), ("停電", "lamp", "LIGHTS OUT"), ("大鼠", "rat", "BIG AS DOGS")]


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

# --- On a screen ---------------------------------------------------------------
# The woodcuts above, and everything else, as the Tile and the shop's signs show
# them: ink turned to light, on black.

TEAL = np.array((64, 224, 208), np.float32)
HOT = np.array((255, 62, 34), np.float32)
AMBER = np.array((255, 176, 72), np.float32)
WHITE = np.array((226, 240, 236), np.float32)
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], np.float32) / 16


def digitise(img: Image.Image, w: int, h: int, dot: int) -> Image.Image:
	"""A woodcut through a cheap scanner: a few levels of teal, and the red."""
	small = np.asarray(img.convert("RGB").resize((w // dot, h // dot), Image.LANCZOS), np.float32) / 255
	red = np.clip((small[..., 0] - small[..., 1:].max(2)) * 2.6 - 0.35, 0, 1)
	ink = np.clip(1.12 - small.max(2) * 1.3, 0, 1) * (1 - red)
	y, x = np.mgrid[0:h // dot, 0:w // dot]
	grain = BAYER[y % 4, x % 4]
	step = lambda v, n: np.floor(np.clip(v, 0, 1) * n + grain) / n  # noqa: E731
	out = np.array((5, 12, 15), np.float32) + step(ink, 3)[..., None] * TEAL * 0.86 + step(red, 2)[..., None] * HOT
	out = np.kron(np.clip(out, 0, 255), np.ones((dot, dot, 1), np.float32))
	out[dot - 1::dot] *= 0.82
	return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))


def cuts() -> None:
	(OUT / "cuts").mkdir(parents=True, exist_ok=True)
	for name, img in woodcuts().items():
		digitise(img, 480, 360, 2).save(OUT / f"cuts/{name}.png", optimize=True)


def lit(words: str, size: int, name=DOTS) -> np.ndarray:
	"""A line of lettering as a mask."""
	f = font(name, size)
	box = f.getbbox(words)
	img = Image.new("L", (box[2] - box[0] + 4, box[3] - box[1] + 4))
	ImageDraw.Draw(img).text((2 - box[0], 2 - box[1]), words, fill=255, font=f)
	return np.asarray(img, np.float32) / 255


def halo(img: np.ndarray, reach: float, strength: float) -> np.ndarray:
	return img + ndimage.gaussian_filter(img, (reach, reach, 0)) * strength


def wear(img: np.ndarray, amount=1.0) -> np.ndarray:
	"""Dust, and a few long scratches, over the glass."""
	h, w = img.shape[:2]
	img = img * (1 - 0.3 * amount * np.clip(fbm(h, w, 70) * 1.6 - 0.7, 0, 1))[..., None]
	return img + (np.clip(fbm(h, w, 30) - 0.55, 0, 1) * 34 * amount)[..., None] * np.array((1.0, 0.9, 0.75), np.float32)


def fronts() -> None:
	"""Six front pages, as they look on a tile across the room: three by two."""
	w, h = 384, 528
	sheet = np.zeros((h * 2, w * 3, 3), np.float32)
	art = woodcuts()
	for i, (kanji, cut, head) in enumerate(FRONTS):
		img = Image.new("RGB", (w, h), (5, 12, 15))
		d = ImageDraw.Draw(img)
		tint = tuple(int(c) for c in (TEAL, HOT, AMBER)[i % 3])
		d.rectangle((0, 0, w, 50), fill=tint)
		d.text((12, 3), "瓦版", font=font(HEAVY, 34), fill=(5, 12, 15))
		d.text((w - 12, 8), f"No.{4118 + i}", font=font(TECH, 28), fill=(5, 12, 15), anchor="ra")
		img.paste(digitise(art[cut], 292, 218, 2), (12, 62))
		size = min(62, int(410 / len(kanji)))
		for k, c in enumerate(kanji):
			d.text((345, 62 + (k + 0.5) * size * 1.06), c, font=font(HEAVY, size), fill=tint, anchor="mm")
		y = 292
		line = ""
		for word in head.split() + [""]:
			if not word or font(TECH, 34).getlength(line + word) > 290:
				d.text((12, y), line, font=font(TECH, 34), fill=(226, 240, 236))
				y, line = y + 36, ""
			line += word + " "
		y += 14
		while y < h - 34:
			d.rectangle((12, y, 12 + RNG.integers(170, 292), y + 5), fill=(38, 108, 104))
			y += 14
		d.rectangle((12, h - 22, w - 12, h - 12), outline=tint)
		d.rectangle((12, h - 22, 12 + RNG.integers(60, 300), h - 12), fill=tint)
		sheet[i // 3 * h:(i // 3 + 1) * h, i % 3 * w:(i % 3 + 1) * w] = wear(halo(np.asarray(img, np.float32), 5, 0.3), 0.7)
	Image.fromarray(np.clip(sheet, 0, 255).astype(np.uint8)).save(OUT / "fronts.jpg", quality=88)


def strips() -> None:
	"""Eight headlines down LED boards, each lamp a dot. Some have gone."""
	w, h, dot = 160, 640, 5
	sheet = np.zeros((h, w * 8, 3), np.float32)
	for i, (words, color) in enumerate([("号外", HOT), ("昇降機止", TEAL), ("王者怪力", HOT), ("水値上", AMBER), ("猫逃走", TEAL), ("大鼠出没", AMBER), ("停電", HOT), ("三階爆音", TEAL)]):
		small = Image.new("L", (w // dot, h // dot))
		d = ImageDraw.Draw(small)
		size = 32
		for k, c in enumerate(words):
			d.text((w / dot / 2, (h / dot) * (k + 0.5) / len(words)), c, font=font(DOTS, size), fill=255, anchor="mm")
		on = (np.asarray(small, np.float32) / 255 > 0.42).astype(np.float32)
		dead = RNG.random(on.shape) < 0.035
		row = RNG.integers(20, 100)
		dead[row:row + 2] |= RNG.random((2, on.shape[1])) < 0.7
		level = np.where(dead, 0.02, 0.05 + on * RNG.uniform(0.75, 1.0, on.shape))
		y, x = np.mgrid[0:h, 0:w]
		round_ = np.clip(1.5 - np.hypot(x % dot - 2, y % dot - 2) * 0.62, 0, 1)
		glow = np.kron(level, np.ones((dot, dot))) * round_
		sheet[:, i * w:(i + 1) * w] = wear(halo(glow[..., None] * color + 5, 6, 0.55), 0.8)
	Image.fromarray(np.clip(sheet, 0, 255).astype(np.uint8)).save(OUT / "strips.jpg", quality=88)


def tube(mask: np.ndarray, color: np.ndarray, broken=0.0) -> np.ndarray:
	"""Neon bent round the edge of some lettering, with the letters dim inside."""
	edge = np.clip(ndimage.gaussian_gradient_magnitude(mask, 2.0) * 5.0, 0, 1)
	if broken:
		edge = edge * (1 - broken)
	out = mask[..., None] * color * 0.3 + (edge ** 2)[..., None] * (color * 0.55 + 120)
	return out + ndimage.gaussian_filter(edge, 9)[..., None] * color * 1.5 + ndimage.gaussian_filter(edge, 28)[..., None] * color * 0.8


def sign() -> None:
	"""The fascia: 瓦版 in red tube, KAWARABAN in teal, on a scorched steel box."""
	w, h = 1920, 320
	y, x = np.mgrid[0:h, 0:w].astype(np.float32)
	base = np.full((h, w, 3), (15, 17, 20), np.float32) * (0.7 + 0.7 * fbm(h, w, 60))[..., None]
	base *= np.where((x % 240 < 3) | (y % 160 < 2), 0.35, 1.0)[..., None]
	base += np.clip(fbm(h, w, 40) - 0.62, 0, 1)[..., None] * np.array((190, 80, 30), np.float32)
	light = np.zeros_like(base)

	def put(mask, cx, cy, color, broken=0.0):
		big = np.zeros((h, w), np.float32)
		top, left = int(cy - mask.shape[0] / 2), int(cx - mask.shape[1] / 2)
		big[top:top + mask.shape[0], left:left + mask.shape[1]] = mask
		light[:] += tube(big, color, broken)

	put(lit("瓦版", 236, HEAVY), 400, 160, HOT)
	put(lit("KAWARABAN", 130, TECH), 1080, 116, TEAL)
	put(lit("THE DAILY TILE", 66, TECH), 985, 238, AMBER)
	for cx, words in ((90, "新聞"), (1790, "筆")):
		for k, c in enumerate(words):
			size = 104 if len(words) == 2 else 190
			put(lit(c, size, HEAVY), cx, 160 + (k - (len(words) - 1) / 2) * 128, AMBER if cx < 200 else HOT, 0.75 if c == "聞" else 0.0)
	line = lit("情報買取", 56, DOTS)
	big = np.zeros((h, w), np.float32)
	big[212:212 + line.shape[0], 1350:1350 + line.shape[1]] = line
	light += big[..., None] * TEAL * 0.8
	Image.fromarray(np.clip(wear(base + light, 0.7), 0, 255).astype(np.uint8)).save(OUT / "sign.jpg", quality=90)


def type_rack() -> None:
	"""The wall of type: every character on a key of its own, lit from behind
	by whatever could be found. The gaps are the ones that melted."""
	words = "新聞紙面活字印刷筆墨瓦版猫虫雨水火金土木月日目耳口手足心人男女子父母兄姉弟妹犬鳥魚花山川田空地上中下左右東西南北春夏秋冬朝夜食飯茶酒店町道駅門戸開閉出入立走止見聞笑泣怒愛夢死生若老新古長短高低大小白黒赤青銀鉄一二三四五六七八九十百千外号"
	cell, across, down = 50, 28, 13
	img = np.full((down * cell, across * cell, 3), (9, 8, 8), np.float32)
	f = font(HEAVY, 34)
	for r in range(down):
		for c in range(across):
			melted = RNG.random() < 0.07 or (18 <= c <= 22 and 3 <= r <= 5 and RNG.random() < 0.75)
			if melted:
				continue
			key = Image.new("L", (cell - 6, cell - 6))
			ImageDraw.Draw(key).text(((cell - 6) / 2, (cell - 6) / 2), words[RNG.integers(len(words))], font=f, fill=255, anchor="mm")
			face = np.asarray(key, np.float32)[..., None] / 255
			color = (TEAL, AMBER, HOT)[RNG.choice(3, p=[0.62, 0.3, 0.08])]
			power = RNG.choice([0.08, 0.35, 0.7, 1.0], p=[0.25, 0.25, 0.25, 0.25])
			tile = np.full((cell - 6, cell - 6, 3), (30, 29, 30), np.float32) * RNG.uniform(0.7, 1.1)
			tile[:2] *= 1.7
			tile[-2:] *= 0.4
			tile = tile + color * 0.10 * power + face * (color * power + 14)
			img[r * cell + 3:(r + 1) * cell - 3, c * cell + 3:(c + 1) * cell - 3] = tile
	img = wear(halo(img, 7, 0.45), 0.8)
	Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).save(OUT / "type.jpg", quality=86)


def presenter() -> None:
	"""The Administration's newsreader at the desk: five mouths and eyes, three
	by two, from tools/news/presenter.gd's frames. The sixth's an empty chair."""
	w, h = 512, 288
	films = Path("/tmp/presenter")
	y, x = np.mgrid[0:h, 0:w].astype(np.float32)
	back = np.zeros((h, w, 3), np.float32) + np.array((8, 20, 38), np.float32)
	back += np.exp(-(((x - 300) / 190) ** 2 + ((y - 120) / 120) ** 2))[..., None] * np.array((26, 74, 96), np.float32)
	back += (np.exp(-((x % 64 - 32) / 2.2) ** 2) * (0.3 + 0.7 * y / h))[..., None] * np.array((16, 44, 58), np.float32)
	img = Image.fromarray(np.clip(back, 0, 255).astype(np.uint8))
	d = ImageDraw.Draw(img, "RGBA")
	seal(d, 412, 104, 62, (206, 166, 84, 235))
	sheet = Image.new("RGB", (w * 3, h * 2))
	for i, name in enumerate(["shut", "half", "open", "blink", "round", ""]):
		frame = img.copy()
		if name:
			film = Image.open(films / f"{name}.png").convert("RGBA").resize((w, h), Image.LANCZOS)
			frame.paste(film, (-70, 6), film)
		sheet.paste(frame, (i % 3 * w, i // 3 * h))
	(OUT / "reel").mkdir(exist_ok=True)
	sheet.save(OUT / "reel/presenter.jpg", quality=88)


def seal(d: ImageDraw.ImageDraw, x: float, y: float, r: float, color) -> None:
	"""The Zone I-22 Administration's: an eight-petalled badge round 廿二, twenty-two."""
	for k in range(8):
		a = math.tau * k / 8
		d.ellipse((x + math.cos(a) * r * 0.72 - r * 0.29, y + math.sin(a) * r * 0.72 - r * 0.29, x + math.cos(a) * r * 0.72 + r * 0.29, y + math.sin(a) * r * 0.72 + r * 0.29), fill=color)
	d.ellipse((x - r * 0.8, y - r * 0.8, x + r * 0.8, y + r * 0.8), fill=(8, 20, 38, 255), outline=color, width=max(2, int(r / 18)))
	f = font(HEAVY, int(r * 0.7))
	d.text((x, y - r * 0.34), "廿", font=f, fill=color, anchor="mm")
	d.text((x, y + r * 0.34), "二", font=f, fill=color, anchor="mm")


def badge() -> None:
	img = Image.new("RGBA", (512, 512))
	seal(ImageDraw.Draw(img), 256, 256, 250, (214, 172, 88, 255))
	(OUT / "reel").mkdir(exist_ok=True)
	img.resize((256, 256), Image.LANCZOS).save(OUT / "reel/seal.png")


# --- The tile itself ------------------------------------------------------------

BODY = (1200, 690)
SCREEN = (118, 44, 1096, 640)


def body_art(scale=1) -> Image.Image:
	"""The handheld, face on: a slab of scorched casing with a roof tile's
	half-round down its left side for a grip, and a slot for Kin on the right."""
	w, h = BODY
	y, x = np.mgrid[0:h, 0:w].astype(np.float32)
	shape = Image.new("L", (w, h))
	d = ImageDraw.Draw(shape)
	d.rounded_rectangle((52, 14, w - 6, h - 14), 26, fill=255)
	d.rounded_rectangle((4, 4, 92, h - 4), 40, fill=255)
	mask = np.asarray(shape, np.float32) / 255
	level = 0.8 + 0.45 * (fbm(h, w, 50) - 0.5) + 0.1 * (RNG.random((h, w)) - 0.5)
	img = np.array((41, 44, 48), np.float32) * level[..., None]
	# The grip: a half-round, ribbed.
	t = np.clip((x - 4) / 88, 0, 1)
	grip = x < 92
	round_ = np.sqrt(np.clip(1 - (t * 2 - 1) ** 2, 0, 1)) * (1.25 - 0.6 * t)
	ribs = 1 - 0.35 * np.exp(-(((y - 60) % 57 - 28) / 2.5) ** 2) * (y > 60) * (y < h - 60)
	img = np.where(grip[..., None], np.array((66, 74, 82), np.float32) * (round_ * ribs * level * 1.25)[..., None], img)
	# Edges: worn to bright metal, and shaded.
	inside = ndimage.distance_transform_edt(mask > 0.5)
	img *= np.clip(0.45 + inside / 16, 0, 1)[..., None]
	rub = (inside < 6) & (fbm(h, w, 22) > 0.52)
	img[rub] = img[rub] * 0.4 + np.array((128, 124, 116), np.float32) * 0.6
	# Rust where it's been dropped, soot from the shop.
	rust = np.clip(fbm(h, w, 34) - 0.62, 0, 1) * 3
	img = img * (1 - np.clip(rust, 0, 0.8))[..., None] + np.array((104, 48, 20), np.float32) * np.clip(rust, 0, 0.8)[..., None] * level[..., None]
	for _ in range(46):
		x0, y0, a, n = RNG.integers(0, w), RNG.integers(0, h), RNG.uniform(-0.5, 0.5), RNG.integers(20, 130)
		for k in range(n):
			px, py = int(x0 + k * math.cos(a)), int(y0 + k * math.sin(a))
			if 0 <= px < w and 0 <= py < h:
				img[py, px] += 34 * math.sin(math.pi * k / n)
	pic = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))
	d = ImageDraw.Draw(pic, "RGBA")
	x0, y0, x1, y1 = SCREEN
	d.rounded_rectangle((x0 - 16, y0 - 16, x1 + 16, y1 + 16), 14, fill=(9, 10, 12, 255), outline=(82, 78, 72, 180), width=2)
	d.rounded_rectangle((x0 - 4, y0 - 4, x1 + 4, y1 + 4), 8, fill=(2, 5, 6, 255))
	for sx, sy in ((112, 24), (w - 26, 32), (112, h - 25), (w - 26, h - 32)):
		d.ellipse((sx - 8, sy - 8, sx + 8, sy + 8), fill=(96, 94, 90, 255), outline=(20, 20, 20, 255), width=2)
		d.line((sx - 5, sy + 3, sx + 5, sy - 3), fill=(20, 20, 20, 255), width=3)
	# The slot, its lamp, and what it says by it: 二金, two Kin.
	d.rounded_rectangle((1128, 268, 1176, 432), 8, fill=(150, 112, 48, 255), outline=(60, 40, 14, 255), width=3)
	d.rounded_rectangle((1147, 292, 1157, 408), 4, fill=(4, 4, 4, 255))
	for k, c in enumerate("二金"):
		d.text((1152, 206 + k * 34), c, font=font(HEAVY, 30), fill=(214, 78, 44, 255), anchor="mm")
	for k in range(6):
		d.rounded_rectangle((1132, 520 + k * 13, 1172, 525 + k * 13), 2, fill=(6, 6, 7, 255))
	d.ellipse((1143, 90, 1161, 108), fill=(255, 70, 36, 255))
	for k, c in enumerate("瓦版"):
		d.text((48, 300 + k * 60), c, font=font(BRUSH, 52), fill=(12, 14, 16, 230), anchor="mm")
	pic.putalpha(shape.filter(ImageFilter.GaussianBlur(0.8)))
	return pic


def tile() -> None:
	body_art().save(OUT / "tile.png", optimize=True)


def icon() -> None:
	"""The tile, for the backpack."""
	s = 1024
	pic = body_art()
	page = Image.new("RGB", (SCREEN[2] - SCREEN[0], SCREEN[3] - SCREEN[1]), (5, 14, 17))
	page.paste(digitise(woodcuts()["tower"], 620, 465, 5), (24, 104))
	d = ImageDraw.Draw(page)
	d.rectangle((0, 0, page.width, 84), fill=tuple(int(c) for c in HOT))
	d.text((24, 0), "瓦版", font=font(HEAVY, 62), fill=(5, 12, 15))
	for k, c in enumerate("号外"):
		d.text((800, 215 + k * 230), c, font=font(HEAVY, 220), fill=tuple(int(v) for v in TEAL), anchor="mm")
	glow = halo(np.asarray(page, np.float32), 10, 0.45)
	pic.paste(Image.fromarray(np.clip(glow * 1.1, 0, 255).astype(np.uint8)), SCREEN[:2])
	w, h = pic.size
	corners = [(70, 330), (900, 130), (965, 640), (150, 880)]
	rows = []
	for (X, Y), (x, y) in zip(corners, [(0, 0), (w, 0), (w, h), (0, h)]):
		rows += [[X, Y, 1, 0, 0, 0, -x * X, -x * Y], [0, 0, 0, X, Y, 1, -y * X, -y * Y]]
	c = np.linalg.solve(np.array(rows, float), np.array([v for p in [(0, 0), (w, 0), (w, h), (0, h)] for v in p], float))
	flat = pic.transform((s, s), Image.PERSPECTIVE, c, Image.BICUBIC)
	out = Image.new("RGBA", (s, s))
	# A slab: the same shape in shadow, stepped down behind it.
	alpha = flat.getchannel("A")
	for k in range(34, 0, -2):
		side = Image.new("RGBA", (s, s), (20 + k // 3, 21 + k // 3, 23 + k // 3, 255))
		side.putalpha(alpha)
		out.alpha_composite(side, (0, k)) if k == 0 else out.paste(side, (int(k * 0.3), k), side)
	out.alpha_composite(flat)
	out.resize((256, 256), Image.LANCZOS).save(ROOT / "assets/ui/items/news_tile.png")


def main() -> None:
	OUT.mkdir(parents=True, exist_ok=True)
	wanted = sys.argv[2:] or ["cuts", "fronts", "strips", "sign", "paws", "splash", "type_rack", "presenter", "badge", "tile", "icon"]
	for name in wanted:
		globals()[name]()
		print(name)


if __name__ == "__main__":
	main()
