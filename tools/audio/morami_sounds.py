"""Renders the Morami pharmacy's sounds to short Ogg Vorbis files.

    python3 tools/audio/morami_sounds.py assets/audio/sfx

morami_door: airlock doors gliding on air. morami_scan: the scanner's rising
and falling hum. morami_clear / morami_denied: its verdicts. moradoc_servo: an
arm swinging round. moradoc_inject: a hiss and a click. moradoc_work: ticking,
buzzing surgery. morami_turret_arm: the ceiling taking an interest.
morami_turret_spin / _down: its barrels winding up, and down again under the
last of the crackle. morami_turret_fire: one second of it firing, which loops
(set loop=true on import). morami_turret_hit_1 to _3: rounds landing. Needs numpy and ffmpeg.
"""

import sys
from pathlib import Path

import numpy as np

from shop_sounds import SR, lowpass, place, t_of, write

RNG = np.random.default_rng(41)


def bell(freq: float, length: float, decay: float) -> np.ndarray:
	"""A soft glassy note."""
	t = t_of(length)
	tone = np.sin(2 * np.pi * freq * t) + 0.35 * np.sin(2 * np.pi * freq * 2.01 * t) * np.exp(-t * 6) + 0.12 * np.sin(2 * np.pi * freq * 5.4 * t) * np.exp(-t * 18)
	return tone * np.exp(-t / decay) * np.minimum(t / 0.004, 1.0)


def glide(points, length: float) -> np.ndarray:
	"""A sine following a pitch curve through evenly spaced points."""
	t = t_of(length)
	freq = np.interp(t, np.linspace(0, length, len(points)), points)
	return np.sin(2 * np.pi * np.cumsum(freq) / SR)


def fade(x: np.ndarray, start: float, end: float) -> np.ndarray:
	t = np.arange(len(x)) / SR
	return x * np.minimum(t / start, 1.0) * np.minimum((t[-1] - t) / end, 1.0)


def door() -> np.ndarray:
	air = lowpass(RNG.normal(size=int(0.62 * SR)), 0.82)
	out = fade(air, 0.05, 0.4)
	out += 0.12 * fade(glide([140, 210, 150], 0.62)[:len(out)], 0.06, 0.2)
	place(out, lowpass(RNG.normal(size=int(0.05 * SR)), 0.9) * np.exp(-t_of(0.05) * 90) * 3.0, 0.46)
	return out


def scan() -> np.ndarray:
	length = 1.9
	t = t_of(length)
	hum = glide([330, 620, 760, 620, 330], length) + 0.4 * glide([662, 1244, 1524, 1244, 662], length)
	return fade(hum * (0.7 + 0.3 * np.sin(2 * np.pi * 17 * t)), 0.12, 0.25)


def clear() -> np.ndarray:
	out = np.zeros(int(1.5 * SR))
	for i, note in enumerate([784.0, 1174.7, 1568.0]):
		place(out, bell(note, 1.2, 0.35), 0.11 * i, 0.8)
	return out


def denied() -> np.ndarray:
	out = np.zeros(int(0.9 * SR))
	for at in (0.0, 0.26):
		place(out, bell(311.1, 0.5, 0.16) + 0.8 * bell(293.7, 0.5, 0.16), at)
	return out


def servo() -> np.ndarray:
	length = 0.55
	x = np.sign(glide([180, 420, 460, 240], length)) * 0.25 + glide([360, 840, 920, 480], length)
	return fade(lowpass(x, 0.75), 0.04, 0.12)


def inject() -> np.ndarray:
	out = np.zeros(int(0.7 * SR))
	click = np.exp(-t_of(0.03) * 260) * RNG.normal(size=int(0.03 * SR))
	place(out, click, 0.02, 1.5)
	hiss = RNG.normal(size=int(0.4 * SR))
	hiss = hiss - lowpass(hiss, 0.7)
	place(out, fade(hiss, 0.01, 0.35) * 0.5, 0.05)
	place(out, click, 0.5, 0.8)
	return out


def work() -> np.ndarray:
	length = 2.6
	out = np.zeros(int(length * SR))
	for at in np.cumsum(RNG.uniform(0.07, 0.16, 18)):
		place(out, bell(RNG.choice([1900.0, 2300.0, 2700.0]), 0.05, 0.012), at, 0.5)
	for at in (0.4, 1.3, 2.0):
		buzz = np.sign(glide([95, 110, 95], 0.4)) * RNG.uniform(0.3, 1.0, int(0.4 * SR))
		place(out, fade(lowpass(buzz, 0.6), 0.03, 0.1) * 0.5, at)
	return out


# Rounds a second in the fire loop: MoramiTurret.RATE.
TURRET_RATE = 50


def crack(length: float, decay: float, body: float) -> np.ndarray:
	"""One charged round: a hard snap, a zap falling in pitch and a thump."""
	t = t_of(length)
	noise = RNG.normal(size=len(t))
	snap = (noise - lowpass(noise, 0.6)) * np.exp(-t / decay)
	start = RNG.uniform(2600, 3300)
	zap = np.sign(np.sin(2 * np.pi * np.cumsum(240 + start * np.exp(-t * 130)) / SR)) * np.exp(-t / (decay * 1.6))
	thump = np.sin(2 * np.pi * np.cumsum(62 + body * np.exp(-t * 70)) / SR) * np.exp(-t / 0.028)
	return (0.8 * snap + 0.4 * zap + 1.5 * thump) * np.minimum(t / 0.0004, 1.0)


def whine(points, length: float) -> np.ndarray:
	"""An electric motor: a buzzing tone with a gear's edge on it."""
	fast = [p * 6.02 for p in points]
	return lowpass(np.sign(glide(points, length)), 0.6) * 0.5 + 0.35 * glide([p * 2 for p in points], length) + 0.22 * glide(fast, length)


def turret_arm() -> np.ndarray:
	out = np.zeros(int(0.95 * SR))
	place(out, servo(), 0.0, 0.5)
	for i, note in enumerate((880.0, 1108.7, 1396.9)):
		beep = np.sign(glide([note, note], 0.075)) * 0.4 + glide([note * 2, note * 2], 0.075)
		place(out, fade(lowpass(beep, 0.5), 0.003, 0.02), 0.42 + 0.12 * i, 0.9)
	place(out, crack(0.1, 0.006, 90), 0.8, 0.5)
	return out


def turret_spin() -> np.ndarray:
	length = 0.62
	t = t_of(length)
	out = whine([60, 190, 420, 640, 700], length) * (0.25 + 0.75 * t / length)
	air = lowpass(RNG.normal(size=len(t)), 0.7)
	out += air * (t / length) ** 2 * 1.2
	place(out, crack(0.08, 0.004, 120), 0.0, 0.5)
	return fade(out, 0.01, 0.12)


def turret_fire() -> np.ndarray:
	"""Exactly a second, its tails wrapped round to the start, so it loops."""
	out = np.zeros(SR)
	for i in range(TURRET_RATE):
		at = int((i / TURRET_RATE + RNG.uniform(-0.0012, 0.0012)) * SR)
		sound = crack(0.16, RNG.uniform(0.007, 0.011), RNG.uniform(150, 230)) * RNG.uniform(0.8, 1.0)
		np.add.at(out, (at + np.arange(len(sound))) % SR, sound)
	# The motor under it, in whole turns a second so the ends meet.
	t = t_of(1.0)
	out += 0.16 * np.sign(np.sin(2 * np.pi * 700 * t)) + 0.12 * np.sin(2 * np.pi * 4200 * t)
	# Pushed hard, so the rounds run together into a roar.
	return np.tanh(out * 1.1)


def turret_down() -> np.ndarray:
	length = 1.7
	t = t_of(length)
	out = whine([700, 520, 330, 180, 90, 45], length) * np.exp(-t * 1.9) * 0.7
	# The last round ringing round the room, then stray crackles.
	boom = lowpass(lowpass(RNG.normal(size=len(t)), 0.93), 0.9) * np.exp(-t * 5.5)
	out += boom / np.max(np.abs(boom)) * 1.3
	place(out, crack(0.2, 0.012, 200), 0.0, 1.0)
	for at in np.cumsum(RNG.uniform(0.04, 0.17, 9)):
		place(out, crack(0.03, 0.0025, 20), 0.1 + at, 0.35 * np.exp(-at * 1.2))
	return fade(out, 0.001, 0.25)


def turret_hit() -> np.ndarray:
	out = np.zeros(int(0.5 * SR))
	for at in np.sort(RNG.uniform(0.0, 0.2, 5)):
		place(out, crack(0.12, 0.006, 110), at, RNG.uniform(0.5, 1.0))
	t = t_of(0.45)
	buzz = np.sign(np.sin(2 * np.pi * 100 * t)) * RNG.normal(size=len(t))
	place(out, fade(lowpass(buzz, 0.35), 0.004, 0.2) * np.exp(-t * 7), 0.0, 0.7)
	return out


if __name__ == "__main__":
	folder = Path(sys.argv[1] if len(sys.argv) > 1 else "assets/audio/sfx")
	for name, sound in {
		"morami_door": door, "morami_scan": scan, "morami_clear": clear, "morami_denied": denied,
		"moradoc_servo": servo, "moradoc_inject": inject, "moradoc_work": work,
		"morami_turret_arm": turret_arm, "morami_turret_spin": turret_spin, "morami_turret_fire": turret_fire, "morami_turret_down": turret_down,
		"morami_turret_hit_1": turret_hit, "morami_turret_hit_2": turret_hit, "morami_turret_hit_3": turret_hit,
	}.items():
		write(folder / (name + ".ogg"), sound())
