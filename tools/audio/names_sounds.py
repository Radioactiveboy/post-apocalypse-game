"""Renders the Hall of Names' sounds to short Ogg files.

    python3 tools/audio/names_sounds.py assets/audio/names

bell: a bronze bowl struck once and left to ring. sticks: the drum in the
fortune machine turning, then one stick dropping. print: the slip coming out.
kick: what else it responds to. ghost: a recording standing up. core: one
coming out of its drawer. Needs numpy and ffmpeg.
"""

import sys
from pathlib import Path

import numpy as np

import shop_sounds
from shop_sounds import SR, place, t_of

RNG = np.random.default_rng(4242)


def bell() -> np.ndarray:
	t = t_of(6.0)
	out = np.zeros_like(t)
	# Each partial is a close pair, which is what makes a bowl throb.
	for freq, beat, gain, decay in ((312.0, 0.9, 1.0, 2.6), (861.0, 1.7, 0.55, 1.6), (1630.0, 2.3, 0.28, 0.9), (2570.0, 3.1, 0.14, 0.45)):
		pair = np.sin(2 * np.pi * freq * t) + 0.7 * np.sin(2 * np.pi * (freq + beat) * t)
		out += pair * gain * np.exp(-t / decay)
	knock = RNG.normal(0, 1, len(t)) * np.exp(-t * 350)
	return (out + knock * 0.3) * np.minimum(t / 0.002, 1) * np.minimum((6.0 - t) / 0.5, 1)


def tick(pitch: float) -> np.ndarray:
	t = t_of(0.05)
	return (np.sin(2 * np.pi * pitch * t) + 0.6 * np.sin(2 * np.pi * pitch * 2.63 * t)) * np.exp(-t * 130) + RNG.normal(0, 0.25, len(t)) * np.exp(-t * 500)


def sticks() -> np.ndarray:
	out = np.zeros(int(2.0 * SR))
	for shake in range(6):
		for _ in range(15):
			at = 0.05 + shake * 0.2 + abs(RNG.normal(0, 0.028))
			place(out, tick(RNG.uniform(900, 2300)), at, RNG.uniform(0.15, 0.6))
	for k in range(5):
		place(out, tick(1300 + k * 70), 1.42 + k * 0.05, 0.2 + k * 0.05)
	place(out, tick(1050), 1.74, 0.9)
	return out


def printer() -> np.ndarray:
	out = np.zeros(int(1.7 * SR))
	t = t_of(0.12)
	for line in range(11):
		buzz = np.sign(np.sin(2 * np.pi * (410 + 25 * (line % 3)) * t)) * (0.4 + 0.6 * (np.sin(2 * np.pi * 61 * t) > 0))
		place(out, shop_sounds.lowpass(buzz, 0.35) * np.minimum(t / 0.004, 1) * np.minimum((0.12 - t) / 0.01, 1), 0.05 + line * 0.14, 0.35)
		place(out, tick(700), 0.18 + line * 0.14, 0.3)
	return out


def kick() -> np.ndarray:
	t = t_of(1.4)
	out = np.sin(2 * np.pi * 74 * t * np.exp(-t * 1.5)) * np.exp(-t * 14) * 1.4
	for freq, gain, decay in ((187, 0.5, 0.22), (312, 0.35, 0.16), (523, 0.2, 0.3), (1190, 0.1, 0.4)):
		out += gain * np.sin(2 * np.pi * freq * t) * np.exp(-t / decay)
	out += RNG.normal(0, 0.5, len(t)) * np.exp(-t * 90)
	for k in range(6):
		place(out, tick(RNG.uniform(1500, 3000)), 0.12 + k * 0.09 + RNG.uniform(0, 0.03), 0.25)
	return out


def ghost() -> np.ndarray:
	"""A chirp off the core, then a breath with the pitch of a voice in it."""
	t = t_of(2.2)
	noise = RNG.normal(0, 1, len(t))
	breath = shop_sounds.lowpass(noise, 0.12) * np.exp(-((t - 0.95) / 0.42) ** 2) * 1.6
	voice = sum(np.sin(2 * np.pi * 148 * n * t + 2.5 * np.sin(2 * np.pi * 4.6 * t)) / n for n in range(1, 7)) * np.exp(-((t - 1.15) / 0.3) ** 2) * 0.16
	chirp = np.sin(2 * np.pi * (900 * t + 2600 * t**2)) * np.exp(-t * 16) * 0.45
	hum = np.sin(2 * np.pi * 100 * t) * 0.14 + np.sin(2 * np.pi * 300 * t) * 0.05
	crush = np.floor(t * 38) % 5 != 2  # Bits of it are missing.
	return (breath + voice) * (0.35 + 0.65 * crush) + chirp + hum * np.minimum(t / 0.1, 1) * np.minimum((2.2 - t) / 0.4, 1)


def core() -> np.ndarray:
	out = np.zeros(int(1.1 * SR))
	place(out, tick(1450), 0.02, 0.9)
	place(out, tick(820), 0.09, 1.0)
	t = t_of(0.8)
	place(out, np.sin(2 * np.pi * (520 * t - 300 * t**2)) * np.exp(-t * 4.5) * np.minimum(t / 0.01, 1), 0.12, 0.35)
	return out


def main() -> None:
	out = Path(sys.argv[1])
	shop_sounds.write(out / "bell.ogg", bell())
	for name, sound in {"sticks": sticks, "print": printer, "kick": kick, "ghost": ghost, "core": core}.items():
		shop_sounds.write(out / f"{name}.ogg", sound())


if __name__ == "__main__":
	main()
