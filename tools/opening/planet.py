#!/usr/bin/env python3
"""Paints Ichiro Prime as it looks from orbit, for the opening film
(scripts/story/opening/opening_orbit.gd): a rust and ash world with the city
grown over it like a blight, out from the Jade Palace.

Two maps, both looking straight down on the Palace and laid out so that a
pixel is the same angle everywhere (azimuthal equidistant): planet_*, the
whole of the near side and a bit round the edge, and palace_*, the middle of
it close up. Each comes as `ground` (what the sun lights), `lights` (what shines at night)
and `smog` (how thick it is over it).

    pip install numpy pillow
    python3 tools/opening/planet.py assets/opening          # about five minutes
    python3 tools/opening/planet.py /tmp/try size=768       # a quick look
    python3 tools/opening/planet.py /tmp/try palace         # one of them
"""

import sys
from pathlib import Path

import numpy as np
from PIL import Image

## How far from the Palace each map reaches, in degrees (opening_orbit.gd has them too).
REACH = {"planet": 112.0, "palace": 17.0}
SEED = 13


def lattice(i, j, k, seed):
	h = (i * 374761393 + j * 668265263 + k * 1274126177 + seed * 974711) & 0xFFFFFFFF
	h = ((h ^ (h >> 13)) * 1103515245) & 0xFFFFFFFF
	return ((h ^ (h >> 16)) & 0xFFFFFF).astype(np.float32) / 0xFFFFFF


def noise(p, seed):
	"""Value noise over space, -1 to 1."""
	i = np.floor(p).astype(np.int64)
	f = (p - i).astype(np.float32)
	f = f * f * f * (f * (f * 6 - 15) + 10)
	x, y, z = i[..., 0], i[..., 1], i[..., 2]
	out = 0.0
	for dx in (0, 1):
		wx = f[..., 0] if dx else 1 - f[..., 0]
		for dy in (0, 1):
			wy = f[..., 1] if dy else 1 - f[..., 1]
			for dz in (0, 1):
				wz = f[..., 2] if dz else 1 - f[..., 2]
				out = out + wx * wy * wz * lattice(x + dx, y + dy, z + dz, seed)
	return out * 2 - 1


# Every octave's grid lies a different way, so none of it shows.
TURNS = [np.linalg.qr(np.random.default_rng(SEED + k).normal(size=(3, 3)))[0].astype(np.float32) for k in range(12)]


def fbm(p, freq, octaves, seed, gain=0.5):
	total, amp, norm = 0.0, 1.0, 0.0
	for o in range(octaves):
		total = total + amp * noise(p @ TURNS[(seed + o) % 12] * freq + o * 17.3, seed + o)
		norm += amp
		amp *= gain
		freq *= 2.03
	return total / norm


def ridge(p, freq, octaves, seed):
	"""Thin bright lines, like veins, 0 to 1."""
	total, amp, norm, keep = 0.0, 1.0, 0.0, 1.0
	for o in range(octaves):
		r = (1 - np.abs(noise(p @ TURNS[(seed + o) % 12] * freq + o * 9.1, seed + o))) ** 3
		total = total + amp * r * keep
		keep = np.clip(r * 1.6, 0, 1)
		norm += amp
		amp *= 0.6
		freq *= 2.1
	return total / norm


def step(a, b, x):
	t = np.clip((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)


def blocks(u, v, size, seed):
	"""City blocks, flat on the map: a tone for each (0 to 1), and how near its street (0 to 1)."""
	a, b = u / size, v / size
	i, j = np.floor(a).astype(np.int64), np.floor(b).astype(np.int64)
	tone = lattice(i, j, i * 0, seed)
	edge = np.minimum(np.minimum(a - i, 1 - (a - i)), np.minimum(b - j, 1 - (b - j)))
	return tone, 1 - step(0.02, 0.13, edge)


def mix(a, b, t):
	return a + (np.asarray(b, np.float32) - a) * t[..., None]


def paint(name, size):
	reach = np.radians(REACH[name])
	close = name == "palace"
	line = (np.arange(size, dtype=np.float32) + 0.5) / size * 2 - 1
	x, y = np.meshgrid(line, -line)
	r = np.sqrt(x * x + y * y)
	angle = r * reach
	around = np.arctan2(y, x)
	# The Palace is at +Z.
	p = np.stack([np.sin(angle) * np.cos(around), np.sin(angle) * np.sin(around), np.cos(angle)], -1).astype(np.float32)
	more = 2 if close else 0

	warp = np.stack([fbm(p, 2.4, 4, SEED + 40 + k) for k in range(3)], -1)
	q = p + warp * 0.16
	# --- What was there first: ash plains, rust highlands, seas gone to salt.
	land = fbm(q, 1.7, 7 + more, SEED + 1)
	grit = fbm(p, 30.0, 4 + more, SEED + 2)
	ground = np.empty(p.shape, np.float32)
	ground[:] = (0.20, 0.095, 0.05)
	ground = mix(ground, (0.34, 0.185, 0.095), step(-0.05, 0.4, land))
	ground = mix(ground, (0.46, 0.36, 0.25), step(-0.22, -0.42, land))
	ground *= (1 + 0.42 * grit + 0.25 * fbm(q, 9.0, 5, SEED + 3))[..., None]
	# --- The city. Thick round the Palace, and out along everything that ever ran anywhere.
	near = np.exp(-(angle / 0.62) ** 1.6)
	veins = ridge(q, 2.2, 5, SEED + 10)
	fine = ridge(p + warp * 0.05, 8.5, 5 + more, SEED + 20)
	growth = fbm(q, 3.1, 6 + more, SEED + 30)
	mass = growth * 0.62 + veins * 0.85 + near * 1.15 + fine * 0.28 - 0.34
	city = step(-0.03, 0.2, mass)
	thick = step(0.12, 0.85, mass)
	scab = np.empty(p.shape, np.float32)
	scab[:] = (0.05, 0.045, 0.043)
	scab = mix(scab, (0.018, 0.016, 0.018), thick)
	scab *= (1 + 0.75 * fbm(p, 55.0, 4 + more, SEED + 4) + 0.5 * fine)[..., None]
	# A sick margin where it's eating into what's left.
	margin = step(-0.2, 0.0, mass) * (1 - city)
	ground = mix(ground, (0.13, 0.075, 0.05), margin * 0.75)
	ground = mix(ground, scab, city)
	# --- Its lights: the trunk routes, then everything that lives off them.
	trunk = np.clip(veins - 0.33, 0, 1) * 2.3
	web = np.clip(fine - 0.26, 0, 1) * 2.4
	speck = np.clip(fbm(p, 130.0 if not close else 210.0, 3, SEED + 5) - 0.12, 0, 1) * 3.0
	glow = city * (trunk ** 1.5 * 1.1 + web ** 1.4 * (0.35 + 0.9 * thick) + speck * (0.12 + 0.55 * thick) * (0.4 + web))
	u, v = angle * np.cos(around), angle * np.sin(around)
	if close:
		for cell, much in ((0.0105, 0.55), (0.0032, 0.42)):
			a, b = u * 0.92 - v * 0.39, u * 0.39 + v * 0.92
			tone, street = blocks(a, b, cell, SEED + int(cell * 1e5))
			ground *= (1 + city * much * (tone * 1.5 - 0.7))[..., None]
			glow += city * street * much * 0.55 * (0.3 + thick) * step(-0.4, 0.5, fbm(p, 60.0, 3, SEED + 6))
			glow += city * (tone > 0.93) * much * 0.5
	lights = glow[..., None] * np.array((0.62, 0.25, 0.055), np.float32)
	hot = np.clip(glow - 0.9, 0, 1.2)
	lights += hot[..., None] * np.array((0.5, 0.36, 0.16), np.float32)
	# Foundry country burns redder.
	forge = step(0.12, 0.5, fbm(p, 2.0, 3, SEED + 7))
	lights *= 1 + forge[..., None] * np.array((0.15, -0.38, -0.7), np.float32)
	# --- The Jade Palace: ring walls, avenues, and a light you can see from the moon.
	jade = np.array((0.16, 1.0, 0.52), np.float32)
	gold = np.array((1.0, 0.8, 0.42), np.float32)
	palace = np.exp(-(angle / 0.030) ** 2)
	lights = lights * (1 - 0.94 * step(0.056, 0.047, angle))[..., None]
	soft = 0.0011 if close else 0.004
	for ring, power in ((0.014, 1.0), (0.027, 0.8), (0.041, 0.7), (0.054, 1.1)):
		wall = np.exp(-((angle - ring) / soft) ** 2)
		lights += (wall * power)[..., None] * (jade if ring != 0.027 else gold)
	spoke = np.exp(-((np.abs(np.sin(around * 4)) * angle / 4) / (soft * 0.55)) ** 2) * step(0.055, 0.05, angle)
	lights += (spoke * 0.55)[..., None] * jade
	road = np.exp(-((np.abs(np.sin(around * 4)) * angle / 4) / (soft * 0.7)) ** 2) * step(0.34, 0.06, angle) * step(0.05, 0.06, angle)
	lights += (road * 0.8)[..., None] * gold
	lights += (palace * 0.55 + np.exp(-(angle / 0.10) ** 2) * 0.20 + np.exp(-(angle / 0.0065) ** 2) * 1.6)[..., None] * jade
	ground = mix(ground, (0.035, 0.075, 0.055), step(0.056, 0.047, angle) * 0.85)
	# --- Smog, in the alpha: banks dragged round by the wind, thickest over the city.
	drift = p * np.array((1.0, 2.3, 1.0), np.float32) + np.stack([fbm(p, 1.6, 4, SEED + 60 + k) for k in range(3)], -1) * 0.55
	smog = fbm(drift, 2.6, 7 + more, SEED + 70)
	smog = step(0.0, 0.62, smog + 0.12 * city) * (1 - 0.75 * np.exp(-(angle / 0.13) ** 2))
	return ground, lights, smog


def save(folder, name, ground, lights, smog):
	to8 = lambda a: (np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)
	Image.fromarray(to8(np.clip(ground, 0, 1) ** (1 / 2.2))).save(folder / f"{name}_ground.jpg", quality=90)
	# Squeezed, so the brightest lights keep their colour.
	lights = np.clip(lights, 0, None)
	Image.fromarray(to8((lights / (1 + lights * 0.45)) ** (1 / 2.2))).save(folder / f"{name}_lights.jpg", quality=90)
	Image.fromarray(to8(smog)).resize((1024, 1024), Image.LANCZOS).save(folder / f"{name}_smog.jpg", quality=88)


def main():
	folder = Path(sys.argv[1] if len(sys.argv) > 1 else "assets/opening")
	only = [a for a in sys.argv if a in REACH] or list(REACH)
	size = next((int(a[5:]) for a in sys.argv if a.startswith("size=")), 0)
	folder.mkdir(parents=True, exist_ok=True)
	for name, full in (("planet", 3072), ("palace", 2048)):
		if name not in only:
			continue
		save(folder, name, *paint(name, size or full))
		print("painted", name)


if __name__ == "__main__":
	main()
