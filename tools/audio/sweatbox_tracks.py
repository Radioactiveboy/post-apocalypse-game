"""Gets the Sweatbox's techno (SweatboxSound) ready for the game, from the
tracks as downloaded off the Free Music Archive.

All four are CC0 1.0 (public domain): no credit needed, and they can go in the
game and this repository. Each page said so on 31 December 2026.

    sweatbox_sueur.ogg      "Sueur", Monplaisir, industrial, 140
        freemusicarchive.org/music/Monplaisir/_1932/Monplaisir_-__-_03_Sueur/
    sweatbox_drown.ogg      "Drown in noise", Dancefloor is Lava, techno, 140
        freemusicarchive.org/music/Dancefloor_is_Lava/La_Boum_2020/Dancefloor_is_Lava_-_La_Boum_2020_-_04_Drown_in_noise/
    sweatbox_tinnitus.ogg   "Tinnitus Dance", Dancefloor is Lava, techno, 160
        freemusicarchive.org/music/Dancefloor_is_Lava/La_Boum_2020/Dancefloor_is_Lava_-_La_Boum_2020_-_03_Tinnitus_Dance/
    sweatbox_try.ogg        "Techno Try", Twelvety9, 145
        freemusicarchive.org/music/twelvety9/single/techno-try/

Levels them to match, cuts Techno Try's quiet start and end, and mixes them
down to mono, since they come out of a wall of speakers. Each comes with a
<name>_wall.ogg: the same thing as heard through a concrete wall, all thump.
(Made here, not with a bus effect, which the web build can't do.)

    pip install numpy scipy
    python3 tools/audio/sweatbox_tracks.py <folder of mp3s> assets/audio/music

with the mp3s named sueur.mp3, drown.mp3, tinnitus.mp3 and try.mp3. Needs
ffmpeg with libvorbis.
"""

import re
import subprocess
import sys
from pathlib import Path

import numpy as np
from scipy import signal
from scipy.ndimage import maximum_filter1d

SR = 44100
LOUDNESS = -8.0
WALL_LOUDNESS = -8.0
# name: (beats a minute, first bar, last bar or None for the end). The first
# beat of each file is at 0, and so is the first beat of what's cut from it.
TRACKS = {
	"sueur": (140.0, 0, None),
	"drown": (140.0, 0, None),
	"tinnitus": (160.0, 0, None),
	"try": (145.0, 16, 120),
}


def read(path: Path) -> np.ndarray:
	raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
		check=True, capture_output=True).stdout
	return np.frombuffer(raw, np.float32).astype(np.float64)


def loudness(x: np.ndarray) -> float:
	log = subprocess.run(["ffmpeg", "-hide_banner", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-af", "ebur128", "-f", "null", "-"],
		check=True, capture_output=True, input=x.astype(np.float32).tobytes()).stderr.decode()
	return float(re.findall(r"I:\s+(\S+) LUFS", log)[-1])


def write(path: Path, x: np.ndarray, target: float, quality: int) -> None:
	for _ in range(2):
		# (Twice, since the limiter takes some of it off again.)
		x = limit(x * 10 ** ((target - loudness(x)) / 20.0))
	subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", str(quality), str(path)],
		check=True, input=x.astype(np.float32).tobytes())
	print("%s  %.3f s, %.1f LUFS, %d kB" % (path.name, len(x) / SR, loudness(x), path.stat().st_size // 1024))


def limit(x: np.ndarray, ceiling: float = 0.89) -> np.ndarray:
	reach = int(0.004 * SR)
	peak = np.maximum(ceiling, maximum_filter1d(np.abs(x), reach * 2 + 1))
	gain = ceiling / peak
	window = np.hanning(reach)
	return np.clip(x * signal.fftconvolve(np.pad(gain, reach, mode="edge"), window / window.sum(), "same")[reach:-reach], -ceiling, ceiling)


def through_a_wall(x: np.ndarray) -> np.ndarray:
	for cutoff in (150.0, 260.0):
		x = signal.sosfilt(signal.butter(2, cutoff, fs=SR, output="sos"), x)
	return np.tanh(x / np.max(np.abs(x)) * 1.2)


if __name__ == "__main__":
	source, out = Path(sys.argv[1]), Path(sys.argv[2])
	for name, (bpm, first, last) in TRACKS.items():
		bar = 4 * 60.0 / bpm * SR
		track = read(source / (name + ".mp3"))
		track = track[round(first * bar):round(last * bar) if last else None].copy()
		loud = np.nonzero(np.abs(track) > 0.003)[0][-1] + 1
		track = track[:loud]
		for edge, length in ((slice(None), 0.004), (slice(None, None, -1), 0.6)):
			n = int(length * SR)
			track[edge][:n] *= np.linspace(0.0, 1.0, n)
		write(out / ("sweatbox_%s.ogg" % name), track, LOUDNESS, 4)
		write(out / ("sweatbox_%s_wall.ogg" % name), through_a_wall(track), WALL_LOUDNESS, 0)
