"""Renders the sounds of a shift at Foundry 9 to Ogg Vorbis files.

    hall_loop            the foundry at work: fires, fans, far-off hammers (loops)
    furnace_loop         a furnace roaring under the blast (loops)
    pour_loop            metal running into a mould (loops)
    belt                 a mould belt clanking on by one
    tap                  a furnace tapped: the plug goes, and out it runs
    crane                a ladle carried across the hall on chains
    scrape_1..3          a slag rake drawn across a ladle
    slag_1..2            a crust of slag going over the lip
    release              a crane's grab letting go
    stack_1..2           a hot casting landing square on another
    topple               ...and one that didn't
    clay                 a clay gun rammed home
    breakout             a furnace wall letting go
    good                 a casting that rings true
    bad                  one that doesn't
    sizzle               something that shouldn't have touched something hot

    pip install numpy scipy
    python3 tools/audio/foundry_sounds.py assets/audio/foundry
"""

import sys
from pathlib import Path

import numpy as np

from dagbore_sounds import clank, grind, looped, swell
from world_sounds import RNG, SR, bandpass, grit, highpass, lowpass, noise, place, room, secs, thump, write


def roar(length: float, low: float = 40, high: float = 420) -> np.ndarray:
	"""Fire with a lot of air behind it: noise that flutters."""
	t = secs(int(length * SR))
	flutter = 1 + 0.25 * lowpass(noise(length), 9) / 0.02 + 0.12 * np.sin(2 * np.pi * 7.3 * t)
	return (bandpass(noise(length), low, high) * 1.5 + bandpass(noise(length), 700, 2600) * 0.16) * flutter


def hall_loop() -> np.ndarray:
	length = 12.5
	t = secs(int(length * SR))
	out = roar(length, 30, 200) * 0.7
	out += (np.sin(2 * np.pi * 49 * t) + 0.5 * np.sin(2 * np.pi * 98.4 * t)) * 0.09
	far = np.zeros(len(out))
	for at in [0.9, 2.1, 3.3, 5.6, 6.8, 8.0, 10.4]:
		place(far, thump(0.5, 52, 0.12), at, 1.0)
		place(far, clank(300 + RNG.uniform(-20, 20), 0.2, 1.0), at + 0.01, 0.25)
	return looped(out + lowpass(room(far, 2.6, 0.7, 0.9)[:len(out)], 1100) * 0.6)


def furnace_loop() -> np.ndarray:
	return looped(roar(6.5))


def pour_loop() -> np.ndarray:
	length = 4.5
	out = bandpass(noise(length), 120, 900) * 0.8 + bandpass(noise(length), 2500, 8000) * 0.12
	for at in np.arange(0.05, length - 0.2, 0.06):
		f = RNG.uniform(180, 420)
		n = int(0.09 * SR)
		t = secs(n)
		place(out, np.sin(2 * np.pi * np.cumsum(f * (1 + 2.2 * t / 0.09)) / SR) * np.sin(np.pi * t / 0.09) ** 2, at + RNG.uniform(0, 0.04), RNG.uniform(0.1, 0.45))
	return looped(out)


def belt() -> np.ndarray:
	out = np.zeros(int(1.3 * SR))
	for k in range(8):
		place(out, clank(RNG.uniform(300, 380), 0.05, 0.3), k * 0.115, 0.35)
		place(out, thump(0.12, 80, 0.03), k * 0.115, 0.5)
	place(out, clank(180, 0.16, 0.4), 0.94, 0.9)
	place(out, thump(0.3, 55, 0.06), 0.94, 1.2)
	return room(out, 1.4, 0.35, 0.3)


def tap() -> np.ndarray:
	length = 5.0
	n = int(length * SR)
	out = np.zeros(n)
	place(out, clank(130, 0.25), 0.0, 1.0)
	place(out, thump(0.6, 42, 0.14), 0.02, 1.8)
	place(out, roar(4.6) * swell(int(4.6 * SR), 0.25, 1.8), 0.25, 0.9)
	place(out, grit(3.6, 300, 1.8), 0.3, 0.8)
	return room(out, 1.8, 0.45, 0.35)


def crane() -> np.ndarray:
	length = 5.4
	out = np.zeros(int(length * SR))
	place(out, grind(4.8), 0.1, 0.45)
	for at in np.arange(0.1, 4.8, 0.17):
		place(out, clank(RNG.uniform(420, 600), 0.04, 0.2), at, 0.2)
	place(out, clank(160, 0.3), 4.85, 0.8)
	place(out, thump(0.4, 48, 0.09), 4.85, 1.2)
	return room(out, 2.0, 0.5, 0.4)


def scrape(k: int) -> np.ndarray:
	length = 0.55
	n = int(length * SR)
	t = secs(n)
	out = bandpass(noise(length), 500 + 120 * k, 2400) * swell(n, 0.08, 0.25) * (0.7 + 0.3 * np.sin(2 * np.pi * (31 + 4 * k) * t))
	return room(out, 0.8, 0.2, 0.25)


def slag(k: int) -> np.ndarray:
	out = np.zeros(int(1.3 * SR))
	place(out, thump(0.3, 74 - 8 * k, 0.05), 0.0, 1.1)
	place(out, grit(0.7, 700, 0.2), 0.0, 1.0)
	place(out, highpass(noise(1.1), 3200) * np.exp(-secs(int(1.1 * SR)) / 0.28), 0.05, 0.28)
	return room(out, 0.9, 0.25, 0.25)


def release() -> np.ndarray:
	out = np.zeros(int(0.6 * SR))
	place(out, clank(420, 0.07, 0.4), 0.0, 0.8)
	place(out, clank(610, 0.05, 0.3), 0.06, 0.5)
	return room(out, 0.9, 0.25, 0.25)


def stack(k: int) -> np.ndarray:
	out = np.zeros(int(1.9 * SR))
	place(out, thump(0.5, 50, 0.1), 0.0, 1.9)
	place(out, clank(196 + 22 * k, 0.42, 1.6), 0.0, 1.0)
	return room(np.tanh(out), 1.6, 0.4, 0.35)


def topple() -> np.ndarray:
	out = np.zeros(int(2.4 * SR))
	for at, gain in [(0.0, 0.8), (0.42, 1.0), (0.7, 0.55), (0.9, 0.35), (1.03, 0.2)]:
		place(out, clank(RNG.uniform(210, 330), 0.18, 0.9), at, gain)
		place(out, thump(0.3, 60, 0.05), at, gain * 1.3)
	place(out, grit(1.2, 500, 0.4), 0.42, 0.8)
	return room(np.tanh(out), 1.6, 0.4, 0.35)


def clay() -> np.ndarray:
	out = np.zeros(int(0.9 * SR))
	place(out, clank(150, 0.08, 0.4), 0.0, 0.7)
	place(out, thump(0.3, 62, 0.06), 0.02, 1.5)
	n = int(0.5 * SR)
	place(out, bandpass(noise(0.5), 150, 900) * swell(n, 0.05, 0.3), 0.08, 0.7)
	return room(out, 1.0, 0.25, 0.28)


def breakout() -> np.ndarray:
	length = 4.6
	n = int(length * SR)
	out = np.tanh(2.5 * bandpass(noise(length), 25, 1500) * np.exp(-secs(n) / 0.2)) * 1.2
	place(out, thump(0.9, 38, 0.2), 0.0, 2.2)
	place(out, roar(4.4) * swell(int(4.4 * SR), 0.1, 2.0), 0.1, 1.0)
	place(out, grit(3.0, 600, 1.2), 0.05, 1.1)
	return room(np.tanh(out), 2.0, 0.45, 0.35)


def good() -> np.ndarray:
	t = secs(int(1.3 * SR))
	out = np.zeros(len(t))
	for ratio, gain in [(1.0, 1.0), (2.0, 0.5), (2.98, 0.35), (4.2, 0.2)]:
		out += np.sin(2 * np.pi * 660 * ratio * t) * np.exp(-t / (0.45 / ratio ** 0.6)) * gain
	return room(out * np.minimum(t / 0.001, 1), 1.2, 0.3, 0.3)


def bad() -> np.ndarray:
	out = np.zeros(int(0.7 * SR))
	place(out, clank(118, 0.05, 0.5), 0.0, 1.0)
	place(out, clank(131, 0.04, 0.4), 0.03, 0.8)
	place(out, lowpass(noise(0.4), 900) * np.exp(-secs(int(0.4 * SR)) / 0.05), 0.0, 0.5)
	return room(out, 0.7, 0.15, 0.2)


def sizzle() -> np.ndarray:
	length = 1.4
	t = secs(int(length * SR))
	return highpass(noise(length), 2800) * np.exp(-t / 0.35) * np.minimum(t / 0.01, 1) + grit(length, 500, 0.4) * 0.6


ONE = {"hall_loop": hall_loop, "furnace_loop": furnace_loop, "pour_loop": pour_loop, "belt": belt, "tap": tap, "crane": crane, "release": release, "topple": topple, "clay": clay, "breakout": breakout, "good": good, "bad": bad, "sizzle": sizzle}
TAKES = {"scrape": (scrape, 3), "slag": (slag, 2), "stack": (stack, 2)}


def main() -> None:
	out = Path(sys.argv[1])
	out.mkdir(parents=True, exist_ok=True)
	for name, make in ONE.items():
		write(out / f"{name}.ogg", make())
	for name, (make, count) in TAKES.items():
		for k in range(count):
			write(out / f"{name}_{k + 1}.ogg", make(k))


if __name__ == "__main__":
	main()
