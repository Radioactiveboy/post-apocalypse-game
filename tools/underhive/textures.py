#!/usr/bin/env python3
"""Paints the sewers' brick and slime (scripts/underhive/sewer_kit.gd).

    pip install numpy scipy pillow
    python3 tools/underhive/textures.py

Writes into assets/kit/textures/sewer_brick:
    sewer_brick_diff.jpg    engineering brick, 2 m square, tiles both ways
    sewer_brick_nor_gl.jpg  its bumps
    sewer_brick_arm.jpg     occlusion, roughness, metal (none)
    sewer_water_nor.jpg     ripples, tiles both ways
and assets/kit/decals/sewer_tide.png: the band of slime at the old waterline,
4 m by 2 m, see-through, tiles sideways.
"""

from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[2]
BRICK = ROOT / "assets/kit/textures/sewer_brick"
DECALS = ROOT / "assets/kit/decals"
SIZE = 1024
COURSES = 24
BRICKS = 8
RNG = np.random.default_rng(417)


def noise(h: int, w: int, across: int, stretch: float = 1.0) -> np.ndarray:
	"""Smooth noise that tiles, about `across` lumps wide, -1..1."""
	down = max(int(across * h / w / stretch), 1)
	small = RNG.random((down, across))
	big = ndimage.zoom(np.pad(small, 3, mode="wrap"), (h / down, w / across), order=3, grid_mode=True, mode="grid-wrap")
	y, x = round(3 * h / down), round(3 * w / across)
	big = big[y:y + h, x:x + w]
	return (big - 0.5) * 2.0


def fbm(h: int, w: int, across: int, octaves: int = 5, stretch: float = 1.0) -> np.ndarray:
	return sum(noise(h, w, across * 2 ** k, stretch) * 0.5 ** k for k in range(octaves)) / 1.6


def step(lo: float, hi: float, x: np.ndarray) -> np.ndarray:
	t = np.clip((x - lo) / (hi - lo), 0.0, 1.0)
	return t * t * (3 - 2 * t)


def normals(height: np.ndarray, strength: float) -> np.ndarray:
	"""OpenGL-style normal map (green up) of a height field that tiles."""
	dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
	dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
	n = np.dstack([-dx, dy, np.ones_like(height)])
	n /= np.linalg.norm(n, axis=2, keepdims=True)
	return n * 0.5 + 0.5


def save(path: Path, rgb: np.ndarray, **options) -> None:
	Image.fromarray((np.clip(rgb, 0.0, 1.0) * 255).astype(np.uint8)).save(path, **options)
	print(path.relative_to(ROOT), f"{path.stat().st_size / 1024:.0f} KB")


def brick() -> None:
	y, x = np.mgrid[0:SIZE, 0:SIZE].astype(np.float64)
	# Laid by hand: nothing quite straight.
	x += noise(SIZE, SIZE, 10) * 3.0
	y += noise(SIZE, SIZE, 7) * 2.6
	tall, wide = SIZE / COURSES, SIZE / BRICKS
	course = np.floor(y / tall).astype(int)
	along = x + (course % 2) * wide / 2.0
	column = np.floor(along / wide).astype(int)
	fx, fy = along % wide, y % tall
	edge = np.minimum(np.minimum(fx, wide - fx), np.minimum(fy, tall - fy)) + noise(SIZE, SIZE, 60) * 1.6
	face = step(1.8, 5.2, edge)

	def each(low: float, high: float) -> np.ndarray:
		return RNG.uniform(low, high, (COURSES, BRICKS))[course % COURSES, column % BRICKS]

	shade, warm, sunk, spalled = each(0.62, 1.12), each(0.0, 1.0), each(0.0, 1.0), each(0.0, 1.0)
	grain, blotch = fbm(SIZE, SIZE, 90, 3), fbm(SIZE, SIZE, 5)
	clay = np.dstack([0.33 + 0.10 * warm, 0.215 + 0.03 * warm, 0.17 + 0.0 * warm]) * shade[..., None]
	burnt = np.dstack([np.full_like(shade, 0.17), np.full_like(shade, 0.16), np.full_like(shade, 0.165)]) * shade[..., None]
	dark = step(0.76, 0.8, each(0.0, 1.0))[..., None]
	clay = clay * (1 - dark) + burnt * dark
	broken = step(0.9, 0.93, spalled) * step(-0.25, 0.25, fbm(SIZE, SIZE, 24, 3))
	clay = clay * (1 - 0.35 * broken[..., None]) + np.array([0.42, 0.24, 0.17]) * 0.35 * broken[..., None]
	mortar = np.array([0.40, 0.38, 0.32]) * (0.72 + 0.25 * fbm(SIZE, SIZE, 40, 3))[..., None]
	colour = mortar * (1 - face[..., None]) + clay * face[..., None]
	colour *= (1.0 + grain * 0.16)[..., None]
	# Soot and damp in big patches, and lime wept out of the joints.
	damp = step(0.02, 0.75, blotch)
	colour *= (1.0 - 0.52 * damp)[..., None]
	lime = step(0.35, 0.95, fbm(SIZE, SIZE, 14, 4, 0.35)) * (0.45 + 0.55 * (1 - face))
	colour = colour * (1 - 0.42 * lime[..., None]) + np.array([0.56, 0.55, 0.48]) * 0.42 * lime[..., None]
	save(BRICK / "sewer_brick_diff.jpg", colour, quality=88)

	height = face * (1.0 + 0.35 * sunk) + grain * 0.10 + lime * 0.12 - broken * 0.5 + ndimage.gaussian_filter(face, 3, mode="wrap") * 0.5
	save(BRICK / "sewer_brick_nor_gl.jpg", normals(height, 1.5), quality=90)
	hollow = np.clip(1.0 - (ndimage.gaussian_filter(height, 7, mode="wrap") - height).clip(0) * 0.8, 0.3, 1.0)
	rough = np.clip(0.86 - 0.44 * damp + 0.1 * grain + 0.1 * lime, 0.24, 1.0)
	save(BRICK / "sewer_brick_arm.jpg", np.dstack([hollow, rough, np.zeros_like(rough)]), quality=88)


def water() -> None:
	size = 512
	height = fbm(size, size, 6, 5) + 0.45 * (1.0 - np.abs(fbm(size, size, 9, 4))) ** 3
	save(BRICK / "sewer_water_nor.jpg", normals(ndimage.gaussian_filter(height, 1.2, mode="wrap"), 9.0), quality=90)


def tide() -> None:
	"""Slime: thick at the waterline, hanging in strings below it, a scum line above."""
	h, w = 512, 1024
	v = np.linspace(0.0, 1.0, h)[:, None] * np.ones((1, w))
	wander = noise(h, w, 6)[0] * 0.03 + noise(h, w, 24)[0] * 0.012
	line = 0.16 + wander[None, :]
	hang = 0.40 + 0.22 * noise(h, w, 42)[0] + 0.2 * noise(h, w, 11)[0]
	below = step(0.0, 0.03, v - line) * (1.0 - step(0.0, 0.34, v - line - np.clip(hang, 0.05, 1.0)[None, :]))
	strings = 0.62 + 0.38 * noise(h, w, 110, 9.0)
	speck = fbm(h, w, 80, 3)
	alpha = below * np.clip(strings + speck * 0.35, 0.15, 1.0)
	alpha += np.exp(-((v - line) / 0.012) ** 2) * 0.8
	alpha += np.exp(-((v - line + 0.07) / 0.02) ** 2) * 0.35 * step(-0.2, 0.4, speck)
	alpha *= 1.0 - step(0.9, 1.0, v)
	green = np.array([0.085, 0.105, 0.045]) * (1.0 + 0.9 * speck)[..., None] + np.array([0.10, 0.12, 0.03]) * np.exp(-((v - line - 0.05) / 0.06) ** 2)[..., None]
	image = Image.fromarray((np.clip(np.dstack([green, np.clip(alpha, 0.0, 0.96)]), 0.0, 1.0) * 255).astype(np.uint8))
	image.resize((w // 2, h // 2), Image.LANCZOS).save(DECALS / "sewer_tide.png")


if __name__ == "__main__":
	BRICK.mkdir(parents=True, exist_ok=True)
	brick()
	water()
	tide()
