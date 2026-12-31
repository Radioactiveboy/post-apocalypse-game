#!/usr/bin/env python3
"""Paints the signs, drawer fronts and papers in Crake's Sleep Pods
(scripts/sleep_pods): a cold store sixty years gone to rust, with a hotel
painted over the top of it.

Dela Gothic One and Yuji Boku are under the SIL Open Font License; get the
full .ttf files from https://github.com/google/fonts (ofl/delagothicone and
ofl/yujiboku). The stencil and typewriter faces are in assets/fonts.

    pip install numpy pillow
    python3 tools/sleep_pods/paint.py DelaGothicOne-Regular.ttf YujiBoku-Regular.ttf [name ...]

Writes sign, fronts, panes, rules and advert .jpg and papers .png into
assets/sleep_pods.
"""

import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/sleep_pods"
STENCIL = ROOT / "assets/fonts/SairaStencilOne-Unclaimed.ttf"
TYPED = ROOT / "assets/fonts/SpecialElite-Unclaimed.ttf"
GOTHIC, BRUSH = sys.argv[1:3]
RNG = np.random.default_rng(1504)

INDIGO = (0.035, 0.055, 0.15)
CREAM = (0.86, 0.80, 0.64)
AMBER = (0.93, 0.56, 0.16)
ENAMEL = (0.56, 0.64, 0.58)
RUST = np.array((0.27, 0.105, 0.035))
DEEP = np.array((0.09, 0.04, 0.022))
SOOT = np.array((0.045, 0.04, 0.032))


# --- Brushes ---------------------------------------------------------------------

def noise(h, w, cell):
	"""Lumps about `cell` pixels across, 0..1; `cell` may be (down, across)."""
	down, across = cell if isinstance(cell, tuple) else (cell, cell)
	small = RNG.random((max(int(h / down), 1) + 3, max(int(w / across), 1) + 3)).astype(np.float32)
	big = Image.fromarray(small).resize((int(small.shape[1] * across) + 1, int(small.shape[0] * down) + 1), Image.BICUBIC)
	oy, ox = RNG.integers(0, max(int(down), 1)), RNG.integers(0, max(int(across), 1))
	return np.clip(np.asarray(big)[oy:oy + h, ox:ox + w], 0, 1)


def fbm(h, w, cell, octaves=5):
	total = sum(noise(h, w, max(cell / 2 ** k, 2)) * 0.5 ** k for k in range(octaves))
	total -= total.min()
	return total / total.max()


def step(lo, hi, x):
	t = np.clip((x - lo) / (hi - lo), 0, 1)
	return t * t * (3 - 2 * t)


def blur(mask, r):
	return np.asarray(Image.fromarray((np.clip(mask, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)), np.float32) / 255


def mix(img, color, mask):
	return img * (1 - mask[..., None]) + np.asarray(color, np.float32) * mask[..., None]


def drawn(h, w, paint):
	img = Image.new("L", (w, h), 0)
	paint(ImageDraw.Draw(img))
	return np.asarray(img, np.float32) / 255


def words(h, w, items):
	"""`items`: (text, font, size, x, y, anchor). Shrinks to a seventh one's width."""
	def paint(d):
		for item in items:
			text, face, size, x, y, anchor = item[:6]
			font = ImageFont.truetype(str(face), size)
			if len(item) > 6 and font.getlength(text) > item[6]:
				font = ImageFont.truetype(str(face), int(size * item[6] / font.getlength(text)))
			d.text((x, y), text, font=font, fill=255, anchor=anchor)
	return drawn(h, w, paint)


def worn(mask, amount=0.5, cell=26):
	"""Paint that's flaked and been rubbed off in places."""
	h, w = mask.shape
	return mask * step(amount - 0.13, amount + 0.02, fbm(h, w, cell) * 0.75 + noise(h, w, 3) * 0.25)


def drips(h, w, source, length, count):
	"""Rust run down from wherever `source` is."""
	out = np.zeros((h, w), np.float32)
	ys, xs = np.nonzero(source > 0.6)
	if len(ys) == 0:
		return out
	for i in RNG.integers(0, len(ys), count):
		y, x, long, wide = ys[i], xs[i], int(length * RNG.uniform(0.25, 1.0)), RNG.uniform(1.2, 5.0)
		end = min(y + long, h)
		fade = np.linspace(1, 0, long)[:end - y] ** 1.3
		x0, x1 = max(int(x - wide * 2), 0), min(int(x + wide * 2) + 1, w)
		across = np.exp(-((np.arange(x0, x1) - x) / wide) ** 2)
		out[y:end, x0:x1] = np.maximum(out[y:end, x0:x1], fade[:, None] * across[None] * RNG.uniform(0.3, 0.9))
	return out


def steel(h, w, color, scale=1.0, rust=0.5):
	"""Enamelled steel: chipped to rust, most of all round the edges."""
	img = np.ones((h, w, 3), np.float32) * np.asarray(color, np.float32)
	img *= (0.78 + 0.34 * fbm(h, w, 160 * scale))[..., None] * (0.93 + 0.14 * noise(h, w, (90 * scale, 3)))[..., None]
	y, x = np.mgrid[0:h, 0:w]
	edge = np.minimum(np.minimum(x, w - 1 - x), np.minimum(y, h - 1 - y)) / (70 * scale)
	chips = fbm(h, w, 60 * scale) * 0.72 + noise(h, w, 5 * scale) * 0.2 + np.exp(-edge) * 0.34
	level = 1.04 - rust * 0.55
	bare = step(level - 0.03, level, chips)
	# A darker lip where the enamel stops, and a stain round it.
	img = mix(img, RUST * 1.4, step(level - 0.2, level, chips) * 0.42)
	tone = (RUST[None, None] * (0.5 + 1.0 * fbm(h, w, 22 * scale))[..., None] + DEEP * 0.5)
	img = img * (1 - bare[..., None]) + tone * bare[..., None]
	img = mix(img, DEEP, np.clip(blur(bare, 2.2 * scale) - bare, 0, 1) * 0.8)
	img = mix(img, RUST * 0.8, drips(h, w, bare, 230 * scale, int(90 * w / 1000)) * 0.75)
	return img, bare


def grime(img, amount=0.5, foot=0.5):
	h, w, _ = img.shape
	y = np.linspace(0, 1, h)[:, None]
	img = mix(img, SOOT, step(0.45, 0.95, fbm(h, w, 190)) * amount)
	runs = noise(h, w, (h * 0.7, 9)) * noise(h, w, (h * 0.5, 40))
	img = mix(img, SOOT, step(0.3, 0.75, runs) * amount * 0.8)
	return mix(img, SOOT, np.clip(y ** 5 * foot + (1 - y) ** 14 * foot, 0, 1) * np.ones((h, w)))


def save(name, img, alpha=None):
	data = (np.clip(img, 0, 1) * 255).astype(np.uint8)
	OUT.mkdir(parents=True, exist_ok=True)
	if alpha is None:
		Image.fromarray(data).save(OUT / f"{name}.jpg", quality=88)
	else:
		Image.fromarray(np.dstack([data, (np.clip(alpha, 0, 1) * 255).astype(np.uint8)])).save(OUT / f"{name}.png", optimize=True)
	print(name, data.shape[1], "x", data.shape[0])


# --- What's in the shop --------------------------------------------------------------

def sign():
	"""Over the door: 引出し宿, "drawer inn", and what it was before."""
	h, w = 408, 2048
	img, bare = steel(h, w, (0.60, 0.64, 0.58), 1.0, 0.55)
	# 第四冷蔵庫: No. 4 cold store. It never quite covered up.
	old = words(h, w, [("第四冷蔵庫", GOTHIC, 235, 1010, 195, "mm"), ("COLD STORE No.4", STENCIL, 74, 1010, 356, "mm")])
	img = mix(img, (0.42, 0.08, 0.05), worn(old, 0.5) * (1 - bare) * 0.8)
	# A roller of indigo over all that, not quite to the edges.
	y, x = np.mgrid[0:h, 0:w]
	edge = np.minimum(np.minimum(x, w - 1 - x) / 1.4, np.minimum(y, h - 1 - y)) + (noise(h, w, (12, 160)) - 0.5) * 26
	coat = step(12, 19, edge) * step(0.23, 0.36, fbm(h, w, 90) * 0.7 + noise(h, w, 6) * 0.2 + 0.1)
	ghost = np.asarray(INDIGO) * (1 + 0.55 * blur(old, 1.5)[..., None])
	img = img * (1 - coat[..., None] * 0.96) + ghost * coat[..., None] * 0.96
	big = words(h, w, [("引出し宿", GOTHIC, 236, 60, 192, "lm")])
	img = mix(img, CREAM, worn(big, 0.27))
	img = mix(img, CREAM, worn(words(h, w, [("SLEEP PODS", GOTHIC, 200, 1090, 146, "lm", 880)]), 0.27))
	img = mix(img, AMBER, worn(words(h, w, [("W. CRAKE, PROP.", STENCIL, 70, 1096, 270, "lm"), ("DRAWERS BY THE NIGHT  ·  OPEN THROUGH CURFEW", STENCIL, 52, 1096, 334, "lm", 870)]), 0.24))
	img = mix(img, AMBER, worn(drawn(h, w, lambda d: (d.rectangle((62, 338, 1010, 346), fill=255), d.rectangle((62, 354, 1010, 357), fill=255))), 0.3))
	img = mix(img, RUST * 0.7, drips(h, w, step(0.72, 0.8, fbm(h, w, 40)) * (y < h * 0.5), 300, 130) * 0.75)
	save("sign", grime(img, 0.35, 0.35))


def fronts():
	"""Six drawer fronts in enamel, three by two, no two gone the same way."""
	cw, ch = 680, 502
	sheet = np.zeros((ch * 2, cw * 3, 3), np.float32)
	tones = [ENAMEL, (0.60, 0.65, 0.56), (0.49, 0.60, 0.58), (0.60, 0.61, 0.52), (0.53, 0.62, 0.57), (0.44, 0.52, 0.50)]
	for i in range(6):
		img, bare = steel(ch, cw, tones[i], 0.8, [0.42, 0.6, 0.5, 0.7, 0.36, 0.82][i])
		# Pressed in a panel, with the light caught along its lip.
		def panel(inset, width):
			return drawn(ch, cw, lambda d: d.rounded_rectangle((inset, inset, cw - inset, ch - inset), 26, outline=255, width=width))
		img = mix(img, (0.08, 0.09, 0.08), blur(panel(26, 7), 2.5) * 0.75)
		img = mix(img, (0.82, 0.86, 0.78), blur(panel(35, 3), 1.2) * 0.32)
		if i in (1, 4):
			# 冷: cold. Red once.
			img = mix(img, (0.45, 0.07, 0.05), worn(words(ch, cw, [("冷", GOTHIC, 120, 340, 318, "mm")]), 0.5, 16) * 0.75)
		if i == 2:
			# Somebody's kept count of their nights.
			def tally(d):
				for k in range(11):
					x = 250 + k * 15 + (k // 5) * 14
					if k % 5 == 4:
						d.line((x - 62, 352, x - 6, 300), fill=255, width=3)
					else:
						d.line((x, 298 + k % 3 * 2, x + 3, 350), fill=255, width=3)
			img = mix(img, DEEP * 1.4, drawn(ch, cw, tally) * 0.9)
		if i == 5:
			img = mix(img, (0.85, 0.8, 0.66), worn(words(ch, cw, [("NOT DEAD", BRUSH, 62, 272, 322, "mm")]), 0.16, 12) * 0.85)
		# Where sixty years of hands have pulled it.
		y, x = np.mgrid[0:ch, 0:cw]
		hands = np.exp(-(((x - cw / 2) / 190) ** 2 + ((y - 415) / 46) ** 2))
		img = mix(img, SOOT * 1.6, hands * (0.4 + 0.5 * fbm(ch, cw, 40)) * 0.75)
		row, col = divmod(i, 3)
		sheet[row * ch:(row + 1) * ch, col * cw:(col + 1) * cw] = grime(img, 0.42, 0.3)
	save("fronts", sheet)


def panes():
	"""What shows in a drawer's window, lit from inside, a strip each: made up
	and empty; blanket and pillow of someone in it; feet; curtain drawn;
	cracked and taped."""
	cw, ch = 992, 240
	rows = []
	y, x = np.mgrid[0:ch, 0:cw]
	for i in range(5):
		glow = 0.80 - 0.25 * np.abs(x / cw - 0.5) * 2 - 0.25 * (y / ch) + 0.12 * fbm(ch, cw, 120)
		tint = [(0.75, 0.88, 1.0), (0.80, 0.86, 0.95), (0.85, 0.88, 0.92), (1.0, 0.70, 0.42), (0.85, 0.80, 0.70)][i]
		img = glow[..., None] * np.asarray(tint, np.float32)
		lumps = np.zeros((ch, cw), np.float32)
		if i == 0:
			lumps = drawn(ch, cw, lambda d: (d.rounded_rectangle((90, 172, 900, 260), 24, fill=170), d.rounded_rectangle((330, 118, 660, 190), 34, fill=110)))
		if i == 1:
			lumps = drawn(ch, cw, lambda d: (d.ellipse((120, 105, 880, 330), fill=235), d.ellipse((410, 48, 560, 200), fill=255), d.rectangle((0, 205, cw, ch), fill=235)))
		if i == 2:
			def feet(d):
				d.rectangle((0, 196, cw, ch), fill=225)
				for cx, lean in ((400, -16), (560, 22)):
					d.polygon([(cx - 42, 215), (cx + 42, 215), (cx + 46 + lean, 92), (cx - 34 + lean, 88)], fill=250)
					for t in range(5):
						r = 17 - t * 2
						tx = cx + lean - 32 + t * 18
						d.ellipse((tx - r, 74 + t * 3 - r, tx + r, 74 + t * 3 + r), fill=250)
			lumps = drawn(ch, cw, feet)
		img = mix(img, (0.10, 0.12, 0.17), blur(lumps, 7) * 0.88)
		if i == 3:
			folds = 0.5 + 0.5 * np.sin(x / 15.5 + 1.6 * np.sin(x / 71) + y / 160)
			img *= (0.32 + 0.68 * folds ** 1.4)[..., None]
			img = mix(img, (0.5, 0.13, 0.08), drawn(ch, cw, lambda d: d.rectangle((0, 176, cw, 190), fill=150)))
		if i == 4:
			def cracks(d):
				for a in RNG.uniform(0, 6.28, 15):
					px, py = 610.0, 105.0
					for _ in range(9):
						a += RNG.normal(0, 0.22)
						qx, qy = px + np.cos(a) * 44, py + np.sin(a) * 34
						d.line((px, py, qx, qy), fill=255, width=3)
						px, py = qx, qy
			img = mix(img * 0.75, (0.03, 0.03, 0.03), drawn(ch, cw, cracks) * 0.9)
			tape = drawn(ch, cw, lambda d: (d.line((430, 10, 800, 215), fill=255, width=42), d.line((420, 200, 790, 20), fill=255, width=42)))
			img = mix(img, (0.42, 0.36, 0.22), tape * 0.93)
			img = mix(img, (0.25, 0.03, 0.02), words(ch, cw, [("故障", BRUSH, 150, 200, 118, "mm")]) * 0.95)
		# Frost in from the corners, and what's been breathed and wiped on it.
		edge = np.minimum(np.minimum(x, cw - x) / 120, np.minimum(y, ch - y) / 55)
		frost = np.exp(-edge * 1.5) * (0.4 + 0.9 * fbm(ch, cw, 26))
		img = mix(img, np.asarray((0.80, 0.90, 1.0)) * 0.62, np.clip(frost, 0, 0.85))
		img = mix(img, (0.05, 0.045, 0.04), step(0.35, 0.95, noise(ch, cw, (300, 22)) * noise(ch, cw, 90) * 1.5) * 0.3)
		img = mix(img, (0.02, 0.02, 0.02), np.clip(1 - np.minimum(np.minimum(x, cw - 1 - x), np.minimum(y, ch - 1 - y)) / 9, 0, 1) * 0.9)
		rows.append(img)
	save("panes", np.vstack(rows))


def rules():
	"""The lit board along the top of the drawers. 一人一引出し: one each."""
	h, w = 144, 2048
	img = np.ones((h, w, 3), np.float32) * np.asarray((0.80, 0.80, 0.66), np.float32)
	img *= (0.72 + 0.4 * fbm(h, w, 150))[..., None]
	ink = words(h, w, [("一人一引出し", GOTHIC, 92, 28, 70, "lm"), ("ONE SLEEPER PER DRAWER  ·  NO BOOTS  ·  NO PETS", STENCIL, 60, 640, 44, "lm", 1370), ("KEEP LIMBS INSIDE WHEN CLOSING", STENCIL, 56, 640, 104, "lm", 1000)])
	img = mix(img, INDIGO, worn(ink, 0.2))
	img = mix(img, (0.5, 0.07, 0.04), worn(words(h, w, [("手足注意", GOTHIC, 56, 1700, 104, "lm")]), 0.2))
	# One of the sheets behind it has slipped, and things have died in it.
	img *= (1 - 0.6 * step(0.55, 0.8, fbm(h, w, 260)))[..., None]
	img = mix(img, (0.10, 0.07, 0.03), step(0.55, 1.0, np.linspace(0, 1, h)[:, None] + 0.35 * fbm(h, w, 45) - 0.15) * 0.75)
	save("rules", img)


def advert():
	"""The end of the bank fills half the window: it's the advert."""
	h, w = 800, 1032
	img, bare = steel(h, w, INDIGO, 0.9, 0.42)
	y, x = np.mgrid[0:h, 0:w]
	moon = drawn(h, w, lambda d: d.ellipse((610, 60, 930, 380), fill=255))
	img = mix(img, (0.93, 0.66, 0.27), worn(moon, 0.24) * 0.95)
	# Someone in a drawer, under it, and well away.
	def drawer(d):
		d.polygon([(86, 520), (946, 520), (906, 690), (126, 690)], fill=255)
	def sleeper(d):
		d.ellipse((150, 405, 262, 517), fill=255)
		d.polygon([(258, 520), (300, 432), (470, 402), (640, 425), (800, 400), (862, 440), (884, 520)], fill=255)
	img = mix(img, (0.72, 0.24, 0.15), worn(drawn(h, w, sleeper), 0.22))
	img = mix(img, (0.85, 0.62, 0.45), worn(drawn(h, w, lambda d: d.ellipse((150, 405, 262, 517), fill=255)), 0.2))
	img = mix(img, (0.50, 0.60, 0.56), worn(drawn(h, w, drawer), 0.25))
	img = mix(img, (0.05, 0.07, 0.12), drawn(h, w, lambda d: (d.rounded_rectangle((400, 590, 640, 612), 10, fill=255), d.line((180, 462, 214, 468), fill=255, width=6))))
	img = mix(img, CREAM, worn(words(h, w, [("LIE", GOTHIC, 142, 56, 104, "lm"), ("DOWN.", GOTHIC, 142, 56, 236, "lm"), ("Z", GOTHIC, 58, 288, 384, "mm"), ("Z", GOTHIC, 40, 340, 350, "mm")]), 0.24))
	img = mix(img, INDIGO, worn(words(h, w, [("眠", BRUSH, 230, 770, 214, "mm")]), 0.2))
	img = mix(img, INDIGO, words(h, w, [("10 KIN A SLEEP", STENCIL, 66, 516, 650, "mm", 600)]) * 0.92)
	img = mix(img, CREAM, worn(words(h, w, [("WE DO NOT ASK WHAT HAPPENED TO YOU", STENCIL, 50, 516, 740, "mm", 900)]), 0.2) * 0.85)
	save("advert", grime(img, 0.3, 0.3))


def papers():
	"""Everything stuck, hung or stencilled up, four by four (see PodKit.PAPERS)."""
	c = 384
	sheet = np.zeros((c * 4, c * 4, 3), np.float32)
	alpha = np.zeros((c * 4, c * 4), np.float32)

	def put(col, row, img, a, wide=1, tall=1):
		sheet[row * c:(row + tall) * c, col * c:(col + wide) * c] = img
		alpha[row * c:(row + tall) * c, col * c:(col + wide) * c] = a

	def paper(h, w, tone, margin=10):
		img = np.ones((h, w, 3), np.float32) * np.asarray(tone, np.float32) * (0.72 + 0.38 * fbm(h, w, 90))[..., None]
		img = mix(img, (0.22, 0.14, 0.06), step(0.55, 0.9, fbm(h, w, 120)) * 0.5)
		y, x = np.mgrid[0:h, 0:w]
		edge = np.minimum(np.minimum(x, w - 1 - x), np.minimum(y, h - 1 - y)) + (noise(h, w, 14) - 0.5) * 12
		return img, step(margin - 1, margin + 1, edge)

	# 土足厳禁: no outdoor shoes. (0, 0) two wide.
	img, a = paper(c, c * 2, (0.78, 0.72, 0.54))
	img = mix(img, (0.50, 0.06, 0.04), worn(words(c, c * 2, [("土足厳禁", BRUSH, 170, c, 140, "mm")]), 0.14))
	img = mix(img, (0.07, 0.06, 0.05), worn(words(c, c * 2, [("BOOTS OFF.", STENCIL, 92, c, 268, "mm"), ("ALL OF THEM.", STENCIL, 44, c, 336, "mm")]), 0.14))
	put(0, 0, img, a, 2)
	# 引出し注意: mind the drawer, stencilled on the floor. (2, 0) two wide.
	ink = words(c, c * 2, [("引出し注意", GOTHIC, 134, c, 140, "mm"), ("MIND THE DRAWER", STENCIL, 80, c, 280, "mm", 720)])
	put(2, 0, np.ones((c, c * 2, 3)) * np.asarray((0.62, 0.44, 0.10)), worn(ink, 0.46, 40) * 0.85, 2)
	# 第四冷蔵: what's left of the old stencil on the wall. (0, 1) two wide.
	ink = words(c, c * 2, [("第四冷蔵", GOTHIC, 168, c, 130, "mm"), ("-20", STENCIL, 130, c, 290, "mm")])
	put(0, 1, np.ones((c, c * 2, 3)) * np.asarray((0.40, 0.07, 0.05)), worn(ink, 0.5, 46) * 0.8, 2)
	# 空室: vacancies, the heading on the board of lamps. (2, 1) two wide.
	img = np.ones((c, c * 2, 3), np.float32) * np.asarray(INDIGO, np.float32)
	img = mix(img, CREAM, worn(words(c, c * 2, [("空室案内", GOTHIC, 158, c, 128, "mm"), ("WHO'S IN, WHO'S OUT", STENCIL, 74, c, 288, "mm", 700)]), 0.22))
	put(2, 1, img, np.ones((c, c * 2)), 2)
	# 静かに: quietly. (0, 2)
	img, a = paper(c, c, (0.70, 0.68, 0.58))
	img = mix(img, (0.05, 0.05, 0.08), worn(words(c, c, [("静かに", BRUSH, 112, c // 2, 104, "mm"), ("QUIET PLEASE", TYPED, 44, c // 2, 200, "mm", 330), ("ELEVEN IS A", TYPED, 38, c // 2, 256, "mm"), ("LIGHT SLEEPER", TYPED, 38, c // 2, 302, "mm")]), 0.12))
	put(0, 2, img, a)
	# The tariff. (1, 2)
	img, a = paper(c, c, (0.76, 0.70, 0.55))
	lines = ["ONE SLEEP ...... 10", "WITH SCREAMING . 10", "BLANKET ... INCL.", "2ND BLANKET .. ASK", "DREAMS . YOUR OWN"]
	img = mix(img, (0.06, 0.05, 0.05), worn(words(c, c, [("料金", BRUSH, 92, c // 2, 76, "mm")] + [(line, TYPED, 32, 38, 154 + k * 42, "lm", 312) for k, line in enumerate(lines)]), 0.1))
	put(1, 2, img, a)
	# A tag, as they tied on what was here before. (2, 2)
	def shape(d):
		d.polygon([(120, 60), (264, 60), (304, 110), (304, 372), (80, 372), (80, 110)], fill=255)
		d.ellipse((178, 84, 206, 112), fill=0)
	img, _ = paper(c, c, (0.72, 0.58, 0.36))
	img = mix(img, (0.09, 0.05, 0.03), words(c, c, [("NAME", TYPED, 30, 98, 160, "lm"), ("DRAWER", TYPED, 30, 98, 232, "lm"), ("WAKE", TYPED, 30, 98, 304, "lm")]) * 0.85)
	img = mix(img, (0.09, 0.05, 0.03), drawn(c, c, lambda d: [d.line((98, y, 288, y), fill=255, width=2) for y in (196, 268, 340)]) * 0.7)
	put(2, 2, img, drawn(c, c, shape))
	# 眠: sleep, on the round lamp over the door. (3, 2)
	img = np.ones((c, c, 3), np.float32) * np.asarray((0.93, 0.62, 0.24), np.float32) * (0.75 + 0.35 * fbm(c, c, 110))[..., None]
	img = mix(img, INDIGO, worn(words(c, c, [("眠", BRUSH, 290, c // 2, c // 2 - 6, "mm")]), 0.14))
	img = mix(img, SOOT, step(0.5, 0.95, fbm(c, c, 80)) * 0.4)
	put(3, 2, img, drawn(c, c, lambda d: d.ellipse((4, 4, c - 5, c - 5), fill=255)))
	# Frost, hanging down from the cold pipes. (0, 3) two wide.
	y, x = np.mgrid[0:c, 0:c * 2]
	reach = 0.35 + 0.65 * noise(c, c * 2, (c * 4, 34))
	hang = np.clip(1 - (y / c) / reach, 0, 1) * step(0, 60, np.minimum(x, c * 2 - x))
	crystal = 0.45 + 0.55 * fbm(c, c * 2, 18)
	put(0, 3, np.ones((c, c * 2, 3)) * np.asarray((0.70, 0.80, 0.86)) * (0.8 + 0.3 * crystal)[..., None], np.clip(hang ** 0.8 * crystal * 1.25, 0, 0.9), 2)
	# 従業員専用: staff only. (2, 3) two wide.
	img, _ = steel(c, c * 2, (0.55, 0.40, 0.10), 0.7, 0.6)
	img = mix(img, (0.04, 0.035, 0.03), worn(words(c, c * 2, [("従業員専用", GOTHIC, 134, c, 140, "mm"), ("STAFF ONLY", STENCIL, 110, c, 286, "mm")]), 0.2))
	put(2, 3, img, np.ones((c, c * 2)), 2)
	save("papers", sheet, alpha)


if __name__ == "__main__":
	names = sys.argv[3:] or ["sign", "fronts", "panes", "rules", "advert", "papers"]
	for name in names:
		RNG = np.random.default_rng(1504 + sum(map(ord, name)))
		globals()[name]()
