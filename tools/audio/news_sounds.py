"""Renders the Kawaraban's sounds (scripts/news) to Ogg Vorbis files.

    press_loop     Granny: a jobbing press taking a sheet every 2.4 seconds,
                   four of them. NewsPress keeps time with it (loops)
    rustle_1..3    a big sheet of newsprint opened, or turned over

    pip install numpy scipy
    python3 tools/audio/news_sounds.py assets/audio/news
"""

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
from boozer_sounds import add_wrapped, loop_room, ring, write_loop  # noqa: E402
from world_sounds import SR, bandpass, highpass, lowpass, noise, place, room, secs, thump, write  # noqa: E402

RNG = np.random.default_rng(4118)
# NewsPress.CYCLE and NewsPress.CYCLES.
CYCLE = 2.4
CYCLES = 4


def swell(length: float, power: float = 1.0) -> np.ndarray:
	return np.sin(np.pi * np.linspace(0, 1, int(length * SR))) ** power


def tick(freq: float, decay: float) -> np.ndarray:
	"""Iron on iron, small."""
	return ring([freq, freq * 1.73, freq * 2.9], [decay, decay * 0.6, decay * 0.3], [1.0, 0.5, 0.3], decay * 6)


def press_loop() -> np.ndarray:
	out = np.zeros(int(CYCLE * CYCLES * SR))
	# The flywheel, never quite round: a rumble that comes and goes twice a turn.
	t = secs(len(out))
	rumble = lowpass(RNG.standard_normal(len(out)), 140.0)
	rumble /= np.max(np.abs(rumble))
	out += rumble * (0.10 + 0.07 * np.sin(2 * np.pi * t * 2 / CYCLE)) * 1.3
	# Gear teeth.
	for i in range(int(CYCLES * 20)):
		add_wrapped(out, tick(1500 + 240 * (i % 3), 0.012), i * CYCLE / 20 + RNG.uniform(-0.004, 0.004), 0.05 + 0.03 * (i % 2))
	for c in range(CYCLES):
		at = c * CYCLE
		# The rollers go down over the type: two sticky passes.
		for start in (0.02, 0.28):
			add_wrapped(out, bandpass(noise(0.26), 900.0, 4200.0) * swell(0.26, 1.5), at + start, 0.10)
		# A dry hinge.
		length = 0.32
		f = 520 * (1 + 0.1 * np.sin(np.pi * secs(int(length * SR)) / length))
		creak = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) * swell(length, 2.0)
		add_wrapped(out, bandpass(creak, 700.0, 3000.0), at + 0.72, 0.035 * RNG.uniform(0.6, 1.2))
		# The bite, dead on the half, and everything loose in the shop.
		add_wrapped(out, thump(0.5, 62.0, 0.11), at + CYCLE / 2, 1.0)
		add_wrapped(out, tick(310.0, 0.07), at + CYCLE / 2, 0.42)
		add_wrapped(out, tick(870.0, 0.03), at + CYCLE / 2 + 0.025, 0.2)
		for k in range(5):
			add_wrapped(out, tick(RNG.uniform(2200, 4200), 0.01), at + CYCLE / 2 + 0.05 + k * RNG.uniform(0.012, 0.03), 0.06 / (k + 1))
		# It lets go with a peel, and the sheet goes on the pile.
		add_wrapped(out, highpass(noise(0.12), 2200.0) * np.exp(-secs(int(0.12 * SR)) / 0.03), at + CYCLE / 2 + 0.24, 0.13)
		add_wrapped(out, tick(240.0, 0.05), at + CYCLE * 0.8, 0.22)
		add_wrapped(out, bandpass(noise(0.3), 1500.0, 7000.0) * swell(0.3, 2.0), at + CYCLE * 0.88, 0.09)
	return loop_room(out, 0.5, 0.13, 0.22, 120.0, 4500.0)


def rustle(take: int) -> np.ndarray:
	length = (0.75, 0.6, 0.9)[take]
	out = np.zeros(int((length + 0.3) * SR))
	place(out, bandpass(noise(length), 700.0, 6000.0) * swell(length, 1.3), 0.0, 0.16)
	# Newsprint moves in creases: each a crackle of tiny snaps.
	for _ in range(5 + take):
		at = RNG.uniform(0.02, length * 0.75)
		for _ in range(26):
			snap = highpass(noise(0.006), 1200.0) * np.exp(-secs(int(0.006 * SR)) / RNG.uniform(0.0006, 0.002))
			place(out, snap, at + abs(RNG.normal(0, 0.05)), RNG.uniform(0.1, 0.6))
	# And one flap of the whole sheet.
	place(out, lowpass(noise(0.12), 420.0) * swell(0.12), length * 0.55, 0.9)
	return room(out, 0.3, 0.08, 0.15, 300.0, 6000.0)


def main() -> None:
	out = Path(sys.argv[1])
	out.mkdir(parents=True, exist_ok=True)
	write_loop(out / "press_loop.ogg", press_loop(), 0.8)
	for k in range(3):
		write(out / f"rustle_{k + 1}.ogg", rustle(k), 0.6)


if __name__ == "__main__":
	main()
