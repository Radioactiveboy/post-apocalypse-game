"""Puts forty years of smoke, rust and thumbs on the pictures art.js paints for
Tengoku, which come out of it brand new.

    node tools/pachinko/art.js DelaGothicOne-Regular.ttf /tmp/new
    python3 tools/pachinko/weather.py /tmp/new assets/pachinko

The rust is the game's own scan (assets/kit/textures/rusty_metal_02). Needs
numpy, scipy and Pillow. Then open the project in Godot, and run
tools/pachinko/faces.gd for the small copies the 3D machines wear.
"""

import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter

ROOT = Path(__file__).resolve().parents[2]
RUST = ROOT / "assets/kit/textures/rusty_metal_02/rusty_metal_02_diff.jpg"
# One old picture tube: every display and every reel is this colour or darker.
TUBE = np.array([1.0, 0.56, 0.2])
RNG = np.random.default_rng(41)


def field(shape, *sigmas) -> np.ndarray:
	"""Smooth noise, 0 to 1, made of blobs of these sizes (px, or (down, across))."""
	total = np.zeros(shape, np.float32)
	for sigma in sigmas:
		layer = gaussian_filter(RNG.standard_normal(shape).astype(np.float32), sigma, mode="wrap")
		total += layer / layer.std()
	total /= np.sqrt(len(sigmas))
	return np.clip(total * 0.22 + 0.5, 0.0, 1.0)


def ramp(x, low, high):
	t = np.clip((x - low) / (high - low), 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


def rust_like(shape) -> np.ndarray:
	image = Image.open(RUST).convert("RGB").resize((1024, 1024))
	tile = np.asarray(image, np.float32) / 255.0
	reps = (shape[0] // 1024 + 1, shape[1] // 1024 + 1, 1)
	return np.tile(tile, reps)[: shape[0], : shape[1]]


def faded(rgb, keep, gain, tint) -> np.ndarray:
	"""Most of the colour gone, and the rest gone brown."""
	grey = (rgb @ np.array([0.3, 0.59, 0.11], np.float32))[..., None]
	return (grey + (rgb - grey) * keep) * gain * np.array(tint, np.float32)


def scratched(rgb, count, light) -> np.ndarray:
	high, wide = rgb.shape[:2]
	marks = np.zeros((high, wide), np.float32)
	for _ in range(count):
		x, y = RNG.uniform(0, wide), RNG.uniform(0, high)
		angle = RNG.normal(0.5, 0.7)
		length = int(RNG.uniform(15, 150))
		steps = np.arange(length)
		xs = (x + np.cos(angle) * steps + np.sin(steps / 30.0) * 2).astype(int)
		ys = (y + np.sin(angle) * steps).astype(int)
		ok = (xs >= 0) & (xs < wide) & (ys >= 0) & (ys < high)
		marks[ys[ok], xs[ok]] = RNG.uniform(0.2, 0.8)
	return rgb + (light - rgb) * marks[..., None] * 0.5


def aged(rgb, keep=0.5, gain=0.7, tint=(1.0, 0.86, 0.66), rust=0.0, edge=60.0, scratches=0, soot=0.55, spared=None) -> np.ndarray:
	"""`spared`: how much of the rust each pixel is kept from, 0 to 1."""
	high, wide = rgb.shape[:2]
	out = faded(rgb, keep, gain, tint)
	# Runs down it, and hands and smoke all over it.
	runs = field((high, wide), (70.0, 2.5), (30.0, 1.2))
	out *= (1.0 - 0.45 * ramp(runs, 0.55, 0.9))[..., None]
	out *= (1.0 - soot * ramp(field((high, wide), 70.0, 25.0, 6.0), 0.42, 0.85))[..., None]
	if scratches:
		out = scratched(out, scratches, np.array([0.42, 0.37, 0.3]))
	if rust > 0.0:
		ys, xs = np.mgrid[0:high, 0:wide]
		border = np.minimum(np.minimum(xs, wide - xs), np.minimum(ys, high - ys))
		eaten = field((high, wide), 45.0, 12.0, 3.0) + 0.42 * np.exp(-border / edge) - 0.1
		if spared is not None:
			eaten -= spared
		through = ramp(eaten, 0.88 - rust, 0.98 - rust)[..., None]
		# A dark lip where the paint has lifted, then the metal.
		out *= 1.0 - 0.6 * ramp(eaten, 0.8 - rust, 0.9 - rust)[..., None]
		out = out * (1.0 - through) + rust_like(rgb.shape) * np.array([0.42, 0.33, 0.27]) * through
	return out


def tube(rgb, gain=1.0) -> np.ndarray:
	"""As it looks on a tired amber picture tube."""
	level = rgb @ np.array([0.45, 0.45, 0.1], np.float32)
	level = np.clip(level * gain, 0.0, 1.0)[..., None]
	return level * (TUBE + (1.0 - TUBE) * 0.45 * level ** 3)


def behind_glass(shape) -> np.ndarray:
	"""A cabinet's round window (PachinkoBoard), where only the damp gets in."""
	high, wide = shape
	ys, xs = np.mgrid[0:high, 0:wide] / (wide / 640.0)
	return ramp(np.hypot(xs - 320.0, ys - 292.0), 268.0, 256.0) * 0.26


def read(path):
	image = Image.open(path).convert("RGBA")
	data = np.asarray(image, np.float32) / 255.0
	return data[..., :3], data[..., 3:]


def main() -> None:
	new, out = Path(sys.argv[1]), Path(sys.argv[2])
	for path in sorted(new.glob("*.png")) + sorted(new.glob("*.webp")):
		name = path.stem
		rgb, alpha = read(path)
		if name.startswith("cabinet_"):
			rgb = aged(rgb, 0.42, 0.72, rust=0.24, edge=45.0, scratches=260, spared=behind_glass(rgb.shape[:2]))
		elif name.startswith("display_"):
			rgb = tube(rgb, 0.55)
		elif name == "symbols":
			rgb = tube(rgb, 1.15)
		elif name == "carpet":
			rgb = aged(rgb, 0.3, 0.55, (1.0, 0.8, 0.62), scratches=0, soot=0.75)
			# Worn through to what it was glued to.
			worn = ramp(field(rgb.shape[:2], 60.0, 14.0, 4.0), 0.62, 0.7)[..., None]
			grain = field(rgb.shape[:2], 1.0, 4.0)[..., None]
			rgb = rgb * (1.0 - worn) + np.array([0.17, 0.145, 0.12]) * (0.6 + 0.8 * grain) * worn
		elif name == "mural":
			rgb = aged(rgb, 0.4, 0.62, (1.0, 0.82, 0.6), rust=0.16, edge=40.0, scratches=300, soot=0.8)
		elif name.startswith("poster_"):
			rgb = aged(rgb, 0.4, 0.66, (1.0, 0.86, 0.64), scratches=120, soot=0.7)
		elif name == "numbers":
			rgb = aged(rgb, 0.55, 0.8, scratches=80, soot=0.6)
		elif name == "dial":
			rgb = faded(rgb, 0.35, 0.72, (1.0, 0.88, 0.72))
		elif name == "ball":
			rgb = faded(rgb, 0.4, 0.86, (1.0, 0.95, 0.88))
		else:
			continue
		data = np.concatenate([np.clip(rgb, 0.0, 1.0), alpha], axis=2)
		image = Image.fromarray((data * 255.0 + 0.5).astype(np.uint8), "RGBA")
		if name in ("ball", "dial", "symbols"):
			image.save(out / f"{name}.png")
		elif alpha.min() > 0.99:
			image.convert("RGB").save(out / f"{name}.webp", quality=88)
		else:
			image.save(out / f"{name}.webp", quality=88)
		print(name)


if __name__ == "__main__":
	main()
