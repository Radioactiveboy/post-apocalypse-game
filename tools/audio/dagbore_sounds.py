"""Renders the sounds of a Dagbore shift to Ogg Vorbis files.

    gate_open            the transit gate's leaves dragged apart: bolts, then steel
    gate_shut            the same the other way, and the boom as they meet
    klaxon               three blasts of the gate's warning horn
    carrier_loop         inside the crew carrier: engine, tyres, loose plate (loops)
    cage_loop            in the shaft cage: winch, rushing air, guide rails (loops)
    pick_1..4            a pick into rock
    rockfall_1..2        a stretch of broken rock giving way
    tapping              somebody knocking on stone, three and three
    power_cut            a drive's lamps going out one after another

    pip install numpy scipy
    python3 tools/audio/dagbore_sounds.py assets/audio/dagbore
"""

import sys
from pathlib import Path

import numpy as np

from world_sounds import RNG, SR, bandpass, grit, highpass, lowpass, noise, place, room, secs, thump, write


def swell(n: int, attack: float, release: float) -> np.ndarray:
	t = secs(n)
	return np.minimum(t / attack, 1.0) * np.minimum((n / SR - t) / release, 1.0)


def clank(freq: float, decay: float, length: float = 0.9) -> np.ndarray:
	"""Struck plate: a handful of partials that don't agree with each other."""
	t = secs(int(length * SR))
	out = np.zeros(len(t))
	for ratio, gain in [(1.0, 1.0), (1.47, 0.7), (2.09, 0.55), (2.76, 0.4), (3.9, 0.3), (5.3, 0.2)]:
		out += np.sin(2 * np.pi * freq * ratio * t + RNG.uniform(0, 6)) * np.exp(-t / (decay / ratio ** 0.5)) * gain
	out += bandpass(noise(length), 800, 6000) * np.exp(-t / 0.008) * 1.5
	return out * np.minimum(t / 0.0008, 1.0)


def grind(length: float) -> np.ndarray:
	"""Tons of steel dragged along a dry track, sticking and slipping."""
	n = int(length * SR)
	t = secs(n)
	low = bandpass(noise(length), 35, 160) * 1.6
	stick = 0.55 + 0.45 * np.sign(np.sin(2 * np.pi * (5.5 * t + 0.6 * np.sin(1.7 * t))))
	mid = bandpass(noise(length), 220, 900) * lowpass(stick, 60)
	wander = 410 + 60 * np.sin(2 * np.pi * 0.31 * t) + 25 * np.sin(2 * np.pi * 1.3 * t)
	squeal = np.sin(2 * np.pi * np.cumsum(wander) / SR) * np.clip(np.sin(2 * np.pi * 0.42 * t + 1.0), 0, 1) ** 3
	return (low + mid * 0.6 + squeal * 0.14) * swell(n, 0.35, 0.4)


def gate_open() -> np.ndarray:
	out = np.zeros(int(6.2 * SR))
	for i, at in enumerate([0.0, 0.38, 0.71]):
		place(out, clank(150 + i * 22, 0.28), at, 0.8)
		place(out, thump(0.3, 48, 0.07), at, 1.2)
	place(out, grind(4.3), 1.0, 0.75)
	place(out, clank(92, 0.5, 1.4), 5.25, 0.8)
	place(out, thump(0.5, 40, 0.12), 5.25, 1.6)
	return room(out, 1.8, 0.45, 0.35)


def gate_shut() -> np.ndarray:
	out = np.zeros(int(5.4 * SR))
	place(out, grind(3.6), 0.0, 0.75)
	place(out, thump(0.8, 36, 0.2), 3.6, 2.4)
	place(out, clank(78, 0.7, 1.7), 3.6, 1.1)
	place(out, clank(170, 0.25), 4.1, 0.7)
	return room(out, 2.0, 0.5, 0.4)


def klaxon() -> np.ndarray:
	out = np.zeros(int(3.6 * SR))
	for k in range(3):
		n = int(0.8 * SR)
		t = secs(n)
		f = 233 * (1 - 0.12 * np.exp(-t / 0.06))
		ph = 2 * np.pi * np.cumsum(f) / SR
		horn = np.tanh(2.6 * (np.sin(ph) + 0.6 * np.sin(1.189 * ph) + 0.3 * np.sin(2 * ph)))
		place(out, bandpass(horn, 180, 3200) * swell(n, 0.03, 0.09), k * 1.1)
	return room(out, 1.6, 0.4, 0.4)


def looped(x: np.ndarray, cross: float = 0.5) -> np.ndarray:
	"""Folds the tail back over the head, so it goes round without a seam."""
	n = int(cross * SR)
	k = np.linspace(0, 1, n)
	head = x[:n] * np.sqrt(k) + x[-n:] * np.sqrt(1 - k)
	return np.concatenate([head, x[n:-n]])


def carrier_loop() -> np.ndarray:
	length = 8.5
	n = int(length * SR)
	t = secs(n)
	rev = 31 + 1.6 * np.sin(2 * np.pi * t / 4.0) + 0.7 * np.sin(2 * np.pi * t / 1.6)
	ph = 2 * np.pi * np.cumsum(rev) / SR
	engine = np.tanh(1.8 * (np.sin(ph) + 0.7 * np.sin(2 * ph + 0.4) + 0.45 * np.sin(3 * ph) + 0.3 * np.sin(5.02 * ph)))
	tyres = bandpass(noise(length), 60, 420) * 0.5
	out = engine * 0.5 + tyres + highpass(noise(length), 3000) * 0.015
	for at in np.arange(0.6, length - 0.7, 1.13):
		at += RNG.uniform(-0.2, 0.2)
		place(out, thump(0.25, 55, 0.05), at, 0.9)
		place(out, clank(RNG.uniform(380, 640), 0.07, 0.4), at + 0.03, 0.1)
	return looped(out)


def cage_loop() -> np.ndarray:
	length = 8.5
	n = int(length * SR)
	t = secs(n)
	winch = np.sin(2 * np.pi * 58 * t) * 0.3 + np.sin(2 * np.pi * 87.3 * t + np.sin(2 * np.pi * 3 * t)) * 0.2
	air = bandpass(noise(length), 250, 1500) * (0.35 + 0.15 * np.sin(2 * np.pi * t / 4.0))
	out = winch + air + bandpass(noise(length), 40, 120) * 0.7
	for k, at in enumerate(np.arange(0.5, length - 0.6, 0.5)):
		place(out, thump(0.12, 90, 0.02), at, 0.45)
		place(out, clank(520 if k % 2 else 470, 0.05, 0.3), at, 0.1)
	return looped(out)


def pick(k: int) -> np.ndarray:
	out = np.zeros(int(0.9 * SR))
	place(out, clank(1150 + k * 130, 0.045, 0.5), 0.0, 0.35)
	place(out, thump(0.2, 95, 0.03), 0.0, 1.1)
	place(out, bandpass(noise(0.15), 500, 3500) * np.exp(-secs(int(0.15 * SR)) / 0.018), 0.0, 0.8)
	place(out, grit(0.6, 420, 0.16), 0.03, 1.3)
	return room(out, 0.9, 0.2, 0.28)


def rockfall(k: int) -> np.ndarray:
	length = 2.8
	out = np.zeros(int(length * SR))
	for _ in range(34):
		at = min(RNG.exponential(0.55), length - 0.4)
		big = RNG.uniform(0.3, 1.0) * np.exp(-at / 1.4)
		place(out, thump(0.3, RNG.uniform(45, 120), 0.05), at, big * 1.3)
		place(out, bandpass(noise(0.12), 200, 2200) * np.exp(-secs(int(0.12 * SR)) / 0.02), at, big * 0.7)
	place(out, bandpass(noise(length), 50, 500) * np.exp(-secs(int(length * SR)) / 0.7), 0.0, 0.6)
	place(out, grit(2.4, 900, 0.8), 0.1, 1.2)
	return room(out, 1.5, 0.35, 0.35)


def tapping() -> np.ndarray:
	out = np.zeros(int(2.6 * SR))
	for at in [0.0, 0.3, 0.6, 1.3, 1.6, 1.9]:
		at += RNG.uniform(-0.015, 0.015)
		place(out, thump(0.12, 210, 0.018), at, 1.0)
		place(out, clank(900, 0.03, 0.2), at, 0.12)
	return room(lowpass(out, 1800), 1.4, 0.35, 0.5)


def power_cut() -> np.ndarray:
	out = np.zeros(int(3.4 * SR))
	for k in range(5):
		place(out, clank(210 - k * 14, 0.12), k * 0.34, 0.8 - k * 0.1)
		place(out, thump(0.3, 60, 0.06), k * 0.34, 1.0 - k * 0.1)
	n = int(2.4 * SR)
	t = secs(n)
	f = 95 * np.exp(-t / 0.9) + 14
	place(out, np.sin(2 * np.pi * np.cumsum(f) / SR) * swell(n, 0.02, 1.4), 0.5, 0.7)
	return room(out, 1.8, 0.45, 0.4)


def main() -> None:
	out = Path(sys.argv[1])
	out.mkdir(parents=True, exist_ok=True)
	for name, make in [("gate_open", gate_open), ("gate_shut", gate_shut), ("klaxon", klaxon), ("carrier_loop", carrier_loop), ("cage_loop", cage_loop), ("tapping", tapping), ("power_cut", power_cut)]:
		write(out / f"{name}.ogg", make())
	for k in range(4):
		write(out / f"pick_{k + 1}.ogg", pick(k))
	for k in range(2):
		write(out / f"rockfall_{k + 1}.ogg", rockfall(k))


if __name__ == "__main__":
	main()
