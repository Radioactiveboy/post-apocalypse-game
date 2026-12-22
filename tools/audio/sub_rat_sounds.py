"""Renders the Sub-Rat's voice and the sleep pods' machinery to Ogg Vorbis.

    sub_rat_squeal_1..4   a hurt shriek, too low and doubled for a real rat
    sub_rat_chitter_1..3  teeth and throat clicks as it sizes you up
    sub_rat_hiss_1..2     a wet hiss with a rattle under it, before it springs
    sub_rat_bite_1..3     jaws snapping shut on something
    sub_rat_gnaw          loop: incisors working through cable sheathing
    sub_rat_scurry        loop: claws on concrete at a run
    sub_rat_death         a shriek that breaks up and runs out of air
    wire_spark_1..3       a cut cable spitting
    pod_open, pod_close   a sleep pod's drawer running out, and home again

    pip install numpy scipy
    python3 tools/audio/sub_rat_sounds.py assets/audio/sfx
"""

import sys
from pathlib import Path

import numpy as np

from world_sounds import SR, bandpass, clang, highpass, lowpass, noise, place, room, secs, thump, write

RNG = np.random.default_rng(66)


def curve(points: list[tuple[float, float]], length: float) -> np.ndarray:
	"""A smooth line through (seconds, value) points."""
	t = secs(int(length * SR))
	xs, ys = zip(*points)
	return np.interp(t, xs, ys)


def shriek(length: float, pitch: list[tuple[float, float]], amp: list[tuple[float, float]], rough: float) -> np.ndarray:
	"""Two voices at once, a little apart, torn up by a slow growl: the
	second one is what makes it wrong."""
	n = int(length * SR)
	drift = lowpass(noise(length), 14.0)
	drift = drift / np.max(np.abs(drift))
	f = curve(pitch, length) * (1.0 + 0.05 * drift)
	out = np.zeros(n)
	for ratio, gain in ((1.0, 1.0), (0.497, 0.75), (1.34, 0.35)):
		phase = 2 * np.pi * np.cumsum(f * ratio) / SR
		# FM at a fraction of the pitch gives a reedy, tearing edge.
		out += gain * np.sin(phase + 1.8 * np.sin(phase * 0.5) + 0.8 * np.sin(phase * 2.0))
	growl = 0.5 + 0.5 * np.sin(2 * np.pi * np.cumsum(curve([(0, 78), (length, 46)], length) * (1 + 0.2 * drift)) / SR)
	out *= 1.0 - rough * growl
	breath = bandpass(noise(length), 2500, 9000) * 0.5
	out = np.tanh((out * 0.8 + breath) * 1.6) * curve(amp, length)
	return highpass(bandpass(out, 350, 9500), 300)


def squeal(take: int) -> np.ndarray:
	top = [1500, 1750, 1350, 1620][take]
	length = [0.34, 0.28, 0.42, 0.36][take]
	pitch = [(0, top * 0.6), (0.04, top), (length * 0.5, top * 0.86), (length, top * 0.5)]
	amp = [(0, 0), (0.012, 1), (length * 0.55, 0.8), (length, 0)]
	x = shriek(length, pitch, amp, 0.55)
	if take == 2:  # One with a second yelp on the end.
		x = np.concatenate([x, shriek(0.16, [(0, 1100), (0.16, 1500)], [(0, 0), (0.01, 0.7), (0.16, 0)], 0.5)])
	return room(x, 0.35, 0.06, 0.16)


def click(freq: float) -> np.ndarray:
	"""One knock of teeth, with a throat behind it."""
	n = int(0.03 * SR)
	t = secs(n)
	return np.sin(2 * np.pi * freq * t) * np.exp(-t / 0.004) + 0.7 * bandpass(noise(0.03), freq, freq * 3.2) * np.exp(-t / 0.006)


def chitter(take: int) -> np.ndarray:
	out = np.zeros(int(0.9 * SR))
	t = 0.0
	for burst in range([2, 3, 2][take]):
		for k in range(RNG.integers(4, 8)):
			place(out, click(RNG.uniform(900, 1500) * (1 - 0.03 * k)), t, RNG.uniform(0.5, 1.0))
			t += RNG.uniform(0.026, 0.042)
		chirp = shriek(0.09, [(0, 900), (0.09, 1500 + 200 * take)], [(0, 0), (0.02, 1), (0.09, 0)], 0.3)
		place(out, chirp, t, 0.45)
		t += RNG.uniform(0.12, 0.2)
	return room(out, 0.3, 0.05, 0.14)


def hiss(take: int) -> np.ndarray:
	length = [0.75, 0.6][take]
	air = bandpass(noise(length), 2200, 9500) + 0.6 * bandpass(noise(length), 700, 1600)
	t = secs(len(air))
	rattle = 0.55 + 0.45 * np.sign(np.sin(2 * np.pi * (31 + 9 * take) * t + 2 * np.sin(2 * np.pi * 5 * t)))
	rattle = lowpass(rattle, 240)
	low = shriek(length, [(0, 210), (length, 150)], [(0, 0), (0.1, 1), (length, 0)], 0.6)
	x = (air * rattle + low * 0.35) * curve([(0, 0), (0.09, 1), (length * 0.6, 0.85), (length, 0)], length)
	return room(x, 0.3, 0.05, 0.12)


def bite(take: int) -> np.ndarray:
	out = np.zeros(int(0.3 * SR))
	place(out, click(620 + 90 * take), 0.012, 1.4)
	place(out, click(1800), 0.02, 0.8)
	place(out, thump(0.12, 120, 0.03), 0.01, 0.9)
	wet = bandpass(noise(0.13), 500, 2600) * np.exp(-secs(int(0.13 * SR)) / 0.035)
	place(out, wet, 0.02, 0.8)
	place(out, shriek(0.16, [(0, 330), (0.16, 240)], [(0, 0), (0.02, 1), (0.16, 0)], 0.6), 0.0, 0.5)
	return room(out, 0.2, 0.04, 0.1)


def loop(x: np.ndarray, length: float) -> np.ndarray:
	"""Folds whatever hangs over the end back onto the start."""
	n = int(length * SR)
	out = x[:n].copy()
	tail = x[n:]
	out[:len(tail)] += tail
	return out


def gnaw() -> np.ndarray:
	length = 3.2
	out = np.zeros(int((length + 0.4) * SR))
	t = 0.05
	while t < length - 0.1:
		for _ in range(RNG.integers(3, 8)):  # A run of quick strokes, then a tug.
			if t > length - 0.1:
				break
			d = RNG.uniform(0.045, 0.075)
			stroke = bandpass(noise(d), RNG.uniform(900, 1500), RNG.uniform(3200, 5200))
			stroke *= np.sin(np.pi * np.linspace(0, 1, len(stroke))) ** 0.7
			place(out, stroke, t, RNG.uniform(0.6, 1.0))
			place(out, click(RNG.uniform(700, 1100)), t + d * 0.8, 0.5)
			t += d + RNG.uniform(0.03, 0.05)
		if RNG.random() < 0.6:  # Rubber creaking as it pulls.
			d = 0.16
			creak = shriek(d, [(0, 260), (d, 420)], [(0, 0), (0.05, 1), (d, 0)], 0.7)
			place(out, creak, t, 0.28)
			t += d
		t += RNG.uniform(0.06, 0.24)
	return loop(out, length)


def scurry() -> np.ndarray:
	length = 1.2
	out = np.zeros(int((length + 0.2) * SR))
	# Four feet to a bound, 4 bounds: each foot a cluster of claws.
	for bound in range(4):
		for foot in (0.0, 0.032, 0.15, 0.185):
			at = bound * length / 4 + foot
			place(out, thump(0.06, 150, 0.012), at, 0.35)
			for _ in range(3):
				place(out, click(RNG.uniform(1700, 3400)), at + RNG.uniform(0, 0.014), RNG.uniform(0.25, 0.7))
	return loop(out, length)


def rat_death() -> np.ndarray:
	out = np.zeros(int(1.7 * SR))
	place(out, shriek(0.75, [(0, 1100), (0.05, 1800), (0.35, 1350), (0.75, 420)], [(0, 0), (0.015, 1), (0.4, 0.8), (0.75, 0)], 0.75), 0.0)
	place(out, thump(0.25, 75, 0.05), 0.5, 1.1)
	t = 0.75
	for k in range(9):  # The rattle, slowing down.
		place(out, click(700 - 35 * k), t, 0.6 - 0.05 * k)
		t += 0.035 + 0.011 * k
	air = bandpass(noise(0.6), 900, 4200) * curve([(0, 0), (0.1, 1), (0.6, 0)], 0.6)
	place(out, air, 0.7, 0.22)
	return room(out, 0.45, 0.08, 0.18)


def spark(take: int) -> np.ndarray:
	length = [0.4, 0.28, 0.55][take]
	out = np.zeros(int(length * SR))
	t = 0.0
	while t < length * 0.8:
		d = RNG.uniform(0.004, 0.02)
		place(out, highpass(noise(d), 1500) * np.exp(-secs(int(d * SR)) / (d * 0.3)), t, RNG.uniform(0.4, 1.0) * (1 - t / length))
		t += RNG.exponential(0.018)
	mains = np.sign(np.sin(2 * np.pi * 100 * secs(len(out)))) * curve([(0, 1), (length * 0.6, 0.3), (length, 0)], length)
	return room(out + 0.22 * bandpass(mains, 90, 3000), 0.3, 0.05, 0.15)


def drawer(closing: bool) -> np.ndarray:
	"""A servo dragging a loaded steel drawer along its rails."""
	length = 1.0
	out = np.zeros(int((length + 0.6) * SR))
	speed = curve([(0, 0), (0.18, 1), (0.8, 0.9), (1.0, 0)], length)
	phase = 2 * np.pi * np.cumsum(90 + 170 * speed) / SR
	servo = np.sin(phase + 1.2 * np.sin(phase * 3)) * speed
	rails = bandpass(noise(length), 250, 1900) * speed * (0.8 + 0.2 * np.sin(2 * np.pi * np.cumsum(9 * speed) / SR))
	place(out, bandpass(servo, 120, 2400), 0.05, 0.30)
	place(out, rails, 0.05, 0.9)
	latch, stop = (1.03, 1.0) if closing else (0.0, 1.0)
	place(out, clang(310, 0.05), latch, 0.5)
	place(out, thump(0.2, 85, 0.05), stop, 1.0 if closing else 0.6)
	if closing:  # The seal taking up.
		sigh = bandpass(noise(0.35), 500, 3500) * curve([(0, 1), (0.35, 0)], 0.35)
		place(out, sigh, 1.1, 0.25)
	return room(out, 0.3, 0.05, 0.12)


def main() -> None:
	out = Path(sys.argv[1])
	for name, takes, make in (("squeal", 4, squeal), ("chitter", 3, chitter), ("hiss", 2, hiss), ("bite", 3, bite)):
		for k in range(takes):
			write(out / f"sub_rat_{name}_{k + 1}.ogg", make(k))
	write(out / "sub_rat_gnaw.ogg", gnaw())
	write(out / "sub_rat_scurry.ogg", scurry())
	write(out / "sub_rat_death.ogg", rat_death())
	for k in range(3):
		write(out / f"wire_spark_{k + 1}.ogg", spark(k))
	write(out / "pod_open.ogg", drawer(False))
	write(out / "pod_close.ogg", drawer(True))


if __name__ == "__main__":
	main()
