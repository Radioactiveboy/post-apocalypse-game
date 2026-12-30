#!/usr/bin/env python3
"""Reads the Administration's newsreel aloud (scripts/news/news_bulletins.gd)
and writes assets/audio/news/reel/<id>.ogg, a clip an item.

Spoken by the same offline voice model as the PA (see pa_announcements.py for
where to get it), a calm, level reader, through a small television's speaker.
The opening has the Administration's fanfare in front of it.

    pip install numpy scipy piper-tts
    python3 tools/audio/news_reel.py en-us-libritts-high.onnx          # or with ids after it, for only those
"""

import re
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
from pa_announcements import SR, PiperVoice, SynthesisConfig, bandpass, level, lowpass, normalise, place, vocode, write  # noqa: E402
from scipy import signal  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/audio/news/reel"
READER = {"speaker": 480, "carrier": 106.0}


def items() -> dict[str, str]:
	text = (ROOT / "scripts/news/news_bulletins.gd").read_text(encoding="utf-8")
	found = {}
	for line in text.splitlines():
		say = re.search(r'"say": "((?:[^"\\]|\\.)*)"', line)
		name = re.search(r'"id": "(\w+)"', line) or re.match(r'\t"(\w+)": \{', line)
		if say and name:
			found[name[1]] = say[1].replace('\\"', '"')
	return found


def fanfare() -> np.ndarray:
	"""Brass, or a machine's idea of it: four chords up, the last one held."""
	out = np.zeros(int(3.4 * SR))
	for start, length, notes in [(0.0, 0.3, (196.0, 246.9, 293.7)), (0.32, 0.3, (220.0, 277.2, 329.6)), (0.64, 0.3, (246.9, 311.1, 370.0)), (0.96, 1.9, (293.7, 370.0, 440.0, 587.3))]:
		t = np.arange(int(length * SR)) / SR
		chord = sum(2 * ((f * d * t) % 1) - 1 for f in notes for d in (1.0, 1.004)) / len(notes)
		env = np.minimum(1, t / 0.03) * np.minimum(1, (length - t) / 0.12)
		place(out, lowpass(chord * env, 2600.0), start, 0.5)
	return out


def television(x: np.ndarray) -> np.ndarray:
	"""A three-inch speaker in a plastic box, with the set's hum under it."""
	x = np.tanh(normalise(bandpass(x, 190.0, 6500.0), 1.0) * 1.2)
	x = np.concatenate([x, np.zeros(int(0.25 * SR))])
	for delay, gain in ((0.011, 0.25), (0.019, 0.16), (0.031, 0.1)):
		late = np.zeros_like(x)
		place(late, x, delay, gain)
		x = x + late
	return x


def main() -> None:
	tts = PiperVoice.load(sys.argv[1])
	OUT.mkdir(parents=True, exist_ok=True)
	for name, text in items().items():
		if sys.argv[2:] and name not in sys.argv[2:]:
			continue
		config = SynthesisConfig(speaker_id=READER["speaker"], length_scale=1.12, noise_scale=0.45)
		dry = np.concatenate([c.audio_float_array for c in tts.synthesize(text, config)])
		dry = normalise(signal.resample_poly(dry, SR, tts.config.sample_rate), 1.0)
		speech = level(0.9 * dry + 0.14 * normalise(vocode(dry, READER["carrier"]), 1.0))
		if name == "opening":
			tune = fanfare()
			speech = np.concatenate([tune[: int(2.9 * SR)] * 0.55, normalise(speech, 1.0)])
		write(OUT / f"{name}.ogg", television(speech), 0.8)
		print(name, round(len(speech) / SR, 1))


if __name__ == "__main__":
	main()
