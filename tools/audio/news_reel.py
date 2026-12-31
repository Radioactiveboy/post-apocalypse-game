#!/usr/bin/env python3
"""Reads the Administration's newsreel aloud (scripts/news/news_bulletins.gd)
and writes assets/audio/news/reel/<id>.ogg, a clip an item, and
scripts/news/news_timing.gd: when each sentence starts in it, and how wide the
presenter's mouth is.

Spoken by Nakamura Daiki, a voice designed for this at ElevenLabs
(https://elevenlabs.io, "Nakamura Daiki - Zone Broadcaster" in the project
owner's account, model eleven_v4). The recordings it's made from aren't in
here. Each is a few items in one go, an .mp3 named after them in order, like
opening+hello+closing+thief.mp3, from a prompt like this, with "Zone Eye
Twenty-Two" so that the I is said as a letter:

    [serious] Good day, Zone Eye Twenty-Two. This is your Administration. ...

    [long pause] I am your Zone's designated broadcaster, ...

They're left alone apart from what a studio and a television would do to them,
and longer stops between sentences. The opening has the Administration's
fanfare in front of it.

    pip install numpy scipy piper-tts        # and ffmpeg
    python3 tools/audio/news_reel.py takes                  # the folder they're in
    python3 tools/audio/news_reel.py takes out=/tmp/try     # to try some

With only some of the items in the folder, only those are changed.
"""

import json
import re
import subprocess
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
from pa_announcements import SR, bandpass, lowpass, normalise, place, write  # noqa: E402
from scipy import signal  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets/audio/news/reel"
TIMING = ROOT / "scripts/news/news_timing.gd"
## How long a stop is between sentences, in seconds. They're jokes: they need it.
STOP = 0.62
FANFARE = 2.9
## Mouths a second in the timing.
MOUTHS = 12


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


def gaps(x: np.ndarray, count: int, shares: list[float]) -> list[tuple[int, int]]:
	"""The `count` silences between sentences: near where the words say they'd be, longest first."""
	step = SR // 100
	loud = np.array([np.sqrt(np.mean(x[i:i + step] ** 2)) for i in range(0, len(x) - step, step)])
	quiet = loud < 0.02 * loud.max()
	runs, start = [], None
	for i, q in enumerate(list(quiet) + [False]):
		if q and start is None:
			start = i
		elif not q and start is not None:
			if start > 0 and i < len(quiet) and i - start >= 6:
				runs.append((start * step, i * step))
			start = None
	found = []
	for share in shares[:count]:
		best = max(runs, key=lambda r: (r[1] - r[0]) / SR - 1.6 * abs((r[0] + r[1]) / 2 / len(x) - share), default=None)
		if best is None:
			raise SystemExit("no gap between sentences")
		found.append(best)
		runs = [r for r in runs if r[0] > best[0]]
	return found


def take(path: Path, texts: list[str]) -> list[np.ndarray]:
	"""A recording, cut into its items at the long pauses."""
	raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout
	x = np.frombuffer(raw, np.float32).astype(float)
	total = sum(map(len, texts))
	cuts = [(a + b) // 2 for a, b in gaps(x, len(texts) - 1, [sum(map(len, texts[:i + 1])) / total for i in range(len(texts) - 1)])]
	return [x[a:b] for a, b in zip([0] + cuts, cuts + [len(x)])]


def phrase(x: np.ndarray, sentences: list[str]) -> tuple[np.ndarray, list[float]]:
	"""Trims it and makes the stops STOP long. Also when each sentence starts."""
	loud = np.flatnonzero(np.abs(x) > 0.01 * np.max(np.abs(x)))
	x = x[max(0, loud[0] - SR // 50):loud[-1] + SR // 8]
	total = sum(map(len, sentences))
	shares = [sum(map(len, sentences[:i + 1])) / total for i in range(len(sentences) - 1)]
	parts, starts, last, at = [], [0.0], 0, 0
	for a, b in gaps(x, len(sentences) - 1, shares):
		cut = (a + b) // 2
		stop = np.zeros(max(0, int(STOP * SR) - (b - a)))
		parts += [x[last:cut], stop]
		at += cut - last + len(stop)
		starts.append((at + b - cut) / SR)
		last = cut
	return np.concatenate(parts + [x[last:]]), starts


def studio(x: np.ndarray) -> np.ndarray:
	"""A close microphone and a compressor, in a small room with a carpet."""
	x = normalise(bandpass(x, 85.0, 11000.0), 1.0)
	env = np.sqrt(np.maximum(signal.sosfiltfilt(signal.butter(1, 9.0, "lowpass", fs=SR, output="sos"), x ** 2), 1e-7))
	x = normalise(x * np.minimum(1.0, (0.16 / env) ** 0.45), 1.0)
	rng = np.random.default_rng(22)
	n = int(0.22 * SR)
	room = rng.standard_normal(n) * np.exp(-np.arange(n) / SR / 0.045)
	wet = lowpass(signal.fftconvolve(x, room)[:len(x)], 4200.0)
	return x + 0.09 * normalise(wet, 1.0)


def television(x: np.ndarray) -> np.ndarray:
	"""A decent-sized set: a little thin and a little warm, and no worse."""
	x = np.tanh(normalise(bandpass(x, 140.0, 8500.0), 1.0) * 1.1)
	return np.concatenate([x, np.zeros(int(0.25 * SR))])


def mouths(x: np.ndarray) -> str:
	"""0 shut to 3 wide, MOUTHS times a second."""
	step = SR / MOUTHS
	loud = np.array([np.sqrt(np.mean(x[int(i * step):int((i + 1) * step)] ** 2)) for i in range(int(len(x) / step))])
	loud = loud / np.percentile(loud, 92)
	return "".join(str(int(np.digitize(v, [0.12, 0.42, 0.82]))) for v in loud)


def main() -> None:
	folder = Path(sys.argv[1])
	out = Path(next((arg[4:] for arg in sys.argv[2:] if arg.startswith("out=")), OUT))
	out.mkdir(parents=True, exist_ok=True)
	said = items()
	timing = {}
	for path in sorted(folder.glob("*.mp3")):
		names = path.stem.split("+")
		for name, dry in zip(names, take(path, [said[n] for n in names])):
			speech, starts = phrase(dry, re.split(r"(?<=[.?!]) ", said[name]))
			speech = studio(speech)
			if name == "opening":
				speech = np.concatenate([fanfare()[: int(FANFARE * SR)] * 0.5, normalise(speech, 1.0)])
				starts = [s + FANFARE for s in starts]
			moves = mouths(speech)
			if name == "opening":
				moves = "0" * int(FANFARE * MOUTHS) + moves[int(FANFARE * MOUTHS):]
			timing[name] = ([round(s, 2) for s in starts], moves)
			write(out / f"{name}.ogg", television(speech), 0.8)
			print(name, round(len(speech) / SR, 1), timing[name][0])
	if out != OUT:
		return
	was = {n: (json.loads(s), m) for n, s, m in re.findall(r'"(\w+)": \{"starts": (\[.*?\]), "mouth": "(\d*)"', TIMING.read_text(encoding="utf-8"))} if TIMING.exists() else {}
	timing = {n: timing.get(n) or was[n] for n in said}
	rows = "".join(f'\t"{n}": {{"starts": {s}, "mouth": "{m}"}},\n' for n, (s, m) in timing.items())
	TIMING.write_text(f"""class_name NewsTiming
extends RefCounted
## Written by tools/audio/news_reel.py: don't edit it. When each sentence of a
## newsreel item starts, in seconds, and how wide the presenter's mouth is
## (0 to 3), RATE times a second.

const RATE := {MOUTHS}.0
const CLIPS := {{
{rows}}}
""", encoding="utf-8")


if __name__ == "__main__":
	main()
