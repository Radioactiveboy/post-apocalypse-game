"""Renders the Quest Complete sound (QuestComplete): a rush of air, the brass
seal stamped down hard, then the quest sting's shift-horn brass opening out
into a full A major chord with struck metal ringing over it.

    python3 tools/audio/quest_complete.py assets/audio/ui/quest_complete.ogg
"""

import subprocess
import sys
import tempfile
import wave

import numpy as np

from quest_sting import SR, brass

LENGTH = 5.4
# When the seal lands: QuestComplete.STAMP.
STAMP = 0.42


def struck(t: np.ndarray, start: float, partials: list) -> np.ndarray:
	tt = np.clip(t - start, 0.0, None)
	ring = sum(amp * np.sin(2 * np.pi * freq * tt) * np.exp(-tt / decay) for freq, amp, decay in partials)
	return ring * (1.0 - np.exp(-tt / 0.002)) * (t >= start)


def main() -> None:
	rng = np.random.default_rng(15)
	t = np.arange(int(SR * LENGTH)) / SR
	# Air pushed ahead of the seal: noise that brightens until it lands.
	noise = rng.standard_normal(t.size)
	smooth = np.convolve(noise, np.ones(24) / 24, "same")
	x = 0.5 * smooth * np.clip(t / STAMP, 0.0, 1.0) ** 3 * (t < STAMP)
	# The stamp: a thud, a crack and the plate it's struck on.
	tt = np.clip(t - STAMP, 0.0, None)
	on = t >= STAMP
	x += 1.3 * np.sin(2 * np.pi * (48.0 * tt + 2.4 * (1.0 - np.exp(-tt / 0.045)))) * np.exp(-tt / 0.2) * on
	x += 0.5 * noise * np.exp(-tt / 0.012) * on
	x += struck(t, STAMP, [(523, 0.16, 0.5), (1187, 0.13, 0.35), (1960, 0.1, 0.22), (3120, 0.07, 0.12)])
	# Brass: the sting's open fifth, then the third and the octave that
	# resolve it.
	for freq, amp, start in [(110.0, 0.42, 0.0), (164.8, 0.3, 0.0), (220.0, 0.24, 0.12), (277.2, 0.24, 0.3), (329.6, 0.2, 0.48), (440.0, 0.16, 0.66)]:
		x += brass(t, freq, amp, STAMP + 0.05 + start)
	# Struck bars, one for each thing you've won.
	for i, freq in enumerate([880.0, 1108.7, 1318.5, 1760.0]):
		x += struck(t, 1.3 + i * 0.17, [(freq, 0.13, 1.3), (freq * 2.76, 0.045, 0.5), (freq * 5.4, 0.02, 0.2)])
	for delay, gain in [(0.031, 0.32), (0.047, 0.28), (0.071, 0.24), (0.113, 0.2), (0.19, 0.14)]:
		n = int(SR * delay)
		echo = np.zeros_like(x)
		echo[n:] = x[:-n] * gain
		x += echo
	x = np.tanh(x * 0.9)
	tail = int(SR * 0.9)
	x[-tail:] *= np.linspace(1.0, 0.0, tail)
	x = x / np.max(np.abs(x)) * 0.85
	stereo = np.stack([x, np.concatenate([np.zeros(int(SR * 0.011)), x])[:x.size]], 1)
	with tempfile.NamedTemporaryFile(suffix=".wav") as tmp:
		with wave.open(tmp.name, "wb") as w:
			w.setnchannels(2)
			w.setsampwidth(2)
			w.setframerate(SR)
			w.writeframes((stereo * 32767).astype(np.int16).tobytes())
		subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp.name,
			"-c:a", "libvorbis", "-q:a", "5", sys.argv[1]], check=True)


if __name__ == "__main__":
	main()
