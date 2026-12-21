"""Renders the in-game music: layered loops that GameMusic mixes live.

Gentle, rainy-night synthwave, as a handful of songs (see SONGS) that GameMusic
plays in turn. Each song is three stems that all start on the same downbeat,
so any mix of them stays in time and in key ("hive" shown; the others are
<song>_bed.ogg and so on):

    hive_bed.ogg      16 bars. Warm pad and sub bass: always playing.
    hive_explore.ogg  64 bars. Exploring: glassy FM arpeggio, a soft beat,
                      electric piano and a slow, sad lead, in sections so it
                      doesn't wear thin. The bed loops four times under it.
    hive_combat.ogg   16 bars. Fighting: a drum and bass break at double time,
                      a growling reese bass, a fast arpeggio and stabs.

Plus two one-shot stingers per song, in its key: combat_start.ogg (a low hit
as a fight breaks out) and combat_end.ogg (a glassy chord when the fight is
won); songs other than hive prefix them with their name.

Each loop's reverb and delay tails are folded back onto its start, so the files
loop without a gap. A preview of exploring sliding into a fight and back can be
written too (see --preview).

    pip install numpy scipy
    python3 tools/audio/game_music.py assets/audio/music [--songs hive ash] [--preview out.ogg]

Needs ffmpeg with libvorbis. Everything is synthesised here, so the output has
no third-party samples or licences attached. Shares its synth voices with
menu_music.py.
"""

import argparse
import dataclasses
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import numpy as np
from scipy import signal

sys.path.insert(0, str(Path(__file__).resolve().parent))
from menu_music import (  # noqa: E402
	SR, adsr, hz, pingpong, reverb_ir, saw, saw_from_phase, seconds,
	square, static_filter, supersaw, sweep_lowpass,
)

BPM = 86.0
BEAT = 60.0 / BPM
SIXTEENTH = BEAT / 4.0
BAR = BEAT * 4.0
TAIL = 6.0
RNG = np.random.default_rng(86)

# Two bars per chord: (bass note, pad voicing for bar 1, pad voicing for bar 2).
# Dm9, Bbmaj7, Gm9, Asus4 -> A7, Dm9, Fmaj9, Bbmaj7#11, Asus4 -> A.
CHORDS = [
	(38, [50, 53, 57, 60, 64], None),
	(46, [50, 53, 57, 58, 62], None),
	(43, [50, 53, 55, 58, 62], [50, 53, 57, 58, 62]),
	(45, [50, 52, 55, 57, 62], [49, 52, 55, 57, 61]),
	(38, [50, 53, 57, 60, 64], None),
	(41, [48, 52, 55, 57, 60], None),
	(46, [50, 52, 53, 57, 62], None),
	(45, [50, 52, 57, 62, 64], [49, 52, 57, 61, 64]),
]


# Exploring melody, D minor, in (note, beats); 0 is a rest. Sixteen bars.
MELODY = [
	(69, 3), (72, 1), (74, 4),
	(72, 2), (70, 2), (69, 4),
	(67, 3), (69, 1), (70, 2), (74, 2),
	(73, 6), (0, 2),
	(69, 3), (72, 1), (77, 4),
	(76, 2), (72, 2), (74, 4),
	(70, 3), (69, 1), (67, 2), (65, 2),
	(64, 4), (69, 4),
]


@dataclasses.dataclass
class Song:
	"""One song's key, tempo and arrangement. All chord lists are eight chords of
	two bars (16 bars), and melodies are 64 beats."""
	name: str
	bpm: float
	tonic: int  # Low root (MIDI), for the bell and the stingers.
	arp_root: int  # Arpeggios spread up two octaves from here.
	chords: list
	melody: list
	seed: int
	beat: str = "lofi"  # Exploring beat: lofi, halftime or pulse.
	arp_order: tuple = (0, 2, 4, 3, 1, 3, 5, 2)  # Eighths, or sixteenths if 16 long.
	lead: str = "cs"  # cs (brassy synth), glass (bells) or epiano.
	combat_kicks: tuple = (0, 10)  # 16ths of each half bar of the break.
	combat_order: tuple = (0, 2, 4, 2, 5, 2, 4, 1, 0, 3, 5, 3, 4, 2, 1, 2)
	prefix: str = ""  # Before the stinger file names.


SONGS = {
	# Rainy-night synthwave, D minor: the original.
	"hive": Song("hive", 86.0, 38, 62, CHORDS, MELODY, 86),
	# Slower and lower, E minor: a half-time beat, heavy and patient.
	"undercroft": Song(
		"undercroft", 76.0, 40, 64,
		[
			(40, [50, 54, 55, 59, 62], None),  # Em9
			(36, [48, 52, 55, 59, 64], None),  # Cmaj7
			(45, [48, 52, 55, 57, 59], None),  # Am9
			(47, [52, 54, 57, 59, 64], [51, 54, 57, 59, 63]),  # B7sus4 -> B7
			(40, [50, 54, 55, 59, 62], None),  # Em9
			(43, [50, 54, 55, 59, 62], None),  # Gmaj7
			(36, [52, 54, 55, 59, 64], None),  # Cmaj7#11
			(47, [52, 54, 59, 64, 66], [51, 54, 59, 63, 66]),  # Bsus4 -> B
		],
		[
			(71, 4), (74, 2), (72, 2),
			(71, 6), (67, 2),
			(69, 3), (71, 1), (72, 4),
			(71, 2), (69, 2), (66, 4),
			(67, 3), (71, 1), (76, 4),
			(74, 2), (71, 2), (74, 4),
			(78, 4), (76, 2), (72, 2),
			(71, 4), (75, 2), (71, 2),
		],
		76, beat="halftime", arp_order=(0, 3, 1, 4, 2, 5, 3, 1),
		combat_kicks=(0, 3, 10), combat_order=(0, 3, 5, 3, 0, 2, 4, 2, 1, 3, 5, 4, 3, 2, 0, 1),
		prefix="undercroft_"),
	# Brighter and driving, F minor: four-on-the-floor and a bell melody.
	"neon": Song(
		"neon", 90.0, 41, 65,
		[
			(41, [53, 56, 60, 63, 67], None),  # Fm9
			(39, [51, 53, 58, 63, 65], [51, 55, 58, 63, 67]),  # Ebsus2 -> Eb
			(37, [49, 53, 56, 60, 65], None),  # Dbmaj7
			(39, [51, 53, 58, 63, 65], [51, 55, 58, 63, 67]),  # Ebsus2 -> Eb
			(41, [53, 56, 60, 63, 67], None),  # Fm9
			(44, [51, 56, 60, 63, 67], None),  # Abmaj7
			(46, [49, 53, 56, 58, 60], None),  # Bbm9
			(36, [53, 55, 60, 65, 67], [52, 55, 58, 60, 64]),  # Csus4 -> C7
		],
		[
			(72, 2), (75, 2), (77, 3), (75, 1),
			(70, 4), (72, 2), (75, 2),
			(77, 3), (75, 1), (72, 4),
			(70, 6), (0, 2),
			(72, 2), (75, 2), (80, 3), (79, 1),
			(79, 4), (75, 2), (72, 2),
			(73, 3), (72, 1), (70, 2), (68, 2),
			(67, 2), (70, 2), (76, 4),
		],
		90, beat="pulse", lead="glass",
		arp_order=(0, 2, 4, 2, 1, 3, 5, 3, 0, 2, 4, 6, 5, 3, 2, 1),
		combat_order=(0, 4, 2, 4, 1, 4, 3, 5, 0, 4, 2, 4, 5, 3, 2, 1),
		prefix="neon_"),
	# Wistful, G dorian: a lo-fi beat with the tune on electric piano.
	"ash": Song(
		"ash", 80.0, 43, 67,
		[
			(43, [53, 55, 57, 58, 62], None),  # Gm9
			(36, [52, 55, 58, 60, 62], None),  # C9
			(43, [53, 55, 57, 58, 62], None),  # Gm9
			(36, [52, 55, 58, 60, 62], None),  # C9
			(39, [51, 55, 58, 62, 67], None),  # Ebmaj7
			(41, [53, 57, 60, 62, 65], None),  # F6
			(38, [50, 53, 57, 60, 62], None),  # Dm7
			(38, [50, 55, 57, 62, 67], [50, 54, 57, 62, 66]),  # Dsus4 -> D
		],
		[
			(74, 3), (72, 1), (70, 2), (69, 2),
			(70, 3), (72, 1), (76, 4),
			(74, 3), (77, 1), (74, 2), (72, 2),
			(70, 6), (0, 2),
			(70, 2), (74, 2), (79, 4),
			(77, 3), (74, 1), (72, 4),
			(69, 3), (72, 1), (77, 2), (76, 2),
			(74, 4), (66, 2), (69, 2),
		],
		80, lead="epiano", arp_order=(0, 4, 2, 5, 1, 4, 3, 2), combat_kicks=(0, 6, 10),
		combat_order=(0, 2, 5, 2, 4, 2, 3, 1, 0, 2, 5, 2, 4, 3, 2, 1),
		prefix="ash_"),
}
SONG = SONGS["hive"]


def use(song: Song) -> None:
	"""Makes this the song every render below plays: its tempo, chords, tune
	and noise seed."""
	global SONG, BPM, BEAT, SIXTEENTH, BAR, CHORDS, MELODY, RNG
	SONG = song
	BPM = song.bpm
	BEAT = 60.0 / BPM
	SIXTEENTH = BEAT / 4.0
	BAR = BEAT * 4.0
	CHORDS = song.chords
	MELODY = song.melody
	RNG = np.random.default_rng(song.seed)


def chord(bar: int) -> tuple[int, list[int]]:
	"""(bass note, pad notes) for a bar."""
	bass, first, second = CHORDS[(bar // 2) % len(CHORDS)]
	return bass, (second if second is not None and bar % 2 == 1 else first)


def scale_notes(bar: int) -> list[int]:
	"""The bar's chord tones spread over two octaves, for arpeggios."""
	_, notes = chord(bar)
	root = SONG.arp_root
	tones = sorted({n % 12 for n in notes})
	out = [root + ((t - root) % 12) for t in tones]
	out = sorted(out) + sorted(n + 12 for n in out)
	return out


# --- Mixing ----------------------------------------------------------------

class Stem:
	"""A stereo bus with a send to a hall reverb, plus a kick duck curve."""

	def __init__(self, bars: int) -> None:
		self.length = int(round(bars * BAR * SR))
		total = self.length + int(TAIL * SR)
		self.dry = np.zeros((2, total))
		self.verb = np.zeros((2, total))
		self.duck = np.ones(total)

	def add(self, x: np.ndarray, at: float, pan: float = 0.0, gain: float = 1.0,
			verb: float = 0.0, ducked: float = 0.0) -> None:
		if x.ndim == 1:
			angle = (pan + 1.0) * np.pi / 4.0
			x = np.array([np.cos(angle), np.sin(angle)])[:, None] * np.sqrt(2.0) * x
		start = int(round(at * SR))
		end = min(start + x.shape[1], self.dry.shape[1])
		x = x[:, : end - start] * gain
		if ducked > 0.0:
			x = x * (1.0 - ducked * (1.0 - self.duck[start:end]))
		self.dry[:, start:end] += x
		if verb > 0.0:
			self.verb[:, start:end] += x * verb

	def add_duck(self, at: float, depth: float = 1.0, release: float = 0.12) -> None:
		i = int(round(at * SR))
		n = int(release * 3.0 * SR)
		curve = 1.0 - depth * np.exp(-np.arange(n) / (release * SR))
		end = min(i + n, len(self.duck))
		self.duck[i:end] = np.minimum(self.duck[i:end], curve[: end - i])

	def render(self, hall: np.ndarray, verb_gain: float) -> np.ndarray:
		out = self.dry.copy()
		for ch in range(2):
			out[ch] += signal.oaconvolve(self.verb[ch], hall[ch])[: out.shape[1]] * verb_gain
		looped = out[:, : self.length].copy()
		tail = out[:, self.length:]
		looped[:, : tail.shape[1]] += tail
		# Filter two copies end to end and keep the second, so the filter has
		# already settled when the loop starts and the seam stays clean.
		twice = static_filter(np.concatenate([looped, looped], axis=1), "high", 30)
		return twice[:, self.length:]


def stereo_delay(x: np.ndarray, delay: float, feedback: float, repeats: int, tone: float = 3200.0) -> np.ndarray:
	"""Ping-pong delay with darker repeats; mono in, stereo out."""
	d = int(delay * SR)
	out = np.zeros((2, len(x) + d * repeats))
	out[:, : len(x)] += x
	tap = x
	for i in range(1, repeats + 1):
		tap = static_filter(tap, "low", tone)
		out[i % 2, d * i: d * i + len(x)] += tap * feedback ** i
	return out


def place(events: list[tuple[np.ndarray, float]], n: int) -> np.ndarray:
	"""Sums mono notes into one track of n samples."""
	track = np.zeros(n)
	for audio, at in events:
		i = int(round(at * SR))
		end = min(i + len(audio), n)
		if end > i:
			track[i:end] += audio[: end - i]
	return track


# --- Instruments -----------------------------------------------------------

def warm_pad(notes: list[int], length: float, brightness: float = 1.0) -> np.ndarray:
	"""Slow, dark analogue pad with a gently breathing filter; stereo."""
	n = int((length + 2.0) * SR)
	t = seconds(n)
	out = np.zeros((2, n))
	for ch in range(2):
		x = np.zeros(n)
		for note in notes:
			x += supersaw(hz(note), n, voices=5, spread=14 + ch * 3)
		cutoff = (520.0 + 380.0 * brightness) * (1.0 + 0.25 * np.sin(2 * np.pi * t / (BAR * 2) + ch))
		x = sweep_lowpass(x, cutoff, q=0.9, block=256)
		out[ch] = x / len(notes)
	return out * adsr(n, 1.2, 1.0, 1.0, 1.8, int(length * SR))


def sub_bass(note: int, length: float) -> np.ndarray:
	n = int((length + 0.5) * SR)
	t = seconds(n)
	f = hz(note)
	# Strong upper harmonics, so it still reads on small speakers.
	x = np.sin(2 * np.pi * f * t) + 0.5 * np.sin(4 * np.pi * f * t) + 0.18 * np.sin(6 * np.pi * f * t)
	return np.tanh(x * 1.2) * adsr(n, 0.25, 0.5, 0.85, 0.4, int(length * SR))


def glass(note: int, velocity: float = 1.0, length: float = 1.6) -> np.ndarray:
	"""FM bell-piano: soft glassy attack that mellows into a sine."""
	n = int(length * SR)
	t = seconds(n)
	f = hz(note)
	index = (1.4 + 1.6 * velocity) * np.exp(-t / 0.25)
	mod = np.sin(2 * np.pi * f * 3.0 * t) * index
	tine = np.sin(2 * np.pi * f * 7.02 * t) * np.exp(-t / 0.03) * 0.12 * velocity
	x = np.sin(2 * np.pi * f * t + mod) + tine
	return x * np.exp(-t / (0.55 + 0.25 * velocity)) * np.minimum(t / 0.003, 1.0) * velocity


def epiano(note: int, length: float, velocity: float = 0.8) -> np.ndarray:
	"""Rhodes-ish electric piano: FM with a bell bark and a slow tremolo."""
	n = int((length + 1.0) * SR)
	t = seconds(n)
	f = hz(note)
	index = 0.8 * velocity * np.exp(-t / 0.4) + 0.15
	x = np.sin(2 * np.pi * f * t + index * np.sin(2 * np.pi * f * t))
	x += 0.2 * np.sin(2 * np.pi * f * 14.0 * t) * np.exp(-t / 0.02) * velocity
	x *= 1.0 + 0.12 * np.sin(2 * np.pi * 4.5 * t)
	return x * adsr(n, 0.004, 0.9, 0.35, 0.5, int(length * SR)) * velocity


def soft_kick() -> np.ndarray:
	n = int(0.45 * SR)
	t = seconds(n)
	freq = 48.0 + 70.0 * np.exp(-t / 0.03)
	body = np.sin(2 * np.pi * np.cumsum(freq) / SR) * np.exp(-t / 0.2)
	return static_filter(np.tanh(body * 1.3), "low", 900)


def rim() -> np.ndarray:
	"""Soft rimshot / snap for the lo-fi beat."""
	n = int(0.25 * SR)
	t = seconds(n)
	tone = np.sin(2 * np.pi * 420 * t) * np.exp(-t / 0.012)
	noise = static_filter(RNG.standard_normal(n), "band", [1500, 6000]) * np.exp(-t / 0.05)
	return tone * 0.6 + noise * 0.5


def shaker(accent: float) -> np.ndarray:
	n = int(0.09 * SR)
	t = seconds(n)
	env = np.minimum(t / 0.012, 1.0) * np.exp(-t / 0.025)
	return static_filter(RNG.standard_normal(n), "band", [5000, 10000]) * env * accent


def cs_lead(melody: list[tuple[int, float]], start: float) -> tuple[np.ndarray, float]:
	"""Brassy, slow-attack lead with delayed vibrato and glide (Vangelis-ish)."""
	total = sum(b for _, b in melody)
	n = int((total * BEAT + 2.0) * SR)
	pitch = np.full(n, float(melody[0][0]))
	gate = np.zeros(n)
	pos = 0
	note_starts = np.zeros(n)
	for note, beats in melody:
		length = int(beats * BEAT * SR)
		if note > 0:
			pitch[pos: pos + length] = note
			gate[pos: pos + length - int(0.08 * SR)] = 1.0
		else:
			pitch[pos: pos + length] = pitch[max(pos - 1, 0)]
		note_starts[pos:pos + length] = pos
		pos += length
	pitch[pos:] = pitch[pos - 1]
	glide = signal.butter(1, 6.0, "low", fs=SR, output="sos")
	pitch = signal.sosfilt(glide, pitch, zi=signal.sosfilt_zi(glide) * pitch[0])[0]
	t = seconds(n)
	since = (np.arange(n) - note_starts) / SR
	vibrato = 0.22 * np.sin(2 * np.pi * 5.0 * t) * np.clip((since - 0.35) / 0.6, 0.0, 1.0)
	freq = hz(pitch + vibrato)
	phase = np.cumsum(freq) / SR
	x = saw_from_phase(phase, freq) * 0.5 + saw_from_phase(phase * 1.004 + 0.4, freq * 1.004) * 0.5
	env = signal.sosfilt(signal.butter(1, 2.5, "low", fs=SR, output="sos"), gate)
	x = sweep_lowpass(x, 500.0 + 1700.0 * env, q=1.1, block=128)
	return x * env, start


def reese(note: int, length: float, movement: float) -> np.ndarray:
	"""Detuned saw bass that growls as its filter moves; mono."""
	n = int(length * SR)
	t = seconds(n)
	f = hz(note)
	x = saw(f, n, -14) * 0.5 + saw(f, n, 14, 0.37) * 0.5 + saw(f * 0.5, n) * 0.3
	cutoff = 220.0 + 900.0 * movement * (0.5 + 0.5 * np.sin(2 * np.pi * t / (BEAT * 2) - np.pi / 2))
	x = sweep_lowpass(x, cutoff, q=1.6, block=128)
	sub = np.sin(2 * np.pi * f * 0.5 * t) * 0.45
	env = adsr(n, 0.01, 0.2, 0.9, 0.05, n - int(0.04 * SR))
	return np.tanh((x * 1.4 + sub) * 1.2) * env


def dnb_kick() -> np.ndarray:
	n = int(0.35 * SR)
	t = seconds(n)
	freq = 50.0 + 140.0 * np.exp(-t / 0.025)
	body = np.sin(2 * np.pi * np.cumsum(freq) / SR) * np.exp(-t / 0.14)
	click = static_filter(RNG.standard_normal(n), "high", 3000) * np.exp(-t / 0.003) * 0.5
	return np.tanh((body + click) * 1.8)


def dnb_snare(ghost: bool = False) -> np.ndarray:
	n = int((0.12 if ghost else 0.3) * SR)
	t = seconds(n)
	noise = static_filter(RNG.standard_normal(n), "band", [1200, 9000]) * np.exp(-t / (0.04 if ghost else 0.1))
	tone = np.sin(2 * np.pi * np.cumsum(200 + 60 * np.exp(-t / 0.01)) / SR) * np.exp(-t / 0.05)
	return np.tanh((noise * 0.9 + tone * 0.8) * 1.5)


def tick_hat(open_: bool = False) -> np.ndarray:
	n = int((0.25 if open_ else 0.05) * SR)
	t = seconds(n)
	metal = sum(square(f, n) for f in (3150.0, 4410.0, 5870.0, 7320.0))
	noise = RNG.standard_normal(n)
	x = static_filter(metal * 0.3 + noise, "high", 7000, order=4)
	return x * np.exp(-t / (0.09 if open_ else 0.014))


def taiko() -> np.ndarray:
	n = int(1.2 * SR)
	t = seconds(n)
	freq = 62.0 + 40.0 * np.exp(-t / 0.05)
	body = np.sin(2 * np.pi * np.cumsum(freq) / SR) * np.exp(-t / 0.4)
	skin = static_filter(RNG.standard_normal(n), "band", [150, 900]) * np.exp(-t / 0.06) * 0.6
	return np.tanh((body + skin) * 1.4)


def acid_pluck(note: int, accent: float) -> np.ndarray:
	n = int(0.22 * SR)
	t = seconds(n)
	f = hz(note)
	x = saw(f, n, -5) * 0.5 + saw(f, n, 5) * 0.5
	cutoff = 400.0 + 3200.0 * accent * np.exp(-t / 0.05)
	x = sweep_lowpass(x, cutoff, q=2.5, block=64)
	return x * np.exp(-t / 0.08) * np.minimum(t / 0.002, 1.0)


def stab(notes: list[int]) -> np.ndarray:
	n = int(0.5 * SR)
	t = seconds(n)
	x = sum(supersaw(hz(note), n, voices=5, spread=20) for note in notes) / len(notes)
	x = sweep_lowpass(x, 600.0 + 3000.0 * np.exp(-t / 0.06), q=1.0, block=64)
	return x * np.exp(-t / 0.12)


def noise_riser(length: float) -> np.ndarray:
	n = int(length * SR)
	ramp = seconds(n) / length
	x = sweep_lowpass(RNG.standard_normal(n), 400.0 + 8000.0 * ramp ** 2, q=1.5)
	return x * ramp ** 2.5


def sub_drop(note: int, length: float) -> np.ndarray:
	n = int(length * SR)
	t = seconds(n)
	freq = hz(note) * (1.0 + 1.5 * np.exp(-t / 0.08))
	return np.sin(2 * np.pi * np.cumsum(freq) / SR) * np.exp(-t / (length * 0.35))


# --- Stems ------------------------------------------------------------------

def render_bed() -> np.ndarray:
	bars = 16
	stem = Stem(bars)
	for bar in range(bars):
		bass, notes = chord(bar)
		if bar % 2 == 0 or CHORDS[(bar // 2) % len(CHORDS)][2] is not None:
			span = 1 if CHORDS[(bar // 2) % len(CHORDS)][2] is not None else 2
			stem.add(warm_pad(notes, span * BAR), bar * BAR, gain=0.42, verb=0.5)
			# A faint octave shimmer, high and wide.
			shimmer = warm_pad([n + 12 for n in notes[2:]], span * BAR, brightness=1.4)
			stem.add(shimmer[::-1], bar * BAR, gain=0.07, verb=0.9)
		if bar % 2 == 0:
			stem.add(sub_bass(bass, 2 * BAR - 0.1), bar * BAR, gain=0.24)
	return stem.render(reverb_ir(6.0, 4.5), 0.6)


def explore_beat(stem: Stem, bar: int, kick: np.ndarray, rim_: np.ndarray) -> None:
	"""One bar of the song's exploring beat (with a lighter bar every 8 for a
	breath)."""
	base = bar * BAR
	sparse = bar % 8 == 7
	style = SONG.beat
	if style == "halftime":
		kicks = [0.0, 2.75] if not sparse else [0.0]
		snaps = [2] if not sparse else []
	elif style == "pulse":
		kicks = [0.0, 1.0, 2.0, 3.0] if not sparse else [0.0, 2.0]
		snaps = [1, 3] if not sparse else [1]
	else:
		kicks = [0.0, 2.5] if not sparse else [0.0]
		if bar % 2 == 1 and not sparse:
			kicks.append(1.75)
		snaps = [1, 3] if not sparse else [1]
	kick_gain = 0.45 if style == "pulse" else 0.55
	for beat in kicks:
		stem.add(kick, base + beat * BEAT, gain=kick_gain)
		stem.add_duck(base + beat * BEAT, depth=0.35)
	for beat in snaps:
		# Laid back: snaps land a touch late.
		stem.add(rim_, base + beat * BEAT + 0.018, pan=-0.1, gain=0.18 if style == "pulse" else 0.22,
			verb=0.8 if style == "halftime" else 0.6)
	for step in range(16):
		if style == "halftime" and step % 2 == 1:
			continue
		swing = 0.035 if step % 2 == 1 and style == "lofi" else 0.0
		if style == "pulse":
			accent = 1.0 if step % 4 == 2 else 0.4
		else:
			accent = 1.0 if step % 4 == 2 else (0.6 if step % 2 == 0 else 0.35)
		stem.add(shaker(accent), base + step * SIXTEENTH + swing, pan=0.35, gain=0.1)


def lead_line(melody: list[tuple[int, float]]) -> np.ndarray:
	"""The tune on the song's lead instrument; mono, from beat 0."""
	if SONG.lead == "cs":
		line, _ = cs_lead(melody, 0.0)
		return line
	total = sum(b for _, b in melody)
	events = []
	at = 0.0
	for note, beats in melody:
		if note > 0:
			if SONG.lead == "glass":
				# Bells, an octave doubled underneath, held notes struck again.
				for hit in np.arange(0.0, beats, 2.0):
					velocity = 1.0 if hit == 0.0 else 0.55
					events.append((glass(note, velocity, 2.5) * 1.6, (at + hit) * BEAT))
					events.append((glass(note - 12, velocity * 0.6, 2.5) * 0.9, (at + hit) * BEAT))
			else:
				events.append((epiano(note, beats * BEAT - 0.05, 0.85) * 2.0, at * BEAT))
				events.append((epiano(note - 12, beats * BEAT - 0.05, 0.5) * 0.8, at * BEAT + 0.01))
		at += beats
	return place(events, int((total * BEAT + 3.0) * SR))


def first_half(melody: list[tuple[int, float]]) -> list[tuple[int, float]]:
	"""The tune's first eight bars."""
	out, beats = [], 0.0
	for note, length in melody:
		if beats >= 32:
			break
		out.append((note, length))
		beats += length
	return out


def render_explore() -> np.ndarray:
	bars = 64
	stem = Stem(bars)
	n_total = stem.dry.shape[1]
	# Sections: 0 intro (arp), 1 beat + keys, 2 melody, 3 thinning out.
	def section(bar: int) -> int:
		return bar // 16

	# The beat in sections 1 and 2.
	k, r = soft_kick(), rim()
	for bar in range(16, 48):
		explore_beat(stem, bar, k, r)

	# Glass arpeggio throughout, quietest when the melody plays.
	order = SONG.arp_order
	steps = len(order)
	arp = []
	for bar in range(bars):
		notes = scale_notes(bar)
		sec = section(bar)
		level = {0: 1.0, 1: 0.85, 2: 0.6, 3: 0.9}[sec]
		fade = min(bar / 4.0, 1.0) if bar < 4 else 1.0
		for step in range(steps):
			if sec == 3 and step % 2 == 1 and bar >= 56:
				continue  # Thins out before the loop comes round again.
			velocity = (0.9 if step % (steps // 2) == 0 else 0.6) * level * fade
			if steps == 16:
				velocity *= 0.75
				if step % 2 == 1:
					velocity *= 0.7
			arp.append((glass(notes[order[step] % len(notes)], velocity, 1.6 if steps == 8 else 1.0),
				bar * BAR + step * BAR / steps))
	arp_track = place(arp, n_total - int(3 * SR))
	stem.add(stereo_delay(arp_track, BEAT * 0.75, 0.42, 6), 0.0, gain=0.16, verb=0.45, ducked=1.0)

	# Electric piano chords in sections 1 and 2: on 1, and a push into bar 2.
	for bar in range(16, 48):
		_, notes = chord(bar)
		voicing = [n + 12 for n in notes[1:]]
		hits = [(0.0, 2.0)] if bar % 2 == 0 else [(0.0, 1.4), (3.5, 0.5)]
		for beat, length in hits:
			for i, note in enumerate(voicing):
				strum = i * 0.012
				stem.add(epiano(note, length * BEAT, 0.6), bar * BAR + beat * BEAT + strum,
					pan=-0.3 + i * 0.15, gain=0.07, verb=0.5)

	# The melody: section 2, then its first phrase echoed, softly, in section 3.
	line = lead_line(MELODY)
	stem.add(stereo_delay(line, BEAT * 1.5, 0.3, 3, tone=2500), 32 * BAR, gain=0.16, verb=0.8)
	echo = lead_line(first_half(MELODY))
	stem.add(stereo_delay(echo, BEAT * 1.5, 0.35, 4, tone=2000), 52 * BAR, gain=0.08, verb=1.0)

	# A low glass bell marks each 16 bars.
	for bar in range(0, bars, 16):
		stem.add(glass(SONG.tonic, 1.0, 4.0), bar * BAR, gain=0.25, verb=0.8)
	return stem.render(reverb_ir(6.0, 4.8), 0.55)


def render_combat() -> np.ndarray:
	bars = 16
	stem = Stem(bars)
	n_total = stem.dry.shape[1]
	step = BEAT / 8.0  # A 16th at 172.
	kick, snare, ghost = dnb_kick(), dnb_snare(), dnb_snare(True)
	hat_c, hat_o = tick_hat(), tick_hat(True)
	big = taiko()

	# A two-step break: two of its bars to each of ours.
	for bar in range(bars):
		for half in range(2):
			base = bar * BAR + half * BAR / 2
			fill = bar % 4 == 3 and half == 1
			kicks = list(SONG.combat_kicks)
			if fill and 6 not in kicks:
				kicks.append(6)
			for s in kicks:
				stem.add(kick, base + s * step, gain=0.7)
				stem.add_duck(base + s * step, depth=0.7, release=0.08)
			for s in (4, 12):
				stem.add(snare, base + s * step, gain=0.42, verb=0.2)
			ghosts = [7, 15] if not fill else [7, 13, 14, 15]
			for s in ghosts:
				stem.add(ghost, base + s * step, gain=0.12, pan=0.1)
			for s in range(0, 16, 2):
				open_ = s == 14 and bar % 2 == 1
				accent = 1.0 if s % 4 == 2 else 0.55
				stem.add(hat_o if open_ else hat_c, base + s * step + (0.01 if s % 4 == 2 else 0.0),
					pan=0.3, gain=0.1 * accent)
		if bar % 4 == 0:
			stem.add(big, bar * BAR, gain=0.4, verb=0.5)
		if bar % 8 == 0:
			stem.add(big, bar * BAR + 1.5 * BEAT, gain=0.25, verb=0.5)

	# Reese bass: one note per half bar, with a push on the last 8th.
	for bar in range(bars):
		bass, _ = chord(bar)
		for half in range(2):
			at = bar * BAR + half * BAR / 2
			stem.add(reese(bass + (12 if bass < 42 else 0), BAR / 2 - BEAT / 2, 0.6 + 0.4 * half), at, gain=0.32, ducked=1.0)
			stem.add(reese(bass + (12 if bass < 42 else 0) + (7 if half else 12), BEAT / 2, 1.0), at + BAR / 2 - BEAT / 2,
				gain=0.26, ducked=1.0)

	# Driving 16th arpeggio, opening up over each 8 bars.
	order = SONG.combat_order
	events = []
	for bar in range(bars):
		notes = scale_notes(bar)
		open_up = 0.4 + 0.6 * ((bar % 8) / 7.0)
		for s in range(16):
			accent = (1.0 if s % 4 == 0 else 0.6) * open_up
			events.append((acid_pluck(notes[order[s] % len(notes)] - 12, accent), bar * BAR + s * SIXTEENTH))
	arp_track = place(events, n_total - int(3 * SR))
	stem.add(stereo_delay(arp_track, SIXTEENTH * 3, 0.35, 4), 0.0, gain=0.15, verb=0.25, ducked=0.6)

	# Off-beat stabs in the second half of each 8 bars.
	for bar in range(bars):
		if bar % 8 < 4:
			continue
		_, notes = chord(bar)
		for beat in (1.5, 3.0) if bar % 2 == 0 else (0.5, 2.5):
			stem.add(stab([n + 12 for n in notes[:4]]), bar * BAR + beat * BEAT, gain=0.16, verb=0.4)

	# A riser into each 8 bars.
	for bar in (6, 14):
		stem.add(noise_riser(2 * BAR), bar * BAR, gain=0.12, verb=0.3)
	return stem.render(reverb_ir(3.0, 2.2), 0.45)


def render_combat_start() -> np.ndarray:
	length = 4.0
	n = int(length * SR)
	out = np.zeros((2, n + int(5 * SR)))
	t = seconds(n)
	hit = taiko()
	out[:, : len(hit)] += hit * 0.9
	drop = sub_drop(SONG.tonic, 1.8)
	out[:, : len(drop)] += drop * 0.8
	x = np.zeros(n)
	r = SONG.tonic
	for note, level in ((r - 12, 1.0), (r, 0.8), (r + 7, 0.5), (r + 12, 0.35)):
		x += supersaw(hz(note), n, voices=5, spread=12) * level
	cutoff = 200.0 + 1800.0 * np.exp(-t / 0.4)
	x = np.tanh(sweep_lowpass(x, cutoff, q=1.3) * 1.6) * np.minimum(t / 0.01, 1.0) * np.exp(-t / 1.2)
	out[:, :n] += x * 0.45
	hall = reverb_ir(4.0, 3.0)
	for ch in range(2):
		out[ch] += signal.oaconvolve(out[ch] * 0.35, hall[ch])[: out.shape[1]]
	return out


def render_combat_end() -> np.ndarray:
	n = int(6.0 * SR)
	out = np.zeros((2, n + int(5 * SR)))
	# The tonic major: the fight resolves.
	r = SONG.tonic + 12
	for i, note in enumerate((r, r + 7, r + 12, r + 16, r + 19, r + 24)):
		bell = glass(note, 0.8, 5.0)
		at = int(i * 0.06 * SR)
		pan = -0.6 + i * 0.24
		angle = (pan + 1.0) * np.pi / 4.0
		out[0, at: at + len(bell)] += bell * np.cos(angle) * 0.4
		out[1, at: at + len(bell)] += bell * np.sin(angle) * 0.4
	pad = warm_pad([r, r + 4, r + 7, r + 12], 2.5, brightness=1.2)
	out[:, : pad.shape[1]] += pad * 0.35
	hall = reverb_ir(6.0, 4.5)
	for ch in range(2):
		out[ch] += signal.oaconvolve(out[ch] * 0.5, hall[ch])[: out.shape[1]]
	return out


# --- Output ------------------------------------------------------------------

def write_ogg(path: Path, audio: np.ndarray, quality: int = 4) -> None:
	pcm = (np.clip(audio.T, -1.0, 1.0) * 32767).astype(np.int16)
	with tempfile.NamedTemporaryFile(suffix=".wav") as tmp:
		with wave.open(tmp.name, "wb") as w:
			w.setnchannels(2)
			w.setsampwidth(2)
			w.setframerate(SR)
			w.writeframes(pcm.tobytes())
		subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp.name,
			"-c:a", "libvorbis", "-q:a", str(quality), str(path)], check=True)
	print(f"wrote {path} ({audio.shape[1] / SR:.1f} s)")


def trim_tail(audio: np.ndarray, floor_db: float = -60.0) -> np.ndarray:
	level = np.max(np.abs(audio), axis=0)
	loud = np.nonzero(level > 10 ** (floor_db / 20.0))[0]
	end = loud[-1] + 1 if len(loud) else audio.shape[1]
	fade = min(int(0.2 * SR), end)
	audio = audio[:, :end].copy()
	audio[:, end - fade:] *= np.linspace(1.0, 0.0, fade)
	return audio


def tile(stem: np.ndarray, n: int) -> np.ndarray:
	reps = int(np.ceil(n / stem.shape[1]))
	return np.tile(stem, (1, reps))[:, :n]


def rms_db(x: np.ndarray) -> float:
	return 20.0 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-12)


## Exploring loudness every song is levelled to (the hive song's own).
TARGET_RMS_DB = -17.7


def render_song(song: Song, out_dir: Path, preview: Path | None) -> None:
	use(song)
	bed = render_bed()
	explore = render_explore()
	combat = render_combat()
	# One gain for all three, so their balance is what's set above and a mix
	# of the bed with either top layer never clips; songs match in loudness.
	n = explore.shape[1]
	exploring = tile(bed, n) + explore
	fighting = tile(bed, combat.shape[1]) + combat
	peak = max(np.max(np.abs(exploring)), np.max(np.abs(fighting)))
	gain = min(0.89 / peak, 10.0 ** ((TARGET_RMS_DB - rms_db(exploring)) / 20.0))
	print(f"{song.name}: exploring {rms_db(exploring * gain):.1f} dB RMS, fighting {rms_db(fighting * gain):.1f} dB RMS")
	stems = {"bed": bed, "explore": explore, "combat": combat}
	for name, audio in stems.items():
		write_ogg(out_dir / f"{song.name}_{name}.ogg", audio * gain)
	start = trim_tail(render_combat_start())
	end = trim_tail(render_combat_end())
	write_ogg(out_dir / f"{song.prefix}combat_start.ogg", start / np.max(np.abs(start)) * 0.8)
	write_ogg(out_dir / f"{song.prefix}combat_end.ogg", end / np.max(np.abs(end)) * 0.5)

	if preview:
		# 40 s exploring (from the melody section), 25 s fighting, back again.
		offset = int(32 * BAR * SR)
		length = int(95 * SR)
		ex = np.roll(explore, -offset, axis=1)
		ex = tile(ex, length)
		bd = tile(np.roll(bed, -(offset % bed.shape[1]), axis=1), length)
		cb = tile(np.roll(combat, -(offset % combat.shape[1]), axis=1), length)
		t = seconds(length)
		fight_in, fight_out = 40.0, 65.0
		combat_gain = np.clip((t - fight_in) / 0.5, 0, 1) * np.clip(1.0 - (t - fight_out) / 4.0, 0, 1)
		explore_gain = np.clip(1.0 - (t - fight_in) / 1.5, 0, 1) + np.clip((t - fight_out - 1.0) / 5.0, 0, 1)
		explore_gain = np.clip(explore_gain, 0, 1)
		mix = bd + ex * explore_gain + cb * combat_gain
		i = int(fight_in * SR)
		mix[:, i: i + start.shape[1]] += start[:, : length - i] / np.max(np.abs(start)) * 0.8 / gain * 0.5
		j = int(fight_out * SR)
		mix[:, j: j + end.shape[1]] += end[:, : length - j] / np.max(np.abs(end)) * 0.5 / gain * 0.5
		mix *= gain
		fade = int(3 * SR)
		mix[:, -fade:] *= np.linspace(1, 0, fade)
		write_ogg(preview, np.clip(mix, -1, 1), quality=5)


def main() -> None:
	parser = argparse.ArgumentParser()
	parser.add_argument("out_dir", type=Path)
	parser.add_argument("--songs", nargs="+", choices=list(SONGS), default=list(SONGS),
		help="which songs to render (default: all)")
	parser.add_argument("--preview", type=Path,
		help="also write a demo of explore -> combat -> explore (one per song, named after it)")
	args = parser.parse_args()
	args.out_dir.mkdir(parents=True, exist_ok=True)
	for name in args.songs:
		preview = None
		if args.preview:
			preview = args.preview.with_name(f"{args.preview.stem}_{name}{args.preview.suffix}")
		render_song(SONGS[name], args.out_dir, preview)


if __name__ == "__main__":
	main()
