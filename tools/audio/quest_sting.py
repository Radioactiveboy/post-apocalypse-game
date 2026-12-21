"""Renders the quest banner's sting (QuestTracker): a low brass swell on A
and E with a struck-metal ring over it and a thud under it, like a shift
horn heard down a stairwell.

    python3 tools/audio/quest_sting.py assets/audio/ui/quest_update.ogg
"""

import subprocess
import sys
import tempfile
import wave

import numpy as np

SR = 44100
LENGTH = 3.2


def brass(t: np.ndarray, freq: float, amp: float, start: float = 0.0) -> np.ndarray:
	tt = np.clip(t - start, 0.0, None)
	env = (1.0 - np.exp(-tt / 0.08)) * np.exp(-tt / 1.1) * (t >= start)
	tone = sum(np.sin(2 * np.pi * freq * k * tt + 0.3 * k) / k ** 1.3 for k in range(1, 9))
	vibrato = 1.0 + 0.004 * np.sin(2 * np.pi * 5.0 * tt)
	return amp * env * tone * vibrato


def main() -> None:
	t = np.arange(int(SR * LENGTH)) / SR
	x = brass(t, 110.0, 0.5) + brass(t, 164.8, 0.32) + brass(t, 220.0, 0.2, 0.02)
	# Struck metal: a few inharmonic partials, each dying faster than the last.
	for freq, amp, decay in [(660, 0.10, 1.8), (1047, 0.06, 1.2), (1520, 0.04, 0.8), (2210, 0.025, 0.5)]:
		x += amp * np.sin(2 * np.pi * freq * t) * np.exp(-t / decay) * (1.0 - np.exp(-t / 0.004))
	x += 0.6 * np.sin(2 * np.pi * (55.0 + 30.0 * np.exp(-t / 0.05)) * t) * np.exp(-t / 0.25)
	# A few early echoes, for the concrete.
	for delay, gain in [(0.031, 0.35), (0.047, 0.3), (0.071, 0.25), (0.113, 0.2)]:
		n = int(SR * delay)
		echo = np.zeros_like(x)
		echo[n:] = x[:-n] * gain
		x += echo
	tail = int(SR * 0.4)
	x[-tail:] *= np.linspace(1.0, 0.0, tail)
	x = x / np.max(np.abs(x)) * 0.8
	stereo = np.stack([x, np.roll(x, int(SR * 0.012))], 1)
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
