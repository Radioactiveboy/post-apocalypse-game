#!/usr/bin/env python3
"""Paints the tailor's cloth, for assets/tailor/ (see KasugaTailor, TailorKit):

    bolts.png           sixteen dyed and patterned cloths in a 4 x 4 sheet
    sashiko.png, _normal.png   indigo work-coat cloth, hemp-leaf stitching; tiles
    kimono.png          the coat on the stand: waves rising from the hem
    tatami.png          one mat, its cloth edges on the long sides
    patterns.png        paper pattern pieces, two by two, with nothing round them

    python3 tools/tailor/cloth.py      (needs pillow and numpy)
"""

from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[2] / "assets/tailor"
INDIGO, NAVY, PALE, CREAM = (28, 60, 132), (16, 28, 74), (122, 150, 186), (206, 196, 170)
MADDER, RUST, MOSS, INK = (128, 38, 32), (150, 82, 38), (70, 84, 48), (30, 29, 32)
PLUM, MUSTARD = (92, 44, 74), (176, 130, 44)
BIG = 4  # Drawn this much larger, then scaled down.
rng = np.random.default_rng(28)


def weave(image: Image.Image, strength=0.12) -> Image.Image:
	"""Threads, and dye that took unevenly. Tiles."""
	a = np.asarray(image.convert("RGB"), np.float32)
	h, w = a.shape[:2]
	y, x = np.mgrid[0:h, 0:w]
	threads = np.where((x + y) % 2 == 0, 1.0, 1.0 - strength) * (1 + rng.normal(0, 0.035, (h, 1))) * (1 + rng.normal(0, 0.035, (1, w)))
	blots = sum(np.sin(2 * np.pi * (i * x / w + j * y / h) + rng.uniform(0, 6.28)) for i in range(-2, 3) for j in range(1, 4)) / 15
	return Image.fromarray(np.clip(a * (threads * (1 + 0.16 * blots))[..., None], 0, 255).astype(np.uint8))


def sheet(size, ground, draw_on):
	image = Image.new("RGB", (size * BIG, size * BIG), ground)
	draw_on(ImageDraw.Draw(image), size * BIG)
	return image.resize((size, size), Image.LANCZOS)


def stripes(colours, widths):
	def on(d, s):
		x, i, total = 0.0, 0, sum(widths)
		reps = 4
		while x < s:
			step = widths[i % len(widths)] / total * s / reps
			d.rectangle([x, 0, x + step, s], fill=colours[i % len(colours)])
			x += step
			i += 1
	return on


def waves(ink, count=4):
	def on(d, s):
		r = s / count / 2
		for row in range(-1, count * 4 + 3):
			for col in range(-1, count + 1):
				cx, cy = (col * 2 + (row % 2) + 0.0) * r, row * r / 2
				for k, f in enumerate((1.0, 0.72, 0.44, 0.18)):
					d.ellipse([cx - r * f, cy - r * f, cx + r * f, cy + r * f], fill=on.ground, outline=ink, width=int(s * 0.006))
	return on


def hemp(ink, count=2, width=0.006, dash=None):
	"""Asanoha, the hemp leaf, fitted to a square so it tiles."""
	def on(d, s):
		a, b = s / count / 2, s / count / 4
		def seg(p, q):
			if dash is None:
				d.line([p, q], fill=ink, width=int(s * width))
				return
			n = max(int(np.hypot(q[0] - p[0], q[1] - p[1]) / (s * dash)), 2)
			for k in range(n):
				t0, t1 = (k + 0.18) / n, (k + 0.78) / n
				d.line([(p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t) for t in (t0, t1)], fill=ink, width=int(s * width))
		for i in range(-1, count * 2 + 1):
			for j in range(-1, count + 1):
				# Diamonds a wide and 4b tall, each split into its leaves.
				for ox, oy in ((0, 0),):
					cx, cy = i * a, j * 4 * b + (2 * b if i % 2 else 0)
					top, bottom, left, right = (cx, cy - 2 * b), (cx, cy + 2 * b), (cx - a, cy), (cx + a, cy)
					mid_up, mid_dn = (cx, cy - b * 0.67), (cx, cy + b * 0.67)
					for p, q in ((top, right), (right, bottom), (top, bottom), (left, mid_up), (right, mid_up), (left, mid_dn), (right, mid_dn)):
						seg(p, q)
	return on


def checks(ink, count=8):
	def on(d, s):
		c = s / count
		for i in range(count):
			for j in range(count):
				if (i + j) % 2:
					d.rectangle([i * c, j * c, (i + 1) * c, (j + 1) * c], fill=ink)
	return on


def dots(ink, count=6, size=0.22):
	def on(d, s):
		c = s / count
		for i in range(-1, count + 1):
			for j in range(count + 1):
				cx, cy = (i + (0.5 if j % 2 else 0)) * c, j * c
				d.ellipse([cx - c * size, cy - c * size, cx + c * size, cy + c * size], fill=ink)
	return on


def arrows(ink, count=4):
	def on(d, s):
		w = s / count
		for i in range(count):
			for j in range(-1, count + 1):
				y = j * w + (w / 2 if i % 2 else 0)
				x = i * w
				d.polygon([(x, y), (x + w / 2, y + w * 0.4), (x + w / 2, y + w * 0.9), (x, y + w * 0.5)], fill=ink)
				d.polygon([(x + w, y), (x + w / 2, y + w * 0.4), (x + w / 2, y + w * 0.9), (x + w, y + w * 0.5)], fill=ink)
	return on


def grid(ink, count=5, width=0.012):
	def on(d, s):
		for i in range(count):
			at = (i + 0.5) * s / count
			d.line([(at, 0), (at, s)], fill=ink, width=int(s * width))
			d.line([(0, at), (s, at)], fill=ink, width=int(s * width))
	return on


def waves_on(ground, ink, count=4):
	on = waves(ink, count)
	on.ground = ground
	return on


def bolts() -> None:
	plain = lambda d, s: None
	cloths = [
		(INDIGO, plain), (NAVY, hemp(PALE)), (INDIGO, waves_on(INDIGO, CREAM)), (CREAM, stripes([CREAM, INDIGO, CREAM, NAVY], [5, 1, 1, 1])),
		(MADDER, plain), (MADDER, dots(CREAM)), (PLUM, arrows(CREAM)), (INK, stripes([INK, RUST, INK, MADDER], [6, 1, 2, 1])),
		(MOSS, plain), (MOSS, grid(CREAM)), (RUST, plain), (MUSTARD, checks((120, 84, 30))),
		(CREAM, plain), (INK, checks(CREAM, 6)), (PALE, waves_on(PALE, NAVY)), (NAVY, dots(PALE, 8, 0.12)),
	]
	size = 128
	out = Image.new("RGB", (size * 4, size * 4))
	for i, (ground, on) in enumerate(cloths):
		out.paste(weave(sheet(size, ground, on)), (i % 4 * size, i // 4 * size))
	out.save(OUT / "bolts.png")


def sashiko() -> None:
	size = 512
	stitches = hemp((226, 220, 200), 3, 0.0068, 0.022)
	lines = sheet(size, (0, 0, 0), hemp((255, 255, 255), 3, 0.0075, 0.022))
	weave(sheet(size, (38, 68, 134), stitches), 0.16).save(OUT / "sashiko.png")
	height = np.asarray(lines.convert("L").filter(ImageFilter.GaussianBlur(1.2)), np.float32) / 255
	y, x = np.mgrid[0:size, 0:size]
	# The cloth puckers where it's drawn down between the stitches.
	soft = np.asarray(lines.convert("L").filter(ImageFilter.GaussianBlur(9)), np.float32) / 255
	height = height * 0.9 - soft * 2.2 + 0.05 * ((x + y) % 4 < 2)
	dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * 1.6
	dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * 1.6
	n = np.dstack([-dx, dy, np.ones_like(dx)])
	n /= np.linalg.norm(n, axis=2, keepdims=True)
	Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8)).save(OUT / "sashiko_normal.png")


def kimono() -> None:
	"""Night indigo at the shoulders, waves and a red sun lower down."""
	w, h = 512, 512
	s = 3
	t = np.linspace(0, 1, h * s)[:, None, None]
	ground = np.array(NAVY) * (1 - t) + np.array((36, 76, 152)) * t
	image = Image.fromarray(np.broadcast_to(ground, (h * s, w * s, 3)).astype(np.uint8))
	d = ImageDraw.Draw(image)
	d.ellipse([300 * s, 215 * s, 420 * s, 335 * s], fill=(176, 44, 34))
	r = 32 * s
	for row in range(0, 24):
		cy = (305 + row * 16) * s
		for col in range(-1, 10):
			cx = (col * 2 + row % 2) * r
			swell = 26 * s * np.sin(cx / (w * s) * 6.28)
			deep = min(row / 14, 1)
			fill = tuple(int(a + (b - a) * deep) for a, b in zip((64, 98, 152), (24, 36, 74)))
			for f in (1.0, 0.74, 0.48, 0.22):
				d.ellipse([cx - r * f, cy + swell - r * f, cx + r * f, cy + swell + r * f], fill=fill, outline=(214, 208, 190), width=int(1.6 * s))
	for x, y in ((90, 70), (130, 96), (182, 84), (400, 60)):
		# Plovers.
		d.line([((x - 14) * s, (y - 6) * s), (x * s, y * s), ((x + 14) * s, (y - 8) * s)], fill=(214, 208, 190), width=3 * s)
	weave(image.resize((w, h), Image.LANCZOS)).save(OUT / "kimono.png")


def tatami() -> None:
	"""Rush, woven in ribs across the mat, gone yellow where it's walked on."""
	w, h = 256, 512
	y, x = np.mgrid[0:h, 0:w]
	rib = 0.88 + 0.12 * np.abs(np.sin(x * np.pi / 6)) * (0.9 + 0.1 * (y % 2))
	worn = Image.fromarray((rng.random((8, 4)) * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
	t = (np.asarray(worn, np.float32) / 255)[..., None]
	straw = np.array((150, 142, 86)) * (1 - t) + np.array((172, 142, 82)) * t
	a = straw * (rib * (1 + rng.normal(0, 0.05, (h, w))))[..., None]
	edge = (x < 18) | (x >= w - 18)
	trim = np.array((26, 34, 52)) * (0.85 + 0.3 * (((x // 3 + y // 3) % 3) == 0))[..., None]
	a = np.where(edge[..., None], trim, a)
	Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(OUT / "tatami.png")


def patterns() -> None:
	size, s = 256, 3
	pieces = [
		# Back, sleeve, front, collar: outlines on a unit square.
		[(0.2, 0.06), (0.42, 0.1), (0.58, 0.1), (0.8, 0.06), (0.94, 0.16), (0.82, 0.38), (0.84, 0.95), (0.16, 0.95), (0.18, 0.38), (0.06, 0.16)],
		[(0.1, 0.35), (0.3, 0.12), (0.5, 0.06), (0.7, 0.12), (0.9, 0.35), (0.76, 0.93), (0.24, 0.93)],
		[(0.24, 0.05), (0.5, 0.09), (0.74, 0.44), (0.76, 0.95), (0.2, 0.95), (0.24, 0.4), (0.12, 0.2)],
		[(0.05, 0.3), (0.35, 0.46), (0.65, 0.46), (0.95, 0.3), (0.98, 0.52), (0.68, 0.7), (0.32, 0.7), (0.02, 0.52)],
	]
	out = Image.new("RGBA", (size * 2, size * 2), (164, 134, 92, 0))
	for i, piece in enumerate(pieces):
		big = Image.new("RGBA", (size * s, size * s), (164, 134, 92, 0))
		d = ImageDraw.Draw(big)
		pts = [(x * size * s, y * size * s) for x, y in piece]
		d.polygon(pts, fill=(168, 138, 96, 255))
		middle = np.mean(pts, axis=0)
		inner = [tuple(np.array(p) + (middle - p) * 0.09) for p in pts]
		loop = inner + inner[:1]
		for a, b in zip(loop, loop[1:]):
			n = max(int(np.hypot(b[0] - a[0], b[1] - a[1]) / (9 * s)), 1)
			for k in range(n):
				p, q = [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t) for t in ((k + 0.1) / n, (k + 0.65) / n)]
				d.line([p, q], fill=(60, 40, 26, 255), width=2 * s)
		# The grain line, and darts in red pencil.
		cx, cy = middle
		tall = 26 if i == 3 else 60
		d.line([(cx, cy - tall * s), (cx, cy + tall * s)], fill=(50, 34, 22, 255), width=2 * s)
		for end, way in ((cy - tall * s, 1), (cy + tall * s, -1)):
			d.polygon([(cx, end - 6 * s * way), (cx - 5 * s, end + 6 * s * way), (cx + 5 * s, end + 6 * s * way)], fill=(50, 34, 22, 255))
		if i != 3:
			for side in (-1, 1):
				d.line([(cx + side * 38 * s, cy + 30 * s), (cx + side * 30 * s, cy + 78 * s), (cx + side * 22 * s, cy + 30 * s)], fill=(150, 36, 26, 255), width=2 * s)
		small = big.resize((size, size), Image.LANCZOS)
		a = np.asarray(small).astype(np.float32)
		stain = np.asarray(Image.fromarray((rng.random((6, 6)) * 255).astype(np.uint8)).resize((size, size), Image.BICUBIC), np.float32) / 255
		a[..., :3] *= (0.8 + 0.28 * stain)[..., None]
		out.paste(Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)), (i % 2 * size, i // 2 * size))
	out.save(OUT / "patterns.png")


def smooth(h: int, w: int, across: int) -> np.ndarray:
	"""Soft blotches from 0 to 1, `across` of them, that tile."""
	small = rng.random((across, across))
	small = np.tile(small, (3, 3))
	big = Image.fromarray((small * 255).astype(np.uint8)).resize((w * 3, h * 3), Image.BICUBIC)
	return np.asarray(big, np.float32)[h:h * 2, w:w * 2] / 255


def wear(name: str, fade: float) -> None:
	"""Years of damp, lamp smoke and hands: the dye fades, and stains come up."""
	path = OUT / name
	a = np.asarray(Image.open(path).convert("RGB"), np.float32)
	h, w = a.shape[:2]
	grey = a.mean(axis=2, keepdims=True)
	faded = np.clip(fade * (0.6 + 0.8 * smooth(h, w, 6)), 0, 0.9)[..., None]
	a = a * (1 - faded) + (grey * 0.55 + np.array((52, 46, 38))) * faded
	soot = np.clip((smooth(h, w, 9) * 0.6 + smooth(h, w, 23) * 0.4 - 0.42) * 2.6, 0, 1)[..., None]
	a = a * (1 - 0.5 * soot) + np.array((38, 28, 18)) * 0.5 * soot
	# Tide marks, where the damp stopped.
	tide = smooth(h, w, 5)
	line = np.exp(-((tide - 0.6) / 0.022) ** 2)[..., None]
	a = a * (1 - 0.4 * line) + np.array((58, 40, 22)) * 0.4 * line
	Image.fromarray(np.clip(a * 0.9, 0, 255).astype(np.uint8)).save(path)


if __name__ == "__main__":
	OUT.mkdir(parents=True, exist_ok=True)
	bolts()
	sashiko()
	kimono()
	tatami()
	patterns()
	for name, fade in (("bolts.png", 0.46), ("sashiko.png", 0.3), ("kimono.png", 0.3), ("tatami.png", 0.4)):
		wear(name, fade)
	for path in sorted(OUT.glob("*.png")):
		print(path.name, path.stat().st_size // 1024, "KB")
