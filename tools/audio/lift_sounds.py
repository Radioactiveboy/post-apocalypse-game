"""Renders the lift works' sounds (scripts/lifts).

    relay_1..3      one relay pulling in on a rack
    contactor       the big ones: a slab of copper slamming home
    power_up        a dead room coming back: contactors, then the hum rising
    hum_loop        mains hum and cabinet fans, loops
    winder_loop     a winding machine turning, rope over its drum, loops
    ride_loop       inside the car: rails, a draught, the motor far off, loops
    ratchet         a hand winch taking up two metres of rope
    gear_home       a bronze wheel dropping onto its shaft and seating
    brake           the brake letting go or biting
    gate            a scissor gate dragged across
    bell            the car's brass bell, one stroke
    tile            a bus bar turned a quarter on its peg

    pip install numpy scipy
    python3 tools/audio/lift_sounds.py assets/audio/lift [name ...]
"""

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
from world_sounds import SR, bandpass, clang, fade_out, lowpass, noise, place, room, secs, thump, write  # noqa: E402

RNG = np.random.default_rng(48)


def looped(x: np.ndarray, over: float) -> np.ndarray:
	"""Folds the last `over` seconds back over the start, so it joins up."""
	n = int(over * SR)
	ramp = np.linspace(0.0, 1.0, n)
	out = x[:-n].copy()
	out[:n] = out[:n] * np.sqrt(ramp) + x[-n:] * np.sqrt(1.0 - ramp)
	return out


def hum(length: float, base: float = 50.0) -> np.ndarray:
	t = secs(int(length * SR))
	parts = [(2, 1.0), (4, 0.42), (6, 0.24), (8, 0.1), (12, 0.06)]
	return sum(g * np.sin(2 * np.pi * base * k * t + k) for k, g in parts)


def relay() -> np.ndarray:
	x = np.zeros(int(0.16 * SR))
	for at, gain in [(0.0, 1.0), (RNG.uniform(0.012, 0.02), 0.5), (RNG.uniform(0.03, 0.04), 0.22)]:
		n = 0.05
		t = secs(int(n * SR))
		click = bandpass(noise(n), 1400.0, 7000.0) * np.exp(-t / 0.004)
		click += np.sin(2 * np.pi * RNG.uniform(900.0, 1300.0) * t) * np.exp(-t / 0.009) * 0.6
		place(x, click, at, gain)
	return room(x, 0.35, 0.09, 0.25, 300.0, 5000.0)


def contactor() -> np.ndarray:
	x = np.zeros(int(0.7 * SR))
	place(x, thump(0.4, 74.0, 0.09), 0.0, 1.5)
	place(x, clang(310.0, 0.12), 0.004, 0.5)
	place(x, relay()[: int(0.1 * SR)], 0.0, 0.8)
	place(x, relay()[: int(0.1 * SR)], 0.045, 0.4)
	return room(x, 1.2, 0.35, 0.5, 80.0, 3500.0)


def power_up() -> np.ndarray:
	length = 5.0
	n = int(length * SR)
	t = secs(n)
	out = np.zeros(n)
	for at, gain in [(0.0, 1.0), (0.75, 0.8), (1.35, 1.0)]:
		place(out, contactor(), at, gain)
	rise = np.clip((t - 1.4) / 2.2, 0.0, 1.0)
	pitch = 100.0 * (0.35 + 0.65 * rise ** 0.6)
	phase = 2 * np.pi * np.cumsum(pitch) / SR
	drone = sum(np.sin(phase * k) / k ** 1.3 for k in (1, 2, 3, 4, 6))
	out += drone * rise * 0.22
	out += bandpass(noise(length), 250.0, 1600.0) * rise ** 2 * 0.1
	for _ in range(16):
		place(out, relay(), RNG.uniform(1.7, 3.8), RNG.uniform(0.15, 0.4))
	return fade_out(out, 1.2)


def hum_loop() -> np.ndarray:
	length = 5.0
	t = secs(int(length * SR))
	x = hum(length) * 0.5 * (1.0 + 0.05 * np.sin(2 * np.pi * 0.4 * t))
	x += bandpass(noise(length), 180.0, 900.0) * 0.28 + bandpass(noise(length), 1500.0, 4000.0) * 0.04
	return looped(x, 1.0)


def winder_loop() -> np.ndarray:
	length = 5.0
	n = int(length * SR)
	t = secs(n)
	# The motor, the worm's teeth and the drum's slow lump.
	x = hum(length) * 0.25
	x += sum(np.sin(2 * np.pi * 172.0 * k * t + 0.3 * np.sin(2 * np.pi * 5.0 * t)) / k ** 1.5 for k in range(1, 6)) * 0.22
	x += bandpass(noise(length), 300.0, 2200.0) * (0.22 + 0.1 * np.sin(2 * np.pi * 5.0 * t))
	x += lowpass(noise(length), 160.0) * (0.8 + 0.4 * np.sin(2 * np.pi * 1.0 * t))
	return looped(x, 1.0)


def ride_loop() -> np.ndarray:
	length = 5.0
	n = int(length * SR)
	t = secs(n)
	x = lowpass(noise(length), 140.0) * 1.6 + bandpass(noise(length), 300.0, 1200.0) * 0.16
	x += np.sin(2 * np.pi * 100.0 * t) * 0.12 + np.sin(2 * np.pi * 57.0 * t) * 0.25
	for i in range(5):
		place(x, thump(0.2, 95.0, 0.04), i + 0.2, 0.5)
		place(x, clang(480.0, 0.05), i + 0.2, 0.07)
	return looped(x, 1.0)


def ratchet() -> np.ndarray:
	x = np.zeros(int(1.5 * SR))
	at = 0.0
	for i in range(13):
		place(x, relay()[: int(0.12 * SR)], at, RNG.uniform(0.5, 0.8))
		place(x, clang(RNG.uniform(720.0, 800.0), 0.03), at, 0.2)
		at += 0.1 - 0.02 * np.sin(np.pi * i / 13.0)
	t = secs(len(x))
	x += bandpass(noise(1.5), 200.0, 700.0) * 0.35 * np.sin(np.pi * t / 1.5)
	return room(x, 0.8, 0.25, 0.3, 200.0, 4000.0)


def gear_home() -> np.ndarray:
	x = np.zeros(int(2.0 * SR))
	t = secs(int(0.5 * SR))
	place(x, bandpass(noise(0.5), 500.0, 2600.0) * np.sin(np.pi * t / 0.5) * 0.5, 0.0)
	place(x, clang(196.0, 0.7), 0.5, 1.0)
	place(x, clang(294.0, 0.5), 0.505, 0.5)
	place(x, thump(0.5, 62.0, 0.12), 0.5, 1.6)
	return fade_out(room(x, 1.6, 0.5, 0.4, 90.0, 4500.0), 0.6)


def brake() -> np.ndarray:
	x = np.zeros(int(0.9 * SR))
	place(x, thump(0.4, 68.0, 0.1), 0.0, 1.5)
	place(x, clang(240.0, 0.1), 0.0, 0.4)
	t = secs(int(0.8 * SR))
	place(x, bandpass(noise(0.8), 1800.0, 6000.0) * np.exp(-t / 0.18) * 0.4, 0.05)
	return room(x, 1.0, 0.3, 0.4, 100.0, 4000.0)


def gate() -> np.ndarray:
	length = 1.25
	x = np.zeros(int(1.6 * SR))
	t = secs(int(length * SR))
	place(x, bandpass(noise(length), 700.0, 3000.0) * np.sin(np.pi * t / length) * 0.25, 0.0)
	for i in range(22):
		at = length * (i / 22.0) ** 0.85
		place(x, clang(RNG.uniform(900.0, 1900.0), 0.035), at, RNG.uniform(0.15, 0.35))
	place(x, clang(420.0, 0.16), length, 0.9)
	place(x, thump(0.2, 110.0, 0.05), length, 0.8)
	return room(x, 0.8, 0.22, 0.3, 200.0, 6000.0)


def bell() -> np.ndarray:
	length = 2.2
	t = secs(int(length * SR))
	x = np.zeros(len(t))
	for ratio, gain, decay in [(1.0, 1.0, 0.7), (2.01, 0.6, 0.45), (2.98, 0.35, 0.3), (4.17, 0.25, 0.16), (5.43, 0.12, 0.09)]:
		x += gain * np.sin(2 * np.pi * 1046.0 * ratio * t) * np.exp(-t / decay)
	x *= np.minimum(t / 0.002, 1.0)
	return fade_out(room(x, 1.2, 0.35, 0.2, 400.0, 7000.0), 0.8)


def tile() -> np.ndarray:
	x = np.zeros(int(0.2 * SR))
	place(x, clang(1250.0, 0.03), 0.0, 0.5)
	place(x, relay()[: int(0.08 * SR)], 0.03, 0.8)
	return fade_out(x, 0.05)


def main() -> None:
	out = Path(sys.argv[1])
	out.mkdir(parents=True, exist_ok=True)
	only = sys.argv[2:]
	made = {
		"relay_1": relay, "relay_2": relay, "relay_3": relay, "contactor": contactor, "power_up": power_up,
		"hum_loop": hum_loop, "winder_loop": winder_loop, "ride_loop": ride_loop, "ratchet": ratchet,
		"gear_home": gear_home, "brake": brake, "gate": gate, "bell": bell, "tile": tile,
	}
	for name, make in made.items():
		if not only or name in only:
			write(out / f"{name}.ogg", make())


if __name__ == "__main__":
	main()
