"""Renders what the Kronos Kings play in the Sweatbox, the old locker room off
their gym (SweatboxSound): two loops, loud, fast and not clever.

    gym_pump.ogg     hard techno at 150: a clipped kick that's most of the song,
                     a rolling bass under it, a hoover and an acid line.
    gym_heavy.ogg    140, half time: a long distorted 808, a detuned brass riff
                     and a beat you could rack plates to.

Each comes with a <name>_wall.ogg: the same bars as heard through a concrete
wall, all thump. (Made here, not with a bus effect, which the web build can't
do.) Both of a pair start together and are the same length.

    pip install numpy scipy
    python3 tools/audio/gym_music.py assets/audio/music

Needs ffmpeg with libvorbis. Everything is synthesised here, so the output has
no third-party samples or licences attached.
"""

import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from game_music import write_ogg  # noqa: E402
from menu_music import SR, hz, reverb_ir, saw, seconds, square, static_filter, supersaw, sweep_lowpass  # noqa: E402
from scipy import signal  # noqa: E402

RNG = np.random.default_rng(99)


def drive(x, amount):
	return np.tanh(x * amount) / np.tanh(amount)


def fade(x, attack=0.002, release=0.01):
	a, r = int(attack * SR), int(release * SR)
	x = x.copy()
	x[:a] *= np.linspace(0, 1, a)
	x[-r:] *= np.linspace(1, 0, r)
	return x


def kick(length=0.38, low=47.0, grit=5.0):
	t = seconds(int(length * SR))
	pitch = low + 170.0 * np.exp(-t * 55.0) + 40.0 * np.exp(-t * 14.0)
	body = np.sin(2 * np.pi * np.cumsum(pitch) / SR) * np.exp(-t * 7.0)
	click = RNG.standard_normal(len(t)) * np.exp(-t * 400.0) * 0.5
	return fade(drive(body + click, grit))


def clap():
	t = seconds(int(0.3 * SR))
	env = sum(np.where(t >= d, np.exp(-(t - d) * 90.0), 0.0) for d in (0.0, 0.011, 0.023)) + np.where(t >= 0.03, np.exp(-(t - 0.03) * 16.0), 0.0)
	return fade(drive(static_filter(RNG.standard_normal(len(t)), "bandpass", [700.0, 5200.0]) * env, 1.6))


def hat(open_=False):
	t = seconds(int((0.17 if open_ else 0.045) * SR))
	return fade(static_filter(RNG.standard_normal(len(t)), "highpass", 7500.0) * np.exp(-t * (17.0 if open_ else 85.0)))


def clank():
	"""A plate being dropped on another one."""
	t = seconds(int(0.9 * SR))
	x = sum(a * np.sin(2 * np.pi * f * t) * np.exp(-t * d) for f, a, d in [(311, 1, 6), (587, .8, 8), (921, .7, 10), (1433, .5, 14), (2210, .4, 18), (3377, .3, 24)])
	return fade(drive(x, 1.5))


class Track:
	def __init__(self, bpm, bars):
		self.beat = 60.0 / bpm
		self.n = int(round(bars * 4 * self.beat * SR))
		self.bars = bars
		self.stems = {}

	def put(self, stem, x, beat, gain=1.0, pan=0.0):
		"""Adds `x` at `beat`, its tail wrapping round to the start."""
		out = self.stems.setdefault(stem, np.zeros((self.n, 2)))
		at = (int(round(beat * self.beat * SR)) + np.arange(len(x))) % self.n
		np.add.at(out, at, np.stack([x * (1 - max(pan, 0)), x * (1 + min(pan, 0))], 1) * gain)

	def duck(self, stem, beats, depth=0.85, back=0.8):
		"""Pumps a stem out of the kick's way."""
		env = np.ones(self.n)
		length = int(self.beat * back * SR)
		shape = 1.0 - depth * (1.0 - np.linspace(0, 1, length)) ** 1.6
		for b in beats:
			at = (int(round(b * self.beat * SR)) + np.arange(length)) % self.n
			env[at] = np.minimum(env[at], shape)
		self.stems[stem] *= env[:, None]

	def wet(self, stem, length, decay, gain):
		ir = reverb_ir(length, decay)
		ir = ir if ir.ndim == 2 else np.stack([ir, ir], 1)
		x = self.stems[stem]
		size = self.n + len(ir)
		for c in range(2):
			y = signal.fftconvolve(x[:, c], ir[:, c])[:size]
			y = y[:self.n] + np.pad(y[self.n:], (0, max(0, 2 * self.n - len(y))))[:self.n]
			x[:, c] += y / (np.max(np.abs(y)) + 1e-9) * gain


def gym_pump():
	t = Track(150.0, 32)
	k, c, h, o, cl = kick(), clap(), hat(), hat(True), clank()
	root = 33
	riff = [0, 0, 12, 0, 3, 0, 12, 10, 0, 0, 12, 0, 5, 3, 1, 0]
	beats = []
	for bar in range(32):
		b = bar * 4
		full = bar % 16 not in (14, 15)  # Two bars off before each half.
		for q in range(4):
			if full or (bar % 16 == 15 and q >= 2):
				t.put("kick", k, b + q, 0.95)
				beats.append(b + q)
			if bar % 16 == 15:
				for r in range(2 if q < 2 else 4):
					t.put("drums", c, b + q + r / (2 if q < 2 else 4), 0.16 + 0.05 * q)
			t.put("drums", o, b + q + 0.5, 0.3 if bar >= 4 else 0.0, 0.1)
			for s in range(4):
				t.put("drums", h, b + q + s * 0.25, (0.2 if s % 2 else 0.1) * (bar >= 2), -0.25)
		if full and bar >= 4:
			for q in (1, 3):
				t.put("drums", c, b + q, 0.36)
		if bar % 8 == 0:
			t.put("drums", cl, b, 0.24, 0.3)
		# The bass rolls between the kicks.
		shift = [0, 0, 0, 0, 3, 3, -2, -2][bar % 8]
		for s in range(16):
			if s % 4 == 0:
				continue
			n = int(t.beat * 0.25 * SR)
			x = saw(hz(root + shift), n) + 0.6 * square(hz(root + shift - 12), n)
			x = static_filter(x, "lowpass", 330.0 + 260.0 * (s % 4 == 2))
			t.put("bass", fade(drive(x, 2.2)), b + s * 0.25, 0.42)
		# The acid line comes in after eight, and opens.
		if bar >= 8:
			opening = (bar - 8) % 12 / 12.0
			for s in range(16):
				n = int(t.beat * 0.25 * SR * (1.0 if (s * 7 + bar) % 5 else 1.6))
				note = root + 24 + shift + riff[(s + bar % 2 * 3) % 16]
				cut = 260.0 + (900.0 + 3200.0 * opening) * np.exp(-seconds(n) * 16.0) * (1.5 if s % 3 == 0 else 1.0)
				x = sweep_lowpass(saw(hz(note), n), cut, 7.0)
				t.put("acid", fade(drive(x, 2.5)), b + s * 0.25, 0.17, 0.25 * np.sin(s))
		# The hoover: two long shouts every four bars.
		if bar % 4 == 2 and bar >= 4 or bar % 16 == 14:
			for start, note, long in [(0.0, 57, 1.4), (1.5, 60, 0.9), (2.5, 56, 1.4)]:
				n = int(long * t.beat * SR)
				s = seconds(n)
				bend = np.exp(-s * 20.0) * -5.0
				phase = lambda cents: np.cumsum(440.0 * 2 ** ((note + shift - 69 + bend + cents / 100.0) / 12.0)) / SR
				x = sum(2.0 * (phase(cents) % 1.0) - 1.0 for cents in (-1200, -22, -9, 8, 21)) / 5.0
				t.put("hoover", fade(drive(static_filter(x, "bandpass", [240.0, 4200.0]), 3.0), 0.01, 0.05), b + start, 0.34)
	t.duck("bass", beats)
	t.duck("acid", beats, 0.6)
	t.duck("hoover", beats, 0.7)
	t.wet("hoover", 1.6, 1.1, 0.13)
	t.wet("drums", 0.7, 0.4, 0.08)
	return t


def gym_heavy():
	t = Track(140.0, 32)
	k, c, h, o, cl = kick(0.45, 42.0, 7.0), clap(), hat(), hat(True), clank()
	root = 29
	beats = []
	pattern = [(0.0, 0, 1.4), (1.5, 0, 0.45), (2.5, 3, 1.0), (3.5, 0, 0.45), (4.0, 0, 1.4), (5.75, 1, 0.7), (6.5, -2, 1.4)]
	for two in range(16):
		b = two * 8
		breather = two % 8 == 7
		for start, step, long in pattern:
			if breather and start < 4.0:
				continue
			t.put("kick", k, b + start, 0.9)
			beats.append(b + start)
			n = int(long * t.beat * SR)
			s = seconds(n)
			glide = root + 12 + step + (5.0 * np.exp(-s * 30.0))
			x = np.sin(2 * np.pi * np.cumsum(440.0 * 2 ** ((glide - 69.0) / 12.0)) / SR) * np.exp(-s * 0.9)
			t.put("bass", fade(drive(x, 3.6), 0.004, 0.03), b + start, 0.5)
		for bar in range(2):
			t.put("drums", c, b + bar * 4 + 2, 0.5)
			for s in range(8):
				t.put("drums", h, b + bar * 4 + s * 0.5, 0.26, 0.2)
			for r in range(6 if two % 2 else 3):  # A roll into the clap.
				t.put("drums", h, b + bar * 4 + 3.0 + r / (6 if two % 2 else 3), 0.1 + 0.03 * r, -0.3)
		if two % 2 == 0:
			t.put("drums", cl, b + 4, 0.3, -0.3)
		if two % 4 == 3:
			t.put("drums", o, b + 7.5, 0.35)
		# Brass, fat and out of tune.
		if two >= 2:
			for start, note, long in [(0.0, 0, 0.7), (0.75, 0, 0.35), (1.5, 3, 0.7), (2.5, 1, 1.2), (4.0, 0, 0.7), (4.75, 0, 0.35), (5.5, 7, 0.7), (6.5, 6 if two % 2 else 5, 1.3)]:
				n = int(long * t.beat * SR)
				x = supersaw(hz(root + 24 + note), n, 7, 26.0) + 0.7 * supersaw(hz(root + 12 + note), n, 5, 18.0)
				cut = 500.0 + 2600.0 * np.exp(-seconds(n) * 5.0)
				t.put("brass", fade(drive(sweep_lowpass(x, cut, 1.1), 1.8), 0.012, 0.05), b + start, 0.3)
		if two >= 8:  # A bell line over the second half.
			for start, note in [(0.5, 12), (1.0, 15), (2.0, 13), (3.0, 12), (4.5, 19), (5.0, 18), (6.0, 15), (7.0, 13)]:
				n = int(0.5 * SR)
				s = seconds(n)
				f = hz(root + 36 + note)
				x = np.sin(2 * np.pi * f * s + 2.4 * np.exp(-s * 9.0) * np.sin(2 * np.pi * f * 3.51 * s)) * np.exp(-s * 7.0)
				t.put("bell", fade(x), b + start, 0.17, 0.35 * (-1) ** int(start))
	t.duck("brass", beats, 0.65, 0.5)
	t.wet("brass", 1.4, 0.9, 0.12)
	t.wet("bell", 2.2, 1.6, 0.08)
	t.wet("drums", 0.9, 0.5, 0.1)
	return t


# How loud each part sits against the kick.
MIX = {"kick": 0.8, "bass": 1.1, "drums": 2.4, "acid": 2.0, "hoover": 2.8, "brass": 1.8, "bell": 2.4}


def master(t):
	x = sum(stem * MIX[name] for name, stem in t.stems.items())
	x = static_filter(np.concatenate([x[-SR:], x, x[:SR]]).T, "highpass", 28.0).T[SR:-SR]
	x = drive(x / np.max(np.abs(x)) * 2.1, 1.3)
	return x / np.max(np.abs(x)) * 0.89


def through_a_wall(x):
	pad = SR
	y = np.concatenate([x[-pad:], x, x[:pad]]).mean(1)
	y = static_filter(static_filter(y, "lowpass", 150.0), "lowpass", 260.0)[pad:-pad]
	y = drive(y / np.max(np.abs(y)), 1.2) * 0.8
	return np.stack([y, y], 1)


if __name__ == "__main__":
	out = Path(sys.argv[1])
	for make in (gym_pump, gym_heavy):
		track = make()
		mix = master(track)
		print(make.__name__, "%.3f s, %.1f dB rms" % (len(mix) / SR, 20 * np.log10(np.sqrt(np.mean(mix ** 2)))),
			{k: round(float(np.sqrt(np.mean(v ** 2))), 3) for k, v in track.stems.items()})
		write_ogg(out / (make.__name__ + ".ogg"), mix)
		write_ogg(out / (make.__name__ + "_wall.ogg"), through_a_wall(mix), 1)
