"""Synthesises the megablock ambience sounds into assets/audio/ambience/.

Everything is generated from noise and sine partials with numpy, so the
sounds are ours and can be regenerated or tweaked. Loops are built in the
frequency domain over their exact length, so they repeat without a seam.
Needs numpy and ffmpeg (for Ogg Vorbis encoding).

    python3 tools/atmosphere/make_ambience.py
"""
import os
import subprocess
import tempfile
import wave

import numpy as np

RATE = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio", "ambience")
rng = np.random.default_rng(1337)


def band(sig, lo, hi, slope=6.0):
	"""Circular FFT band-pass with soft edges (keeps loops seamless)."""
	n = len(sig)
	spec = np.fft.rfft(sig)
	f = np.fft.rfftfreq(n, 1.0 / RATE)
	f = np.maximum(f, 1e-3)
	gain = np.ones_like(f)
	if lo > 0:
		gain *= 1.0 / (1.0 + (lo / f) ** slope)
	if hi > 0:
		gain *= 1.0 / (1.0 + (f / hi) ** slope)
	return np.fft.irfft(spec * gain, n)


def tilt(sig, power):
	"""Spectral tilt: power -1 is brown noise from white, -0.5 pink."""
	n = len(sig)
	spec = np.fft.rfft(sig)
	f = np.maximum(np.fft.rfftfreq(n, 1.0 / RATE), 20.0)
	return np.fft.irfft(spec * (f / 20.0) ** power, n)


def noise(seconds):
	return rng.standard_normal(int(seconds * RATE))


def lfo(n, cycles, phase=0.0):
	"""A sine that completes a whole number of cycles over n samples."""
	t = np.arange(n) / n
	return np.sin(2 * np.pi * (cycles * t + phase))


def reverb_ir(seconds, decay, lo=80, hi=5000):
	ir = noise(seconds) * np.exp(-np.arange(int(seconds * RATE)) / (decay * RATE))
	ir = band(ir, lo, hi, 2.0)
	ir[0] += 1.0
	return ir / np.sqrt(np.sum(ir ** 2))


def convolve(sig, ir, circular=False):
	if circular:
		n = len(sig)
		ir = np.pad(ir, (0, max(0, n - len(ir))))[:n]
		return np.fft.irfft(np.fft.rfft(sig) * np.fft.rfft(ir), n)
	n = len(sig) + len(ir) - 1
	size = 1 << (n - 1).bit_length()
	out = np.fft.irfft(np.fft.rfft(sig, size) * np.fft.rfft(ir, size), size)
	return out[:n]


def wet_dry(sig, ir, wet, dry):
	out = convolve(sig, ir) * wet
	out[:len(sig)] += sig * dry
	return out


def normalise(sig, peak=0.8):
	return sig * (peak / max(1e-9, np.max(np.abs(sig))))


def fade(sig, seconds_in=0.003, seconds_out=0.05):
	a, b = int(seconds_in * RATE), int(seconds_out * RATE)
	env = np.ones(len(sig))
	if a:
		env[:a] = np.linspace(0, 1, a)
	if b:
		env[-b:] = np.linspace(1, 0, b) ** 2
	return sig * env


def save(name, sig, quality=3):
	os.makedirs(OUT, exist_ok=True)
	data = (np.clip(sig, -1, 1) * 32767).astype(np.int16)
	with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
		path = tmp.name
	with wave.open(path, "wb") as w:
		w.setnchannels(1)
		w.setsampwidth(2)
		w.setframerate(RATE)
		w.writeframes(data.tobytes())
	target = os.path.join(OUT, name + ".ogg")
	subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", path, "-c:a", "libvorbis", "-q:a", str(quality), target], check=True)
	os.unlink(path)
	print(target, f"{len(sig) / RATE:.1f}s")


# --- Loops ----------------------------------------------------------------

def megablock_drone():
	"""The bed: a city of billions heard through concrete. Deep rumble, mains
	hum, ventilation air and slow swells like distant traffic."""
	sec = 48.0
	n = int(sec * RATE)
	t = np.arange(n) / RATE
	rumble = band(tilt(noise(sec), -1.0), 18, 140, 4.0)
	rumble *= 1.0 + 0.35 * lfo(n, 5) + 0.2 * lfo(n, 13, 0.3)
	air = band(tilt(noise(sec), -0.5), 200, 1800, 3.0) * (0.6 + 0.25 * lfo(n, 7, 0.1) + 0.15 * lfo(n, 19, 0.7))
	# Mains hum from the whole block's wiring (50 Hz and harmonics), slowly beating.
	hum = sum(a * np.sin(2 * np.pi * f * t + p) for f, a, p in [(50, 1.0, 0), (100, 0.6, 1), (150, 0.25, 2), (200.4, 0.12, 3)])
	hum *= 0.7 + 0.3 * lfo(n, 3, 0.2)
	# Distant vehicle/transit swells sweeping past high above.
	swell = np.zeros(n)
	for k in range(6):
		centre = rng.uniform(0, sec)
		width = rng.uniform(3, 7)
		d = np.minimum(np.abs(t - centre), sec - np.abs(t - centre))  # wrap round the loop
		swell += np.exp(-(d / width) ** 2) * rng.uniform(0.5, 1.0)
	whoosh = band(noise(sec), 120, 700, 3.0) * swell
	mix = normalise(rumble) * 1.0 + normalise(air) * 0.25 + normalise(hum) * 0.12 + normalise(whoosh) * 0.3
	mix = convolve(mix, reverb_ir(3.0, 0.9, 60, 3000), circular=True)
	save("megablock_drone", normalise(mix, 0.7))


def machinery_hum():
	"""Ventilation fan and transformer, for 3D emitters near plant rooms."""
	sec = 8.0
	n = int(sec * RATE)
	t = np.arange(n) / RATE
	fan_rate = 12.5  # blade pass, whole cycles per loop
	thump = 0.5 + 0.5 * np.sin(2 * np.pi * fan_rate * t)
	fan = band(noise(sec), 90, 900, 3.0) * (0.6 + 0.4 * thump)
	trans = sum(a * np.sin(2 * np.pi * f * t) for f, a in [(100, 1.0), (200, 0.5), (300, 0.3), (400, 0.15), (500, 0.1)])
	rattle = band(noise(sec), 1500, 4000, 4.0) * (np.sin(2 * np.pi * 25 * t) > 0.92)
	mix = normalise(fan) + normalise(trans) * 0.35 + normalise(rattle) * 0.06
	save("machinery_hum", normalise(mix, 0.7))


def fluorescent_buzz():
	sec = 2.0
	n = int(sec * RATE)
	t = np.arange(n) / RATE
	buzz = sum((1.0 / k) * np.sin(2 * np.pi * 100 * k * t + k) for k in range(1, 24))
	buzz = np.tanh(buzz * 2.0)
	buzz = band(buzz, 90, 6000, 2.0) + band(noise(sec), 3000, 9000, 3.0) * 0.08
	save("fluorescent_buzz", normalise(buzz, 0.6))


def steam_hiss():
	sec = 4.0
	n = int(sec * RATE)
	hiss = band(noise(sec), 1200, 9000, 2.0) * (0.85 + 0.15 * lfo(n, 9))
	body = band(noise(sec), 200, 1200, 2.0) * 0.3
	save("steam_hiss", normalise(hiss + body, 0.6))


def distant_crowd():
	"""Babble from the floors above: formant-shaped noise syllables from many
	voices, smeared by the shaft's echo."""
	sec = 30.0
	n = int(sec * RATE)
	out = np.zeros(n)
	vowels = [(730, 1090), (270, 2290), (300, 870), (530, 1840), (640, 1190), (490, 1350)]
	for voice in range(70):
		pitch = rng.uniform(95, 240)
		pos = rng.uniform(0, sec)
		while pos < sec + 1.0:
			length = rng.uniform(0.08, 0.28)
			ln = int(length * RATE)
			tt = np.arange(ln) / RATE
			f1, f2 = vowels[rng.integers(len(vowels))]
			# Glottal buzz through two crude formant resonances.
			src = np.sign(np.sin(2 * np.pi * pitch * rng.uniform(0.9, 1.1) * tt)) * 0.5 + rng.standard_normal(ln) * 0.3
			syl = np.zeros(ln)
			for f, bw in ((f1, 90), (f2, 120)):
				syl += np.sin(2 * np.pi * f * tt) * src
			syl *= np.sin(np.pi * np.arange(ln) / ln) ** 2
			start = int(pos * RATE) % n
			idx = (np.arange(ln) + start) % n
			out[idx] += syl * rng.uniform(0.2, 1.0)
			pos += length + (rng.uniform(0.02, 0.1) if rng.random() < 0.8 else rng.uniform(0.6, 3.0))
	out = band(out, 150, 1400, 3.0)  # through walls and distance
	out = convolve(out, reverb_ir(2.5, 0.7, 150, 2000), circular=True)
	out += band(tilt(noise(sec), -0.5), 150, 900, 3.0) * np.std(out) * 0.5
	save("distant_crowd", normalise(out, 0.6))


# --- One-shots ------------------------------------------------------------

def drips():
	for i in range(4):
		ln = int(0.25 * RATE)
		t = np.arange(ln) / RATE
		f0 = rng.uniform(900, 1600)
		freq = f0 * (1.0 + 0.9 * np.exp(-t * 60))  # pitch rises as the bubble closes
		phase = 2 * np.pi * np.cumsum(freq) / RATE
		plink = np.sin(phase) * np.exp(-t * rng.uniform(28, 45))
		click = band(rng.standard_normal(ln), 2000, 8000) * np.exp(-t * 400) * 0.3
		sig = convolve(plink + click, reverb_ir(0.6, 0.15, 300, 6000) * 0.5)
		save(f"drip_{i + 1}", fade(normalise(sig, 0.7)))


def distant_clangs():
	"""Metal on metal far off in the hive: inharmonic partials in a big room."""
	for i in range(3):
		sec = 0.8
		ln = int(sec * RATE)
		t = np.arange(ln) / RATE
		base = rng.uniform(140, 320)
		sig = np.zeros(ln)
		for ratio in (1.0, 2.76, 5.4, 8.93, 13.34):
			sig += np.sin(2 * np.pi * base * ratio * t + rng.uniform(0, 6)) * np.exp(-t * (3 + ratio * 1.5)) / ratio ** 0.5
		sig += band(rng.standard_normal(ln), 400, 3000) * np.exp(-t * 80) * 0.5
		sig = band(np.pad(sig, (0, RATE)), 80, 2200, 2.0)
		sig = wet_dry(sig, reverb_ir(4.0, 1.4, 80, 2500), 0.5, 0.15)
		save(f"distant_clang_{i + 1}", fade(normalise(sig, 0.7), 0.001, 0.5))


def distant_boom():
	sec = 1.5
	ln = int(sec * RATE)
	t = np.arange(ln) / RATE
	sig = band(rng.standard_normal(ln), 25, 220, 3.0) * np.exp(-t * 5)
	sig += np.sin(2 * np.pi * 42 * t) * np.exp(-t * 4) * 0.5
	sig = convolve(np.pad(sig, (0, RATE)), reverb_ir(5.0, 1.6, 30, 900))
	save("distant_boom", fade(normalise(sig, 0.8), 0.002, 1.0))


def distant_siren():
	sec = 9.0
	ln = int(sec * RATE)
	t = np.arange(ln) / RATE
	freq = 620 + 260 * (0.5 - 0.5 * np.cos(2 * np.pi * t / 2.2))
	phase = 2 * np.pi * np.cumsum(freq) / RATE
	sig = np.tanh(2.5 * np.sin(phase))
	env = np.minimum(1, t / 2.0) * np.minimum(1, (sec - t) / 2.5)
	sig = band(sig * env, 300, 1600, 2.0)
	sig = wet_dry(sig, reverb_ir(4.0, 1.5, 200, 1800), 0.7, 0.1)
	save("distant_siren", fade(normalise(sig, 0.6), 0.01, 1.0))


def pa_chime():
	"""Three-note public address chime, as if from a speaker floors away."""
	notes = [659.3, 523.3, 392.0]
	parts = []
	for f in notes:
		ln = int(0.7 * RATE)
		t = np.arange(ln) / RATE
		tone = (np.sin(2 * np.pi * f * t) + 0.3 * np.sin(2 * np.pi * 2 * f * t) + 0.1 * np.sin(2 * np.pi * 3 * f * t)) * np.exp(-t * 3.5)
		parts.append(tone)
	sig = np.concatenate(parts)
	sig = np.tanh(band(sig, 500, 3000, 3.0) * 3.0)  # cheap, overdriven tannoy
	sig = wet_dry(sig, reverb_ir(3.0, 1.1, 300, 2500), 0.6, 0.2)
	save("pa_chime", fade(normalise(sig, 0.6), 0.005, 0.8))


if __name__ == "__main__":
	megablock_drone()
	machinery_hum()
	fluorescent_buzz()
	steam_hiss()
	distant_crowd()
	drips()
	distant_clangs()
	distant_boom()
	distant_siren()
	pa_chime()
