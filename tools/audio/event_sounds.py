"""Renders the sounds of the atrium's random events (scripts/events) to Ogg
Vorbis files.

    fall_scream    somebody coming down the shaft, getting nearer and louder
    fall_whistle   something heavy and square doing the same
    body_land      what the first one ends in
    crate_land     what the second one ends in
    crowd_gasp     a dozen people breathing in at once
    crowd_boo      the same dozen, disappointed
    crowd_cheer    a gym full of Kings, delighted
    pit_bell       somebody hitting a gas bottle with a spanner, twice
    mouth_organ    the busker's tune: slow, bent and a bit wheezy (loops)
    child_sob_1..2 a small person trying not to

    pip install numpy scipy
    python3 tools/audio/event_sounds.py assets/audio/events
    python3 tools/audio/event_sounds.py assets/audio/events mouth_organ  # just that
"""

import sys
from pathlib import Path

import numpy as np
from scipy import signal

sys.path.insert(0, str(Path(__file__).parent))
from boozer_sounds import loop_room, syllable  # noqa: E402
from world_sounds import SR, bandpass, fade_out, highpass, lowpass, noise, place, room, secs, thump, write  # noqa: E402

RNG = np.random.default_rng(4816)
AH = (800, 1250, 2600)
OH = (480, 850, 2400)
UH = (620, 1150, 2450)


def voice(f0: np.ndarray, vowel, breath: float, q: float = 5.0) -> np.ndarray:
	"""A throat following the pitch curve `f0`, through three formants."""
	n = len(f0)
	jitter = lowpass(RNG.standard_normal(n), 30.0, 1)
	jitter /= np.max(np.abs(jitter)) + 1e-9
	phase = np.cumsum(f0 * (1.0 + 0.03 * jitter)) / SR
	buzz = lowpass(1.0 - 2.0 * (phase % 1.0), 3200.0, 1) + RNG.standard_normal(n) * breath
	out = np.zeros(n)
	for k, f in enumerate(vowel):
		b, a = signal.iirpeak(f, q + k * 2, fs=SR)
		out += signal.lfilter(b, a, buzz) * [1.0, 0.7, 0.4][k]
	return out


# --- Down the shaft ---------------------------------------------------------

def fall_scream(length: float = 3.0) -> np.ndarray:
	t = secs(int(length * SR))
	near = (t / length) ** 2.2
	# He drops in pitch as he runs out of breath, wavering, till he's there.
	f0 = (430.0 - 130.0 * t / length) * (1.0 + 0.035 * np.sin(2 * np.pi * 6.5 * t))
	x = voice(f0, AH, 0.25)
	x = np.tanh(x / np.max(np.abs(x)) * 2.2)
	# Far up he's mostly echo: dull and small, then sharp and loud.
	far = lowpass(x, 900.0, 2)
	x = far * (1.0 - near) * 0.6 + x * near
	x *= (0.07 + 0.93 * near) * np.minimum(t / 0.3, 1.0)
	wind = bandpass(noise(length), 300.0, 1400.0)[:len(t)] * near * 0.25
	x[-int(0.02 * SR):] *= np.linspace(1.0, 0.0, int(0.02 * SR))
	return room(x + wind, 1.6, 0.5, 0.35, 200.0, 3000.0)


def fall_whistle(length: float = 3.0) -> np.ndarray:
	t = secs(int(length * SR))
	near = (t / length) ** 2.4
	wind = noise(length)[:len(t)]
	flap = 0.6 + 0.4 * np.sin(2 * np.pi * np.cumsum(3.0 + 6.0 * near) / SR)
	x = bandpass(wind, 180.0, 900.0) * flap + 0.4 * bandpass(wind, 1200.0, 2600.0) * near
	x *= (0.05 + near) * np.minimum(t / 0.4, 1.0)
	return room(x, 1.4, 0.45, 0.35, 150.0, 2500.0)


def body_land() -> np.ndarray:
	out = np.zeros(int(1.0 * SR))
	place(out, thump(95.0, 38.0, 0.35), 0.0, 1.3)
	slap = bandpass(noise(0.09), 400.0, 2600.0) * np.exp(-secs(int(0.09 * SR)) / 0.018)
	place(out, slap, 0.004, 0.55)
	# Then the arms and the boots.
	for start, gain in [(0.07, 0.4), (0.13, 0.3), (0.24, 0.16)]:
		place(out, thump(130.0, 60.0, 0.14), start, gain)
	for _ in range(16):
		grit = highpass(noise(0.012), 2500.0) * np.exp(-secs(int(0.012 * SR)) / 0.003)
		place(out, grit, RNG.uniform(0.05, 0.6), RNG.uniform(0.02, 0.08))
	return room(out, 2.2, 0.55, 0.5, 80.0, 2400.0)


def crate_land() -> np.ndarray:
	out = np.zeros(int(1.6 * SR))
	place(out, thump(80.0, 30.0, 0.4), 0.0, 1.3)
	# Sheet steel folding up: a cluster of rattling, detuned plates.
	for f in [212.0, 341.0, 487.0, 733.0, 1190.0, 1730.0, 2510.0]:
		n = int(1.1 * SR)
		t = secs(n)
		ring = np.sin(2 * np.pi * f * RNG.uniform(0.96, 1.04) * t + RNG.uniform(0, 6)) * np.exp(-t / (0.35 * (300.0 / f) ** 0.4))
		place(out, ring, 0.0, 0.17)
	place(out, bandpass(noise(0.25), 500.0, 7000.0) * np.exp(-secs(int(0.25 * SR)) / 0.05), 0.0, 0.7)
	# Bits of it coming down after.
	for _ in range(22):
		f = RNG.uniform(900.0, 4200.0)
		n = int(0.16 * SR)
		ping = np.sin(2 * np.pi * f * secs(n)) * np.exp(-secs(n) / RNG.uniform(0.015, 0.05))
		place(out, ping, RNG.uniform(0.12, 1.3), RNG.uniform(0.03, 0.14))
	return room(out, 2.6, 0.6, 0.5, 100.0, 5000.0)


# --- The crowd ----------------------------------------------------------------

def crowd_gasp() -> np.ndarray:
	out = np.zeros(int(1.3 * SR))
	for _ in range(12):
		length = RNG.uniform(0.28, 0.5)
		n = int(length * SR)
		t = secs(n)
		pitch = RNG.choice([RNG.uniform(140, 210), RNG.uniform(230, 340)])
		air = voice(pitch * (1.0 + 0.35 * t / length), UH, 1.6, 3.0)
		air *= np.sin(np.pi * t / length) ** 0.7
		place(out, air / (np.max(np.abs(air)) + 1e-9), RNG.uniform(0.0, 0.3), RNG.uniform(0.25, 0.7))
	return room(out, 1.5, 0.4, 0.4, 200.0, 4500.0)


def crowd_boo() -> np.ndarray:
	out = np.zeros(int(2.6 * SR))
	for _ in range(13):
		length = RNG.uniform(1.1, 1.9)
		pitch = RNG.choice([RNG.uniform(95, 150), RNG.uniform(180, 240)])
		boo = syllable(pitch, -0.22, length, OH, 0.2)
		place(out, boo / (np.max(np.abs(boo)) + 1e-9), RNG.uniform(0.0, 0.55), RNG.uniform(0.3, 0.8))
	return room(out, 1.5, 0.45, 0.4, 150.0, 3500.0)


def crowd_cheer() -> np.ndarray:
	out = np.zeros(int(2.4 * SR))
	for _ in range(18):
		length = RNG.uniform(0.5, 1.5)
		roar = syllable(RNG.uniform(95, 190), RNG.uniform(0.05, 0.3), length, AH if RNG.random() < 0.6 else OH, 0.45)
		place(out, np.tanh(roar / (np.max(np.abs(roar)) + 1e-9) * 2.0), RNG.uniform(0.0, 0.6), RNG.uniform(0.25, 0.7))
	return room(out, 1.7, 0.5, 0.45, 140.0, 4200.0)


def pit_bell() -> np.ndarray:
	out = np.zeros(int(2.8 * SR))
	for at, gain in [(0.0, 1.0), (0.34, 0.85)]:
		t = secs(int(2.3 * SR))
		# A cylinder's partials don't line up, which is why it clanks.
		ring = sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t / d) for f, a, d in [
			(412.0, 0.7, 0.9), (418.0, 0.4, 0.8), (1096.0, 0.8, 0.55), (2041.0, 0.5, 0.3), (3290.0, 0.35, 0.16), (4870.0, 0.2, 0.08)])
		clank = bandpass(noise(0.03), 1500.0, 7000.0)
		ring[:len(clank)] += clank * np.linspace(1.0, 0.0, len(clank)) * 0.8
		place(out, ring, at, gain)
	return room(out, 1.8, 0.35, 0.4, 150.0, 7000.0)


def child_sob(take: int) -> np.ndarray:
	out = np.zeros(int(1.7 * SR))
	at = 0.0
	for k in range(3 + take):
		# A hitched breath in, then a thin falling note.
		sniff = bandpass(noise(0.09), 1800.0, 6000.0) * np.hanning(int(0.09 * SR))
		place(out, sniff, at, 0.12)
		length = RNG.uniform(0.16, 0.3)
		t = secs(int(length * SR))
		sob = voice((470.0 - 40.0 * k) * (1.0 - 0.28 * t / length) * (1.0 + 0.03 * np.sin(2 * np.pi * 9.0 * t)), (900, 1500, 3200), 0.35)
		sob *= np.sin(np.pi * np.minimum(t / length, 1.0)) ** 0.6
		place(out, sob / (np.max(np.abs(sob)) + 1e-9), at + 0.1, 0.55 - 0.08 * k)
		at += length + RNG.uniform(0.13, 0.22)
	return room(fade_out(out, 0.1), 0.9, 0.3, 0.25, 250.0, 5000.0)


# --- The busker -----------------------------------------------------------------

def reed(freq: float, length: float, bend: float) -> np.ndarray:
	"""A free reed: a bright buzz that swells, scooping up into the note, with
	the hand opening and closing round it."""
	n = int(length * SR)
	t = secs(n)
	scoop = 1.0 - bend * np.exp(-t / 0.09)
	vibrato = 1.0 + 0.006 * np.sin(2 * np.pi * 5.1 * t) * np.minimum(t / 0.5, 1.0)
	out = np.zeros(n)
	for detune, gain in [(1.0, 1.0), (1.0035, 0.7)]:
		phase = np.cumsum(freq * detune * scoop * vibrato) / SR
		p = phase % 1.0
		out += gain * (np.where(p < 0.32, 1.0, -0.47) + 0.4 * (1.0 - 2.0 * p))
	hand = 0.5 + 0.5 * np.sin(2 * np.pi * 4.3 * t + RNG.uniform(0, 6))
	dull = lowpass(out, 1500.0, 2)
	bright = bandpass(out, 500.0, 5200.0)
	out = dull * (1.0 - 0.45 * hand) + bright * 0.5 * hand
	out += bandpass(noise(length + 0.01)[:n], 1500.0, 6000.0) * 0.05
	attack = np.minimum(t / 0.05, 1.0)
	release = np.minimum((length - t) / 0.09, 1.0)
	return out * attack * np.maximum(release, 0.0)


def mouth_organ() -> np.ndarray:
	"""Sixteen slow bars in A minor, a lament somebody's great-grandfather
	brought down from a floor with windows."""
	beat = 60.0 / 74.0
	length = 48 * beat  # Sixteen bars of three.
	out = np.zeros(int(length * SR))
	tune = [  # (semitones above A3, beats)
		(0, 2), (3, 1), (7, 2), (5, 1), (3, 1), (2, 1), (0, 1), (-2, 3),
		(0, 2), (3, 1), (7, 2), (10, 1), (8, 1), (7, 1), (5, 1), (7, 3),
		(12, 2), (10, 1), (8, 2), (7, 1), (5, 1), (3, 1), (5, 1), (7, 3),
		(3, 2), (2, 1), (0, 1), (-2, 1), (-4, 1), (-5, 2), (-2, 1), (0, 3),
	]
	chords = [(0, 3, 7), (0, 3, 7), (-4, 0, 3), (-2, 2, 5), (0, 3, 7), (3, 7, 10), (-4, 0, 3), (-5, -1, 2)]
	at = 0.0
	for note, beats in tune:
		size = beats * beat
		blow = reed(220.0 * 2 ** (note / 12.0), size * 0.95, RNG.choice([0.0, 0.02, 0.05]))
		place(out, blow, at + RNG.uniform(0.0, 0.025), RNG.uniform(0.75, 0.95))
		at += size
	# The left side of the mouth keeps a soft chord going on the off beats.
	for bar in range(16):
		for off in (1, 2):
			for note in chords[(bar // 2) % len(chords)]:
				place(out, reed(110.0 * 2 ** (note / 12.0), beat * 0.5, 0.0), (bar * 3 + off) * beat, 0.13)
	return loop_room(lowpass(out, 5500.0, 1), 1.8, 0.5, 0.35, 200.0, 4000.0)


SOUNDS = {
	"fall_scream": fall_scream, "fall_whistle": fall_whistle, "body_land": body_land, "crate_land": crate_land,
	"crowd_gasp": crowd_gasp, "crowd_boo": crowd_boo, "crowd_cheer": crowd_cheer, "pit_bell": pit_bell, "mouth_organ": mouth_organ,
	"child_sob_1": lambda: child_sob(0), "child_sob_2": lambda: child_sob(1),
}


def main() -> None:
	if len(sys.argv) < 2:
		sys.exit(__doc__)
	out_dir = Path(sys.argv[1])
	out_dir.mkdir(parents=True, exist_ok=True)
	for name in sys.argv[2:] or SOUNDS:
		write(out_dir / f"{name}.ogg", SOUNDS[name]())
		print(name)


if __name__ == "__main__":
	main()
