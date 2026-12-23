#!/usr/bin/env python3
"""Paint the grime kit's decal textures (RGBA PNGs) from noise.

Run from the repository root:  python3 tools/make_kit_decals.py
Writes assets/kit/decals/*.png. Needs numpy and pillow. Output is
deterministic, and original work, so it is free to use like the CC0 assets.
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

SIZE = 512
OUT = os.path.join("assets", "kit", "decals")
rng = np.random.default_rng(1337)


def value_noise(size: int, cells: int, seed: int) -> np.ndarray:
	"""Smooth tiling-free value noise in 0..1, bilinear-upscaled from a grid."""
	r = np.random.default_rng(seed)
	grid = r.random((cells + 1, cells + 1)).astype(np.float32)
	img = Image.fromarray((grid * 255).astype(np.uint8)).resize((size, size), Image.BICUBIC)
	return np.asarray(img, dtype=np.float32) / 255.0


def fbm(size: int, seed: int, octaves: int = 6, base: int = 4) -> np.ndarray:
	total = np.zeros((size, size), np.float32)
	amp, norm = 1.0, 0.0
	for o in range(octaves):
		total += amp * value_noise(size, base * 2 ** o, seed + o * 31)
		norm += amp
		amp *= 0.5
	return total / norm


def radial(size: int, cx=0.5, cy=0.5, sx=0.5, sy=0.5) -> np.ndarray:
	y, x = np.mgrid[0:size, 0:size].astype(np.float32) / size
	return np.sqrt(((x - cx) / sx) ** 2 + ((y - cy) / sy) ** 2)


def smooth(edge0, edge1, x):
	t = np.clip((x - edge0) / (edge1 - edge0), 0.0, 1.0)
	return t * t * (3 - 2 * t)


def save(name: str, rgb, alpha) -> None:
	rgb = np.broadcast_to(np.asarray(rgb, np.float32), (SIZE, SIZE, 3)) if np.ndim(rgb) == 1 else rgb
	a = np.clip(alpha, 0, 1)
	out = np.dstack([np.clip(rgb, 0, 1), a])
	Image.fromarray((out * 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, name + ".png"))
	print(name)


def tint(base, var, n):
	return np.dstack([np.clip(base[i] + var[i] * (n - 0.5), 0, 1) for i in range(3)])


def dirt():
	n = fbm(SIZE, 1)
	d = radial(SIZE) + (n - 0.5) * 0.9
	breakup = smooth(0.3, 0.7, fbm(SIZE, 2, base=8))
	alpha = smooth(1.0, 0.35, d) * (0.25 + 0.75 * breakup)
	save("dirt", tint((0.22, 0.18, 0.13), (0.16, 0.13, 0.1), fbm(SIZE, 3, base=16)), alpha * 0.9)


def oil():
	n = fbm(SIZE, 11)
	d = radial(SIZE, sx=0.45, sy=0.38) + (n - 0.5) * 0.7
	core = smooth(1.0, 0.55, d)
	ring = smooth(0.95, 0.8, d) - smooth(0.8, 0.6, d) * 0.4
	alpha = np.clip(core * 0.85 + ring * 0.2, 0, 0.95)
	save("oil", tint((0.03, 0.03, 0.035), (0.04, 0.04, 0.05), fbm(SIZE, 12, base=8)), alpha)


def puddle():
	n = fbm(SIZE, 21)
	d = radial(SIZE, sx=0.48, sy=0.36) + (n - 0.5) * 0.8
	alpha = smooth(0.95, 0.6, d) * 0.85
	save("puddle", (0.05, 0.05, 0.05), alpha)


def scorch():
	n = fbm(SIZE, 31)
	d = radial(SIZE) + (n - 0.5) * 0.8
	alpha = smooth(1.0, 0.2, d)
	soot = fbm(SIZE, 32, base=12)
	rgb = tint((0.03, 0.025, 0.02), (0.06, 0.05, 0.04), soot)
	save("scorch", rgb, alpha * (0.7 + 0.3 * soot))


def streaks(name, seed, color, var, count, width_range, alpha_max):
	"""Vertical runs from the top edge, like water or rust bleeding down a wall."""
	r = np.random.default_rng(seed)
	y, x = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32) / SIZE
	wobble = (fbm(SIZE, seed + 1, base=3) - 0.5) * 0.06
	alpha = np.zeros((SIZE, SIZE), np.float32)
	for _ in range(count):
		cx = r.uniform(0.15, 0.85)
		w = r.uniform(*width_range)
		length = r.uniform(0.4, 1.0)
		strength = r.uniform(0.4, 1.0)
		across = smooth(w, w * 0.2, np.abs(x + wobble - cx))
		down = smooth(length, length * 0.3, y) * smooth(0.0, 0.04, y)
		alpha = np.maximum(alpha, across * down * strength)
	top = smooth(0.25, 0.0, y) * smooth(0.0, 0.03, y) * smooth(0.45, 0.1, np.abs(x - 0.5))
	alpha = np.maximum(alpha, top * 0.9)
	alpha *= 0.6 + 0.4 * fbm(SIZE, seed + 2, base=20)
	save(name, tint(color, var, fbm(SIZE, seed + 3, base=10)), alpha * alpha_max)


def graffiti(name, seed, text, color, font_size):
	"""Spray-painted gang tag: text plus overspray, chipped by noise."""
	img = Image.new("L", (SIZE, SIZE), 0)
	draw = ImageDraw.Draw(img)
	font = None
	for path in ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
			"/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf"):
		if os.path.exists(path):
			font = ImageFont.truetype(path, font_size)
			break
	if font is None:
		font = ImageFont.load_default()
	box = draw.textbbox((0, 0), text, font=font)
	w, h = box[2] - box[0], box[3] - box[1]
	draw.text(((SIZE - w) / 2 - box[0], (SIZE - h) / 2 - box[1]), text, fill=255, font=font)
	r = np.random.default_rng(seed)
	# A slash and drips under the letters.
	draw.line([(SIZE * 0.12, SIZE * 0.68), (SIZE * 0.88, SIZE * 0.6)], fill=255, width=10)
	for _ in range(7):
		x0 = r.uniform(SIZE * 0.2, SIZE * 0.8)
		y0 = SIZE / 2 + h / 2 - 4
		draw.line([(x0, y0), (x0, y0 + r.uniform(20, 90))], fill=255, width=4)
	img = img.rotate(r.uniform(-8, 8), resample=Image.BICUBIC)
	core = np.asarray(img, np.float32) / 255
	spray = np.asarray(img.filter(ImageFilter.GaussianBlur(9)), np.float32) / 255
	alpha = np.maximum(core * 0.95, spray * 0.45)
	alpha *= smooth(0.25, 0.55, fbm(SIZE, seed + 5, base=12) + 0.15)
	save(name, tint(color, (0.1, 0.1, 0.1), fbm(SIZE, seed + 6, base=16)), alpha)


def stencil(name, seed, text, color):
	"""Faded stencilled warning text, for walls and shutters."""
	img = Image.new("L", (SIZE, SIZE // 2), 0)
	draw = ImageDraw.Draw(img)
	path = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"
	font = ImageFont.truetype(path, 64) if os.path.exists(path) else ImageFont.load_default()
	lines = text.split("\n")
	y = 30
	for line in lines:
		box = draw.textbbox((0, 0), line, font=font)
		draw.text(((SIZE - (box[2] - box[0])) / 2, y), line, fill=255, font=font)
		y += 90
	full = Image.new("L", (SIZE, SIZE), 0)
	full.paste(img, (0, SIZE // 4))
	a = np.asarray(full, np.float32) / 255
	a *= smooth(0.3, 0.6, fbm(SIZE, seed, base=16) + 0.2)
	save(name, color, a * 0.9)


def hazard():
	"""Worn yellow and black hazard stripes, opaque, for edges and doors."""
	y, x = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32) / SIZE
	band = ((x + y) * 4.0) % 1.0 < 0.5
	wear = fbm(SIZE, 41, base=16)
	yellow = np.array((0.75, 0.55, 0.08), np.float32)
	black = np.array((0.05, 0.05, 0.05), np.float32)
	metal = np.array((0.32, 0.3, 0.28), np.float32)
	rgb = np.where(band[..., None], yellow, black)
	chipped = (wear < 0.38)[..., None]
	rgb = np.where(chipped, metal * (0.6 + wear[..., None]), rgb)
	rgb *= (0.65 + 0.35 * fbm(SIZE, 42, base=8))[..., None]
	save("hazard_stripes", rgb, np.ones((SIZE, SIZE), np.float32))


def litter_sheet():
	"""Four paper and wrapper scraps in a 2x2 atlas, for scattered litter."""
	rgb = np.zeros((SIZE, SIZE, 3), np.float32)
	alpha = np.zeros((SIZE, SIZE), np.float32)
	half = SIZE // 2
	colors = [(0.62, 0.58, 0.5), (0.55, 0.12, 0.1), (0.2, 0.32, 0.45), (0.5, 0.45, 0.2)]
	for i, col in enumerate(colors):
		ox, oy = (i % 2) * half, (i // 2) * half
		n = fbm(half, 50 + i, base=4)
		d = radial(half, sx=0.38, sy=0.3 if i % 2 else 0.4) + (n - 0.5) * 0.5
		a = (d < 0.8).astype(np.float32)
		crumple = fbm(half, 60 + i, base=12)
		c = tint(col, (0.25, 0.25, 0.25), crumple) * (0.55 + 0.45 * crumple)[..., None]
		grime = fbm(half, 70 + i, base=6)
		c *= (0.5 + 0.5 * grime)[..., None]
		rgb[oy:oy + half, ox:ox + half] = c
		alpha[oy:oy + half, ox:ox + half] = a
	save("litter", rgb, alpha)


def main():
	os.makedirs(OUT, exist_ok=True)
	dirt()
	oil()
	puddle()
	scorch()
	streaks("leak", 81, (0.1, 0.11, 0.1), (0.05, 0.05, 0.05), 9, (0.01, 0.035), 0.8)
	streaks("rust_streak", 91, (0.36, 0.17, 0.07), (0.15, 0.08, 0.04), 7, (0.012, 0.04), 0.85)
	graffiti("graffiti_1", 101, "SKULLZ", (0.75, 0.1, 0.12), 110)
	graffiti("graffiti_2", 111, "ZN-9", (0.1, 0.55, 0.7), 150)
	graffiti("graffiti_3", 121, "RUST KINGS", (0.85, 0.75, 0.15), 70)
	stencil("stencil_sector", 131, "SECTOR 14\nZONE I-22", (0.8, 0.78, 0.7))
	stencil("stencil_warning", 141, "NO ENTRY\nBY ORDER", (0.85, 0.2, 0.12))
	hazard()
	litter_sheet()


if __name__ == "__main__":
	main()
