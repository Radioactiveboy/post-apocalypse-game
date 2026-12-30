"""Renders the sounds of the Tengoku pachinko parlour to short Ogg files.

    python3 tools/audio/pachinko_sounds.py assets/audio/pachinko

parlour (loops): thirty machines going at once, heard from the aisle: a sea of
steel balls, a motor, and three different tunes. fever (loops): a machine's
own march while its big gate's open. The rest are single sounds from one machine.
Needs numpy, scipy and ffmpeg.
"""

import sys
from pathlib import Path

import numpy as np
from scipy.signal import butter, sosfilt

import shop_sounds
from shop_sounds import SR, ping, place, t_of

RNG = np.random.default_rng(777)
STEPS = {"c": 0, "d": 2, "e": 4, "f": 5, "g": 7, "a": 9, "b": 11}


def band(x: np.ndarray, low: float, high: float) -> np.ndarray:
	return sosfilt(butter(2, [low, high], "band", fs=SR, output="sos"), x)


def low(x: np.ndarray, cut: float) -> np.ndarray:
	return sosfilt(butter(2, cut, "low", fs=SR, output="sos"), x)


def hz(name: str) -> float:
	"""'a4' is 440."""
	return 440.0 * 2 ** ((STEPS[name[0]] - 9) / 12 + int(name[-1]) - 4 + ("#" in name) / 12)


def beep(freq: float, length: float, duty: float = 0.5, decay: float = 0.0) -> np.ndarray:
	"""A cheap sound chip: a pulse wave, softened."""
	t = t_of(length)
	wave = np.where((t * freq) % 1.0 < duty, 1.0, -1.0) - (2 * duty - 1)
	shape = np.minimum(t / 0.004, 1.0) * np.minimum((length - t) / 0.012, 1.0)
	return low(wave, 5200) * shape * (np.exp(-t / decay) if decay else 1.0)


def bell(freq: float, length: float = 0.6, decay: float = 0.18) -> np.ndarray:
	return ping([freq, freq * 2.0, freq * 2.99, freq * 4.2], length, decay)


def tick(pitch: float) -> np.ndarray:
	"""A steel ball off a brass pin."""
	return ping([pitch, pitch * 1.48, pitch * 2.17], 0.07, 0.011)


def looped(out: np.ndarray, length: float) -> np.ndarray:
	"""Folds what rings past the end back on to the start."""
	n = int(length * SR)
	loop = out[:n].copy()
	loop[:len(out) - n] += out[n:]
	return loop


def tune(notes: str, beat: float, duty: float, gain: float, out: np.ndarray, start: float = 0.0) -> float:
	at = start
	for note in notes.split():
		name, _, beats = note.partition(":")
		length = float(beats or 1) * beat
		if name != "-":
			place(out, beep(hz(name), length * 0.92, duty, length * 1.6), at, gain)
		at += length
	return at


def launch() -> np.ndarray:
	out = np.zeros(int(0.32 * SR))
	place(out, ping([190, 412, 655], 0.2, 0.03), 0.0, 1.0)
	place(out, band(RNG.normal(0, 1, int(0.03 * SR)), 900, 5000) * np.linspace(1, 0, int(0.03 * SR)), 0.0, 0.8)
	t = t_of(0.28)
	place(out, band(RNG.normal(0, 1, len(t)), 2600, 5200) * np.exp(-t / 0.08), 0.02, 0.5)
	return out


def pocket() -> np.ndarray:
	out = np.zeros(int(0.5 * SR))
	place(out, bell(hz("e6"), 0.4, 0.1), 0.0)
	place(out, tick(2100), 0.0, 0.6)
	return out


def start_pocket() -> np.ndarray:
	out = np.zeros(int(0.8 * SR))
	for k, note in enumerate(("g5", "c6", "e6")):
		place(out, bell(hz(note), 0.6, 0.16), k * 0.055)
		place(out, beep(hz(note), 0.09, 0.25), k * 0.055, 0.35)
	return out


def pour() -> np.ndarray:
	"""Winnings down the chute into the tray."""
	out = np.zeros(int(0.8 * SR))
	for at in np.sort(RNG.beta(1.4, 2.2, 46)) * 0.62:
		place(out, tick(RNG.uniform(2300, 5200)), at, RNG.uniform(0.3, 1.0))
		place(out, ping([RNG.uniform(500, 900)], 0.05, 0.01), at, 0.35)
	return out


def spin() -> np.ndarray:
	out = np.zeros(int(0.7 * SR))
	for k in range(12):
		place(out, beep(hz("c5") * 2 ** ((k * 5 % 12) / 12), 0.04, 0.25), k * 0.05, 1.0 - k * 0.05)
	return out


def stop() -> np.ndarray:
	out = np.zeros(int(0.25 * SR))
	place(out, beep(hz("c4"), 0.06, 0.5, 0.03), 0.0)
	place(out, ping([240, 510], 0.2, 0.03), 0.0, 0.9)
	return out


def reach() -> np.ndarray:
	"""Two alike: the whole machine holds its breath, out loud."""
	out = np.zeros(int(2.9 * SR))
	for k, note in enumerate(("a5", "e6", "a5", "e6")):
		place(out, beep(hz(note), 0.1, 0.25), k * 0.1, 0.7)
	t = t_of(2.2)
	rise = 2 * np.pi * np.cumsum(220 * 2 ** (t / 2.2 * 2)) / SR
	place(out, np.sin(rise + 1.5 * np.sin(rise * 2)) * np.linspace(0.15, 0.7, len(t)) * (0.6 + 0.4 * np.sin(2 * np.pi * (8 + 6 * t) * t)), 0.4)
	at, gap = 0.4, 0.22
	while at < 2.5:  # A heartbeat, quickening.
		thump = t_of(0.14)
		place(out, np.sin(2 * np.pi * (70 * thump - 60 * thump ** 2)) * np.exp(-thump / 0.05), at, 1.4)
		at += gap
		gap = max(0.08, gap * 0.9)
	return out


def miss() -> np.ndarray:
	out = np.zeros(int(0.45 * SR))
	place(out, beep(hz("e4"), 0.12, 0.5, 0.1), 0.0)
	place(out, beep(hz("c4"), 0.25, 0.5, 0.12), 0.13)
	return out


def jackpot() -> np.ndarray:
	out = np.zeros(int(3.2 * SR))
	tune("g4:.5 c5:.5 e5:.5 g5:1 e5:.5 g5:.5 c6:3.5", 0.2, 0.25, 0.9, out)
	tune("e4:.5 g4:.5 c5:.5 e5:1 c5:.5 e5:.5 g5:3.5", 0.2, 0.5, 0.5, out)
	tune("c3:1.5 g3:1.5 c3:.5 c3:3.5", 0.2, 0.5, 0.8, out)
	at = 0.0
	while at < 2.6:  # The bell on top of the machine.
		place(out, bell(2350 if int(at / 0.05) % 2 else 2210, 0.2, 0.05), at, 0.5)
		at += 0.05
	return out


def round_open() -> np.ndarray:
	out = np.zeros(int(0.6 * SR))
	tune("c5:.5 g5:.5 c6:1.5", 0.13, 0.25, 0.8, out)
	place(out, ping([160, 340, 720], 0.3, 0.06), 0.0, 1.0)
	return out


def gate() -> np.ndarray:
	out = np.zeros(int(0.45 * SR))
	place(out, bell(hz("g6"), 0.35, 0.08), 0.0)
	place(out, bell(hz("c7"), 0.35, 0.1), 0.05)
	return out


def fever() -> np.ndarray:
	"""A works march, in the minor and a bit slow, as the tape has it now."""
	beat = 60 / 118
	length = 32 * beat
	out = np.zeros(int((length + 0.4) * SR))
	tune("d#5:.75 d#5:.25 d#5 g5 g#5 g#5:.5 g5:.5 d#5 d5 - c5:.75 d5:.25 d#5 d#5 d5:.5 c5:.5 d5:2.5 -:.5 "
		"d#5:.75 d#5:.25 d#5 g5 g#5 c6:.5 g#5:.5 g5 d#5 - g#5:.75 g5:.25 d#5 d5 d#5:.5 d5:.5 c5:2.5 -:.5", beat, 0.25, 0.7, out)
	bass = ["c3", "g3", "g#3", "d#3", "c3", "g3", "f3", "g3"] * 2
	for bar, note in enumerate(bass):
		for half in range(4):
			root = hz(note) * (1 if half % 2 == 0 else 2)
			place(out, beep(root, beat * 0.42, 0.5, 0.12), (bar * 2 + half / 2) * beat, 0.6)
	for k in range(64):
		hiss = band(RNG.normal(0, 1, int(0.05 * SR)), 4000, 12000) * np.linspace(1, 0, int(0.05 * SR)) ** 2
		place(out, hiss, k * beat / 2, 0.55 if k % 4 == 2 else 0.22)
		if k % 4 == 0:
			t = t_of(0.12)
			place(out, np.sin(2 * np.pi * (110 * t - 330 * t * t)) * np.exp(-t / 0.05), k * beat / 2, 1.0)
	return looped(out, length)


def foul() -> np.ndarray:
	out = np.zeros(int(0.4 * SR))
	for k in range(5):
		place(out, tick(1700 - k * 160), 0.05 * k * (1 + k * 0.12), 1.0 - k * 0.17)
	return out


def coins() -> np.ndarray:
	"""Kin into the slot, and the hopper filling the tray."""
	out = np.zeros(int(1.7 * SR))
	for k in range(4):
		place(out, ping([3100 + k * 90, 4700, 7100], 0.25, 0.05), k * 0.08, 0.7)
	place(out, ping([170, 390, 610], 0.25, 0.05), 0.36, 0.8)
	for at in 0.42 + np.sort(RNG.beta(1.3, 1.6, 100)) * 1.0:
		place(out, tick(RNG.uniform(2200, 5200)), at, RNG.uniform(0.2, 0.7))
	return out


def parlour() -> np.ndarray:
	length = 16.0
	out = np.zeros(int((length + 1.2) * SR))
	kinds = [tick(p) for p in np.linspace(1700, 5600, 24)]
	for at in RNG.uniform(0, length, 5200):
		place(out, kinds[RNG.integers(24)], at, 0.1 * RNG.exponential(1.0))
	fade = int(0.8 * SR)  # The roar of balls in the pipes, joined to itself.
	n = int(length * SR)
	roar = band(RNG.normal(0, 1, n + fade), 500, 3400)
	ramp = np.linspace(0, 1, fade)
	roar[:fade] = roar[:fade] * np.sqrt(ramp) + roar[n:] * np.sqrt(1 - ramp)
	place(out, roar[:n], 0.0, 0.42)
	t = t_of(length)  # And the lift motor somebody's got driving the pipes.
	place(out, np.tanh(2.0 * np.sin(2 * np.pi * 47 * t)) * (0.7 + 0.3 * np.sin(2 * np.pi * 1.5 * t)), 0.0, 0.16)
	notes = ["c4", "d4", "d#4", "g4", "g#4", "c5", "d5", "d#5"]
	for voice, (step, gain) in enumerate(((0.25, 0.035), (0.4, 0.03), (0.32, 0.025))):
		for k in range(int(length / step)):
			if (k // 16 + voice) % 3 and RNG.random() < 0.75:
				place(out, beep(hz(notes[(k * (voice + 2) + k // 8) % 8]) * (1, 0.75, 1.5)[voice], step * 0.8, 0.25), k * step, gain)
	for at in RNG.uniform(0, length, 11):
		for k in range(RNG.integers(1, 5)):
			place(out, bell(hz(notes[RNG.integers(3, 8)]), 0.6, 0.14), at + k * 0.07, 0.12)
	return low(looped(out, length), 7000)


def tap() -> np.ndarray:
	"""A little brass hammer on a nail, which is not something you heard."""
	out = np.zeros(int(1.3 * SR))
	for at in (0.0, 0.22, 0.62):
		place(out, ping([1450, 2900, 4720, 6900], 0.5, 0.07), at, 1.0 if at < 0.6 else 0.6)
	return out


def blown(x: np.ndarray) -> np.ndarray:
	"""Out of a cone with a hole in it, off a motor that isn't quite steady."""
	n = len(x)
	at = np.arange(n) + 26 * np.sin(2 * np.pi * np.arange(n) * round(n / SR * 2.5) / n)
	x = np.interp(at, np.arange(n), x, period=n)
	x = band(np.concatenate([x, x]), 320, 2900)[n:] if n > 3 * SR else band(x, 320, 2900)
	x = x / (np.abs(x).max() + 1e-9)
	return np.tanh(3.2 * x + 0.25) - np.tanh(0.25)


# What comes out of a machine's speaker. The rest is steel on steel.
SPEAKER = ("fever", "start", "reach", "miss", "jackpot", "round", "spin")


def main() -> None:
	out = Path(sys.argv[1])
	out.mkdir(parents=True, exist_ok=True)
	for name, make in {
		"parlour": parlour, "fever": fever, "launch": launch, "pocket": pocket, "start": start_pocket, "pour": pour,
		"spin": spin, "stop": stop, "reach": reach, "miss": miss, "jackpot": jackpot, "round": round_open, "gate": gate,
		"foul": foul, "coins": coins, "tap": tap, "pin_1": lambda: tick(2600), "pin_2": lambda: tick(3150), "pin_3": lambda: tick(3900),
	}.items():
		shop_sounds.write(out / f"{name}.ogg", blown(make()) if name in SPEAKER else make())


if __name__ == "__main__":
	main()
