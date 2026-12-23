#!/usr/bin/env python3
"""Paints Nigori Mizu's hand-painted signs and its dirt (scripts/water).

Nothing here is typeset. The English is drawn stroke by stroke from a rough
alphabet, every letter its own shape, with a brush that runs dry or a can
that drips; the Japanese is a brush font bent out of true the same way.

    pip install numpy scipy pillow
    python3 tools/water/grime.py [name ...]

Writes water_*.png (see-through) and water_*.jpg into assets/kit/decals. The
brush font is assets/fonts/YujiBoku-Boozer.ttf: run tools/ui/boozer_fonts.py
first if you change the Japanese (it reads scripts/, so quote it there too).
"""

import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/kit/decals"
BRUSH = ROOT / "assets/fonts/YujiBoku-Boozer.ttf"
RNG = np.random.default_rng(6310)

# Strokes on a box 1 wide and 1.4 tall, y down.
LETTERS = {
	"A": [[(0, 1.4), (.5, 0), (1, 1.4)], [(.2, .9), (.85, .86)]],
	"B": [[(.05, 0), (.05, 1.4)], [(0, 0), (.8, .1), (.8, .55), (.1, .68)], [(.1, .68), (1, .8), (.9, 1.35), (0, 1.4)]],
	"C": [[(1, .2), (.55, 0), (.05, .5), (.1, 1.1), (.6, 1.4), (1, 1.2)]],
	"D": [[(.05, 0), (.05, 1.4)], [(0, 0), (.8, .2), (1, .7), (.75, 1.25), (0, 1.4)]],
	"E": [[(.9, .02), (.05, 0), (.05, 1.4), (.95, 1.38)], [(.05, .7), (.75, .66)]],
	"F": [[(.95, 0), (.05, .03), (.05, 1.4)], [(.05, .7), (.75, .66)]],
	"G": [[(1, .2), (.5, 0), (.05, .5), (.1, 1.15), (.6, 1.4), (1, 1.1), (1, .8), (.6, .8)]],
	"H": [[(.05, 0), (.03, 1.4)], [(.95, 0), (.98, 1.4)], [(.05, .72), (.95, .68)]],
	"I": [[(.5, 0), (.48, 1.4)]],
	"K": [[(.05, 0), (.05, 1.4)], [(.95, 0), (.1, .8)], [(.35, .6), (1, 1.4)]],
	"L": [[(.05, 0), (.05, 1.38), (.9, 1.4)]],
	"M": [[(0, 1.4), (.12, 0), (.5, .9), (.88, 0), (1, 1.4)]],
	"N": [[(.03, 1.4), (.05, 0), (.93, 1.4), (.96, 0)]],
	"O": [[(.5, 0), (.05, .4), (.08, 1.1), (.5, 1.4), (.95, 1.0), (.92, .35), (.45, .02)]],
	"P": [[(.05, 1.4), (.05, 0), (.85, .1), (.9, .6), (.08, .78)]],
	"R": [[(.05, 1.4), (.05, 0), (.85, .1), (.88, .58), (.08, .74)], [(.35, .74), (1, 1.4)]],
	"S": [[(.95, .18), (.5, 0), (.08, .3), (.5, .68), (.95, 1.0), (.55, 1.4), (.02, 1.2)]],
	"T": [[(0, .03), (1, 0)], [(.5, 0), (.52, 1.4)]],
	"U": [[(.05, 0), (.06, 1.0), (.5, 1.4), (.92, 1.0), (.95, 0)]],
	"W": [[(0, 0), (.25, 1.4), (.5, .5), (.75, 1.4), (1, 0)]],
	"Y": [[(0, 0), (.5, .7)], [(1, 0), (.45, 1.4)]],
	"Z": [[(.02, .02), (.95, 0), (.05, 1.38), (1, 1.4)]],
	".": [[(.4, 1.34), (.46, 1.4)]],
	"|": [[(.5, 0), (.46, 1.4)]],
	"/": [[(-3.6, 1.1), (.9, .25)]],
}


def noise(h: int, w: int, cell: float, seed_shift: int = 0) -> np.ndarray:
	"""Smooth noise 0..1, lumps about `cell` pixels across."""
	small = RNG.random((int(h / cell) + 3, int(w / cell) + 3))
	big = ndimage.zoom(small, cell, order=1)[:h, :w]
	return ndimage.gaussian_filter(big, cell * 0.35)


def fbm(h: int, w: int, cell: float) -> np.ndarray:
	total = sum(noise(h, w, max(cell / 2 ** k, 1.5)) * 0.5 ** k for k in range(5))
	total = total - total.min()
	return total / total.max()


def step(lo: float, hi: float, x: np.ndarray) -> np.ndarray:
	t = np.clip((x - lo) / (hi - lo), 0.0, 1.0)
	return t * t * (3 - 2 * t)


def bend(mask: np.ndarray, amount: float, cell: float) -> np.ndarray:
	"""Pushes a drawing out of true."""
	h, w = mask.shape
	y, x = np.mgrid[0:h, 0:w].astype(np.float32)
	return ndimage.map_coordinates(mask, [y + (noise(h, w, cell) - .5) * amount * 2, x + (noise(h, w, cell) - .5) * amount * 2], order=1)


def curve(points: np.ndarray, steps: int = 40) -> np.ndarray:
	"""A hand's line through some points: rounded at the corners."""
	if len(points) == 2:
		mid = points.mean(axis=0) + RNG.normal(0, 0.03, 2) * np.linalg.norm(points[1] - points[0])
		points = np.array([points[0], mid, points[1]])
	out = []
	pts = np.vstack([2 * points[0] - points[1], points, 2 * points[-1] - points[-2]])
	for i in range(1, len(pts) - 2):
		p0, p1, p2, p3 = pts[i - 1:i + 3]
		m1, m2 = (p2 - p0) * 0.3, (p3 - p1) * 0.3
		for t in np.linspace(0, 1, steps, endpoint=False):
			out.append((2 * t**3 - 3 * t**2 + 1) * p1 + (t**3 - 2 * t**2 + t) * m1 + (-2 * t**3 + 3 * t**2) * p2 + (t**3 - t**2) * m2)
	out.append(points[-1])
	return np.array(out)


def hand(shape, words: str, x: float, y: float, size: float, thick: float, spread: float = 0.36) -> np.ndarray:
	"""Writes a line of capitals by hand; `size` is their width in pixels."""
	h, w = shape
	img = Image.new("L", (w, h), 0)
	d = ImageDraw.Draw(img)
	slope = RNG.normal(0, 0.012)
	start = x
	for letter in words:
		if letter == " ":
			x += size * RNG.uniform(0.75, 0.95)
			continue
		narrow = letter in "I.|"
		wide = size * (0.4 if narrow else 1.0) * RNG.uniform(0.86, 1.12)
		tall = size * RNG.uniform(0.92, 1.1)
		lean = RNG.normal(0, 0.06)
		base = y + RNG.normal(0, size * 0.05) + (x - start) * slope
		for stroke in LETTERS[letter]:
			pts = np.array(stroke, float) + RNG.normal(0, 0.045, (len(stroke), 2))
			pts = np.column_stack([x + (pts[:, 0] + lean * (1.4 - pts[:, 1])) * wide, base + pts[:, 1] * tall])
			line = curve(pts)
			press = RNG.uniform(0.85, 1.15)
			for i, (px, py) in enumerate(line):
				t = i / len(line)
				# Heavy where it lands, thin where it lifts off.
				r = thick * press * (1.12 - 0.42 * t + 0.1 * np.sin(t * 9 + x))
				d.ellipse((px - r, py - r, px + r, py + r), fill=255)
		x += wide + size * spread * RNG.uniform(0.8, 1.2)
	return np.asarray(img, np.float32) / 255


def brush(shape, words: str, x: float, y: float, size: int, upright: bool = False) -> np.ndarray:
	"""Japanese, a character at a time, none of them sitting straight."""
	h, w = shape
	total = np.zeros(shape, np.float32)
	for letter in words:
		s = int(size * RNG.uniform(0.92, 1.1))
		font = ImageFont.truetype(str(BRUSH), s)
		img = Image.new("L", (w, h), 0)
		ImageDraw.Draw(img).text((x + size / 2, y + size / 2 + RNG.normal(0, size * 0.035)), letter, font=font, fill=255, anchor="mm", stroke_width=max(s // 60, 0), stroke_fill=255)
		img = img.rotate(RNG.normal(0, 3.5), center=(x + size / 2, y + size / 2), resample=Image.BICUBIC)
		total = np.maximum(total, np.asarray(img, np.float32) / 255)
		if upright:
			y += size * 0.98
		else:
			x += size * 1.0
	return total


def dry(mask: np.ndarray, wear: float = 0.5) -> np.ndarray:
	"""Bristle marks, and paint that's come away since."""
	h, w = mask.shape
	bristle = ndimage.gaussian_filter(RNG.random((h, w)), (0.7, 9.0))
	bristle = (bristle - bristle.min()) / np.ptp(bristle)
	flakes = fbm(h, w, 26)
	return bend(mask, 2.2, 9) * (0.55 + 0.45 * step(0.3, 0.55, bristle)) * step(wear - 0.14, wear + 0.02, flakes + 0.18 * mask)


def runs(mask: np.ndarray, count: int, longest: float, width: float) -> np.ndarray:
	"""Drips from the bottom edges of what's painted."""
	h, w = mask.shape
	img = Image.new("L", (w, h), 0)
	d = ImageDraw.Draw(img)
	solid = mask > 0.6
	edge = solid[:-1] & ~solid[1:]
	ys, xs = np.nonzero(edge)
	if len(ys) == 0:
		return mask
	for i in RNG.choice(len(ys), min(count, len(ys)), replace=False):
		length = longest * RNG.uniform(0.15, 1.0) ** 1.6
		r = width * RNG.uniform(0.5, 1.0)
		x, y = xs[i], ys[i] - 2
		d.line((x, y, x + RNG.normal(0, 1), y + length), fill=235, width=max(int(r * 2), 1))
		d.ellipse((x - r * 1.35, y + length - r * 1.6, x + r * 1.35, y + length + r * 1.6), fill=235)
	return np.maximum(mask, np.asarray(img, np.float32) / 255)


def over(base: np.ndarray, color, alpha: np.ndarray) -> np.ndarray:
	return base * (1 - alpha[..., None]) + np.asarray(color, np.float32) * alpha[..., None]


def streaks(h: int, w: int, count: int, seed_from=None) -> np.ndarray:
	"""Wet runs down from the top, or from a list of (x, y)."""
	a = np.zeros((h, w), np.float32)
	y, x = np.mgrid[0:h, 0:w].astype(np.float32)
	wobble = (noise(h, w, 60) - .5) * 14
	for i in range(count):
		cx, cy = seed_from[i] if seed_from else (RNG.uniform(0, w), 0)
		wide = RNG.uniform(2, 13)
		length = RNG.uniform(.3, 1.1) * h
		down = np.where(y >= cy, step(length, length * .1, y - cy), 0)
		a = np.maximum(a, step(wide, wide * .15, np.abs(x + wobble - cx)) * down * RNG.uniform(.35, 1))
	return a


def planks(h: int, w: int, rows: int) -> np.ndarray:
	"""Boards that have been wet for years."""
	grain = ndimage.gaussian_filter(RNG.random((h, w)), (0.8, 40))
	grain = (grain - grain.min()) / np.ptp(grain)
	base = over(np.broadcast_to(np.float32([.13, .105, .085]), (h, w, 3)).copy(), (.05, .04, .034), step(.4, .7, grain))
	for row in range(1, rows):
		y = int(h * row / rows)
		base[y - 2:y + 2] *= 0.15
	base = over(base, (.05, .075, .05), step(.55, .8, fbm(h, w, 120)) * .7)
	return over(base, (.012, .012, .012), streaks(h, w, w // 26) * .75)


def save(name: str, rgb, alpha=None) -> None:
	rgb = np.clip(rgb, 0, 1)
	if alpha is None:
		Image.fromarray((rgb * 255).astype(np.uint8)).save(OUT / f"{name}.jpg", quality=90)
	else:
		if np.ndim(rgb) == 1:
			rgb = np.broadcast_to(np.float32(rgb), (*alpha.shape, 3))
		Image.fromarray((np.dstack([rgb, np.clip(alpha, 0, 1)]) * 255).astype(np.uint8)).save(OUT / f"{name}.png")
	print(name)


# --- What's painted --------------------------------------------------------------

def water_sign() -> None:
	"""The board over the shutter. WATER CREDITS is still under there."""
	h, w = 320, 2048
	base = planks(h, w, 4)
	old = dry(hand((h, w), "WATER CREDITS", 190, 74, 92, 15, 0.42), 0.52)
	base = over(base, (.13, .2, .3), old * .85)
	# He gave it one coat, not to the edges.
	coat = step(.3, .42, fbm(h, w, 70) + .25 * step(0, 60, np.minimum.reduce(np.mgrid[0:h, 0:w]).astype(np.float32)))
	base = over(base, (.035, .07, .1), coat * .62)
	big = runs(brush((h, w), "濁り水", 80, 26, 262), 26, 88, 3.2)
	base = over(base, (.78, .83, .76), dry(big, .43))
	name = runs(hand((h, w), "NIGORI MIZU", 960, 34, 66, 9, .34), 14, 46, 2.2)
	base = over(base, (.25, .72, .74), dry(name, .4))
	base = over(base, (.72, .72, .62), dry(brush((h, w), "再生水直取り水麦茶", 975, 150, 62), .4))
	base = over(base, (.6, .62, .55), dry(hand((h, w), "RECYCLED AND SIPHONED WATER", 972, 243, 25, 3.6, .3), .34))
	base = over(base, (.3, .12, .04), streaks(h, w, 20) * .75)
	base = over(base, (.01, .012, .01), step(.6, .85, fbm(h, w, 90)) * .6)
	save("water_sign", base)


def water_board() -> None:
	"""The lit board over the counter: yellowed, cracked, taped, with things in it."""
	h, w = 128, 2048
	base = np.broadcast_to(np.float32([.42, .55, .46]), (h, w, 3)).copy()
	base = over(base, (.34, .3, .13), step(.35, .75, fbm(h, w, 150)) * .75)
	# One of the tubes behind it has gone.
	x = np.broadcast_to(np.arange(w, dtype=np.float32), (h, w))
	base *= (1 - .72 * step(150, 60, np.abs(x - 985)))[..., None]
	y = np.broadcast_to(np.arange(h, dtype=np.float32)[:, None], (h, w))
	base = over(base, (.05, .045, .02), step(h - 34, h, y + (noise(h, w, 18) - .5) * 30) * .92)
	base = over(base, (.02, .03, .06), dry(runs(brush((h, w), "飲めますたぶん", 120, 14, 96), 8, 24, 1.6), .33))
	base = over(base, (.02, .03, .06), dry(runs(hand((h, w), "YOU CAN DRINK IT. PROBABLY", 1120, 34, 25, 4.6, .32), 8, 26, 1.6), .33))
	img = Image.fromarray((np.clip(base, 0, 1) * 255).astype(np.uint8))
	d = ImageDraw.Draw(img)
	for _ in range(46):  # Flies.
		fx, fy = RNG.uniform(0, w), h - 5 - RNG.exponential(9)
		d.ellipse((fx - 3, fy - 2, fx + 3, fy + 2), fill=(6, 6, 4))
	for cx in (850, 1950):
		px, py = cx, 0
		while py < h:
			nx, ny = px + RNG.normal(0, 14), py + RNG.uniform(8, 22)
			d.line((px, py, nx, ny), fill=(14, 16, 10), width=2)
			px, py = nx, ny
	for cx, lean in ((840, 7), (1962, -5)):
		d.polygon([(cx - 46, 40 + lean), (cx + 46, 40 - lean), (cx + 46, 66 - lean), (cx - 46, 66 + lean)], fill=(74, 72, 64))
	save("water_board", np.asarray(img, np.float32) / 255)


def water_panel() -> None:
	"""The counter's front: waves (seigaiha) papered on, and mostly still on."""
	h, w = 240, 2048
	y, x = np.mgrid[0:h, 0:w].astype(np.float32)
	r = 40.0
	level = np.zeros((h, w), np.float32)
	for row in range(int(h / (r / 2)) + 3, -2, -1):
		cy, shift = row * r / 2, r if row % 2 else 0
		dx = (x - shift + r) % (2 * r) - r
		dist = np.hypot(dx, y - cy) / r
		inside = (dist <= 1) & (y <= cy)
		rings = np.where((dist > .9) | ((dist > .62) & (dist < .7)) | ((dist > .34) & (dist < .42)), 1.0, .0)
		level = np.where(inside, rings, level)
	level = ndimage.gaussian_filter(level, .8) * (.5 + .5 * step(.25, .6, fbm(h, w, 40)))
	paper = over(np.broadcast_to(np.float32([.05, .09, .2]), (h, w, 3)).copy(), (.66, .72, .64), level * .85)
	paper = over(paper, (.17, .13, .06), step(.45, .8, fbm(h, w, 130)) * .75)
	# Torn off by a few thousand knees.
	bare = step(.6, .63, fbm(h, w, 110) + .22 * step(.45, 1, y / h) - .05)
	rim = np.clip(ndimage.gaussian_filter(bare, 3) - bare, 0, 1)
	base = paper * (1 - bare[..., None]) + planks(h, w, 2) * 1.5 * bare[..., None]
	base = over(base, (.55, .52, .42), np.clip(rim * 1.8, 0, .8))
	base = over(base, (.02, .025, .012), step(h * .62, h, y + (noise(h, w, 26) - .5) * 90) * .9)
	base = over(base, (.03, .025, .015), streaks(h, w, 60) * .7)
	save("water_panel", base)


def water_back() -> None:
	h, w = 164, 700
	base = planks(h, w, 2)
	base = over(base, (.66, .69, .6), dry(runs(brush((h, w), "濁り水", 26, 18, 122), 9, 30, 2), .42))
	base = over(base, (.55, .16, .08), dry(runs(brush((h, w), "裏口", 456, 28, 104), 7, 40, 2.2), .4))
	save("water_back", base)


def water_notice() -> None:
	"""A flap of cardboard box."""
	h, w = 260, 640
	y, x = np.mgrid[0:h, 0:w].astype(np.float32)
	edge = np.minimum.reduce([x, y, w - x, h - y]) + (noise(h, w, 14) - .5) * 22
	base = np.broadcast_to(np.float32([.62, .47, .3]), (h, w, 3)).copy()
	base *= (1 - .1 * (np.sin(x * .55) > .6))[..., None]
	base = over(base, (.24, .16, .08), step(.45, .75, fbm(h, w, 90)) * .7)
	base = over(base, (.16, .11, .05), step(h * .7, h * .98, y + (noise(h, w, 40) - .5) * 60) * .75)
	ink = np.maximum(hand((h, w), "NO SMELLING", 34, 34, 41, 6), hand((h, w), "BEFORE BUYING", 26, 142, 34, 5.4, .3))
	save("water_notice", over(base, (.03, .025, .025), dry(ink, .3)), step(5, 8, edge))


def water_free() -> None:
	"""Sprayed on the pier outside. It's true, too."""
	h, w = 768, 560
	a = np.maximum.reduce([
		hand((h, w), "WATER", 34, 70, 72, 9, .3), hand((h, w), "USED TO", 52, 232, 46, 8, .34),
		hand((h, w), "BE FREE", 34, 366, 52, 9.5, .34),
	])
	a = bend(runs(a, 22, 190, 3.6), 3, 30)
	mist = ndimage.gaussian_filter(a, 11)
	speck = (RNG.random((h, w)) > .985) * step(.02, .2, ndimage.gaussian_filter(a, 24))
	alpha = np.maximum.reduce([a * .93, mist * .55, ndimage.gaussian_filter(speck.astype(np.float32), .8) * 1.4])
	alpha *= step(.16, .36, fbm(h, w, 34) + .08)
	save("water_free", (.44, .035, .025), alpha)


def water_odds() -> None:
	"""Somebody's been keeping count, in chalk."""
	h, w = 400, 560
	a = np.maximum.reduce([
		hand((h, w), "FINE", 24, 30, 42, 4.2), hand((h, w), "|||| |||| |||", 236, 34, 38, 3.6, .22),
		hand((h, w), "SICK", 24, 142, 42, 4.2), hand((h, w), "|||| |", 236, 146, 38, 3.6, .22),
		hand((h, w), "DEAD", 24, 254, 42, 4.6), hand((h, w), "|", 236, 258, 38, 4.2, .22),
	])
	img = Image.new("L", (w, h), 0)
	d = ImageDraw.Draw(img)
	for x, y in ((228, 64), (354, 66), (228, 178)):
		d.line((x, y + 32, x + 110, y - 14), fill=255, width=7)
	a = np.maximum(a, bend(np.asarray(img, np.float32) / 255, 3, 24))
	chalk = step(.3, .62, ndimage.gaussian_filter(RNG.random((h, w)), .8) * 1.1)
	a = bend(a, 2, 20) * chalk
	save("water_odds", (.72, .72, .64), np.maximum(a * .85, ndimage.gaussian_filter(a, 9) * .25))


def water_number(which: int, word: str) -> None:
	h, w = 170, 330
	save(f"water_tank_{which}", (.66, .66, .55), dry(runs(brush((h, w), word, 30, 12, 134), 7, 30, 2.4), .42) * .92)


def water_mould() -> None:
	"""A tide line, and what's grown under it. Runs on from edge to edge."""
	h, w = 384, 1024
	y = np.broadcast_to(np.arange(h, dtype=np.float32)[:, None], (h, w))
	lumps = fbm(h, w, 110)
	ease = step(0, 160, np.arange(w, dtype=np.float32))
	lumps = lumps * ease + np.roll(lumps, w // 2, 1) * (1 - ease)
	top = h * .42 + (lumps - .5) * 230
	under = step(top - 8, top + 60, y)
	line = np.exp(-((y - top) / 6) ** 2)
	spots = step(.56, .66, fbm(h, w, 16) + .28 * step(top, top + h * .5, y))
	rgb = np.dstack([.035 + .05 * lumps, .055 + .07 * lumps, .025 + .02 * lumps])
	alpha = np.maximum.reduce([under * (.38 + .3 * lumps), line * .5, spots * step(top - 90, top + 40, y) * .9])
	save("water_mould", rgb, alpha * step(0, 6, y))


def water_slime() -> None:
	"""Round the inside of a tank's glass: scum at the top, algae up from the bottom."""
	h, w = 512, 1024
	y = np.broadcast_to(np.arange(h, dtype=np.float32)[:, None], (h, w))
	lumps = fbm(h, w, 70)
	ease = step(0, 120, np.arange(w, dtype=np.float32))
	lumps = lumps * ease + np.roll(lumps, w // 2, 1) * (1 - ease)
	low = step(h * .5, h * 1.02, y + (lumps - .5) * 420)
	scum = np.exp(-((y - h * .13 - (lumps - .5) * 36) / 13) ** 2)
	hang = streaks(h, w, 60, [(RNG.uniform(0, w), h * .13) for _ in range(60)]) * .5
	film = step(.52, .8, fbm(h, w, 46)) * .5
	rgb = np.dstack([.05 + .08 * lumps, .07 + .09 * lumps, .02 + .02 * lumps])
	save("water_slime", rgb, np.maximum.reduce([low * .93, scum * .9, hang * .7, film]))


def main() -> None:
	made = {
		"water_sign": water_sign, "water_board": water_board, "water_panel": water_panel, "water_back": water_back,
		"water_notice": water_notice, "water_free": water_free, "water_odds": water_odds,
		"water_tank_1": lambda: water_number(1, "一番"), "water_tank_2": lambda: water_number(2, "二番"), "water_tank_3": lambda: water_number(3, "三番"),
		"water_mould": water_mould, "water_slime": water_slime,
	}
	for name, make in made.items():
		if len(sys.argv) < 2 or name in sys.argv[1:]:
			make()


if __name__ == "__main__":
	main()
