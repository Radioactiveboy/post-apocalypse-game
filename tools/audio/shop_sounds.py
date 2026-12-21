"""Renders the shop and vendor machine sounds to short Ogg Vorbis files.

    python3 tools/audio/shop_sounds.py assets/audio/ui

kin_clink: brass chits dropped on a steel tray. vend_whirr: the coil motor.
vend_thunk: an item landing in the flap (and a thump on the cabinet).
card_denied: the low two-tone buzz of a reader or a machine saying no.
Needs numpy and ffmpeg.
"""

import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import numpy as np

SR = 44100
RNG = np.random.default_rng(7)


def write(path: Path, x: np.ndarray) -> None:
	x = x / np.max(np.abs(x)) * 0.8
	pcm = (x * 32767).astype(np.int16)
	with tempfile.NamedTemporaryFile(suffix=".wav") as tmp:
		with wave.open(tmp.name, "wb") as w:
			w.setnchannels(1)
			w.setsampwidth(2)
			w.setframerate(SR)
			w.writeframes(pcm.tobytes())
		subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp.name,
			"-c:a", "libvorbis", "-q:a", "6", str(path)], check=True)


def t_of(length: float) -> np.ndarray:
	return np.arange(int(length * SR)) / SR


def lowpass(x: np.ndarray, a: float) -> np.ndarray:
	"""One-pole low pass; a near 1 is darker."""
	y = np.empty_like(x)
	acc = 0.0
	for i, v in enumerate(x):
		acc = acc * a + v * (1.0 - a)
		y[i] = acc
	return y


def ping(freqs, length: float, decay: float) -> np.ndarray:
	"""An inharmonic metal ping: a few partials, each decaying."""
	t = t_of(length)
	out = np.zeros_like(t)
	for k, f in enumerate(freqs):
		out += np.sin(2 * np.pi * f * t + RNG.uniform(0, 6)) * np.exp(-t / (decay / (1 + k * 0.6))) / (1 + k * 0.5)
	return out * np.minimum(t / 0.0008, 1.0)


def place(out: np.ndarray, sound: np.ndarray, at: float, gain: float = 1.0) -> None:
	i = int(at * SR)
	n = min(len(sound), len(out) - i)
	out[i:i + n] += sound[:n] * gain


def kin_clink() -> np.ndarray:
	out = np.zeros(int(0.7 * SR))
	at = 0.0
	for k in range(5):
		base = RNG.uniform(2600, 3600)
		chit = ping([base, base * 1.53, base * 2.31, base * 3.07], 0.35, 0.09)
		click = RNG.normal(0, 1, int(0.004 * SR)) * np.linspace(1, 0, int(0.004 * SR))
		place(out, chit, at, 1.0 - k * 0.12)
		place(out, click, at, 0.6)
		at += RNG.uniform(0.03, 0.09)
	# The tray they land on.
	place(out, ping([620, 1010, 1630], 0.5, 0.12), 0.0, 0.35)
	return out


def vend_whirr() -> np.ndarray:
	t = t_of(1.1)
	motor = 0.6 * np.sign(np.sin(2 * np.pi * 92 * t)) + 0.4 * np.sin(2 * np.pi * 184 * t)
	motor = lowpass(motor, 0.85)
	wobble = 0.75 + 0.25 * np.sin(2 * np.pi * 5.5 * t)
	ticks = np.zeros_like(t)
	for k in range(9):
		place(ticks, RNG.normal(0, 1, 200) * np.linspace(1, 0, 200), 0.08 + k * 0.11, 0.5)
	env = np.minimum(t / 0.05, 1.0) * np.minimum((t[-1] - t) / 0.08, 1.0)
	return (motor * wobble + ticks) * env


def vend_thunk() -> np.ndarray:
	t = t_of(0.45)
	body = np.sin(2 * np.pi * (70 + 60 * np.exp(-t / 0.03)) * t) * np.exp(-t / 0.09)
	knock = lowpass(RNG.normal(0, 1, len(t)), 0.7) * np.exp(-t / 0.02)
	rattle = ping([410, 690, 1170], 0.45, 0.08) * 0.25
	return body + knock * 0.8 + rattle


def card_denied() -> np.ndarray:
	out = np.zeros(int(0.45 * SR))
	for k, f in enumerate([220.0, 165.0]):
		t = t_of(0.17)
		tone = np.sign(np.sin(2 * np.pi * f * t)) * 0.6 + np.sin(2 * np.pi * f * 3 * t) * 0.2
		tone = lowpass(tone, 0.6) * np.minimum(t / 0.004, 1.0) * np.minimum((t[-1] - t) / 0.01, 1.0)
		place(out, tone, k * 0.2)
	return out


def main() -> None:
	out = Path(sys.argv[1])
	out.mkdir(parents=True, exist_ok=True)
	write(out / "kin_clink.ogg", kin_clink())
	write(out / "vend_whirr.ogg", vend_whirr())
	write(out / "vend_thunk.ogg", vend_thunk())
	write(out / "card_denied.ogg", card_denied())


if __name__ == "__main__":
	main()
