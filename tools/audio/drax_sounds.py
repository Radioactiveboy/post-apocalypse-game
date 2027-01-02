"""Makes the Drax Assayer's sounds out of the SMG's, which are recordings
(gun_combat_sounds.py): the same action heard through a fat six-sided can. The
crack comes off the top, something flat and heavy goes underneath, and gas is
let go after every round. Loading it is the SMG's loading with a seal broken
and a seal made.

    pip install numpy scipy
    python3 tools/audio/drax_sounds.py      (writes assets/audio/combat/)
"""
import subprocess
from pathlib import Path

import numpy as np
from scipy import signal

SR = 44100
DIR = Path(__file__).resolve().parents[2] / "assets/audio/combat"
RNG = np.random.default_rng(77)


def read(name):
	raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(DIR / (name + ".ogg")), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], check=True, capture_output=True).stdout
	return np.frombuffer(raw, np.float32).astype(np.float64)


def write(name, x, peak):
	x = np.tanh(x / np.abs(x).max() * 1.4)
	x *= peak / np.abs(x).max()
	n = int(0.02 * SR)
	x[-n:] *= np.linspace(1, 0, n)
	subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", str(DIR / (name + ".ogg"))],
		input=x.astype(np.float32).tobytes(), check=True)
	print(name, "%.2f s" % (len(x) / SR))


def sieve(x, hz, kind, order=2):
	return signal.sosfilt(signal.butter(order, hz, kind, fs=SR, output="sos"), x)


def slower(x, times):
	return np.interp(np.arange(0, len(x) - 1, times), np.arange(len(x)), x)


def hiss(seconds, low, high, rise=0.004):
	"""Gas let out through a small hole, its note falling as it goes."""
	t = np.arange(int(seconds * SR)) / SR
	noise = RNG.standard_normal(len(t))
	bright = sieve(noise, [low * 1.6, high], "bandpass") * np.exp(-t / (seconds * 0.16))
	dull = sieve(noise, [low, high * 0.6], "bandpass") * np.exp(-t / (seconds * 0.3))
	return (bright + 0.7 * dull) * np.minimum(t / rise, 1)


def add(x, y, late, gain):
	at = int(late * SR)
	out = np.zeros(max(len(x), at + len(y)))
	out[:len(x)] += x
	out[at:at + len(y)] += y * gain
	return out


def takes(name):
	return sorted(p.stem for p in DIR.glob(name + "_*.ogg"))


def main():
	for i, take in enumerate(takes("shot_smg"), 1):
		x = read(take)
		x = slower(x / np.abs(x).max(), 0.86)
		t = np.arange(len(x)) / SR
		# The can: nearly nothing over 3 kHz, and it's over sooner.
		body = sieve(x, 2600, "lowpass") * np.exp(-t / 0.16)
		slap = sieve(x, [900, 1900], "bandpass") * np.exp(-t / 0.03)
		t = np.arange(int(0.22 * SR)) / SR
		thump = np.sin(2 * np.pi * np.cumsum(58 + 60 * np.exp(-t / 0.02)) / SR) * np.exp(-t / 0.055) * np.minimum(t / 0.001, 1)
		x = add(body + 0.8 * slap, thump, 0.0, 0.8)
		x = add(x, hiss(0.34, 2600, 9000), 0.035, 0.1 * RNG.uniform(0.85, 1.15))
		write("shot_drax_%d" % i, x[:int(0.75 * SR)], 0.8)
	for ours, theirs, at, gain in [("drax_out", "smg_out", 0.03, 0.22), ("drax_in", "smg_in", 0.0, 0.05), ("drax_bolt", "smg_bolt", 0.12, 0.12)]:
		for i, take in enumerate(takes(theirs), 1):
			x = read(take)
			peak = np.abs(x).max()
			x = sieve(slower(x / peak, 0.9), 6000, "lowpass")
			write("%s_%d" % (ours, i), add(x, hiss(0.4, 2000, 8000, 0.01), at, gain), min(peak, 0.8))


if __name__ == "__main__":
	main()
