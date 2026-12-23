"""Renders the sounds of the squat behind Arata Denki to short Ogg files.

    python3 tools/audio/den_sounds.py assets/audio/sfx

glim_still: the still on its bench, simmering (loops).
glim_breathe: a dose going in: a long breath, and the lights coming on.
Needs numpy and ffmpeg.
"""

import sys
from pathlib import Path

import numpy as np

import shop_sounds
from shop_sounds import SR, lowpass, place, t_of

RNG = np.random.default_rng(1207)


def still() -> np.ndarray:
	length = 6.0
	out = np.zeros(int((length + 0.3) * SR))
	at = 0.0
	while at < length:
		# A bubble: a short note that slides up as it closes.
		size = RNG.uniform(0.03, 0.09)
		t = t_of(size)
		pitch = RNG.uniform(180, 620)
		slide = 2 * np.pi * (pitch * t + pitch * 0.45 * t * t / size)
		place(out, np.sin(slide) * np.sin(np.pi * t / size) ** 2, at, RNG.uniform(0.15, 0.6))
		at += RNG.exponential(0.055)
	n = int(length * SR)
	loop = out[:n].copy()
	loop[:len(out) - n] += out[n:]  # What rings past the end starts the next go.
	# The burner under it, crossfaded with itself so the join doesn't click.
	fade = int(0.2 * SR)
	hiss = lowpass(RNG.normal(0, 1, n + fade), 0.93)
	ramp = np.linspace(0, 1, fade)
	hiss[:fade] = hiss[:fade] * ramp + hiss[n:] * (1 - ramp)
	return loop + hiss[:n] * 0.35


def breathe() -> np.ndarray:
	t = t_of(3.2)
	air = RNG.normal(0, 1, len(t))
	air = (lowpass(air, 0.55) - lowpass(air, 0.9)) * np.interp(t, [0, 0.9, 1.15, 1.5, 3.2], [0, 1, 0.05, 0.4, 0])
	shine = np.zeros_like(t)
	for k, f in enumerate((523.0, 784.0, 1175.0, 1568.0, 2349.0)):
		swell = np.interp(t, [0, 0.7 + k * 0.16, 1.3 + k * 0.16, 3.2], [0, 0, 1, 0])
		shine += np.sin(2 * np.pi * f * t + 1.5 * np.sin(2 * np.pi * (3.1 + k * 0.4) * t)) * swell / (k + 1.5)
	return air * 0.8 + shine * 0.3


def main() -> None:
	out = Path(sys.argv[1])
	shop_sounds.write(out / "glim_still.ogg", still())
	shop_sounds.write(out / "glim_breathe.ogg", breathe())


if __name__ == "__main__":
	main()
