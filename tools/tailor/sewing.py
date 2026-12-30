#!/usr/bin/env python3
"""Makes the sound of Orie Kasuga running a seam on the treadle machine, for
assets/tailor/sewing.ogg.

    python3 tools/tailor/sewing.py      (needs numpy and soundfile)
"""

from pathlib import Path

import numpy as np
import soundfile

RATE = 44100
OUT = Path(__file__).resolve().parents[2] / "assets/tailor/sewing.ogg"
rng = np.random.default_rng(5)


def knock(length, pitches, noise, fall):
	t = np.arange(int(length * RATE)) / RATE
	ring = sum(np.sin(2 * np.pi * p * t + rng.uniform(0, 6.28)) * a for p, a in pitches)
	return (ring + rng.normal(0, noise, t.size)) * np.exp(-t * fall)


def main() -> None:
	seconds = 2.6
	out = np.zeros(int(seconds * RATE))

	def put(at, sound, level):
		i = int(at * RATE)
		n = min(sound.size, out.size - i)
		if n > 0:
			out[i:i + n] += sound[:n] * level

	# The needle, winding up to speed and running down: a click and its return.
	at, stitch = 0.18, 0
	while at < 2.15:
		way = (at - 0.18) / 1.97
		speed = 6.0 + 9.0 * np.sin(np.pi * min(way * 1.15, 1.0)) ** 0.6
		put(at, knock(0.05, [(1850, 0.5), (3120, 0.35), (640, 0.6)], 0.5, 130), 0.5 * rng.uniform(0.85, 1.1))
		put(at + 0.45 / speed, knock(0.045, [(1240, 0.4), (2300, 0.3)], 0.35, 150), 0.28)
		if stitch % 4 == 0:
			put(at, knock(0.16, [(92, 1.0), (171, 0.5)], 0.12, 26), 0.55)  # The treadle.
		at += 1.0 / speed
		stitch += 1
	# The belt, under it all; then the thread's snipped.
	t = np.arange(out.size) / RATE
	hum = np.convolve(rng.normal(0, 1, out.size), np.ones(60) / 60, "same")
	out += hum * 0.22 * np.clip(np.sin(np.pi * np.clip(t / 2.3, 0, 1)), 0, 1)
	put(2.3, knock(0.07, [(4200, 0.5), (5300, 0.4)], 0.6, 70), 0.3)
	put(2.38, knock(0.08, [(3600, 0.5), (6100, 0.3)], 0.5, 60), 0.35)
	out = np.tanh(out * 0.9)
	soundfile.write(OUT, (out / np.abs(out).max() * 0.8).astype(np.float32), RATE, format="OGG", subtype="VORBIS")
	print(OUT.stat().st_size // 1024, "KB")


if __name__ == "__main__":
	main()
