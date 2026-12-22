"""Renders the flashlight's sounds to short Ogg Vorbis files.

    python3 tools/audio/flashlight_sounds.py assets/audio/sfx

flashlight_on, flashlight_off: the slide switch, up and down.
flashlight_batteries: cap off, old cells out, new ones in, cap screwed on.
flashlight_dies: the bulb buzzing and fading out.
Needs numpy and ffmpeg.
"""

import sys
from pathlib import Path

import numpy as np

import shop_sounds
from shop_sounds import SR, lowpass, ping, place, t_of

RNG = np.random.default_rng(14)


def tick(pitch: float, body: float) -> np.ndarray:
	"""A small plastic and spring steel snap."""
	t = t_of(0.09)
	snap = RNG.normal(0, 1, len(t)) * np.exp(-t / 0.0018)
	knock = np.sin(2 * np.pi * body * t) * np.exp(-t / 0.012)
	return snap * 0.7 + knock * 0.7 + ping([pitch, pitch * 1.71, pitch * 2.6], 0.09, 0.012) * 0.35


def switch(pitch: float) -> np.ndarray:
	out = np.zeros(int(0.16 * SR))
	scrape = lowpass(RNG.normal(0, 1, int(0.03 * SR)), 0.4) * np.linspace(0.1, 1, int(0.03 * SR))
	place(out, scrape, 0.0, 0.12)
	place(out, tick(pitch, 310.0 * pitch / 2600.0), 0.03)
	return out


def batteries() -> np.ndarray:
	out = np.zeros(int(1.15 * SR))

	def ratchet(at: float, count: int, gap: float, gain: float) -> None:
		for k in range(count):
			place(out, tick(RNG.uniform(1900, 2300), 420.0), at + k * gap, gain * RNG.uniform(0.7, 1.0))

	ratchet(0.0, 4, 0.045, 0.3)
	# The old cells slide out and knock together.
	slide = lowpass(RNG.normal(0, 1, int(0.12 * SR)), 0.6) * np.sin(np.linspace(0, np.pi, int(0.12 * SR)))
	place(out, slide, 0.2, 0.25)
	for at, base in ((0.3, 1250.0), (0.36, 1420.0)):
		place(out, ping([base, base * 1.6, base * 2.4], 0.15, 0.025), at, 0.45)
	# The new ones drop in on the spring.
	place(out, slide, 0.5, 0.25)
	for at, base in ((0.58, 900.0), (0.69, 980.0)):
		place(out, tick(1500.0, 190.0), at, 0.9)
		place(out, ping([base, base * 2.1, base * 3.4], 0.25, 0.05), at, 0.3)
	ratchet(0.82, 5, 0.04, 0.35)
	place(out, tick(2500.0, 300.0), 1.04, 0.9)
	return out


def dies() -> np.ndarray:
	t = t_of(0.75)
	hum = np.sign(np.sin(2 * np.pi * 100 * t)) * 0.5 + np.sin(2 * np.pi * 200 * t) * 0.3
	hum = hum - lowpass(hum, 0.9)
	gate = np.zeros_like(t)
	for start, end, level in ((0.0, 0.09, 1.0), (0.13, 0.17, 0.7), (0.24, 0.42, 0.85), (0.47, 0.5, 0.5)):
		gate[int(start * SR):int(end * SR)] = level
	gate = lowpass(gate, 0.99)
	out = hum * gate * np.exp(-t / 0.4) * 0.5
	place(out, ping([3900, 5230, 7100], 0.25, 0.04), 0.5, 0.3)
	return out


def main() -> None:
	out = Path(sys.argv[1])
	out.mkdir(parents=True, exist_ok=True)
	shop_sounds.write(out / "flashlight_on.ogg", switch(2900.0))
	shop_sounds.write(out / "flashlight_off.ogg", switch(2300.0))
	shop_sounds.write(out / "flashlight_batteries.ogg", batteries())
	shop_sounds.write(out / "flashlight_dies.ogg", dies())


if __name__ == "__main__":
	main()
