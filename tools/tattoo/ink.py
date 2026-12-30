#!/usr/bin/env python3
"""Makes Sumi-ba's tattoos (scripts/tattoo) out of Edo ink paintings.

    pip install numpy scipy Pillow
    python3 tools/tattoo/ink.py SOURCES [dragon carp tortoise crown paper]

SOURCES is a folder with the pictures in PAINTINGS, all CC0, from the
Smithsonian's open access bucket (fetched there if they're missing). Writes

  assets/tattoo/<design>_skin.webp  ink with alpha, laid out over the
      survivor's skin texture: the painting across the back, and a pattern
      round the shoulders and down both arms to the wrists;
  assets/tattoo/flash.webp          the sheets pinned up in the shop, four
      across and three down (SHEETS, and TattooKit.SHEETS);
  assets/tattoo/screen.webp, scroll.webp   the folding screen, the hanging scroll.
"""
import json
import struct
import sys
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

Image.MAX_IMAGE_PIXELS = None
ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/tattoo"
BUCKET = "https://smithsonian-open-access.s3-us-west-2.amazonaws.com/media/"
PAINTINGS = {
	"ascending": "fs/FS-F1904.190_001", "descending": "fs/FS-F1904.189_001", "clouds": "fs/FS-F1904.276_001",
	"carp": "fs/FS-6881_10", "tortoise": "fs/FS-6857_07", "turtle": "fs/FS-6858_09", "weeds": "fs/FS-6880_07",
	"actors": "chsdm/CHSDM-CHP1989", "banner": "chsdm/CHSDM-770BBAD925E62-000001", "waves": "fs/FS-5619_06",
	"toad": "fs/FS-5452_01", "screen": "fs/FS-F1905.230_001",
}
SIZE = 2048
## The part of the back the painting covers, in the rest pose (metres).
BACK = (-0.215, 0.98, 0.215, 1.6)
## Ink tones, 0 to 1. The first is the outline, the second the colour.
SUMI = np.array([0.03, 0.045, 0.06])
TINTS = {"dragon": (0.02, 0.5, 0.45), "carp": (0.4, 0.13, 0.78), "tortoise": (0.93, 0.88, 0.74), "crown": (0.72, 0.42, 0.08)}

## What the pattern's in, where that isn't the same: the sea round the carp.
SLEEVES = {"carp": (0.2, 0.25, 0.42)}

## Each painting's middle on the back's sheet, and its height, as shares of it.
SET_IN = {"dragon": ((.53, .455), .86), "carp": ((.5, .45), .82), "tortoise": ((.5, .44), .86), "crown": ((.5, .44), .8)}


def painting(folder, name, most=2600):
	path = folder / (PAINTINGS[name].split("/")[1] + ".jpg")
	if not path.exists():
		urllib.request.urlretrieve(BUCKET + PAINTINGS[name] + ".jpg", path)
	im = Image.open(path)
	im.draft("RGB", (most, most))
	im = im.convert("RGB")
	im.thumbnail((most, most), Image.LANCZOS)
	return im


def part(im, x0, y0, x1, y1):
	w, h = im.size
	return im.crop((int(w * x0), int(h * y0), int(w * x1), int(h * y1)))


def ramp(value, low, high):
	t = np.clip((value - low) / (high - low), 0, 1)
	return t * t * (3 - 2 * t)


def grey(im):
	return np.asarray(im.convert("L"), np.float32) / 255


def paper_out(im, wide=60):
	"""How dark each spot is against the paper round it, 0 to 1."""
	g = grey(im)
	paper = ndimage.zoom(ndimage.percentile_filter(ndimage.zoom(g, 1 / 8, order=1), 85, size=wide // 4), 8, order=1)
	paper = np.pad(paper, [(0, max(0, g.shape[0] - paper.shape[0])), (0, max(0, g.shape[1] - paper.shape[1]))], mode="edge")[:g.shape[0], :g.shape[1]]
	return np.clip(1 - g / np.maximum(paper, 0.05), 0, 1)


def rgba(color, alpha):
	return np.dstack([np.clip(color, 0, 1), np.clip(alpha, 0, 1)]).astype(np.float32)


def over(top, under):
	a = top[..., 3:]
	b = under[..., 3:] * (1 - a)
	alpha = a + b
	return np.dstack([(top[..., :3] * a + under[..., :3] * b) / np.maximum(alpha, 1e-4), alpha])


def fit(art, turn, center, height, shape):
	"""`art` turned clockwise and set into a sheet of `shape`, `height` of it high, its middle at `center`."""
	im = Image.fromarray((np.dstack([art[..., :3] * art[..., 3:], art[..., 3:]]) * 255).astype(np.uint8), "RGBA")
	im = im.rotate(-turn, Image.BICUBIC, expand=True)
	scale = height * shape[0] / im.size[1]
	im = im.resize((int(im.size[0] * scale), int(im.size[1] * scale)), Image.LANCZOS)
	sheet = Image.new("RGBA", (shape[1], shape[0]))
	sheet.paste(im, (int(center[0] * shape[1] - im.size[0] / 2), int(center[1] * shape[0] - im.size[1] / 2)))
	out = np.asarray(sheet, np.float32) / 255
	return np.dstack([out[..., :3] / np.maximum(out[..., 3:], 1e-3), out[..., 3]])


# --- The four designs, each drawn on a sheet the shape of the back ----------------------

SHEET = (1442, 1000)


def feather(shape, edge):
	h, w = shape
	y, x = np.mgrid[0:h, 0:w]
	d = np.minimum(np.minimum(x, w - 1 - x) / (edge * w), np.minimum(y, h - 1 - y) / (edge * w))
	return ramp(d, 0, 1)


def dragon(folder):
	im = painting(folder, "ascending", 5200)
	w, h = im.size
	im = im.crop((int(w * .355), int(h * .352), int(w * .637), int(h * .605)))
	im = im.resize((SHEET[1], SHEET[0]), Image.LANCZOS) if abs(im.size[0] / im.size[1] - SHEET[1] / SHEET[0]) < .03 else im.resize((SHEET[1], int(im.size[1] * SHEET[1] / im.size[0])), Image.LANCZOS)
	sheet = Image.new("RGB", (SHEET[1], SHEET[0]))
	sheet.paste(im, (0, (SHEET[0] - im.size[1]) // 2))
	g = grey(sheet)
	low, high = np.percentile(g, [4, 98.5])
	g = np.clip((g - low) / (high - low), 0, 1)
	light = ramp(g, .22, .85)
	color = SUMI + (np.array(TINTS["dragon"]) - SUMI) * light[..., None]
	red = np.asarray(sheet, np.float32) / 255
	hot = ramp(red[..., 0] - red[..., 1], .16, .28)[..., None]
	color = color * (1 - hot) + np.array([.6, .05, .04]) * hot
	return rgba(color, .93 - .62 * light) * np.dstack([np.ones(SHEET)] * 3 + [feather(SHEET, .08)])


def carp(folder):
	im = painting(folder, "carp", 2200)
	dark = paper_out(im)
	line = ndimage.gaussian_filter(ramp(dark, .16, .42), .8)
	# What the lines close in, a bit at a time, is scales and fins.
	shut = ndimage.binary_dilation(dark > .15, iterations=3)
	bits, count = ndimage.label(~shut)
	area = ndimage.sum_labels(np.ones_like(bits), bits, np.arange(count + 1))
	fish = (area < 9000)[bits] | shut
	fish = ndimage.binary_opening(ndimage.binary_closing(fish, iterations=6), iterations=9)
	body = ndimage.gaussian_filter(fish.astype(np.float32), 2.0)
	# Each scale darker toward one edge, as if it were shaded by hand.
	depth = ndimage.distance_transform_edt(~(dark > .2))
	shade = np.clip(depth / 16, 0, 1)
	color = np.array(TINTS["carp"]) * (.45 + .75 * shade[..., None])
	art = over(rgba(np.broadcast_to(SUMI, color.shape), np.clip(line * 1.25, 0, .96)), rgba(color, body * (.86 - .4 * shade)))
	art[..., 3] *= feather(art.shape[:2], .01)
	return fit(art, 112, (.5, .5), 1.06, SHEET)


def tortoise(folder):
	im = painting(folder, "tortoise", 2200)
	px = np.asarray(im, np.float32) / 255
	dark = paper_out(im, 260)
	ink = ramp(dark, .08, .62)
	bone = np.array(TINTS["tortoise"])
	# The lines on the shell are the light ones: they, and the wave's, go in ossium.
	local = grey(im) - ndimage.gaussian_filter(grey(im), 14)
	seam = ramp(local, .015, .07) * ramp(ndimage.gaussian_filter(dark, 10), .12, .3)
	red = ramp(px[..., 0] - px[..., 1], .22, .34)[..., None]
	color = SUMI * (1 - red) + np.array([.5, .05, .06]) * red
	art = over(rgba(np.broadcast_to(bone, px.shape), seam * .92), rgba(color, ink * .94))
	art[..., 3] *= feather(art.shape[:2], .05)
	return fit(art, 52, (.5, .5), 1.12, SHEET)


def crown(_folder):
	"""Three spikes over a barbell, brushed on fast by somebody who'd rather not."""
	scale = 2
	w, h = SHEET[1] * scale, SHEET[0] * scale
	rng = np.random.default_rng(9)
	ink = np.zeros((h, w), np.float32)
	def stroke(points, width):
		nonlocal ink
		points = np.array(points, float) * [w, h]
		steps = 260
		bristles = [(rng.uniform(-1, 1), rng.uniform(.35, 1), rng.uniform(.62, 1.3)) for _ in range(46)]
		layer = Image.new("L", (w, h))
		draw = ImageDraw.Draw(layer)
		length = np.r_[0, np.cumsum(np.hypot(*np.diff(points, axis=0).T))]
		t = np.linspace(0, length[-1], steps)
		px, py = np.interp(t, length, points[:, 0]), np.interp(t, length, points[:, 1])
		px, py = ndimage.gaussian_filter1d(px, 3, mode="nearest"), ndimage.gaussian_filter1d(py, 3, mode="nearest")
		nx, ny = -np.gradient(py), np.gradient(px)
		norm = np.maximum(np.hypot(nx, ny), 1e-3)
		swell = width * w * (.82 + .25 * np.sin(np.linspace(.3, 2.6, steps)))
		for side, tone, stop in bristles:
			n = int(steps * min(stop, 1))
			line = [(px[i] + nx[i] / norm[i] * swell[i] * side, py[i] + ny[i] / norm[i] * swell[i] * side) for i in range(n)]
			draw.line(line, fill=int(255 * (.72 + .28 * tone)), width=int(width * w * .13) + 2)
		ink = np.maximum(ink, np.asarray(layer, np.float32) / 255)
	stroke([(.17, .27), (.24, .55)], .034)
	stroke([(.17, .27), (.35, .46)], .03)
	stroke([(.35, .46), (.5, .15)], .034)
	stroke([(.5, .15), (.65, .46)], .034)
	stroke([(.65, .46), (.83, .27)], .03)
	stroke([(.83, .27), (.76, .55)], .034)
	stroke([(.2, .575), (.8, .565)], .045)
	stroke([(.08, .78), (.92, .77)], .022)
	for side in (-1, 1):
		stroke([(.5 + side * .3, .68), (.5 + side * .3, .88)], .03)
		stroke([(.5 + side * .385, .72), (.5 + side * .385, .84)], .024)
	for x, y in ((.17, .25), (.5, .125), (.83, .25)):
		yy, xx = np.ogrid[0:h, 0:w]
		ink = np.maximum(ink, (np.hypot(xx - x * w, yy - y * h) < .043 * w).astype(np.float32))
	ink = np.asarray(Image.fromarray((ndimage.gaussian_filter(ink, 1.6) * 255).astype(np.uint8)).resize((SHEET[1], SHEET[0]), Image.LANCZOS), np.float32) / 255
	fat = ndimage.gaussian_filter((ndimage.grey_dilation(ink, size=(15, 15))), 1.5)
	# Teal, violet and bone running through the gold: it takes all three.
	y, x = np.mgrid[0:SHEET[0], 0:SHEET[1]] / SHEET[1]
	drift = .5 + .5 * np.sin(x * 7 + 2.2 * np.sin(y * 5))
	mix = np.array(TINTS["dragon"]) * (1 - drift[..., None]) + np.array(TINTS["carp"]) * drift[..., None]
	gold = np.array(TINTS["crown"])
	color = gold + (mix - gold) * .2
	color = color * (.6 + .5 * ink[..., None])
	return over(rgba(color, ink * .93), rgba(np.broadcast_to(SUMI, color.shape), fat * .92))


# --- Patterns for the arms, over (round the arm, along it) in metres ---------------------

def scales(u, v, size):
	"""Overlapping scales pointing down the arm: (distance from the rim, 0 to 1 across each)."""
	best = np.full(u.shape, 9.0)
	for row in (1, 0):
		r = np.floor(v / (size * .5)) - row + 1
		cu = (np.floor(u / size - (r % 2) * .5) + .5 + (r % 2) * .5) * size
		cv = (r - 1) * size * .5
		d = np.hypot(u - cu, v - cv) / (size * .56)
		best = np.where((d < 1) & (best > 1), d, best)
	return np.minimum(best, 1)


def pattern(kind, u, v):
	"""(line, light): how much is outline and how much shows the design's colour."""
	if kind == "dragon":
		d = scales(u, v, .034)
		return ramp(d, .8, .92), ramp(1 - d, .1, .9)
	if kind == "carp":
		# Seigaiha, the sea in rings.
		d = scales(u, -v, .05)
		rings = np.abs(np.sin(d * np.pi * 3.5 + .4))
		return 1 - ramp(rings, .2, .5), ramp(rings, .4, .95) * .9
	if kind == "tortoise":
		# Kikko: hexagons, one inside the other.
		s = .021
		q = np.stack([u / (s * 3 ** .5), v / (s * 1.5)])
		best = np.full(u.shape, 9.0)
		for off in (0, 1):
			cu = np.round(q[0] - off * .5) + off * .5
			cv = np.round((q[1] - off) / 2) * 2 + off
			du, dv = np.abs(u - cu * s * 3 ** .5), np.abs(v - cv * s * 1.5)
			best = np.minimum(best, np.maximum(du / (s * .866), (du * .5 + dv * .866) / (s * .866)))
		edge = np.maximum(ramp(best, .84, .93), ramp(best, .38, .46) * (1 - ramp(best, .54, .62)))
		return 1 - edge, edge
	# Chain, for the Kings.
	s = .03
	row = np.floor(u / s)
	cu, cv = u / s - row - .5, (v / (s * 1.35) + (row % 2) * .5) % 1 - .5
	ring = np.abs(np.hypot(cu * 1.25, cv * .95) - .36)
	link = 1 - ramp(ring, .06, .11)
	return 1 - link, link * .9


# --- Onto the skin ------------------------------------------------------------------------

KINDS = {5126: "f4", 5123: "u2", 5125: "u4", 5121: "u1"}
WIDTHS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


class Body:
	"""The survivor's skin mesh, spread out over its texture."""

	def __init__(self):
		data = (ROOT / "assets/characters/player.glb").read_bytes()
		n = struct.unpack("<I", data[12:16])[0]
		self.j, self.b = json.loads(data[20:20 + n]), data[28 + n:]
		mesh = next(i for i, m in enumerate(self.j["meshes"]) if self.j["materials"][m["primitives"][0]["material"]]["name"] == "survivor.body")
		prim = self.j["meshes"][mesh]["primitives"][0]
		at = prim["attributes"]
		pos, nor, uv = self.read(at["POSITION"]), self.read(at["NORMAL"]), self.read(at["TEXCOORD_0"])
		tris = self.read(prim["indices"]).reshape(-1, 3)
		skin = self.j["skins"][next(node["skin"] for node in self.j["nodes"] if node.get("mesh") == mesh)]
		binds = self.read(skin["inverseBindMatrices"]).reshape(-1, 4, 4).transpose(0, 2, 1)
		names = [self.j["nodes"][i]["name"] for i in skin["joints"]]
		self.joint = {name: np.linalg.inv(binds[i])[:3, 3] for i, name in enumerate(names)}
		joints, weights = self.read(at["JOINTS_0"]), self.read(at["WEIGHTS_0"]).astype(np.float32)
		weights = weights / weights.sum(1, keepdims=True)
		def share(words):
			picked = np.array([any(w in name for w in words) for name in names])
			return (picked[joints] * weights).sum(1)
		arm = share(["upperarm", "lowerarm", "hand", "thumb", "index", "middle", "ring", "pinky"])
		hand = share(["hand", "thumb", "index", "middle", "ring", "pinky"])
		head = share(["head"])
		rows = np.column_stack([pos, nor, arm, hand, head]).astype(np.float32)
		self.map = np.zeros((SIZE, SIZE, rows.shape[1]), np.float32)
		self.hit = np.zeros((SIZE, SIZE), bool)
		for t in tris:
			if pos[t, 1].min() < .9:
				continue
			self.fill(uv[t] * SIZE, rows[t])
		# A few pixels past every seam, so it doesn't show when it's far off.
		near = ndimage.distance_transform_edt(~self.hit, return_distances=True, return_indices=True)
		self.map = self.map[near[1][0], near[1][1]]
		self.use = near[0] < 6

	def read(self, i):
		a = self.j["accessors"][i]
		v = self.j["bufferViews"][a["bufferView"]]
		kind, width = np.dtype(KINDS[a["componentType"]]), WIDTHS[a["type"]]
		start = v.get("byteOffset", 0) + a.get("byteOffset", 0)
		stride = v.get("byteStride", kind.itemsize * width)
		raw = np.frombuffer(self.b, np.uint8, stride * (a["count"] - 1) + kind.itemsize * width, start)
		rows = np.lib.stride_tricks.as_strided(raw, (a["count"], kind.itemsize * width), (stride, 1))
		return np.ascontiguousarray(rows).view(kind).reshape(a["count"], width)

	def fill(self, p, rows):
		x0, y0 = np.maximum(np.floor(p.min(0)).astype(int), 0)
		x1, y1 = np.minimum(np.ceil(p.max(0)).astype(int), SIZE - 1)
		area = (p[1, 0] - p[0, 0]) * (p[2, 1] - p[0, 1]) - (p[2, 0] - p[0, 0]) * (p[1, 1] - p[0, 1])
		if abs(area) < 1e-9:
			return
		y, x = np.mgrid[y0:y1 + 1, x0:x1 + 1] + .5
		b = ((x - p[0, 0]) * (p[2, 1] - p[0, 1]) - (p[2, 0] - p[0, 0]) * (y - p[0, 1])) / area
		c = ((p[1, 0] - p[0, 0]) * (y - p[0, 1]) - (x - p[0, 0]) * (p[1, 1] - p[0, 1])) / area
		inside = (b >= -.001) & (c >= -.001) & (b + c <= 1.001)
		got = (1 - b - c)[inside, None] * rows[0] + b[inside, None] * rows[1] + c[inside, None] * rows[2]
		self.map[y0:y1 + 1, x0:x1 + 1][inside] = got
		self.hit[y0:y1 + 1, x0:x1 + 1] |= inside


def on_skin(body, kind, sheet):
	pos, nor = body.map[..., :3], body.map[..., 3:6]
	arm, hand, head = body.map[..., 6], body.map[..., 7], body.map[..., 8]
	x, y = pos[..., 0], pos[..., 1]
	# Round and along the nearer arm.
	u, v = np.zeros(x.shape), np.zeros(x.shape)
	for side in "lr":
		a, e, w = (body.joint[f"{bone}_{side}"] for bone in ("upperarm", "lowerarm", "hand"))
		mine = (x > 0) == (a[0] > 0)
		for start, end, before in ((a, e, 0.0), (e, w, np.linalg.norm(e - a))):
			axis = (end - start) / np.linalg.norm(end - start)
			along = (pos - start) @ axis
			here = mine & ((along >= 0) if before else (along < np.linalg.norm(e - a)))
			front = np.array([0, 0, 1.0]) - axis * axis[2]
			front /= np.linalg.norm(front)
			off = pos - start - along[..., None] * axis
			angle = np.arctan2(off @ np.cross(axis, front), off @ front)
			u[here], v[here] = (angle * .046)[here], (before + along)[here]
	# On the body the pattern hangs straight down.
	torso = 1 - ramp(arm, .35, .65)
	u, v = np.where(torso > .5, x, u), np.where(torso > .5, 1.5 - y, v)
	line, light = pattern(kind, u, v)
	light = light * (1 - .55 * torso)  # Quieter behind the painting.
	color = SUMI + (np.array(SLEEVES.get(kind, TINTS[kind])) - SUMI) * light[..., None]
	thick = .9 * line + (.5 if kind != "tortoise" else .84) * (1 - line)
	# Wind and cloud: the pattern comes and goes through bands of plain dark ink.
	rng = np.random.default_rng(4)
	waves = sum(np.sin(pos @ rng.normal(0, 26, 3) + rng.uniform(0, 6)) for _ in range(5)) / 5
	cloud = ramp(np.abs(waves), .07, .11)[..., None]
	color = color * cloud + SUMI * (1 - cloud)
	thick = np.where(np.abs(waves) < .085, .88, thick)
	rim = (np.abs(np.abs(waves) - .1) < .014)
	thick = np.where(rim, .12, thick)
	# Where it stops: the wrist, a curve over the chest, the hairline, the waist.
	wobble = .012 * np.sin(x * 55) + .008 * np.sin(y * 90 + x * 20)
	front = ramp(nor[..., 2], -.05, .12)
	chest = ramp(y + .55 * np.abs(x) + wobble, 1.485, 1.492) * ramp(np.abs(x), .062, .068)
	back = ramp(y + wobble, 1.0, 1.006)
	area = np.maximum(arm > .5, chest * front + back * (1 - front))
	area = area * (1 - ramp(hand, .45, .55)) * (1 - ramp(head, .25, .3)) * ramp(1.585 + .3 * np.abs(x) - y + wobble * .5, 0, .005)
	skin = rgba(color, thick * area)
	# The painting itself, square on to the back.
	px = (BACK[2] - x) / (BACK[2] - BACK[0]) * (SHEET[1] - 1)
	py = (BACK[3] - y) / (BACK[3] - BACK[1]) * (SHEET[0] - 1)
	flat = np.dstack([sheet[..., :3] * sheet[..., 3:], sheet[..., 3]])
	art = np.dstack([ndimage.map_coordinates(flat[..., k], [py, px], order=1) for k in range(4)])
	art = np.dstack([art[..., :3] / np.maximum(art[..., 3:], 1e-3), art[..., 3]])
	facing = ramp(-nor[..., 2], .05, .3) * (1 - ramp(arm, .45, .75)) * area
	art[..., 3] *= facing
	# Clear skin round the figure, then plain dark ink behind that, so it reads from a distance.
	shape = ndimage.gaussian_filter((sheet[..., 3] > .25).astype(np.float32), 16 if kind != "dragon" else 3)
	halo = ndimage.map_coordinates(shape, [py, px], order=1) * facing
	skin[..., 3] *= 1 - ramp(halo, .04, .3)
	skin = over(art, skin)
	skin[..., 3] *= body.use * .97
	return skin


# --- What's on the walls ------------------------------------------------------------------

CELL = (512, 682)
## Which painting's on each sheet, how much of it, and how far it's turned.
SHEETS = [
	("clouds", (.32, .3, .86, .97), 0), ("banner", (.03, .02, .97, .97), 0), ("carp", (0, 0, 1, 1), 90), ("tortoise", (.0, .1, .78, 1), 0),
	("actors", (.06, .06, .95, .9), 0), ("descending", (.36, .62, .635, .79), 0), ("turtle", (0, .1, .85, .95), 0), ("weeds", (0, 0, .8, .8), 0),
	("ascending", (.36, .36, .635, .53), 0), ("waves", (.3, .1, .95, .92), 0), ("crown", None, 0), ("toad", (.1, .08, .9, .97), 0),
]


def aged(im, rng):
	"""Handled, pinned up and taken down: creases, thumbprints and a stain or two."""
	px = np.asarray(im, np.float32) / 255
	h, w = px.shape[:2]
	y, x = np.mgrid[0:h, 0:w]
	tone = ndimage.zoom(rng.normal(0, 1, (12, 9)), (h / 12, w / 9), order=3)[:h, :w] * .035
	edge = np.minimum(np.minimum(x, w - x), np.minimum(y, h - y))
	tone -= .22 * np.exp(-edge / 14)
	for _ in range(2):
		tone -= .06 * np.exp(-np.abs((y - rng.uniform(.2, .8) * h) + (x - w / 2) * rng.uniform(-.1, .1)) / 1.6)
	px = px * (1 + tone[..., None]) * [1, .965, .9]
	return Image.fromarray((np.clip(px, 0, 1) * 255).astype(np.uint8))


def paper(folder):
	rng = np.random.default_rng(31)
	atlas = Image.new("RGB", (CELL[0] * 4, CELL[1] * 3))
	for i, (name, share, turn) in enumerate(SHEETS):
		if name == "crown":
			art = Image.fromarray((np.clip(crown(folder), 0, 1) * 255).astype(np.uint8), "RGBA").resize((380, 548), Image.LANCZOS)
			sheet = Image.new("RGB", CELL, (206, 192, 160))
			sheet.paste(art, (66, 67), art)
		else:
			im = part(painting(folder, name, 4200), *share).rotate(-turn, expand=True)
			w, h = im.size
			want = CELL[0] / CELL[1]
			cut = (min(w, h * want), min(h, w / want))
			box = [(w - cut[0]) / 2, (h - cut[1]) / 2, (w + cut[0]) / 2, (h + cut[1]) / 2]
			sheet = im.crop([int(b) for b in box]).resize(CELL, Image.LANCZOS)
		atlas.paste(aged(sheet, rng), (i % 4 * CELL[0], i // 4 * CELL[1]))
	picture("flash", atlas.resize((2048, 2048), Image.LANCZOS))
	picture("screen", part(painting(folder, "screen", 4600), .006, .01, .994, .99).resize((2048, 922), Image.LANCZOS))
	picture("scroll", part(painting(folder, "ascending", 6000), .353, .338, .637, .822).resize((420, 2048), Image.LANCZOS))


def picture(name, im):
	path = OUT / f"{name}.webp"
	im.save(path, quality=82, method=6)
	print(path.relative_to(ROOT), im.size, f"{path.stat().st_size / 1024:.0f} KB")


def save(name, art):
	im = Image.fromarray((np.clip(art, 0, 1) * 255).round().astype(np.uint8), "RGBA")
	path = OUT / f"{name}.webp"
	im.save(path, quality=86, method=6)
	print(path.relative_to(ROOT), im.size, f"{path.stat().st_size / 1024:.0f} KB")


def main():
	folder = Path(sys.argv[1])
	wanted = sys.argv[2:] or ["dragon", "carp", "tortoise", "crown", "paper"]
	OUT.mkdir(exist_ok=True)
	# Set in from the sheet's edges, and up a bit, clear of the waistband.
	sheets = {name: fit(globals()[name](folder), 0, *SET_IN[name], SHEET) for name in wanted if name != "paper"}
	if "paper" in wanted:
		paper(folder)
	if sheets:
		body = Body()
		for name, sheet in sheets.items():
			save(name + "_skin", on_skin(body, name, sheet))


if __name__ == "__main__":
	main()
