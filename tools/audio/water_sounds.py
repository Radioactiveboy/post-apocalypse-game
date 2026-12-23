"""Renders the sounds of Nigori Mizu, the water shop (scripts/water), to Ogg
Vorbis files.

    spout_knock     the bamboo spout over the basin tipping back on its stone
    clappers_1..2   wooden boards on a cord across the back room, knocked
    valve_squeak    an iron wheel that wants oil
    pipe_gurgle     something coming down the main that isn't all water
    hose_blast      a quarter turn of a very big tap
    burst_loop      a joint letting go and staying gone (loops)
    retch           the fourth bottle in four

    pip install numpy scipy
    python3 tools/audio/water_sounds.py assets/audio/water
    python3 tools/audio/water_sounds.py assets/audio/water retch  # just that
"""

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
from boozer_sounds import loop_room, ring  # noqa: E402
from event_sounds import UH, voice  # noqa: E402
from world_sounds import SR, bandpass, clang, highpass, lowpass, noise, place, room, secs, thump, write  # noqa: E402

RNG = np.random.default_rng(6310)


def bubble(freq: float, length: float) -> np.ndarray:
	"""One bubble: a sine that rises as it closes."""
	t = secs(int(length * SR))
	f = freq * (1.0 + 0.7 * (t / length) ** 2)
	return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * np.minimum(t / length, 1.0)) ** 0.5 * np.exp(-t / (length * 0.45))


def wood(freq: float, decay: float) -> np.ndarray:
	"""Hollow wood: a few short modes and the tap that set them off."""
	out = ring([freq, freq * 2.71, freq * 5.1], [decay, decay * 0.5, decay * 0.22], [1.0, 0.5, 0.25], decay * 7)
	tap = highpass(noise(0.008), 1500.0) * np.exp(-secs(int(0.008 * SR)) / 0.0015)
	place(out, tap, 0.0, 0.3)
	return out


def spout_knock() -> np.ndarray:
	out = np.zeros(int(1.2 * SR))
	# It empties, swings back, knocks, and bounces the once.
	place(out, bandpass(noise(0.4), 700.0, 3500.0) * np.sin(np.pi * np.linspace(0, 1, int(0.4 * SR))) ** 2, 0.0, 0.12)
	place(out, wood(410.0, 0.05), 0.38, 1.0)
	place(out, wood(425.0, 0.035), 0.5, 0.22)
	return room(out, 0.8, 0.2, 0.3, 200.0, 4000.0)


def clappers() -> np.ndarray:
	out = np.zeros(int(1.6 * SR))
	at = 0.0
	gap = 0.045
	while at < 1.2:
		place(out, wood(RNG.uniform(820.0, 1350.0), 0.022), at, RNG.uniform(0.5, 1.0) * np.exp(-at / 0.5))
		at += gap * RNG.uniform(0.6, 1.5)
		gap *= 1.09
	return room(out, 0.6, 0.15, 0.3, 200.0, 5000.0)


def valve_squeak() -> np.ndarray:
	out = np.zeros(int(1.3 * SR))
	for start, length, freq in [(0.0, 0.32, 900.0), (0.42, 0.4, 1040.0)]:
		t = secs(int(length * SR))
		f = freq * (1.0 + 0.16 * np.sin(np.pi * t / length)) * (1.0 + 0.02 * np.sin(2 * np.pi * 31.0 * t))
		phase = 2 * np.pi * np.cumsum(f) / SR
		# Stick and slip: it chatters rather than sings.
		chatter = 0.55 + 0.45 * np.sign(np.sin(2 * np.pi * 47.0 * t))
		x = (np.sin(phase) + 0.5 * np.sin(2.0 * phase) + 0.3 * np.sin(3.02 * phase)) * lowpass(chatter, 400.0, 1)
		place(out, x * np.sin(np.pi * t / length) ** 0.6, start, 0.6)
	place(out, clang(210.0, 0.05), 0.86, 0.5)
	return room(out, 0.8, 0.2, 0.3, 200.0, 5000.0)


def pipe_gurgle() -> np.ndarray:
	length = 2.4
	out = np.zeros(int(length * SR))
	t = secs(len(out))
	swell = np.sin(np.pi * t / length) ** 0.7
	for _ in range(70):
		at = RNG.uniform(0.0, length - 0.2)
		place(out, bubble(RNG.uniform(110.0, 420.0), RNG.uniform(0.04, 0.13)), at, RNG.uniform(0.2, 0.9) * float(np.sin(np.pi * at / length)))
	out += bandpass(noise(length)[:len(out)], 90.0, 500.0) * swell * 0.5
	for at in (0.12, 0.31, 1.25):
		place(out, clang(155.0, 0.06), at, 0.45)
	return room(out, 1.0, 0.25, 0.4, 90.0, 2500.0)


def hose_blast() -> np.ndarray:
	length = 1.8
	n = int(length * SR)
	t = secs(n)
	env = np.minimum(t / 0.04, 1.0) * np.where(t < 1.15, 1.0, np.exp(-(t - 1.15) / 0.16))
	flutter = 1.0 + 0.3 * lowpass(noise(length)[:n], 18.0, 1) / 0.03
	x = bandpass(noise(length)[:n], 500.0, 7000.0) + 1.2 * lowpass(noise(length)[:n], 260.0)
	out = x * env * np.clip(flutter, 0.5, 1.5)
	place(out, thump(0.25, 70.0, 0.06), 0.03, 2.0)
	return room(out, 0.8, 0.2, 0.3, 120.0, 5000.0)


def burst_loop(length: float = 6.0) -> np.ndarray:
	n = int(length * SR)
	# Made a second too long, and the extra faded into the start.
	over = SR
	hiss = bandpass(noise(length + 1.0)[:n + over], 900.0, 8000.0)
	roar = lowpass(noise(length + 1.0)[:n + over], 320.0) * 1.5
	x = hiss + roar
	ramp = np.linspace(0.0, 1.0, over)
	x[:over] = x[:over] * np.sqrt(ramp) + x[n:] * np.sqrt(1.0 - ramp)
	x = x[:n]
	t = secs(n)
	x *= 1.0 + 0.12 * np.sin(2 * np.pi * 3.0 * t / length) + 0.08 * np.sin(2 * np.pi * 11.0 * t / length)
	# Splashes on the boards.
	for _ in range(150):
		at = int(RNG.uniform(0.0, length) * SR)
		drop = bubble(RNG.uniform(500.0, 1700.0), RNG.uniform(0.012, 0.04)) * RNG.uniform(0.1, 0.5)
		np.add.at(x, (at + np.arange(len(drop))) % n, drop)
	return loop_room(x, 0.7, 0.18, 0.25, 150.0, 5000.0)


def retch() -> np.ndarray:
	out = np.zeros(int(2.7 * SR))
	for start, length, pitch, gain in [(0.0, 0.42, 128.0, 0.6), (0.62, 0.75, 142.0, 1.0)]:
		t = secs(int(length * SR))
		f0 = pitch * (1.0 + 0.35 * np.sin(np.pi * t / length)) * (1.0 + 0.09 * np.sin(2 * np.pi * 27.0 * t))
		x = voice(f0, UH, 0.7)
		x = np.tanh(x / np.max(np.abs(x)) * 2.5) * np.sin(np.pi * t / length) ** 0.8
		place(out, x, start, gain * 0.7)
	wet = np.zeros(int(0.9 * SR))
	t = secs(len(wet))
	wet += bandpass(noise(0.9)[:len(wet)], 350.0, 2600.0) * np.exp(-((t - 0.2) / 0.16) ** 2) * 1.1
	for _ in range(24):
		place(wet, bubble(RNG.uniform(250.0, 800.0), RNG.uniform(0.02, 0.06)), RNG.uniform(0.05, 0.75), RNG.uniform(0.1, 0.5))
	place(out, wet, 1.12, 0.9)
	return room(out, 0.8, 0.2, 0.25, 150.0, 4000.0)


def main() -> None:
	out = Path(sys.argv[1])
	out.mkdir(parents=True, exist_ok=True)
	only = sys.argv[2:]
	made = {
		"spout_knock": spout_knock, "clappers_1": clappers, "clappers_2": clappers,
		"valve_squeak": valve_squeak, "pipe_gurgle": pipe_gurgle, "hose_blast": hose_blast,
		"burst_loop": burst_loop, "retch": retch,
	}
	for name, make in made.items():
		if not only or name in only:
			write(out / f"{name}.ogg", make())


if __name__ == "__main__":
	main()
