"""Renders the main menu theme, "Hive City", to an Ogg Vorbis loop.

Dark synthwave in D minor at 110 BPM: a distorted low "braam" hit, supersaw
pads, a squelchy 16th-note arpeggio with ping-pong delay, a rolling bass,
gated-reverb drums and a mournful lead. 48 bars (about 105 seconds); the
ending riser leads back into the opening hit, and reverb tails are wrapped
onto the start so the file loops without a gap.

    pip install numpy scipy
    python3 tools/audio/menu_music.py assets/audio/music/hive_city_theme.ogg

Needs ffmpeg with libvorbis for the final encode. Everything is synthesised
here, so the output has no third-party samples or licences attached.
"""

import subprocess
import sys
import tempfile
import wave

import numpy as np
from scipy import signal

SR = 44100
BPM = 110.0
BEAT = 60.0 / BPM
SIXTEENTH = BEAT / 4.0
BAR = BEAT * 4.0
BARS = 48
LENGTH = int(round(BARS * BAR * SR))
TAIL = int(5.0 * SR)
RNG = np.random.default_rng(13)

# Two bars per chord, as (root midi note, chord tones relative to the root).
PROGRESSION = [
	(50, (0, 3, 7)),   # D minor
	(46, (0, 4, 7)),   # Bb major
	(43, (0, 3, 7)),   # G minor
	(45, (0, 4, 7)),   # A major
]

LEAD = [
	(69, 3), (72, 1), (74, 2), (72, 1), (69, 1),
	(70, 3), (69, 1), (65, 2), (67, 2),
	(67, 3), (70, 1), (74, 3), (72, 1),
	(73, 4), (76, 2), (73, 2),
	(74, 3), (76, 1), (77, 2), (76, 1), (74, 1),
	(77, 2), (74, 2), (70, 2), (74, 2),
	(79, 4), (77, 2), (74, 2),
	(76, 3), (73, 1), (69, 4),
]


def hz(note: float) -> float:
	return 440.0 * 2.0 ** ((note - 69.0) / 12.0)


def chord_at(bar: int) -> tuple[int, tuple[int, ...]]:
	return PROGRESSION[(bar // 2) % len(PROGRESSION)]


def seconds(n: int) -> np.ndarray:
	return np.arange(n) / SR


def saw_from_phase(phase: np.ndarray, freq: np.ndarray | float) -> np.ndarray:
	"""Band-limited sawtooth (polyBLEP), phase in cycles."""
	p = phase % 1.0
	dt = np.broadcast_to(np.asarray(freq, dtype=np.float64) / SR, p.shape)
	y = 2.0 * p - 1.0
	lo = p < dt
	x = p[lo] / dt[lo]
	y[lo] -= x + x - x * x - 1.0
	hi = p > 1.0 - dt
	x = (p[hi] - 1.0) / dt[hi]
	y[hi] -= x * x + x + x + 1.0
	return y


def saw(freq: float, n: int, detune_cents: float = 0.0, phase0: float = 0.0) -> np.ndarray:
	f = freq * 2.0 ** (detune_cents / 1200.0)
	return saw_from_phase(phase0 + f * seconds(n), f)


def square(freq: float, n: int, width: float = 0.5) -> np.ndarray:
	a = saw(freq, n)
	b = saw(freq, n, phase0=width)
	return (a - b) * 0.5


def supersaw(freq: float, n: int, voices: int = 7, spread: float = 18.0) -> np.ndarray:
	out = np.zeros(n)
	for i in range(voices):
		cents = (i - (voices - 1) / 2) / ((voices - 1) / 2) * spread
		out += saw(freq, n, cents, RNG.random())
	return out / np.sqrt(voices)


def adsr(n: int, attack: float, decay: float, sustain: float, release: float, gate: int) -> np.ndarray:
	env = np.zeros(n)
	a = max(1, int(attack * SR))
	d = max(1, int(decay * SR))
	r = max(1, int(release * SR))
	gate = min(gate, n)
	t = np.arange(gate)
	env[:gate] = np.where(t < a, t / a, sustain + (1.0 - sustain) * np.exp(-(t - a) / d))
	level = env[gate - 1] if gate > 0 else 0.0
	rest = n - gate
	env[gate:] = level * np.exp(-np.arange(rest) / (r / 5.0))
	return env


def biquad_lowpass(cutoff: float, q: float) -> np.ndarray:
	w = 2.0 * np.pi * min(cutoff, SR * 0.45) / SR
	alpha = np.sin(w) / (2.0 * q)
	cw = np.cos(w)
	b = np.array([(1 - cw) / 2, 1 - cw, (1 - cw) / 2])
	a = np.array([1 + alpha, -2 * cw, 1 - alpha])
	return np.concatenate([b / a[0], a / a[0]])[None, :]


def sweep_lowpass(x: np.ndarray, cutoff: np.ndarray, q: float = 0.8, block: int = 128) -> np.ndarray:
	"""Resonant low-pass whose cutoff follows a per-sample curve."""
	out = np.empty_like(x)
	zi = np.zeros((1, 2))
	for start in range(0, len(x), block):
		end = min(start + block, len(x))
		sos = biquad_lowpass(float(cutoff[start]), q)
		out[start:end], zi = signal.sosfilt(sos, x[start:end], zi=zi)
	return out


def static_filter(x: np.ndarray, kind: str, freq: float | list[float], order: int = 2) -> np.ndarray:
	sos = signal.butter(order, freq, btype=kind, fs=SR, output="sos")
	return signal.sosfilt(sos, x)


class Mix:
	def __init__(self) -> None:
		total = LENGTH + TAIL
		self.dry = np.zeros((2, total))
		self.verb = np.zeros((2, total))
		self.gated = np.zeros((2, total))
		self.duck = np.ones(total)

	def add(self, x: np.ndarray, at: float, pan: float = 0.0, gain: float = 1.0,
			verb: float = 0.0, gated: float = 0.0, ducked: float = 0.0) -> None:
		start = int(round(at * SR))
		end = min(start + len(x), self.dry.shape[1])
		x = x[: end - start] * gain
		if ducked > 0.0:
			x = x * (1.0 - ducked * (1.0 - self.duck[start:end]))
		angle = (pan + 1.0) * np.pi / 4.0
		lr = np.array([np.cos(angle), np.sin(angle)])[:, None] * np.sqrt(2.0)
		self.dry[:, start:end] += lr * x
		if verb > 0.0:
			self.verb[:, start:end] += lr * x * verb
		if gated > 0.0:
			self.gated[:, start:end] += lr * x * gated

	def add_stereo(self, lr: np.ndarray, at: float, gain: float = 1.0, verb: float = 0.0, ducked: float = 0.0) -> None:
		start = int(round(at * SR))
		end = min(start + lr.shape[1], self.dry.shape[1])
		lr = lr[:, : end - start] * gain
		if ducked > 0.0:
			lr = lr * (1.0 - ducked * (1.0 - self.duck[start:end]))
		self.dry[:, start:end] += lr
		if verb > 0.0:
			self.verb[:, start:end] += lr * verb


def reverb_ir(length: float, decay: float, gate: float | None = None) -> np.ndarray:
	n = int(length * SR)
	t = seconds(n)
	env = np.exp(-t * 6.9 / decay)
	if gate is not None:
		env = np.where(t < gate, np.exp(-t * 1.5), np.exp(-gate * 1.5) * np.exp(-(t - gate) * 120.0))
	ir = RNG.standard_normal((2, n)) * env
	ir = signal.sosfilt(signal.butter(1, 6500, "low", fs=SR, output="sos"), ir)
	ir[:, : int(0.012 * SR)] = 0.0  # pre-delay
	return ir / np.sqrt(np.sum(ir ** 2, axis=1, keepdims=True))


def pingpong(x: np.ndarray, delay: float, feedback: float, repeats: int) -> np.ndarray:
	d = int(delay * SR)
	out = np.zeros((2, len(x) + d * repeats))
	out[0, : len(x)] += x
	out[1, : len(x)] += x
	tap = static_filter(x, "low", 3500)
	for i in range(1, repeats + 1):
		ch = i % 2
		out[ch, d * i: d * i + len(x)] += tap * feedback ** i
	return out


# --- Instruments ---------------------------------------------------------

def kick() -> np.ndarray:
	n = int(0.5 * SR)
	t = seconds(n)
	freq = 45.0 + 110.0 * np.exp(-t / 0.035)
	body = np.sin(2 * np.pi * np.cumsum(freq) / SR) * np.exp(-t / 0.22)
	click = static_filter(RNG.standard_normal(n), "high", 2000) * np.exp(-t / 0.004) * 0.4
	return np.tanh((body + click) * 1.6)


def snare() -> np.ndarray:
	n = int(0.4 * SR)
	t = seconds(n)
	noise = static_filter(RNG.standard_normal(n), "band", [900, 7000]) * np.exp(-t / 0.13)
	tone = np.sin(2 * np.pi * 185 * t) * np.exp(-t / 0.06)
	return noise * 0.8 + tone * 0.6


def hat(open_: bool = False) -> np.ndarray:
	n = int((0.35 if open_ else 0.08) * SR)
	t = seconds(n)
	noise = static_filter(RNG.standard_normal(n), "high", 7500, order=4)
	return noise * np.exp(-t / (0.12 if open_ else 0.022))


def tom(note: float) -> np.ndarray:
	n = int(0.45 * SR)
	t = seconds(n)
	freq = hz(note) * (1.0 + 0.5 * np.exp(-t / 0.04))
	return np.sin(2 * np.pi * np.cumsum(freq) / SR) * np.exp(-t / 0.18)


def braam(root: int) -> np.ndarray:
	n = int(6.0 * SR)
	t = seconds(n)
	x = np.zeros(n)
	for note, level in ((root - 24, 1.0), (root - 12, 0.9), (root - 5, 0.6), (root, 0.45)):
		x += supersaw(hz(note), n, voices=5, spread=12) * level
	cutoff = 180.0 + 1600.0 * np.minimum(t / 1.2, 1.0) * np.exp(-np.maximum(t - 1.2, 0) / 1.6)
	x = sweep_lowpass(x, cutoff, q=1.4)
	x = np.tanh(x * 1.8)
	env = np.minimum(t / 0.03, 1.0) * np.exp(-t / 2.2)
	return x * env


def pad(notes: list[int], length: float) -> np.ndarray:
	n = int((length + 1.5) * SR)
	x = np.zeros(n)
	for note in notes:
		x += supersaw(hz(note), n, voices=7, spread=22)
	x = static_filter(x, "low", 1400, order=2)
	env = adsr(n, 0.6, 1.0, 1.0, 1.4, int(length * SR))
	return x * env / len(notes)


def pluck(note: int, accent: float, brightness: float) -> np.ndarray:
	n = int(0.32 * SR)
	t = seconds(n)
	f = hz(note)
	x = saw(f, n, -6) * 0.6 + saw(f, n, 6) * 0.6 + square(f * 0.5, n) * 0.3
	cutoff = 300.0 + (900.0 + 3600.0 * brightness) * accent * np.exp(-t / 0.07)
	x = sweep_lowpass(x, cutoff, q=3.0, block=64)
	return x * np.exp(-t / 0.11) * np.minimum(t / 0.002, 1.0)


def bass_note(note: int, length: float) -> np.ndarray:
	n = int(length * SR)
	t = seconds(n)
	f = hz(note)
	x = saw(f, n) * 0.7 + saw(f, n, 9) * 0.5 + np.sin(2 * np.pi * f * 0.5 * t) * 0.6
	cutoff = 180.0 + 900.0 * np.exp(-t / 0.05)
	x = sweep_lowpass(x, cutoff, q=1.6, block=64)
	return np.tanh(x * 1.5) * adsr(n, 0.003, 0.1, 0.8, 0.03, n - int(0.02 * SR))


def lead_line(start_bar: int) -> tuple[np.ndarray, float]:
	"""The whole melody as one gliding voice; returns (audio, start time)."""
	total_beats = sum(b for _, b in LEAD)
	n = int((total_beats * BEAT + 1.0) * SR)
	pitch = np.zeros(n)
	gate = np.zeros(n)
	pos = 0
	for note, beats in LEAD:
		length = int(beats * BEAT * SR)
		pitch[pos: pos + length] = note
		gate[pos: pos + length - int(0.04 * SR)] = 1.0
		pos += length
	pitch[pos:] = LEAD[-1][0]
	# Portamento: smooth the pitch steps.
	glide = signal.butter(1, 9.0, "low", fs=SR, output="sos")
	pitch = signal.sosfilt(glide, pitch, zi=signal.sosfilt_zi(glide) * pitch[0])[0]
	t = seconds(n)
	vibrato = 0.18 * np.sin(2 * np.pi * 5.2 * t) * np.clip((t % (BEAT * 2)) / 0.5, 0, 1)
	freq = hz(pitch + vibrato)
	phase = np.cumsum(freq) / SR
	x = saw_from_phase(phase, freq) * 0.6 + saw_from_phase(phase * 1.006 + 0.3, freq) * 0.6
	x += (saw_from_phase(phase * 0.5, freq * 0.5) - saw_from_phase(phase * 0.5 + 0.5, freq * 0.5)) * 0.25
	env = signal.sosfilt(signal.butter(1, 12.0, "low", fs=SR, output="sos"), gate)
	x = sweep_lowpass(x, 600.0 + 2600.0 * env, q=1.2)
	return x * env, start_bar * BAR


def riser(length: float) -> np.ndarray:
	n = int(length * SR)
	t = seconds(n)
	ramp = t / length
	noise = sweep_lowpass(RNG.standard_normal(n), 300.0 + 9000.0 * ramp ** 2, q=2.0)
	tone = saw_from_phase(np.cumsum(hz(38 + 36 * ramp ** 1.5)) / SR, hz(38 + 36 * ramp ** 1.5))
	tone = static_filter(tone, "low", 3000)
	return (noise * 0.7 + tone * 0.25) * ramp ** 2


# --- Arrangement ---------------------------------------------------------

def render() -> np.ndarray:
	mix = Mix()
	k, s = kick(), snare()
	hc, ho = hat(), hat(True)

	def drums_on(bar: int) -> bool:
		return 8 <= bar < 40

	# Kick first, so the duck envelope exists before ducked parts are added.
	for bar in range(BARS):
		base = bar * BAR
		if drums_on(bar):
			hits = [0, 2] + ([2.75] if bar % 4 == 3 else [])
			if bar % 2 == 1:
				hits.append(3.5)
		elif 40 <= bar < 46:
			hits = [0]
		else:
			hits = []
		for beat in hits:
			at = base + beat * BEAT
			mix.add(k, at, gain=0.95)
			i = int(at * SR)
			length = int(0.28 * SR)
			curve = 1.0 - np.exp(-np.arange(length) / (0.07 * SR))
			end = min(i + length, len(mix.duck))
			mix.duck[i:end] = np.minimum(mix.duck[i:end], curve[: end - i])

	for bar in range(BARS):
		base = bar * BAR
		if drums_on(bar):
			for beat in (1, 3):
				mix.add(s, base + beat * BEAT, gain=0.55, verb=0.15, gated=0.9)
			if bar % 8 == 7:
				for step, note in zip(range(12, 16), (50, 47, 43, 40)):
					mix.add(tom(note), base + step * SIXTEENTH, gain=0.5, pan=0.6 - 0.4 * (step - 12), verb=0.3)
		if bar >= 4 and bar < 46:
			for step in range(16):
				open_ = step % 8 == 6 and drums_on(bar)
				accent = 1.0 if step % 2 == 0 else 0.55
				mix.add(ho if open_ else hc, base + step * SIXTEENTH, pan=0.25, gain=0.16 * accent, verb=0.1)

	for bar in (0, 8, 24):
		mix.add(braam(50), bar * BAR, gain=0.42, verb=0.5)

	for bar in range(0, BARS, 2):
		root, tones = chord_at(bar)
		voicing = [root + 12 + i for i in tones] + [root + 24 + tones[1], root]
		mix.add_stereo(np.vstack([pad(voicing, 2 * BAR), pad(voicing, 2 * BAR)]), bar * BAR,
			gain=0.24, verb=0.45, ducked=0.6 if 8 <= bar < 40 else 0.0)

	order = [0, 2, 4, 5, 3, 1, 2, 4, 0, 3, 5, 4, 2, 1, 3, 5]
	arp = np.zeros(LENGTH + TAIL)
	arp_audio = []
	for bar in range(BARS):
		root, tones = chord_at(bar)
		ladder = [root + 12 + i for i in tones] + [root + 24 + i for i in tones]
		section_bright = 0.25 + 0.75 * min(bar / 8.0, 1.0) if bar < 8 else (1.0 if bar < 40 else 0.6)
		for step in range(16):
			accent = 1.0 if step % 4 == 0 else (0.75 if step % 2 == 0 else 0.55)
			wobble = 0.5 + 0.5 * np.sin(2 * np.pi * (bar * 16 + step) / 64.0)
			arp_audio.append((pluck(ladder[order[step]], accent, wobble * section_bright),
				bar * BAR + step * SIXTEENTH))
	for audio, at in arp_audio:
		i = int(round(at * SR))
		end = min(i + len(audio), len(arp))
		arp[i:end] += audio[: end - i]
	arp_lr = pingpong(arp[:LENGTH + TAIL // 2], SIXTEENTH * 3, 0.45, 5)
	mix.add_stereo(arp_lr, 0.0, gain=0.2, verb=0.3)

	for bar in range(8, 44):
		root, _ = chord_at(bar)
		pattern = [0, 0, 12, 0, 0, 0, 12, 0] if bar % 2 == 0 else [0, 0, 12, 0, 0, 12, 0, 7]
		for eighth, offset in enumerate(pattern):
			note = root - 12 + offset
			mix.add(bass_note(note, BEAT / 2), bar * BAR + eighth * BEAT / 2, gain=0.33, ducked=0.8)

	line, at = lead_line(24)
	mix.add_stereo(pingpong(line, BEAT * 0.75, 0.35, 4), at, gain=0.2, verb=0.4)

	mix.add(riser(2 * BAR), 46 * BAR, gain=0.35, verb=0.4)

	# Effects, then fold the tail onto the start so the loop is seamless.
	hall = reverb_ir(4.5, 3.6)
	gate = reverb_ir(0.6, 1.0, gate=0.32)
	out = mix.dry.copy()
	for ch in range(2):
		out[ch] += signal.oaconvolve(mix.verb[ch], hall[ch])[: out.shape[1]] * 0.55
		out[ch] += signal.oaconvolve(mix.gated[ch], gate[ch])[: out.shape[1]] * 0.5
	looped = out[:, :LENGTH].copy()
	looped[:, :TAIL] += out[:, LENGTH:]
	looped = static_filter(looped, "high", 28)
	peak = np.max(np.abs(looped))
	looped = np.tanh(looped / peak * 1.25) / np.tanh(1.25) * 0.89
	return looped


def main() -> None:
	if len(sys.argv) != 2:
		sys.exit("usage: menu_music.py OUTPUT.ogg")
	audio = render()
	pcm = (np.clip(audio.T, -1.0, 1.0) * 32767).astype(np.int16)
	with tempfile.NamedTemporaryFile(suffix=".wav") as tmp:
		with wave.open(tmp.name, "wb") as w:
			w.setnchannels(2)
			w.setsampwidth(2)
			w.setframerate(SR)
			w.writeframes(pcm.tobytes())
		subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp.name,
			"-c:a", "libvorbis", "-q:a", "5", sys.argv[1]], check=True)
	print(f"wrote {sys.argv[1]} ({LENGTH / SR:.1f} s)")


if __name__ == "__main__":
	main()
