"""Renders the menu's hover and confirm blips to short Ogg Vorbis files.

    python3 tools/audio/ui_sounds.py assets/audio/ui
"""

import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import numpy as np

SR = 44100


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


def blip(freq: float, length: float, decay: float) -> np.ndarray:
	t = np.arange(int(length * SR)) / SR
	tone = np.sign(np.sin(2 * np.pi * freq * t)) * 0.3 + np.sin(2 * np.pi * freq * 2 * t) * 0.5
	return tone * np.exp(-t / decay) * np.minimum(t / 0.002, 1.0)


def main() -> None:
	out = Path(sys.argv[1])
	out.mkdir(parents=True, exist_ok=True)
	write(out / "hover.ogg", blip(1760.0, 0.06, 0.012))
	confirm = np.concatenate([blip(880.0, 0.07, 0.03), blip(1318.5, 0.25, 0.07)])
	write(out / "confirm.ogg", confirm)


if __name__ == "__main__":
	main()
