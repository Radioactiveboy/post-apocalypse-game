"""Renders the sewers' sounds (scripts/underhive).

    flow_loop      a deep channel going by, loops
    fall_loop      water coming out of a big pipe into it, loops
    wheel_turn     a seized sluice wheel giving a bit
    sluice_open    the gate it works, dragged up out of the silt
    drain_away     a main emptying: a rush that sinks into a long gurgle
    splash_1..4    a boot in shallow water
    deep_call      something a very long way down

    pip install numpy scipy
    python3 tools/audio/sewer_sounds.py assets/audio/sewer [name ...]
"""

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
from water_sounds import bubble  # noqa: E402
from world_sounds import SR, bandpass, fade_out, lowpass, noise, place, room, secs, thump, write  # noqa: E402

RNG = np.random.default_rng(418)


def looped(x: np.ndarray, over: float) -> np.ndarray:
	"""Folds the last `over` seconds back over the start, so it joins up."""
	n = int(over * SR)
	ramp = np.linspace(0.0, 1.0, n)
	out = x[:-n].copy()
	out[:n] = out[:n] * np.sqrt(ramp) + x[-n:] * np.sqrt(1.0 - ramp)
	return out


def swell(n: int, rate: float, depth: float) -> np.ndarray:
	"""A slow random rise and fall round 1."""
	points = RNG.uniform(1.0 - depth, 1.0 + depth, int(n / SR * rate) + 3)
	return np.interp(np.arange(n) / SR * rate, np.arange(len(points)), points)


def bubbles(out: np.ndarray, count: int, low: float, high: float, gain: float, until: float = 1.0) -> None:
	for _ in range(count):
		length = RNG.uniform(0.04, 0.16)
		at = RNG.uniform(0.0, len(out) / SR * until - length)
		place(out, bubble(RNG.uniform(low, high), length), at, gain * RNG.uniform(0.2, 1.0))


def flow_loop() -> np.ndarray:
	n = int(9.5 * SR)
	x = lowpass(noise(9.5), 210.0) * 2.6 * swell(n, 1.3, 0.3)
	x += bandpass(noise(9.5), 280.0, 900.0) * 0.5 * swell(n, 3.0, 0.5)
	x += bandpass(noise(9.5), 1200.0, 3800.0) * 0.09 * swell(n, 5.0, 0.7)
	bubbles(x, 150, 180.0, 620.0, 0.34)
	return looped(x, 1.5)


def fall_loop() -> np.ndarray:
	n = int(7.5 * SR)
	x = bandpass(noise(7.5), 90.0, 700.0) * 1.5 * swell(n, 4.0, 0.25)
	x += bandpass(noise(7.5), 900.0, 5200.0) * 0.55 * swell(n, 7.0, 0.35)
	bubbles(x, 160, 300.0, 1100.0, 0.3)
	return looped(x, 1.5)


def wheel_turn() -> np.ndarray:
	out = np.zeros(int(1.5 * SR))
	for at, length, freq in ((0.04, 0.5, 310.0), (0.52, 0.42, 365.0)):
		t = secs(int(length * SR))
		# Stick and slip: a groan made of a lot of small jerks.
		jerks = np.sin(2 * np.pi * np.cumsum(freq * (0.16 + 0.05 * np.sin(9.0 * t))) / SR) > 0.55
		tone = np.sin(2 * np.pi * np.cumsum(freq * (1.0 + 0.12 * np.sin(5.0 * t))) / SR) + 0.6 * np.sin(2 * np.pi * freq * 2.76 * t)
		place(out, tone * (0.25 + jerks) * np.sin(np.pi * t / length) ** 0.6, at, 0.3)
		place(out, bandpass(noise(length), 700.0, 3200.0) * np.sin(np.pi * t / length), at, 0.16)
	place(out, thump(0.2, 110.0, 0.06), 1.0, 0.7)
	return room(out, 1.4, 0.4, 0.5, 120.0, 3000.0)


def sluice_open() -> np.ndarray:
	out = np.zeros(int(4.2 * SR))
	place(out, thump(0.4, 60.0, 0.16), 0.0, 1.6)
	length = 2.7
	t = secs(int(length * SR))
	grind = bandpass(noise(length), 60.0, 420.0) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 11.0 * t)))
	screech = np.sin(2 * np.pi * np.cumsum(150.0 + 30.0 * np.sin(3.1 * t) + 6.0 * t) / SR) * 0.35
	place(out, (grind + screech) * np.minimum(t / 0.2, 1.0) * np.minimum((length - t) / 0.3, 1.0), 0.15, 0.8)
	place(out, thump(0.6, 48.0, 0.25), 2.8, 2.4)
	place(out, bandpass(noise(0.3), 200.0, 1800.0) * np.exp(-secs(int(0.3 * SR)) / 0.05), 2.8, 0.7)
	return room(out, 2.6, 0.8, 0.6, 60.0, 2600.0)


def drain_away() -> np.ndarray:
	length = 8.0
	n = int(length * SR)
	t = secs(n)
	rush = np.minimum(t / 0.8, 1.0) * np.exp(-np.maximum(t - 2.0, 0.0) / 2.2)
	x = bandpass(noise(length), 70.0, 600.0) * 1.7 * rush + bandpass(noise(length), 700.0, 3600.0) * 0.4 * rush
	bubbles(x, 260, 90.0, 420.0, 0.8, 0.92)
	return fade_out(room(x, 1.8, 0.6, 0.4, 80.0, 2500.0), 2.0)


def splash() -> np.ndarray:
	length = 0.42
	t = secs(int(length * SR))
	x = bandpass(noise(length), 500.0, RNG.uniform(3200.0, 5200.0)) * np.minimum(t / 0.012, 1.0) * np.exp(-t / 0.085)
	x += lowpass(noise(length), 300.0) * np.exp(-t / 0.05) * 1.4
	bubbles(x, 7, 380.0, 1300.0, 0.6)
	return room(x, 0.8, 0.22, 0.35, 200.0, 4000.0)


def deep_call() -> np.ndarray:
	length = 5.4
	t = secs(int(length * SR))
	pitch = 62.0 * (1.0 + 0.22 * np.sin(np.pi * np.minimum(t / 3.2, 1.0)) - 0.09 * t / length)
	phase = 2 * np.pi * np.cumsum(pitch * (1.0 + 0.012 * np.sin(2 * np.pi * 4.7 * t))) / SR
	voice = sum(np.sin(phase * k + k) / k ** 1.1 for k in range(1, 9))
	voice *= 0.75 + 0.25 * np.sin(2 * np.pi * 21.0 * t)
	voice = lowpass(voice, 420.0) + bandpass(noise(length), 120.0, 500.0) * 0.12
	voice *= np.sin(np.pi * np.minimum(t / length, 1.0)) ** 1.4
	return room(voice, 4.0, 1.5, 1.6, 50.0, 700.0)


def main() -> None:
	out = Path(sys.argv[1])
	out.mkdir(parents=True, exist_ok=True)
	only = sys.argv[2:]
	made = {
		"flow_loop": flow_loop, "fall_loop": fall_loop, "wheel_turn": wheel_turn, "sluice_open": sluice_open,
		"drain_away": drain_away, "splash_1": splash, "splash_2": splash, "splash_3": splash, "splash_4": splash,
		"deep_call": deep_call,
	}
	for name, make in made.items():
		if not only or name in only:
			write(out / f"{name}.ogg", make())


if __name__ == "__main__":
	main()
