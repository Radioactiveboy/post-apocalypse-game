"""Renders the sounds of the Sumi-ba, the tattoo room, to short Ogg files.

    python3 tools/audio/tattoo_sounds.py assets/audio/sfx

tattoo_needles: hand-poking: the bundle in and out of the skin, sha, sha,
	sha, with a breath between runs (loops).
tattoo_done: two notes on a long string when it's finished.
Needs numpy and ffmpeg.
"""

import sys
from pathlib import Path

import numpy as np

import shop_sounds
from shop_sounds import SR, lowpass, place, t_of

RNG = np.random.default_rng(893)


def needles() -> np.ndarray:
	length = 6.4
	out = np.zeros(int((length + 0.3) * SR))
	at = 0.1
	while at < length - 0.1:
		for _ in range(RNG.integers(7, 11)):
			if at > length - 0.1:
				break
			for size, delay, loud in ((0.05, 0.0, 1.0), (0.04, 0.085, 0.55)):
				t = t_of(size)
				hiss = RNG.normal(0, 1, len(t))
				hiss = lowpass(hiss, 0.35) - lowpass(hiss, 0.85)
				place(out, hiss * np.sin(np.pi * t / size) ** 1.5, at + delay, loud * RNG.uniform(0.7, 1.0))
			tap = t_of(0.03)
			place(out, np.sin(2 * np.pi * 210 * tap) * np.exp(-tap * 160), at, 0.18)
			at += RNG.uniform(0.17, 0.2)
		at += RNG.uniform(0.35, 0.6)
	n = int(length * SR)
	loop = out[:n].copy()
	loop[:len(out) - n] += out[n:]
	return loop


def string(pitch: float, length: float) -> np.ndarray:
	"""One plucked string (Karplus and Strong's)."""
	size = int(SR / pitch)
	ring = RNG.uniform(-1, 1, size)
	ring = lowpass(ring, 0.3)
	out = np.zeros(int(length * SR))
	for start in range(0, len(out), size):
		chunk = ring[:len(out) - start]
		out[start:start + len(chunk)] = chunk
		ring = 0.996 * (0.5 * ring + 0.5 * np.roll(ring, 1))
	return out


def done() -> np.ndarray:
	out = np.zeros(int(4.2 * SR))
	for pitch, at, loud in ((146.8, 0.0, 1.0), (220.0, 0.04, 0.5), (155.6, 0.55, 0.45), (293.7, 0.95, 0.8)):
		place(out, string(pitch, 3.0), at, loud)
	return out * np.interp(np.arange(len(out)) / SR, [0, 2.6, 4.2], [1, 0.7, 0])


def main() -> None:
	out = Path(sys.argv[1])
	shop_sounds.write(out / "tattoo_needles.ogg", needles())
	shop_sounds.write(out / "tattoo_done.ogg", done())


if __name__ == "__main__":
	main()
