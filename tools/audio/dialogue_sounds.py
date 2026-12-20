"""Renders the conversation window's sounds to short Ogg Vorbis files.

Soft and glassy, to sit under the voices rather than over them:
    dialogue_open.ogg   a rising two-note chime with a breath of air
    dialogue_close.ogg  the same falling, darker
    dialogue_move.ogg   a tiny muted tick, for moving between replies
    dialogue_pick.ogg   a warm two-note confirm

    pip install numpy scipy
    python3 tools/audio/dialogue_sounds.py assets/audio/ui
"""

import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import numpy as np
from scipy import signal

sys.path.insert(0, str(Path(__file__).resolve().parent))
from menu_music import SR, hz, seconds, static_filter  # noqa: E402

RNG = np.random.default_rng(5)


def bell(note: float, length: float, bright: float, decay: float) -> np.ndarray:
	n = int(length * SR)
	t = seconds(n)
	f = hz(note)
	index = bright * np.exp(-t / 0.05)
	x = np.sin(2 * np.pi * f * t + index * np.sin(2 * np.pi * f * 2.0 * t))
	return x * np.exp(-t / decay) * np.minimum(t / 0.002, 1.0)


def air(length: float, low: float, high: float, rising: bool) -> np.ndarray:
	n = int(length * SR)
	t = seconds(n)
	shape = np.sin(np.pi * t / length) ** 2
	x = static_filter(RNG.standard_normal(n), "band", [low, high])
	return x * shape * (t / length if rising else 1.0 - t / length)


def at(x: np.ndarray, start: float, total: float) -> np.ndarray:
	out = np.zeros(int(total * SR))
	i = int(start * SR)
	out[i: i + len(x)] += x[: len(out) - i]
	return out


def room(x: np.ndarray) -> np.ndarray:
	n = int(0.5 * SR)
	ir = RNG.standard_normal(n) * np.exp(-seconds(n) / 0.09)
	ir = static_filter(ir, "low", 4000)
	wet = signal.oaconvolve(x, ir)[: len(x)]
	return x + wet / np.max(np.abs(wet)) * np.max(np.abs(x)) * 0.25


def write(path: Path, x: np.ndarray, peak: float = 0.8) -> None:
	pcm = (x / np.max(np.abs(x)) * peak * 32767).astype(np.int16)
	with tempfile.NamedTemporaryFile(suffix=".wav") as tmp:
		with wave.open(tmp.name, "wb") as w:
			w.setnchannels(1)
			w.setsampwidth(2)
			w.setframerate(SR)
			w.writeframes(pcm.tobytes())
		subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp.name,
			"-c:a", "libvorbis", "-q:a", "6", str(path)], check=True)


def main() -> None:
	out = Path(sys.argv[1])
	out.mkdir(parents=True, exist_ok=True)
	total = 0.6
	opening = at(bell(74, 0.5, 1.2, 0.12), 0.0, total) + at(bell(81, 0.5, 1.0, 0.16), 0.07, total) * 0.8
	opening += at(air(0.22, 1500, 6000, True), 0.0, total) * 0.12
	write(out / "dialogue_open.ogg", room(opening) * np.linspace(1, 0, len(opening)) ** 0.3, peak=0.6)

	closing = at(bell(81, 0.5, 0.8, 0.1), 0.0, total) * 0.8 + at(bell(74, 0.5, 0.6, 0.14), 0.07, total)
	closing += at(air(0.2, 800, 4000, False), 0.0, total) * 0.1
	closing = static_filter(closing, "low", 3500)
	write(out / "dialogue_close.ogg", room(closing) * np.linspace(1, 0, len(closing)) ** 0.3, peak=0.55)

	tick_len = 0.08
	tick = bell(86, tick_len, 0.4, 0.008)
	click = air(0.012, 3000, 9000, False)
	tick[: len(click)] += click * 0.15
	write(out / "dialogue_move.ogg", static_filter(tick, "low", 6000), peak=0.35)

	pick = at(bell(69, 0.45, 1.4, 0.09), 0.0, 0.45) + at(bell(74, 0.45, 1.0, 0.13), 0.045, 0.45) * 0.9
	write(out / "dialogue_pick.ogg", room(pick) * np.linspace(1, 0, len(pick)) ** 0.3, peak=0.6)


if __name__ == "__main__":
	main()
